/* Independent offline loadout and challenge example. All tuning is in gold.json.
   Clock inputs are seconds. No browser timers, scene objects or network calls. */
(() => {
  'use strict';
  const clamp = (n, lo, hi) => Math.max(lo, Math.min(n, hi));
  const known = (book, id) => typeof id === 'string' && Object.hasOwn(book.items, id);
  const eligible = (book, tier, id) => book.items[id].gold || tier.added.includes(id);
  const failure = reason => ({ok: false, reason});
  const remaining = t => t > 0 ? Math.max(1, Math.round(t * 1000)) / 1000 : 0;

  // Retain the selected item even when its slot prevents reaching the requested count.
  function loadout(book, id, pieces = 4, profile = 'strong') {
    if (!known(book, id) || !Object.hasOwn(book.profiles, profile)) return [];
    const tier = book.profiles[profile];
    const result = [id];
    let left = clamp(Math.floor(pieces), 0, 4) - Number(eligible(book, tier, id));
    for (const extra of book.defaults) {
      if (left > 0 && extra[0] !== id[0]) {
        result.push(extra);
        left--;
      }
    }
    return result.sort();
  }

  class Bench {
    constructor(book, ids, mode = 'match', options = {}) {
      this.book = book;
      this.mode = mode;
      this.profile = options.profile ?? 'strong';
      this.error = '';
      const temp = options.temporary ?? [];
      if (!Object.hasOwn(book.profiles, this.profile)) this.error = 'profile';
      else if (!book.modes.includes(mode)) this.error = 'mode';
      else if (!Array.isArray(ids) || !ids.length || !ids.every(id => known(book, id))) this.error = 'loadout';
      else if (new Set(ids.map(id => id[0])).size !== ids.length) this.error = 'slot';
      else if (!Array.isArray(temp) || !temp.every(id => ids.includes(id))) this.error = 'temporary';
      if (this.error) return;
      this.ids = [...ids].sort();
      this.tier = book.profiles[this.profile];
      this.counted = this.ids.filter(id => eligible(book, this.tier, id) && !temp.includes(id));
      this.pieces = this.counted.length;
      const primary = this.counted.find(id => id[0] === 'A');
      this.skill = primary ? book.items[primary].skill : '';
      this.level = this.skill ? 1 + Number(this.pieces === 4)
        + this.counted.filter(id => ['B','C'].includes(id[0])).length : 0;
      this.effect = this.skill ? book.skills[this.skill].levels[this.level - 1] : {};
      this.revives = mode === 'challenge' && this.pieces >= 3 ? book.challengeRevives : 0;
      this.magazines = this.tier.magazines[this.pieces];
      this.hp = clamp(Math.floor(options.hp ?? 60), 1, book.maxHP);
      this.allyHP = clamp(Math.floor(options.allyHP ?? 50), 1, book.maxHP);
      this.alive = true;
      this.cooldown = this.active = this.pack = 0;
    }

    stock(id, current = true) {
      if (this.error || !known(this.book, id)) return failure(this.error || 'id');
      const item = this.book.items[id];
      const bonus = item.unit * (current ? this.magazines : this.book.allBags[this.pieces]);
      return {extraReserve: item.pool ? 0 : bonus, extraPool: item.pool ? bonus : 0,
        noDrop: item.retained || (current && this.pieces >= 3 && this.counted.includes(id))};
    }

    snapshot() {
      if (this.error) return failure(this.error);
      const fx = this.active > 0 ? this.effect : {};
      return {mode: this.mode, profile: this.profile, ids: this.ids.slice(), counted: this.counted.slice(),
        pieces: this.pieces, level: this.level, skill: this.skill,
        label: this.skill ? this.book.skills[this.skill].label : '',
        revives: this.revives, canRevive: !this.alive && this.revives > 0,
        magazines: this.magazines, xpBonus: this.pieces >= 2 ? this.tier.xpBonus : 0,
        trail: this.pieces >= 2, cooldown: remaining(this.cooldown), active: remaining(this.active),
        pack: remaining(this.pack), hp: this.hp, allyHP: this.allyHP, alive: this.alive,
        speed: fx.speed ?? 1, damage: fx.damage ?? 1, jump: fx.jump ?? 1};
    }

    activate(targets = 1) {
      if (this.error) return failure(this.error);
      if (this.mode !== 'challenge') return failure('mode');
      if (!this.alive) return failure('dead');
      if (!this.skill) return failure('skill');
      if (this.cooldown > 0) return failure('cooldown');
      if (!Number.isFinite(targets) || targets < 0) return failure('targets');
      const fx = this.effect;
      this.cooldown = fx.cooldown;
      this.active = fx.duration;
      this.pack = fx.lifetime ?? 0;
      const hits = this.skill === 'quake' ? Math.min(this.book.maxTargets, Math.floor(targets)) : 0;
      return {ok: true, skill: this.skill, targets: hits, damage: hits * (fx.hit ?? 0),
        knockback: hits ? fx.knockback : 0, active: this.active, cooldown: this.cooldown, pack: this.pack};
    }

    pickup(ally = false) {
      if (this.error) return failure(this.error);
      if (!this.pack) return failure('pack');
      const healed = Math.min(this.book.maxHP - (ally ? this.allyHP : this.hp), this.effect.heal);
      if (healed <= 0) return failure('full');
      if (ally) this.allyHP += healed;
      else this.hp += healed;
      this.pack = 0;
      return {ok: true, ally, healed};
    }

    advance(seconds) {
      if (this.error) return failure(this.error);
      if (!Number.isFinite(seconds) || seconds < 0) return failure('time');
      const tick = t => t <= seconds + 1e-7 ? 0 : t - seconds;
      this.cooldown = tick(this.cooldown);
      this.active = tick(this.active);
      this.pack = tick(this.pack);
      return this.snapshot();
    }

    death(id) {
      if (this.error) return failure(this.error);
      if (!this.alive) return failure('dead');
      if (!this.ids.includes(id)) return failure('id');
      this.alive = false;
      this.hp = this.active = this.pack = 0;
      return {ok: true, id, dropped: !this.stock(id).noDrop, canRevive: this.revives > 0};
    }

    respawn() {
      if (this.error) return failure(this.error);
      if (this.alive) return failure('alive');
      if (!this.revives) return failure('revives');
      this.revives--;
      this.alive = true;
      this.hp = this.book.maxHP;
      return {ok: true, hp: this.hp, revives: this.revives};
    }
  }

  globalThis.ArchiveGold = {Bench, loadout};
})();

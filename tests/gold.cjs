// node tests/gold.cjs [path/to/cases.jsonl]
// Independent checks first. The optional transcript drives tests/gold.gd.
'use strict';
const fs = require('node:fs');
const assert = require('node:assert/strict');
const book = require('../catalog/gold.json');
const {weapons} = require('../catalog/simulation.json');
require('../web/gold.js');
const {Bench, loadout} = globalThis.ArchiveGold;
const skills = {
  aid: ['A055','A058','A082','A087','A094','A101','A104','A127','A128','A135','A138'],
  jump: ['A028','A030','A056'], quake: ['A057','A134'], roar: ['A029','A031','A103','A137']
};
const main = Object.keys(skills).flatMap(k => skills[k]);
const extras = ['B006','B009','B015','B020','B025','C003','C009','C011','C018','D009'];
const all = [...main, ...extras];
const profiles = ['strong','2016'];
const make = (ids, profile='strong', opts={}) => new Bench(book, ids, 'challenge', {profile,...opts});
assert.deepEqual(Object.keys(book.items), Object.keys(weapons));
assert.deepEqual(Object.keys(book.items).filter(k => book.items[k].gold).sort(), all.sort());
for (const [skill, ids] of Object.entries(skills)) {
  for (const id of ids) assert.equal(book.items[id].skill, skill);
}
let checks = 0;
for (const id of Object.keys(weapons)) for (const profile of profiles) {
  const eligible = all.includes(id) || (profile === 'strong' && id === 'A125');
  for (let i=0; i<=4; i++) {
    const ids = loadout(book,id,i,profile);
    assert(ids.includes(id));
    assert.equal(ids.length, new Set(ids.map(k => k[0])).size);
    const b = make(ids, profile), s = b.snapshot();
    const n = eligible ? Math.max(i,1) : Math.min(i,3);
    assert.equal(s.pieces, n);
    assert.equal(s.magazines, profile === '2016' ? +(n>=3) : n >= 2 ? n : 0);
    assert.equal(s.revives, n>=3 ? 2 : 0);
    assert.equal(s.trail, n>=2);
    assert.equal(s.xpBonus, n>=2 && profile === 'strong' ? 300 : 0);
    assert.equal(b.stock(id).noDrop, weapons[id].retained || (eligible && n>=3));
    assert.equal(b.stock(id,false).noDrop, weapons[id].retained);
    const unit = id==='A095' ? 100 : 'CD'.includes(id[0]) ? 0 : weapons[id].mag;
    for (const current of [true,false]) {
      const stock = b.stock(id,current);
      const extra = unit * (current ? s.magazines : +(n>=3));
      assert.equal(stock.extraPool, id==='A095' ? extra : 0);
      assert.equal(stock.extraReserve, id==='A095' ? 0 : extra);
    }
    checks++;
  }
}
const regular = ['A127','B006','C003','D009'];
assert.equal(make(['A124','B037','C036','D018']).snapshot().pieces,0);
assert.equal(make(['A125']).snapshot().pieces,1);
assert.equal(make(['A125'],'2016').snapshot().pieces,0);
assert.equal(make(['A125',...regular.slice(1)]).activate().reason,'skill');
assert.equal(make(['A125'],'2016').stock('A125').noDrop,true);
assert.equal(make(['A127','D009']).snapshot().level,1);
assert.equal(make(['A127','C003','D009']).snapshot().level,2);
assert.equal(make(['A127','B009','C011']).snapshot().level,3);
assert.deepEqual(loadout(book,'unknown'),[]);
assert.deepEqual(loadout(book,'A127',2,'bad'),[]);
const bad = [
  [[], 'challenge', {}, 'loadout'], [['__proto__'], 'challenge', {}, 'loadout'],
  [['A127','A127'], 'challenge', {}, 'slot'], [['A127','A128'], 'challenge', {}, 'slot'],
  [regular,'bad',{},'mode'], [regular,'challenge',{temporary:['B009']},'temporary'],
  [regular,'challenge',{profile:'constructor'},'profile']
];
for (const [ids,mode,opts,reason] of bad) {
  const b = new Bench(book,ids,mode,opts);
  assert.deepEqual(b.snapshot(),{ok:false,reason});
  assert.deepEqual(b.activate(),{ok:false,reason});
}
for (const mode of book.modes.filter(x=>x!=='challenge')) {
  const b = new Bench(book,regular,mode);
  assert.equal(b.activate().reason,'mode');
  assert.equal(b.snapshot().revives,0);
  assert.equal(b.death('A127').dropped,false);
  assert.equal(b.respawn().reason,'revives');
}
for (const id of main) for (let mask=0; mask<16; mask++) {
  const ids = [id,...regular.slice(1)];
  const temp = ids.filter((k,i) => mask & (1<<i));
  const b = make(ids, '2016', {temporary:temp});
  const level = mask&1 ? 0 : 1 + +!(mask&2) + +!(mask&4) + +(mask===0);
  const s = b.snapshot();
  assert.equal(s.pieces, 4-temp.length);
  assert.equal(s.level,level);
  assert.equal(b.stock(id).noDrop, !(mask&1) && s.pieces>=3);
  const cast = b.activate(99);
  if (!level) {
    assert.equal(cast.reason,'skill');
    continue;
  }
  const fx = b.snapshot();
  assert.equal(cast.ok,true);
  assert.equal(b.activate().reason,'cooldown');
  if (skills.aid.includes(id)) {
    assert(fx.speed>1 && fx.pack>0);
    assert(b.pickup(true).healed>0);
    assert.equal(b.pickup().reason,'pack');
  } else if (skills.jump.includes(id)) {
    assert(fx.jump>1 && fx.damage===1);
  } else if (skills.quake.includes(id)) {
    assert.equal(cast.targets,book.maxTargets);
    assert.equal(cast.damage,book.maxTargets*(120+40*(level-1)));
    assert(cast.knockback>0);
  } else {
    assert(fx.damage>1 && fx.speed>1);
  }
  b.advance(cast.active);
  assert.equal(b.snapshot().speed,1);
  assert.equal(b.snapshot().jump,1);
  assert.equal(b.snapshot().damage,1);
  b.advance(cast.cooldown-cast.active);
  assert.equal(b.activate(0).damage,0);
}
const b = make(regular);
const partial = make(regular);
partial.activate();
partial.hp = 110;
assert.equal(partial.pickup().reason, 'full');
assert.equal(partial.hp, 110);
assert.equal(partial.advance(6.9998).active, 0.001);
assert.equal(partial.advance(0.0002).active, 0);
assert.equal(b.respawn().reason,'alive');
assert.equal(b.stock('unknown').reason,'id');
assert.equal(b.death('A128').reason,'id');
assert.equal(b.advance(-1).reason,'time');
assert.equal(b.advance(Infinity).reason,'time');
assert.equal(b.activate(NaN).reason,'targets');
assert.equal(b.activate(-1).reason,'targets');
assert.equal(b.activate().ok,true);
assert.deepEqual(b.pickup(),{ok:true,ally:false,healed:40});
for (let i=0; i<140; i++) b.advance(.1);
assert.equal(b.activate().ok,true);
b.advance(11);
assert.equal(b.pickup().reason,'pack');
b.advance(3);
b.activate();
assert.equal(b.pickup().reason,'full');
assert.equal(b.pickup(true).healed,50);
assert.equal(b.snapshot().allyHP,100);
for (let i=0; i<3; i++) {
  assert.deepEqual(b.death('A127'),{ok:true,id:'A127',dropped:false,canRevive:i<2});
  assert.equal(b.death('A127').reason,'dead');
  assert.equal(b.activate().reason,'dead');
  assert.equal(b.snapshot().active,0);
  assert.equal(b.snapshot().pack,0);
  assert.equal(b.snapshot().hp,0);
  assert.equal(b.snapshot().revives,2-i);
  assert.equal(b.respawn().ok,i<2);
  assert.equal(b.snapshot().hp,i<2?100:0);
  assert.equal(b.snapshot().cooldown,14);
}
console.log('Gold loadouts',checks,'temporary masks',main.length*16,'skill and revive checks passed');

if (process.argv[2]) {
  const fd = fs.openSync(process.argv[2],'w');
  let count = 0;
  function record(ids,mode,opts,commands,auto=[]) {
    const b = new Bench(book,ids,mode,opts);
    const ops = commands.map(([name,...args]) => [name,args,b[name](...args)]);
    fs.writeSync(fd,JSON.stringify({ids,mode,opts,ops,auto})+'\n');
    count++;
  }
  for (const id of Object.keys(book.items)) for (const profile of profiles) {
    const auto=[id,4,profile];
    record(loadout(book,...auto),'challenge',{profile},[
      ['snapshot'],['stock',id],['stock',id,false],['activate',3],['snapshot'],
      ['death',id],['respawn'],['snapshot']
    ],auto);
  }
  for (const id of ['A127','A056','A057','A031']) for (const profile of profiles) {
    const ids = [id,'B009','C011','D009'];
    for (let mask=0;mask<16;mask++) {
      const temporary = ids.filter((key,i) => mask & (1<<i));
      record(ids,'challenge',{profile,temporary,allyHP:95,hp:10},[
        ['snapshot'],['activate',-2],['activate',9],['activate'],['snapshot'],
        ['pickup',true],['pickup'],['advance',.25],['advance',.75],['advance',9],['advance',10],
        ['activate',0],['pickup'],['snapshot'],['advance',20],['activate'],['advance',11],['pickup'],
        ['stock',id],['stock','A095',false],['stock','C011'],['stock','D009'],['stock','bad'],
        ['advance',-1],['respawn'],['death','A001'],['death',id],['death',id],['snapshot'],
        ['respawn'],['snapshot'],['death','C011'],['respawn'],['death','B009'],['respawn'],['snapshot']
      ]);
    }
  }
  for (const mode of book.modes) record(regular,mode,{hp:105,allyHP:-1},[
    ['snapshot'],['activate'],['pickup'],['pickup',true],['death','A127'],['snapshot'],['respawn']
  ]);
  for (const [ids, mode, opts] of bad)
    record(ids,mode,opts,[['snapshot'],['stock','A127'],['activate'],['respawn']]);
  fs.closeSync(fd);
  console.log('Exported',count,'cross-engine cases');
}

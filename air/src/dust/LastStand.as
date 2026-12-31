package dust {
    /**
     * Defender choices in classic mode once the team has earned the hero.
     * Someone who is cornered can take the blade. Other defenders keep
     * their guns while the nearby hero is drawing the attack.
     */
    public final class LastStand {
        private var next:Number=-1;
        public function LastStand() {}
        public function reset():void {next=-1;}
        public function step(m:Match):Fighter {
            if (m.ultimate || m.parkour || m.practice || !m.started || m.over>0 || m.strength<250) return null;
            if (next<0) next=m.clock+1.34;
            if (m.clock<next) return null;
            next=m.clock+.17;
            // Keep a gun line alongside the sword. The local player is
            // always free to press E, even after a bot has committed.
            for each (var hero:Fighter in m.units)
                if (hero.active && hero.hero && !hero.infected) return null;
            var best:Number=Infinity,chosen:Fighter=null;
            for each (var u:Fighter in m.units) {
                if (u==m.me || !u.active || u.infected || u.hero || u.stunned>0 ||
                    u.protect>0 || u.locked || !u.enemy || !u.pilot.visible) continue;
                var threat:Fighter=u.enemy;
                if (!threat.active || !threat.infected || threat.vanish>0 || threat.injection>0) continue;
                var d:Number=Match.distance(u.body,threat.body);
                if (d>(u.reload>0 || u.hp<90 ? 8.7 : 6.2) || !m.canSee(u.body,threat.body)) continue;
                var score:Number=d+(u.hp-100)*.037-(u.reload>0?1.85:0);
                if (score<best) {best=score;chosen=u;}
            }
            if (!chosen) return null;
            chosen.form(false,true,true);
            m.spatial(chosen,"surge",.42,.2);
            next=m.clock+8.35;
            return chosen;
        }
    }
}

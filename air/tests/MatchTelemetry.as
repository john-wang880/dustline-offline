package {
    import dust.*;
    /**
     * A read-only view of engagements. Deliberately kept out of the shipping
     * movie. Sample locomotion at 10 Hz, and count short actions per tick.
     * Stop at the last 45 seconds so the hero blades do not skew the report.
     */
    public final class MatchTelemetry {
        private var game:Match;
        private var life:Vector.<uint>, damage:Vector.<int>, incoming:Vector.<int>;
        private var near:Vector.<Boolean>, prevSlow:Vector.<Boolean>,sword:Vector.<Boolean>;
        private var interval:int;
        private var lastRival:Vector.<Fighter>;
        private var choiceTime:Vector.<int>;
        public var stats:Object;
        public function MatchTelemetry(match:Match,hz:int) {
            game=match;
            interval=Math.max(1,Math.round(hz/10));
            var n:int=game.units.length;
            lastRival=new Vector.<Fighter>(n,true);
            choiceTime=new Vector.<int>(n,true);
            life=new Vector.<uint>(n,true);
            damage=new Vector.<int>(n,true);
            incoming=new Vector.<int>(n,true);
            near=new Vector.<Boolean>(n,true);sword=new Vector.<Boolean>(n,true);
            prevSlow=new Vector.<Boolean>(n,true);
            stats={retargets:0,recentChanges:0,ladders:0,pursuit:0,retreat:0,high:0,atHeight:0,heightClaws:0,highShot:0,heroes:0,circle:0,heroStarts:0,heroHits:0,swordStarts:0,swordHits:0,lives:0,approaches:0,contacts:0,clawHits:0,clawStarts:0,shots:0,
                   alive:0,slowed:0,seen:0,exposed:0,crossfire:0,
                   searching:0,investigating:0,patrolling:0,blind:0,stationary:0,jumps:0,cover:0,
                   close:0,stuck:0,forward:0,starved:0,doses:0,leaders:0,guards:0,crowds:0,ownsPost:0};
        }
        public function step(tick:int):void {
            if (!game.started || game.remaining<45) return;
            var sample:Boolean=tick%interval==0;
            var f:Fighter,i:int;
            if (sample) {
                for (i=0;i<incoming.length;i++) incoming[i]=0;
                for each (f in game.units) {
                    if (f==game.me || !f.active || f.infected || !f.enemy || !f.enemy.active ||
                        !f.pilot.visible || !f.enemy.infected || f.reload>0 || f.melee) continue;
                    incoming[f.enemy.id]++;
                }
            }
            for each (f in game.units) {
                if (f==game.me) continue;
                i=f.id;
                if (life[i]!=f.incarnation) {
                    life[i]=f.incarnation;lastRival[i]=null;
                    sword[i]=near[i]=prevSlow[i]=false;
                    if (f.infected) {
                        stats.lives++;
                        if (f.alpha) stats.leaders++;
                    }
                    if (f.hero && !f.infected) stats.heroes++;
                    damage[i]=f.roundDamage;
                }
                if (!f.infected) {
                    if (f.attack>0 && f.attack==f.span && f.method=="shot") {
                        stats.shots++;
                        if (f.body.y>2.4) stats.highShot++;
                    }
                    if (f.hero) {
                        if (f.attack>0 && f.attack==f.span && f.method=="sword") stats.swordStarts++;
                        if (f.roundDamage>damage[i]) stats.swordHits++;
                        damage[i]=f.roundDamage;
                    }
                    if (!f.hero && f.active && sample && tick%(5*interval)==0) {
                        var neighbours:int=1;
                        for each (var peer:Fighter in game.units)
                            if (peer!=f && !peer.infected && peer.active && Match.distance(f.body,peer.body)<6)
                                neighbours++;
                        stats.guards++;
                        if (neighbours>=5) stats.crowds++;
                        if (f.postId!=-1 && Match.distance(f.body,f.post)<4.5) stats.ownsPost++;
                    }
                    continue;
                }
                if (f.attack>0 && f.attack==f.span && f.method=="claw") {
                    stats.clawStarts++;
                    if (f.body.y>2.4) stats.heightClaws++;
                    sword[i]=f.locked && f.locked.hero;
                    if (sword[i]) stats.heroStarts++;
                }
                if (f.roundDamage>damage[i]) {
                    stats.clawHits++;
                    if (sword[i]) stats.heroHits++;
                }
                damage[i]=f.roundDamage;
                if (f.injection==2) stats.doses++;
                if (f.active && f.body.launched) stats.jumps++;
                if (!f.active || !sample || f.injection>0) continue;
                stats.alive++;
                if (f.body.y>2.4) stats.atHeight++;
                if (f.body.climbing) stats.ladders++;
                if (f.slow>0) stats.slowed++;
                if (f.pilot.cover.active) stats.cover++;
                if (f.pilot.duel.side) stats.circle++;
                if (!f.enemy) {
                    stats.searching++;
                    if (f.senses.reason=="patrol") stats.patrolling++;
                    else if (f.senses.reason!="") stats.investigating++;
                }
                if (f.body.grounded && f.body.vx*f.body.vx+f.body.vz*f.body.vz<.09 && f.lifeAge>1.2) stats.stationary++;
                if (f.enemy && !f.pilot.visible && !f.locked) stats.blind++;
                if (incoming[i]>0) stats.exposed++;
                if (incoming[i]>1) stats.crossfire++;
                if (f.body.blocked && f.body.grounded && f.body.vx*f.body.vx+f.body.vz*f.body.vz<1) stats.stuck++;
                if (f.lifeAge>3 && !near[i]) stats.starved++;
                if (f.pilot.visible) stats.seen++;
                if (f.enemy && f.enemy.active && !f.enemy.infected) {
                    stats.pursuit++;
                    if (f.enemy!=lastRival[i]) {
                        if (lastRival[i]) {
                            stats.retargets++;
                            if (tick-choiceTime[i]<interval*8) stats.recentChanges++;
                        }
                        lastRival[i]=f.enemy;choiceTime[i]=tick;
                    }
                    var d:Number=Match.distance(f.body,f.enemy.body);
                    if (f.enemy.body.y-f.body.y>1.85) stats.high++;
                    if ((f.enemy.body.x-f.body.x)*f.body.vx+(f.enemy.body.z-f.body.z)*f.body.vz< -d*2.2)
                        stats.retreat++;
                    if (d<7 && f.pilot.visible && !prevSlow[i]) {
                        prevSlow[i]=true;stats.approaches++;
                    }
                    if (d<2 && f.pilot.visible) {
                        if (!near[i]) stats.contacts++;
                        near[i]=true;stats.close++;
                    }
                    if ((f.enemy.body.x-f.body.x)*f.body.vx+(f.enemy.body.z-f.body.z)*f.body.vz>d*2.8)
                        stats.forward++;
                }
            }
        }
    }
}

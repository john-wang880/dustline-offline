package dust {
    /**
     * Decisions for one match. Motor owns the physics and Match owns every
     * health change. The selected level affects planning and commitment,
     * without hidden multipliers on HP, run speed, weapon damage or reach.
     */
    public final class Tactics {
        public static const PREDICT:Array=[.28,1,1.12];
        public static const RECOVER:Array=[1.16,.86,.71];
        private static const THINK:Array=[1.72,1,.73];
        private static const RUSH_MIN:Array=[5.7,3.4,2.18];
        private static const RUSH_MAX:Array=[8.7,11.45,15.2];
        private var m:Match;
        public function Tactics(game:Match) { m=game; }

        private function choose(u:Fighter):Fighter {
            var enemy:Fighter=null,best:Number=1e6,p:Motor=u.body;
            var level:int=m.cfg.hunter;
            for each (var f:Fighter in m.units) {
                if (f.infected==u.infected || !f.active || f.vanish>0) continue;
                var q:Motor=f.body;
                var d:Number=Match.distance(p,q);
                var rank:Number=d+(f==u.enemy ? -1.75 : 0)+Math.max(0,f.protect)*5;
                var sight:Boolean=d<=37 && m.canSee(p,q);
                if (!sight) rank+=u.infected ? 4.3 : 14;
                if (u.infected) {
                    if (level>0) {
                        var same:int=0;
                        for each (var ally:Fighter in m.units)
                            if (m.cfg.coordination && ally!=u && ally.active && ally.infected && ally.enemy==f &&
                                (m.cfg.coordination==2 || Match.distance(ally.body,p)<6 && m.canSee(p,ally.body))) same++;
                        // Finish weak stragglers. Don't let an entire pack
                        // converge on one roof while its flank is undefended.
                        rank+=same*Math.min(3.25,d*.25);
                        if (f.hp<50) rank-=1.75;
                        if (level==2 && sight && d>3) {
                            var opening:Number=((q.x-p.x)*q.vx+(q.z-p.z)*q.vz)/d;
                            rank+=Math.max(-1.6,Math.min(1.6,opening*.24));
                            if (f.reload>0) rank-=1.15;
                        }
                    }
                } else if (sight) {
                    // A shield in arm's reach needs immediate attention.
                    // Distant enemies already shielded are lower priority.
                    if (f.alpha && f.skill>0) rank+=d<5.7 ? -2.1 : 2.6;
                    if (f.hp<=920 && d<7) rank-=3.1;
                    if (d<3.5 && f.protect<.35) rank-=6;
                    if (d>4 && d<21 && f.hp<f.maxHP*.38) rank-=1.55;
                    if (f.enemy && f.enemy.active && !f.enemy.infected && Match.distance(f.enemy.body,q)<4.2) rank-=2.3;
                }
                if (rank<best) {enemy=f;best=rank;}
            }
            return enemy;
        }

        public function step(u:Fighter,dt:Number):void {
            var b:Motor=u.body,level:int=m.cfg.hunter;
            u.pilot.hunter=level;
            if (u.stunned>0 || u.injection>0) {
                b.step(dt,0,0,0,false);
                return;
            }
            if (!m.started) {
                u.pilot.step(dt,u.post,4.92,m.team);
                if (b.vx*b.vx+b.vz*b.vz>.14) u.yaw=u.pilot.yaw;
                return;
            }
            // Never transfer an attack to someone who happens to walk into
            // the old rival's place or to the rival's newly respawned body.
            if (u.locked && (!u.locked.active || u.locked.incarnation!=u.lockedLife ||
                    u.locked.infected==u.infected)) {
                u.locked=null;u.delayed=0;u.check=0;
            }
            u.check-=dt;
            if (!u.locked && (u.check<=0 || !u.enemy || !u.enemy.active ||
                u.enemy.infected==u.infected || u.enemy.vanish>0)) {
                u.check=(.17+m.rand()*.22)*(u.infected ? THINK[level] : .85);
                u.enemy=choose(u);
            }
            var target:Fighter=u.locked || u.enemy;
            var speed:Number=u.infected ? (u.alpha?5.79:5.69) : u.hero?6.14:4.92;
            var traction:Number=u.slow>0 ? u.stride : 1;
            if (u.infected && u.recoverClaw>0 && b.grounded) traction=Math.min(traction,1-.69*CameraRig.smooth(0,.20,u.recoverClaw));
            speed*=traction;
            if (u.toxin>0) speed*=.48;
            if (u.skill>0 && u.infected && !u.alpha && u.recoverClaw<=0 && u.slow<=0) speed*=1.42;
            if (!target) {
                u.pilot.step(dt,null,speed,m.team);
                return;
            }
            var e:Motor=target.body;
            var d:Number=Match.distance(b,e);
            var gun:Object=m.bank.items[u.botCode];
            var able:Boolean=!u.hero && !u.infected;
            var shield:Boolean=target.alpha && target.skill>0;
            var closing:Number=((b.x-e.x)*e.vx+(b.z-e.z)*e.vz)/Math.max(d,.1);
            var canMount:Boolean=able && !shield && (gun.alt=="butt" || gun.alt=="bayonet") &&
                gun.impact && gun.impact.heavy && target.hp<=gun.impact.heavy[0]*u.scale*.01;
            var finish:Boolean=able && !shield && target.hp<=920*u.scale*.01 &&
                !canMount && d<(u.reload>0 ? 5.36 : 4.6) && target.protect<=.18;
            if (canMount && d>gun.reach+.38) {finish=d<4.35;canMount=false;}
            if (!u.locked && u.attack<=0) u.melee=finish;
            var cutting:Boolean=u.locked ? u.melee : finish;
            if (cutting && !shield) speed*=1.19;
            u.pilot.finisher=cutting ? 2.51 : 0;
            u.pilot.backpedal=cutting || u.reload>0 || d<7 && (shield || target.skill>0);
            if (u.locked && u.infected) speed*=.83;
            u.pilot.step(dt,e,speed,m.team);
            u.yaw=u.pilot.yaw;
            if (u.locked) {
                u.yaw=u.attackYaw;
                u.delayed-=dt;
                if (u.delayed<.000001) resolve(u);
                return;
            }
            if (u.infected && (u.alpha || u.slow<=0 && u.recoverClaw<=0) && d>RUSH_MIN[level] && d<RUSH_MAX[level] && Math.abs(b.y-e.y)<2 &&
                u.lifeAge>1.5 && u.cool<=0 && u.pilot.visible && (level==2 || m.rand()<dt*(level==0?.53:1.12))) {
                u.rush(m.cfg);
                m.spatial(u,"roar",.28,.46);
            }
            if (u.reload>0 && u.attack<=0) {
                u.reload-=dt;
                if (u.reload<=0) u.ammo=gun.stats.stock;
            }
            if (able && u.reload<=0 && u.ammo<gun.stats.stock*.31 &&
                !u.pilot.visible && d>10 && u.attack<=0) u.reload=Math.max(.85,Number(gun.stats.reload));
            if (!u.pilot.visible || u.rest>.000001 || target.vanish>0 || target.protect>.15) return;
            if (u.infected || u.hero || finish || canMount) {
                var radius:Number=u.infected ? 1.79 : u.hero ? 3.01 : canMount ? gun.reach-.12 : 2.82;
                if (!u.infected && closing>1) radius+=Math.min(.92,closing*.18);
                if (d>radius) {
                    if (u.infected || u.hero || !shield && !canMount) return;
                } else {
                    startAttack(u,target,d,finish,canMount,gun);
                    return;
                }
            }
            if (target.protect>0 || u.reload>0 || d>37 || !m.canSee(b,e)) return;
            shoot(u,target,gun,d);
        }

        private function startAttack(u:Fighter,f:Fighter,d:Number,drawn:Boolean,mounted:Boolean,gun:Object):void {
            var b:Motor=u.body,e:Motor=f.body,level:int=m.cfg.hunter;
            u.melee=drawn;
            u.heavy=!u.infected || f.hero || (d<1.18 && m.rand()<.55);
            u.method=u.infected ? "claw" : u.hero ? "sword" : mounted ? gun.alt : "knife";
            u.wind=u.infected ? (u.heavy?.205:1/6) : u.hero ? .27 : mounted ? gun.mount[0] : .25;
            u.delayed=u.wind;
            u.span=u.attack=u.infected ? (u.heavy?.57:.46) : u.hero ? .73 : mounted ? gun.mount[1] : .66;
            u.rest=u.infected ? RECOVER[level]-(u.alpha?.04:0) : u.span;
            var lead:Number=d>.9 ? u.wind*(u.infected ? PREDICT[level] : .7) : 0;
            u.yaw=u.attackYaw=Math.atan2(b.x-e.x-e.vx*lead,b.z-e.z-e.vz*lead);
            u.locked=f;u.lockedLife=f.incarnation;
            m.spatial(u,u.infected ? "claw" : mounted ? (gun.alt=="butt"?"bash":"lunge") : "hew",.34,.06);
        }
        private function resolve(u:Fighter):void {
            var f:Fighter=u.locked;
            u.locked=null;u.delayed=0;
            if (u.infected && !m.practice) {u.recoverClaw=.58;if (!u.alpha) u.skill=0;}
            if (!f || !f.active || f.incarnation!=u.lockedLife || f.infected==u.infected || f.protect>0) return;
            var b:Motor=u.body,e:Motor=f.body;
            var angle:Number=Math.atan2(b.x-e.x,b.z-e.z);
            var gun:Object=m.bank.items[u.botCode];
            var reach:Number=u.infected ? 1.83 : u.hero ? 3.29 : u.melee ? 2.96 : gun.alt=="bayonet" ? gun.reach : gun.reach+.12;
            if (Match.distance(b,e)>reach || Math.cos(angle-u.attackYaw)<.55 || !m.canSee(b,e)) return;
            if (u.infected) m.scratch(u,f,u.heavy);
            else {
                var power:Number=u.hero ? 3030 : u.melee ? 920 : gun.impact.heavy[0];
                var label:String=u.hero ? "英雄剑" : u.melee ? "战术短刀" : gun.action;
                m.damage(u,f,power,true,false,label);
            }
        }
        private function shoot(u:Fighter,target:Fighter,item:Object,d:Number):void {
            var s:Object=item.stats,b:Motor=u.body,e:Motor=target.body;
            u.melee=false;u.yaw=Math.atan2(b.x-e.x,b.z-e.z);
            u.method="shot";u.wind=0;u.heavy=false;
            u.attack=u.span=.175;
            u.rest=Math.max(.061,Number(s.period));
            if (--u.ammo<=0) u.reload=Math.max(.85,Number(s.reload));
            else if (m.rand()<.09) u.rest+=m.rand()*.31;
            m.spatial(u,"distant",.23,.055);
            var lateral:Number=Math.abs(e.vx*Math.cos(u.yaw)-e.vz*Math.sin(u.yaw));
            var rate:Number=item.family=="狙击" ? .515+.006*d : .898-.0172*d;
            if (item.family=="冲锋") rate+=.04-.006*d;
            if (item.family=="霰弹") rate+=.048-.012*d;
            if (m.rand()<Math.max(.15,Math.min(.91,rate-.022*lateral))) {
                var head:Boolean=m.rand()<(item.family=="狙击"?.193:.127);
                var power:Number=Number(s.damage);
                var hits:int=s.pellets>1 ? Math.max(1,Math.round(s.pellets*(.7+.3*m.rand())*Math.max(.28,1-d*.038))) : 1;
                power=power*(hits-1)+(head?Number(item.impact.base[1])/Math.max(1,int(s.pellets)):power);
                m.damage(u,target,Math.round(power),false,head,item.name);
            }
        }
    }
}

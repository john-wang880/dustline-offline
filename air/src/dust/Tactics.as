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
        private static const RUSH_MAX:Array=[8.7,13.8,15.2];
        private var m:Match;
        public function Tactics(game:Match) { m=game; }

        private function choose(u:Fighter):Fighter {
            var enemy:Fighter=null,best:Number=1e6,p:Motor=u.body;
            var level:int=m.cfg.hunter;
            var sentry:Boolean=!u.infected && !u.hero;
            var alerted:Fighter=sentry ? m.defense.warning(u) : null;
            var reach:Number=sentry && m.bank.items[u.botCode].family=="狙击" ? 36 : 25.5;
            var fx:Number=-Math.sin(u.yaw),fz:Number=-Math.cos(u.yaw);
            for each (var f:Fighter in m.units) {
                if (f.infected==u.infected || !f.active || f.vanish>0) {
                    u.senses.forget(f);
                    continue;
                }
                var q:Motor=f.body;
                var d:Number=Match.distance(p,q);
                var rank:Number=d+(f==u.enemy ? -1.75 : 0)+Math.max(0,f.protect)*5;
                // Riflemen hear nearby footsteps. Farther away they need a
                // forward sight line, not a global view through their backs.
                if (sentry && d>6.5) {
                    var alignment:Number=fx*(q.x-p.x)+fz*(q.z-p.z);
                    var cone:Number=reach>30 ? .52 : .25;
                    if (u.attack>0 && u.method=="shot") cone+=.15;
                    if (d>reach || (f!=u.enemy && f!=alerted && alignment<cone*d)) continue;
                }
                var sight:Boolean=d<=37 && m.canSee(p,q);
                if (!sight) {
                    if (!sentry) u.senses.listen(m,u,f,d);
                    continue;
                }
                if (!sentry) u.senses.sight(m,u,f);
                if (u.infected) {
                    if (level>0) {
                        var same:int=0;
                        for each (var ally:Fighter in m.units)
                            if (m.cfg.coordination && ally!=u && ally.active && ally.infected && ally.enemy==f &&
                                (m.cfg.coordination==2 || Match.distance(ally.body,p)<6 && m.canSee(p,ally.body))) same++;
                        // Finish weak stragglers. Don't let an entire pack
                        // converge on one roof while its flank is undefended.
                        rank+=same*Math.min(3.25,d*.25);
                        rank+=opportunity(u,f,d,level);
                        if (level==2 && d>3.35 && f!=u.enemy) {
                            // A sudden U-turn wastes the current stride.
                            // Preserve the approach to a ladder or a box,
                            // but let an immediate threat take priority.
                            var speed2:Number=p.vx*p.vx+p.vz*p.vz;
                            if (speed2>2.25) {
                                var dir:Number=(p.vx*(q.x-p.x)+p.vz*(q.z-p.z))/(Math.sqrt(speed2)*d);
                                rank+=Math.max(0,.8-dir)*1.4;
                            }
                            if (u.enemy && (p.climbing || !p.grounded)) rank+=2.15;
                        }
                        if (d>2.68 && f.protect<=0)
                            rank-=u.senses.preference(f,m.clock,level);
                    }
                } else {
                    // A shield in arm's reach needs immediate attention.
                    // Distant enemies already shielded are lower priority.
                    if (f==alerted && d<13 && d>3.5) rank-=1.27;
                    if (f.alpha && f.skill>0) rank+=d<5.7 ? -2.1 : 2.6;
                    if (f.hp<=920 && d<7) rank-=3.1;
                    if (d<3.5 && f.protect<.35) rank-=6;
                    if (d>4 && d<21 && f.hp<f.maxHP*.38) rank-=1.55;
                    if (f.enemy && f.enemy.active && !f.enemy.infected && Match.distance(f.enemy.body,q)<4.2) rank-=2.3;
                }
                if (rank<best) {enemy=f;best=rank;}
            }
            return u.senses.keep(m,u,enemy) ? null : enemy;
        }

        // Compare openings a single hunter can see. Do not use a defended
        // post's assignment, the local player's inputs, or out-of-sight HP.
        private function opportunity(u:Fighter,f:Fighter,d:Number,level:int):Number {
            if (d<=2.68) return -5.6;
            var p:Motor=u.body,q:Motor=f.body;
            var dx:Number=(q.x-p.x)/d,dz:Number=(q.z-p.z)/d;
            var speed:Number=dx*q.vx+dz*q.vz;
            var facing:Number=Math.sin(f.yaw)*dx+Math.cos(f.yaw)*dz;
            var score:Number=Math.max(-1.75,Math.min(1.75,speed*.31));
            if (f.hp<=56) score-=1.9;
            if (d<4.6) return score;
            if (f.hero) return score+1.8;
            if (f.reload>.22 || f==m.me && m.arms.action=="reload") score-=2.65;
            if (facing<-.17) score-=1.86;
            if (q.grounded && q.y>p.y+.88) score+=Math.min(3.8,(q.y-p.y)*.96);
            var guards:int=0;
            for each (var other:Fighter in m.units) {
                if (!other.active || other.infected || other==f || other.hero ||
                    other.reload>.3 || other.vanish>0) continue;
                var r:Motor=other.body;
                var x:Number=q.x-r.x,z:Number=q.z-r.z;
                if (x*x+z*z>56.25 || Math.abs(q.y-r.y)>2.24) continue;
                if ((p.x-r.x)*Math.sin(other.yaw)+(p.z-r.z)*Math.cos(other.yaw)>d*.21) continue;
                if (!m.canSee(p,r)) continue;
                if (++guards==2) break;
            }
            score+=guards*(level==2?2.6:1.87);
            return score*Math.min(1,(d-3.2)*.42)*(level==2?1:.81);
        }

        // Strike a crossing defender as the paths meet. This changes the
        // start of a swing only. Resolve still tests the same reach, arc,
        // life, visibility and immunity at the actual frame of contact.
        private function intercept(b:Motor,e:Motor,d:Number,level:int):Number {
            if (!level || d<1.7 || d>3.52) return level==0?1.79:1.94;
            var x:Number=b.x-e.x,z:Number=b.z-e.z;
            var inward:Number=(x*(e.vx-b.vx)+z*(e.vz-b.vz))/d;
            var lead:Number=Math.min(level==2?1.48:1.18,Math.max(-.24,inward*(level==2?.152:.121)));
            return 1.94+lead;
        }

        // The tactical blade must be drawn. A stock or bayonet stays on
        // the held rifle, so it can be used without changing weapons. Never
        // cancel a committed contact just to start a different animation.
        private function equip(u:Fighter,blade:Boolean,gun:Object):void {
            if (u.melee==blade || u.equipping>0 || u.locked || u.attack>0 && u.method!="shot") return;
            u.melee=blade;u.attack=u.wind=0;u.method="";
            u.equipLength=u.equipping=blade?.37:Math.max(.16,Number(gun.t[0]));
            if (blade) m.spatial(u,"unsheathe",.22,.10);
        }

        public function step(u:Fighter,dt:Number):void {
            var b:Motor=u.body,level:int=m.cfg.hunter;
            u.pilot.hunter=level;u.pilot.coordination=m.cfg.coordination;
            u.pilot.warded=u.guarded;
            if (u.stunned>0 || u.injection>0) {
                b.step(dt,0,0,0,false);
                return;
            }
            if (u.pulse.charge>0) {u.pulse.bot(m,u,dt);return;}
            if (!m.started) {
                u.pilot.step(dt,u.post,4.92,m.team);
                if (b.vx*b.vx+b.vz*b.vz>.14) u.yaw=u.pilot.yaw;
                else if (!u.starter && b.grounded && u.postId!=-1) m.defense.scan(u,dt);
                return;
            }
            // Never transfer an attack to someone who happens to walk into
            // the old rival's place or to the rival's newly respawned body.
            if (u.locked && (!u.locked.active || u.locked.incarnation!=u.lockedLife ||
                    u.locked.infected==u.infected)) {
                u.locked=null;u.delayed=0;u.check=0;
            }
            u.check-=dt;
            if (!u.locked && (u.check<=0 || u.enemy && (!u.enemy.active ||
                u.enemy.infected==u.infected || u.enemy.vanish>0))) {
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
            var gun:Object=m.bank.items[u.botCode];
            var able:Boolean=!u.hero && !u.infected;
            // Reload continues after a target dies or moves behind cover.
            if (able && !u.melee && u.equipping<=0 && u.reload>0 && u.attack<=0 && !u.locked) {
                u.reload-=dt;
                if (u.reload<=0) u.ammo=gun.stats.stock;
            }
            if (target && !u.locked && !m.canSee(b,target.body)) {
                // Lose live tracking on the first occluded tick. Keep the
                // location last observed, then check again on the next scan.
                target=u.enemy=null;
                u.check=Math.min(u.check,.09);
            }
            if (!target) {
                u.pilot.duel.reset();
                if (able) equip(u,false,gun);
                var home:Motor=able ? (u.postId!=-1 ? u.post : null) : u.senses.trail(m,u);
                u.pilot.finisher=0;u.pilot.backpedal=false;
                u.pilot.step(dt,home,speed,m.team);
                u.pilot.visible=false;
                if (home) {
                    if (able && !u.melee && u.equipping<=0 && u.attack<=0 && u.reload<=0 && u.ammo<gun.stats.stock*.54)
                        u.reload=Math.max(.85,Number(gun.stats.reload));
                    if (b.vx*b.vx+b.vz*b.vz>.52) u.yaw=u.pilot.yaw;
                    else m.defense.scan(u,dt);
                }
                u.aim.reset();
                return;
            }
            if (u.infected && !u.locked) u.senses.focus(target,m.clock);
            if (!able && !u.locked) {u.senses.pursue(target);u.senses.sight(m,u,target);}
            var e:Motor=target.body;
            var d:Number=Match.distance(b,e);
            var shield:Boolean=target.alpha && target.skill>0;
            var closing:Number=((b.x-e.x)*e.vx+(b.z-e.z)*e.vz)/Math.max(d,.1);
            var canMount:Boolean=able && !u.melee && !shield && Arsenal.hasBladeOrStock(gun.alt) &&
                gun.impact && gun.impact.heavy && target.hp<=gun.impact.heavy[0]*m.strength*.01;
            var finish:Boolean=able && !shield && target.hp<=920*m.strength*.01 &&
                !canMount && d<(u.reload>0 ? 5.36 : 4.6) && target.protect<=.18;
            if (canMount) {
                // A long stock swing and a short knife have different reach
                // and damage. Hold the gun while the target is still closing.
                var leadIn:Number=Math.min(.92,Math.max(0,closing)*.18);
                canMount=d<=gun.reach+Math.max(.38,leadIn);
            }
            // One fighter closes in. A partner stays on the gun to cover
            // the recovery, unless the threat is already at arm's length.
            if (able && !u.melee && !u.locked && (finish || canMount) && d>2.32 &&
                m.defense.committed(u,target)) finish=canMount=false;
            if (able) {
                // Avoid drawing and stowing repeatedly at a distance threshold.
                if (u.melee && !shield && target.hp<=920*m.strength*.01 && d<5.7) finish=true;
                equip(u,finish,gun);
            }
            var cutting:Boolean=able && u.melee;
            if (cutting && !shield) speed*=1.19;
            // A reloading rifleman ordinarily retreats, but once the stock
            // or bayonet is committed the retreat must not make his own
            // stationary target leave the contact volume before impact.
            var bracing:Boolean=able && !cutting && (canMount ||
                u.attack>0 && Arsenal.hasBladeOrStock(u.method));
            u.pilot.finisher=bracing ? gun.reach-.34 : cutting ? 2.51 : 0;
            // Back away from a charging claw, not from a motionless
            // victim. Keep the commitment until the contact test.
            u.pilot.backpedal=!bracing && (cutting ? !u.locked && (closing>1 || d<.86) :
                u.reload>0 || d<7 && (shield || target.skill>0));
            if (u.locked && u.infected) speed*=.83;
            var armed:Boolean=target==m.me ? m.arms.isGun : !target.melee && target.reload<=0;
            var facing:Number=Math.sin(target.yaw)*(e.x-b.x)+Math.cos(target.yaw)*(e.z-b.z);
            var firing:Boolean=target==m.me ? m.arms.isGun && m.arms.shotAge<.21 :
                target.method=="shot" && target.attack>0;
            var faced:Boolean=level==2 && armed && facing>.926*d;
            u.pilot.threatened=u.infected && !target.hero && (u.slow>0 || faced || firing);
            u.pilot.inLane=u.infected && !target.hero && !u.locked && !u.guarded &&
                u.recoverClaw<=0 && facing>.958*d && (firing || faced && facing>.991*d);
            if (u.infected && level==2 && target.hero && !u.locked && !u.guarded &&
                    u.slow<=0 && u.recoverClaw<=0 && d<6) {
                var raised:Boolean=target==m.me ? m.arms.cutting : target.attack>0;
                u.pilot.duel.observe(m.clock,u.id,target,d,facing/Math.max(.01,d),raised);
            } else u.pilot.duel.reset();
            u.pilot.step(dt,e,speed,m.team);
            if (able && !u.locked) u.aim.follow(u,target,dt,d,u.pilot.visible);
            else u.yaw=u.pilot.yaw;
            if (u.locked) {
                u.yaw=u.attackYaw;
                var previous:Number=u.delayed;
                u.delayed-=dt;
                if (!u.infected && previous>.103 && u.delayed<=.103) {
                    var rushSound:String=u.method=="butt"?"bash":u.method=="saber"?"jump_arc":
                        u.method=="bayonet"?"lunge":u.method=="fang"?"swing":"steel_swish";
                    m.spatial(u,rushSound,.42,.048);
                }
                if (u.delayed<.000001) resolve(u);
                return;
            }
            if (u.infected && u.cool<=0 && u.pilot.visible && useSkill(u,target,d,dt,level)) {
                u.rush(m.cfg);
                m.spatial(u,"roar",.28,.46);
            }
            if (able && (u.equipping>0 || cutting!=finish)) return;
            if (able && !cutting && u.reload<=0 && u.ammo<gun.stats.stock*.31 &&
                !u.pilot.visible && d>10 && u.attack<=0) u.reload=Math.max(.85,Number(gun.stats.reload));
            if (!u.pilot.visible || u.rest>.000001 || target.vanish>0 || target.protect>.15) return;
            if (u.ascended && u.alpha && u.pulse.prepare(m,u,target)) return;
            if (able && !u.aim.onTarget) return;
            if (u.infected || u.hero || finish || canMount) {
                var radius:Number=u.infected ? intercept(b,e,d,level) : u.hero ? 3.01 : canMount ? gun.reach-.12 : 2.82;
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

        private function useSkill(u:Fighter,t:Fighter,d:Number,dt:Number,level:int):Boolean {
            // A shield is useful while crossing a firing lane, even when
            // bullets are already landing. The shield never modifies pace.
            if (u.alpha && level>0 && u.lifeAge>.22 && d<19 &&
                (u.hit>0 || u.slow>0 || t.enemy==u && d<10 && t.reload<=0)) return true;
            if (d<RUSH_MIN[level] || d>RUSH_MAX[level] || Math.abs(u.body.y-t.body.y)>2 ||
                u.lifeAge<(level==0?1.5:.48)) return false;
            if (!u.alpha && (u.slow>0 || u.recoverClaw>0)) return false;
            // Save the three-second sprint for a close lane. A visible
            // reloading or retreating gunner merits an earlier sprint.
            if (!u.alpha && level==2 && d>9.35 && !t.hero) {
                var busy:Boolean=t==m.me?m.arms.action=="reload":t.reload>0;
                var movingAway:Number=((t.body.x-u.body.x)*t.body.vx+
                    (t.body.z-u.body.z)*t.body.vz)/Math.max(.1,d);
                if (!busy && movingAway<2.8) return false;
            }
            if (level==2) return true;
            if (level==0) return m.rand()<dt*.53;
            return t.reload>0 || (u.body.grounded && m.rand()<dt*2.7);
        }
        private function startAttack(u:Fighter,f:Fighter,d:Number,drawn:Boolean,mounted:Boolean,gun:Object):void {
            var b:Motor=u.body,e:Motor=f.body,level:int=m.cfg.hunter;
            // Commit to a heavy claw when the victim is uninjured, or when
            // its longer reach is needed. Quick claws finish wounded victims.
            var heavy:Boolean=!u.infected || f.hero || d>1.79 || (level==0 ?
                d<1.18 && m.rand()<.55 : !m.cfg.infect && f.hp>(u.alpha?75:56));
            // Only delay an uncommitted hard-mode claw. The existing range,
            // view, cooldown and contact tests still govern every attack.
            if (u.infected && level==2 && !m.practice && d>1.32 &&
                ClawLead.score(b,e,heavy,u.slow>0,!u.alpha && u.skill>0)>=ClawLead.DEFER) return;
            u.melee=drawn;u.heavy=heavy;
            u.method=u.infected ? "claw" : u.hero ? "sword" : mounted ? gun.alt : "knife";
            u.wind=u.infected ? (u.heavy?.205:1/6) : u.hero ? .27 : mounted ? gun.mount[0] : .25;
            u.delayed=u.wind;
            u.span=u.attack=u.infected ? (u.heavy?.57:.46) : u.hero ? .73 : mounted ? gun.mount[1] : .66;
            u.rest=u.infected ? RECOVER[level]-(u.alpha?.04:0) : u.span;
            var lead:Number=d>.9 ? u.wind*(u.infected ? PREDICT[level] : .7) : 0;
            // Account for our own lateral travel as well as the target's.
            var drift:Number=u.infected && level>0 ? lead*.61 : 0;
            u.yaw=u.attackYaw=Math.atan2(b.x-e.x-e.vx*lead+b.vx*drift,b.z-e.z-e.vz*lead+b.vz*drift);
            u.locked=f;u.lockedLife=f.incarnation;
            m.spatial(u,u.infected ? "claw" : mounted ? (gun.alt=="butt"?"strap":"flick") : "steel_mass",
                u.infected?.34:.23,.054);
        }
        private function resolve(u:Fighter):void {
            var f:Fighter=u.locked;
            u.locked=null;u.delayed=0;
            if (u.infected && !m.practice) {u.recoverClaw=.58;if (!u.alpha) u.skill=0;}
            if (!f || !f.active || f.incarnation!=u.lockedLife || f.infected==u.infected || f.protect>0) return;
            var b:Motor=u.body,e:Motor=f.body;
            var angle:Number=Math.atan2(b.x-e.x,b.z-e.z);
            var gun:Object=m.bank.items[u.botCode];
            var reach:Number=u.infected ? (u.heavy?2.10:1.82) : u.hero ? 3.29 : u.melee ? 2.96 : gun.alt=="bayonet" ? gun.reach : gun.reach+.12;
            if (Match.distance(b,e)>reach || Math.cos(angle-u.attackYaw)<.55 || !m.canSee(b,e)) return;
            if (u.infected) {
                if (m.scratch(u,f,u.heavy) && f!=m.me) m.spatial(f,"bite",.38,.07);
            } else {
                var power:Number=u.hero ? 3030 : u.melee ? 920 : gun.impact.heavy[0];
                var label:String=u.hero ? "英雄剑" : u.melee ? "战术短刀" : gun.action;
                if (m.damage(u,f,power,true,false,label)) {
                    var cue:String=u.hero || u.melee ? "hew_bite" : u.method=="butt"?"bash":"pierce";
                    m.spatial(f,cue+(f.active?"":"_finish"),.58,.055);
                }
            }
        }
        private function shoot(u:Fighter,target:Fighter,item:Object,d:Number):void {
            var s:Object=item.stats;
            u.melee=false;
            u.method="shot";u.wind=0;u.heavy=false;
            u.attack=u.span=.175;
            var rate:Number=u.aim.chance(u,target,item,d);
            var critical:Number=u.aim.headChance(item);
            u.aim.fire(u,item,d);
            if (--u.ammo<=0) u.reload=Math.max(.85,Number(s.reload));
            m.spatial(u,"distant",.23,.055);
            Crossfire.fire(m,u,target,item,d,rate,critical);
        }
    }
}

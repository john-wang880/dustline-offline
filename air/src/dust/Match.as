package dust {
    /** Simulation owns health, contact tests, movement and scoring. Rendering is
     * a pure consumer of this state, even on a missed or delayed display frame. */
    public final class Match {
        public var map:Levels,cfg:Settings,bank:Archive,audio:AudioBus,controls:Controls;
        public var world:CollisionWorld=new CollisionWorld(),nav:BotNav;
        public var units:Vector.<Fighter>=new Vector.<Fighter>(),me:Fighter,watched:Fighter;
        public var team:Array=[],poses:Array=[],drops:Array=[],events:Array=[],popups:Array=[],bursts:Array=[];
        public var arms:Arsenal,cam:CameraRig;
        public var clock:Number=0,elapsed:Number=0,remaining:Number=180,roundNo:int=0;
        public var humanWins:int=0,mutantWins:int=0,humans:int=0,mutants:int=0;
        public var complete:Boolean=false,won:Boolean=false,started:Boolean=false,finale:Boolean=false;
        public var ultimate:Boolean,parkour:Boolean,practice:Boolean,over:Number=0;
        public var message:String="",tagline:String="",toast:Number=0;
        public var combo:Number=0,award:String="",comboCount:int=0,blade:Number=0,impact:Number=0,bodyFlash:Number=0;
        public var lastHit:int=0,hitHead:Boolean=false,hitKill:Boolean=false,hurt:Number=0,redAngle:Number=0;
        public var serum:Boolean=true,dose:Number=0,injection:Number=0,strength:int=100,earned:int=0;
        public var drill:int=0,platform:int=0,best:int=0,attempts:int=0,runTime:Number=0,record:Number=0;
        public var cue:String="",cueTime:Number=0,quiet:Boolean=false,autoTest:Boolean=false;
        public var lastClaw:Number=-5,lastDeath:Number=-5,enemyDir:Number=0;
        public var hitTarget:Fighter;
        public var particleSeed:int=41;
        private var nextDrop:Number=16,stepLength:Number=0,waiting:Boolean=false;
        private var seed:uint=0;
        public function Match(level:Levels,prefs:Settings,assets:Archive,sound:AudioBus,input:Controls,lock:uint=0) {
            map=level;cfg=prefs;bank=assets;audio=sound;controls=input;seed=lock ? lock : (Math.random()*1000000+1);
            world.load(map.boxes,map.stairs,map.ladders);
            nav=new BotNav(world,map.gaps,map.drills);
            ultimate=cfg.mode==0;parkour=cfg.mode==2;practice=cfg.mode==3;
            var n:int=practice ? 2 : parkour ? 1 : cfg.count;
            for (var i:int=0;i<n;i++) units.push(new Fighter(i,world,nav));
            me=watched=units[0];cam=new CameraRig(this);arms=new Arsenal(this);
            start();
        }
        public function rand():Number {
            seed=uint(1664525*seed+1013904223);
            return seed/4294967296.0;
        }
        public static function distance(a:Motor,b:Motor):Number {
            var dx:Number=a.x-b.x,dz:Number=a.z-b.z,dy:Number=a.y-b.y;
            return Math.sqrt(dx*dx+dy*dy+dz*dz);
        }
        public function canSee(a:Motor,b:Motor):Boolean {
            var x:Number=b.x-a.x,z:Number=b.z-a.z,y:Number=b.chestY-a.eyeY;
            var d:Number=Math.sqrt(x*x+y*y+z*z);
            return d<.1 || world.raycast(a.x,a.eyeY,a.z,x/d,y/d,z/d,d)>=d-.05;
        }
        public function say(text:String,detail:String="",life:Number=1.85):void {
            message=text;tagline=detail;toast=life;
        }
        public function hint(text:String,life:Number=1.45):void {cue=text;cueTime=life;}
        private function place(u:Fighter,spot:Object):void {
            u.body.reset(spot.x,spot.y+.018,spot.z);
            u.yaw=Number(spot.yaw);
            if (u==me) cam.reset(u.yaw);
        }
        private function respawn(u:Fighter):void {
            var bestScore:Number=-1e9,candidate:Object,rank:Number;
            for (var j:int=0;j<8;j++) {
                var sp:Object=map.spawns[int(rand()*map.spawns.length)];
                rank=rand()*4;
                for each (var other:Fighter in units) if (other!=u && other.active) {
                    var x:Number=other.body.x-sp.x,z:Number=other.body.z-sp.z;
                    var d:Number=x*x+z*z;
                    if (d<4) rank-=50;
                    if (d<36 && other.infected!=u.infected) rank-=12;
                }
                if (rank>bestScore) {bestScore=rank;candidate=sp;}
            }
            place(u,candidate);
            if (u==me) {watched=me;arms.reset(false);cam.reset(u.yaw);}
        }
        private function choosePosts():void {
            var used:Array=[];
            for each (var u:Fighter in units) if (u!=me) {
                if (u.marked) continue;
                var record:Number=1e9,best:int=0;
                for (var j:int=0;j<map.posts.length;j++) {
                    var p:Array=map.posts[j];
                    var dx:Number=p[0]-u.body.x,dz:Number=p[2]-u.body.z;
                    var rank:Number=Math.sqrt(dx*dx+dz*dz)+rand()*6-1.15*p[1]+(used[j] ? Number(used[j])*17 : 0);
                    if (rank<record) {record=rank;best=j;}
                }
                used[best]=used[best] ? used[best]+1 : 1;
                p=map.posts[best];
                u.post.reset(p[0],p[1]+.01,p[2]);
            }
            // Do not let a chosen carrier queue in the middle of a firing
            // line during the warm-up. They still walk there in real time.
            var assigned:Array=[];
            for each (u in units) if (u!=me && u.marked) {
                var goal:Object=null,score:Number=-1e9;
                for each (var home:Object in map.spawns) {
                    var separation:Number=30;
                    dx=home.x-u.body.x;dz=home.z-u.body.z;
                    var travel:Number=Math.sqrt(dx*dx+dz*dz);
                    for each (var peer:Fighter in units) if (!peer.marked || assigned.indexOf(peer)>=0) {
                        var ref:Motor=peer==me?peer.body:peer.post;
                        dx=home.x-ref.x;dz=home.z-ref.z;
                        separation=Math.min(separation,Math.sqrt(dx*dx+dz*dz));
                    }
                    rank=Math.min(16,separation)-travel*.12+rand()*2.4;
                    if (rank>score) {goal=home;score=rank;}
                }
                u.post.reset(goal.x,goal.y+.01,goal.z);assigned.push(u);
            }
        }
        public function start():void {
            roundNo++;elapsed=0;remaining=180;nextDrop=17;
            started=practice||parkour;finale=complete=won=waiting=false;over=0;
            strength=100;earned=0;serum=cfg.serum;dose=injection=0;
            toast=combo=blade=impact=bodyFlash=hurt=cueTime=0;
            comboCount=0;lastHit=0;watched=me;
            events.length=drops.length=popups.length=bursts.length=0;
            var order:Array=[],i:int,j:int,p:int;
            for (i=1;i<map.spawns.length;i++) order.push(i);
            for (i=order.length-1;i>0;--i) {
                j=int(rand()*(i+1));p=order[i];order[i]=order[j];order[j]=p;
            }
            var racks:Array=[
                ["A003","A006","A008","A009","A004","A053","A016","A043","A006","A010","A011"],
                ["A033","A080","A020","A008","A043","A053","A113","A046","A078","A004","A051"],
                ["A113","A120","A069","A080","A097","A093","A117","A078","A121","A084","A071"]
            ];
            var list:Array=racks[cfg.difficulty];
            for each (var u:Fighter in units) {
                u.form(false);u.marked=false;u.clawed=0;u.roundPoints=0;u.roundDamage=0;
                u.chain=0;u.botCode=list[(u.id*5+roundNo*3)%list.length];
                u.ammo=bank.items[u.botCode].stats.stock;
                place(u,map.spawns[u.id==0 ? 0 : order[u.id-1]]);
            }
            if (!parkour && !practice) {
                var first:int=cfg.side==1 ? 0 : cfg.side==0 ? int(rand()*(units.length-1))+1 : int(rand()*units.length);
                var second:int=first;
                while (second==first) second=int(rand()*(units.length-1))+1;
                units[first].marked=units[second].marked=true;
                choosePosts();
                say(me.marked ? "你被选为母体" : "抢占据点", "15 秒后变异    ·    B 打开背包",2.8);
                for (i=0;i<map.ammo.length;i++) drops.push({p:map.ammo[i],timer:0,gold:false});
                for (i=0;i<map.cache.length;i++) drops.push({p:map.cache[i],timer:35+rand()*30,gold:true});
                audio.play("start",.64);
            }
            arms.reset(true);
            if (parkour) training(cfg.drill);
            if (practice) {duel();arms.select(2,true);say("近战对练","右键重刀    ·    T 重置目标    ·    B 配装",2.8);}
            tally();
        }
        public function training(index:int):void {
            if (!map.drills.length) return;
            if (index!=drill) {record=0;best=0;}
            drill=(index+map.drills.length)%map.drills.length;
            var line:Object=map.drills[drill];
            var s:Array=line.start;
            me.body.reset(s[0],s[1],s[2]);cam.reset(0);
            me.yaw=0;platform=0;runTime=0;attempts=0;
            if (line.heights[0]>1.55) arms.select(2,true);
            say(line.title,line.hint,2.2);
        }
        public function duel():void {
            var a:Array=map.gallery.length ? map.gallery[0] : map.start[0];
            var target:Fighter=units[1];
            me.body.reset(a[0],a[1]+.018,a[2]+2.1);
            cam.reset(0);cam.pitch=-.13;
            target.form(true,false,false,360);target.protect=0;
            target.body.reset(a[0],a[1]+.015,a[2]+.09);target.yaw=Math.PI;
            target.rest=2;
        }
        private function infect(u:Fighter,leader:Boolean=false):void {
            var base:int=leader ? ultimate ? 11000 : 7000 : (u==me ? [4000,3700,4300,3850,3600,4100][cfg.strain]+(cfg.enhance ? 1000 : 0) : 4000);
            u.form(true,leader,!leader&&finale,base);
            if (u==me) {
                arms.reset(false);injection=dose=0;watched=me;
                say(leader ? "母体觉醒" : "你已变异","左键轻爪    ·    右键重爪    ·    F 技能");
                audio.play("transform",.79);
            }
        }
        private function outbreak():void {
            started=true;
            say("变异爆发","击退来袭的变异体",1.6);
            for each (var u:Fighter in units) if (u.marked) infect(u,true);
            audio.play("roar",.58);
        }
        private function finalWave():void {
            finale=true;dose=injection=0;
            for each (var u:Fighter in units) if (u.active) {
                if (!u.infected && u!=me) u.form(false,true,true);
                else if (u.infected && !u.alpha) {u.ascended=u.body.ascended=true;u.hp+=880;u.maxHP+=880;}
                else if (u.alpha && u!=me) u.form(true,true,true);
            }
            say("终局 · 45 秒",me.infected ? (me.alpha ? "按 E 进化为终极母体" : "变异强化已生效") : "按 E 化身人类英雄",3);
            audio.play("surge",.6);
        }
        public function perform():void {
            if (!me.active || parkour || practice) return;
            if (me.infected) {
                if (me.alpha && !me.ascended && finale) {
                    me.form(true,true,true);arms.reset(false);
                    say("终极母体","按 2 切换双束射线    ·    3 切回利爪");
                    audio.play("transform",.8);
                } else if (ultimate && dose>0 && injection<=0 && remaining>47) {
                    injection=2;arms.cancel();audio.play("heal",.61);hint("注射血清中",2);
                } else if (ultimate && remaining<=47) hint("终局阶段不能使用解药");
                else if (ultimate) hint("挠中人类即可获得解药");
            } else if (!me.hero && (finale || !ultimate && strength>=250)) {
                me.form(false,true,true);arms.reset(false);
                say("人类英雄","1 吸血利刃    ·    2 英雄剑",2.5);audio.play("surge",.8);
            } else if (!me.hero) hint(ultimate ? "最后 45 秒可变身" : "攻击力达到 250% 可变身");
        }
        private function mouseLook(dt:Number):void {
            controls.turn(dt);
            cam.look(controls.dx,controls.dy,arms.zoom);
            me.yaw=cam.yaw;
        }
        public function step(dt:Number):void {
            var u:Fighter;
            clock+=dt;audio.step(dt);
            if (over>0) {
                over=Math.max(.001,over-dt);
                if (!complete && (over<=.001 || controls.taps[13])) start();
                return;
            }
            elapsed+=dt;
            if (!parkour && !practice) remaining=Math.max(0,180-elapsed);
            if (!started && elapsed>=15) outbreak();
            if (ultimate && !finale && remaining<=45) finalWave();
            toast-=dt;cueTime-=dt;impact-=dt;hurt-=dt;bodyFlash-=dt;combo-=dt;
            if (blade>0) blade-=dt;
            if (dose>0) dose-=dt;
            if (injection>0) {
                injection-=dt;
                if (injection<=0 && me.active && me.infected) {
                    me.form(false);dose=0;respawn(me);me.protect=me.vanish=2;
                    arms.refill();say("血清生效","恢复人形    ·    2 秒保护");audio.play("reform",.8);
                }
            }
            team.length=0;
            for each (u in units) {
                u.tick(dt);
                if (!u.active && !u.out) {
                    u.respawn-=dt;
                    if (u.respawn<=0) {
                        if (practice) duel();
                        else {u.form(true,u.alpha,u.ascended,u.maxHP);respawn(u);}
                    }
                }
                if (u.active) team.push(u.body);
            }
            if (me.active) {
                mouseLook(dt);move(dt);cam.advance(dt);arms.step(dt);
                if (controls.taps[69]) perform();
                if (controls.taps[88] && ultimate && me.infected && !me.alpha && me.clawed>=3) {
                    infect(me,true);me.clawed=0;
                }
            } else spectate();
            if (practice && (controls.taps[84] || controls.taps[82] && !arms.isGun)) duel();
            if (!parkour && !practice && !autoTest) for each (u in units)
                if (u.active && u!=me) bot(u,dt);
            arms.flights(dt);
            supply(dt);cleanup();tally();
            if (!parkour && !practice && started && (humans==0 || mutants==0 || remaining<=0))
                finish(humans>0);
        }
        private function move(dt:Number):void {
            var key:Vector.<Boolean>=controls.held,p:Motor=me.body;
            var s:Number=(key[68]?1:0)-(key[65]?1:0),f:Number=(key[87]?1:0)-(key[83]?1:0);
            var speed:Number=me.infected ? (me.alpha ? 5.73 : 5.56) : me.hero ? 6.64 : arms.slot==2 ? 6.28 : arms.slot==1 ? 5.58 : arms.slot==3 ? 5.5 : 4.92;
            if (me.slow>0) speed*=me.slowFactor;
            if (me.infected && me.skill>0) speed*=me.alpha ? 1.48 : 1.55;
            if (me.vanish>0) speed*=1.25;
            if (arms.zoom>0) speed*=1-.27*arms.zoom;
            if (arms.rush>0) speed*=1.4;
            if (arms.braced) speed=0;
            var sn:Number=Math.sin(cam.yaw),cs:Number=Math.cos(cam.yaw);
            p.step(dt,cs*s-sn*f,-sn*s-cs*f,speed,key[32]||controls.taps[32],key[17]||key[67]);
            if (p.launched) {audio.play("jump",.48);if (parkour) attempts++;}
            if (p.landed && p.landSpeed>2.1) {
                audio.play(p.footfall,.35+.3*Math.min(1,p.landSpeed/9));stepLength=0;
            }
            if (p.grounded || p.climbing) {
                stepLength+=Math.sqrt(p.vx*p.vx+p.vz*p.vz+p.vy*p.vy)*dt;
                if (stepLength>1.93) {stepLength-=1.93;audio.play(p.footfall,.32);}
            }
            if (parkour) {
                if (controls.taps[82] || p.y< -6) training(drill);
                else if (controls.taps[78]) training(drill+1);
                var line:Object=map.drills[drill];
                if (line && platform<line.heights.length) {
                    if (runTime>0 || s!=0 || f!=0 || p.launched) runTime+=dt;
                    if ((p.landed || p.grounded) && Math.abs((p.landed?p.landY:p.y)-line.heights[platform])<.1 &&
                        Math.abs((p.landed?p.landZ:p.z)-line.centers[platform])<2.5 && Math.abs((p.landed?p.landX:p.x)-line.start[0])<2.2) {
                        platform++;best=Math.max(best,platform);
                        audio.play("tick",.79);
                        if (platform==line.heights.length) {
                            if (record<=0 || runTime<record) record=runTime;
                            say("登顶    "+runTime.toFixed(2)+" 秒","R 重来    ·    N 下一条路线",4);
                            audio.play("win",.6);
                        }
                    }
                }
            } else if (p.y< -8) respawn(me);
        }
        private function supply(dt:Number):void {
            for each (var o:Object in drops) {
                if (o.timer>0) {o.timer-=dt;continue;}
                if (!me.active || me.infected || me.hero) continue;
                var dx:Number=o.p[0]-me.body.x,dz:Number=o.p[2]-me.body.z;
                if (dx*dx+dz*dz<1.65 && Math.abs(o.p[1]-me.body.y)<1.4 && (o.gold || arms.needAmmo())) {
                    arms.refill();audio.play("ammo",.76);
                    if (o.gold) {strength=Math.min(250,strength+20);hint("黄金补给    弹药全满    攻击力 +20%");}
                    else hint("弹药补给    弹匣与备弹已装满");
                    o.timer=o.gold ? 65 : 21;
                }
            }
        }
        private function cleanup():void {
            while (popups.length && clock-popups[0].time>.87) popups.shift();
            while (bursts.length && clock-bursts[0].time>1.2) bursts.shift();
            while (events.length && clock-events[events.length-1].time>4.8) events.pop();
        }
        private function tally():void {
            humans=mutants=0;
            for each (var u:Fighter in units) {
                if (u.out) continue;
                if (u.infected) mutants++;else humans++;
            }
        }
        private function finish(human:Boolean):void {
            if (over>0) return;
            over=5;won=human;
            if (human) humanWins++;else mutantWins++;
            complete=roundNo>=cfg.rounds;
            audio.play(human!=me.infected ? "win" : "lose",.72);
            trace("ROUND",roundNo,won,elapsed,humans,mutants);
        }
        private function spectate():void {
            if (watched.active && !controls.taps[32] && !controls.taps[1] && !controls.taps[2]) return;
            for (var i:int=1;i<=units.length;i++) {
                var f:Fighter=units[(watched.id+i)%units.length];
                if (f.active && f.infected==me.infected) {watched=f;return;}
            }
            for each (var u:Fighter in units) if (u.active) {watched=u;return;}
        }
        public function drawItems():Array {
            poses.length=0;
            for each (var u:Fighter in units) if (u!=watched && (u.active || u.fall<1)) {
                var v:Object=u.pose(world);
                var t:Fighter=u.enemy;
                v.pitch=t ? Math.asin(Math.min(.88,Math.max(-.88,(t.body.chestY-u.body.chestY)/Math.max(.25,distance(u.body,t.body))))) : 0;
                poses.push(v);
            }
            return poses;
        }
        public function ranking():Array {
            var rows:Array=[];
            for each (var u:Fighter in units) rows.push(u);
            rows.sort(function(a:Fighter,b:Fighter):Number {
                return b.points-a.points || b.roundPoints-a.roundPoints || b.damage-a.damage || a.id-b.id;
            });
            return rows;
        }
private function chooseEnemy(u:Fighter):Fighter {
            var enemy:Fighter=null,bestRank:Number=1e6;
            for each (var f:Fighter in units) {
                if (f.infected==u.infected || !f.active || f.vanish>0) continue;
                var d:Number=distance(u.body,f.body);
                var rank:Number=d+(f==u.enemy ? -2.1 : 0)+Math.max(0,f.protect)*4;
                if (d<24 && !canSee(u.body,f.body)) rank+=u.infected ? 4.3 : 12;
                if (u.infected) {
                    var same:int=0;
                    for each (var ally:Fighter in units)
                        if (ally!=u && ally.active && ally.infected && ally.enemy==f) same++;
                    rank+=same*Math.min(3,d*.28);
                    if (f.hp<50) rank-=1.4;
                } else if (f.alpha && f.skill>0) rank+=5.6;
                else if (f.hp<=900 && d<7.2) rank-=4.2;
                if (rank<bestRank) {enemy=f;bestRank=rank;}
            }
            return enemy;
        }
        private function mButt(u:Fighter):Boolean {return bank.items[u.botCode].alt=="butt";}
        private function bot(u:Fighter,dt:Number):void {
            var b:Motor=u.body;
            if (b.y< -9) respawn(u);
            u.check-=dt;
            if (started && (u.check<=0 || !u.enemy || !u.enemy.active || u.enemy.infected==u.infected)) {
                u.check=.17+rand()*.22;
                u.enemy=chooseEnemy(u);
            }
            var target:Fighter=u.enemy;
            var speed:Number=u.infected ? (u.alpha ? 5.79 : 5.69) : u.hero ? 6.14 : 4.92;
            if (u.slow>0) speed*=u.slowFactor;
            if (u.toxin>0) speed*=.48;
            if (u.skill>0 && u.infected) speed*=1.42;
            if (!target || !started) {
                u.pilot.step(dt,started ? null : u.post,speed,team);
                if (b.vx*b.vx+b.vz*b.vz>.14) u.yaw=u.pilot.yaw;
                return;
            }
            var e:Motor=target.body;
            var d:Number=distance(b,e);
            var ready:Boolean=u.delayed<=0;
            var finish:Boolean=!u.infected && !u.hero && target.hp<=920 &&
                d<6.4 && !(d<2.1 && target.hp<=660 && mButt(u)) && (!target.alpha || target.skill<=0) && target.protect<=0;
            if (ready && u.attack<=0) u.melee=finish;
            if (finish || u.melee && !ready) speed=6.28;
            u.pilot.finisher=finish || u.melee && !ready ? 1.87 : 0;
            if (!ready) speed*=.78;
            u.pilot.step(dt,e,speed,team);
            u.yaw=u.pilot.yaw;
            if (u.infected && d<13 && d>2.6 && u.cool<=0 && u.pilot.visible && rand()<dt*.83) {
                u.skill=u.alpha ? 6 : 2;u.cool=u.alpha ? 16 : 12;
                spatial(u,"roar",.28,.46);
            }
            if (!ready) {
                u.yaw=u.attackYaw;
                u.delayed-=dt;
                if (u.delayed<=0) {
                    var angle:Number=Math.atan2(b.x-e.x,b.z-e.z);
                    var extent:Number=u.infected ? 1.94 : u.hero ? 3.29 : u.melee ? 2.96 : 2.48;
                    if (d<=extent && Math.cos(angle-u.attackYaw)>.55 && canSee(b,e)) {
                        if (u.infected) scratch(u,target,u.heavy);
                        else damage(u,target,u.hero ? 1330 : u.melee ? 920 : 660,true,false,u.hero ? "英雄剑" : u.melee ? "战术短刀" : "枪托");
                    }
                }
                return;
            }
            if (u.reload>0) {u.reload-=dt;if (u.reload<=0) u.ammo=bank.items[u.botCode].stats.stock;}
            if (!u.pilot.visible || u.rest>0 || target.protect>0 || target.vanish>0) return;
            if (u.infected || u.hero || finish || d<2.18 && target.hp<690 && bank.items[u.botCode].alt=="butt") {
                if (d>(u.infected ? 1.74 : u.hero ? 2.92 : finish ? 2.63 : 2.04)) return;
                u.melee=finish;
                u.heavy=u.infected && (target.hero || d<1.18 && rand()<.6);
                u.delayed=u.infected ? (u.heavy ? .205 : .145) : u.hero ? .27 : u.melee ? .25 : .45;
                u.span=u.attack=u.infected ? (u.heavy ? .57 : .42) : u.melee ? .66 : .73;
                u.rest=u.span+rand()*.09;
                u.yaw=u.attackYaw=Math.atan2(b.x-e.x,b.z-e.z);
                spatial(u,u.infected ? "claw" : "hew",.34,.06);return;
            }
            if (u.reload>0 || d>37 || !canSee(b,e)) return;
            var item:Object=bank.items[u.botCode],s:Object=item.stats;
            u.melee=false;u.yaw=Math.atan2(b.x-e.x,b.z-e.z);
            u.attack=u.span=.175;
            u.rest=Math.max(.061,Number(s.period));
            if (--u.ammo<=0) u.reload=Math.max(.85,Number(s.reload));
            else if (rand()<.09) u.rest+=rand()*.31;
            spatial(u,"distant",.23,.055);
            var lateral:Number=Math.abs(e.vx*Math.cos(u.yaw)-e.vz*Math.sin(u.yaw));
            var rate:Number=item.family=="狙击" ? .515+.006*d : .898-.0172*d;
            if (item.family=="冲锋") rate+=.04-.006*d;
            if (item.family=="霰弹") rate+=.048-.012*d;
            if (rand()<Math.max(.15,Math.min(.91,rate-.022*lateral))) {
                var head:Boolean=rand()<(item.family=="狙击"?.193:.127);
                var power:Number=Number(s.damage);
                var hits:int=s.pellets>1 ? Math.max(1,Math.round(s.pellets*(.7+.3*rand())*Math.max(.28,1-d*.038))) : 1;
                power=power*(hits-1)+(head?Number(item.impact.base[1]):power);
                damage(u,target,Math.round(power),false,head,item.name);
            }
        }
        public function spatial(u:Fighter,key:String,gain:Number,interval:Number=0):void {
            var dx:Number=u.body.x-watched.body.x,dz:Number=u.body.z-watched.body.z;
            var d:Number=Math.sqrt(dx*dx+dz*dz);
            if (d>39) return;
            audio.play(key,gain/(1+.021*d*d),(dx*Math.cos(cam.yaw)-dz*Math.sin(cam.yaw))/Math.max(1,d)*.85,interval);
        }
        public function scratch(a:Fighter,b:Fighter,heavy:Boolean):Boolean {
            if (!a.active || !a.infected || b.infected || !b.active || b.protect>0) return false;
            if (a==me) {
                lastClaw=clock;
                if (ultimate && remaining>47) {dose=15;hint("获得解药    E 注射    2 秒后恢复人形",2);}
            }
            if (b==me && serum && !b.hero) {
                serum=false;b.protect=.76;hint("血清已抵挡一次攻击",2);
                audio.play("shield",.86);bodyFlash=.22;return true;
            }
            var amount:int=b.hero ? (a.ascended ? 1340 : a.alpha ? 830 : 620) :
                cfg.infect ? 100 : heavy ? 100 : a.alpha ? 75 : 56;
            if (b.hero && heavy) amount*=1.35;
            var dealt:int=Math.min(b.hp,amount);
            b.hp-=dealt;b.hit=1;
            account(a,dealt);
            if (a==me) markHit(b,dealt,false,b.hp<=0);
            if (b==me) hurtBy(a);
            if (b.hp<=0) {
                a.hp=a.maxHP;a.clawed++;a.infects++;a.award(15);
                b.down++;
                recordEvent(a,b,a.ascended && !heavy ? "终极攻击" : "感染",false,false,true);
                infect(b);
                if (a==me) {hint("感染成功    生命已回满");audio.play("capture",.76);}
            }
            return true;
        }
        private function hurtBy(a:Fighter):void {
            hurt=.42;redAngle=Math.atan2(me.body.x-a.body.x,me.body.z-a.body.z)-cam.yaw;
            cam.hurt=.115;
            audio.play("hurt",.42,0,.15);
        }
        private function account(a:Fighter,amount:int):void {
            var previous:int=int(a.roundDamage/200);
            a.damage+=amount;a.roundDamage+=amount;
            a.award(int(a.roundDamage/200)-previous);
        }
        private function markHit(b:Fighter,amount:int,head:Boolean,kill:Boolean):void {
            impact=.17;hitHead=head;hitKill=kill;lastHit=amount;hitTarget=b;
            if (popups.length>=9) popups.shift();
            popups.push({x:b.body.x,y:b.body.chestY+.60,z:b.body.z,value:amount,head:head,kill:kill,
                         time:clock,side:((particleSeed++%5)-2)*13});
            if (!kill) audio.play(head ? "critical" : "hit",head ? .72 : .44,0,.044);
        }
        public function damage(a:Fighter,b:Fighter,power:Number,cut:Boolean,head:Boolean,label:String):Boolean {
            if (!a.active || a.infected || !b.active || !b.infected || b.protect>0 || power<=0) return false;
            var shield:Boolean=b.alpha && b.skill>0;
            if (shield && cut && a==me && (arms.slot==2 || a.hero) && arms.heavy) {
                b.skill=0;shield=false;audio.play("shatter",.73);
            }
            if (a==me) power*=strength*.01;
            var amount:int=Math.max(1,Math.min(b.hp,Math.round(power*(shield ? .10 : 1))));
            b.hp-=amount;b.hit=1;
            // Hits lower locomotion speed. Neither positions nor velocities receive an impulse.
            if (!cut) {
                b.slow=b.alpha ? .16 : .226;b.slowFactor=shield ? .88 : b.alpha ? .65 : .49;
            }
            account(a,amount);
            if (b==me) hurtBy(a);
            if (a==me) {
                markHit(b,amount,head,b.hp<=0);
                b.credited+=amount;b.creditTime=clock;
                if (!ultimate && !parkour && !practice) {
                    earned+=amount;
                    while (earned>=2250) {earned-=2250;strength=Math.min(250,strength+10);}
                }
                arms.charge=Math.min(1,arms.charge+amount/3200);
                if (me.hero && arms.slot==0) me.hp=Math.min(me.maxHP,me.hp+175);
            }
            if (b.hp<=0) {
                b.active=false;b.out=cut && !practice;
                b.respawn=practice ? 1.55 : 4;b.fall=0;b.down++;b.delayed=0;
                if (b==me) {dose=injection=0;lastDeath=clock;arms.cancel();}
                a.kills++;a.award(cut ? 40 : 10);
                recordEvent(a,b,label,cut,head,false);
                if (a==me) {
                    strength=Math.min(250,strength+(cut ? 20 : 10));
                    if (a.hero) a.hp=Math.min(a.maxHP,a.hp+540);
                    if (head && arms.code=="A120") arms.mag[0]=Math.min(arms.maxima[0],arms.mag[0]+2);
                    if (!cut) audio.play(head ? "headshot" : "kill",.76);
                } else if (!ultimate && b.credited>=.25*b.maxHP && clock-b.creditTime<8 && !me.infected) {
                    strength=Math.min(250,strength+10);
                }
            }
            return true;
        }
        private function recordEvent(a:Fighter,b:Fighter,label:String,cut:Boolean,head:Boolean,infection:Boolean):void {
            // One chain per player and round. Changing teams or respawning preserves it.
            a.chain++;
            events.unshift({actor:a.name,target:b.name,weapon:label,time:clock,me:a==me,player:b==me,
                chain:a.chain,head:head,cut:cut,infection:infection});
            if (events.length>5) events.pop();
            if (a==me) {
                comboCount=a.chain;combo=2.17;award=infection ? "感染" : cut ? "斩杀" : head ? "爆头" : "击杀";
                if (cut) {blade=3.16;arms.stamp=.098;}
                audio.call(a.chain,cut,head,infection);
                if (a.chain>=2) audio.play("streak",.37);
            }
        }
    }
}

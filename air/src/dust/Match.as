package dust {
    /** Simulation owns health, contact tests, movement and scoring. Rendering is
     * a pure consumer of this state, even on a missed or delayed display frame. */
    public final class Match {
        public var map:Levels,cfg:Settings,bank:Archive,audio:AudioBus,controls:Controls;
        public var world:CollisionWorld=new CollisionWorld(),nav:BotNav;
        public var units:Vector.<Fighter>=new Vector.<Fighter>(),me:Fighter,watched:Fighter;
        public var team:Array=[],poses:Array=[],drops:Array=[],events:Array=[],popups:Array=[],bursts:Array=[];
        public var traces:Array=[];
        public var brass:BrassTray=new BrassTray();
        public var arms:Arsenal,cam:CameraRig,console:LocalConsole;
        public var spectator:Spectator;
        public var fieldAudio:BattleSound;
        public var clock:Number=0,elapsed:Number=0,remaining:Number=180,roundNo:int=0;
        public var humanWins:int=0,mutantWins:int=0,humans:int=0,mutants:int=0;
        public var complete:Boolean=false,won:Boolean=false,started:Boolean=false,finale:Boolean=false;
        public var ultimate:Boolean,parkour:Boolean,practice:Boolean,over:Number=0;
        public var message:String="",tagline:String="",toast:Number=0;
        public var combo:Number=0,award:String="",comboCount:int=0,blade:Number=0,impact:Number=0,bodyFlash:Number=0;
        public var lastHit:int=0,hitHead:Boolean=false,hitKill:Boolean=false,hurt:Number=0,redAngle:Number=0;
        public var serum:int=0,strength:int=100;
        public var infections:int=0,cures:int=0,eliminated:int=0,added:int=0;
        public var lastBonus:Number=-9;
        public function get dose():Number {return me.dose;}
        public function get injection():Number {return me.injection;}
        public var coach:JumpGuide,guide:PostGuide;
        public var drill:int=0,platform:int=0,best:int=0,attempts:int=0,runTime:Number=0,record:Number=0;
        public var cue:String="",cueTime:Number=0,quiet:Boolean=false,autoTest:Boolean=false;
        public var lastClaw:Number=-5,lastDeath:Number=-5,enemyDir:Number=0;
        public var hitTarget:Fighter;
        public var particleSeed:int=41;
        private var nextDrop:Number=16,stepLength:Number=0,waiting:Boolean=false;
        private var seed:uint=0;
        private var tactics:Tactics;
        public var defense:DefensePlan,sparring:Sparring;
        public var history:ScoreHistory=new ScoreHistory();
        public var stand:LastStand=new LastStand();
        public function Match(level:Levels,prefs:Settings,assets:Archive,sound:AudioBus,input:Controls,lock:uint=0,session:LocalConsole=null) {
            console=session || new LocalConsole();
            map=level;cfg=prefs;bank=assets;audio=sound;controls=input;seed=lock ? lock : (Math.random()*1000000+1);
            tactics=new Tactics(this);defense=new DefensePlan(this);
            world.load(map.boxes,map.stairs,map.ladders);
            nav=new BotNav(world,map.gaps,map.drills);
            ultimate=cfg.mode==0;parkour=cfg.mode==2;practice=cfg.mode==3;
            var n:int=practice ? 2 : parkour ? 1 : cfg.count;
            for (var i:int=0;i<n;i++) units.push(new Fighter(i,world,nav));
            me=watched=units[0];cam=new CameraRig(this);spectator=new Spectator(this);fieldAudio=new BattleSound(this);arms=new Arsenal(this);
            guide=new PostGuide(this);
            if (practice) sparring=new Sparring(this,tactics);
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
            defense.reset();
            var dx:Number,dz:Number,rank:Number;
            var u:Fighter;
            // Reserve separate staging positions before the reveal. Prefer
            // side streets with a short approach over the farthest open
            // spawn. This is only a walking goal, never a teleport.
            var assigned:Array=[];
            for each (u in units) if (u!=me && u.starter) {
                var goal:Object=null,score:Number=-1e9;
                var pressure:Boolean=cfg.hunter>0 && cfg.starters<=units.length*.61;
                var lane:Number=pressure ? (u.marked?7.6:8.6+(u.id*7+roundNo*3)%5) : 16;
                for each (var home:Object in map.spawns) {
                    var separation:Number=30,spacing:Number=30,open:int=0;
                    dx=home.x-u.body.x;dz=home.z-u.body.z;
                    var travel:Number=Math.sqrt(dx*dx+dz*dz);
                    for each (var peer:Fighter in units) if (!peer.starter || assigned.indexOf(peer)>=0) {
                        var ref:Motor=peer==me?peer.body:peer.post;
                        dx=home.x-ref.x;dz=home.z-ref.z;
                        var gap:Number=Math.sqrt(dx*dx+dz*dz);
                        if (peer.starter) spacing=Math.min(spacing,gap);
                        else {
                            separation=Math.min(separation,gap);
                            if (pressure && gap<22) {
                                var dy:Number=ref.eyeY-(home.y+1.27);
                                var range:Number=Math.sqrt(gap*gap+dy*dy);
                                if (world.raycast(home.x,home.y+1.27,home.z,-dx,dy,-dz,range)>=range-.04) open++;
                            }
                        }
                    }
                    rank=Math.min(16,separation,spacing)-travel*.12+rand()*2.4;
                    if (pressure) {
                        rank=-Math.abs(separation-lane)*.83-Math.max(0,6.8-separation)*2.7-
                            Math.max(0,6.5-spacing)*2.6-Math.min(4,open)*1.17-
                            travel*.064+rank*.23;
                    }
                    if (rank>score) {goal=home;score=rank;}
                }
                u.post.reset(goal.x,goal.y+.01,goal.z);assigned.push(u);
            }
        }
        public function start():void {
            audio.clearVoice();brass.clear();guide.clear();
            roundNo++;elapsed=0;remaining=180;nextDrop=17;stand.reset();
            started=practice||parkour;finale=complete=won=waiting=false;over=0;
            strength=100;serum=cfg.serum?5:0;
            infections=cures=eliminated=added=0;lastBonus=-9;
            toast=combo=blade=impact=bodyFlash=hurt=cueTime=0;
            comboCount=0;lastHit=0;watched=me;spectator.reset();
            events.length=drops.length=popups.length=bursts.length=traces.length=0;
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
                u.form(false);u.marked=u.starter=false;u.clawed=u.returns=0;u.roundPoints=0;u.roundDamage=0;
                u.chain=0;u.botCode=list[(u.id*5+roundNo*3)%list.length];
                u.ammo=bank.items[u.botCode].stats.stock;
                place(u,map.spawns[u.id==0 ? 0 : order[u.id-1]]);
            }
            if (!parkour && !practice) {
                var first:int=cfg.side==1 ? 0 : cfg.side==0 ? int(rand()*(units.length-1))+1 : int(rand()*units.length);
                units[first].marked=units[first].starter=true;
                // The roster is fixed now, even if F2 is used in the next 15 seconds.
                var pool:Array=[];
                for (i=0;i<units.length;i++) if (i!=first && (i!=0 || cfg.side!=0)) pool.push(i);
                var extra:int=Math.min(cfg.starters-1,units.length-2);
                for (i=0;i<extra;i++) {
                    var selected:int=pool.splice(int(rand()*pool.length),1)[0];
                    units[selected].starter=true;
                }
                choosePosts();
                say(me.marked ? "你被选为母体" : "抢占据点", "15 秒后出现 "+(extra+1)+" 名变异体    ·    B 打开背包",2.8);
                for (i=0;i<map.ammo.length;i++) drops.push({p:map.ammo[i],timer:0,gold:false});
                for (i=0;i<map.cache.length;i++) drops.push({p:map.cache[i],timer:35+rand()*30,gold:true});
                audio.play("start",.64);
            }
            arms.reset(true);
            if (parkour) training(cfg.drill);
            if (practice) {
                sparring.reset(true);arms.select(2,true);
                say("近战对练","G 切换训练    ·    H 目标血量    ·    T 复位",2.3);
            }
            tally();console.start(this);history.begin(this);
        }
        public function training(index:int):void {
            if (!map.drills.length) return;
            if (index!=drill) {record=0;best=0;}
            drill=(index+map.drills.length)%map.drills.length;
            var line:Object=map.drills[drill];
            cfg.drill=drill;
            if (!coach) coach=new JumpGuide();
            coach.reset(map,world,cfg,drill);
            record=coach.best;
            var s:Array=line.start;
            me.body.reset(s[0],s[1],s[2]);cam.reset(0);
            me.yaw=0;platform=0;runTime=0;attempts=0;
            if (line.heights[0]>1.55) arms.select(2,true);
            say(line.title,line.hint,2.2);
        }
        public function duel():void {
            if (sparring) sparring.reset();
        }
        private function infect(u:Fighter,leader:Boolean=false):void {
            var base:int=leader ? ultimate ? 11000 : 7000 : 3000+(u==me && cfg.enhance?1000:0);
            u.form(true,leader,!leader&&finale,base);
            if (u==me) {
                arms.reset(false);watched=me;
                say(leader ? "母体觉醒" : "你已变异","左键轻爪    ·    右键重爪    ·    F 技能");
                audio.play("transform",.79);
            }
        }
        private function outbreak():void {
            started=true;
            var total:int=0;
            for each (var u:Fighter in units) if (u.starter) {infect(u,u.marked);total++;}
            history.current.outbreak(this);
            if (!me.infected) say("变异爆发",total+" 名变异体    ·    含 1 名母体",1.6);
            audio.play("roar",.58);
        }
        private function finalWave():void {
            finale=true;
            for each (var u:Fighter in units) {
                u.dose=0;
                // Starting the final phase closes the opportunity to take
                // a dose. A confirmed injection still finishes on schedule.
                if (!u.active || u.injection>0) continue;
                if (!u.infected && u!=me) u.form(false,true,true);
                else if (u.infected && !u.alpha) {u.ascended=u.body.ascended=true;}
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
                } else if (me.alpha) hint("母体不能使用解药");
                else if (ultimate && !finale && dose>0 && injection<=0) beginCure(me);
                else if (ultimate && finale) hint("终局阶段不能使用解药");
                else if (ultimate && injection<=0) hint("挠中人类即可获得解药");
            } else if (!me.hero && (finale || !ultimate && strength>=250)) {
                me.form(false,true,true);arms.reset(false);
                say("人类英雄","1 吸血利刃    ·    2 英雄剑",2.5);audio.play("surge",.8);
            } else if (!me.hero) {
                var left:int=cfg.heroAfter(strength);
                if (ultimate) hint("最后 45 秒可变身");
                else if (!started) hint("攻击力达到 250% 可变身");
                else if (left<0 || left>=humans) hint("本局无法变身    F2 查看变异规则");
                else hint("再感染 "+left+" 人可变身    攻击力 "+strength+"%");
            }
        }
        private function earnDose(u:Fighter):void {
            if (!ultimate || finale || u.alpha || !u.active || !u.infected || u.injection>0) return;
            if (u!=me && u.dose<=0) {
                u.secured=false;
                var delay:Number=u.hp<u.maxHP*.32?.18:.26+((u.id*7+u.infects)%9)*.058;
                u.decide=Math.min(delay,Math.max(0,remaining-45.05));
            }
            u.dose=15;
            if (u==me) hint("获得解药    E 注射    2 秒后恢复人形",2);
        }
        private function beginCure(u:Fighter):void {
            if (!ultimate || finale || u.alpha || !u.active || !u.infected || u.injection>0 || u.dose<=0) return;
            history.current.inject(this,u);
            u.injection=2;u.dose=u.decide=u.skill=u.attack=u.delayed=0;
            u.locked=u.enemy=null;
            if (u==me) {arms.cancel();audio.play("heal",.61);hint("注射解药中",2);}
        }
        private function remedy(u:Fighter,dt:Number):void {
            if (u.injection>0) {
                u.injection=Fighter.afterTick(u.injection,dt);
                if (u.injection>0) return;
                u.form(false);u.returns++;respawn(u);u.protect=u.vanish=2;
                history.current.recover(this,u);
                u.ammo=bank.items[u.botCode].stats.stock;
                if (u==me) {
                    arms.refill();say("解药生效","弹药补满    ·    2 秒保护");audio.play("reform",.8);
                }
                return;
            }
            if (u.dose<=0) return;
            u.dose=Fighter.afterTick(u.dose,dt);
            if (u==me || !u.secured) return;
            u.followUp=Fighter.afterTick(u.followUp,dt);
            u.decide=Fighter.afterTick(u.decide,dt);
            if (u.decide>0 || u.stunned>0) return;
            // A runner still in a fight weighs the next opening against
            // committing to a two-second injection. Wounded, disengaged and
            // last-chance carriers always take the dose. No round use cap.
            var deadline:Boolean=remaining<=45+u.attack+2*dt;
            if (!deadline && u.attack>0) return;
            var chasing:Boolean=u.enemy && u.enemy.active && !u.enemy.infected && u.pilot.visible &&
                u.enemy.protect<=0 && u.enemy.vanish<=0;
            if (!deadline && u.followUp>0 && u.hp>u.maxHP*.27 &&
                (chasing || u.senses.closeLead(this,u))) {
                u.decide=.21;
                return;
            }
            beginCure(u);
        }
        private function mouseLook(dt:Number):void {
            controls.turn(dt);
            cam.look(controls.dx,controls.dy,arms.zoom);
            me.yaw=cam.yaw;
        }
        public function step(dt:Number):void {
            var u:Fighter;
            clock+=dt;audio.step(dt);brass.step(this,dt);
            history.input(this);
            if (over>0) {
                // No damage or input after the outcome. Let the finisher,
                // medal and last casualty finish before the scoreboard.
                for each (u in units) {
                    if (!u.active) u.settle(dt);
                    else if (over>5) {
                        u.attack=Math.max(0,u.attack-dt);
                        u.hit=Math.max(0,u.hit-dt*5.8);
                        u.body.vx=u.body.vz=0;
                        u.body.settle(dt);
                    }
                }
                if (over>5) {
                    impact-=dt;hurt-=dt;bodyFlash-=dt;combo-=dt;blade-=dt;
                    arms.endPose(dt);cam.advance(dt);cleanup();
                }
                if (over>5 || !controls.held[9]) over=Math.max(.001,over-dt);
                if (!complete && (over<=.001 || controls.taps[13])) start();
                return;
            }
            elapsed+=dt;
            if (!parkour && !practice) remaining=Fighter.afterTick(remaining,dt);
            if (!started && elapsed>=15-.000001) outbreak();
            if (ultimate && !finale && remaining<=45.000001) finalWave();
            toast-=dt;cueTime-=dt;impact-=dt;hurt-=dt;bodyFlash-=dt;combo-=dt;
            if (blade>0) blade-=dt;
            var committed:Boolean=false,wasWatching:Boolean=!me.active;
            team.length=0;
            for each (u in units) {
                u.tick(dt);remedy(u,dt);
                if (u.injection>0) committed=true;
                if (!u.active && !u.out && u.injection<=0) {
                    u.respawn-=dt;
                    if (u.respawn<=0) {
                        if (practice) sparring.spawn();
                        else {u.form(true,u.alpha,u.ascended,u.maxHP);respawn(u);}
                    }
                }
                if (u.active) team.push(u.body);
            }
            guide.input();
            if (parkour && console.enabled) coach.timed=false;
            if (console.flying) {
                // The world keeps running. No keys from the detached camera
                // should fire, move the pawn, use a dose or cycle a weapon.
                console.move(this,dt);
                if (me.active) {
                    me.body.step(dt,0,0,0,false,me.body.tuckRatio>.5);
                    arms.step(dt);cam.advance(dt);
                    if (me.body.y< -8) respawn(me);
                }
            } else if (me.active) {
                mouseLook(dt);
                if (me.stunned>0 || me.injection>0) {me.body.step(dt,0,0,0,false);cam.advance(dt);}
                else {move(dt);cam.advance(dt);arms.step(dt);}
                if (controls.taps[69]) perform();
            }
            if (!console.flying && practice) sparring.step(dt);
            if (!autoTest) {stand.step(this);defense.step(dt);}
            if (!parkour && !practice && !autoTest) for each (u in units)
                if (u.active && u!=me) bot(u,dt);
            arms.flights(dt);
            supply(dt);cleanup();tally();guide.update(dt);
            spectator.step(dt,wasWatching);
            if (!parkour && !practice && started && (humans==0 && !committed || mutants==0 || remaining<=0))
                finish(humans>0);
        }
        private function move(dt:Number):void {
            var key:Vector.<Boolean>=controls.held,p:Motor=me.body;
            var s:Number=(key[68]?1:0)-(key[65]?1:0),f:Number=(key[87]?1:0)-(key[83]?1:0);
            var speed:Number=me.infected ? (me.alpha ? 5.73 : 5.56) : me.hero ? 6.64 : arms.slot==2 ? 6.28 : arms.slot==1 ? 5.58 : arms.slot==3 ? 5.5 : 4.92;
            if (me.slow>0) speed*=me.stride;
            if (me.infected && !me.alpha && me.skill>0 && me.slow<=0) speed*=1.55;
            // The human cure grants a short escape. Camouflage uses the
            // same visibility timer, but must not stack that bonus on top
            // of the mutant's sprint or override a bullet slowdown.
            if (!me.infected && me.vanish>0) speed*=1.25;
            if (arms.zoom>0) speed*=1-.27*arms.zoom;
            if (arms.rush>0) speed*=1.4;
            if (arms.braced && (!p.grounded || p.climbing)) arms.braced=false;
            if (arms.braced) {speed=0;f=s=0;}
            var sn:Number=Math.sin(cam.yaw),cs:Number=Math.cos(cam.yaw);
            p.step(dt,cs*s-sn*f,-sn*s-cs*f,speed,!arms.braced && (key[32]||controls.taps[32]),key[17]||key[67]);
            if (p.launched) {
                audio.play("jump",.48);
                if (parkour && !coach.finished) {
                    if (!attempts && coach.mode>0) toast=0;
                    attempts++;
                }
            }
            if (p.landed && p.landSpeed>2.1) {
                audio.play(p.footfall,.35+.3*Math.min(1,p.landSpeed/9));stepLength=0;
            }
            if (p.grounded || p.climbing) {
                stepLength+=Math.sqrt(p.vx*p.vx+p.vz*p.vz+p.vy*p.vy)*dt;
                if (stepLength>1.93) {
                    stepLength-=1.93;audio.play(p.footfall,.32);
                    if (arms.gold && !me.infected && !me.hero && p.grounded && cfg.effects)
                        bursts.push({type:"glint",time:clock,x:p.x,y:p.y+.06,z:p.z});
                }
            }
            if (parkour) {
                if (controls.taps[82] || p.y< -6) {training(drill);return;}
                if (controls.taps[78]) {training(drill+1);return;}
                if (controls.taps[71]) {coach.cycle();audio.play("tick",.58);}
                var line:Object=map.drills[drill];
                if (line && platform<line.heights.length) {
                    var landing:Number=(line.landings || line.centers)[platform];
                    if (runTime>0 || s!=0 || f!=0 || p.launched) runTime+=dt;
                    var hit:Boolean=(p.landed || p.grounded) && Math.abs((p.landed?p.landY:p.y)-line.heights[platform])<.1 &&
                        Math.abs((p.landed?p.landZ:p.z)-landing)<2.5 && Math.abs((p.landed?p.landX:p.x)-line.start[0])<2.2;
                    coach.frame(p,dt,runTime,hit);
                    if (hit) {
                        platform++;best=Math.max(best,platform);
                        audio.play("tick",.79);
                        if (platform==line.heights.length) {
                            record=coach.best;
                            say("登顶    "+runTime.toFixed(2)+" 秒",!coach.timed?"控制台已开启    不记录成绩":
                                coach.improved?"刷新个人最佳    R 再来一次":"R 重来    ·    N 下一条路线",3);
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
                    if (o.gold) hint("黄金补给    弹匣与备弹已装满");
                    else hint("弹药补给    弹匣与备弹已装满");
                    o.timer=o.gold ? 65 : 21;
                }
            }
        }
        private function cleanup():void {
            while (popups.length && clock-popups[0].time>.87) popups.shift();
            while (traces.length && clock-traces[0].time>.19) traces.shift();
            while (bursts.length && clock-bursts[0].time>1.2) bursts.shift();
            while (events.length && clock-events[events.length-1].time>4.8) events.pop();
        }
        private function tally():void {
            humans=mutants=cures=eliminated=infections=0;
            for each (var u:Fighter in units) {
                infections+=u.clawed;cures+=u.returns;
                if (u.out) {eliminated++;continue;}
                if (u.infected) mutants++;else humans++;
            }
        }
        public function get victoryHuman():Boolean {
            return complete ? humanWins>mutantWins : won;
        }
        private function finish(human:Boolean):void {
            if (over>0) return;
            guide.clear();arms.bladeDrive.brake(arms,false);
            over=5+(me.active ? Math.max(0,blade,combo) : 0);won=human;
            if (human) humanWins++;else mutantWins++;
            complete=roundNo>=cfg.rounds;
            history.current.snapshot(this,true);
            audio.play(human!=me.infected ? "win" : "lose",.72);
            audio.outcome(victoryHuman);
            trace("ROUND",roundNo,won,elapsed,humans,mutants);
        }
        public function drawItems():Array {
            poses.length=0;
            for each (var u:Fighter in units) if ((console.flying || u!=watched || spectator.external) && (u.active || u.fall<1 || (u.out && u.body.y>=-9))) {
                var v:Object=u.pose(world);
                var t:Fighter=u.enemy;
                v.pitch=t && t.active && t.infected!=u.infected ?
                    Math.asin(Math.min(.88,Math.max(-.88,(t.body.chestY-u.body.chestY)/Math.max(.25,distance(u.body,t.body))))) : 0;
                if (u==me) {
                    v.pitch=cam.pitch;
                    v.code=arms.code;
                    v.blade=arms.knife;
                    v.draw=arms.action=="draw"?Math.max(.001,arms.u):0;
                    v.reload=arms.action=="reload"?arms.u:0;
                    v.attack=arms.cutting?arms.u:0;
                    v.contact=arms.duration>0?arms.contact/arms.duration:0;
                    v.wind=arms.cutting?Math.max(0,arms.contact-arms.age):0;
                    v.method=arms.action=="alt"?arms.item.alt:arms.action;
                    if (arms.isGun && arms.shotAge<.175 && !arms.cutting && !v.reload && !v.draw) {
                        v.attack=Math.max(.001,arms.shotAge/.175);v.method="shot";
                    }
                } else if (u.reload>0 && !u.melee && !u.locked && !u.equipping) {
                    v.reload=1-Math.min(1,u.reload/Math.max(.85,bank.items[u.botCode].stats.reload));
                }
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
        private function bot(u:Fighter,dt:Number):void {
            if (u.body.y< -9) respawn(u);
            var previous:Number=u.reload;
            tactics.step(u,dt);
            if (!audio.quiet && cfg.vol>0) fieldAudio.motion(u,dt,previous);
        }
        public function spatial(u:Fighter,key:String,gain:Number,interval:Number=0):void {
            if (!audio.quiet && cfg.vol>0) fieldAudio.send(u,key,gain,interval);
        }
        public function scratch(a:Fighter,b:Fighter,heavy:Boolean):Boolean {
            return hitHuman(a,b,heavy,false);
        }
        public function pulseHit(a:Fighter,b:Fighter):Boolean {
            if (!a.alpha || !a.ascended) return false;
            return hitHuman(a,b,false,true);
        }
        private function hitHuman(a:Fighter,b:Fighter,heavy:Boolean,ray:Boolean):Boolean {
            if (!a.active || !a.infected || a.injection>0 || b.infected || !b.active || b.protect>0) return false;
            if (b==me && console.god) return false;
            if (a==me && !ray) lastClaw=clock;
            if (!ray && b==me && arms.bladeDrive.parry(arms,a)) return true;
            if (practice && b==me) {sparring.received();hurtBy(a);return true;}
            if (!ray && b==me && serum>0 && !b.hero && !practice && !parkour) {
                serum--;history.current.rows[me.id].guard++;hint("血清已抵挡爪击    剩余 "+serum+" 次",1.45);
                audio.play("shield",.86);bodyFlash=.22;return true;
            }
            if (!ray) earnDose(a);
            var amount:int=ray ? (b.hero ? TwinPulse.HERO_DAMAGE : 110) :
                b.hero ? (a.ascended ? 1340 : a.alpha ? 830 : 620) :
                cfg.infect ? 100 : heavy ? 100 : a.alpha ? 75 : 56;
            if (b.hero && heavy) amount*=1.35;
            var dealt:int=Math.min(b.hp,amount);
            b.hp-=dealt;b.hit=1;
            account(a,dealt);
            if (a==me) markHit(b,dealt,false,b.hp<=0);
            if (!ray) history.current.earned(a,b,b.hp<=0);
            if (b==me) hurtBy(a);
            if (b.hp<=0) {
                if (!a.alpha) a.hp=a.maxHP;
                if (a!=me && a.dose>0 && !a.secured) {
                    a.secured=true;
                    // The heal makes one more pursuit worthwhile. End it early
                    // for cover, low health or a closing injection window.
                    a.followUp=cfg.hunter==0?1.7:cfg.hunter==1?4.9:7.5;
                }
                a.clawed++;a.infects++;a.award(15);
                b.down++;
                recordEvent(a,b,ray ? "双束射线" : "感染",false,false,true);
                infect(b);
                // Only actual infections advance the human team's round meter.
                // Returning defenders use the same multiplier as survivors.
                if (started && !practice && !parkour && cfg.bonus>0 && strength<250) {
                    var gain:int=Math.min(250-strength,cfg.bonus);
                    added=clock-lastBonus<.06 ? added+gain : gain;
                    lastBonus=clock;strength+=gain;
                }
                history.current.infect(this,a,b,ray,heavy);
                if (a==me) {hint(a.alpha?"感染成功":a.dose>0?"感染成功    生命回满    E 注射解药":"感染成功    生命回满");audio.play("capture",.76);}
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
        private function markHit(b:Fighter,amount:int,head:Boolean,kill:Boolean,kind:String="claw"):void {
            impact=.17;hitHead=head;hitKill=kill;lastHit=amount;hitTarget=b;
            // Merge only rapid contacts from the same weapon and the same
            // life. LastHit still reports the latest damage to gameplay.
            var row:Object,old:Object;
            for (var i:int=popups.length-1;i>=0;i--) {
                old=popups[i];
                if (clock-old.time>.235) break;
                if (old.target==b.id && old.life==b.incarnation && old.kind==kind && !old.kill) {
                    row=old;
                    popups.splice(i,1);
                    break;
                }
            }
            if (!row) {
                if (popups.length>=9) popups.shift();
                row={value:0,count:0,kind:kind,life:b.incarnation,target:b.id,side:(particleSeed++ & 1)?1:-1};
            }
            row.x=b.body.x;row.y=b.body.chestY+.48;row.z=b.body.z;
            row.head=head;row.kill=kill;row.time=clock;
            row.value+=amount;row.count++;
            popups.push(row);
            if (!kill) audio.play(head ? "critical" : "hit",head ? .72 : .44,0,.044);
        }
        public function damage(a:Fighter,b:Fighter,power:Number,cut:Boolean,head:Boolean,label:String,weapon:String="",direct:Boolean=true):Boolean {
            if (!a.active || a.infected || !b.active || !b.infected || b.protect>0 || power<=0) return false;
            if (b==me && console.god) return false;
            if (a==me && weapon) power*=arms.powers.moonScale(weapon,arms.moon,clock);
            power*=strength*.01;
            var amount:int=Math.min(b.hp,Math.max(1,Math.round(power*(b.guarded?.5:1))));
            b.hp-=amount;b.hit=1;
            if (cut && cfg.effects) {
                // Save the point before a takedown can animate, respawn or
                // cure the target. No references to a future body are kept.
                var px:Number=a.body.x-b.body.x,pz:Number=a.body.z-b.body.z;
                var reach:Number=Math.sqrt(px*px+pz*pz);
                var f:Number=Math.min(.44,(b.alpha?.42:.34)/Math.max(.01,reach));
                var kind:String=a==me ? (arms.knife || !arms.item ? "knife" : arms.item.alt) : a.method;
                traces.push({time:clock,source:a.id,id:b.id,melee:kind || "knife",
                    x:b.body.x+px*f,y:head?b.body.eyeY:b.body.chestY+(b.alpha?.21:.08),
                    z:b.body.z+pz*f,finish:b.hp<=0});
            }
            // Hits lower locomotion speed. Neither positions nor velocities receive an impulse.
            if (!cut && (direct || weapon!="A121")) {
                // Refresh one bounded penalty. Do not overwrite a stronger
                // ice effect with a rifle hit or compound individual pellets.
                var impactStrength:Number=Math.min(1,Math.max(0,(amount-48)/320));
                var hold:Number=.52+.09*impactStrength+(head?.04:0);
                var stride:Number=Math.max(.20,.50-impactStrength*.30-(head?.08:0));
                b.slowFactor=b.slow>.076 ? Math.min(b.slowFactor,stride) : stride;
                b.slow=Math.max(b.slow,hold);
            }
            account(a,amount);
            if (b==me) hurtBy(a);
            if (a==me) {
                markHit(b,amount,head,b.hp<=0,(cut?"blade:":"shot:")+weapon);
                arms.powers.landed(arms,weapon,head,b.hp<=0,direct);
                if (me.hero && arms.slot==0) me.hp=Math.min(me.maxHP,me.hp+175);
            }
            if (b.hp<=0) {
                b.active=false;b.out=cut && !practice && b.injection<=0;b.dose=0;
                b.pulse.cancel();b.skill=b.vanish=b.attack=b.reload=0;
                b.respawn=practice ? 1.55 : 4;b.fall=0;b.down++;b.delayed=0;
                if (b==me) {lastDeath=clock;arms.cancel();}
                a.kills++;a.award(cut ? 40 : 10);
                recordEvent(a,b,label,cut,head,false);
                history.current.kill(this,a,b,cut,head,label);
                if (a==me) {
                    if (a.hero) a.hp=Math.min(a.maxHP,a.hp+540);
                    if (!cut) audio.play(head ? "headshot" : "kill",.76);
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

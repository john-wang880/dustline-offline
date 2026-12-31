package {
    import dust.*;
    import flash.display.*;
    import flash.display3D.*;
    import flash.events.*;
    import flash.system.fscommand;

    /**
     * Desktop rendering fixture. Compiled separately from Main. All visuals,
     * contact tests, movement, sound events and score transitions come from
     * the game. A frame handshake prevents slow software drivers dropping
     * a contact frame. Advance with F7, or pass -Pauto=1.
     */
    [SWF(width="1280",height="720",frameRate="60",backgroundColor="#071421")]
    public final class StageReplay extends Sprite {
        private var c:Context3D,bank:Archive=new Archive(),cfg:Settings=new Settings(false);
        private var ctl:Controls,bus:AudioBus,hud:BattleHUD;
        private var level:Levels,actors:Actors,hands:Hands,rig:FirstPerson,m:Match;
        private var options:Object,clip:String,elapsed:int=0,num:int=0,total:int=0;
        private var dt:Number=1/60,step:int=2;
        private var waiting:Boolean=false,painted:Boolean=false;
        private var rival:Fighter=null;
        public function StageReplay() {
            stage.scaleMode=StageScaleMode.SHOW_ALL;
            options=loaderInfo.parameters;clip=options.clip || "outbreak";
            cfg.map=int(options.map);
            cfg.count=16;cfg.side=clip=="outbreak" || clip=="pulse"?1:0;
            cfg.mode=clip=="outbreak" || clip=="pulse" || clip=="evade"?0:1;
            if (clip=="spar" || clip=="strafe") cfg.mode=3;
            if (clip=="score" || clip=="crossfire" || clip=="footwork" || clip=="chase" || clip=="watch") cfg.mode=0;
            if (clip=="course") {
                cfg.mode=2;cfg.drill=int(options.route);cfg.guide=1;cfg.times={};
            }
            if (options.hunter!=null) cfg.hunter=int(options.hunter);
            cfg.starters=clip=="watch"?6:clip=="score" || clip=="chase"?int(options.starters||8):clip=="outbreak"?6:1;
            cfg.bags[0]=["A033","B006","C003","D009"];
            if (options.primary) cfg.bags[0][0]=String(options.primary);
            else if (clip=="dual") cfg.bags[0][0]="A086";
            if (options.secondary) cfg.bags[0][1]=String(options.secondary);
            if (options.blade) cfg.bags[0][2]=String(options.blade);
            if (options.throwable) cfg.bags[0][3]=String(options.throwable);
            if (clip=="guide") {cfg.starters=int(options.starters || 6);cfg.squad=int(options.squad || 2);}
            cfg.checkRules();
            total=options.frames?int(options.frames):clip=="outbreak"?135:216;
            step=options.hz=="60"?1:2;
            Art.fonts();
            ctl=new Controls(stage);bus=new AudioBus(cfg);
            stage.addEventListener(KeyboardEvent.KEY_DOWN,key);
            var slot:Stage3D=stage.stage3Ds[0];
            slot.addEventListener(Event.CONTEXT3D_CREATE,loaded);
            slot.requestContext3D(Context3DRenderMode.AUTO,Context3DProfile.BASELINE);
        }
        private function key(e:KeyboardEvent):void {
            if (e.keyCode==118) waiting=false;
        }
        private function loaded(e:Event):void {
            c=stage.stage3Ds[0].context3D;
            c.configureBackBuffer(1280,720,0,true);
            bank.load(["kit.json","finish.dat","common.dat","actors.dat",Settings.MAPS[cfg.map]+".dat"],begin);
        }
        private function begin():void {
            cfg.validate(bank);hud=new BattleHUD(ctl);addChild(hud);
            actors=new Actors(c,bank.unpack("actors.dat"));
            hands=new Hands(c,bank);
            level=new Levels(c,bank.unpack(Settings.MAPS[cfg.map]+".dat"),bank.unpack("common.dat"));
            rig=new FirstPerson(c,hands,actors);
            if (clip=="footwork" || clip=="crossfire") {
                cfg.count=clip=="footwork" ? 2 : 3;cfg.side=0;cfg.starters=1;
            }
            if (clip=="mountside" || clip=="rack") {cfg.count=4;cfg.side=0;cfg.starters=2;}
            m=new Match(level,cfg,bank,bus,ctl,options.seed?uint(options.seed):97211);
            for each (var id:String in cfg.kit) hands.warm(id);
            // First clip runs a live round without touching any actor. Other
            // clips use fixed marks and no other AI, with regular starting HP.
            m.autoTest=clip!="guide" && clip!="outbreak" && clip!="score" && clip!="chase" && clip!="watch";
            var warm:int=clip=="outbreak"?777:(clip=="cast" || clip=="scythe")?1525:904;
            if (clip=="chase" || clip=="watch") warm=int(options.warm || 925);
            if (clip=="survey") warm=0;
            if (clip=="guide") warm=options.warm ? int(options.warm) : 80;
            if (clip=="score") warm=options.warm ? int(options.warm) : 3600;
            if (m.practice) {warm=156;rival=m.units[1];}
            for (var k:int=0;k<warm && !m.over;k++) m.step(dt);
            if (clip=="watch") {
                // Simulate the local elimination only. The watched players
                // are still making ordinary decisions in a live match.
                m.me.form(true);m.me.hp=0;m.me.active=false;m.me.out=true;
                if (options.guard=="1") m.me.infected=m.me.body.infected=false;
            } else if (clip=="mountside" || clip=="rack") mountside();
            else if (clip=="crossfire") crossfire();
            else if (clip=="footwork") footwork();
            else if (m.autoTest && !m.practice && !m.parkour && clip!="survey") {
                var a:Array=level.gallery.length?level.gallery[0]:level.start[0];
                if (clip=="pulse" || clip=="evade") {
                    m.remaining=45;m.elapsed=135;m.step(dt);
                    rival=clip=="pulse"?m.units[1]:null;
                    // Let the bot pass its normal evolution reaction delay
                    // regardless of which player index became the mother.
                    if (clip=="evade") for (k=0;k<165;k++) m.step(dt);
                }
                if (!rival) for each (var f:Fighter in m.units) if (f.alpha) rival=f;
                m.me.body.reset(a[0],a[1]+.018,a[2]+2.1);
                m.cam.reset(0);m.cam.pitch=-.031;
                rival.body.reset(a[0],a[1]+.018,a[2]+.09);
                rival.yaw=Math.PI;
                if (clip=="pulse" || clip=="evade" || clip=="dual" || options.range) {
                    var aim:Motor=rival.body;
                    var test:Number=aim.z-(options.range ? Number(options.range) : 6);
                    if (m.world.ground(aim.x,aim.y+.16,test)>-1) {
                        aim.reset(aim.x,aim.y+.018,test);
                    }
                }
                trace("MARK",rival.name,rival.hp,m.strength);
            }
            bus.clear();bus.record=true;
            addEventListener(Event.ENTER_FRAME,update);
        }
        private var rifleman:Fighter,marks:Tactics;
        private var rack:Array=[];
        private function rackTest(items:Array):void {
            if (!rack.length) {
                for (var k:String in bank.items) if ("ABCD".indexOf(k.charAt(0))>=0 && k.length==4)
                    rack.push(k);
                rack.sort();
                if (rack.length!=240) throw new Error("Expected 240 weapon entries");
            }
            for each (var item:Object in items) if (item.id==rifleman.id) {
                item.code=rack[num%rack.length];
                item.blade=item.code.charAt(0)=="C";
                item.attack=item.reload=item.draw=0;
                item.method="";
                trace("RENDER_WEAPON",num,rack.length,item.code);
            }
        }
        private function footwork():void {
            var spot:Array=level.gallery.length ? level.gallery[0] : level.start[0];
            var x:Number=spot[0],z:Number=spot[2],y:Number=spot[1]+.018;
            rival=m.units[1];
            rival.form(true,options.alpha=="1");
            rival.body.reset(x,y,z-.22);rival.yaw=Math.PI;rival.cool=30;
            marks=new Tactics(m);
            m.me.body.reset(x,y,z+7.52);m.cam.reset(0);
            m.console.execute(m,"fly on");
            m.console.x=x+(options.span?Number(options.span):5.48);
            m.console.y=y+1.18;m.console.z=z+3.64;
            m.console.yaw=Math.PI*.5;m.console.pitch=-.052;
        }
        // Fixed lane to verify occlusion and tracers. The gunner operates
        // its real sight, reaction delay, dispersion, burst and reload.
        private function crossfire():void {
            var spot:Array=level.gallery.length ? level.gallery[0] : level.start[0];
            for each (var u:Fighter in m.units) {
                if (u.alpha) rival=u;
                else if (u!=m.me && !rifleman) rifleman=u;
            }
            var x:Number=spot[0],z:Number=spot[2],y:Number=spot[1]+.018;
            rival.body.reset(x,y,z-.15);rival.yaw=Math.PI;
            rifleman.botCode=options.primary || "A033";
            rifleman.body.reset(x-1.3,y,z+7);rifleman.yaw=-.19;
            rifleman.ammo=bank.items[rifleman.botCode].stats.stock;
            marks=new Tactics(m);
            m.me.body.reset(x+1.05,y,z+11.54);
            m.cam.reset(.26);m.cam.pitch=-.095;
            m.console.execute(m,"fly on");
            m.console.x=x+2.8;m.console.y=y+1.76;m.console.z=z+8.25;
            m.console.yaw=.66;m.console.pitch=-.08;
            trace("FIRING POSITION",x,y,z,rifleman.name,rival.name);
        }
        // The guard must choose a real finishing move, including its
        // reaction, wind-up, attack test, magazine and recovery. The target
        // is marked at low health. A dead reserve prevents the win screen.
        private function mountside():void {
            var a:Array=level.gallery.length?level.gallery[0]:level.start[0];
            var x:Number=a[0],z:Number=a[2]+2.32,y:Number=a[1]+.018;
            var space:Number=options.range?Number(options.range):1.28;
            rifleman=m.units[int(options.holder||1)];
            rival=m.units[rifleman.id==1?2:1];
            var waiting:Fighter=m.units[3];
            waiting.form(true,true);waiting.active=false;waiting.respawn=20;
            rifleman.form(false);rifleman.protect=0;
            rifleman.botCode=String(options.primary||"A033");
            rifleman.body.reset(x,y,z+space*.5);rifleman.yaw=0;
            rifleman.postId=-1;
            rifleman.ammo=options.full=="1"?bank.items[rifleman.botCode].stats.stock:1;
            rifleman.reload=options.full=="1"?0:2;
            rival.form(true);rival.hp=options.hp?int(options.hp):110;
            rival.body.reset(x,y,z-space*.5);rival.yaw=Math.PI;
            marks=new Tactics(m);
            m.console.execute(m,"fly on");
            var radius:Number=options.span?Number(options.span):2.75;
            var bearing:Number=options.bearing?Number(options.bearing):1.52;
            m.console.x=x+Math.sin(bearing)*radius;m.console.y=y+1.16;
            m.console.z=z+Math.cos(bearing)*radius;
            m.console.yaw=bearing;m.console.pitch=-.055;
            if (clip=="rack") {
                rival.active=false;rival.respawn=30;
                rifleman.reload=0;
            }
        }
        private function button(k:int,down:Boolean):void {
            if (down && !ctl.held[k]) ctl.taps[k]=true;
            if (!down && ctl.held[k]) ctl.released[k]=true;
            ctl.held[k]=down;
        }
        private function operate(t:int):void {
            if (clip=="guide") {
                var choice:int=options.post ? int(options.post) : 1;
                button(77,t<100);
                button(48+choice,t==(options.early=="1"?1:16));
                button(71,t==(options.early=="1"?2:44));
                button(87,t>=115 && t<241 && choice==1);
                button(32,t>=139 && t<233 && choice==1);
                button(17,t>=146 && t<233 && choice==1);
            } else if (clip=="course") {
                var tick:int=t%174;
                button(82,t==174);button(71,t==180);
                button(87,tick>=12 && (!m.coach.finished && tick<141));
                button(32,tick>=36 && !m.coach.finished && tick<128);
                button(17,tick>=42 && tick<125 && options.fail!="1" && !m.coach.finished);
            } else if (clip=="watch") {
                button(1,t==82);button(2,t==162);button(86,t==206 || t==255);
            } else if (clip=="score") {
                button(9,true);button(39,t==16 || t==32);
                button(38,t==48 || t==64);button(35,t==80);
            } else if (clip=="outbreak") {
                button(67,t>=37 && t<197);
                button(70,t==145);
            } else if (clip=="pulse" || clip=="evade") {
                button(69,t==7);
                if (clip=="pulse") {
                    button(50,t==36);button(1,t>=49 && t<162);
                    button(51,t==221);
                } else if (t==124) {
                    if (!rival.pulse.prepare(m,rival,m.me)) throw new Error("Bot failed to prime");
                }
                else if (rival.pulse.charge>0) rival.pulse.bot(m,rival,dt);
                if (clip=="evade") button(68,t>=138 && t<157);
            } else if (clip=="optic") {
                if (options.secondary) button(50,t==1);
                button(2,t>=39 && t<72 || t>=87 && t<112 || t>=136 && t<147);
                button(1,t==55 || t==100 || t==157);
                button(68,t>=20 && t<27);
            } else if (clip=="cast") {
                button(70,t==20);button(1,t==65 || t>=110 && t<126);
            } else if (clip=="skill") {
                button(1,t==21 || t==43 || t==65 || t==87 ||
                    t==116 || t==144 || t==174 || t>=263 && t<295);
                button(70,t==209);
                button(2,t==211 && (m.arms.code=="A121" || m.arms.code=="A118"));
            } else if (clip=="archery") {
                if (options.secondary) button(50,t==1);
                button(2,!options.secondary && t==21);
                button(1,t>=59 && t<148 || t>=227 && t<274);
                button(82,t==303);
            } else if (clip=="launcher") {
                button(2,t==22 || t==118);
                button(1,t>=79 && t<90 || t>=181 && t<205);
            } else if (clip=="dual") {
                button(1,t>=20 && t<38 || t>=112 && t<139);
                button(2,t>=64 && t<82 || t>=112 && t<139);
                button(82,t==175);
            } else if (clip=="spar" || clip=="strafe") {
                button(71,t==3 || clip=="spar" && t==12);
                if (clip=="spar") {
                    button(2,m.sparring.primed && rival.delayed<=.108 && !m.arms.action);
                    if (m.sparring.blocks>0 && t>135 && rival.active) button(1,t%34==0);
                } else {
                    button(2,t==39 || t==113 || t==176);
                    var goal:Number=Math.atan2(m.me.body.x-rival.body.x,m.me.body.z-rival.body.z);
                    m.cam.yaw+=(goal-m.cam.yaw)*.22;
                }
            } else if (clip=="pitch" || clip=="lob") {
                button(52,t==4);
                button(clip=="lob"?2:1,t>=32 && t<61);
                if (t>=72 && t<91) m.cam.pitch-=clip=="lob"?.0065:.0023;
            } else if (clip=="pairknife") {
                button(51,t==6);button(1,t>=54 && t<198);
            } else if (clip=="saw") {
                button(51,t==4);button(1,t>=48 && t<145);button(2,t==141);
            } else if (clip=="scythe") {
                button(51,t==3);button(82,t==55 || t==161);
                button(2,t==98);button(1,t>=197 && t<=251);
            } else if (clip=="parry") {
                button(51,t==6);button(2,t==48 || t==112);
                if (t==52 && !m.arms.bladeDrive.counter) m.scratch(rival,m.me,true);
            } else if (clip=="knife") {
                button(51,t==16);
                button(2,t>=56 && t<234);
            } else if (clip=="cartridge") {
                if (options.secondary) button(50,t==1);
                button(1,t>=29 && t<85 || t==104);
                button(2,t==54 && options.both=="1");
                button(82,t==146);
            } else if (clip=="exchange") {
                button(51,t==10 || t==133);
                button(50,t==47 || t==166);
                button(49,t==77 || t==144 || t==186);
                button(1,t>=113 && t<121);button(82,t==126);
                button(2,t>=217 && t<282);
            } else if (clip=="mount") {
                var extra:int=options.secondary?40:0;
                if (options.secondary) button(50,t==1);
                button(1,t>=12+extra && t<22+extra);
                button(82,t==33+extra);
                button(2,t>=61+extra && t<185+extra);
            }
        }
        // One diagnostic frame per item. Drive the same selected slot,
        // trigger and 60 Hz simulation through its first contact. No
        // direct assignment to damage, pose, frame or camera feedback.
        private function examine():void {
            var blades:Boolean=options.knives=="1";
            if (!rack.length) {
                for (var id:String in bank.items) {
                    var r:Object=bank.items[id];
                    if (blades?id.charAt(0)=="C":Arsenal.hasBladeOrStock(r.alt)) rack.push(id);
                }
                rack.sort();
                if (total!=rack.length) throw new Error("Expected "+rack.length+" contact frames");
            }
            ctl.clear();bus.record=false;
            var key:String=rack[num];
            var slot:int="ABC".indexOf(key.charAt(0));
            cfg.bags[0][slot]=key;
            m.arms.reset(true);m.arms.select(slot,true);
            m.cam.reset(0);m.cam.pitch=-.031;
            rival.hp=999999;
            var w:Arsenal=m.arms;
            for (var i:int=0;i<=90;i++) {
                button(2,i==0);m.step(dt);ctl.endFrame();elapsed++;
                if (w.confirmed && w.cutting) break;
            }
            if (!w.confirmed || !w.cutting || w.code!=key) throw new Error("Missing contact "+key);
            trace("CHECKPOINT",num,key,w.action,w.age,w.poseAge,w.contact,w.landed,w.side);
        }
        private function update(e:Event):void {
            if (painted) {
                painted=false;
                trace("READY_FRAME",num,elapsed,m.elapsed,m.me.body.x,m.me.body.y,m.me.body.z,
                      m.me.body.eyeY,m.cam.yaw,m.cam.pitch,m.me.infected,m.strength,m.eliminated,
                      m.arms.code,m.arms.action,m.arms.age,m.blade,m.over,rival?rival.hp:0);
                num++;waiting=options.auto!="1";
            }
            if (waiting) return;
            if (num>=total) {trace("END_REPLAY",clip,num);fscommand("quit");return;}
            if (clip=="contacts") examine();
            else for (var i:int=0;i<step;i++) {
                bus.frame=elapsed;
                operate(elapsed);m.step(dt);
                if ((clip=="crossfire" || clip=="mountside") && rifleman.active && !m.over) marks.step(rifleman,dt);
                if (clip=="footwork" && !m.over) marks.step(rival,dt);
                ctl.endFrame();elapsed++;
            }
            var cam:Lens=m.cam.view();
            if (clip=="survey") {
                var start:Array=String(options.eye).split(",");
                var end:Array=String(options.end || options.eye).split(",");
                var ease:Number=num/Math.max(1,total-1);
                ease=ease*ease*(3-2*ease);
                for (var index:int=0;index<7;index++)
                    start[index]=Number(start[index])+(Number(end[index])-Number(start[index]))*ease;
                var dx:Number=start[0]-start[3],dz:Number=start[2]-start[5];
                cam.perspective(start[6]);
                cam.place(start[0],start[1],start[2],Math.atan2(dx,dz),
                    Math.atan2(start[4]-start[1],Math.sqrt(dx*dx+dz*dz)),0);
            }
            c.clear(.38,.49,.56);
            level.draw(cam.vp,cam.eye,m.clock,cfg.highDetail);
            if (clip=="survey") {c.present();painted=true;return;}
            var items:Array=m.drawItems();
            if (clip=="rack") rackTest(items);
            actors.draw(cam.vp,m.clock,items,cfg.highDetail,cfg.effects);
            if (m.arms.projectiles.length) hands.flights(cam.vp,m.arms.projectiles);
            actors.traces(m,cam);
            hands.ejections(cam,m.brass);
            if (!m.console.flying) rig.draw(m);
            c.present();
            if (clip=="cartridge") {
                var on:int=0;
                for each (var casing:SpentCase in m.brass.items)
                    if (casing.age>=0 && cam.screen(casing.x,casing.y,casing.z)) on++;
                trace("CASES",num,m.arms.shotAge,m.brass.items.length,on,m.arms.mag[m.arms.slot]);
            }
            if (clip=="contacts" || options.motion=="1") trace("RIG",num,m.arms.code,rig.clip,
                rig.frame,hands.rx,hands.ry,hands.rz,hands.x,hands.y,hands.z,hands.horizontal,hands.vertical,
                hands.muzzle.x,hands.muzzle.y,cam.yaw,cam.pitch,cam.roll,cam.fov,m.cam.pulse);
            if (options.blade) trace("BLADE",elapsed,m.arms.code,rig.clip,rig.frame,hands.active.record.look || m.arms.code,m.arms.heat,
                m.arms.bladeDrive.teeth,m.arms.bladeDrive.whirl,m.arms.battery);
            if (clip=="skill" || clip=="cast") trace("POWER",elapsed,m.arms.code,rig.clip,rig.frame,m.arms.charge,
                m.arms.mag[0],m.arms.bonusRound,m.arms.infinite,m.arms.powers.dragon,m.arms.powers.flash);
            if (clip=="archery") trace("BOW",elapsed,m.arms.code,rig.clip,rig.frame,
                m.arms.heat,m.arms.mag[m.arms.slot],m.arms.projectiles.length);
            if (clip=="launcher") trace("MOUNT",elapsed,m.arms.aux,m.arms.auxRest,m.arms.report,
                rig.clip,rig.frame,m.arms.projectiles.length,m.arms.mag[0]);
            if (clip=="dual") trace("TIPS",elapsed,m.arms.pair.left,m.arms.pair.right,
                hands.leftTip.x,hands.leftTip.y,hands.rightTip.x,hands.rightTip.y,
                m.arms.leftAge,m.arms.rightAge);
            if (clip=="footwork") trace("RUNNER",num,rival.body.x,rival.body.z,rival.body.y,rival.body.vz,rival.yaw,
                rival.attack,rival.method,m.serum,rival.pilot.visible);
            if (clip=="guide") trace("ROUTING",num,m.guide.name,m.guide.distance.toFixed(2),
                m.guide.action,m.defense.allies,m.me.body.y.toFixed(2),m.arms.slot);
            if (clip=="watch") trace("WATCH",num,m.watched.id,m.watched.botCode,m.watched.infected,
                m.spectator.external,cam.eye.x,cam.eye.y,cam.eye.z,cam.yaw,cam.pitch);
            if (clip=="crossfire") trace("FIRE",num,m.traces.length,rifleman.ammo,rival.hp,
                rifleman.body.x,rifleman.body.z,rifleman.pilot.visible);
            if (clip=="mountside" || clip=="rack") trace("SIDE",num,rifleman.botCode,rifleman.method,
                rifleman.attack,rifleman.span,rifleman.delayed,rifleman.ammo,rifleman.reload,
                rival.hp,rival.out,actors.triangles);
            if (m.practice) trace("SCORE",elapsed,m.sparring.mode,m.sparring.reach,
                m.sparring.hits,m.sparring.blocks,m.sparring.missed,m.sparring.dodged,rival.delayed);
            if (options.clean!="1") hud.draw(m,hands);painted=true;
        }
    }
}

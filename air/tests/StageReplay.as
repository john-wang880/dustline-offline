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
            cfg.starters=clip=="outbreak"?6:1;
            cfg.bags[0]=["A033","B006","C003","D009"];
            if (options.primary) cfg.bags[0][0]=String(options.primary);
            else if (clip=="dual") cfg.bags[0][0]="A086";
            if (options.secondary) cfg.bags[0][1]=String(options.secondary);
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
            m=new Match(level,cfg,bank,bus,ctl,options.seed?uint(options.seed):97211);
            for each (var id:String in cfg.kit) hands.warm(id);
            // First clip runs a live round without touching any actor. Other
            // clips use fixed marks and no other AI, with regular starting HP.
            m.autoTest=clip!="outbreak";
            var warm:int=clip=="outbreak"?777:clip=="cast"?1525:904;
            for (var k:int=0;k<warm;k++) m.step(dt);
            if (m.autoTest) {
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
        private function button(k:int,down:Boolean):void {
            if (down && !ctl.held[k]) ctl.taps[k]=true;
            if (!down && ctl.held[k]) ctl.released[k]=true;
            ctl.held[k]=down;
        }
        private function operate(t:int):void {
            if (clip=="outbreak") {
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
            } else if (clip=="knife") {
                button(51,t==16);
                button(2,t>=56 && t<234);
            } else if (clip=="mount") {
                button(1,t>=12 && t<22);
                button(82,t==33);
                button(2,t>=61 && t<185);
            }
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
            for (var i:int=0;i<step;i++) {
                bus.frame=elapsed;
                operate(elapsed);m.step(dt);ctl.endFrame();elapsed++;
            }
            var cam:Lens=m.cam.view();
            c.clear(.38,.49,.56);
            level.draw(cam.vp,cam.eye,m.clock,cfg.highDetail);
            actors.draw(cam.vp,m.clock,m.drawItems(),cfg.highDetail,cfg.effects);
            rig.draw(m);c.present();
            if (clip=="skill" || clip=="cast") trace("POWER",elapsed,m.arms.code,rig.clip,rig.frame,m.arms.charge,
                m.arms.mag[0],m.arms.bonusRound,m.arms.infinite,m.arms.powers.dragon,m.arms.powers.flash);
            if (clip=="archery") trace("BOW",elapsed,m.arms.code,rig.clip,rig.frame,
                m.arms.heat,m.arms.mag[m.arms.slot],m.arms.projectiles.length);
            if (clip=="launcher") trace("MOUNT",elapsed,m.arms.aux,m.arms.auxRest,m.arms.report,
                rig.clip,rig.frame,m.arms.projectiles.length,m.arms.mag[0]);
            if (clip=="dual") trace("TIPS",elapsed,m.arms.pair.left,m.arms.pair.right,
                hands.leftTip.x,hands.leftTip.y,hands.rightTip.x,hands.rightTip.y,
                m.arms.leftAge,m.arms.rightAge);
            hud.draw(m,hands);painted=true;
        }
    }
}

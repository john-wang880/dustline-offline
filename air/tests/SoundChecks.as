package {
    import dust.*;
    import flash.display.Sprite;
    import flash.system.fscommand;
    import flash.events.Event;
    import flash.utils.ByteArray;
    import flash.utils.Endian;
    /** Test the same mixer as the desktop game, without assuming a sound card. */
    public final class SoundChecks extends Sprite {
        private var n:int,errors:int,cfg:Settings=new Settings(false);
        private var m:Match,bus:BattleSound,bank:Archive=new Archive(),guard:Fighter;
        public function SoundChecks() {addEventListener(Event.ENTER_FRAME,run);}
        private function check(ok:Boolean,key:String):void {
            if (!ok) {trace("FAIL",key,n);errors++;}
            n++;
        }
        private function setup():void {
            bank.items=MotionKit.items();
            var data:ByteArray=new ByteArray();data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);data.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            data.position=4;data.writeUnsignedInt(data.length-8);
            var sound:AudioBus=new AudioBus(cfg);sound.quiet=true;
            m=new Match(new Levels(null,data),cfg,bank,sound,new Controls(stage),4111);
            m.world.load([[0,-.5,0,120,1,120]]);
            m.me.form(false);m.me.body.reset(0,0,0);m.cam.reset(0);
            guard=m.units[1];guard.form(false);guard.botCode="A033";bus=m.fieldAudio;
        }
        private function weapons():void {
            guard.body.reset(3,0,0);
            var count:int=0;
            for (var code:String in bank.items) if ("AB".indexOf(code.charAt(0))>=0) {
                guard.botCode=code;
                check(bus.mix(guard,"distant",.23,.055),"in range "+code);
                var expected:String=BattleSound.report(bank.items[code],code.charAt(0)=="B");
                check(Cues.bank[expected]!=null && bus.cue==expected && bus.group=="near/R" &&
                    bus.pan>.76 && bus.volume>.19,"gun "+code);
                count++;
            }
            check(count==181,"primary and secondary");
            var catalog:Object={A033:"carbine",A020:"belt",A009:"sniper",B006:"pistol"};
            for (code in catalog) check(BattleSound.report(bank.items[code],code.charAt(0)=="B")==catalog[code],"family "+code);
        }
        private function position():void {
            guard.botCode="A033";guard.body.reset(-3,0,0);
            check(bus.mix(guard,"distant",.23,.055) && bus.pan<-.8 && bus.group=="near/L","left");
            var open:Number=bus.volume;
            m.world.addBox(-1.5,1,0,.15,3,3);
            check(bus.mix(guard,"distant",.23,.055) && Math.abs(bus.volume-open*.38)<.00001,"wall attenuation");
            guard.body.reset(19,0,0);
            check(bus.mix(guard,"distant",.23,.055) && bus.cue=="distant" && bus.group=="far/R" &&
                bus.volume>.03 && bus.volume<open*.4,"distance");
            m.cam.yaw=Math.PI;
            check(bus.mix(guard,"distant",.23,.055) && bus.group=="far/L" && bus.pan<-.8,"turn");
            guard.body.reset(41,0,0);
            check(!bus.mix(guard,"distant",.23,.055) && bus.cue=="" && bus.volume==0,"range");
            m.console.execute(m,"fly on");m.console.x=40;m.console.y=1.55;m.console.z=0;m.console.yaw=0;
            check(bus.mix(guard,"distant",.23,.055) && bus.cue=="carbine" && bus.pan>.7,"detached listener");
            m.console.execute(m,"fly off");
            guard.body.reset(3,0,0);guard.yaw=0;
            m.me.active=false;m.me.out=true;m.watched=guard;
            m.spectator.step(1/60,false);
            check(bus.mix(guard,"distant",.23,.055) && bus.group=="focus/gun" && bus.cue=="carbine" &&
                bus.spacing==0 && bus.volume>.52 && Math.abs(bus.pan)<.22,"watched gun priority");
            m.me.active=true;m.watched=m.me;m.spectator.step(1/60,false);
            m.cam.reset(0);
        }
        private function motion():void {
            guard.body.reset(2,0,0);guard.body.vx=4.92;
            guard.footsteps=1.91;guard.body.footfall="plank";
            bus.motion(guard,.016,0);
            check(guard.footsteps<.2 && bus.cue=="plank" && bus.group=="walk/R","surface");
            guard.footsteps=1.91;guard.body.tuckRatio=1;
            bus.motion(guard,.016,0);check(guard.footsteps==1.91,"no crouched footstep");
            guard.vanish=2;bus.motion(guard,.016,0);
            check(!guard.footsteps && !bus.mix(guard,"step",.4,.2),"invisible");
            guard.vanish=0;guard.body.reset(13,0,0);
            check(!bus.mix(guard,"step",.31,.16),"no distant step marker");
            guard.body.reset(3,0,0);
            var gun:Object=bank.items.A033,span:Number=gun.stats.reload;
            guard.reload=span;bus.motion(guard,.016,0);check(bus.cue=="unlatch","unlatch");
            bus.motion(guard,.016,span);check(bus.cue=="unlatch","paused reload");
            guard.reload=(1-gun.t[5])*span-.01;
            bus.motion(guard,.016,guard.reload+.016);check(bus.cue=="mag_seat","seat");
            guard.reload=.09*span-.003;bus.motion(guard,.016,guard.reload+.016);
            check(bus.cue=="bolt_close","rack");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            setup();weapons();position();motion();
            trace("SOUND checks",n,"errors",errors);fscommand("quit");
        }
    }
}

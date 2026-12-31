package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;
    public final class SpectatorChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive(),input:Controls;
        private var m:Match,s:Spectator,mother:Fighter,other:Fighter,rival:Fighter;
        private var errors:int,n:int;
        private var dt:Number=1/60;
        public function SpectatorChecks() {
            cfg.count=12;cfg.side=0;cfg.vol=0;cfg.voice=false;bank.items=MotionKit.items();
            input=new Controls(stage);
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,key:String):void {
            if (!ok) {trace("FAIL",m.map.id,key,n);errors++;}
            n++;
        }
        private function fresh(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            m=new Match(new Levels(null,data),cfg,bank,audio,input,4112);
            s=m.spectator;m.autoTest=m.started=true;
            m.world.load([[0,-.5,0,90,1,90]]);
            for each (var f:Fighter in m.units) f.active=false;
            mother=m.units[3];other=m.units[7];rival=m.units[1];
            m.me.form(true);m.me.out=true;m.me.active=false;m.me.body.reset(-8,0,0);
            mother.form(true,true);mother.body.reset(0,0,0);mother.yaw=0;
            other.form(true);other.body.reset(-2.5,0,-3);other.yaw=.47;
            rival.form(false);rival.body.reset(0,0,-6.5);
            m.cam.yaw=.427;
        }
        private function tap(key:int=0):void {
            if (key) input.taps[key]=true;
            m.clock+=dt;s.step(dt,true);input.endFrame();
        }
        private function seen(which:Fighter):Boolean {
            for each (var it:Object in m.drawItems()) if (it.id==which.id) return true;
            return false;
        }
        private function cycle():void {
            tap();check(m.watched==mother && s.valid && s.external && seen(mother),"ally first");
            var l:Lens=m.cam.view();
            check(l.eye.z>2.8 && l.eye.y>mother.body.eyeY && l.pitch<0,"behind");
            tap(1);check(m.watched==other && seen(other) && seen(mother),"next");
            tap(2);check(m.watched==mother,"previous");
            tap(2);check(m.watched==other,"previous wraps");
            tap(32);check(m.watched==mother,"space wraps");
            input.held[9]=true;tap(2);tap(86);input.held[9]=false;
            check(m.watched==mother && s.external,"scoreboard input isolated");
            tap(86);l=m.cam.view();
            check(m.watched==mother && !s.external && !seen(mother) && !s.shoulder &&
                l.eye.x==0 && l.eye.z==0 && l.eye.y==mother.body.eyeY,"eye hides self");
            tap(86);check(s.external && seen(mother),"shoulder visible");
            mother.form(false);tap();
            check(m.watched==other && s.external,"changed teams");
            other.active=false;tap();
            check(m.watched==rival && s.valid,"no surviving ally");
            tap(1);check(m.watched==mother,"cycle available enemies");
            other.form(true);tap();check(m.watched==other,"new ally takes priority");
            m.console.execute(m,"fly on");tap();
            check(!s.valid && !s.external && seen(m.watched),"detached camera");
            m.console.execute(m,"fly off");tap();
            check(s.valid && s.external && m.cam.yaw==.427,"no transfer of spectator input");
            m.me.out=false;m.me.respawn=.001;m.step(dt);
            check(m.me.active && m.me.infected && !s.valid && !s.external && m.watched==m.me &&
                !seen(m.me) && m.cam.view().eye.x==m.me.body.x,"return on actual respawn");
            m.start();check(!s.valid && m.watched==m.me && !s.external,"new round");
        }
        private function wall():void {
            tap();
            var p:Motor=mother.body;
            m.world.addBox(0,2,.78,10,4,.31);
            tap();
            check(!s.external && s.shoulder && s.x==0 && s.z==0 && !seen(mother),"close cover");
            var old:Number=0;
            for (var i:int=0;i<55;i++) {
                p.z-=.06;tap();
                var l:Lens=m.cam.view();
                var clear:Number=l.eye.z-p.z;
                check(l.eye.z<.624 && l.eye.z>=p.z && clear>=old-.001,"no wall clip during withdrawal");
                old=clear;
            }
            check(s.external && old>1.5,"restore shoulder");
            for (i=0;i<80;i++) {
                mother.yaw+=.045;p.z-=.008;tap();
                var x:Number=s.x-p.x,y:Number=s.y-p.eyeY,d:Number=s.z-p.z;
                var length:Number=Math.sqrt(x*x+y*y+d*d);
                check(m.world.raycast(p.x,p.eyeY,p.z,x,y,d,length)>=length-.0001,
                    "orbital camera sweep");
            }
            mother.yaw=0;mother.form(true,true);p.reset(0,0,0);
            m.world.load([[0,-.5,0,90,1,90]]);
            m.world.addBox(.16,2,.89,.21,4,.11);tap();
            check(!s.external,"thin post");
            m.world.load([[0,-.5,0,90,1,90]]);s.reset();tap();
            check(s.external,"no post");
            other.body.reset(.43,.16,.98);tap();
            check(!s.external && s.z==0 && !seen(mother) && seen(other),"no ally between camera and shoulder");
            other.body.reset(-4,0,-2);tap();
            check(!s.external,"short hold after obstruction");
            for (i=0;i<1/dt;i++) tap();
            check(s.external && seen(mother) && seen(other),"resume after pass");
            var ya:Number=s.az;mother.yaw=Math.PI;tap();
            check(Math.abs(s.az-ya)<.23,"no one-frame reversal");
            tap(86);mother.enemy=rival;rival.body.reset(0,3,-6);
            for (i=0;i<80;i++) tap();
            check(!s.external && s.el>.20,"pitch to a visible elevated target");
            m.world.addBox(0,3,-3,8,6,.12);
            for (i=0;i<80;i++) tap();
            check(s.el<0,"break tracking behind cover");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            for each (var meta:Object in MotionMaps.all()) {
                fresh(meta);cycle();
                for each (var hz:int in [30,60,120]) {dt=1/hz;fresh(meta);wall();}
            }
            trace("SPECTATOR checks",n,"errors",errors);
            fscommand("quit");
        }
    }
}

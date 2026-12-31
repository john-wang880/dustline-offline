package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;
    /**
     * Put every rifle stock, fixed blade and powered edge into a real
     * engagement with one round remaining and a reload in progress.
     */
    public final class GearChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var keys:Controls,m:Match,guard:Fighter,target:Fighter,ai:Tactics;
        private var n:int,errors:int,reason:String;
        public function GearChecks() {
            keys=new Controls(stage);bank.items=MotionKit.items();cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(test:Boolean,label:String):void {
            if (!test) {trace("FAIL",reason,label,n);errors++;}
            n++;
        }
        private function load(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            var snd:AudioBus=new AudioBus(cfg);snd.quiet=true;
            m=new Match(new Levels(null,data),cfg,bank,snd,keys,41133);ai=new Tactics(m);
            m.world.load([[0,-.5,0,120,1,120]]);
            m.started=m.autoTest=true;
            for each (var u:Fighter in m.units) u.active=false;
        }
        private function setup(code:String,hz:int,pass:int):void {
            reason=code+" @"+hz+" / "+pass;
            m.world.load([[0,-.5,0,120,1,120]]);
            guard=m.units[1];target=m.units[2];
            guard.form(false);guard.yaw=0;guard.protect=0;guard.postId=-1;
            guard.body.reset(0,0,1.18);
            guard.ammo=1;guard.reload=2;guard.botCode=code;
            target.form(true);target.body.reset(0,0,0);target.hp=56;
            m.strength=100;m.traces.length=0;m.events.length=0;cfg.effects=pass!=2;
        }
        private function step(dt:Number):void {
            m.clock+=dt;guard.tick(dt);target.tick(dt);ai.step(guard,dt);
        }
        private function test(code:String,hz:int,pass:int):void {
            setup(code,hz,pass);
            var dt:Number=1/hz,gun:Object=bank.items[code];
            var mounted:Boolean=Arsenal.hasBladeOrStock(gun.alt);
            var wind:Number=mounted?gun.mount[0]:.25;
            var span:Number=mounted?gun.mount[1]:.66;
            var kind:String=mounted?gun.alt:"knife";
            var i:int;
            for (i=0;i<hz && !guard.locked;i++) step(dt);
            check(guard.locked==target && guard.method==kind,"choose actual mounted attack or draw");
            if (!guard.locked) return;
            var v:Object=guard.pose(m.world),held:Number=guard.reload;
            check(guard.ammo==1 && held>0 && guard.equipping==0 && v.reload==0,"suspend loading while striking");
            check(v.code==(mounted?code:"C004") && v.blade==!mounted,"visible weapon");
            check(guard.attack==span && guard.wind==wind && Math.abs(v.contact-wind/span)<.0001,
                "shared timing");
            if (pass==1) m.world.addBox(0,1.3,.58,4,2.6,.08);
            if (pass==3) {target.form(true);target.hp=56;}
            if (pass==4) target.body.reset(0,0,-7);
            var age:Number=0,steps:int=Math.ceil((wind-.000001)/dt);
            for (i=0;i<steps-1;i++) {step(dt);age+=dt;}
            check(!m.traces.length && target.hp==56 && target.active,"no early contact");
            step(dt);age+=dt;
            check(guard.ammo==1 && guard.reload==held,"no free bullet or loading");
            check(!guard.locked && guard.delayed==0,"commitment discharged");
            if (pass==1 || pass==3 || pass==4) {
                check(!m.traces.length && target.active && target.hp==56,"no impact behind cover, on a new life or beyond reach");
                return;
            }
            check(!target.active && target.out && target.hp==0 && m.strength==100,"finisher only, no bonus");
            check(guard.body.z>1.17 && guard.body.z<1.19 && target.body.z==0,"no retreat from stationary mark");
            check(m.events.length==1 && m.events[0].cut && m.events[0].actor==guard.name,"feed matches");
            if (pass==2) check(!m.traces.length,"graphics off");
            else {
                var p:Object=m.traces[0];
                check(m.traces.length==1 && p && p.melee==kind && p.finish &&
                    p.time==m.clock && p.source==guard.id && p.id==target.id &&
                    p.z>.30 && p.z<.39,"contact landmark on the exact hit tick");
            }
            v=guard.pose(m.world);
            check(v.attack>=v.contact-.00001 && v.attack<=v.contact+dt/span+.00001 &&
                !v.wind && v.method==kind,"contact frame");
            while (age+dt<span-.000001) {step(dt);age+=dt;}
            check(guard.ammo==1 && guard.reload==held,"finish motion before reloading");
            for (i=0;i<hz*4 && guard.ammo==1;i++) step(dt);
            check(guard.ammo==gun.stats.stock && guard.reload<=0 && !guard.melee,"reload resumes once");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            load(MotionMaps.all()[0]);
            var list:Array=["A012"];
            for (var k:String in bank.items) if (Arsenal.hasBladeOrStock(bank.items[k].alt)) list.push(k);
            list.sort();check(list.length==23,"all 22 mounted and a plain rifle");
            for each (k in list) for each (var hz:int in [30,60,120])
                for (var pass:int=0;pass<5;pass++) test(k,hz,pass);
            trace("GEAR checks",n,"errors",errors,"weapons",list.length);
            fscommand("quit");
        }
    }
}

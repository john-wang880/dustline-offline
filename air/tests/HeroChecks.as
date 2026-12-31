package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;
    public final class HeroChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive(),keys:Controls;
        private var m:Match,a:Fighter,b:Fighter,runner:Fighter,ai:Tactics;
        private var n:int,errors:int;
        public function HeroChecks() {
            cfg.mode=1;cfg.vol=0;cfg.voice=false;cfg.side=0;
            bank.items=MotionKit.items();keys=new Controls(stage);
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
            m=new Match(new Levels(null,data),cfg,bank,audio,keys,3611);ai=new Tactics(m);
            a=m.units[1];b=m.units[2];runner=m.units[3];
        }
        private function reset():void {
            m.stand.reset();m.clock=2;
            m.ultimate=m.parkour=m.practice=false;m.over=0;
            m.started=m.autoTest=true;m.strength=250;
            m.world.load([[0,-.5,0,130,1,130]]);
            for each (var f:Fighter in m.units) f.active=false;
            m.me.form(false);m.me.body.reset(40,0,0);
            runner.form(true);runner.body.reset(0,0,0);runner.yaw=0;
            a.form(false);a.body.reset(0,0,-5);a.yaw=Math.PI;
            b.form(false);b.body.reset(-1,0,-5.5);b.yaw=Math.PI;
            a.protect=b.protect=0;a.enemy=b.enemy=runner;a.pilot.visible=b.pilot.visible=true;
        }
        private function advance(t:Number):Fighter {m.clock+=t;return m.stand.step(m);}
        private function choice():void {
            reset();m.strength=249;
            check(!advance(3) && !advance(4),"no early upgrade");
            m.perform();check(!m.me.hero,"local gate before full strength");
            m.strength=250;b.reload=2;
            check(!advance(.1) && !advance(1.32),"reaction");
            b.body.vx=1.1;b.body.vz=2.2;
            var old:uint=b.incarnation;
            check(advance(.04)==b && b.hero && !b.infected && b.body.meleeOnly && b.hp==7000 &&
                b.reload==0 && b.incarnation==old+1,"prioritise reloading defender");
            check(b.body.x==-1 && b.body.z==-5.5 && b.body.vx==1.1 && b.body.vz==2.2,"in-place");
            check(!advance(8.5) && !advance(6) && !a.hero,"one bot at a time");
            m.perform();
            check(m.me.hero && m.arms.knife && !m.arms.isGun && m.arms.kit.length==2 &&
                m.arms.kit[0]=="E004" && m.arms.kit[1]=="E007","player keeps independent E");
            m.me.form(false);b.form(true);m.clock+=1;
            check(advance(.2)==a && a.hero,"new candidate after loss");
            reset();a.locked=runner;
            check(!advance(.1) && advance(1.36)==b,"do not interrupt a blade");
            b.form(true);a.locked=null;
            check(!advance(4) && !advance(4) && advance(.4)==a,"fallback grace");
            reset();b.hp=30;a.body.reset(0,0,-9);
            check(!advance(.1) && advance(1.5)==b,"wounded candidate");
            reset();m.me.form(false,true,true);
            check(!advance(.1) && !advance(2) && !a.hero && !b.hero,"local hero suppresses bots");
            reset();m.ultimate=true;
            check(!advance(2) && !advance(6),"no classic rule in ultimate");
            m.ultimate=false;m.practice=true;check(!advance(2) && !advance(6),"no sparring upgrade");
            m.practice=false;m.parkour=true;check(!advance(2) && !advance(6),"no parkour upgrade");
            reset();m.started=false;check(!advance(2) && !advance(6),"no warm-up upgrade");
            reset();m.over=5;check(!advance(2) && !advance(6),"no post-round upgrade");
            reset();m.world.addBox(0,1,-3,7,3,.14);
            check(!advance(3) && !advance(2),"obstruction");
            reset();runner.vanish=3;check(!advance(1) && !advance(2),"hidden");
            runner.vanish=0;runner.injection=2;check(!advance(1),"respect cure");
            runner.injection=0;a.enemy=b.enemy=null;check(!advance(1),"no current target");
        }
        private function footwork(hz:int):void {
            var dt:Number=1/hz;
            reset();b.active=m.me.active=false;
            a.form(false,true,true);a.body.reset(0,0,-4.1);a.protect=0;
            var duel:SwordDodge=runner.pilot.duel;
            duel.observe(1,runner.id,a,4,.92,false);
            check(duel.side!=0,"approach visibly readied sword");
            duel.observe(1.02,runner.id,a,4,.94,true);
            check(duel.side!=0,"no pre-emptive release");
            duel.observe(1.16,runner.id,a,4,.94,true);
            check(duel.side!=0,"reaction delay before pursuit");
            duel.observe(1.30,runner.id,a,4,.94,true);
            check(duel.side==0,"move in after observed swing");
            duel.observe(1.39,runner.id,a,4,.94,false);
            check(duel.side==0,"commit to pursuit");
            a.form(false,true,true);
            duel.observe(1.4,runner.id,a,4,.91,false);
            check(duel.side!=0,"clear prior attack on new life");
            duel.observe(1.5,runner.id,a,4,.1,false);
            check(duel.side==0,"straight pursuit from behind");
            duel.observe(2,runner.id,a,4,.92,true);
            duel.observe(2.3,runner.id,a,4,.92,true);
            check(duel.side!=0,"break sight resets the read");
            duel.reset();
            for (var level:int=0;level<=2;level++) {
                reset();cfg.hunter=level;b.active=m.me.active=false;runner.cool=30;
                a.form(false,true,true);a.protect=0;a.body.reset(0,0,-4.1);
                for (var i:int=0;i<int(.2*hz);i++) {
                    m.clock+=dt;runner.tick(dt);ai.step(runner,dt);
                    check(runner.body.vx*runner.body.vx+runner.body.vz*runner.body.vz<=5.69*5.69+.001,"normal speed");
                }
                check(runner.enemy==a && (Math.abs(runner.body.x)>.32)==(level==2),"lateral approach only on hard");
                for (i=0;i<2*hz && !runner.locked;i++) {m.clock+=dt;runner.tick(dt);ai.step(runner,dt);}
                check(runner.locked==a,"cannot stall an engagement");
            }
            reset();a.form(false,true,true);a.body.reset(0,0,-4.14);
            b.active=m.me.active=false;runner.form(true,true);runner.rush(cfg);
            m.clock+=dt;runner.tick(dt);ai.step(runner,dt);
            check(runner.guarded && !runner.pilot.duel.side,"shield does not grant a dodge");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            for each (var meta:Object in MotionMaps.all()) {
                fresh(meta);choice();
                for each (var hz:int in [30,60,120]) footwork(hz);
            }
            trace("HERO checks",n,"errors",errors);
            fscommand("quit");
        }
    }
}

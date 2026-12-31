package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Exercise the local controls through the client simulation. */
    public final class ConsoleChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function ConsoleChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,what:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",game.map.id,what);}
        }
        private function loadLevel(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);
            data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            cfg.resetRules();cfg.side=0;cfg.count=16;cfg.starters=1;
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            game=new Match(new Levels(null,data),cfg,bank,audio,input,720757+cursor);
        }
        private var c:LocalConsole,me:Fighter,a:Fighter,b:Fighter;
        private function reset():void {
            input.clear();c=game.console;c.execute(game,"reset");c.open();
            game.start();game.started=game.autoTest=true;
            game.world.load([[0,-.5,0,110,1,110]]);
            me=game.me;a=game.units[1];b=game.units[2];
            for each (var f:Fighter in game.units) {
                f.form(f==a);f.lifeAge=7;f.protect=0;
                f.body.reset(f==me?0:f.id+5,0,0);
            }
            game.cam.reset(0);game.cam.pitch=0;game.arms.reset(true);
        }
        private function advance(n:int,hz:int=60):void {
            for (var i:int=0;i<n;i++) {game.step(1/hz);input.endFrame();}
        }
        private function parser():void {
            var v:LocalConsole=new LocalConsole();
            check(!v.enabled,"off by default");
            for each (var key:int in [71,79,68,32,49,13]) v.type(null,key);
            check(v.god && !v.ammo && !v.flying && !v.error,"god 1");
            v.type(null,38);check(v.line=="god 1","recall");
            v.type(null,46);check(!v.line,"clear");
            for each (var s:String in ["fly 2","all twice","od","aaa","god off on","help 1",
                                       "god | ammo", "god;fly", "reset on", "god off\nfly", "fly abc"]) {
                v.execute(null,s);check(v.error && v.god && !v.ammo && !v.flying,"reject "+s);
            }
            v.execute(null,"   aMmO   On ");check(!v.error && v.god && v.ammo,"case and spaces");
            v.type(null,99);check(v.has("all"),"numpad");
            v.type(null,48);check(!v.enabled,"clear all");
            v.type(null,52);check(v.has("all"),"all on");
            v.execute(null,"reset");check(!v.enabled,"reset");
            v.execute(null,"help");check(!v.error && !v.enabled,"help");
            for (var j:int=0;j<60;j++) v.type(null,79);
            check(v.line.length==36,"input bound");
            var fresh:LocalConsole=new LocalConsole();
            check(!fresh.enabled && fresh.previous=="","nothing persists");
        }
        private function immunity():void {
            reset();
            c.execute(game,"god");
            check(!game.scratch(a,me,true) && game.serum==5 && !me.infected,"no serum cost");
            check(!game.pulseHit(a,me) && me.hp==100 && a.dose==0,"beam");
            check(game.scratch(a,b,true) && b.infected && game.strength==125,"bot is still vulnerable");
            me.form(true);game.arms.reset(false);
            var defender:Fighter=game.units[3];
            check(!game.damage(defender,me,7000,true,true,"刀") && me.hp==3000 && !me.out,"immune after form");
            check(!game.damage(defender,me,700,false,false,"枪") && me.slow==0,"no stagger");
            check(game.damage(defender,b,200,false,false,"枪") && b.slow>0,"other bot slows");
            c.execute(game,"god off");
            check(game.damage(defender,me,7000,true,true,"刀") && me.out,"off");
            game.start();game.started=false;
            me.marked=me.starter=true;c.execute(game,"god on");game.elapsed=14.99;
            var x:Number=me.body.x,z:Number=me.body.z;
            advance(1);
            check(me.infected && me.alpha && x==me.body.x && z==me.body.z,"outbreak still happens in place");
        }
        private function ammoChecks(hz:int):void {
            cfg.bags[cfg.bag][0]="A051";
            reset();
            var w:Arsenal=game.arms;
            w.thrown=true;w.aux=0;w.mag[0]=w.reserve[0]=0;w.battery=.1;
            c.execute(game,"ammo on");
            check(!w.thrown && w.aux>0 && w.mag[0]==w.maxima[0] && w.reserve[0]==w.full[0] &&
                  w.infinite && w.battery==16,"immediate refill");
            input.held[1]=input.taps[1]=true;advance(hz,hz);
            check(w.mag[0]==w.maxima[0] && w.shotAge<.18 && w.flash<=1,"unlimited bullets");
            input.clear();advance(hz,hz);
            c.execute(game,"ammo off");
            input.held[1]=input.taps[1]=true;advance(1,hz);
            check(!w.infinite && w.mag[0]==w.maxima[0]-1,"normal ammunition restored");
            input.clear();advance(hz,hz);
            for each (var enabled:Boolean in [true,false]) {
                c.execute(game,enabled?"ammo on":"ammo off");
                w.select(3,true);
                input.taps[1]=input.held[1]=true;advance(int(.44*hz),hz);
                input.held[1]=false;input.released[1]=true;advance(2*hz,hz);
                check(w.thrown!=enabled && w.slot!=3,"grenade "+enabled+"/"+hz);
            }
            me.form(true,true,true);game.finale=true;w.reset(false);w.select(1,true);
            me.pulse.cells=2;c.execute(game,"ammo on");
            me.pulse.player(game,DT,true,true);
            for (var i:int=0;i<30;i++) me.pulse.player(game,DT,false,true);
            check(me.pulse.cells==TwinPulse.CAPACITY && me.pulse.cool>0,"infinite cells");
            c.execute(game,"ammo off");me.pulse.tick(1);
            for (i=0;i<30;i++) me.pulse.player(game,DT,i==0,false);
            check(me.pulse.cells==TwinPulse.CAPACITY-1,"normal cells");
        }
        private function camera(hz:int):void {
            reset();
            c.pace=1;
            var p:Motor=me.body;
            var x:Number=p.x,z:Number=p.z,hp:int=me.hp;
            var yaw:Number=game.cam.yaw,pitch:Number=game.cam.pitch;
            var mag:int=game.arms.mag[0];
            c.execute(game,"fly 1");
            check(c.flying && !c.god,"independent flight");
            var ox:Number=c.x,oy:Number=c.y,oz:Number=c.z;
            input.held[87]=input.held[68]=input.held[32]=input.held[1]=input.held[2]=true;
            input.taps[1]=input.taps[2]=input.taps[50]=input.taps[70]=input.taps[69]=true;
            advance(hz,hz);
            var dist:Number=Math.sqrt((c.x-ox)*(c.x-ox)+(c.y-oy)*(c.y-oy)+(c.z-oz)*(c.z-oz));
            check(Math.abs(dist-7)<.0001,"normalized diagonal flight "+hz);
            check(x==p.x && z==p.z && p.grounded && p.y==0,"stationary body "+hz);
            check(me.hp==hp && !me.hero && me.cool==0 && game.arms.mag[0]==mag &&
                game.arms.slot==0 && !game.arms.action,"flight does not use weapon or skill");
            var own:Boolean=false;
            for each (var o:Object in game.drawItems()) if (o.id==0) own=true;
            check(own,"body visible to camera");
            input.clear();input.wheel=-19;input.dx=150;input.dy=18;advance(1,hz);
            check(c.speed==48 && game.cam.yaw==yaw && game.cam.pitch==pitch,"separate camera and zoom");
            input.held[32]=true;advance(2*hz,hz);check(c.y==48,"upper bound");
            input.clear();input.held[17]=true;advance(2*hz,hz);check(c.y==.45,"lower bound");
            input.clear();input.taps[86]=true;advance(1,hz);
            var l:Lens=game.cam.view();
            check(l.eye.y==36 && l.eye.z==9 && l.pitch< -1.3,"overhead");
            input.taps[82]=true;advance(1,hz);
            check(Math.abs(c.y-oy)<.0001 && Math.abs(c.z-oz)<.0001,"return behind body");
            game.serum=0;
            check(game.scratch(a,me,true) && me.infected && game.strength==125,"unattended infection");
            check(me.body==p && x==p.x && z==p.z && c.flying,"no teleport from free camera");
            c.execute(game,"fly 0");
            check(!c.flying && game.watched==me && Math.abs(game.cam.view().eye.z-z)<.06,"return first person");
            c.execute(game,"all on");game.start();
            check(c.has("all") && me.active && !me.infected && game.strength==100,"settings survive new round");
            c.execute(game,"reset");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);parser();immunity();
            for each (var hz:int in [30,60,120]) {
                ammoChecks(hz);camera(hz);
            }
            trace("CONSOLE",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

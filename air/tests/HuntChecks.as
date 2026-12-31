package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Independent target choice, fixed reach, dodge windows and aim commitment. */
    public final class HuntChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function HuntChecks() {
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
        private var bot:Fighter,guard:Fighter,lone:Fighter,helper:Fighter,pilot:Tactics;
        private function reset(level:int,cooperation:int=0):void {
            input.clear();
            game.start();game.started=true;game.autoTest=true;
            cfg.hunter=level;cfg.coordination=cooperation;cfg.infect=false;
            game.world.load([[0,-.5,0,100,1,100]]);
            pilot=new Tactics(game);
            for each (var f:Fighter in game.units) {
                f.form(f.id==1);f.active=false;f.protect=0;f.lifeAge=3;f.rest=0;
                f.body.reset(0,0,0);f.yaw=Math.PI;f.cool=16;
            }
            bot=game.units[1];guard=game.units[2];lone=game.units[3];helper=game.units[4];
            bot.active=guard.active=true;bot.yaw=0;guard.body.reset(0,0,-8);
        }
        private function momentum(level:int):void {
            reset(level);
            lone.active=true;lone.body.reset(0,0,7);lone.yaw=0;
            bot.body.vz=-4.8;
            pilot.step(bot,DT);
            check(bot.enemy==(level==2 ? guard : lone),"turning cost only on hard");
            lone.body.reset(0,0,1.65);bot.check=0;
            pilot.step(bot,DT);
            check(bot.enemy==lone,"nearby target overrides previous pursuit");
            reset(level);
            lone.active=true;lone.body.reset(0,0,7);lone.yaw=0;
            bot.body.vz=-4.8;game.world.addBox(0,1,-4,5,3,.25);
            pilot.step(bot,DT);
            check(bot.enemy==lone,"never stick with an unseen target over a closer visible one");
        }
        private function crowd(level:int,coord:int):void {
            reset(level,coord);
            lone.active=helper.active=true;
            lone.body.reset(8.75,0,0);lone.yaw=Math.PI/2;
            helper.body.reset(-1.35,0,-9.4);
            pilot.step(bot,DT);
            check(bot.enemy==(level==0 ? guard : lone),"unattended lane "+level+"/"+coord);
            check(!bot.locked && guard.hp==100 && lone.hp==100,"no distant swipe");
            if (level==0) return;
            reset(level,coord);
            lone.active=true;lone.body.reset(8.75,0,0);lone.yaw=Math.PI/2;lone.reload=2;
            pilot.step(bot,DT);
            check(bot.enemy==lone,"visible reload "+level+"/"+coord);
            reset(level,coord);lone.active=true;lone.body.reset(8.75,0,0);lone.yaw=Math.PI/2;
            lone.reload=2;
            game.world.addBox(4,1,0,1,3,4);
            pilot.step(bot,DT);
            check(bot.enemy==guard,"never use the reload behind the wall");
            reset(level,coord);
            guard.vanish=1;guard.body.reset(0,0,-1.35);lone.active=true;lone.body.reset(8.75,0,0);
            pilot.step(bot,DT);
            check(bot.enemy==lone && !bot.locked,"respect invisibility");
            reset(level,coord);
            lone.active=helper.active=true;
            helper.body.reset(-1,0,-2.3);guard.body.reset(0,0,-1.6);
            lone.body.reset(5,0,0);lone.reload=2;
            pilot.step(bot,DT);
            check(bot.locked==guard,"finish in-range victim instead of turning around");
        }
        private function runIn(level:int,hz:int,variant:int):void {
            var dt:Number=1/hz;
            reset(level);
            var b:Motor=bot.body,g:Motor=guard.body;
            g.reset(0,0,-2.77);g.vz=4.92;b.vz=-5.68;
            pilot.step(bot,dt);
            check(bot.locked==guard && bot.heavy && guard.hp==100 && bot.delayed>0,
                "only start on convergence "+hz+"/"+variant);
            if (variant==1) game.world.addBox(0,1,-1.38,4,3,.16);
            if (variant==2) {guard.form(false);guard.protect=0;}
            if (variant==4) {
                var old:Number=b.z,velocity:Number=b.vz;
                game.damage(guard,bot,500,false,false,"试射");
                check(Math.abs(bot.stride-.2)<.000001 && b.z==old && b.vz==velocity,"slow but never shove");
            }
            var shouldHit:Boolean=variant==0 || variant==3;
            var atContact:Number=0;
            for (var tick:int=0;tick<Math.ceil(.211*hz);tick++) {
                if (variant==0) g.step(dt,0,1,4.92,false);
                if (variant>=3) g.step(dt,0,-1,variant==3?6.28:4.92,false);
                var pending:Boolean=bot.locked!=null;
                bot.tick(dt);pilot.step(bot,dt);
                if (pending && !bot.locked) atContact=Match.distance(b,g);
            }
            if (variant>=3) check((atContact<=2.1)==shouldHit,"true contact distance "+atContact+"/"+hz);
            check(shouldHit==guard.infected,"reach and life "+variant+"/"+hz);
            check((shouldHit?125:100)==game.strength,"only completed scratch "+variant+"/"+hz);
            check(bot.clawed==(shouldHit?1:0),"one credit "+variant+"/"+hz);
            if (variant==0) {
                check(Match.distance(b,g)<2.11,"resolve in actual reach");
                check(bot.recoverClaw>0 && bot.skill==0,"natural recovery");
            }
            reset(level);guard.body.reset(0,0,-2.7);
            guard.body.vz=-4.92;
            pilot.step(bot,dt);
            check(!bot.locked && guard.hp==100,"do not strike into empty space");
        }
        private function runner(level:int,hz:int):void {
            reset(level);
            var g:Motor=guard.body,dt:Number=1/hz;
            g.reset(-2,0,-7);g.vx=4;
            for (var i:int=0;i<hz*4.5 && !guard.infected;i++) {
                g.step(dt,1,0,4,false);
                bot.tick(dt);pilot.step(bot,dt);
                if (i%int(hz/4)==0) {
                    var b:Motor=bot.body;
                    check(b.vx*b.vx+b.vz*b.vz<=5.70*5.70,"no extra speed "+hz);
                }
            }
            check(guard.infected && bot.clawed==1,"catch unarmed runner "+level+"/"+hz);
        }
        private function equip(hz:int):void {
            var dt:Number=1/hz;
            reset(1);
            var before:int=guard.kills;
            guard.botCode="A012";guard.ammo=12;bot.hp=760;
            guard.body.reset(0,0,-2.49);
            pilot.step(guard,dt);
            check(guard.melee && guard.equipping==.37 && !guard.locked,"draw blade "+hz);
            var n:int=0;
            while (++n/hz<.37) {
                guard.tick(dt);pilot.step(guard,dt);
                check(!guard.locked && guard.ammo==12 && guard.attack==0,"no instant strike");
            }
            guard.tick(dt);pilot.step(guard,dt);
            check(guard.locked==bot && guard.method=="knife" && bot.hp==760,"swing after draw "+hz);
            for (n=0;n<Math.ceil(.26*hz);n++) {guard.tick(dt);pilot.step(guard,dt);}
            check(bot.out && guard.kills==before+1 && guard.ammo==12 && game.strength==100,"one knife kill");
            for (n=0;n<Math.ceil(.44*hz);n++) {guard.tick(dt);pilot.step(guard,dt);}
            check(!guard.melee && guard.equipping>0,"redraw rifle "+hz);
            guard.form(true);
            check(guard.equipping==0 && !guard.melee,"infection cancels draw");
            for each (var id:String in ["A080","A033"]) {
                reset(1);
                before=guard.kills;
                guard.botCode=id;guard.ammo=1;guard.reload=2;
                bot.hp=120;guard.body.reset(0,0,-1.75);
                var gun:Object=bank.items[id],limit:int=0;
                while (!guard.locked && limit++<hz) {guard.tick(dt);pilot.step(guard,dt);}
                check(guard.locked==bot && !guard.melee && guard.method==gun.alt && guard.reload>0,
                    "reloading mount "+id+"/"+hz);
                check(guard.equipping==0 && guard.attack==gun.mount[1] && guard.delayed==gun.mount[0],
                    "same tuned weapon timing "+id);
                var pause:Number=guard.reload;
                while (guard.locked && limit++<3*hz) {
                    guard.tick(dt);pilot.step(guard,dt);
                    check(guard.reload==pause && guard.ammo==1,"paused through contact "+id);
                }
                check(bot.out && guard.kills==before+1 && game.strength==100,"mounted cut "+id+" HP "+bot.hp+" kills "+(guard.kills-before));
                for (n=0;n<hz;n++) {guard.tick(dt);pilot.step(guard,dt);}
                check(guard.reload<pause,"restore reload "+id);
            }
        }
        private function leadTests():void {
            // Independent outputs from tools/learn_claw.py. Rotate and mirror
            // every example so no world axis can leak into the prediction.
            var profiles:Array=[
                [2.75,0,true,0,0,0,5.69,0,0,1,1,0,0,-1.07683693],
                [2.75,0,true,0,0,0,2.84,0,0,1,1,1,0,1.51734038],
                [2.15,.2,true,-.47,4.6,3.2,2.52,-.6,.4,0,0,1,1,-.26789316],
                [1.74,0,false,4.9,0,0,1.15,0,0,1,1,1,0,.76299150],
                [2.18,1.06,true,-4.1,-1.78,0,3.58,1,5,0,1,0,0,-3.82954176],
                [1.32,-1.05,true,.71,.18,5.69,.17,-2.94,0,1,0,0,1,-3.64563367]
            ];
            var p:Motor=new Motor(game.world),q:Motor=new Motor(game.world);
            for (var i:int=0;i<72;i++) {
                var x:Number=Math.cos(i*.161),z:Number=Math.sin(i*.161),mirror:Number=i%2?1:-1;
                for each (var a:Array in profiles) {
                    p.x=3.1*i;p.y=1.27;p.z=-.41*i;
                    q.x=p.x+x*a[0];q.y=p.y+a[1];q.z=p.z+z*a[0];
                    q.vx=x*a[3]-z*a[4]*mirror;q.vz=z*a[3]+x*a[4]*mirror;q.vy=a[5];
                    p.vx=x*a[6]-z*a[7]*mirror;p.vz=z*a[6]+x*a[7]*mirror;p.vy=a[8];
                    p.grounded=Boolean(a[9]);q.grounded=Boolean(a[10]);
                    var score:Number=ClawLead.score(p,q,a[2],a[11],a[12]);
                    check(Math.abs(score-a[13])<.000001,"local model coefficients "+score+"/"+a[13]);
                }
            }
            p.x=q.x;p.z=q.z;p.y=q.y;
            check(isFinite(ClawLead.score(p,q,true,true,false)),"coincident scores");
        }
        private function slowedClaw():void {
            reset(2);
            var p:Motor=bot.body,q:Motor=guard.body;
            q.reset(0,0,-2.93);q.vz=4;p.vz=-2.84;
            bot.slow=.18;bot.slowFactor=.5;
            pilot.step(bot,DT);
            check(bot.enemy==guard && !bot.locked && bot.rest<=0,"do not swing early under fire");
            q.vz=0;
            var turns:int=0;
            while (!bot.locked && turns++<44) {bot.tick(DT);pilot.step(bot,DT);}
            check(bot.locked==guard && guard.hp==100,"close and commit without dealing instant damage");
            var yaw:Number=bot.attackYaw,when:Number=bot.delayed;
            q.reset(4,0,-5);
            for (var n:int=0;n<16;n++) {
                bot.tick(DT);pilot.step(bot,DT);
                if (bot.locked) check(bot.attackYaw==yaw,"no tracking after commitment");
            }
            check(guard.hp==100 && !bot.locked && when>.15,"normal wind-up and whiff");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            leadTests();slowedClaw();
            for (var h:int=0;h<3;h++) {
                momentum(h);
                for (var c:int=0;c<3;c++) crowd(h,c);
                if (h==0) continue;
                for each (var hz:int in [30,60,120]) {
                    for (var v:int=0;v<5;v++) runIn(h,hz,v);
                    runner(h,hz);
                }
            }
            for each (var speed:int in [30,60,120]) equip(speed);
            trace("HUNT",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

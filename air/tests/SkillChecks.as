package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Trigger timing, charge ledgers, skill damage and life boundaries. */
    public final class SkillChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function SkillChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,what:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",game.map.id,hz,w.code,what);}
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
        private var w:Arsenal,me:Fighter,hz:int=60;
        private function preset(id:String):void {
            input.clear();cfg.bag=0;
            cfg.bags[0]=["A012","B006","C002","D009"];
            var n:int="ABCD".indexOf(id.charAt(0));
            cfg.bags[0][n]=id;
            game.start();game.started=game.autoTest=true;
            game.world.load([[0,-.5,0,110,1,110]]);
            me=game.me;w=game.arms;
            for each (var f:Fighter in game.units) {
                f.form(f!=me);f.body.reset(f==me?0:12+f.id,0,0);f.protect=0;
            }
            game.cam.reset(0);game.cam.pitch=0;
            w.reset(true);w.select(n,true);
        }
        private function step(n:int=1):void {
            for (var i:int=0;i<n;i++) {game.step(1/hz);input.endFrame();}
        }
        private function down(k:int):void {
            if (!input.held[k]) input.taps[k]=true;
            input.held[k]=true;
        }
        private function up(k:int):void {
            input.released[k]=input.held[k];input.held[k]=false;
        }
        private function tap(k:int):void {down(k);step();up(k);step();}
        private function park(n:int,d:Number,side:Number=0):Fighter {
            var f:Fighter=game.units[n];
            f.body.reset(side,0,-d);
            return f;
        }
        private function aim(d:Number,y:Number=1.11):void {
            game.cam.reset(0);game.cam.pitch=Math.atan2(y-me.body.eyeY,d);
        }
        private function near(n:Number,t:Number):Boolean {return Math.abs(n-t)<.00001;}
        private function clocks():void {
            for each (var id:String in ["A113","A097","A120","A118"]) {
                preset(id);
                var secs:int=id=="A113"?25:id=="A097"?20:id=="A120"?22:10;
                check(w.charge==0,"clean charge");
                tap(id=="A118"?2:70);
                check(w.charge<.01 && !w.infinite && !w.bonusRound && !w.rush,"denied empty");
                step(secs*hz-3);
                check(w.charge<1 && w.charge>.996,"one frame left");
                step();check(w.charge==1,"filled by holding current bag");
                cfg.kit[0]="A003";w.bagChange();step(hz);
                check(w.charge==0 && w.powers.level(id)==1,"meter stays on weapon");
                cfg.kit[0]=id;w.bagChange();step(hz);
                check(w.charge==1,"restored own meter");
                w.reset(true);
                check(w.charge==0 && !w.powers.dragon && !w.rush && !w.powers.rage,"new round");
            }
            preset("A118");step(10*hz);down(2);step();
            check(w.rush==2.5 && w.charge==0 && w.powers.gesture=="alt","rush starts");
            up(2);step(int(2.5*hz));
            check(w.rush==0 && w.charge<.01,"rush expires");
            w.select(1,true);step(hz);
            check(w.powers.level("A118")>=.1 && w.charge==0,"held in current bag");
            cfg.kit[0]="A113";w.bagChange();var remaining:Number=w.powers.level("A118");
            step(3*hz);check(w.powers.level("A118")==remaining && near(w.powers.level("A113"),.12),"stored bag stops charging");
            preset("A097");
            game.damage(me,park(1,2),1,false,false,"手枪","B006");
            check(!w.charge,"offhand never charges active primary");
        }
        private function awaken():void {
            preset("A097");
            var a:Fighter=park(1,1.55),b:Fighter=park(2,2.6);
            a.hp=b.hp=15000;
            aim(1.55);tap(1);
            check(near(w.charge,.13+2/(20*hz)),"one hit charge per shell");
            step(20*hz);
            tap(82);tap(70);check(w.action=="reload" && w.charge==1 && !w.bonusRound,"cannot awaken during reload");
            step(6*hz);
            w.mag[0]=0;
            tap(70);
            check(w.bonusRound && w.powers.awoken && w.charge==0 && !w.infinite,"one complimentary shell");
            w.select(1,true);check(!w.bonusRound,"stored shell does not transfer");
            w.select(0,true);step(hz);
            check(w.bonusRound && w.charge==0,"armed shell survives switch without recharge");
            a.hp=b.hp=15000;aim(1.55);tap(1);
            check(a.hp==15000-Math.round(1320*1.85) && b.hp<15000,"awakened penetration and power "+a.hp);
            check(!w.bonusRound && w.mag[0]==0 && w.powers.flash=="awaken" && w.charge<.005,"single free shot, no refill from itself");
            step(hz);tap(1);
            check(w.action=="reload" && !w.powers.awoken,"empty magazine after special");
            preset("A097");step(20*hz);tap(70);var q:int=w.mag[0];
            tap(1);check(!w.bonusRound && w.mag[0]==q && w.charge<.005,"miss also consumes charge");
            step(hz);tap(1);check(w.mag[0]==q-1,"second shot normal");
        }
        private function dragon():void {
            preset("A113");step(25*hz);
            var n:int=w.mag[0];
            down(70);step();up(70);
            check(w.powers.dragon==8 && w.infinite && w.charge==0,"dragon active");
            down(1);step(2*hz);up(1);
            check(w.mag[0]==n && w.powers.dragon==6 && !w.charge,"no cost or recharge");
            w.select(1,true);var side:int=w.mag[1];
            tap(1);check(!w.infinite && w.mag[1]==side-1,"dragon stays with rifle");
            w.select(0,true);step(6*hz-3);
            check(w.infinite && !w.charge,"last frame");
            step();check(!w.infinite && !w.powers.dragon,"dragon expires on time");
            tap(1);check(w.mag[0]==n-1 && w.charge<.01,"back to normal fire");
            preset("A113");step(25*hz);tap(70);
            me.form(true);w.reset(false);
            check(!w.powers.dragon && !w.infinite && !w.powers.awoken,"infection cancels active buff");
            me.form(false);w.reset(false);check(!w.infinite && !w.charge,"cure does not restore active buff");
        }
        private function storm():void {
            preset("A120");
            step(22*hz);
            var a:Fighter=park(1,5),b:Fighter=park(2,10,.7),c:Fighter=park(3,8,1.9);
            var behind:Fighter=park(4,-4),covered:Fighter=park(5,14),side:Fighter=park(6,7,-.96);
            game.world.addBox(0,1,-12,4,3,.024);
            game.world.addBox(-.6,1,-4.6,.37,3,.3);
            var ammo:int=w.mag[0];game.cam.pitch=0;
            tap(70);
            check(a.hp==1900 && b.hp==1900,"forward column");
            check(c.hp==3000 && behind.hp==3000 && covered.hp==3000 && side.hp==3000,"back, lateral and obscured opponents untouched");
            check(w.charge<.01 && w.mag[0]==ammo && w.attackWait>.5 && w.powers.gesture=="skill","skill recovery and no feedback loop");
            tap(1);check(w.mag[0]==ammo,"cannot overlap storm and fire");
            step(hz);tap(1);check(w.mag[0]==ammo-1,"independent primary after recovery");
        }
        private function rage():void {
            preset("A121");tap(2);
            check(!w.powers.rage && !w.bonusRound,"cannot select empty reserve");
            var victim:Fighter=park(1,1.5);
            victim.hp=victim.maxHP=50000;
            for (var i:int=0;i<10;i++) {aim(1.5);tap(1);step(int(hz*.54));}
            check(w.charge==3,"three charge cap "+w.charge);
            tap(2);check(w.bonusRound && w.powers.rage,"rage selected");
            var clip:int=w.mag[0];
            var hp:int=victim.hp;
            aim(1.5);tap(1);
            check(w.charge==2 && w.mag[0]==clip && w.powers.flash=="rage","one stored shell");
            check(hp-victim.hp==Math.round(936*.7),"five grouped rage pellets "+(hp-victim.hp));
            var current:int=victim.hp;
            step(int(.87*hz));
            check(victim.hp==current && victim.slow<=0,"burn delay");
            step(int(3.5*hz));
            check(victim.hp==current-400 && victim.slow<=0 && w.charge==2,"four ticks without charge or slow");
            aim(1.5);tap(1);
            check(w.charge==1 && w.mag[0]==clip,"second round");
            victim.form(true);victim.protect=0;
            step(2*hz);
            check(victim.hp==3000,"burn never crosses lives");
            aim(1.5);tap(1);
            check(!w.bonusRound && !w.powers.rage && w.charge==0 && w.mag[0]==clip,"auto return to ordinary shells");
            step(hz);aim(1.5);tap(1);
            check(w.action=="reload" && clip==0 && w.mag[0]==0 && w.charge==0,"ordinary shot cannot borrow a special round");
            w.refill();clip=w.mag[0];aim(1.5);tap(1);
            check(w.mag[0]==clip-1 && near(w.charge,.34),"ordinary pellets charge once after special");
        }
        private function refund():void {
            for each (var id:String in ["A078","A120"]) {
                preset(id);
                var q:int=w.maxima[0]-7;
                w.mag[0]=q;
                var f:Fighter=park(1,1.77);
                f.hp=1;aim(1.77,1.63);tap(1);
                var delta:int=id=="A078"?5:2;
                check(!f.active && w.mag[0]==q-1+delta,"head elimination returns rounds");
                check(game.strength==100,"refund does not add attack power");
                preset(id);w.mag[0]=q;
                f=park(1,1.77);f.hp=1;aim(1.77);tap(1);
                check(!f.active && w.mag[0]==q-1+(id=="A078"?5:0),"chest refund rule");
                preset(id);w.mag[0]=q;
                f=park(1,1.77);f.hp=1;
                game.damage(me,f,5000,false,true,"榴弹","D001");
                check(w.mag[0]==q,"thrown equipment never transfers kill credit");
            }
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                clocks();awaken();dragon();storm();rage();refund();
            }
            trace("SKILLS",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

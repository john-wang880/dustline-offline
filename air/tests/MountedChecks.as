package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    // Exercise the production step function with one physical press per hold.
    // We advance the clock ourselves so no bot, pickup or frame time can
    // affect the measurement. Never fake a repeated click on a held key.
    public final class MountedChecks extends Sprite {
        private const STEP:Number=1/60;
        private var bank:Archive=new Archive();
        private var cfg:Settings=new Settings();
        private var input:Controls;
        private var game:Match;
        private var target:Fighter;
        private var w:Arsenal;
        private var tick:int=0,checks:int,errors:int;
        private var hits:Array,starts:Array;
        private var codes:Array=[];
        private var now:String="";
        public function MountedChecks() {
            var bytes:ByteArray=new ByteArray();
            bytes.endian=Endian.LITTLE_ENDIAN;
            bytes.writeUTFBytes("DLV1");
            bytes.writeUnsignedInt(0);
            bytes.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            bytes.position=4;
            bytes.writeUnsignedInt(bytes.length-8);
            cfg.mode=3;cfg.vol=0;cfg.bag=0;cfg.voice=false;
            cfg.bags=[["A080","B006","C002","D009"],["A113","B036","C012","D016"],["A009","B003","C032","D010"]];
            bank.items=MotionKit.items();
            input=new Controls(stage);
            var sound:AudioBus=new AudioBus(cfg);
            sound.quiet=true;
            game=new Match(new Levels(null,bytes),cfg,bank,sound,input,25321);
            target=game.units[1];w=game.arms;
            for (var id:String in bank.items) {
                var entry:Object=bank.items[id];
                if (entry.alt=="bayonet" || entry.alt=="butt") codes.push(id);
            }
            codes.sort();
            check(codes.length==20,"expected fifteen blades and five buttstocks");
            addEventListener(Event.ENTER_FRAME,advance);
        }
        private function check(ok:Boolean,why:String):void {
            checks++;
            if (!ok) {errors++;if (errors<50) trace("FAIL",now,tick,why,w.action,w.age,w.code);}
        }
        private function equip(id:String):void {
            input.clear();now=id;
            var slot:int=id.charAt(0)=="B" ? 1 : 0;
            cfg.bags[0]=["A080","B006","C002","D009"];
            cfg.kit[slot]=id;
            game.me.form(false);game.duel();game.strength=100;
            w.reset(true);w.select(slot,true);
            target.maxHP=target.hp=50000000;
            starts=[];hits=[];tick=0;
        }
        private function press(k:int):void {
            input.taps[k]=!input.held[k];input.held[k]=true;
        }
        private function release(k:int):void {
            input.released[k]=input.held[k];input.held[k]=false;
        }
        private function step(count:int=1):void {
            while (count-->0) {
                tick++;game.clock+=STEP;
                var before:Number=target.hp;
                w.step(STEP);
                if (w.action=="alt" && w.age==0) starts.push(tick);
                if (target.hp<before) hits.push(tick);
                input.endFrame();
            }
        }
        private function ticks(t:Number):int {return Math.ceil((t-.000001)*60);}
        private function exercise(id:String,when:Number,contact:Boolean):void {
            equip(id);
            var k:int=w.slot,period:int=ticks(w.item.mount[1]),wind:int=ticks(w.item.mount[0]);
            var magazine:int=Math.max(0,w.maxima[k]-3),reserve:int=w.reserve[k];
            var reload:Boolean=when>=0;
            var frozen:Number;
            if (!contact) target.body.z-=12;
            w.mag[k]=magazine;
            if (reload) {
                press(82);
                if (when>0) {step();release(82);step(int(when*ticks(w.duration))-1);}
                frozen=w.loadProgress;
            }
            var at:int=tick+1;
            press(2);
            step();
            check(w.mounted && w.repeatHeld && w.action=="alt","physical press starts a strike");
            check(reload==w.loadPaused,"paused only when reloading");
            if (reload) {
                check(Math.abs(w.loadProgress-frozen)<.000001,"did not transfer ammo on press");
                check(w.reloadBlend==1,"begins on matching reload frame");
            }
            var i:int;
            for (i=0;i<4;i++) {
                step(wind);
                check(w.confirmed && contact==w.landed,"contact against real collision geometry");
                check(w.poseAge<=w.age+.000001 && w.poseAge>=w.contact-.000001,"pose and impact clock");
                check(w.mag[k]==magazine && w.reserve[k]==reserve,"no rounds generated mid attack");
                if (reload) check(w.loadProgress==frozen,"reload frame unchanged between strikes");
                if (i==3) release(2);
                step(period-wind);
            }
            check(starts.length==4 && hits.length==(contact?4:0),"exactly four starts and expected hits");
            for (i=0;i<4;i++) {
                check(starts[i]==at+i*period,"attack cycle "+i);
                if (contact) check(hits[i]==at+wind+i*period,"hit tick "+i);
            }
            if (reload) {
                check(w.action=="reload" && !w.loadPaused,"release resumes interrupted load");
                check(Math.abs(w.u-frozen)<.000001,"same fraction on return");
                var left:int=ticks(w.duration-w.age);
                step(left-1);
                check(w.mag[k]==magazine,"no early seat");
                step();
                check(w.mag[k]==(w.s.shell ? magazine+1 : w.maxima[k]),"feed exactly once");
            }
            step(320);
            check(starts.length==4 && !w.repeatHeld && !w.action,"no queued attack after release");
            check(w.mag[k]+w.reserve[k]==magazine+reserve,"conserved total ammunition");
            if (reload) check(w.mag[k]==w.maxima[k],"magazine full on completion");
            if (contact && when==.5) trace("HOLD",id,"period",period,"starts",starts,"hits",hits);
        }
        private function interruptions(id:String):void {
            equip(id);
            var period:int=ticks(w.item.mount[1]);
            press(2);release(2);step(period*2+4);
            check(starts.length==1 && hits.length==1,"click between simulation ticks");
            equip(id);
            press(2);step(period);release(2);step(period+1);
            check(starts.length==1 && hits.length==1,"release at last frame");
            equip(id);
            press(2);step(period-3);release(2);step();press(2);release(2);step(period*2);
            check(starts.length==2 && hits.length==2,"late intentional tap queues exactly one");
            equip(id);
            w.mag[w.slot]=0;press(82);step(6);press(2);step(3);
            press(51);step(period*2);
            check(!w.loadPaused && w.slot==2 && hits.length==0,"switch cancels pending contact and load");
            equip(id);
            press(2);step(4);w.disarm();input.clear();step(2*period);
            check(starts.length==1 && hits.length==1,"opening menu clears held input");
            equip(id);
            w.mag[w.slot]=0;press(82);step(6);press(2);step(2);w.refill();release(2);step(period*2);
            check(starts.length==1 && w.mag[w.slot]==w.maxima[w.slot] && w.reserve[w.slot]==w.full[w.slot] &&
                !w.action && !w.loadPaused,"pickup while reload interrupted");
            equip(id);
            press(2);step(2);game.me.form(true);w.reset(false);step(period*2);
            check(!w.repeatHeld && !w.loadPaused && hits.length==0,"infection cancels pending damage");
        }
        private function regressions():void {
            for each (var id:String in ["A120","B036"]) {
                equip(id);press(2);step(230);
                check(starts.length==1 && hits.length==1,"single-use alternate does not auto-repeat");
            }
            equip("A117");press(2);step(150);release(2);step(5);
            check(w.aimed && !w.repeatHeld && starts.length==0,"scope still toggles");
            press(2);step(10);check(!w.aimed,"scope releases with second press");
            equip("A033");game.start();w.select(0,true);
            var me:Fighter=game.me;
            for (var i:int=0;i<12;i++) {
                game.duel();
                game.damage(me,target,50000,true,false,"刺刀");
                check(me.chain==i+1 && game.events[0].chain==i+1 && game.comboCount==i+1,"round cumulative");
                me.tick(30);me.form(true);me.form(false);
                check(me.chain==i+1,"timeout and form changes preserve count");
            }
            game.start();check(me.chain==0 && game.comboCount==0 && !game.events.length,"round clears count");
            for each (var sign:int in [-1,1]) {
                var a:Vector.<Number>=Vector.<Number>([2,0,0,1,0,3,0,2,0,0,4*sign,3]);
                var b:Vector.<Number>=Vector.<Number>([-2,0,0,3,0,-3,0,4,0,0,4*sign,5]);
                for (i=0;i<=20;i++) {
                    var c:Vector.<Number>=a.concat();
                    RigidBlend.mix(c,b,0,i/20);
                    check(Math.abs(c[0]*c[0]+c[4]*c[4]-4)<.0001 && Math.abs(c[1]*c[1]+c[5]*c[5]-9)<.0001 &&
                        Math.abs(c[0]*c[1]+c[4]*c[5])<.0001 && c[10]==4*sign,"no flattening or mirroring");
                    check(Math.abs(c[3]-1-i/10)<.0001 && Math.abs(c[11]-3-i/10)<.0001,"linear translation");
                }
            }
        }
        private function advance(e:Event):void {
            if (codes.length) {
                var id:String=codes.shift();
                exercise(id,-1,true);exercise(id,.5,true);exercise(id,0,true);
                exercise(id,.98,false);interruptions(id);return;
            }
            removeEventListener(Event.ENTER_FRAME,advance);
            regressions();
            trace("MOUNTED checks",checks,"errors",errors);
            fscommand("quit");
        }
    }
}

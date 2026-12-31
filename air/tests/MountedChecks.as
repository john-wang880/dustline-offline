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
        private var cfg:Settings=new Settings(false);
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
        private function optics():void {
            var raws:Object=MotionKit.items();
            var count:int=0,gold:int=0;
            for (var id:String in bank.items) {
                if ("ABCD".indexOf(id.charAt(0))<0) continue;
                var raw:Object=raws[id],tuned:Object=bank.items[id];
                var high:Boolean=raw.family=="狙击";
                var boost:Number=high ? (raw.stats.period<.7?1.8:2.3) : 1;
                if (raw.gold) gold++;
                for (var key:String in raw.impact) for (var j:int=0;j<raw.impact[key].length;j++) {
                    var want:Number=Math.round(raw.impact[key][j]*boost)*(raw.gold?2:1);
                    if (j==1 && (id.charAt(0)=="C" || key=="heavy" && ["bayonet","butt","saber","fang"].indexOf(raw.alt)>=0)) want=Math.round(want*1.50);
                    check(tuned.impact[key][j]==want,id+" power "+key+j);
                }
                if (!high) continue;
                count++;equip(id);cfg.effects=false;
                var fov:Number=game.cam.view().fov;
                var reference:Number=Math.tan(fov/(2*Lens.DEG));
                for (var i:int=1;i<=2;i++) {
                    press(2);step(48);press(2);step(50);
                    check(w.aimed && w.scopeLevel==i && !w.repeatHeld,"one edge per hold");
                    release(2);step(20);
                    var observed:Number=reference/Math.tan(game.cam.view().fov/(2*Lens.DEG));
                    check(w.scopeLevel==i && Math.abs(observed-4*i)<.001,"magnification "+observed);
                    var oldHP:Number=target.hp;
                    game.cam.reset(0);game.cam.pitch=i==1?-.19:.012;
                    game.strength=100;
                    press(1);step();release(1);step();
                    var expected:Number=(id=="A117"?tuned.impact.full:tuned.impact.base)[i-1];
                    check(oldHP-target.hp==expected,"live shot "+(oldHP-target.hp)+" vs "+expected);
                    check(w.scopeLevel==i && w.aimed,"firing keeps stage");
                    if (i==2) break;
                    step(ticks(tuned.stats.period)+5);
                }
                press(2);step(60);
                check(!w.aimed && !w.scopeLevel && w.zoom==0,"third press leaves scope during cooldown");
                release(2);step();press(2);step();release(2);step();press(2);step();
                w.select(1,true);
                check(!w.zoom && !w.aimed && !w.scopeLevel,"switching resets optics");
            }
            check(count==24 && gold==30,"sniper and gold roster");
            trace("POWER",count,"rifles",gold,"gold items");
        }
        private function regressions():void {
            for each (var id:String in ["A120","B036"]) {
                equip(id);press(2);step(230);
                check(starts.length==1 && hits.length==1,"single-use alternate does not auto-repeat");
                equip(id);w.mag[w.slot]-=3;
                var magazine:int=w.mag[w.slot];
                press(82);step();release(82);step(9);
                var time:Number=w.loadProgress;
                press(2);step();
                check(w.action=="alt" && w.loadPaused && !w.repeatHeld,"attached blade interrupts on press");
                step(ticks(w.item.mount[1]));
                check(w.action=="reload" && !w.loadPaused && w.mag[w.slot]==magazine &&
                    Math.abs(w.loadProgress-time)<.0001,"resumes on the same reload frame");
                step(230);release(2);
                check(starts.length==1 && hits.length==1 && w.mag[w.slot]==w.maxima[w.slot],
                    "single blade still needs a second press");
            }
            equip("A117");press(2);step(150);release(2);step(5);
            check(w.aimed && !w.repeatHeld && starts.length==0,"scope still toggles");
            press(2);step(10);check(w.aimed && w.scopeLevel==2,"second press 8x");
            release(2);step();press(2);step();check(!w.aimed,"scope releases with third press");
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
        private function loadouts():void {
            equip("A127");
            var plain:Array=["A012","B001","C002","D001"],set:Array=["A127","B006","C003","D009"];
            cfg.bags=[plain.concat(),plain.concat(),plain.concat()];
            w.reset(true);
            var rifle:int=w.full[0],pistol:int=w.full[1],i:int;
            for (i=0;i<=4;i++) {
                cfg.bags[2]=set.slice(0,i).concat(plain.slice(i));
                cfg.bags[1]=cfg.bags[2].concat();w.bagChange();
                check(w.goldMags==i && !w.gold,"best set across bags supplies ammunition only");
                check(w.reserve[0]==rifle+i*w.maxima[0] && w.reserve[1]==pistol+i*w.maxima[1],"one spare magazine per gold part");
            }
            w.reserve[0]--;w.reserve[1]-=6;
            cfg.bags[1]=cfg.bags[2]=plain.concat();w.bagChange();
            check(w.reserve[0]==rifle && w.reserve[1]==pistol,"detach a partially spent set");
            cfg.bags[2]=set.concat();w.bagChange();
            check(w.reserve[0]==w.full[0]-1 && w.reserve[1]==w.full[1]-6,"restore partial extras");
            w.reserve[0]=w.reserve[1]=0;
            for (i=0;i<3;i++) {
                cfg.bags[2]=plain.concat();w.bagChange();
                cfg.bags[2]=set.concat();w.bagChange();
                check(w.reserve[0]==0 && w.reserve[1]==0,"switching sets cannot restore spent ammunition");
            }
            w.refill();w.bagChange();
            check(w.reserve[0]==w.full[0] && w.reserve[1]==w.full[1],"physical pickup refills the whole kit");
            cfg.bags[0]=["A095","B001","C002","D001"];w.bagChange();
            check(w.maxima[0]==900 && w.mag[0]==900 && w.reserve[0]==0,"continuous feed extensions");
            w.mag[0]=41;cfg.bags[2]=plain.concat();w.bagChange();
            cfg.bags[2]=set.concat();w.bagChange();
            check(w.mag[0]==41,"no cell created when removing an empty extension");
            cfg.bags[0]=set.concat();w.reset(true);w.select(0,true);
            check(w.gold && w.maxima[0]==38 && w.full[0]==342,"four gold items and a phantom");
            w.mag[0]=0;
            press(70);press(1);step();release(70);step(60);
            check(w.infinite && w.mag[0]==0 && w.shotAge<.20 && w.reserve[0]==342,"empty rifle fires during enhancement");
            release(1);step(280);
            check(!w.infinite && w.mag[0]==0 && w.reserve[0]==342,"finite magazines after 5.5s");
            cfg.bags=[plain.concat(),plain.concat(),plain.concat()];input.clear();
        }
        private function advance(e:Event):void {
            if (codes.length) {
                var id:String=codes.shift();
                exercise(id,-1,true);exercise(id,.5,true);exercise(id,0,true);
                exercise(id,.98,false);interruptions(id);return;
            }
            removeEventListener(Event.ENTER_FRAME,advance);
            optics();regressions();loadouts();
            trace("MOUNTED checks",checks,"errors",errors);
            fscommand("quit");
        }
    }
}

package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Play the actual sparring logic on every map and at multiple rates. */
    public final class SparChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private var s:Sparring,rival:Fighter;
        public function SparChecks() {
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
            cfg.resetRules();cfg.mode=3;cfg.bags[0]=["A033","B006","C029","D009"];cfg.bag=0;cfg.side=0;cfg.count=16;cfg.starters=1;
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            game=new Match(new Levels(null,data),cfg,bank,audio,input,720757+cursor);
        }
        private var w:Arsenal,me:Fighter,hz:int=60;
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
        private function begin():void {
            input.clear();game.start();s=game.sparring;
            w=game.arms;me=game.me;rival=game.units[1];
        }
        private function still():void {
            begin();step(2*hz);
            check(game.practice && s.mode==0 && w.code=="C029" && rival.hp==360 && !s.cuts,"default drill");
            check(s.reach>1.9 && s.reach<2.12 && game.canSee(me.body,rival.body),"visible setup");
            tap(2);step(hz);
            check(!rival.active && s.cuts==1 && s.hits==1 && s.lastDamage==360 && me.chain==1,"knife result");
            me.body.x+=.43;
            var x:Number=me.body.x;
            step(hz);
            check(rival.hp==360 && rival.active && !rival.out && Math.abs(me.body.x-x)<.001,"only rival respawns");
            tap(72);check(s.mode==0 && rival.hp==3000 && s.cuts==0 && me.chain==1,"change health keeps chain");
            game.cam.yaw=Math.PI;tap(2);step(hz);
            check(s.hits==0 && s.cuts==1 && s.lastDamage==0 && rival.hp==3000,"miss recorded");
            w.mag[0]=0;w.thrown=true;tap(84);
            check(w.mag[0]==w.maxima[0] && !w.thrown && w.slot==2 && me.chain==1 &&
                  !rival.locked && game.cam.yaw==0,"full reset");
        }
        private function strafe():void {
            begin();tap(71);
            check(s.mode==1 && rival.hp==3000 && !rival.locked,"strafe drill");
            var p:Motor=rival.body,home:Number=p.x,lo:Number=home,hi:Number=home;
            var bad:Boolean=false,d:Number;
            for (var i:int=0;i<hz*6;i++) {
                var x:Number=p.x;
                step();
                d=Math.abs(p.x-x);
                bad=bad || d>5.6/hz || p.y< -1 || !game.canSee(me.body,p) || rival.locked!=null;
                lo=Math.min(lo,p.x);hi=Math.max(hi,p.x);
            }
            check(!bad && hi>home+.66 && lo<home-.66,"left and right visible, floor stable "+lo+" "+hi);
            tap(72);check(rival.hp==360 && s.mode==1,"training health change");
            tap(71);tap(71);check(s.mode==0 && rival.hp==360,"mode wraps");
            check(me.hp==100 && me.active && rival.infected && !game.over,"training does not end");
        }
        private function claws():void {
            begin();tap(71);tap(71);
            var distance:Number=s.reach;
            check(s.mode==2 && rival.hp==3000 && distance>=3.7 && distance<=6.1,"challenge start "+distance);
            var time:int,contacts:int;
            while (time++<hz*9 && !s.missed) step();
            check(s.missed==1 && !s.blocks,"incoming live AI");
            check(!me.infected && me.hp==100 && !game.infections && !rival.clawed && !me.down &&
                  !rival.chain && !game.events.length && game.strength==100,"no resource or score effects");
            tap(84);time=0;
            while (time++<hz*9 && !s.blocks) {
                if (s.primed && rival.delayed<=.109 && !w.action) {
                    contacts++;
                    down(2);step();up(2);
                } else step();
            }
            check(s.blocks==1 && contacts==1 && rival.stunned>0 && w.bladeDrive.counter,"one parry");
            step(int(hz*.52));
            check(s.hits==1 && s.lastDamage>=1255 && game.strength==100 && !me.infected,"counter hit "+s.lastDamage);
            step(hz*3);
            check(s.blocks==1 && s.missed>=2 && game.serum==(cfg.serum?5:0),"genuine repeated attacks");
            tap(84);time=0;
            while (time++<hz*5 && !s.primed) step();
            check(s.primed && rival.locked==me,"wind starts");
            tap(71);step(hz);
            check(!s.primed && s.mode==0 && !rival.locked && !s.blocks && !s.missed &&
                !game.infections && !me.infected && me.hp==100,"mode clears delayed claw");
        }
        private function run(e:Event):void {
            if (cursor==maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                trace("SPARRING",count,"checks",errors,"errors");fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                for (var level:int=0;level<3;level++) {
                    cfg.hunter=level;
                    if (level==1) still();
                    strafe();claws();
                }
            }
            trace("TRAINED",game.map.id,count,errors);
        }
    }
}

package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** The same movement bindings, boxes, trigger bands and timer as play. */
    public final class CourseChecks extends Sprite {
        private var maps:Array=MotionMaps.all(),slot:int,checks:int,errors:int;
        private var input:Controls,bank:Archive=new Archive(),cfg:Settings=new Settings(false);
        private var game:Match;
        private var chains:int=0;
        public function CourseChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.mode=2;cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(test:Boolean,reason:String):void {
            checks++;
            if (!test) {errors++;trace("FAIL",game.map.id,game.drill,reason);}
        }
        private function play(route:int,hz:int,save:Boolean=true):void {
            game.training(route);
            var d:Object=game.map.drills[route],p:Motor=game.me.body;
            var a:JumpGuide=game.coach;
            game.arms.select(route==2?2:0,true);
            var first:Number=game.record;
            var jump:int=Math.round(hz*.4);
            var releases:int=0,count:int=d.heights.length;
            for (var i:int=0;i<4*hz && !a.finished;i++) {
                var brake:Boolean=game.map.id=="fort" && ((route==0 && game.platform==1 && p.z<8.12) ||
                    (route==1 && p.z<18.95));
                input.held[87]=!brake;
                input.held[32]=i>=jump;
                input.held[17]=route==2 && i>=jump+Math.round(.1*hz);
                game.step(1/hz);
                input.endFrame();
                if (p.landed && p.launched) chains++;
                if (p.landed) releases++;
            }
            input.held[87]=input.held[32]=input.held[17]=false;
            check(a.finished && a.current==count && game.platform==count,
                "completion at "+hz+" Hz, reached "+game.platform+" with "+game.arms.code+" z "+p.z+" y "+p.y);
            check(a.splits.length==count && game.attempts>=count && releases>=count,"all contacts counted");
            check(a.timed==save,"assisted flag");
            var finish:Number=game.runTime;
            check(!save || game.record>0 && game.record<=finish,"personal best");
            check(save || game.record==first,"assisted run cannot replace time");
            for (i=0;i<10;i++) {game.step(1/hz);input.endFrame();}
            check(finish==game.runTime,"clock stops on final contact");
            if (save) {
                game.training(route);
                check(game.record==a.oldTime && a.oldSplit.length==count,"read local splits");
                check(a.previous.length>12 && a.previous.length%3==0,"read position trace");
                var ok:Boolean=true;
                for each (var f:Number in a.previous) if (!isFinite(f) || Math.abs(f)>90) ok=false;
                check(ok,"valid trace coordinates");
            }
        }
        private function misses():void {
            game.training(2);
            for (var i:int=0;i<82;i++) {
                input.held[87]=true;
                input.held[32]=i==24;
                game.step(1/60);input.endFrame();
            }
            input.held[87]=input.held[32]=false;
            check(!game.coach.finished && game.coach.hold>0 && game.coach.notice.indexOf("收腿")>=0,
                  "ordinary jump feedback "+game.coach.notice);
            input.taps[78]=true;game.step(1/60);input.endFrame();
            check(game.drill==0 && game.coach.current==0 && game.runTime==0,"N starts next lane cleanly");
            var mode:int=game.coach.mode;
            input.taps[71]=true;game.step(1/60);input.endFrame();
            check(game.coach.mode==(mode+1)%3,"G cycles view");
            input.taps[82]=true;game.step(1/60);input.endFrame();
            check(!game.coach.finished && !game.attempts && game.record>0,"R keeps local best");
        }
        private function run(e:Event):void {
            if (slot==maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                check(chains>0,"same tick takeoff and landing exercised");
                trace("COURSE chains",chains,"checks",checks,"errors",errors);
                fscommand("quit");return;
            }
            var meta:Object=maps[slot++];
            var b:ByteArray=new ByteArray();b.endian=Endian.LITTLE_ENDIAN;
            b.writeUTFBytes("DLV1");b.writeUnsignedInt(0);b.writeUTFBytes(JSON.stringify(meta));
            b.position=4;b.writeUnsignedInt(b.length-8);
            cfg.drill=0;cfg.map=Settings.MAPS.indexOf(meta.id);
            var a:AudioBus=new AudioBus(cfg);a.quiet=true;
            game=new Match(new Levels(null,b),cfg,bank,a,input,50741);
            for (var route:int=0;route<3;route++) {
                check(game.record==0 || game.drill!=route,"separate best times");
                for each (var hz:int in [30,60,120]) play(route,hz);
            }
            misses();
            game.console.god=true;play(0,60,false);
            game.console.god=false;
            trace("COURSES",game.map.id,checks,errors);
        }
    }
}

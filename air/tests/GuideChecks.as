package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Verify actual assignments, then walk to a real elevated position. */
    public final class GuideChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int,arrivals:int;
        private var pairs:int,pathCount:int;
        private const DT:Number=1/60;
        public function GuideChecks() {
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
        private var walks:int,backs:int,worst:Number=0,hard:int;
        private function lane(i:int,hz:int):void {
            var run:Object=game.map.drills[i],g:PostGuide=game.guide;
            var start:Array=run.start;
            var end:Number=(run.landings || run.centers)[run.heights.length-1];
            var point:Array=g.spot(i);
            var d:int=0,high:int=0;
            if (Math.abs(point[0]-start[0])>3.65 || Math.abs(point[2]-end)>5 ||
                Math.abs(point[1]-run.heights[run.heights.length-1])>.13) return;
            var jumps:int=0,passed:int=0,p:Motor=game.me.body;
            var blade:Boolean=i==2;
            input.clear();game.autoTest=true;game.start();
            p.reset(start[0],start[1],start[2]);game.cam.reset(0);
            game.arms.select(blade?2:0,true);
            g.select(i);
            var bad:int=0,out:Number=0,suggest:Boolean=false;
            for (var t:int=0;t<hz*4;t++) {
                input.held[87]=true;
                input.held[32]=t>=Math.round(hz*.4);
                input.held[17]=blade && t>=Math.round(hz*.5);
                game.step(1/hz);input.endFrame();
                if (t==0) check(g.planned && g.active,"plan on "+run.title);
                if (p.z>end+.7) {
                    var back:Number=g.nextZ-p.z;
                    if (back>.31) bad++;
                    out=Math.max(out,back);
                    if (g.action=="起跳后收腿") suggest=true;
                }
                if (p.launched) jumps++;
                if (p.landed && Math.abs(p.landY-run.heights[passed])<.1) {
                    passed++;
                    if (passed==run.heights.length) break;
                }
            }
            walks++;
            if (bad>0) backs++;
            worst=Math.max(worst,out);
            if (blade && !suggest) hard++;
            if (hz==60 || bad || passed!=run.heights.length || blade&&!suggest)
                trace("LANE",game.map.id,i,hz,"hops",passed,jumps,"back",bad,out.toFixed(2),
                    "tuck",suggest,"distance",g.distance.toFixed(2));
            check(bad==0 && (!blade || suggest),"directions "+run.title+" "+hz);
            check(passed==run.heights.length,"completed "+run.title);
            check(game.arms.slot==(blade?2:0) && g.active && isFinite(g.distance),
                  "same gear & guide "+run.title);
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                trace("GUIDE",walks,"walks",backs,"backwards",worst,"m",hard,"missed tucks",count,"checks",errors,"errors");
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for (var i:int=0;i<3;i++) {
                for each (var hz:int in [30,60,120]) lane(i,hz);
            }
        }
    }
}

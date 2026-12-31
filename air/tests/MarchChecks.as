package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Verify actual assignments, then walk to a real elevated position. */
    public final class MarchChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int,arrivals:int;
        private var paths:int,success:int,late:int,slips:int,stalled:int;
        private const DT:Number=1/60;
        public function MarchChecks() {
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
        // The route graph is only an estimate. Actually walk every path as a
        // rifleman. No attacks or enemies interrupt this isolated movement test.
        private function walk(slot:int):void {
            var g:PostGuide=game.guide;
            var point:Array=g.spot(slot);
            var goal:Motor=new Motor(game.world);
            goal.reset(point[0],point[1]+.018,point[2]);
            var best:int=5000,worst:int=0,lateHere:int=0;
            var actor:int=0;
            for each (var sp:Object in game.map.spawns) {
                var p:Motor=new Motor(game.world);
                p.reset(sp.x,sp.y+.018,sp.z);
                var ai:BotPilot=new BotPilot(game.nav,p,1+(actor++%15));
                paths++;
                var ok:Boolean=true;
                var current:Number=0,longest:Number=0;
                var jumps:int=0,climbs:int=0;
                for (var i:int=0;i<1500;i++) {
                    var x:Number=p.x,y:Number=p.y,z:Number=p.z;
                    ai.step(DT,goal,4.92);
                    if (p.launched) jumps++;
                    if (p.climbing) climbs++;
                    var dx:Number=p.x-x,dz:Number=p.z-z;
                    var moved:Number=Math.sqrt(dx*dx+dz*dz);
                    if (moved>.148 || Math.abs(p.y-y)>.46 || !isFinite(p.x+p.y+p.z) || p.y<-.2)
                        ok=false;
                    if (moved<.01 && Math.abs(p.y-y)<.01) current++;
                    else current=0;
                    longest=Math.max(longest,current);
                    if (p.grounded && Math.abs(p.y-goal.y)<.37 && Match.distance(p,goal)<1.92) break;
                }
                if (i>=900) {late++;lateHere++;}
                if (i<1500) success++;
                if (!ok) slips++;
                if (longest>130) stalled++;
                if (i>=1080 || !ok || longest>130) trace("MARCH",game.map.id,slot+1,actor-1,
                    sp.x,sp.y,sp.z,i,jumps,climbs,Math.round(longest),p.x.toFixed(2),
                    p.y.toFixed(2),p.z.toFixed(2),ok);
                check(ok && i<1500,"walk within step budget "+slot+" start "+actor);
                best=Math.min(best,i);worst=Math.max(worst,i);
            }
            trace("POST_WALK",game.map.id,slot+1,best,worst,lateHere);
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                check(paths>=512 && paths==success,"all spawn-to-post walks");
                trace("MARCHES",success,"/",paths,"late",late,"slips",slips,"stalled",stalled,count,"checks",errors,"errors");
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for (var i:int=0;i<4;i++) walk(i);
        }
    }
}

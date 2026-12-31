package {
    import dust.BotNav;
    import dust.BotPilot;
    import dust.CollisionWorld;
    import dust.Motor;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.getTimer;

    /** Independent of rendering, sound, weapons, hit points and the match RNG. */
    public final class PilotChecks extends Sprite {
        private const DT:Number = 1/60;
        private var levels:Array = MotionMaps.all();
        private var checks:int, errors:int, levelIndex:int;
        private var scene:CollisionWorld = new CollisionWorld();

        public function PilotChecks() {
            addEventListener(Event.ENTER_FRAME,measure);
        }

        private function measure(event:Event):void {
            if (levelIndex>=levels.length) {
                removeEventListener(Event.ENTER_FRAME,measure);
                trace("PILOTS",checks,"checks",errors,"failed");
                fscommand("quit");
                return;
            }
            var level:Object = levels[levelIndex++];
            var start:int = getTimer();
            scene.load(level.boxes,level.stairs,level.ladders);
            var nav:BotNav = new BotNav(scene,level.gaps,level.drills);
            trace("NAV",level.id,nav.count,"locations",getTimer()-start,"ms");
            crowd(level,nav);
            drills(level,nav);
            combinations(level,nav);
        }

        private function check(ok:Boolean, label:String):void {
            checks++;
            if (!ok) {
                errors++;
                trace("FAIL",label);
            }
        }

        private function drills(m:Object, nav:BotNav):void {
            for (var j:int=0; j<m.drills.length; j++) {
                var d:Object = m.drills[j];
                var target:Motor = new Motor(scene);
                var last:int = d.heights.length-1;
                target.reset(d.start[0],d.heights[last],d.centers[last]-(last==2 ? 1 : 0));
                var p:Motor = new Motor(scene);
                var ai:BotPilot = new BotPilot(nav,p,j+1);
                p.infected = true;
                p.reset(d.start[0],d.start[1],d.start[2]);
                var hits:int = 0, jumps:int = 0;
                for (var i:int=0; i<330; i++) {
                    ai.step(DT,target,6.2);
                    if (p.landed && Math.abs(p.landY-d.heights[hits])<.005) hits++;
                    if (p.launched) jumps++;
                    if (p.grounded && Math.abs(p.y-target.y)<.1 &&
                        Math.abs(p.x-target.x)<1.35 && Math.abs(p.z-target.z)<1.35) break;
                }
                check(i<330 && hits==last+1 && jumps==last+1,"landings "+m.id+" "+j);
            }
        }

        private function combinations(m:Object, nav:BotNav):void {
            var passes:int = 0, total:int = 0, worst:int = 0;
            for each (var dest:Array in m.posts) {
                for (var j:int=0; j<m.start.length; j++) {
                    var origin:Array = m.start[j];
                    if (Math.abs(origin[0]-dest[0])+Math.abs(origin[2]-dest[2])<2) continue;
                    var target:Motor = new Motor(scene);
                    target.reset(dest[0],dest[1],dest[2]);
                    var p:Motor = new Motor(scene);
                    var ai:BotPilot = new BotPilot(nav,p,j+1);
                    p.infected = true;
                    p.reset(origin[0],origin[1],origin[2]);
                    total++;
                    for (var i:int=0; i<1080; i++) {
                        ai.step(DT,target,5.6);
                        var dx:Number = p.x-target.x, dy:Number = p.y-target.y, dz:Number = p.z-target.z;
                        if (ai.visible && dx*dx+dy*dy+dz*dz<1.78*1.78) {
                            passes++;
                            if (i>worst) worst = i;
                            break;
                        }
                    }
                    check(i<1080,"route "+m.id+" from "+origin+" to "+dest+" at "+p.x+","+p.y+","+p.z);
                }
            }
            trace("ROUTES",m.id,passes,total,"longest",worst,"ticks");
        }

        // Five pursuing mutants, ten moving humans and one scripted local
        // player. Choose closest rivals from the current positions every tick.
        private function crowd(m:Object, nav:BotNav):void {
            var team:Array = [], pilots:Array = [], durations:Array = [];
            var i:int, j:int;
            for (i=0; i<16; i++) {
                var p:Motor = new Motor(scene);
                var origin:Array = i<12 ? m.start[i] : m.reserves[i-12];
                p.infected = i%3==1;
                team.push(p);
                pilots.push(i==0 ? null : new BotPilot(nav,p,i));
                p.reset(origin[0],origin[1],origin[2]);
            }

            var errorsHere:int = 0, seen:int = 0;
            var human:Number = 0, mutant:Number = 0;
            var ticks:int = 540, begin:int = getTimer();
            for (var frame:int=0; frame<ticks; frame++) {
                var time:int = getTimer();
                for (i=0; i<team.length; i++) {
                    p = team[i];
                    if (i==0) {
                        p.step(DT,Math.sin(frame*.032),-1,6.28,frame%93==20);
                        continue;
                    }
                    var target:Motor = null;
                    var low:Number = Infinity;
                    for (j=0; j<team.length; j++) {
                        var q:Motor = team[j];
                        if (p.infected==q.infected) continue;
                        var dx:Number = q.x-p.x, dy:Number = q.y-p.y, dz:Number = q.z-p.z;
                        var range:Number = dx*dx+dy*dy+dz*dz;
                        if (range<low) { low = range; target = q; }
                    }
                    var pilot:BotPilot = pilots[i];
                    var x:Number = p.x, z:Number = p.z;
                    pilot.step(DT,target,p.infected ? 5.6 : 4.92,team);
                    var distance:Number = Math.sqrt((p.x-x)*(p.x-x)+(p.z-z)*(p.z-z));
                    if (p.infected) mutant += distance;
                    else human += distance;
                    if (pilot.visible) seen++;
                    if (p.y<-.1 || !isFinite(distance) ||
                        !scene.canStand(p.x,p.y,p.z,p.height,p.radius)) errorsHere++;
                }
                durations.push(getTimer()-time);
            }
            var elapsed:int = getTimer()-begin;
            durations.sort(Array.NUMERIC);
            trace("CROWD",m.id,"ms/tick",(elapsed/ticks).toFixed(2),
                  "p95",durations[int(.95*ticks)],"peak",durations[ticks-1],
                  "metres",human.toFixed(0),mutant.toFixed(0),"overlaps",errorsHere,
                  "paths",nav.searches,"expansions",nav.visits);
            check(errorsHere==0,"valid body positions "+m.id);
            check(seen>500 && human>90 && mutant>55,"active and visible "+m.id);
        }
    }
}

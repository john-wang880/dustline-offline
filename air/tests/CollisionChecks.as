package {
    import dust.CollisionWorld;
    import dust.Motor;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;

    /** Deterministic stress over all spawn points and two fighter radii. */
    public final class CollisionChecks extends Sprite {
        private var levels:Array = MotionMaps.all();
        private var scene:CollisionWorld = new CollisionWorld();
        private var index:int, checks:int, errors:int;
        private var seed:uint = 12345;

        public function CollisionChecks() {
            addEventListener(Event.ENTER_FRAME,checkLevel);
        }

        private function random():Number {
            seed = uint(seed*1664525+1013904223);
            return seed/4294967296.0;
        }

        private function checkLevel(event:Event):void {
            if (index>=levels.length) {
                removeEventListener(Event.ENTER_FRAME,checkLevel);
                trace("COLLISION",checks,"steps",errors,"failed");
                fscommand("quit");
                return;
            }
            var level:Object = levels[index++];
            scene.load(level.boxes,level.stairs,level.ladders);
            var count:int = 0, overlaps:int = 0, outside:int = 0;
            for (var j:int=0; j<level.spawns.length; j++) {
                var s:Object = level.spawns[j];
                for each (var hz:int in [30,60,120]) {
                    var p:Motor = new Motor(scene);
                    p.local = j%2==0;
                    p.infected = j%3==1;
                    p.ascended = j%4==0;
                    p.alpha = j%2==0;
                    p.reset(s.x,s.y+.018,s.z);
                    var angle:Number = s.yaw, keep:int = 0, speed:Number = 0;
                    var jump:Boolean, duck:Boolean, collided:Boolean = false;
                    for (var i:int=0; i<hz*12; i++) {
                        if (--keep<=0) {
                            keep = hz*(.08+random()*1.2);
                            angle += random()*3.5-1.75;
                            speed = random()>.04 ? (p.infected ? 9.3 : 6.28) : 0;
                            jump = random()>.49;
                            duck = random()>.56;
                        }
                        p.step(1/hz,-Math.sin(angle),-Math.cos(angle),speed,jump,duck);
                        count++;
                        if (p.y<-.1 || !isFinite(p.x+p.y+p.z)) {
                            trace("FAIL outside",level.id,j,hz,i);
                            outside++;
                            break;
                        }
                        if (!scene.canStand(p.x,p.y,p.z,p.height,p.radius)) {
                            if (!collided) trace("FAIL overlap",level.id,j,hz,i,p.x,p.y,p.z,p.height);
                            overlaps++;
                            collided = true;
                        } else {
                            collided = false;
                        }
                    }
                }
            }
            trace("VOLUME",level.id,count,"overlaps",overlaps,"outside",outside);
            checks += count;
            errors += overlaps+outside;
        }
    }
}

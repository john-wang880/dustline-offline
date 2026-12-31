package dust {
    /**
     * One reusable, layered navigation graph per level. All jump, doorway,
     * bridge and ladder tests use the same metre coordinates as the Motor.
     * Edges are cached on first expansion. Search marks live on the nodes,
     * so replanning never reallocates a level-sized visited table.
     */
    public final class BotNav {
        private static const PITCH:Number = 1.24;
        private static const R:Number = .345;
        private static const OFFSETS:Vector.<int> =
            new <int>[1,-1,65536,-65536,65537,65535,-65535,-65537];

        internal var world:CollisionWorld;
        private var cells:Object = {};
        private var heap:Vector.<NavSpot> = new Vector.<NavSpot>();
        private var serial:uint = 0;
        public var count:int = 0;
        public var searches:int = 0;
        public var visits:int = 0;

        public function BotNav(scene:CollisionWorld, gaps:Array=null, drills:Array=null) {
            world = scene;
            if (!world.solids.length) return;
            grid();
            for each (var l:Array in world.ladders) {
                var foot:NavSpot = anchor(l[0]+l[3]*.46,l[1],l[2]+l[5]*.46);
                var top:NavSpot = anchor(l[0]-l[3]*.76,l[6],l[2]-l[5]*.76);
                foot.rung = l;
                foot.climb = top;
                foot.link(top,1.45*(top.y-foot.y)+1.5);
                top.link(foot,2+.44*(top.y-foot.y));
            }
            if (gaps) for each (var pair:Array in gaps) {
                var a:NavSpot = anchor(pair[0][0],pair[0][1],pair[0][2]);
                var b:NavSpot = anchor(pair[1][0],pair[1][1],pair[1][2]);
                leap(a,b);
                leap(b,a);
            }
            if (drills) for each (var run:Object in drills) {
                // On a long roof the centre may be farther than a loaded
                // rifleman can jump. The landing is on the actual walkable
                // lip, so the rest of the way is an ordinary walk.
                var landings:Array=run.landings || run.centers;
                var front:NavSpot = anchor(run.start[0],0,landings[0]+2.66);
                for (var i:int=0; i<run.heights.length; i++) {
                    var next:NavSpot = anchor(run.start[0],run.heights[i],landings[i]);
                    leap(front,next);
                    front = next;
                }
            }
        }

        private function leap(a:NavSpot, b:NavSpot):void {
            a.leap = b;
            a.link(b,Math.sqrt((a.x-b.x)*(a.x-b.x)+(a.z-b.z)*(a.z-b.z))+
                   .2+.38*Math.max(0,b.y-a.y));
        }

        private function grid():void {
            var floor:Solid = world.solids[0];
            var minX:Number = floor.left, maxX:Number = floor.right;
            var minZ:Number = floor.front, maxZ:Number = floor.back;
            for each (var s:Solid in world.solids) {
                minX = Math.min(minX,s.left);
                maxX = Math.max(maxX,s.right);
                minZ = Math.min(minZ,s.front);
                maxZ = Math.max(maxZ,s.back);
            }
            for (var iz:int=Math.ceil(minZ/PITCH); iz<=maxZ/PITCH; iz++) {
                for (var ix:int=Math.ceil(minX/PITCH); ix<=maxX/PITCH; ix++) {
                    var x:Number = ix*PITCH, z:Number = iz*PITCH;
                    var code:int = (iz<<16)+ix;
                    var column:Vector.<Solid> = world.near(x,z);
                    for (var j:int=0; j<column.length; j++) {
                        s = column[j];
                        if (!s.overlaps(x,z,.08)) continue;
                        var y:Number = s.surface(x,z,R-.00001);
                        if (y>=10) continue;
                        var low:Boolean = !world.canStand(x,y,z,Motor.HEIGHT,R);
                        if (low && !world.canStand(x,y,z,Motor.HEIGHT-Motor.TUCK,R)) continue;
                        var node:NavSpot = new NavSpot(x,y,z);
                        node.slope = s.ramp ? s : null;
                        node.low = low;
                        node.cell = code;
                        node.below = cells[code];
                        cells[code] = node;
                        count++;
                    }
                }
            }
        }

        private function anchor(x:Number, y:Number, z:Number):NavSpot {
            var a:NavSpot = new NavSpot(x,y,z);
            a.expanded = true;
            var code:int = (int(Math.round(z/PITCH))<<16)+int(Math.round(x/PITCH));
            for (var row:int=-1; row<=1; row++) {
                for (var col:int=-1; col<=1; col++) {
                    for (var b:NavSpot=cells[code+(row<<16)+col]; b; b=b.below) {
                        if (Math.abs(a.y-b.y)>.18) continue;
                        var d:Number = Math.sqrt((b.x-x)*(b.x-x)+(b.z-z)*(b.z-z));
                        if (d>1.95 || !corridor(a,b)) continue;
                        a.link(b,d);
                        b.link(a,d);
                    }
                }
            }
            return a;
        }

        private function closest(p:Motor):NavSpot {
            var code:int = (int(Math.round(p.z/PITCH))<<16)+int(Math.round(p.x/PITCH));
            var y:Number = p.grounded ? p.y : world.support(p.x,p.y,p.z,p.radius);
            if (y == CollisionWorld.VOID) y = p.y;
            var best:Number = Infinity;
            var spot:NavSpot;
            for (var row:int=-2; row<=2; row++) {
                for (var col:int=-2; col<=2; col++) {
                    for (var b:NavSpot=cells[code+(row<<16)+col]; b; b=b.below) {
                        var dx:Number = b.x-p.x, dz:Number = b.z-p.z, dy:Number = b.y-y;
                        var h:Number = dx*dx+dz*dz+dy*dy*4;
                        if (h<best) {
                            best = h;
                            spot = b;
                        }
                    }
                }
            }
            return spot;
        }

        // A pressured defender may trade an open retreat for a nearby
        // higher firing position. Score reachable landings, including
        // headroom over the arc and occupancy by the other fighters.
        internal function refuge(p:Motor, target:Motor, team:Array, pace:Number):NavSpot {
            if (pace<3 || !world.canStand(p.x,p.y,p.z,3.35,R)) return null;
            var code:int = (int(Math.round(p.z/PITCH))<<16)+int(Math.round(p.x/PITCH));
            var launch:NavSpot = new NavSpot(p.x,p.y,p.z);
            var best:Number = .6;
            var spot:NavSpot;
            var ox:Number = p.x-target.x, oz:Number = p.z-target.z;
            var distance:Number = Math.max(.1,Math.sqrt(ox*ox+oz*oz));
            for (var row:int=-2; row<=2; row++) {
                for (var col:int=-2; col<=2; col++) {
                    for (var b:NavSpot=cells[code+(row<<16)+col]; b; b=b.below) {
                        var rise:Number = b.y-p.y;
                        if (rise<.55 || rise>1.84 || b.low || b.slope) continue;
                        var dx:Number = b.x-p.x, dz:Number = b.z-p.z;
                        var run:Number = Math.sqrt(dx*dx+dz*dz);
                        var air:Number = (Motor.JUMP+Math.sqrt(44*(1.89-rise)))/Motor.GRAVITY;
                        if (run>Math.min(2.6,pace*(air-.08))) continue;
                        var score:Number = (dx*ox+dz*oz)/distance+rise-.27*run;
                        if (score<best || !corridor(launch,b) ||
                            !world.canStand(b.x,b.y,b.z,Math.max(1.79,3.36-rise),R)) continue;
                        if (team) for (var k:int=0; k<team.length; k++) {
                            var q:Motor = team[k] as Motor;
                            if (!q || q==p || Math.abs(q.y-b.y)>1.55) continue;
                            dx = q.x-b.x;
                            dz = q.z-b.z;
                            if (dx*dx+dz*dz<(q.infected ? 8 : 1.2)) score -= 5;
                        }
                        if (score>best) { best = score; spot = b; }
                    }
                }
            }
            return spot;
        }

        // A drop/fall needs clearance down to the lower end as well as
        // across the upper edge. Do not connect through the slab of a bridge.
        private function corridor(a:NavSpot, b:NavSpot):Boolean {
            var low:NavSpot = a.y<b.y ? a : b;
            var high:NavSpot = a.y<b.y ? b : a;
            var rise:Number = high.y-low.y;
            var h:Number = low.low || high.low ? Motor.HEIGHT-Motor.TUCK : Motor.HEIGHT;
            var stairs:Boolean = a.continuous(b);
            if (rise>.08 && !stairs && !world.canStand(low.x,low.y,low.z,h+rise,R)) return false;
            for (var i:int=1; i<=3; i++) {
                var k:Number = i*.25;
                var x:Number = low.x+(high.x-low.x)*k;
                var z:Number = low.z+(high.z-low.z)*k;
                var y:Number = stairs ? Math.min(high.y,low.y+rise*k+.2) : high.y;
                if (!world.canStand(x,y,z,h,R)) return false;
            }
            return true;
        }

        private function expand(node:NavSpot):void {
            node.expanded = true;
            for (var i:int=0; i<8; i++) {
                for (var b:NavSpot=cells[node.cell+OFFSETS[i]]; b; b=b.below) {
                    var rise:Number = b.y-node.y;
                    if (rise>3.23 || !corridor(node,b)) continue;
                    var stairs:Boolean = node.continuous(b);
                    var price:Number = i<4 ? PITCH : PITCH*Math.SQRT2;
                    if (node.low || b.low) price *= 2.3;
                    if (!stairs && rise>.075) price += 1.58+rise*.54;
                    else if (rise<-.25) price += .52-.21*rise;
                    else price += Math.abs(rise)*.26;
                    node.link(b,price);
                }
            }
        }

        // A long diagonal should not feel like climbing a staircase.
        // Pull the ground route taut, keeping the original departure and
        // approach to every ramp, drop, low opening, leap and ladder.
        private function straighten(path:Vector.<NavSpot>):void {
            var count:int=path.length, write:int=1, index:int=1;
            while (index<count) {
                var a:NavSpot=path[index];
                path[write++]=a;
                var far:int=index+1;
                if (a.y==0 && !a.slope && !a.low && !a.leap && !a.climb) {
                    var limit:int=Math.min(index+6,count-2);
                    while (far<=limit) {
                        var b:NavSpot=path[far];
                        if (b.y!=0 || b.slope || b.low || b.leap || b.climb) break;
                        far++;
                    }
                    if (far>index+1) far--;
                    while (far>index+1 && !clearLine(a,path[far])) far--;
                }
                index=far;
            }
            path.length=write;
        }
        private function clearLine(a:NavSpot,b:NavSpot):Boolean {
            var dx:Number=b.x-a.x,dz:Number=b.z-a.z;
            var n:int=Math.ceil(Math.sqrt(dx*dx+dz*dz)/.317);
            for (var i:int=1;i<n;i++) {
                var x:Number=a.x+dx*i/n,z:Number=a.z+dz*i/n;
                if (!world.canStand(x,0,z,Motor.HEIGHT,.447) ||
                    world.support(x,.02,z,.08)!=0) return false;
            }
            return true;
        }

        private function queue(b:NavSpot, index:int):void {
            while (index>0) {
                var parent:int = (index-1)>>1;
                if (heap[parent].score<=b.score) break;
                heap[index] = heap[parent];
                heap[index].heap = index;
                index = parent;
            }
            heap[index] = b;
            b.heap = index;
        }

        private function first():NavSpot {
            var result:NavSpot = heap[0];
            var last:NavSpot = heap.pop();
            if (heap.length) {
                var index:int = 0;
                for (;;) {
                    var child:int = index*2+1;
                    if (child>=heap.length) break;
                    if (child+1<heap.length && heap[child+1].score<heap[child].score) child++;
                    if (last.score<=heap[child].score) break;
                    heap[index] = heap[child];
                    heap[index].heap = index;
                    index = child;
                }
                heap[index] = last;
                last.heap = index;
            }
            return result;
        }

        // Weighted A* prefers the goal direction on open ground. Use the
        // actual stride and jump arc when deciding if a gap is available.
        internal function plan(path:Vector.<NavSpot>, p:Motor, target:Motor, speed:Number):Boolean {
            searches++;
            path.length = 0;
            var start:NavSpot = closest(p), end:NavSpot = closest(target);
            if (!start || !end) return false;
            var rise:Number = p.jumpSpeed*p.jumpSpeed/(2*Motor.GRAVITY)+(p.infected ? 0 : Motor.TUCK);
            heap.length = 0;
            serial++;
            start.cost = start.score = 0;
            start.seen = serial;
            start.parent = null;
            queue(start,0);
            var best:NavSpot = start;
            var minimum:Number = Infinity;
            while (heap.length) {
                var a:NavSpot = first();
                visits++;
                if (a == end) {
                    best = a;
                    break;
                }
                a.closed = serial;
                if (!a.expanded) expand(a);
                for (var i:int=0; i<a.links.length; i++) {
                    var b:NavSpot = a.links[i];
                    if (b.closed == serial) continue;
                    var next:Number = a.cost+a.costs[i];
                    if (b.seen == serial && b.cost<=next) continue;
                    var dy:Number = b.y-a.y;
                    if (a.climb != b && dy>rise-.015) continue;
                    var dx:Number = b.x-a.x, dz:Number = b.z-a.z;
                    if (b == a.leap) {
                        var air:Number = (p.jumpSpeed+Math.sqrt(2*Motor.GRAVITY*(rise-dy)))/Motor.GRAVITY;
                        if (Math.sqrt(dx*dx+dz*dz)>air*speed+.37) continue;
                    }
                    dx = b.x-end.x;
                    dz = b.z-end.z;
                    dy = b.y-end.y;
                    var gap:Number = Math.sqrt(dx*dx+dz*dz)+Math.abs(dy)*.75;
                    if (gap<minimum) {
                        minimum = gap;
                        best = b;
                    }
                    b.cost = next;
                    b.parent = a;
                    b.score = next+gap*1.13;
                    queue(b,b.seen == serial ? b.heap : heap.length);
                    b.seen = serial;
                }
            }
            for (var point:NavSpot=best; point; point=point.parent) path.push(point);
            path.reverse();
            if (path.length>5) straighten(path);
            return best == end;
        }
    }
}

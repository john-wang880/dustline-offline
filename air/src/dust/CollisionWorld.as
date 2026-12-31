package dust {
    /** Static collision shared by every fighter. Coordinates are metres, +Y up. */
    public final class CollisionWorld {
        public static const VOID:Number = -1000;
        internal static const EPS:Number = .00001;
        internal static const STEP:Number = .075;
        private static const CELL:Number = 4;
        private static const PADDING:Number = .46;
        private var buckets:Object = {};
        private var empty:Vector.<Solid> = new Vector.<Solid>();
        private var rayID:uint = 0;
        internal var solids:Vector.<Solid> = new Vector.<Solid>();
        internal var ladders:Array = [];
        internal var surfaceSound:String;

        public function CollisionWorld() {}

        /** DLV1 level arrays. Stair yaw is in radians, uphill along local -Z. */
        public function load(boxes:Array, stairs:Array = null, rungs:Array = null):void {
            buckets = {};
            solids.length = 0;
            ladders = rungs || [];
            var b:Array;
            for each (b in boxes) {
                addBox(b[0],b[1],b[2],b[3],b[4],b[5],b.length>6 ? b[6] : "step");
            }
            if (stairs) for each (b in stairs) {
                var dx:int = Math.round(-Math.sin(b[5]));
                var dz:int = Math.round(-Math.cos(b[5]));
                var s:Solid = new Solid(b[0],b[6]+b[4]*.5,b[1],dx ? b[3] : b[2],
                                       b[4],dx ? b[2] : b[3],b.length>7 ? b[7] : "step");
                s.ramp = true;
                s.sx = dx*b[4]/b[3];
                s.sz = dz*b[4]/b[3];
                s.offset = b[6]+b[4]*.5-b[0]*s.sx-b[1]*s.sz;
                index(s);
            }
        }

        public function addBox(x:Number, y:Number, z:Number, w:Number, h:Number,
                               d:Number, material:String = "step"):void {
            index(new Solid(x,y,z,w,h,d,material));
        }

        // Index with a border so a player disc only needs one cell lookup.
        private function index(s:Solid):void {
            solids.push(s);
            var maxX:int = Math.floor((s.right+PADDING)/CELL);
            var maxZ:int = Math.floor((s.back+PADDING)/CELL);
            for (var iz:int = Math.floor((s.front-PADDING)/CELL); iz<=maxZ; iz++) {
                for (var ix:int = Math.floor((s.left-PADDING)/CELL); ix<=maxX; ix++) {
                    var key:int = (iz << 16)+ix;
                    if (!buckets[key]) buckets[key] = new Vector.<Solid>();
                    buckets[key].push(s);
                }
            }
        }

        internal function near(x:Number, z:Number):Vector.<Solid> {
            var key:int = (int(Math.floor(z/CELL)) << 16)+int(Math.floor(x/CELL));
            return buckets[key] || empty;
        }

        /** Highest surface at or below a point. Includes flat roofs over passages. */
        public function ground(x:Number, y:Number, z:Number):Number {
            return support(x,y,z,0);
        }

        internal function support(x:Number, y:Number, z:Number, radius:Number):Number {
            var list:Vector.<Solid> = near(x,z);
            var result:Number = VOID;
            var r:Number = radius > EPS ? radius-EPS : 0;
            for (var i:int=0; i<list.length; i++) {
                var s:Solid = list[i];
                if (s.top <= result || s.bottom > y+EPS || !s.overlaps(x,z,r)) continue;
                var h:Number = s.ramp ? s.surface(x,z,r) : s.top;
                if (h <= y+EPS && h > result) {
                    result = h;
                    surfaceSound = s.material;
                }
            }
            return result;
        }

        internal function ceiling(x:Number, y:Number, z:Number, radius:Number):Number {
            var list:Vector.<Solid> = near(x,z);
            var result:Number = 1000;
            for (var i:int=0; i<list.length; i++) {
                var s:Solid = list[i];
                if (s.bottom >= y-EPS && s.bottom < result && s.overlaps(x,z,radius-EPS)) {
                    result = s.bottom;
                }
            }
            return result;
        }

        /** Free body volume, independent of whether there is supporting ground. */
        public function canStand(x:Number, y:Number, z:Number,
                                 height:Number=1.78, radius:Number=.325):Boolean {
            var list:Vector.<Solid> = near(x,z);
            for (var i:int=0; i<list.length; i++) {
                var s:Solid = list[i];
                if (s.top <= y+EPS || s.bottom >= y+height-EPS ||
                    !s.overlaps(x,z,radius-EPS)) continue;
                if (!s.ramp || s.surface(x,z,radius-EPS) > y+EPS) return false;
            }
            return true;
        }

        /** Normalizes direction. A miss returns maxDistance, including an empty ray. */
        public function raycast(x:Number, y:Number, z:Number, dx:Number,
                                dy:Number, dz:Number, maxDistance:Number):Number {
            var len:Number = dx*dx+dy*dy+dz*dz;
            if (len < 1e-16 || maxDistance <= 0) return maxDistance;
            len = 1/Math.sqrt(len);
            dx *= len;
            dy *= len;
            dz *= len;
            var ix:int = Math.floor(x/CELL), iz:int = Math.floor(z/CELL);
            var stepX:int = dx >= 0 ? 1 : -1, stepZ:int = dz >= 0 ? 1 : -1;
            var tx:Number = dx == 0 ? Infinity : ((ix+(dx>0 ? 1 : 0))*CELL-x)/dx;
            var tz:Number = dz == 0 ? Infinity : ((iz+(dz>0 ? 1 : 0))*CELL-z)/dz;
            var strideX:Number = dx == 0 ? Infinity : stepX*CELL/dx;
            var strideZ:Number = dz == 0 ? Infinity : stepZ*CELL/dz;
            var best:Number = maxDistance;
            // Large extents use a bounded linear pass even with infinite range.
            var all:Boolean = maxDistance > 512;
            rayID++;
            for (;;) {
                var list:Vector.<Solid> = all ? solids : buckets[(iz << 16)+ix];
                if (list) for (var i:int=0; i<list.length; i++) {
                    var s:Solid = list[i];
                    if (s.stamp == rayID) continue;
                    s.stamp = rayID;
                    best = s.intersect(x,y,z,dx,dy,dz,best);
                }
                if (all || (tx >= best && tz >= best)) break;
                if (tx < tz) {
                    ix += stepX;
                    tx += strideX;
                } else {
                    iz += stepZ;
                    tz += strideZ;
                }
            }
            return best;
        }

        /** Move the horizontal disc. Resolve only the inward normal component.
         * The Motor bounds each substep to less than half a body radius.
         * A vertical face never contributes an upward impulse.
         */
        internal function slide(p:Motor, dt:Number):void {
            var x:Number = p.x+p.vx*dt, z:Number = p.z+p.vz*dt;
            var r:Number = p.radius;
            var limit:Number = p.y + (p.grounded ? STEP : 0);
            var list:Vector.<Solid> = near(x,z);
            for (var pass:int=0; pass<10; pass++) {
                var collided:Boolean = false;
                for (var i:int=0; i<list.length; i++) {
                    var s:Solid = list[i];
                    if (s.top <= p.y+EPS || s.bottom >= p.y+p.height-EPS) continue;
                    var nx:Number = x < s.left ? x-s.left : x > s.right ? x-s.right : 0;
                    var nz:Number = z < s.front ? z-s.front : z > s.back ? z-s.back : 0;
                    var d:Number = nx*nx+nz*nz;
                    if (d >= r*r-EPS*EPS) continue;
                    var h:Number = s.ramp ? s.surface(x,z,r-EPS) : s.top;
                    if (h <= p.y+EPS) continue;
                    if (h <= limit+EPS && ceiling(x,p.y+p.height,z,r) >= h+p.height-EPS) continue;
                    // At the current sole altitude only the uphill portion
                    // of a wedge can block lateral motion. Treating the
                    // entire ramp as a wall would eject a descending player
                    // through the side when the front of the sole touches.
                    if (s.ramp && p.y>=s.bottom) {
                        var edge:Number = (p.y-s.offset)/(s.sx!=0 ? s.sx : s.sz);
                        if (s.sx>0 && x<edge || s.sx<0 && x>edge) nx = x-edge;
                        if (s.sz>0 && z<edge || s.sz<0 && z>edge) nz = z-edge;
                        d = nx*nx+nz*nz;
                        if (d >= r*r-EPS*EPS) continue;
                    }
                    // An invalid spawn or a level change can put the centre
                    // inside a solid. Eject through its nearest side.
                    if (d < EPS*EPS) {
                        d = s.left-x;
                        nx = -1;
                        nz = 0;
                        if (x-s.right > d) { d = x-s.right; nx = 1; }
                        if (s.front-z > d) { d = s.front-z; nx = 0; nz = -1; }
                        if (z-s.back > d) { d = z-s.back; nx = 0; nz = 1; }
                    } else {
                        d = Math.sqrt(d);
                        nx /= d;
                        nz /= d;
                    }
                    x += nx*(r-d);
                    z += nz*(r-d);
                    var dot:Number = p.vx*nx+p.vz*nz;
                    if (dot < 0) {
                        p.vx -= nx*dot;
                        p.vz -= nz*dot;
                    }
                    p.blocked = collided = true;
                }
                if (!collided) break;
            }
            if (collided && !canStand(x,p.y,z,p.height,r)) {
                // At an acute seam the two normals may keep correcting
                // one another. The last valid position is a safe stop.
                p.vx = p.vz = 0;
                return;
            }
            p.x = x;
            p.z = z;
        }
    }
}

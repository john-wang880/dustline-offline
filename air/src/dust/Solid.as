package dust {
    // World-aligned prism. A stair is clipped by one extra half-space,
    // shared by sole placement, navigation and ballistic queries.
    internal final class Solid {
        public var left:Number, right:Number, front:Number, back:Number;
        public var bottom:Number, top:Number, material:String;
        public var ramp:Boolean = false;
        public var sx:Number = 0, sz:Number = 0, offset:Number = 0;
        public var stamp:uint;

        public function Solid(x:Number, y:Number, z:Number, w:Number, h:Number,
                              d:Number, sound:String) {
            left = x - w*.5;
            right = x + w*.5;
            front = z - d*.5;
            back = z + d*.5;
            bottom = y - h*.5;
            top = y + h*.5;
            material = sound;
        }

        public function overlaps(x:Number, z:Number, radius:Number):Boolean {
            var dx:Number = x < left ? left-x : x > right ? x-right : 0;
            var dz:Number = z < front ? front-z : z > back ? z-back : 0;
            return dx*dx + dz*dz <= radius*radius;
        }

        // The flat sole contacts the highest point under its disc. At a
        // stair corner only the chord inside the stair counts.
        public function surface(x:Number, z:Number, radius:Number):Number {
            if (!ramp) return top;
            var side:Number;
            if (sx != 0) {
                side = z < front ? front-z : z > back ? z-back : 0;
                x += (sx > 0 ? 1 : -1) * Math.sqrt(Math.max(0,radius*radius-side*side));
            } else {
                side = x < left ? left-x : x > right ? x-right : 0;
                z += (sz > 0 ? 1 : -1) * Math.sqrt(Math.max(0,radius*radius-side*side));
            }
            var y:Number = offset + sx*x + sz*z;
            return y < bottom ? bottom : y > top ? top : y;
        }

        // Slab interval clipped to the solid side of the sloped tread.
        // A ray starting in solid space hits at zero.
        public function intersect(x:Number, y:Number, z:Number, dx:Number,
                                  dy:Number, dz:Number, limit:Number):Number {
            var a:Number = 0, b:Number = limit, u:Number, v:Number;
            if (dx == 0) {
                if (x < left || x > right) return limit;
            } else {
                u = ((dx>0 ? left : right)-x)/dx;
                v = ((dx>0 ? right : left)-x)/dx;
                if (u > a) a = u;
                if (v < b) b = v;
                if (a > b) return limit;
            }
            if (dz == 0) {
                if (z < front || z > back) return limit;
            } else {
                u = ((dz>0 ? front : back)-z)/dz;
                v = ((dz>0 ? back : front)-z)/dz;
                if (u > a) a = u;
                if (v < b) b = v;
                if (a > b) return limit;
            }
            if (dy == 0) {
                if (y < bottom || y > top) return limit;
            } else {
                u = ((dy>0 ? bottom : top)-y)/dy;
                v = ((dy>0 ? top : bottom)-y)/dy;
                if (u > a) a = u;
                if (v < b) b = v;
                if (a > b) return limit;
            }
            if (ramp) {
                u = y-offset-sx*x-sz*z;
                v = dy-sx*dx-sz*dz;
                if (u+v*a > .000001) {
                    if (v >= 0 || u+v*b > .000001) return limit;
                    a = -u/v;
                }
            }
            return a;
        }
    }
}

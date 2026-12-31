package dust {
    /** A single standable layer of a cell. Special links keep their own
     * takeoff and approach locations instead of snapping to grid centres. */
    internal final class NavSpot {
        public var x:Number, y:Number, z:Number;
        public var slope:Solid;
        public var low:Boolean, expanded:Boolean;
        public var cell:int;
        public var below:NavSpot;
        public var leap:NavSpot;
        public var climb:NavSpot;
        public var rung:Array;
        public var links:Vector.<NavSpot> = new Vector.<NavSpot>();
        public var costs:Vector.<Number> = new Vector.<Number>();
        public var seen:uint, closed:uint, cost:Number, score:Number;
        public var parent:NavSpot;
        public var heap:int;

        public function NavSpot(px:Number, py:Number, pz:Number) {
            x = px; y = py; z = pz;
        }

        public function link(to:NavSpot, price:Number):void {
            links.push(to);
            costs.push(price);
        }

        // A side face half way up a staircase is a wall. An approach
        // qualifies as walking only if it crosses a continuous tread.
        public function continuous(to:NavSpot):Boolean {
            if (!slope && !to.slope) return false;
            if (slope == to.slope) return true;
            var a:NavSpot = y<to.y ? this : to;
            var b:NavSpot = y<to.y ? to : this;
            if (b.y-a.y<.075) return true;
            var s:Solid = b.slope;
            if (s) {
                if (!inLane(s,a)) return false;
                var forward:Number = (b.x-a.x)*s.sx+(b.z-a.z)*s.sz;
                return forward>0 && s.offset+a.x*s.sx+a.z*s.sz+
                    .345*(Math.abs(s.sx)+Math.abs(s.sz)) <= a.y+.075;
            }
            s = a.slope;
            return inLane(s,b) && b.y<=s.top+.01 &&
                   (b.x-a.x)*s.sx+(b.z-a.z)*s.sz>=b.y-a.y-.075;
        }

        private static function inLane(s:Solid, spot:NavSpot):Boolean {
            return s.sx==0 ? spot.x>=s.left && spot.x<=s.right :
                              spot.z>=s.front && spot.z<=s.back;
        }
    }
}

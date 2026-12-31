package dust {
    /**
     * Find a short, walkable diagonal towards a shooter that breaks the
     * firing lane. The destination is fixed when selected and reveals no
     * information about targets once they disappear behind the obstacle.
     */
    public final class HunterCover {
        private static const LATERAL:Array=[.32,.58,.78];
        private var body:Motor;
        private var hold:Number=0,ready:Number=0,revisit:Number=0;
        private var originX:Number,originZ:Number,originY:Number;
        public var x:Number,z:Number;
        public var picks:int=0;
        public function HunterCover(p:Motor) {body=p;}
        public function reset():void {hold=ready=revisit=0;picks=0;}
        public function get active():Boolean {return hold>0;}
        public function advance(dt:Number):void {
            ready=Math.max(0,ready-dt);
            revisit=Math.max(0,revisit-dt);
            hold=Math.max(0,hold-dt);
            var dx:Number=x-body.x,dz:Number=z-body.z;
            if (hold>0 && (!body.grounded || body.blocked || dx*dx+dz*dz<.31)) hold=0;
        }
        public function consider(target:Motor,d:Number,hunter:int,side:int):Boolean {
            if (d<5.2 || !hunter) {hold=0;return false;}
            if (hold>0) return true;
            if (d<7.2 || d>25 || ready>0 || !body.grounded || body.climbing || body.y>target.y+1.2) return false;
            // Detouring to the same crate on every approach traps the
            // hunter on the wrong side of the ladder. Wait until the
            // motor has made progress away from the last turn-in.
            if (revisit>0 && Math.abs(originY-body.y)<.75 &&
                (body.x-originX)*(body.x-originX)+(body.z-originZ)*(body.z-originZ)<18.49) return false;
            ready=hunter==2?.78:1.18;
            var w:CollisionWorld=body.world;
            var fx:Number=(target.x-body.x)/d,fz:Number=(target.z-body.z)/d;
            var best:Number=0,travel:Number=0;
            for (var k:int=0;k<LATERAL.length;k++) {
                var lateral:Number=LATERAL[k];
                var forward:Number=Math.sqrt(1-lateral*lateral);
                for each (var sign:int in [side,-side]) {
                    var ax:Number=fx*forward-fz*lateral*sign,az:Number=fz*forward+fx*lateral*sign;
                    var reach:Number=Math.min(5.65,d-3.3);
                    for (var r:Number=1.86;r<reach;r+=1.2) {
                        var px:Number=body.x+ax*r,pz:Number=body.z+az*r;
                        var y:Number=w.ground(px,body.y+.18,pz);
                        if (Math.abs(y-body.y)>.16 || !w.canStand(px,y+.012,pz,body.height,body.radius)) break;
                        var dx:Number=px-target.x,dz:Number=pz-target.z,dy:Number=y+1.53-target.eyeY;
                        var distance:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                        var cover:Number=w.raycast(target.x,target.eyeY,target.z,dx,dy,dz,distance);
                        if (cover>distance-.28 || cover<.28) continue;
                        var score:Number=r*(forward-.35*lateral)+(sign==side?.43:0)+
                            Math.min(1.05,distance-cover)*.58;
                        if (score<=best || !pathClear(w,ax,az,r)) continue;
                        best=score;x=px;z=pz;travel=r;
                    }
                }
            }
            if (!travel) return false;
            hold=Math.min(1.18,.29+travel/5.69);
            originX=body.x;originY=body.y;originZ=body.z;
            revisit=hold+4.12;
            ready+=hold;picks++;
            return true;
        }
        private function pathClear(w:CollisionWorld,ax:Number,az:Number,d:Number):Boolean {
            var r:Number=body.radius;
            for (var j:int=-1;j<=1;j++) {
                var sx:Number=body.x-j*r*az,sz:Number=body.z+j*r*ax;
                if (w.raycast(sx,body.y+.28,sz,ax,0,az,d)<d-.01 ||
                    w.raycast(sx,body.y+1.56,sz,ax,0,az,d)<d-.01) return false;
            }
            for (var t:Number=.63;t<d;t+=.63) {
                var px:Number=body.x+t*ax,pz:Number=body.z+t*az;
                var y:Number=w.ground(px,body.y+.18,pz);
                if (Math.abs(y-body.y)>.16 || !w.canStand(px,y+.012,pz,body.height,r)) return false;
            }
            return true;
        }
    }
}

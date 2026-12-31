package dust {
    /**
     * Sweep a small thrown object, retaining both time of impact and the
     * outward face normal. Each face is offset by the shell's radius, so
     * the outside corners are conservative and a thin rail cannot tunnel.
     * Stairs have an extra sloped plane just like motor and weapon rays.
     */
    internal final class ShellSweep {
        public static const R:Number=.088;
        public function ShellSweep() {}
        public var t:Number,nx:Number,ny:Number,nz:Number;
        private var enter:Number,leave:Number,ax:Number,ay:Number,az:Number;

        private function slab(lo:Number,hi:Number,p:Number,v:Number,axis:int):Boolean {
            if (Math.abs(v)<.00000001) return p>=lo && p<=hi;
            var a:Number=((v>0?lo:hi)-p)/v;
            var b:Number=((v>0?hi:lo)-p)/v;
            if (a>enter) {
                enter=a;
                var k:Number=v>0?-1:1;
                ax=axis==0?k:0;ay=axis==1?k:0;az=axis==2?k:0;
            }
            if (b<leave) leave=b;
            return enter<=leave;
        }
        public function cast(w:CollisionWorld,x:Number,y:Number,z:Number,
                             dx:Number,dy:Number,dz:Number,radius:Number=R):Boolean {
            // A short sweep fits inside the padded lookup used by the motor.
            // For a larger scripted step check every candidate instead.
            var list:Vector.<Solid>=(Math.abs(dx)<=.36 && Math.abs(dz)<=.36)?w.near(x,z):w.solids;
            t=1.0000001;nx=ny=nz=0;
            for (var i:int=0;i<list.length;i++) {
                var s:Solid=list[i];
                enter=-.00001;leave=t;
                ax=ay=az=0;
                if (!slab(s.left-radius,s.right+radius,x,dx,0) || !slab(s.front-radius,s.back+radius,z,dz,2) ||
                    !slab(s.bottom-radius,s.top+radius,y,dy,1)) continue;
                if (s.ramp) {
                    var normal:Number=Math.sqrt(1+s.sx*s.sx+s.sz*s.sz);
                    var gap:Number=y-s.offset-s.sx*x-s.sz*z-radius*normal;
                    var along:Number=dy-s.sx*dx-s.sz*dz;
                    if (gap+along*enter>.00000001) {
                        if (along>=0 || gap+along*leave>.00000001) continue;
                        enter=-gap/along;
                        ax=-s.sx/normal;ay=1/normal;az=-s.sz/normal;
                    }
                }
                if (enter<-.000001 || enter>=t || leave<0) continue;
                t=Math.max(0,enter);nx=ax;ny=ay;nz=az;
            }
            return t<=1;
        }
    }
}

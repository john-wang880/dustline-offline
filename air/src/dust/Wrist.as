package dust {
    import flash.geom.Vector3D;
    /**
     * Compose the weapon's rigid seat in the same frame as the upper body.
     * The blended position must remain on the palm. Orthonormalise only
     * the axes so a turn cannot shorten a sword or bend a rifle barrel.
     */
    public final class Wrist {
        public static const STEP:int=28;
        // The exact mounted vertex transform used by ActorsShader. The
        // socket stays on the animated part through aim, hit and yaw.
        public static function project(v:Vector.<Number>,x:Number,y:Number,z:Number,p:Vector3D):void {
            var a:Number=x*v[48]+y*v[49]+z*v[50]+v[51]+v[14];
            var b:Number=x*v[52]+y*v[53]+z*v[54]+v[55]-v[46];
            var c:Number=x*v[56]+y*v[57]+z*v[58]+v[59];
            var bend:Number=v[44]+1, depth:Number=c*bend+b*v[45];
            p.setTo(a*v[0]+depth*v[1]+v[4],
                    b*bend-c*v[45]+v[46]+v[15]+v[5],
                    depth*v[0]-a*v[1]+v[6]);
        }

        public static function setFrame(out:Vector.<Number>,keys:Vector.<Number>,left:Boolean,
                                        a:int,b:int,layer:int):void {
            var upper:Number=Math.max(0,Math.min(1,out[9]+out[10]));
            var wa:Number=(1-out[8])*(1-upper),wb:Number=out[8]*(1-upper);
            var u:int=left ? 12 : 0;
            var i:int=a*STEP+u,j:int=b*STEP+u,k:int=layer*STEP+u;
            var n:int;
            for (n=0;n<12;n++) out[48+n]=keys[i+n]*wa+keys[j+n]*wb+keys[k+n]*upper;
            var x:Number=out[48],y:Number=out[52],z:Number=out[56];
            var hx:Number=out[49],hy:Number=out[53],hz:Number=out[57];
            var rx:Number=y*hz-z*hy,ry:Number=z*hx-x*hz,rz:Number=x*hy-y*hx;
            var length:Number=x*x+y*y+z*z,cross:Number=rx*rx+ry*ry+rz*rz;
            if (length<.00004 || cross<.00004) {
                // An exactly opposite pair has no unique midpoint rotation.
                var take:int=upper>Math.max(wa,wb)?k:wa>=wb?i:j;
                for (n=0;n<12;n++) if ((n&3)!=3) out[48+n]=keys[take+n];
            } else {
                var c:Number=1/Math.sqrt(cross),h:Number=1/Math.sqrt(length);
                out[48]=x*=h;out[52]=y*=h;out[56]=z*=h;
                out[50]=rx*=c;out[54]=ry*=c;out[58]=rz*=c;
                out[49]=ry*z-rz*y;out[53]=rz*x-rx*z;out[57]=rx*y-ry*x;
            }
            i+=24-u;j+=24-u;k+=24-u;
            for (n=0;n<4;n++) out[60+n]=keys[i+n]*wa+keys[j+n]*wb+keys[k+n]*upper;
        }
    }
}

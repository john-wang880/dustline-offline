package dust {
    /**
     * Row-major 3x4, in the same order as the AGAL m34 input.
     * Blend scales separately. A matrix average can flatten the gun halfway
     * through a 180-degree turn. Shortest-arc quaternion nlerp cannot.
     * The scratch vectors are only used in the single-threaded pose sampler.
     */
    public final class RigidBlend {
        private static const A:Vector.<Number>=new Vector.<Number>(7,true);
        private static const B:Vector.<Number>=new Vector.<Number>(7,true);
        private static function unpack(m:Vector.<Number>,i:int,out:Vector.<Number>):Boolean {
            var xx:Number=m[i],xy:Number=m[i+1],xz:Number=m[i+2];
            var yx:Number=m[i+4],yy:Number=m[i+5],yz:Number=m[i+6];
            var zx:Number=m[i+8],zy:Number=m[i+9],zz:Number=m[i+10];
            var sx:Number=Math.sqrt(xx*xx+yx*yx+zx*zx);
            var sy:Number=Math.sqrt(xy*xy+yy*yy+zy*zy);
            var sz:Number=Math.sqrt(xz*xz+yz*yz+zz*zz);
            if (sx<.00001 || sy<.00001 || sz<.00001) return false;
            if (xx*(yy*zz-yz*zy)-xy*(yx*zz-yz*zx)+xz*(yx*zy-yy*zx)<0) sz=-sz;
            out[4]=sx;out[5]=sy;out[6]=sz;
            xx/=sx;yx/=sx;zx/=sx;
            xy/=sy;yy/=sy;zy/=sy;
            xz/=sz;yz/=sz;zz/=sz;
            var trace:Number=xx+yy+zz,r:Number;
            if (trace>0) {
                r=2*Math.sqrt(1+trace);
                out[0]=(zy-yz)/r;out[1]=(xz-zx)/r;out[2]=(yx-xy)/r;out[3]=r*.25;
            } else if (xx>=yy && xx>=zz) {
                r=2*Math.sqrt(1+xx-yy-zz);
                out[0]=r*.25;out[1]=(xy+yx)/r;out[2]=(zx+xz)/r;out[3]=(zy-yz)/r;
            } else if (yy>=zz) {
                r=2*Math.sqrt(1+yy-xx-zz);
                out[0]=(xy+yx)/r;out[1]=r*.25;out[2]=(zy+yz)/r;out[3]=(xz-zx)/r;
            } else {
                r=2*Math.sqrt(1+zz-xx-yy);
                out[0]=(zx+xz)/r;out[1]=(zy+yz)/r;out[2]=r*.25;out[3]=(yx-xy)/r;
            }
            return true;
        }
        /** Keep the chosen local point on the segment between its two fully
         * transformed positions. This is also valid for reflected meshes. */
        public static function mix(m:Vector.<Number>,ref:Vector.<Number>,i:int,t:Number,
                                   centers:Vector.<Number>=null,base:int=0):void {
            if (t<=0) return;
            if (t>=1 || !unpack(m,i,A) || !unpack(ref,i,B) || A[6]*B[6]<0) {
                // A loose magazine can be hidden in one clip. Switch its
                // visibility once instead of drawing it at the camera origin.
                if (t>=.5) for (var k:int=0;k<12;k++) m[i+k]=ref[i+k];
                return;
            }
            var s:Number=1-t;
            var px:Number,py:Number,pz:Number,tx:Number,ty:Number,tz:Number;
            if (centers) {
                px=centers[base];py=centers[base+1];pz=centers[base+2];
                tx=(s*m[i]+t*ref[i])*px+(s*m[i+1]+t*ref[i+1])*py+(s*m[i+2]+t*ref[i+2])*pz;
                ty=(s*m[i+4]+t*ref[i+4])*px+(s*m[i+5]+t*ref[i+5])*py+(s*m[i+6]+t*ref[i+6])*pz;
                tz=(s*m[i+8]+t*ref[i+8])*px+(s*m[i+9]+t*ref[i+9])*py+(s*m[i+10]+t*ref[i+10])*pz;
            }
            var b:Number=(A[0]*B[0]+A[1]*B[1]+A[2]*B[2]+A[3]*B[3]<0) ? -t : t;
            var x:Number=A[0]*s+B[0]*b,y:Number=A[1]*s+B[1]*b;
            var z:Number=A[2]*s+B[2]*b,w:Number=A[3]*s+B[3]*b;
            var f:Number=2/(x*x+y*y+z*z+w*w);
            var sx:Number=A[4]*s+B[4]*t,sy:Number=A[5]*s+B[5]*t,sz:Number=A[6]*s+B[6]*t;
            m[i]=(1-f*(y*y+z*z))*sx;
            m[i+1]=f*(x*y-z*w)*sy;
            m[i+2]=f*(x*z+y*w)*sz;
            m[i+4]=f*(x*y+z*w)*sx;
            m[i+5]=(1-f*(x*x+z*z))*sy;
            m[i+6]=f*(y*z-x*w)*sz;
            m[i+8]=f*(x*z-y*w)*sx;
            m[i+9]=f*(y*z+x*w)*sy;
            m[i+10]=(1-f*(x*x+y*y))*sz;
            m[i+3]=m[i+3]*s+ref[i+3]*t;
            m[i+7]=m[i+7]*s+ref[i+7]*t;
            m[i+11]=m[i+11]*s+ref[i+11]*t;
            if (centers) {
                m[i+3]+=tx-m[i]*px-m[i+1]*py-m[i+2]*pz;
                m[i+7]+=ty-m[i+4]*px-m[i+5]*py-m[i+6]*pz;
                m[i+11]+=tz-m[i+8]*px-m[i+9]*py-m[i+10]*pz;
            }
        }
    }
}

package dust {
    import flash.utils.ByteArray;

    /** Skin matrices already include the inverse bind pose. Rotation about the
     * bind origin would describe a metre-wide arc with every finger on a reload.
     * Estimate a pivot for each influence from the actual local vertex stream. */
    public final class GripCenters {
        public static function read(b:ByteArray,n:int,skinned:Boolean):Vector.<Number> {
            var start:int=b.position;
            var stride:int=skinned?52:32, size:int=skinned?38:1;
            var pts:Vector.<Number>=new Vector.<Number>(size*3,true);
            var total:Vector.<Number>=new Vector.<Number>(size,true);
            var step:int=Math.max(1,int(n/(skinned?1543:193)));
            var id:int,j:int,k:int,w:Number;
            // Only the pose centre is needed. Keep a fixed upper bound on
            // the work required to equip a high-poly weapon for the first time.
            for (var i:int=0;i<n;i+=step) {
                var address:uint=start+i*stride;
                b.position=address;
                var x:Number=b.readFloat(),y:Number=b.readFloat(),z:Number=b.readFloat();
                if (!skinned) {
                    pts[0]+=x;pts[1]+=y;pts[2]+=z;total[0]++;
                    continue;
                }
                b.position=address+48;
                var weights:uint=b.readUnsignedInt();
                for (j=0;j<4 && weights;j++,weights>>>=8) {
                    w=weights&255;
                    if (!w) continue;
                    b.position=address+32+4*j;
                    // AGAL stores the row offset of the 3x4 skin matrix.
                    k=int(b.readFloat());
                    id=int(k/3);
                    if (id<0 || id>=size || id*3!=k) continue;
                    total[id]+=w;pts[k]+=w*x;pts[k+1]+=w*y;pts[k+2]+=w*z;
                }
            }
            b.position=start;
            for (id=0;id<size;id++) if (total[id]>0) {
                for (j=0;j<3;j++) pts[3*id+j]/=total[id];
            }
            return pts;
        }
    }
}

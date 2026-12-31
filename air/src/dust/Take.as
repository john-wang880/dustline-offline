package dust {
    import flash.utils.ByteArray;
    import flash.display3D.Context3D;
    /** Packed absolute frame addresses. Only the active take and its neighbours
     * are sampled. The left wrist of a paired weapon has its own playback clock. */
    public final class Take {
        public var record:Object,parts:Vector.<Piece>=new Vector.<Piece>(),arm:Piece;
        public var v:Vector.<Number>,shell:Vector.<Number>;
        private var data:ByteArray, stride:int, last:Number=-1;
        private var a:Vector.<Number>,b:Vector.<Number>;
        private var mask:Vector.<int>=new Vector.<int>();
        private var first:int=-1,second:int=-1;
        private var anchor:Vector.<Number>,anchorAt:Number=-1;
        public function Take(ctx:Context3D,bank:Archive,key:String,skin:Piece) {
            record=bank.visual(key);
            var count:int=record.sections.length;
            stride=8+(39+count)*12;
            v=new Vector.<Number>(stride,true);
            data=bank.motion(record);
            var limit:int=record.frames*stride*4;
            data.position=limit;
            for (var j:int=0;j<count;j++) parts.push(new Piece(ctx,data,false));
            if (data.bytesAvailable) throw new Error("Weapon record length mismatch "+key);
            data.length=limit;
            arm=skin;
            a=new Vector.<Number>(stride,true);b=new Vector.<Number>(stride,true);
            for (var i:int=0;i<stride;i++) {
                var slot:int=(i-20)/12;
                mask[i]=i<5 ? 0 : i<8 ? 1 : i<20 ? 0 : slot<38 ? int(slot>=19) :
                    int(record.sections[slot-38][1]==2);
            }
        }
        public function releasePose():Vector.<Number> {
            if (shell) return shell;
            var pose:Object=record.shell,pivot:Array=pose.pivot;
            shell=new Vector.<Number>(stride,true);
            read(pose.at,shell);
            for (var i:int=476;i<stride;i+=4) shell[i+3]-=pivot[int((i-476)/4)%3];
            return shell;
        }
        private function read(frame:int,dest:Vector.<Number>):void {
            data.position=frame*stride*4;
            for (var i:int=0;i<stride;++i) dest[i]=data.readFloat();
        }
        public function sample(at:Number,left:Number=-1):void {
            at=Math.min(record.frames-1,Math.max(0,at));
            if (at==last && left<0) return;
            last=left>=0 ? -1 : at;
            var f:int=int(at),t:Number=at-f,other:Number=1-t;
            var g:int=Math.min(record.frames-1,f+1);
            if (first!=f) {
                if (second==f) {
                    var temp:Vector.<Number>=a;a=b;b=temp;second=first;
                } else read(f,a);
                first=f;
            }
            if (second!=g) {read(g,b);second=g;}
            for (var i:int=0;i<stride;++i) v[i]=a[i]*other+b[i]*t;
            if (left>=0 && left!=at) {
                left=Math.min(record.frames-1,left);
                f=int(left);t=left-f;other=1-t;
                read(f,a);read(Math.min(record.frames-1,f+1),b);
                for (i=0;i<stride;++i) if (mask[i]) v[i]=a[i]*other+b[i]*t;
                first=second=-1;
            }
        }
        // Add a short rise about the firing wrist. Rotate its skin palette,
        // rigid slides, barrel and muzzle together. A stationary hand's
        // matrices are deliberately never touched by the opposite trigger.
        public function wrist(isLeft:Boolean,amount:Number):void {
            if (amount<=.00001) return;
            last=-1;
            var side:int=isLeft?1:0,base:int=isLeft?5:2;
            var rad:Number=Number(record.t[3])*amount/Lens.DEG;
            var c:Number=Math.cos(rad),s:Number=Math.sin(rad);
            var py:Number=-.12,pz:Number=-.23;
            var rise:Number=py*(1-c)+pz*s;
            var back:Number=pz*(1-c)-py*s+Number(record.t[2])*.0016*amount;
            var y:Number=v[base+1],z:Number=v[base+2];
            v[base+1]=c*y-s*z+rise;
            v[base+2]=s*y+c*z+back;
            for (var k:int=20;k<stride;k+=12) {
                if (mask[k]!=side) continue;
                for (var i:int=0;i<4;i++) {
                    y=v[k+4+i];z=v[k+8+i];
                    v[k+4+i]=c*y-s*z;
                    v[k+8+i]=s*y+c*z;
                }
                v[k+7]+=rise;v[k+11]+=back;
            }
        }
        // Interpolate a frozen reload pose against the mounted move. Deformers
        // and rigid pieces share the same time sample, so neither palm lets go.
        public function blendReload(at:Number,w:Number):void {
            if (anchorAt!=at) {
                if (!anchor) anchor=new Vector.<Number>(stride,true);
                var i:int=int(at),t:Number=at-i;
                read(i,a);read(Math.min(record.frames-1,i+1),b);
                for (i=0;i<stride;i++) anchor[i]=a[i]+(b[i]-a[i])*t;
                first=second=-1;anchorAt=at;
            }
            last=-1;
            if (w>=.99999) {
                for (i=0;i<stride;i++) v[i]=anchor[i];
                return;
            }
            for (i=0;i<20;i++) v[i]+=(anchor[i]-v[i])*w;
            for (i=20;i<476;i+=12) RigidBlend.mix(v,anchor,i,w,arm.centers,(i-20)>>2);
            for (i=476;i<stride;i+=12) RigidBlend.mix(v,anchor,i,w,parts[int((i-476)/12)].centers);
        }
        public function dispose():void {
            arm=null;
            for each (var part:Piece in parts) part.dispose();
        }
    }
}

package dust {
    import flash.utils.ByteArray;
    import flash.display3D.Context3D;
    /** Packed absolute frame addresses. Only the active take and its neighbours
     * are sampled. The left wrist of a paired weapon has its own playback clock. */
    public final class Take {
        public var record:Object,parts:Vector.<Piece>=new Vector.<Piece>(),arm:Piece;
        public var v:Vector.<Number>;
        private var data:ByteArray, stride:int, last:Number=-1;
        private var a:Vector.<Number>,b:Vector.<Number>;
        private var mask:Vector.<int>=new Vector.<int>();
        private var first:int=-1,second:int=-1;
        private var anchor:Vector.<Number>,anchorAt:Number=-1;
        public function Take(ctx:Context3D,bank:Archive,key:String) {
            record=bank.items[key];
            var count:int=record.sections.length;
            stride=8+(39+count)*12;
            v=new Vector.<Number>(stride,true);
            data=bank.take(record.block);
            var limit:int=record.frames*stride*4;
            data.position=limit;
            for (var j:int=0;j<count;j++) parts.push(new Piece(ctx,data,false));
            if (data.bytesAvailable) throw new Error("Weapon record length mismatch "+key);
            data.length=limit;
            arm=new Piece(ctx,bank.take(bank.rigs[record.rig]),true);
            a=new Vector.<Number>(stride,true);b=new Vector.<Number>(stride,true);
            for (var i:int=0;i<stride;i++) {
                var slot:int=(i-20)/12;
                mask[i]=i<5 ? 0 : i<8 ? 1 : i<20 ? 0 : slot<38 ? int(slot>=19) :
                    int(record.sections[slot-38][1]==2);
            }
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
            for (i=20;i<stride;i+=12) RigidBlend.mix(v,anchor,i,w);
        }
        public function dispose():void {
            arm.dispose();
            for each (var part:Piece in parts) part.dispose();
        }
    }
}

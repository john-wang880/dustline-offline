package dust {
    import flash.display3D.*;
    import flash.utils.ByteArray;
    public final class Piece {
        private var v:VertexBuffer3D,i:IndexBuffer3D,skinned:Boolean;
        public var centers:Vector.<Number>;
        private static var indices:Vector.<uint>=new Vector.<uint>();

        public function Piece(c:Context3D,b:ByteArray,arms:Boolean) {
            var nv:int=b.readUnsignedInt(),ni:int=b.readUnsignedInt();
            skinned=arms;
            var stride:int=arms ? 13 : 8;
            centers=GripCenters.read(b,nv,arms);
            v=c.createVertexBuffer(nv,stride);
            v.uploadFromByteArray(b,b.position,0,nv);
            b.position+=nv*stride*4;
            i=c.createIndexBuffer(ni);
            // This projector accepts raw vertex uploads but silently skips
            // index-byte draws. Decode two little-endian indices per read.
            indices.length=ni;
            for (var k:int=0;k+1<ni;k+=2) {
                var both:uint=b.readUnsignedInt();
                indices[k]=both&65535;
                indices[k+1]=both>>>16;
            }
            if (k<ni) indices[k]=b.readUnsignedShort();
            i.uploadFromVector(indices,0,ni);
        }
        public function draw(c:Context3D):void {
            c.setVertexBufferAt(0,v,0,"float3");
            c.setVertexBufferAt(1,v,3,"float3");
            c.setVertexBufferAt(2,v,6,"bytes4");
            c.setVertexBufferAt(3,v,7,"bytes4");
            if (skinned) {
                c.setVertexBufferAt(4,v,8,"float4");
                c.setVertexBufferAt(5,v,12,"bytes4");
            }
            c.drawTriangles(i);
        }
        public function dispose():void {v.dispose();i.dispose();}
    }
}

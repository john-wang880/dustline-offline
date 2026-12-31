package dust {
    import flash.display3D.*;
    import flash.utils.ByteArray;
    public final class Piece {
        private var v:VertexBuffer3D,i:IndexBuffer3D,skinned:Boolean;
        private static var indices:Vector.<uint>=new Vector.<uint>();

        public function Piece(c:Context3D,b:ByteArray,arms:Boolean) {
            var nv:int=b.readUnsignedInt(),ni:int=b.readUnsignedInt();
            skinned=arms;
            var stride:int=arms ? 13 : 8;
            v=c.createVertexBuffer(nv,stride);
            v.uploadFromByteArray(b,b.position,0,nv);
            b.position+=nv*stride*4;
            i=c.createIndexBuffer(ni);
            indices.length=ni;
            for (var k:int=0;k<ni;++k) indices[k]=b.readUnsignedShort();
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

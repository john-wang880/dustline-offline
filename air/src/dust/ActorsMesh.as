package dust {
    import flash.display3D.Context3D;
    import flash.display3D.IndexBuffer3D;
    import flash.display3D.VertexBuffer3D;
    import flash.utils.ByteArray;

    // LODs reuse the same skinned samples. Every actor of a particular type
    // shares the geometry, even when the two actors are in different clips.
    internal final class ActorsMesh {
        private var context:Context3D;
        private var indices:Vector.<IndexBuffer3D> = new Vector.<IndexBuffer3D>();
        private var surface:VertexBuffer3D;
        private var samples:Vector.<VertexBuffer3D> = new Vector.<VertexBuffer3D>();
        public var start:Vector.<int> = new Vector.<int>(20, true);
        public var length:Vector.<int> = new Vector.<int>(20, true);
        public var height:Vector.<Number> = new Vector.<Number>();
        public var mounts:Vector.<Number>;
        private var triangles:Vector.<int> = new Vector.<int>();
        private var variants:int;
        private var n:int;

        public function ActorsMesh(c:Context3D, bytes:ByteArray, gunner:Boolean) {
            context = c;
            if (gunner) mounts = new Vector.<Number>();
            n = bytes.readUnsignedInt();
            var i:int, j:int;
            var sizes:Vector.<int> = new Vector.<int>(3,true);
            for (i = 0; i < 3; ++i) sizes[i] = bytes.readUnsignedInt();
            var tracks:int = bytes.readUnsignedInt();
            var outfits:int = bytes.readUnsignedInt();
            variants = Math.max(1,outfits);
            if (n < 1 || n > 65535 || tracks < 1 || tracks > length.length || variants > 16)
                throw new Error("Invalid actor model");
            var lods:Array = [];
            for (i = 0; i < 3; ++i) {
                lods.push(readIndices(bytes,sizes[i]));
            }
            for (i = 0; i < variants; ++i) {
                var extra:Vector.<uint> = outfits ? readIndices(bytes,bytes.readUnsignedInt()) : null;
                for (j = 0; j < 3; ++j) {
                    var index:Vector.<uint> = lods[j];
                    if (extra) index = index.concat(extra);
                    var ib:IndexBuffer3D = c.createIndexBuffer(index.length);
                    ib.uploadFromVector(index, 0, index.length);
                    indices.push(ib);
                    triangles.push(index.length/3);
                }
            }
            surface = upload(bytes);
            for (i = 0; i < tracks; ++i) {
                var clip:int = bytes.readUnsignedInt();
                var size:int = bytes.readUnsignedInt();
                if (clip >= length.length || size < 1 || size > 128)
                    throw new Error("Invalid actor track");
                start[clip] = samples.length;
                length[clip] = size;
                for (j = 0; j < size; ++j) {
                    height.push(bytes.readFloat());
                    samples.push(upload(bytes));
                    if (gunner) {
                        for (var k:int=0;k<28;k++) mounts.push(bytes.readFloat());
                    }
                }
            }
        }

        // Ruffle GL's index-byte upload can silently skip a draw.
        private function readIndices(bytes:ByteArray,count:int):Vector.<uint> {
            if (count <= 0 || count%3 != 0 || count > bytes.bytesAvailable/2)
                throw new Error("Invalid actor index list");
            var indices:Vector.<uint> = new Vector.<uint>(count);
            for (var i:int = 0; i < count; ++i) indices[i] = bytes.readUnsignedShort();
            return indices;
        }

        private function upload(bytes:ByteArray):VertexBuffer3D {
            if (bytes.bytesAvailable < n*8) throw new Error("Truncated actor frame");
            var vb:VertexBuffer3D = context.createVertexBuffer(n, 2);
            vb.uploadFromByteArray(bytes, bytes.position, 0, n);
            bytes.position += n*8;
            return vb;
        }

        private function pair(slot:int, buffer:VertexBuffer3D):void {
            context.setVertexBufferAt(slot, buffer, 0, "bytes4");
            context.setVertexBufferAt(slot+1, buffer, 1, "bytes4");
        }

        public function draw(a:int, b:int, layer:int, lod:int, id:int):int {
            pair(0, surface);
            pair(2, samples[a]);
            pair(4, samples[b]);
            pair(6, samples[layer]);
            var slot:int = (id%variants)*3+lod;
            context.drawTriangles(indices[slot]);
            return triangles[slot];
        }

        public function dispose():void {
            surface.dispose();
            for each (var vb:VertexBuffer3D in samples) vb.dispose();
            for each (var ib:IndexBuffer3D in indices) ib.dispose();
        }
    }
}

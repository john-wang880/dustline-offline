package dust {
    import flash.display3D.Context3D;
    import flash.display3D.IndexBuffer3D;
    import flash.display3D.VertexBuffer3D;
    import flash.display3D.Program3D;

    internal final class ActorsShadow {
        private var c:Context3D;
        private var shader:Program3D;
        private var quad:VertexBuffer3D;
        private var indices:IndexBuffer3D;
        private static const CAPACITY:int = 32;
        private var data:Vector.<Number> = new Vector.<Number>(CAPACITY*24,true);

        public function ActorsShadow(context:Context3D) {
            c = context;
            shader = GPU.program(c, "mov v0, va1\nm44 op, va0, vc0", [
                "mul ft0.xy, v0.xy, v0.xy",
                "add ft0.x, ft0.x, ft0.y",
                "sub ft0.x, fc0.w, ft0.x",
                "sat ft0.x, ft0.x",
                "mul ft0.x, ft0.x, ft0.x",
                "mov ft1, fc0",
                "mul ft1.w, v0.z, ft0.x",
                "mov oc, ft1"
            ].join("\n"));
            quad = c.createVertexBuffer(CAPACITY*4, 6);
            var list:Vector.<uint> = new Vector.<uint>();
            for (var i:int = 0; i < CAPACITY*4; i += 4)
                list.push(i,i+1,i+2, i,i+2,i+3);
            indices = c.createIndexBuffer(list.length);
            indices.uploadFromVector(list,0,list.length);
        }

        private var tone:Vector.<Number> = Vector.<Number>([.08,.041,.031,1]);

        public function draw(items:Array):void {
            c.setProgram(shader);
            c.setProgramConstantsFromVector("fragment",0,tone,1);
            c.setDepthTest(false,"lessEqual");
            c.setBlendFactors("sourceAlpha","oneMinusSourceAlpha");
            c.setVertexBufferAt(0,quad,0,"float3");
            c.setVertexBufferAt(1,quad,3,"float3");
            var count:int = 0;
            for each (var item:Object in items) {
                var floor:Number = item.floorY == null ? item.y : item.floorY;
                var lift:Number = Math.max(0, item.y-floor);
                if (lift > 3 || !isFinite(floor)) continue;
                var size:Number = (item.alpha ? .61 : .49)+lift*.071;
                var k:int = count*24;
                var opacity:Number = .59/(1+lift*2);
                for (var j:int = 0; j < 4; ++j) {
                    var dx:int = j == 0 || j == 3 ? -1 : 1;
                    var dz:int = j < 2 ? -1 : 1;
                    data[k++] = item.x+dx*size;
                    data[k++] = floor+.014;
                    data[k++] = item.z+dz*size*.84;
                    data[k++] = dx;
                    data[k++] = dz;
                    data[k++] = opacity;
                }
                if (++count == CAPACITY) {
                    flush(count);
                    count = 0;
                }
            }
            if (count) flush(count);
            c.setBlendFactors("one","zero");
            c.setDepthTest(true,"lessEqual");
        }

        private function flush(count:int):void {
            quad.uploadFromVector(data,0,count*4);
            c.drawTriangles(indices,0,count*2);
        }

        public function dispose():void {
            shader.dispose();
            quad.dispose();
            indices.dispose();
        }
    }
}

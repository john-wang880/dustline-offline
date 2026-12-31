package dust {
    import flash.display3D.Context3D;
    import flash.display3D.IndexBuffer3D;
    import flash.display3D.Program3D;
    import flash.display3D.VertexBuffer3D;
    import flash.utils.ByteArray;

    /** Tapered glints anchored to three actual fingertip trajectories.
     *  A slow motion or a held frame never draws a static slash across aim. */
    internal final class ActorsClawTrail {
        private static const STEPS:int = 5;
        private static const POINTS:int = 3*(STEPS+1);
        private var c:Context3D;
        private var program:Program3D;
        private var vertices:VertexBuffer3D;
        private var indices:IndexBuffer3D;
        private var tips:Vector.<Number> = new Vector.<Number>(24,true);
        private var last:Vector.<Number> = new Vector.<Number>(36,true);
        private var data:Vector.<Number> = new Vector.<Number>(POINTS*6*6,true);
        private var count:int, dt:Number, lastDt:Number = 0;

        public function ActorsClawTrail(context:Context3D, src:ByteArray) {
            c = context;
            for (var i:int = 0; i < 24; ++i) tips[i] = src.readFloat();
            program = GPU.program(c,"mov v0, va1\nm44 op, va0, vc0","mov oc, v0");
            var faces:Vector.<uint> = new Vector.<uint>();
            for (i = 0; i < 6; ++i) {
                for (var j:int = 0; j < STEPS; ++j) {
                    var a:int = i*POINTS+3*j;
                    faces.push(a,a+1,a+3, a+1,a+4,a+3, a+1,a+2,a+4, a+2,a+5,a+4);
                }
            }
            vertices = c.createVertexBuffer(POINTS*6,6);
            indices = c.createIndexBuffer(faces.length);
            indices.uploadFromVector(faces,0,faces.length);
        }

        public function begin(elapsed:Number):void {
            count = 0;
            lastDt = dt;
            dt = elapsed;
        }

        public function sample(side:int, basis:Vector.<Number>, p:Number, heavy:Boolean):void {
            var grip:Number = basis[24];
            var k:int = side < 0 ? 0 : 18;
            var energy:Number = Math.max(0,1-Math.abs(p-.37)/.216);
            for (var tip:int = 0; tip < 18; tip += 6, k += 6) {
                var x:Number = tips[tip]+grip*tips[tip+3];
                var y:Number = tips[tip+1]+grip*tips[tip+4];
                var z:Number = tips[tip+2]+grip*tips[tip+5];
                var tx:Number = x*basis[0]+y*basis[1]+z*basis[2]+basis[3];
                var ty:Number = x*basis[4]+y*basis[5]+z*basis[6]+basis[7];
                var tz:Number = x*basis[8]+y*basis[9]+z*basis[10]+basis[11];
                if (energy > 0 && dt > .001 && dt < .09 && lastDt > 0 && lastDt < .09)
                    glint(k,tx,ty,tz,energy*(heavy ? .46 : .39));
                last[k+3] = last[k];
                last[k+4] = last[k+1];
                last[k+5] = last[k+2];
                last[k] = tx;
                last[k+1] = ty;
                last[k+2] = tz;
            }
        }

        private function glint(k:int,x:Number,y:Number,z:Number,light:Number):void {
            var dx:Number = last[k]-x, dy:Number = last[k+1]-y;
            var dist:Number = Math.sqrt(dx*dx+dy*dy);
            if (dist < dt*.74) return;
            light *= Math.min(1,dist/(dt*2.4));
            // At low frame rates shorten the visible interval, and avoid
            // extrapolating a skipped frame across the entire weapon.
            var reach:Number = Math.min(.037/(dt+lastDt), .095/dist, 1);
            var pos:int = count++*POINTS*6;
            for (var j:int = 0; j <= STEPS; ++j) {
                var u:Number = j/STEPS, t:Number = u*reach, v:Number = 1-t;
                var cx:Number = v*v*x+2*v*t*last[k]+t*t*last[k+3];
                var cy:Number = v*v*y+2*v*t*last[k+1]+t*t*last[k+4];
                var cz:Number = v*v*z+2*v*t*last[k+2]+t*t*last[k+5]-.001;
                var spread:Number = .0049*(1-u)/dist;
                for (var side:int = -1; side <= 1; ++side) {
                    var tint:Number = side == 0 ? light*(1-u) : 0;
                    data[pos++] = cx-side*dy*spread;
                    data[pos++] = cy+side*dx*spread;
                    data[pos++] = cz;
                    data[pos++] = tint;
                    data[pos++] = tint*.72;
                    data[pos++] = tint*.42;
                }
            }
        }

        public function draw():void {
            if (count == 0) return;
            c.setProgram(program);
            c.setDepthTest(false,"lessEqual");
            c.setBlendFactors("one","one");
            vertices.uploadFromVector(data,0,count*POINTS);
            c.setVertexBufferAt(0,vertices,0,"float3");
            c.setVertexBufferAt(1,vertices,3,"float3");
            c.drawTriangles(indices,0,count*STEPS*4);
            c.setVertexBufferAt(0,null);
            c.setVertexBufferAt(1,null);
            c.setBlendFactors("one","zero");
            c.setDepthTest(true,"lessEqual");
        }

        public function dispose():void {
            program.dispose();
            vertices.dispose();
            indices.dispose();
        }
    }
}

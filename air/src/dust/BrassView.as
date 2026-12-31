package dust {
    import flash.display3D.*;
    import flash.geom.Matrix3D;
    import flash.geom.Vector3D;
    /** Four open-ended cases. Solid depth testing lets the scene occlude
     * the brass, and the weapon layer is still rendered in front. */
    internal final class BrassView {
        private static const SIDES:int=10;
        private var c:Context3D,prog:Program3D;
        private var mesh:VertexBuffer3D,indices:IndexBuffer3D;
        private var first:Vector.<int>=new Vector.<int>(6,true);
        private var model:Matrix3D=new Matrix3D();
        private const light:Vector.<Number>=Vector.<Number>([
            -.44,.81,.386,1, .54,.74,.45,1, .53,.72,.64,1
        ]);
        private static const VERTEX:String=
            "m44 op, va0, vc0\n"+
            "m33 vt0.xyz, va1, vc4\n"+
            "dp3 vt1.x, vt0.xyz, vc8.xyz\n"+
            "mul vt1.x, vt1.x, vc10.x\n"+
            "add vt1.x, vt1.x, vc10.y\n"+
            "mul vt2.xyz, va2.xyz, vt1.xxx\n"+
            "dp3 vt1.x, vt0.xyz, vc9.xyz\n"+
            "sat vt1.x, vt1.x\n"+
            "mul vt1.x, vt1.x, vt1.x\n"+
            "mul vt1.x, vt1.x, vt1.x\n"+
            "mul vt1.x, vt1.x, vt1.x\n"+
            "mul vt1.x, vt1.x, vc10.z\n"+
            "add v0.xyz, vt2.xyz, vt1.xxx\n"+
            "mov v0.w, vc10.w";

        public function BrassView(ctx:Context3D) {
            c=ctx;prog=GPU.program(c,VERTEX,"mov oc, v0");
            var data:Vector.<Number>=new Vector.<Number>(),ix:Vector.<uint>=new Vector.<uint>();
            for (var i:int=1;i<=4;i++) {
                first[i]=ix.length;
                build(i,data,ix);
            }
            first[5]=ix.length;
            mesh=c.createVertexBuffer(data.length/9,9);
            mesh.uploadFromVector(data,0,data.length/9);
            indices=c.createIndexBuffer(ix.length);indices.uploadFromVector(ix,0,ix.length);
        }
        private function build(kind:int,v:Vector.<Number>,ix:Vector.<uint>):void {
            var r:Number=[0,.0058,.00635,.0075,.0104][kind];
            var len:Number=[0,.024,.045,.062,.065][kind];
            var neck:Number=kind==2 || kind==3?.71:1;
            var metal:uint=0xf9b951,tube:uint=kind==4?0xb92724:0xe8a546;
            var rings:Array=[
                [0,0,0x573b26],[0,.37,metal],[0,1.04,0xffd877],[.05,1.04,0xf6c762],
                [.077,.86,0x795025],[.12,.89,metal],[.14,1,metal],[.28,1,metal],
                [.292,1,tube],[.72,.96,tube],[.81,neck,tube],[1,neck,tube],
                [1,neck-.12,metal],[.86,neck-.13,0x3f2a23],[.85,0,0x1d1411]];
            var index:int=v.length/9;
            for (var i:int=0;i<rings.length;i++) {
                var strip:Array=rings[i],rgb:uint=strip[2];
                for (var j:int=0;j<SIDES;j++) {
                    var a:Number=j*2*Math.PI/SIDES;
                    var y:Number=Math.cos(a),z:Number=Math.sin(a);
                    var shade:Number=i<2 || i>=12?0:1;
                    v.push((strip[0]-.5)*len,y*r*strip[1],z*r*strip[1],
                        i<2?-1:i>=12?1:0,y*shade,z*shade,
                        (rgb>>16)/255,((rgb>>8)&255)/255,(rgb&255)/255);
                    if (i) {
                        var p:int=index+j,q:int=index+(j+1)%SIDES;
                        ix.push(p-SIDES,q-SIDES,p,p,q-SIDES,q);
                    }
                }
                index+=SIDES;
            }
        }
        public function draw(view:Lens,tray:BrassTray):void {
            var bound:Boolean=false;
            for each (var e:SpentCase in tray.items) {
                if (e.age<0 || !view.screen(e.x,e.y,e.z) || view.z<.118 || view.z>7) continue;
                if (!bound) {
                    c.setCulling("none");c.setDepthTest(true,"lessEqual");
                    c.setBlendFactors("one","zero");c.setProgram(prog);
                    c.setVertexBufferAt(0,mesh,0,"float3");
                    c.setVertexBufferAt(1,mesh,3,"float3");
                    c.setVertexBufferAt(2,mesh,6,"float3");
                    c.setProgramConstantsFromVector("vertex",8,light,3);
                    bound=true;
                }
                model.identity();
                model.appendRotation(e.tilt,Vector3D.Z_AXIS);
                model.appendRotation(e.yaw,Vector3D.Y_AXIS);
                c.setProgramConstantsFromMatrix("vertex",4,model,true);
                model.appendTranslation(e.x,e.y,e.z);
                model.append(view.vp);
                c.setProgramConstantsFromMatrix("vertex",0,model,true);
                c.drawTriangles(indices,first[e.kind],(first[e.kind+1]-first[e.kind])/3);
            }
            if (!bound) return;
            for (var i:int=0;i<3;i++) c.setVertexBufferAt(i,null);
        }
        public function dispose():void {mesh.dispose();indices.dispose();prog.dispose();}
    }
}

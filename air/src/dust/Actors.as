package dust {
    import flash.display3D.Context3D;
    import flash.display3D.Program3D;
    import flash.geom.Matrix3D;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    public final class Actors {
        // Slots 0..15 are the actual mounted Archive16 weapons. Other
        // training-pool entries fall back to the nearest carried silhouette.
        private static const RACK:Object = {
            A003:0,A033:1,A004:2,A113:3,A043:4,A008:5,A016:6,A069:7,
            A006:8,A053:9,A080:10,A009:11,A010:12,A117:13,A015:14,A120:15,
            A001:5,A005:8,A011:5,A012:9,A017:8,A020:7,A024:0,A027:11,
            A041:4,A046:14,A051:5,A062:6,A067:6,A071:6,A075:9,A078:13,
            A084:15,A090:6,A093:5,A097:4,A121:4
        };
        private var c:Context3D;
        private var shader:Program3D, simple:Program3D;
        private var showFx:Boolean = true;
        private var shadow:ActorsShadow;
        private var fire:FireTrails;
        private var claws:Claws;
        private var models:Vector.<ActorsMesh> = new Vector.<ActorsMesh>();
        private var poses:Object = {};
        private var visible:Array = [];
        private var distances:Vector.<Number> = new Vector.<Number>();
        private var matrix:Vector.<Number> = new Vector.<Number>(16, true);
        public var drawn:int;
        public var triangles:int;
        private var vc:Vector.<Number> = Vector.<Number>([
            1,0,1.1,.37,          // vc4  yaw and hemisphere scale,bias
            0,0,0,.162,           // vc5  feet and low-detail edge tint
            0,0,0,0,              // vc6  interpolation and damage
            0,0,0,0,              // vc7  leg yaw and flinch
            1/256,8,4,.5,         // vc8  dequantization
            2*Math.PI,Math.PI,0,1,// vc9  angle scales
            -.46,.81,-.34,.62,    // vc10 sun
            .18,.73,1.28,.163,    // vc11 sky, ambient, emission, glint
            0,0,0,0,              // vc12 cloth tint
            0,0,0,0,              // vc13 silhouette
            .34,.164,.063,0,      // vc14 hit colour
            0,0,1.3,0             // vc15 upper-body pitch
        ]);

        public function Actors(context:Context3D, bytes:ByteArray) {
            c = context;
            bytes.endian = Endian.LITTLE_ENDIAN;
            if (bytes.readUTFBytes(4) != "ACT9" || bytes.readUnsignedInt() != 5)
                throw new Error("Unknown actor pack");
            shader = GPU.program(c, ActorsShader.vertex(), "mov oc, v0");
            simple = GPU.program(c, ActorsShader.vertex(false), "mov oc, v0");
            shadow = new ActorsShadow(c);
            fire = new FireTrails(c);
            for (var i:int = 0; i < 5; ++i) models.push(new ActorsMesh(c, bytes));
            claws = new Claws(c,bytes);
        }

        public function traces(m:Match,l:Lens):void {
            fire.draw(m,l);
        }

        public function drawClaws(proj:Matrix3D, time:Number, info:Object):void {
            claws.draw(proj,time,info,showFx);
        }

        public function draw(vp:Matrix3D, time:Number, items:Array, highDetail:Boolean = true,
                             effects:Boolean = true):void {
            showFx = effects;
            drawn = triangles = 0;
            visible.length = 0;
            distances.length = 0;
            vp.copyRawDataTo(matrix);
            var item:Object;
            for each (item in items) {
                var x:Number = item.x, y:Number = item.y+1, z:Number = item.z;
                var w:Number = x*matrix[3]+y*matrix[7]+z*matrix[11]+matrix[15];
                if (w < -2) continue;
                var sx:Number = x*matrix[0]+y*matrix[4]+z*matrix[8]+matrix[12];
                var sy:Number = x*matrix[1]+y*matrix[5]+z*matrix[9]+matrix[13];
                if (Math.abs(sx) > w+3.6 || Math.abs(sy) > w+4.3) continue;
                visible.push(item);
                distances.push(w);
            }
            if (!visible.length) return;
            c.setCulling("none");
            c.setProgramConstantsFromMatrix("vertex",0,vp,true);
            shadow.draw(visible);
            c.setProgram(highDetail ? shader : simple);
            for each (item in visible) {
                var id:int = item.id;
                var kind:int = item.infected ? (item.alpha ? 1 : 0) : (item.hero ? 4 : 2+(id&1));
                var style:int = id;
                if (kind == 2 || kind == 3) {
                    var code:* = RACK[item.code];
                    if (code != null) {
                        kind = int(code) < 8 ? 2 : 3;
                        style = int(code)%8;
                    }
                }
                var mesh:ActorsMesh = models[kind];
                if (item.blade && mesh.length[ActorsPose.BLADE]) style = 8;
                var state:ActorsPose = poses[id];
                if (!state) poses[id] = state = new ActorsPose();
                state.update(mesh,kind,item,time,vc);
                c.setProgramConstantsFromVector("vertex",4,vc,12);
                w = distances[drawn];
                var lod:int = highDetail ? (w > 17 ? 2 : (w > 6.2 ? 1 : 0)) :
                                           (w > 11 ? 2 : (w > 3.65 ? 1 : 0));
                triangles += mesh.draw(state.a,state.b,state.layer,lod,style);
                ++drawn;
            }
            for (var slot:int = 0; slot < 8; ++slot) c.setVertexBufferAt(slot,null);
        }

        public function dispose():void {
            for each (var mesh:ActorsMesh in models) mesh.dispose();
            shader.dispose();
            simple.dispose();
            shadow.dispose();fire.dispose();
            claws.dispose();
        }
    }
}

package dust {
    import flash.display3D.Context3D;
    import flash.display3D.IndexBuffer3D;
    import flash.display3D.Program3D;
    import flash.display3D.VertexBuffer3D;
    import flash.display3D.textures.Texture;
    import flash.geom.Matrix3D;
    import flash.geom.Vector3D;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Stage3D arena. Coordinates and collision data use metres and Y up. */
    public final class Levels {
        public var id:String, title:String;
        public var extents:Array, boxes:Array, stairs:Array, ladders:Array;
        public var spawns:Array, start:Array, posts:Array, reserves:Array;
        public var ammo:Array, cache:Array, drills:Array, labels:Array, gaps:Array, gallery:Array;

        private static const SKY:int = 15, WATER:int = 16;
        private var ctx:Context3D;
        private var land:Program3D, simple:Program3D, dome:Program3D, animated:Program3D;
        private var textures:Vector.<Texture> = new Vector.<Texture>(18);
        private var filtered:Vector.<Texture> = new Vector.<Texture>(18);
        private var chunks:Vector.<LevelChunk> = new Vector.<LevelChunk>();
        private var moving:Vector.<LevelChunk> = new Vector.<LevelChunk>();
        private var pose:Matrix3D = new Matrix3D();
        private var wind:Vector.<Number> = Vector.<Number>([0,0,0,0]);
        private var sky:LevelChunk;
        private var shade:Vector.<Number> = Vector.<Number>([2,2,2,5, .004,3,.087,0]);
        private var haze:Vector.<Number> = Vector.<Number>([.825,.857,.876,1]);
        private var offset:Vector.<Number> = Vector.<Number>([0,0,0,0]);

        // The mesh carries its diffuse tint, contact occlusion and sunlight.
        // Only the two UVs and the interpolated colour/fog go to the fragment.
        private static const PROJECT:String =
            "m44 vt0, va0, vc0\n"+
            "mov op, vt0\n"+
            "mul vt1, va2, vc4\n"+
            "sub vt2.x, vt0.w, vc4.w\n"+
            "mul vt2.x, vt2.x, vc5.x\n"+
            "sat vt1.w, vt2.x\n"+
            "sub vt2.x, va0.w, vt1.w\n"+
            "mul vt1.xyz, vt1.xyz, vt2.xxx\n"+
            "mov v1, vt1\n";
        private static const LAND_VS:String = PROJECT+
            "add vt3, va1, vc6\n"+
            "sub vt2.x, vt0.w, vc5.y\n"+
            "mul vt2.x, vt2.x, vc5.z\n"+
            "sat vt3.z, vt2.x\n"+
            "mov v0, vt3";
        private static const SAMPLE:String = "tex ft0, v0, fs0 <2d,linear,mipnone,repeat>\n";
        private static const LIGHT:String =
            "mul ft0.xyz, ft0.xyz, v1.xyz\n"+
            "mul ft1.xyz, fc0.xyz, v1.www\n"+
            "add ft0.xyz, ft0.xyz, ft1.xyz\n"+
            "mov oc, ft0";
        private static const LAND_FS:String = SAMPLE+
            "tex ft1, v0, fs1 <2d,linear,mipnone,repeat>\n"+
            "sub ft1.xyz, ft1.xyz, ft0.xyz\n"+
            "mul ft1.xyz, ft1.xyz, v0.zzz\n"+
            "add ft0.xyz, ft0.xyz, ft1.xyz\n"+LIGHT;
        private static const SKY_VS:String =
            "add vt0, va0, vc6\n"+
            "m44 vt1, vt0, vc0\n"+
            "mov op, vt1.xyww\n"+
            "mov v0, va1";
        private static const MOTION_VS:String =
            "add vt1.x, va1.x, vc7.x\n"+
            "sin vt1.x, vt1.x\n"+
            "mul vt1.x, vt1.x, va1.y\n"+
            "mul vt2.xyz, vt1.xxx, vc7.yzw\n"+
            "add vt0.xyz, va0.xyz, vt2.xyz\n"+
            "mov vt0.w, va0.w\n"+
            "m44 vt3, vt0, vc0\n"+
            "mov op, vt3\n"+
            "sub vt2.w, vt3.w, vc4.w\n"+
            "mul vt2.w, vt2.w, vc5.x\n"+
            "sat vt2.w, vt2.w\n"+
            "mul vt1.xyz, va2.xyz, vc4.xyz\n"+
            "sub vt3.xyz, vc8.xyz, vt1.xyz\n"+
            "mul vt3.xyz, vt3.xyz, vt2.www\n"+
            "add vt1.xyz, vt1.xyz, vt3.xyz\n"+
            "mov vt1.w, va0.w\n"+
            "mov v0, vt1";

        /** Null context is supported for movement tests and dedicated simulations. */
        public function Levels(context:Context3D, data:ByteArray, common:ByteArray = null) {
            ctx = context;
            var oldPosition:uint = data.position;
            var oldEndian:String = data.endian;
            try {
                data.endian = Endian.LITTLE_ENDIAN;
                data.position = 0;
                if (data.readUTFBytes(4) != "DLV1") throw new Error("Unrecognised level data");
                var length:uint = data.readUnsignedInt();
                var map:Object = JSON.parse(data.readUTFBytes(length));
                id = map.id; title = map.title; extents = map.extents;
                boxes = map.boxes; stairs = map.stairs; ladders = map.ladders;
                spawns = map.spawns; start = map.start; posts = map.posts; reserves = map.reserves;
                ammo = map.ammo; cache = map.cache; drills = map.drills;
                labels = map.labels; gaps = map.gaps; gallery = map.gallery;
                if (ctx) {
                    if (!common) throw new Error("Missing shared level finishes");
                    loadCommon(common);
                    upload(data,map.motions as Array);
                }
            } catch (error:Error) {
                dispose();
                throw error;
            } finally {
                data.endian = oldEndian;
                data.position = oldPosition;
            }
        }

        private function loadCommon(data:ByteArray):void {
            var oldPosition:uint = data.position;
            var oldEndian:String = data.endian;
            try {
                data.endian = Endian.LITTLE_ENDIAN;
                data.position = 0;
                if (data.readUTFBytes(4) != "DLM1") throw new Error("Unknown level finishes");
                readTextures(data);
            } finally {
                data.endian = oldEndian;
                data.position = oldPosition;
            }
        }

        private function readTextures(data:ByteArray):void {
            var count:uint = data.readUnsignedInt();
            for (var i:int = 0; i < count; i++) {
                var code:int = data.readUnsignedShort();
                var side:int = data.readUnsignedShort();
                var tex:Texture = ctx.createTexture(side,side,"bgra",false);
                textures[code] = tex;
                tex.uploadFromByteArray(data,data.position,0);
                data.position += side*side*4;
                // Avoid shimmering even on desktop projectors without mip
                // upload. Fade to this prefiltered copy with view depth.
                if (code != SKY && code != 0) {
                    side >>= 2;
                    tex = ctx.createTexture(side,side,"bgra",false);
                    filtered[code] = tex;
                    tex.uploadFromByteArray(data,data.position,0);
                    data.position += side*side*4;
                }
            }
        }

        private function upload(data:ByteArray, motions:Array):void {
            if (id == "pass") {
                haze = Vector.<Number>([.925,.82,.72,1]);
                shade[4] = .0053;
            } else if (id == "aurora") {
                haze = Vector.<Number>([.41,.63,.79,1]);
                shade[4] = .00575;
            } else if (id == "quarry") {
                haze = Vector.<Number>([.67,.771,.85,1]);
                shade[4] = .0055;
            }
            land = GPU.program(ctx,LAND_VS,LAND_FS);
            simple = GPU.program(ctx,PROJECT+"add v0, va1, vc6",SAMPLE+LIGHT);
            dome = GPU.program(ctx,SKY_VS,"tex ft0, v0, fs0 <2d,linear,mipnone,clamp>\nmov oc, ft0");
            var dynamicByIndex:Object = {};
            if (motions && motions.length) {
                animated = GPU.program(ctx,MOTION_VS,"mov oc, v0");
                for each (var part:Object in motions) dynamicByIndex[part.chunk] = part;
            }
            readTextures(data);
            var indices:Vector.<uint> = new Vector.<uint>();
            var count:uint = data.readUnsignedInt();
            for (var i:int = 0; i < count; i++) {
                var code:int = data.readUnsignedShort();
                var numVerts:uint = data.readUnsignedShort();
                var numIndices:uint = data.readUnsignedInt();
                var batch:LevelChunk = new LevelChunk(code, numIndices/3, data);
                if (code == SKY) sky = batch;
                else if (dynamicByIndex[i]) {
                    batch.movement(dynamicByIndex[i]);
                    moving.push(batch);
                }
                else chunks.push(batch);
                batch.vb = ctx.createVertexBuffer(numVerts,6);
                batch.vb.uploadFromByteArray(data,data.position,0,numVerts);
                data.position += numVerts*24;
                batch.ib = ctx.createIndexBuffer(numIndices);
                // The desktop projector supports byte-array vertices, but
                // needs vector uploads for indices. Reuse one staging area.
                indices.length = numIndices;
                for (var j:uint = 0; j < numIndices; j++) indices[j] = data.readUnsignedShort();
                batch.ib.uploadFromVector(indices,0,numIndices);
                if (numIndices & 1) data.position += 2;
            }
            if (!sky || data.bytesAvailable) throw new Error("Incomplete arena: "+id);
        }

        public function draw(vp:Matrix3D, eye:Vector3D, time:Number, highDetail:Boolean=true):void {
            if (!ctx) return;
            // Stage3D's clockwise front convention is the inverse of glTF.
            ctx.setCulling("front");
            ctx.setDepthTest(true,"lessEqual");
            ctx.setBlendFactors("one","zero");
            ctx.setProgram(highDetail ? land : simple);
            ctx.setProgramConstantsFromMatrix("vertex",0,vp,true);
            ctx.setProgramConstantsFromVector("vertex",4,shade,2);
            ctx.setProgramConstantsFromVector("fragment",0,haze,1);
            offset[0] = offset[1] = offset[2] = 0;
            ctx.setProgramConstantsFromVector("vertex",6,offset,1);

            var m:Vector.<Number> = vp.rawData;
            var previous:int = -1;
            for each (var b:LevelChunk in chunks) {
                if (!b.visible(m)) continue;
                var n:int = b.detail(eye,highDetail);
                if (!n) continue;
                var reduced:Boolean = !highDetail && b.useSmall && filtered[b.mat] != null;
                var key:int = reduced ? b.mat+32 : b.mat;
                if (previous != key) {
                    ctx.setTextureAt(0,reduced ? filtered[b.mat] : textures[b.mat]);
                    if (highDetail) ctx.setTextureAt(1,filtered[b.mat] || textures[b.mat]);
                    previous = key;
                    if (b.mat == WATER || offset[0] || offset[1]) {
                        offset[0] = b.mat==WATER ? .012*time : 0;
                        offset[1] = b.mat==WATER ? -.049*time : 0;
                        ctx.setProgramConstantsFromVector("vertex",6,offset,1);
                    }
                }
                ctx.setVertexBufferAt(0,b.vb,0,"float3");
                ctx.setVertexBufferAt(1,b.vb,3,"float2");
                ctx.setVertexBufferAt(2,b.vb,5,"bytes4");
                ctx.drawTriangles(b.ib,0,n);
            }
            ctx.setTextureAt(1,null);
            if (animated) drawLandmarks(vp,m,time,highDetail);
            // Render at the far plane only where the scene left open sky.
            ctx.setCulling("none");
            ctx.setProgram(dome);
            ctx.setDepthTest(false,"lessEqual");
            ctx.setVertexBufferAt(2,null);
            ctx.setVertexBufferAt(0,sky.vb,0,"float3");
            ctx.setVertexBufferAt(1,sky.vb,3,"float2");
            ctx.setTextureAt(0,textures[SKY]);
            offset[0] = eye.x; offset[1] = eye.y; offset[2] = eye.z;
            ctx.setProgramConstantsFromVector("vertex",6,offset,1);
            ctx.drawTriangles(sky.ib);
            ctx.setDepthTest(true,"lessEqual");
            ctx.setTextureAt(0,null);
            ctx.setVertexBufferAt(0,null);
            ctx.setVertexBufferAt(1,null);
        }

        private function drawLandmarks(vp:Matrix3D, m:Vector.<Number>, time:Number, high:Boolean):void {
            ctx.setTextureAt(0,null);
            ctx.setProgram(animated);
            wind[0] = time*2.28;
            wind[2] = high ? .068 : 0;
            wind[3] = high ? .226 : 0;
            ctx.setProgramConstantsFromVector("vertex",7,wind,1);
            ctx.setProgramConstantsFromVector("vertex",8,haze,1);
            for each (var b:LevelChunk in moving) {
                if (!b.visible(m)) continue;
                var matrix:Matrix3D = high ? b.transform(vp,pose,time) : vp;
                ctx.setProgramConstantsFromMatrix("vertex",0,matrix,true);
                ctx.setVertexBufferAt(0,b.vb,0,"float3");
                ctx.setVertexBufferAt(1,b.vb,3,"float2");
                ctx.setVertexBufferAt(2,b.vb,5,"bytes4");
                ctx.drawTriangles(b.ib);
            }
            ctx.setProgramConstantsFromMatrix("vertex",0,vp,true);
        }

        public function dispose():void {
            for each (var batch:LevelChunk in chunks) batch.dispose();
            for each (batch in moving) batch.dispose();
            chunks.length = 0;
            moving.length = 0;
            if (sky) sky.dispose();
            sky = null;
            for (var i:int = 0; i < textures.length; i++) {
                if (textures[i]) textures[i].dispose();
                textures[i] = null;
                if (filtered[i]) filtered[i].dispose();
                filtered[i] = null;
            }
            if (land) land.dispose();
            if (simple) simple.dispose();
            if (dome) dome.dispose();
            if (animated) animated.dispose();
            simple = land = dome = animated = null;
            ctx = null;
        }
    }
}

import flash.display3D.VertexBuffer3D;
import flash.display3D.IndexBuffer3D;
import flash.geom.Matrix3D;
import flash.geom.Vector3D;
import flash.utils.ByteArray;

internal final class LevelChunk {
    public var vb:VertexBuffer3D, ib:IndexBuffer3D, mat:int;
    public var useSmall:Boolean;
    private var x:Number, y:Number, z:Number, w:Number, h:Number, d:Number;
    private var kind:String, pivot:Vector3D;

    private var near:int, medium:int, far:int;

    public function LevelChunk(code:int, count:int, data:ByteArray) {
        mat = code;
        near = count;
        medium = data.readUnsignedShort();
        far = data.readUnsignedShort();
        x = data.readFloat(); y = data.readFloat(); z = data.readFloat();
        w = data.readFloat() - x; h = data.readFloat() - y; d = data.readFloat() - z;
    }

    public function movement(row:Object):void {
        kind = row.kind;
        pivot = new Vector3D(row.pivot[0],row.pivot[1],row.pivot[2]);
        var margin:Number = kind == "Orrery" ? 3.12 : kind == "Beacon" ? 2.12 : .48;
        x -= margin; y -= margin; z -= margin;
        w += 2*margin; h += 2*margin; d += 2*margin;
    }

    public function transform(vp:Matrix3D, out:Matrix3D, t:Number):Matrix3D {
        if (kind == "Pennants") return vp;
        const DEG:Number = 180/Math.PI;
        var bob:Number = 0;
        out.identity();
        out.appendTranslation(-pivot.x,-pivot.y,-pivot.z);
        if (kind == "Pilot") {
            bob = .058*Math.sin(2.32*t) + .038*Math.sin(1.19*t);
            out.appendRotation(.026*DEG*Math.sin(1.3*t),Vector3D.X_AXIS);
            out.appendRotation(.018*DEG*Math.sin(1.91*t+.87),Vector3D.Z_AXIS);
        } else if (kind == "Fan") {
            out.appendRotation(-1.18*DEG*t,Vector3D.Z_AXIS);
        } else if (kind == "Orrery") {
            out.appendRotation(.119*DEG*t,Vector3D.Y_AXIS);
        } else if (kind == "Beacon") {
            out.appendRotation(.564*DEG*t,Vector3D.Y_AXIS);
        } else {
            var drive:Number = 2.84*DEG*Math.sin(.252*t);
            out.appendRotation(kind == "Hoist_L" ? drive : -drive,Vector3D.Z_AXIS);
        }
        out.appendTranslation(pivot.x,pivot.y+bob,pivot.z);
        out.append(vp);
        return out;
    }

    public function detail(eye:Vector3D, highDetail:Boolean):int {
        var dx:Number = eye.x < x ? x-eye.x : (eye.x > x+w ? eye.x-x-w : 0);
        var dz:Number = eye.z < z ? z-eye.z : (eye.z > z+d ? eye.z-z-d : 0);
        var distance2:Number = dx*dx+dz*dz;
        if (highDetail) return distance2 > 3364 ? far : (distance2 > 484 ? medium : near);
        // The hysteresis prevents repeated texture changes when strafing
        // back and forth near the boundary of a spatial sector.
        useSmall = distance2 > (useSmall ? 100 : 144);
        if (mat == 0 && distance2 < 49) return near;
        return distance2 > 100 ? far : medium;
    }

    // Test the positive corner of the AABB against each side of the frustum.
    private function outside(a:Number,b:Number,c:Number,q:Number):Boolean {
        return a*(a > 0 ? x+w : x) + b*(b > 0 ? y+h : y) + c*(c > 0 ? z+d : z) + q < -.001;
    }

    public function visible(m:Vector.<Number>):Boolean {
        return !outside(m[3]+m[0],m[7]+m[4],m[11]+m[8],m[15]+m[12])
            && !outside(m[3]-m[0],m[7]-m[4],m[11]-m[8],m[15]-m[12])
            && !outside(m[3]+m[1],m[7]+m[5],m[11]+m[9],m[15]+m[13])
            && !outside(m[3]-m[1],m[7]-m[5],m[11]-m[9],m[15]-m[13])
            && !outside(m[2],m[6],m[10],m[14]);
    }

    public function dispose():void {
        if (vb) vb.dispose();
        if (ib) ib.dispose();
        vb = null; ib = null;
    }
}

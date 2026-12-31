package dust {
    import flash.display3D.Context3D;
    import flash.display3D.IndexBuffer3D;
    import flash.display3D.Program3D;
    import flash.display3D.VertexBuffer3D;
    import flash.display3D.textures.Texture;
    import flash.geom.Matrix3D;
    import flash.utils.ByteArray;

    /** First-person hands. Each attack passes the reticle at its supplied
     *  contact frame. The forearms independently pivot around fixed elbows. */
    internal final class Claws {
        private static const VERTEX:String = [
            // Drive tendon, finger and horn shape keys together, then blend
            // the wrist and elbow transforms using the vertex attachment.
            "mul vt0.xyz, va2.xyz, vc10.xxx",
            "add vt0.xyz, vt0.xyz, va0.xyz",
            "mov vt0.w, vc10.w",
            "m34 vt1.xyz, vt0, vc4",
            "m34 vt2.xyz, vt0, vc7",
            "sub vt2.xyz, vt2.xyz, vt1.xyz",
            "mul vt2.xyz, vt2.xyz, va5.xxx",
            "add vt1.xyz, vt1.xyz, vt2.xyz",
            "mov vt1.w, vc10.w",
            "m44 op, vt1, vc0",
            "mov v2, vt1",
            "mul vt0.xyz, va3.xyz, vc10.xxx",
            "add vt0.xyz, vt0.xyz, va1.xyz",
            "m33 vt1.xyz, vt0.xyz, vc4",
            "m33 vt2.xyz, vt0.xyz, vc7",
            "sub vt2.xyz, vt2.xyz, vt1.xyz",
            "mul vt2.xyz, vt2.xyz, va5.xxx",
            "add vt1.xyz, vt1.xyz, vt2.xyz",
            "mov vt1.w, va5.y",
            "mov v1, vt1",
            "mul vt2.xy, va0.yy, vc11.ww",
            "add vt2.xy, vt2.xy, va0.xz",
            "mul vt2.xy, vt2.xy, vc10.zz",
            "mul vt2.z, va5.w, vc11.w",
            "add vt2.z, vt2.z, vc11.w",
            "mov vt2.w, vc10.w",
            "mov v3, vt2",
            "mul vt0.xyz, va5.www, vc11.xyz",
            "add vt0.xyz, vt0.xyz, vc10.www",
            "mul vt0.xyz, vt0.xyz, va4.xyz",
            "mul vt0.w, va4.w, vc10.y",
            "mov v0, vt0"
        ].join("\n");
        private static const FRAGMENT:String = [
            "nrm ft0.xyz, v1.xyz",
            "dp3 ft1.x, ft0.xyz, fc0.xyz",
            "sat ft1.x, ft1.x",
            "mul ft1.x, ft1.x, fc0.w",
            "mul ft1.y, ft0.y, fc1.x",
            "add ft1.y, ft1.y, fc1.y",
            "add ft1.x, ft1.x, ft1.y",
            "add ft1.x, ft1.x, v0.w",
            "mul ft2.xyz, v0.xyz, ft1.xxx",
            "tex ft5, v3, fs0 <2d,linear,mipnone,repeat>",
            "mul ft5.xyz, ft5.xyz, fc4.www",
            "sub ft5.xyz, ft5.xyz, fc1.www",
            "mul ft5.xyz, ft5.xyz, v3.zzz",
            "mul ft5.xyz, ft5.xyz, ft2.xyz",
            "add ft2.xyz, ft2.xyz, ft5.xyz",
            // Blinn highlight on the keratin ridge, armour and metal cuff.
            "neg ft3.xyz, v2.xyz",
            "nrm ft3.xyz, ft3.xyz",
            "add ft4.xyz, ft3.xyz, fc0.xyz",
            "nrm ft4.xyz, ft4.xyz",
            "dp3 ft1.x, ft0.xyz, ft4.xyz",
            "sat ft1.x, ft1.x",
            "mul ft1.x, ft1.x, ft1.x",
            "mul ft1.x, ft1.x, ft1.x",
            "mul ft1.x, ft1.x, ft1.x",
            "mul ft1.x, ft1.x, ft1.x",
            "mul ft1.x, ft1.x, v1.w",
            "mul ft4.xyz, ft1.xxx, fc2.xyz",
            "add ft2.xyz, ft2.xyz, ft4.xyz",
            "dp3 ft1.x, ft0.xyz, ft3.xyz",
            "abs ft1.x, ft1.x",
            "sub ft1.x, fc1.w, ft1.x",
            "mul ft1.x, ft1.x, ft1.x",
            "mul ft3.xyz, ft1.xxx, fc3.xyz",
            "add ft2.xyz, ft2.xyz, ft3.xyz",
            "add ft2.xyz, ft2.xyz, fc4.xyz",
            "mov ft2.w, fc1.w",
            "mov oc, ft2"
        ].join("\n");

        // Time, wrist XYZ in metres, yaw, pitch, roll, finger flexion.
        // Both curves pass through the strike at .36 in animation time.
        // The game may move that key in real time via info.contact.
        private static const LIGHT:Vector.<Number> = Vector.<Number>([
            0,   .309,-.177,-.404, .178, .223, .268,.14,
            .14, .332,-.142,-.367, .087, .328,-.123,.07,
            .36, .123,-.051,-.558, .566, .237, .165,.14,
            .54,-.128,-.131,-.507,1.019, .033, .281,.85,
            .77, .073,-.248,-.391, .772,-.148, .428,.76,
            1,   .309,-.177,-.404, .178, .223, .268,.14
        ]);
        private static const HEAVY:Vector.<Number> = Vector.<Number>([
            0,   .309,-.177,-.404, .178, .223, .268,.14,
            .10, .304,-.182,-.348, .274, .256,-.438,.61,
            .22, .312,-.045,-.396, .093, .474,-.154,.06,
            .36, .135,-.024,-.567, .412, .148, .092,.18,
            .52, .031,-.163,-.499, .813,-.144, .482,.89,
            .73, .199,-.247,-.369, .442,-.092, .196,.76,
            .91, .300,-.157,-.405, .166, .209, .186,.29,
            1,   .309,-.177,-.404, .178, .223, .268,.14
        ]);

        private var c:Context3D;
        private var program:Program3D;
        private var hand:VertexBuffer3D;
        private var triangles:IndexBuffer3D;
        private var grain:Texture;
        private var traces:ActorsClawTrail;
        private var trailEnabled:Boolean;
        private var vertex:Vector.<Number> = new Vector.<Number>(32,true);
        private var fragment:Vector.<Number> = Vector.<Number>([
            -.44,.807,.399,.72, .145,.579,0,1, .724,.723,.701,0,
            .18,.074,.025,0, 0,0,0,1.52
        ]);
        private var key:Vector.<Number> = new Vector.<Number>(8,true);
        private var previous:Number = -10, previousAttack:Number = 0;
        private var gait:Number = 0, drive:Number = 0, air:Number = 0, impact:Number = 0;
        private var airborne:Boolean = false;
        private var striker:int = -1;

        public function Claws(context:Context3D, data:ByteArray) {
            c = context;
            if (data.readUTFBytes(4) != "CLW9") throw new Error("Missing claw mesh");
            var n:int = data.readUnsignedInt(), count:int = data.readUnsignedInt();
            if (n < 1 || n > 65535 || count%3 || data.bytesAvailable < n*56+count*2)
                throw new Error("Truncated claw mesh");
            var list:Vector.<uint> = new Vector.<uint>(count,true);
            for (var i:int = 0; i < count; ++i) list[i] = data.readUnsignedShort();
            triangles = c.createIndexBuffer(count);
            triangles.uploadFromVector(list,0,count);
            hand = c.createVertexBuffer(n,14);
            hand.uploadFromByteArray(data,data.position,0,n);
            data.position += n*56;
            if (data.bytesAvailable >= 65636 && data.readUTFBytes(4) == "SFC9") {
                grain = c.createTexture(128,128,"bgra",false);
                grain.uploadFromByteArray(data,data.position);
                data.position += 128*128*4;
                traces = new ActorsClawTrail(c,data);
            } else {
                grain = c.createTexture(1,1,"bgra",false);
                var neutral:ByteArray = new ByteArray();
                neutral.writeUnsignedInt(0xa8a8a8a8);
                grain.uploadFromByteArray(neutral,0);
            }
            program = GPU.program(c,VERTEX,FRAGMENT);
        }

        private function sample(curve:Vector.<Number>, u:Number):void {
            var a:int = 0;
            while (u > curve[a+8] && a+16 < curve.length) a += 8;
            var b:int = a+8, before:int = a > 0 ? a-8 : a;
            var after:int = b+8 < curve.length ? b+8 : b;
            var span:Number = curve[b]-curve[a];
            var t:Number = (u-curve[a])/span;
            var smooth:Number = t*t*(3-2*t);
            var left:Number = before == a ? 0 : t*(1-t)*(1-t)*span/(curve[b]-curve[before]);
            var right:Number = after == b ? 0 : t*t*(t-1)*span/(curve[after]-curve[a]);
            for (var i:int = 1; i < 8; ++i) {
                var x:Number = curve[a+i], y:Number = curve[b+i];
                key[i] = x+(y-x)*smooth+(y-curve[before+i])*left+(curve[after+i]-x)*right;
            }
        }

        private function pose(side:int, t:Number, p:Number, heavy:Boolean,
                              info:Object, flash:Number):void {
            var active:Boolean = heavy || side == striker;
            var follow:Number = heavy && side != striker ? .039*Math.sin(Math.PI*p) : 0;
            sample(heavy ? HEAVY : LIGHT, active ? p-follow : 0);
            var beat:Number = Math.sin(Math.PI*p);
            var idle:Number = 1-(active ? beat : .28*beat);
            var lead:Number = side*Math.sin(gait)*drive;
            var breath:Number = Math.sin(3.28*t+.43*side);
            var sx:Number = info.swayX || 0, sy:Number = info.swayY || 0;
            var yLift:Number = info.lift || 0;
            var x:Number = key[1]+.011*lead+.017*air+.015*flash-side*sx*.64;
            var y:Number = key[2]+yLift*.71+sy*.53+.026*air-.044*impact-.018*flash;
            var z:Number = key[3]+.020*side*idle+.018*flash;
            y += (-.011*side+.0069*breath+.018*lead+.006*Math.cos(2*gait)*drive)*idle;
            z += (.033*lead-.012*air)*idle;
            if (!active) {
                x += .031*beat;
                y -= .041*beat;
                z += .028*beat;
            }
            if (heavy) y += side*.016*beat;
            var yaw:Number = key[4]+idle*(.047*lead+.018*breath)-.13*air;
            var pitch:Number = key[5]+idle*(.052*lead+.019*breath)+.107*air-.11*impact;
            var roll:Number = key[6]+idle*(.083*lead+.024*breath)-.15*air+.11*flash;
            // Face both palms towards the sight while keeping the elbows
            // planted. Open on discharge, then settle as the charge rebuilds.
            if (info.beam) {
                var pull:Number=info.charge || 0, thrust:Number=info.recoil || 0;
                x+=.014-.053*pull+.026*thrust;
                y+=.014+.018*pull-.012*thrust;
                z+=.021*pull-.094*thrust;
                yaw-=.14+.05*pull;roll+=.18+.12*pull;
                pitch+=.11*pull-.16*thrust;
            }
            var cy:Number = Math.cos(yaw), syaw:Number = Math.sin(yaw);
            var cp:Number = Math.cos(pitch), sp:Number = Math.sin(pitch);
            var cr:Number = Math.cos(roll), sr:Number = Math.sin(roll);
            var v:Vector.<Number> = vertex;
            var scale:Number = info.alpha ? 1.076 : 1;
            v[0] = side*scale*(cy*cr+syaw*sp*sr);
            v[1] = side*scale*(-cy*sr+syaw*sp*cr);
            v[2] = side*scale*syaw*cp;
            v[3] = side*x;
            v[4] = scale*cp*sr;
            v[5] = scale*cp*cr;
            v[6] = -scale*sp;
            v[7] = y;
            v[8] = scale*(-syaw*cr+cy*sp*sr);
            v[9] = scale*(syaw*sr+cy*sp*cr);
            v[10] = scale*cy*cp;
            v[11] = z;
            // The wrist is shared by both pieces. Aim the forearm's +Z
            // towards its elbow and let the dark cuff cover wrist flexion.
            var dx:Number = .332-x, dy:Number = -.332-y, dz:Number = -.081-z;
            var d:Number = Math.sqrt(dx*dx+dy*dy+dz*dz);
            var flat:Number = Math.sqrt(dx*dx+dz*dz);
            v[12] = side*scale*dz/flat;
            v[13] = -side*scale*dx*dy/(flat*d);
            v[14] = side*dx/.327;
            v[15] = side*x;
            v[16] = 0;
            v[17] = scale*flat/d;
            v[18] = dy/.327;
            v[19] = y;
            v[20] = -scale*dx/flat;
            v[21] = -scale*dz*dy/(flat*d);
            v[22] = dz/.327;
            v[23] = z;
            v[24] = Math.max(0,Math.min(1,key[7]+idle*(.067*breath+.085*lead)-.21*air+.21*impact));
            v[25] = (info.alpha ? 2.32 : 1.29)+.21*breath+.96*beat;
            v[26] = 4.23;
            v[27] = 1;
            v[28] = info.alpha ? .21 : 0;
            v[29] = info.alpha ? -.057 : 0;
            v[30] = info.alpha ? -.115 : 0;
            v[31] = .51;
            c.setProgramConstantsFromVector("vertex",4,v,8);
            c.drawTriangles(triangles);
            if (trailEnabled) traces.sample(side,v,active ? p : 0,heavy);
        }

        public function draw(proj:Matrix3D, t:Number, info:Object, effects:Boolean = true):void {
            var dt:Number = t-previous;
            if (dt < 0 || dt > .25) {
                dt = previousAttack = drive = air = impact = 0;
                airborne = Boolean(info.airborne);
            }
            previous = t;
            var input:Number = info.move || 0;
            drive += (input-drive)*(1-Math.exp(-dt*13));
            gait += dt*(6.8+drive*5.04)*(airborne ? .29 : 1);
            if (airborne && !info.airborne) impact = 1;
            airborne = Boolean(info.airborne);
            air += ((airborne ? 1 : 0)-air)*(1-Math.exp(-dt*12));
            impact *= Math.exp(-dt*13);
            var x:Number = Math.max(0,Math.min(1,info.attack || 0));
            if (x > 0 && (previousAttack <= 0 || previousAttack > x+.35))
                striker = info.side ? (info.side < 0 ? -1 : 1) : -striker;
            previousAttack = x;
            var heavy:Boolean = Boolean(info.heavy);
            var contact:Number = info.contact || (heavy ? .203/.54 : .078/.32);
            contact = Math.max(.04,Math.min(.95,contact));
            var p:Number = x < contact ? .36*x/contact : .36+.64*(x-contact)/(1-contact);
            var flash:Number = effects ? (info.hit || 0) : 0;
            flash *= flash;
            fragment[12] = info.alpha ? .348 : .152;
            fragment[13] = info.alpha ? .139 : .082;
            fragment[14] = info.alpha ? .031 : .055;
            if (info.beam) {
                fragment[12]=.026;
                fragment[13]=.25+.26*info.charge;
                fragment[14]=.31+.26*info.recoil;
            }
            fragment[16] = .343*flash;
            fragment[17] = .145*flash;
            fragment[18] = .073*flash;
            c.setProgram(program);
            c.setCulling("none");
            c.setDepthTest(true,"lessEqual");
            c.setBlendFactors("one","zero");
            c.setProgramConstantsFromMatrix("vertex",0,proj,true);
            c.setProgramConstantsFromVector("fragment",0,fragment,5);
            c.setTextureAt(0,grain);
            trailEnabled = effects && traces != null;
            if (traces) traces.begin(effects ? dt : 1);
            var i:int;
            for (i = 0; i < 4; ++i) c.setVertexBufferAt(i,hand,i*3,"float3");
            c.setVertexBufferAt(4,hand,12,"bytes4");
            c.setVertexBufferAt(5,hand,13,"bytes4");
            pose(-1,t,p,heavy,info,flash);
            pose(1,t,p,heavy,info,flash);
            for (i = 0; i < 6; ++i) c.setVertexBufferAt(i,null);
            c.setTextureAt(0,null);
            if (trailEnabled) traces.draw();
        }

        public function dispose():void {
            hand.dispose();
            triangles.dispose();
            program.dispose();
            grain.dispose();
            if (traces) traces.dispose();
        }
    }
}

package dust {
    import flash.display3D.*;
    import flash.display3D.textures.Texture;
    import flash.geom.*;
    import flash.utils.*;

    /** Independent foreground lens. No world camera movement changes hit tests.
     * fc0 is the key light, fc1 the lacquer highlight, fc2 the skylight,
     * fc3 the bronze fill, fc4 the light response, fc5 the exposure/flash. */
    public final class Hands extends ViewPose {
        private var ctx:Context3D,archive:Archive,gun:Program3D,arm:Program3D,finish:Texture;
        private var shells:BrassView;
        private var cache:Object={},lru:Array=[];
        // Skins are shared by several takes. Own each one for this GPU context.
        private var skins:Object={};
        private var constants:Vector.<Number>=new Vector.<Number>(38*12,true);
        private var mount:Vector.<Number>=new Vector.<Number>(12,true);
        private var model:Matrix3D=new Matrix3D(),view:Lens=new Lens();
        private var adj:Vector.<Number>=Vector.<Number>([1,0,0,0, 0,1,0,0, 0,0,1,0, 0,0,0,1]);
        private var lit:Vector.<Number>=Vector.<Number>([
            -.45,.77,.45,1, -.34,.54,.769,1, .78,.91,1,1,
            1,.62,.29,1, .57,.46,.075,4, 1,0,0,0,
            .12,1.85,4.5,49, .36,.22,.82,.13
        ]);
        private var uv:Vector.<Number>=Vector.<Number>([.57,.83,5.26,1]);
        public var muzzle:Vector3D=new Vector3D(),leftTip:Vector3D=new Vector3D(),rightTip:Vector3D=new Vector3D();
        public var active:Take;
        public var serial:uint=0;

        private static const JOINT:String=
            "m34 vt0.xyz, va0, vc[va4.x+4]\n"+
            "mul vt2.xyz, vt0.xyz, va5.xxx\n"+
            "m33 vt1.xyz, va1, vc[va4.x+4]\n"+
            "mul vt3.xyz, vt1.xyz, va5.xxx\n"+
            "m34 vt0.xyz, va0, vc[va4.y+4]\n"+
            "mul vt0.xyz, vt0.xyz, va5.yyy\n"+
            "add vt2.xyz, vt2.xyz, vt0.xyz\n"+
            "m33 vt1.xyz, va1, vc[va4.y+4]\n"+
            "mul vt1.xyz, vt1.xyz, va5.yyy\n"+
            "add vt3.xyz, vt3.xyz, vt1.xyz\n"+
            "m34 vt0.xyz, va0, vc[va4.z+4]\n"+
            "mul vt0.xyz, vt0.xyz, va5.zzz\n"+
            "add vt2.xyz, vt2.xyz, vt0.xyz\n"+
            "m33 vt1.xyz, va1, vc[va4.z+4]\n"+
            "mul vt1.xyz, vt1.xyz, va5.zzz\n"+
            "add vt3.xyz, vt3.xyz, vt1.xyz\n"+
            "m34 vt0.xyz, va0, vc[va4.w+4]\n"+
            "mul vt0.xyz, vt0.xyz, va5.www\n"+
            "add vt2.xyz, vt2.xyz, vt0.xyz\n"+
            "m33 vt1.xyz, va1, vc[va4.w+4]\n"+
            "mul vt1.xyz, vt1.xyz, va5.www\n"+
            "add vt3.xyz, vt3.xyz, vt1.xyz\n";
        private static const SOLID:String=
            "m34 vt2.xyz, va0, vc4\n"+
            "m33 vt3.xyz, va1, vc4\n";
        private static const COMMON:String=
            "mov vt2.w, vc118.w\n"+
            "m44 op, vt2, vc0\n"+
            "mov v0, vt3\n"+
            "mov v1, vt2\n"+
            "mov v2, va2\n"+
            "mov v3, va3\n"+
            "mul vt4.xy, va0.zz, vc118.xy\n"+
            "add vt4.xy, vt4.xy, va0.xy\n"+
            "mul v4, vt4, vc118.zzzz";
        // One texture lookup. The fine brushed pattern follows each local piece.
        // The highlight sweeps across the varnish as the normal turns past the key.
        private static const SHADE:String=
            "nrm ft0.xyz, v0.xyz\n"+
            "neg ft1.xyz, v1.xyz\n"+
            "nrm ft1.xyz, ft1.xyz\n"+
            "dp3 ft2.x, ft0.xyz, fc0.xyz\n"+
            "mul ft2.x, ft2.x, fc4.y\n"+
            "add ft2.x, ft2.x, fc4.x\n"+
            "sat ft2.x, ft2.x\n"+
            "add ft2.x, ft2.x, fc7.y\n"+
            "mul ft2.xyz, ft2.xxx, v2.xyz\n"+
            "dp3 ft3.x, ft0.xyz, ft1.xyz\n"+
            "abs ft3.x, ft3.x\n"+
            "sub ft3.x, fc0.w, ft3.x\n"+
            "sat ft3.x, ft3.x\n"+
            "mul ft3.x, ft3.x, ft3.x\n"+
            "mul ft3.x, ft3.x, ft3.x\n"+
            "dp3 ft3.y, ft0.xyz, fc1.xyz\n"+
            "sat ft3.y, ft3.y\n"+
            "sub ft3.z, fc0.w, v3.x\n"+
            "mul ft3.z, ft3.z, fc6.w\n"+
            "add ft3.z, ft3.z, fc6.z\n"+
            "pow ft3.y, ft3.y, ft3.z\n"+
            "mul ft3.z, v2.w, fc7.x\n"+
            "add ft3.z, ft3.z, fc6.x\n"+
            "mul ft3.y, ft3.y, ft3.z\n"+
            "mul ft3.x, ft3.x, fc7.y\n"+
            "add ft3.x, ft3.x, ft3.y\n"+
            "mul ft3.xyz, ft3.xxx, fc2.xyz\n"+
            "mul ft4.x, ft0.y, fc4.y\n"+
            "add ft4.x, ft4.x, fc4.x\n"+
            "mul ft4.x, ft4.x, v2.w\n"+
            "mul ft4.x, ft4.x, fc7.x\n"+
            "add ft4.x, ft4.x, v3.y\n"+
            "add ft4.x, ft4.x, fc5.y\n"+
            "mul ft4.xyz, ft4.xxx, v2.xyz\n"+
            "add ft2.xyz, ft2.xyz, ft4.xyz\n"+
            "tex ft5, v4, fs0 <2d,linear,repeat,nomip>\n"+
            "sub ft5.x, ft5.x, fc7.z\n"+
            "mul ft5.x, ft5.x, fc6.y\n"+
            "add ft5.x, ft5.x, fc5.x\n"+
            "mul ft2.xyz, ft2.xyz, ft5.xxx\n"+
            "add ft2.xyz, ft2.xyz, ft3.xyz\n"+
            "mul ft4.xyz, fc3.xyz, fc5.zzz\n"+
            "add ft2.xyz, ft2.xyz, ft4.xyz\n"+
            "mov ft2.w, fc0.w\n"+
            "mov oc, ft2";

        public function Hands(c:Context3D,bank:Archive) {
            ctx=c;archive=bank;shells=new BrassView(c);
            gun=GPU.program(c,SOLID+COMMON,SHADE);
            arm=GPU.program(c,JOINT+COMMON,SHADE);
            finish=c.createTexture(512,512,"bgra",false);
            finish.uploadFromByteArray(bank.unpack("finish.dat"),0);
        }
        public function ejections(l:Lens,tray:BrassTray):void {
            if (tray.items.length) shells.draw(l,tray);
        }
        public function warm(key:String):Take {
            if (!cache[key]) {
                var name:String=archive.visual(key).rig;
                if (!skins[name]) skins[name]=new Piece(ctx,archive.take(archive.rigs[name]),true);
                cache[key]=new Take(ctx,archive,key,skins[name]);
            }
            var i:int=lru.indexOf(key);
            if (i>=0) lru.splice(i,1);
            lru.push(key);
            if (lru.length>10) {
                var old:String=String(lru.shift());
                if (cache[old]==active) {lru.push(old);old=String(lru.shift());}
                cache[old].dispose();delete cache[old];
            }
            return cache[key];
        }
        public function equip(key:String):void {
            if (active && (active.record.look || active.record.id)==key) return;
            active=warm(key);
        }
        /** Re-use the rigid meshes in the equipped take. Draw before the
         * viewmodel's depth clear, so crates, steps and actors occlude it. */
        public function flights(vp:Matrix3D,shells:Array):void {
            var drawn:Boolean;
            for each (var object:Object in shells) {
                var p:Payload=object as Payload;
                if (!p || !p.item.shell) continue;
                var take:Take=warm(p.id),pose:Object=take.record.shell;
                var v:Vector.<Number>=take.releasePose();
                if (!drawn) {
                    ctx.setCulling("none");ctx.setDepthTest(true,"lessEqual");
                    ctx.setBlendFactors("one","zero");ctx.setProgram(gun);
                    ctx.setProgramConstantsFromVector("vertex",118,uv,1);
                    ctx.setTextureAt(0,finish);drawn=true;
                }
                model.identity();
                var s:Number=pose.scale*(p.echo?.88:1);
                model.appendScale(s,s,s);
                model.appendRotation(p.rotation*Lens.DEG,Vector3D.X_AXIS);
                model.appendRotation((p.yaw+p.rotation*.27)*Lens.DEG,Vector3D.Y_AXIS);
                model.appendTranslation(p.renderX,p.renderY,p.renderZ);
                model.append(vp);
                ctx.setProgramConstantsFromMatrix("vertex",0,model,true);
                lit[20]=1.12;lit[21]=p.item.gold?.23:.085;lit[22]=p.pulse*.73;
                ctx.setProgramConstantsFromVector("fragment",0,lit,8);
                for each (var slot:int in pose.parts) {
                    var at:int=476+12*slot;
                    if (Math.abs(v[at])+Math.abs(v[at+1])+Math.abs(v[at+2])<.0001) continue;
                    for (var j:int=0;j<12;j++) mount[j]=v[at+j];
                    ctx.setProgramConstantsFromVector("vertex",4,mount,3);
                    take.parts[slot].draw(ctx);
                }
            }
            if (drawn) {
                for (var i:int=0;i<4;i++) ctx.setVertexBufferAt(i,null);
                ctx.setTextureAt(0,null);
            }
        }
        public function draw(at:Number,left:Number=-1,frozen:Number=-1,mix:Number=0,
                             kickLeft:Number=0,kickRight:Number=0,thrown:Boolean=false):void {
            if (!active) return;
            active.sample(at,left);
            if (mix>0 && frozen>=0) active.blendReload(frozen,mix);
            if (left>=0) {
                active.wrist(true,kickLeft);
                active.wrist(false,kickRight);
            }
            serial++;
            present(thrown);
        }
        public function present(thrown:Boolean=false):void {
            var v:Vector.<Number>=active.v;
            var i:int,j:int,k:int,offset:int;
            var fov:Number=v[0]+(v[1]-v[0])*aim;
            view.perspective(fov,.022,7);
            if (aim>0) {
                for (i=0;i<3;i++) for (j=0;j<4;j++)
                    adj[j*4+i]=v[8+4*i+j]*aim+(i==j ? 1-aim : 0);
                model.copyRawDataFrom(adj);
            } else model.identity();
            if (rx) model.appendRotation(rx*Lens.DEG,Vector3D.X_AXIS);
            if (ry) model.appendRotation(ry*Lens.DEG,Vector3D.Y_AXIS);
            if (rz) model.appendRotation(rz*Lens.DEG,Vector3D.Z_AXIS);
            model.appendTranslation(x,y,z);
            for (i=0;i<456;i++) constants[i]=v[i+20];
            if (elbows>0) ArmReach.apply(constants,model,active.record.rig,elbows);
            if (scale!=1) model.appendScale(scale,scale,1);
            model.append(view.projection);
            if (horizontal || vertical) {
                var adjV:Vector.<Number>=model.rawData;
                for (i=0;i<16;i+=4) {
                    adjV[i]+=horizontal*adjV[i+3];
                    adjV[i+1]+=vertical*adjV[i+3];
                }
                model.copyRawDataFrom(adjV);
            }
            ctx.setCulling("none");ctx.setDepthTest(true,"lessEqual");
            ctx.setBlendFactors("one","zero");
            ctx.setProgram(arm);
            ctx.setProgramConstantsFromMatrix("vertex",0,model,true);
            ctx.setProgramConstantsFromVector("vertex",118,uv,1);
            lit[20]=1.01;
            lit[21]=0;
            lit[22]=flash*.13;
            ctx.setProgramConstantsFromVector("fragment",0,lit,8);
            ctx.setTextureAt(0,finish);
            ctx.setProgramConstantsFromVector("vertex",4,constants,114);
            active.arm.draw(ctx);
            ctx.setVertexBufferAt(4,null);ctx.setVertexBufferAt(5,null);
            ctx.setProgram(gun);
            lit[20]=1.02;
            lit[21]=active.record.gold ? .14 : active.record.hero ? .07 : 0;
            lit[22]=flash*.21;
            ctx.setProgramConstantsFromVector("fragment",0,lit,8);
            // After release, the shell is drawn in the depth-tested world.
            // The large ornamental ring in some takes belongs to inspection only.
            var end:int=thrown && active.record.shell ? 0 : active.parts.length;
            for (k=0;k<end;k++) {
                offset=476+12*k;
                if (Math.abs(v[offset])+Math.abs(v[offset+1])+Math.abs(v[offset+2])<.0001) continue;
                for (j=0;j<12;j++) mount[j]=v[offset+j];
                ctx.setProgramConstantsFromVector("vertex",4,mount,3);
                active.parts[k].draw(ctx);
            }
            for (i=0;i<4;i++) ctx.setVertexBufferAt(i,null);
            ctx.setTextureAt(0,null);
            rightTip=projectTip(v,2);
            if (active.record.dual) leftTip=projectTip(v,5);
            muzzle=side<0 && active.record.dual ? leftTip : rightTip;
        }
        /** Project the contact vertex through exactly the same 3x4 part
         * transform and model-view-projection as its GPU draw. */
        public function contactPoint(hand:int):Vector3D {
            if (!active) return null;
            var r:Object=active.record,marks:Array=EdgeMarks.TABLE[r.look || r.id];
            if (!marks || hand>=marks.length) return null;
            var mark:Array=marks[hand];
            var i:int=476+int(mark[0])*12;
            var v:Vector.<Number>=active.v;
            if (i+11>=v.length || Math.abs(v[i])+Math.abs(v[i+1])+Math.abs(v[i+2])<.0001)
                return null;
            var px:Number=mark[1],py:Number=mark[2],pz:Number=mark[3];
            var p:Vector3D=model.transformVector(new Vector3D(
                px*v[i]+py*v[i+1]+pz*v[i+2]+v[i+3],
                px*v[i+4]+py*v[i+5]+pz*v[i+6]+v[i+7],
                px*v[i+8]+py*v[i+9]+pz*v[i+10]+v[i+11]));
            if (p.w<.065) return null;
            p.x=640+640*p.x/p.w;p.y=360-360*p.y/p.w;
            return p;
        }
        private function projectTip(v:Vector.<Number>,offset:int):Vector3D {
            var tip:Vector3D=model.transformVector(new Vector3D(v[offset],v[offset+1],v[offset+2]));
            if (tip.w>.01) {
                tip.x=640+640*tip.x/tip.w;
                tip.y=360-360*tip.y/tip.w;
            }
            return tip;
        }
        public function dispose():void {
            for each (var h:Take in cache) h.dispose();
            for each (var skin:Piece in skins) skin.dispose();
            cache={};skins={};lru=[];active=null;
            shells.dispose();gun.dispose();arm.dispose();finish.dispose();
        }
    }
}

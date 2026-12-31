package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Geometry and timing checks independent of any display driver. */
    public final class PoseChecks extends Sprite {
        private var n:int,errors:int,stocks:int,bayonets:int,edges:int;
        public function PoseChecks() {addEventListener(Event.ENTER_FRAME,run);}
        private function check(ok:Boolean,msg:String):void {
            n++;
            if (!ok) {errors++;trace("FAIL",msg,n);}
        }
        private function near(x:Number,y:Number):Boolean {return Math.abs(x-y)<.00001;}
        private function point(m:Vector.<Number>,k:int,v:Vector.<Number>):Number {
            return m[k]*v[0]+m[k+1]*v[1]+m[k+2]*v[2]+m[k+3];
        }
        private function skin():void {
            var b:ByteArray=new ByteArray();b.endian=Endian.LITTLE_ENDIAN;
            b.writeUnsignedInt(237);
            for (var i:int=0;i<4;i++) {
                b.writeFloat(i);b.writeFloat(i+1);b.writeFloat(i+2);
                for (var j:int=0;j<5;j++) b.writeFloat(0);
                b.writeFloat(0);b.writeFloat(3);b.writeFloat(111);b.writeFloat(111);
                b.writeUnsignedInt(i==0?255:i==1?255<<8:127<<16|128<<24);
            }
            b.position=4;
            var v:Vector.<Number>=GripCenters.read(b,4,true);
            check(b.position==4 && v.length==114,"preserve stream");
            check(near(v[1],1) && near(v[5],3) && near(v[111],2.5),"split influence and high slot");
            var a:Vector.<Number>=Vector.<Number>([1,0,0,0,0,1,0,0,0,0,1,0]);
            var z:Vector.<Number>=Vector.<Number>([0,1,0,.36,-1,0,0,-.47,0,0,1,.21]);
            var c:Vector.<Number>=Vector.<Number>([.33,1.32,-.13]);
            for (i=0;i<=90;i++) {
                var out:Vector.<Number>=a.concat(),q:Number=i/90;
                RigidBlend.mix(out,z,0,q,c);
                for (j=0;j<12;j+=4) {
                    check(near(point(out,j,c),(1-q)*point(a,j,c)+q*point(z,j,c)),"local pivot path");
                    check(near(out[j]*out[j]+out[j+1]*out[j+1]+out[j+2]*out[j+2],1),"no flattening");
                }
            }
        }
        private function magnitude(h:ViewPose):Number {
            return Math.abs(h.x)+Math.abs(h.y)+Math.abs(h.z)+Math.abs(h.rx)+Math.abs(h.ry)+Math.abs(h.rz);
        }
        private function kit(r:Object):void {
            var t:Number=Math.max(.16,r.t[0]),h:ViewPose=new ViewPose();
            var first:ViewPose=new ViewPose();first.x=.002;first.horizontal=.05;
            h.copyPose(first);h.lower(0,t);
            check(near(h.x,.002) && near(h.horizontal,.05) && near(h.vertical,0),"retain last pose "+r.id);
            var span:Number=ViewPose.holster(t);
            h.lower(span,t);
            check(h.vertical<-.85 && span<t*.3 && span<=.097 && span>0,"lower during draw "+r.id);
            h=new ViewPose();h.drawIn(r.t,1);
            check(near(0,magnitude(h)),"settle "+r.id);
            var alt:Boolean=Arsenal.hasBladeOrStock(r.alt);
            if (!alt && r.id.charAt(0)!="C" && r.id!="E004" && r.id!="E007") return;
            if (r.alt=="butt") stocks++;
            else if (r.alt=="bayonet") bayonets++;
            else if (!alt) edges++;
            var key:String=alt?"alt":"power";
            var pointTime:Number=SwingClock.at(r,key),length:Number=SwingClock.lengthOf(r,key);
            var prev:ViewPose=null;
            for (var i:int=0;i<=60;i++) {
                var age:Number=i/60*length;
                h=new ViewPose();h.swing(r,key,Math.min(1,age/pointTime),
                    Math.max(0,(age-pointTime)/(length-pointTime)),true,1);
                if (i==0 || i==60) check(near(0,magnitude(h)),"resting endpoints "+r.id);
                check(magnitude(h)<3.6 && isFinite(magnitude(h)),"physical stroke "+r.id);
                if (prev) {
                    check(Math.abs(prev.ry-h.ry)<.43 && Math.abs(prev.rx-h.rx)<.12 &&
                          Math.abs(prev.z-h.z)<.095,"no discontinuity "+r.id);
                }
                prev=h;
            }
            if (alt) {
                h=new ViewPose();h.swing(r,key,1,0,true,1,0);
                check(near(magnitude(h),0),"reload frame unaffected "+r.id);
                h.swing(r,key,1,0,true,1);
                if (r.alt=="butt") check(h.ry>.63 && h.y>.07,"stock leads "+r.id);
                if (r.alt=="bayonet") check(h.z<-.07 && h.rx>0,"thrust leads "+r.id);
            }
        }
        private function camera(bank:Archive):void {
            var b:ByteArray=new ByteArray();b.endian=Endian.LITTLE_ENDIAN;
            b.writeUTFBytes("DLV1");b.writeUnsignedInt(0);
            b.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            b.position=4;b.writeUnsignedInt(b.length-8);
            var cfg:Settings=new Settings(false),audio:AudioBus=new AudioBus(cfg);
            cfg.vol=0;audio.quiet=true;
            var g:Match=new Match(new Levels(null,b),cfg,bank,audio,new Controls(stage),9251);
            var cam:CameraRig=g.cam,az:Number=cam.aimYaw,el:Number=cam.aimPitch;
            cam.strike(true,-1,true,true);
            var world:Lens=cam.view();
            check(cam.pulse>1 && world.roll<0 && world.fov<65.3 && world.pitch<el,"same frame hit reaction");
            check(cam.aimYaw==az && cam.aimPitch==el,"no effect on next hit");
            cfg.effects=false;world=cam.view();
            check(near(world.roll,0) && near(world.fov,65.3) && world.yaw==az && world.pitch==el,"optional camera effects");
            cam.phase=1;cam.lift=-.07;cam.strafe=.7;cam.fire(.6,2,1,true);
            cam.reset(-.6);cam.advance(1/60);
            check(near(cam.aimYaw,-.6) && near(cam.aimPitch,-.068) && !cam.pulse &&
                  !cam.phase && !cam.lift && !cam.strafe && !cam.swayY,"spawn without residual motion");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            skin();
            var bank:Archive=new Archive();bank.items=MotionKit.items();
            for (var id:String in bank.items) kit(bank.items[id]);
            check(stocks==5 && bayonets==15 && edges==42,"full selection");
            camera(bank);
            trace("POSE",stocks,"stocks",bayonets,"bayonets",edges,"blades",n,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

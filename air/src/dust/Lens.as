package dust {
    import flash.geom.Matrix3D;
    import flash.geom.Vector3D;

    /** Shared right-handed, -Z forward convention. Stage3D depth is 0..w. */
    public final class Lens {
        public function Lens() {}
        public static const DEG:Number=57.29577951308232;
        private var raw:Vector.<Number>=new Vector.<Number>(16,true);
        public var projection:Matrix3D=new Matrix3D(),vp:Matrix3D=new Matrix3D();
        public var eye:Vector3D=new Vector3D(),forward:Vector3D=new Vector3D();
        public var x:Number=0,y:Number=0,z:Number=0;
        public var yaw:Number=0,pitch:Number=0,roll:Number=0;
        public var fov:Number=65,aspect:Number=16/9;

        public function perspective(vertical:Number,near:Number=.055,far:Number=350):void {
            fov=vertical;
            var q:Number=1/Math.tan(vertical/(DEG*2));
            raw[0]=q/aspect;raw[5]=q;raw[10]=far/(near-far);
            raw[11]=-1;raw[14]=near*raw[10];
            projection.copyRawDataFrom(raw);
        }
        public function place(x0:Number,y0:Number,z0:Number,az:Number,el:Number,tilt:Number):void {
            yaw=az;pitch=el;roll=tilt;
            eye.setTo(x0,y0,z0);
            forward.setTo(-Math.sin(az)*Math.cos(el),Math.sin(el),-Math.cos(az)*Math.cos(el));
            vp.identity();
            vp.appendTranslation(-x0,-y0,-z0);
            vp.appendRotation(-az*DEG,Vector3D.Y_AXIS);
            vp.appendRotation(-el*DEG,Vector3D.X_AXIS);
            if (tilt!=0) vp.appendRotation(-tilt*DEG,Vector3D.Z_AXIS);
            vp.append(projection);
        }
        public function screen(wx:Number,wy:Number,wz:Number):Boolean {
            var p:Vector3D=vp.transformVector(new Vector3D(wx,wy,wz));
            if (p.w<.04) return false;
            x=640+640*p.x/p.w;y=360-360*p.y/p.w;z=p.w;
            return x>=-70 && x<=1350 && y>=-70 && y<=790;
        }
    }
}

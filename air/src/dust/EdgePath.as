package dust {
    import flash.geom.Vector3D;
    /** A short run of visible weapon-tip samples. Sampling a trace is
     * cosmetic and can never create a contact or a damage event. */
    public final class EdgePath {
        public static const SIZE:int=16;
        public var points:Vector.<Vector3D>=new Vector.<Vector3D>(SIZE,true);
        public var base:Vector3D=new Vector3D();
        public var count:int=0,index:int=0;
        public var stamp:Number=-10,intensity:Number=0,extension:Number=0;
        public var mode:String="",code:String="";
        public var red:Number,green:Number,blue:Number;
        private var life:int=-1,progress:Number=-1;
        public function EdgePath() {
            for (var i:int=0;i<SIZE;i++) points[i]=new Vector3D();
        }
        public function clear():void {count=0;stamp=-10;intensity=0;}
        public static function method(item:Object):String {
            if (item.dead || !item.attack || item.contact<=0 || item.contact>=1) return "";
            if (item.blade) return "knife";
            return Arsenal.hasBladeOrStock(item.method) ? item.method : "";
        }
        public function sample(time:Number,it:Object,g:Object,v:Vector.<Number>):void {
            var kind:String=method(it);
            if (!kind) {clear();return;}
            var dt:Number=time-stamp,phase:Number=it.attack;
            var reset:Boolean=life!=int(it.life) || kind!=mode || it.code!=code ||
                phase<progress-.002 || dt>.08334 || dt<0;
            if (reset) count=0;
            else if (dt==0) return;
            life=it.life;progress=phase;mode=kind;code=it.code;stamp=time;
            var at:Number=it.contact;
            var rel:Number=(phase-at)/(phase<at ? at : 1-at);
            // A stock has only a short steel glint. The two powered edges
            // extend from the handguard just before the cutting motion.
            var stock:Boolean=kind=="butt",saber:Boolean=kind=="saber";
            var dagger:Boolean=kind=="fang" || code=="B006";
            var sharp:Boolean=kind=="knife" || saber;
            intensity=CameraRig.smooth(sharp?-.66:-.49,-.034,rel)*
                (1-CameraRig.smooth(.038,sharp?.48:.37,rel));
            if (intensity<=0) {count=0;return;}
            extension=saber?.54:dagger?.37:0;
            var x:Number=stock ? g.hx : g.ex;
            var y:Number=stock ? g.hy : g.ey;
            var z:Number=stock ? g.hz : g.ez;
            Wrist.project(v,x,y,z,base);
            red=saber?.42:kind=="fang"?.49:stock?.71:1;
            green=saber?.82:kind=="fang"?1:stock?.88:kind=="knife"?.9:.63;
            blue=saber || stock?1:kind=="fang"?.72:kind=="knife"?.71:.24;
            var prev:Vector3D=points[index];
            index=(index+1)%SIZE;
            var next:Vector3D=points[index];
            Wrist.project(v,x+extension*CameraRig.smooth(0,.55,intensity),y,z,next);
            next.w=time;
            // Frame gaps, reincarnation, abrupt weapon switches and camera
            // resets must never be connected by a long flash across a room.
            if (count && Vector3D.distance(next,prev)>.28+dt*26) count=0;
            if (count<SIZE) count++;
        }
    }
}

package dust {
    import flash.geom.Vector3D;

    /** Screen-space light sampled from a concrete model vertex. Energy
     * decays in time, not in frames. A stopped blade leaves only a glint. */
    public final class BladeRibbon {
        private static const SIZE:int=18;
        private var path:Vector.<Vector3D>=new Vector.<Vector3D>(SIZE,true);
        private var key:String="",start:Number=0,when:Number=-100;
        private var cursor:int=0;
        public var count:int=0;
        public function BladeRibbon() {
            for (var i:int=0;i<SIZE;i++) path[i]=new Vector3D();
        }
        public function clear():void {count=0;when=-100;}
        public function record(p:Vector3D,id:String,time:Number,age:Number):void {
            if (!p || !isFinite(p.x) || !isFinite(p.y) || p.x< -290 || p.x>1570 || p.y< -220 || p.y>940) {
                clear();return;
            }
            var old:Vector3D=path[cursor];
            var dt:Number=time-when;
            if (dt<0 || dt>.081 || key!=id || age<start ||
                Math.abs(old.x-p.x)>610 || Math.abs(old.y-p.y)>470) count=0;
            else if (dt<=.000001) return;
            start=age;key=id;when=time;
            cursor=(cursor+1)%SIZE;
            var v:Vector3D=path[cursor];
            v.setTo(p.x,p.y,time);count=Math.min(SIZE,count+1);
        }
        public function paint(ink:Ink,colour:uint,scale:Number,seconds:Number,width:Number,
                              glint:Boolean):void {
            if (!count || scale<=0) return;
            var front:Vector3D=path[cursor],a:Vector3D=front;
            for (var i:int=1;i<count;i++) {
                var b:Vector3D=path[(cursor-i+SIZE)%SIZE];
                var f:Number=1-(when-b.z)/seconds;
                if (f<=0) break;
                var dx:Number=b.x-a.x,dy:Number=b.y-a.y;
                var dist:Number=Math.sqrt(dx*dx+dy*dy);
                if (dist>1.6) {
                    var gain:Number=Math.min(1,dist/Math.max(1,(a.z-b.z)*840))*f*scale;
                    var nx:Number=dy/dist,ny:Number=-dx/dist;
                    var head:Number=width*(1-(when-a.z)/seconds),tail:Number=width*f;
                    ink.poly([a.x-nx*head,a.y-ny*head,a.x+nx*head,a.y+ny*head,
                        b.x+nx*tail,b.y+ny*tail,b.x-nx*tail,b.y-ny*tail],colour,gain*.18);
                    ink.line(a.x,a.y,b.x,b.y,colour,1+head*.55,gain*.5);
                    ink.line(a.x,a.y,b.x,b.y,0xfff8dc,.84+f,gain*.85);
                }
                a=b;
            }
            if (glint) {
                ink.disk(front.x,front.y,7,colour,.19*scale);
                ink.disk(front.x,front.y,2.2,0xfffada,.93*scale);
                ink.line(front.x-9,front.y+2,front.x+9,front.y-2,colour,1.8,scale*.75);
            }
        }
    }
}

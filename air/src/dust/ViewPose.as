package dust {
    /** A rigid motion of both arms, the weapon and every attachment. All
     * lengths are in metres. The player camera and hit rays never sample it. */
    public class ViewPose {
        public var x:Number=0,y:Number=0,z:Number=0;
        public var rx:Number=0,ry:Number=0,rz:Number=0;
        public var flash:Number=0,aim:Number=0,side:int=1,scale:Number=1;
        public var horizontal:Number=0,vertical:Number=0,elbows:Number=0;

        public function ViewPose() {}
        public function copyPose(p:ViewPose):void {
            x=p.x;y=p.y;z=p.z;rx=p.rx;ry=p.ry;rz=p.rz;
            flash=p.flash;aim=p.aim;scale=p.scale;side=p.side;
            horizontal=p.horizontal;vertical=p.vertical;elbows=p.elbows;
        }
        public static function holster(duration:Number):Number {
            return Math.min(.097,duration*.27);
        }
        public function lower(age:Number,duration:Number):void {
            var u:Number=CameraRig.smooth(0,holster(duration),age);
            flash=0;
            x+=.033*u;y-=.052*u;z-=.033*u;
            rx-=.213*u;rz-=.22*u;
            horizontal+=.061*u;vertical-=.89*u;
        }
        public function drawIn(t:Array,q:Number):void {
            var weight:Number=1-CameraRig.smooth(0,.67,q);
            var lock:Number=Math.sin(Math.PI*CameraRig.smooth(.46,1,q));
            x+=.016*weight;y+=-.034*weight+.006*lock;z-=.016*lock;
            rx+=-.16*weight+.032*lock;ry+=.048*weight;
            rz+=Number(t[1])/Lens.DEG*(weight-.27*lock);
        }
        public static function drive(pull:Number,follow:Number):Number {
            return CameraRig.smooth(.52,1,pull)*(1-CameraRig.smooth(0,.64,follow));
        }
        /** The rear pad and front point travel in opposite arcs. The two
         * straight-handed stocks start with the rear pad behind the eye.
         * Roll and translate the whole rig so the striking end leads. */
        public function swing(r:Object,clip:String,pull:Number,follow:Number,strong:Boolean,
                              hand:int,weight:Number=1):void {
            var wind:Number=weight*CameraRig.impulse(pull,1,.55);
            var contact:Number=weight*drive(pull,follow);
            var close:Number=weight*CameraRig.impulse(follow,.92,.42);
            if (clip=="alt" && r.alt=="butt") {
                elbows=CameraRig.smooth(0,.76,contact);
                var id:String=r.id;
                var rotating:Boolean=id=="A077" || id=="A108";
                rx+=.205*wind+.091*close;
                ry+=-.197*wind+.104*close;
                rz+=.15*wind-.109*close;
                x+=.029*wind;y+=.007*wind-.019*close;z+=.011*wind;
                if (rotating) {
                    rx+=.06*contact;ry+=(id=="A077"?1.986:1.83)*contact;
                    rz+=.37*contact;
                    x-=.036*contact;y+=(id=="A077"?.210:.221)*contact;
                    z-=(id=="A077"?.347:.369)*contact;
                } else {
                    rx+=.194*contact;ry+=(id=="A128"?.735:.692)*contact;
                    rz+=.37*contact;
                    x-=(id=="A100"?.183:.170)*contact;
                    y+=(id=="A128"?.082:.098)*contact;z-=.042*contact;
                }
            } else if (clip=="alt" && r.alt=="bayonet") {
                var pistol:Boolean=r.id=="B006";
                var longWind:Boolean=r.id=="A113" || r.id=="A064";
                var low:Boolean=r.id=="A113" || r.id=="A097";
                // Keep the front hand low until the forward thrust. Let the
                // shoulder recoil after contact instead of through the target.
                rx+=(longWind?.177:.056)*wind+(low?.157:.105)*contact-.041*close;
                ry+=-.064*wind+(r.id=="A097"?.128:pistol?.113:.105)*contact-.034*close;
                rz+=-.086*wind+.039*close;
                x+=.013*wind-.017*contact+.012*close;
                y+=.018*contact-.011*wind-.013*close;
                z+=.032*wind-(pistol?.074:.098)*contact+.029*close;
            } else if (clip=="alt") {
                rx+=.073*wind-.031*contact;
                ry+=.08*contact-.051*wind;
                x-=.017*contact;z+=.033*wind-.055*contact;
                rz+=.09*(wind-close);
            } else {
                var cut:Number=strong?1:.61;
                rz+=(-.117*wind+.11*close)*hand*cut;
                rx+=.047*(wind-close)*cut;
                y+=.006*wind*cut-.016*close*cut;
                x+=.014*hand*(wind-close)*cut;
                z+=.001*Number(r.t[2])*cut*(wind-1.3*close);
                if (strong) edge(r,contact);
            }
        }
        private function edge(r:Object,amount:Number):void {
            var form:String=r.form,id:String=r.id;
            var style:String=r.stats.style;
            if (id=="C032" || id=="C021") return;
            var chop:Boolean=style=="chop" || style=="wide" || id=="C002";
            // Turn about the hand, not the viewer's eye. The cutting edge
            // crosses the sights while the wrist stays below and to the right.
            if (chop) {
                var compact:Boolean=form=="hatchet" || form=="brick" || id=="C002";
                ry+=(compact?.59:.438)*amount;
                rz+=(compact?.22:.105)*amount;
                x+=(compact?.472:.385)*amount;
                z+=(compact?.023:.044)*amount;
                if (form=="scythe") {rx+=.059*amount;y+=.009*amount;}
                if (compact) {
                    rx+=(form=="brick"?.071:.045)*amount;
                    y+=.034*amount;
                }
            } else if (style=="point" && form!="knuckle") {
                ry+=.25*amount;x+=.191*amount;rz+=.065*amount;
                z+=.021*amount;y-=.021*amount;
            } else if (style=="pair" && (form=="fang" || form=="sickle" || form=="tonfa" || form=="antler")) {
                y-=.047*amount;z-=.056*amount;
                rx-=.077*amount;rz+=.095*amount;
            } else if (style!="pair") return;
            elbows=CameraRig.smooth(0,.91,amount);
        }
    }
}

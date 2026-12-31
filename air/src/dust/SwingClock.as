package dust {
    /** Simulation, hand camera and the equipment viewer use the same contact
     * frame. A paired take contains two separate light cuts. Never traverse
     * the other hand's strike on a single trigger press. */
    public final class SwingClock {
        public static function at(r:Object,clip:String,linked:Boolean=false):Number {
            if (clip=="alt") return Number(r.mount[0]);
            var sec:Number=clip=="power" ? Number(r.stats.wind) :
                Math.max(.061,Math.min(.112,Number(r.stats.period)*.234375));
            return linked ? sec*1.22 : sec;
        }
        public static function lengthOf(r:Object,clip:String,linked:Boolean=false):Number {
            if (clip=="alt") return Number(r.mount[1]);
            var sec:Number=clip=="power" ? Math.max(.52,Number(r.stats.wind)*2.7) :
                Math.max(.245,Math.min(.66,Number(r.stats.period)));
            return linked ? sec*1.22 : sec;
        }
        public static function paired(r:Object,clip:String,linked:Boolean):Boolean {
            return clip=="slash" && !linked && r.stats.style=="pair" && r.cut[2]>r.cut[0];
        }
        public static function fraction(r:Object,clip:String,age:Number,contact:Number,duration:Number,
                                        left:Boolean=false,linked:Boolean=false):Number {
            var peak:Number=clip=="alt"?r.point:r.cut[(left?2:0)+(clip=="power"?1:0)];
            if (linked) peak=clip=="power"?.515625:.3269231;
            var lo:Number=0,hi:Number=1;
            if (paired(r,clip,linked)) {
                var join:Number=(Number(r.cut[0])+Number(r.cut[2]))*.5;
                if (left) lo=join;else hi=join;
            }
            if (age<=contact) {
                var pull:Number=Math.max(0,age/contact);
                var curvature:Number=clip=="alt"?r.curve[0]:clip=="power"?.52:.32;
                return lo+(peak-lo)*pull*(1-curvature+curvature*pull*pull);
            }
            var follow:Number=Math.min(1,(age-contact)/(duration-contact));
            var settle:Number=clip=="alt"?r.curve[1]:.24;
            return peak+(hi-peak)*(follow+settle*follow*(1-follow));
        }
        public static function guard(left:Boolean,age:Number,contact:Number,duration:Number):Number {
            if (left) return 1-CameraRig.smooth(0,contact*.90,age);
            return CameraRig.smooth(contact+.11*(duration-contact),duration,age);
        }
        public static function linkPhase(phase:Number):Number {
            return (phase<.46 ? 14*phase/.46 : 14+17*(phase-.46)/.54)/53;
        }
    }
}

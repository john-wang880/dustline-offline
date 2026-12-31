package dust {
    /** Local handling only. The chamber, pose and case use the same
     * shot-relative seconds. Fire intervals remain owned by Arsenal. */
    public final class CycleClock {
        public static function manual(r:Object):Boolean {
            var effect:String=r.stats.effect;
            return effect=="pump" || effect=="lever" || effect=="bolt" && r.stats.period>.77;
        }
        public static function span(r:Object):Number {
            return Math.min(.91,Math.max(.1,Number(r.stats.period)));
        }
        public static function port(r:Object):Number {
            // In the M3 take the sliding fore-end reaches its rear stop
            // exactly 15 frames into a 30-frame cycle.
            return span(r)*(r.stats.effect=="pump"?.50:r.stats.effect=="lever"?.435:.42);
        }
        public static function sample(r:Object,age:Number):Number {
            var mark:Array=r.shots,range:Array=r.clips[mark[0]];
            var table:Array=mark[2],start:int=range[0]+table[0];
            var end:int=table.length>1 ? range[0]+table[1]-1 : range[1];
            // A rapid lever-action variant has a short period but still
            // needs the full recoil, extraction and return, once only.
            return start+(end-start)*CameraRig.smooth(0,span(r),age);
        }
        public static function sound(r:Object,a:AudioBus,before:Number,now:Number):void {
            if (now<=before || before>.78 || !manual(r)) return;
            var t:Number=port(r),bolt:Boolean=r.stats.effect=="bolt";
            var start:Number=t-(bolt?.10:.082);
            if (before<start && now>=start)
                a.play(bolt?"unlatch":"pump",bolt?.59:.56,.14,.1,0,"cycle_open");
            var lock:Number=span(r)*(bolt?.726:.697);
            if (before<lock && now>=lock)
                a.play(bolt?"bolt_close":"clink",bolt?.57:.40,.13,.1,0,"cycle_shut");
        }
        public static function move(p:ViewPose,r:Object,age:Number):void {
            var t:Number=age/span(r),mid:Number=port(r)/span(r);
            var cock:Number=CameraRig.smooth(.139,mid,t)*(1-CameraRig.smooth(mid,.75,t));
            var seat:Number=CameraRig.impulse(t-.54,.398,.222);
            var weight:Number=1-p.aim*.85;
            cock*=weight;seat*=weight;
            var lever:Boolean=r.stats.effect=="lever",bolt:Boolean=r.stats.effect=="bolt";
            p.z+=cock*(lever?.031:bolt?.018:.024)-.011*seat;
            p.y-=(lever?.024:.01)*cock-.004*seat;
            p.rz+=(lever?-.242:bolt?.141:.088)*cock-.021*seat;
            p.rx+=(lever?.119:bolt?-.044:.051)*cock-.029*seat;
            p.ry+=.018*cock-.011*seat;
        }
    }
}

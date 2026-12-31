package dust {
    /**
     * A hunter can see a sword, its facing, and the start of a swing.
     * It cannot read the owner's key state, selected victim or hit frame.
     * One short lateral approach is followed by a committed closing run.
     */
    public final class SwordDodge {
        public function SwordDodge() {}
        private var who:Fighter,life:uint;
        private var start:Number=-1,until:Number=0,swing:Number=-1,last:Number=-1;
        public var side:Number=0,turn:Number=0;
        public function reset():void {
            who=null;last=start=swing=-1;side=until=turn=0;
        }
        public function observe(now:Number,id:int,hero:Fighter,d:Number,facing:Number,raised:Boolean):void {
            side=0;
            if (!hero || !hero.hero || !hero.active || hero.infected) {reset();return;}
            if (who!=hero || life!=hero.incarnation || now-last>.18 || now<last) {
                reset();who=hero;life=hero.incarnation;
            }
            last=now;
            if (!raised) swing=-1;
            else if (swing<0) swing=now;
            if (now<until) return;
            // Once inside the blade's reach a sideways step just exposes
            // the shoulder. Commit to closing instead of circling back
            // each time the defender takes a step away. A facing change
            // alone must not reveal their next swing.
            if (d<=3.46) {
                until=now+.52;start=-1;
                return;
            }
            if (d>5.85 || facing<.57) {
                start=-1;
                return;
            }
            // Stagger by individual. A visibly busy swordsman is an opening,
            // as is a defender who holds the blade too long without striking.
            if (start<0) start=now;
            if (now-start>.49+.06*(id%4) || swing>=0 && now-swing>.19+.015*(id%4)) {
                until=now+.85;start=-1;
                return;
            }
            side=(id+hero.id)%2==0 ? 1 : -1;
            turn=Math.max(-1.32,Math.min(.87,(d-4.08)*.97));
        }
    }
}

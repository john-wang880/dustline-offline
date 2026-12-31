package dust {
    /** A pair shares reserve ammunition, not a trigger, magazine or clock.
     * The pack ledger retains this instance until the next round. */
    public final class DualFeed {
        public var left:int, right:int;
        public var leftReady:Number=-1,rightReady:Number=-1;
        private var leftInput:Number=-1,rightInput:Number=-1;
        public function DualFeed(rounds:int) {sync(rounds);}
        public function sync(rounds:int):void {
            if (left+right==rounds) return;
            left=(rounds+1)>>1;right=rounds>>1;
        }
        public function clear():void {leftInput=rightInput=-1;}
        public function press(c:Controls,until:Number):void {
            if (c.taps[1]) leftInput=until;
            if (c.taps[2]) rightInput=until;
        }
        public function load(n:int):void {
            // A partial refill goes into the less full magazine first.
            if (left<right) {
                var a:int=Math.min(n,right-left);left+=a;n-=a;
            } else if (right<left) {
                var b:int=Math.min(n,left-right);right+=b;n-=b;
            }
            left+=(n+1)>>1;right+=n>>1;
        }
        private static function next(previous:Number,now:Number,span:Number):Number {
            return (now-previous>.016667 ? now : previous)+span;
        }
        public function pull(m:Match,infinite:Boolean,span:Number,blockRight:Boolean):int {
            var c:Controls=m.controls,t:Number=m.clock;
            var p:Boolean=c.held[1] || leftInput>=t;
            var q:Boolean=!blockRight && (c.held[2] || rightInput>=t);
            var mask:int=0;
            if (!infinite && p && left==0) {
                if (leftInput>=t && right>0) m.hint("左弹匣已空    右键开火或按 R 换弹",1.05);
                leftInput=-1;p=false;
            }
            if (!infinite && q && right==0) {
                if (rightInput>=t && left>0) m.hint("右弹匣已空    左键开火或按 R 换弹",1.05);
                rightInput=-1;q=false;
            }
            if (p && leftReady<=t+.000001) {
                leftReady=next(leftReady,t,span);leftInput=-1;
                if (!infinite) left--;
                mask|=1;
            }
            if (q && rightReady<=t+.000001) {
                rightReady=next(rightReady,t,span);rightInput=-1;
                if (!infinite) right--;
                mask|=2;
            }
            return mask;
        }
    }
}

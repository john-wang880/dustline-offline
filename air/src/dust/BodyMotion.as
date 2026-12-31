package dust {
    /** Pure presentation. Never steers a Motor and never changes hit tests. */
    public final class BodyMotion {
        private var facing:Number=0;
        public var bank:Number=0;
        public function BodyMotion() {}
        public function turn(target:Number,dt:Number,mutant:Boolean,wind:Number,reset:Boolean):Number {
            if (reset) {facing=target;bank=0;return facing;}
            if (dt<=0) return facing;
            var gap:Number=Math.atan2(Math.sin(target-facing),Math.cos(target-facing));
            // A snap to the opposite side of +/- pi is a short turn. When a
            // swing starts, the torso must finish turning by its contact.
            var limit:Number=mutant ? 8.65 : 7.5;
            if (wind>0) limit=Math.max(limit,Math.abs(gap)/Math.max(dt,wind));
            var step:Number=Math.max(-dt*limit,Math.min(dt*limit,gap));
            facing+=step;
            var tilt:Number=Math.max(-1,Math.min(1,step/(6*dt)));
            bank+=(tilt-bank)*(1-Math.exp(-dt*12));
            return facing;
        }
        public static function runMix(pace:Number,kind:int):Number {
            var local:Number=pace/(kind==1?1.19:1);
            var v:Number=Math.max(0,Math.min(1,(local-1.32)/(kind<2 ? 3.12 : 2.53)));
            return v*v*(3-2*v);
        }
        public static function stride(mix:Number,kind:int):Number {
            if (kind<2) return (1.143+mix*(3.36-1.143))*(kind==1?1.19:1);
            return 1.055+mix*(1.94-1.055);
        }
    }
}

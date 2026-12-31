package dust {
    /** Estimate only whether a still-visible opponent will be outside reach
     * on the contact tick. No information from future ticks or other bots.
     * The score is the log odds, so a comparison requires no exponential. */
    public final class ClawLead {
        public static const DEFER:Number=-.200671; // p(outside) >= .45
        public static function score(p:Motor,q:Motor,heavy:Boolean,slow:Boolean,rushing:Boolean):Number {
            var x:Number=q.x-p.x,z:Number=q.z-p.z,h:Number=q.y-p.y;
            var gap:Number=Math.max(.001,Math.sqrt(x*x+z*z));
            var t:Number=heavy?13/60:10/60,reach:Number=heavy?2.10:1.82;
            x/=gap;z/=gap;
            var tf:Number=(q.vx*x+q.vz*z)*t,ts:Number=(q.vz*x-q.vx*z)*t;
            var vf:Number=(p.vx*x+p.vz*z)*t,vs:Number=(p.vz*x-p.vx*z)*t;
            var ag:Number=p.grounded?1:0,bg:Number=q.grounded?1:0;
            var dh:Number=h+(q.vy-p.vy)*t+(bg-ag)*.37;
            var along:Number=gap+tf-.68*vf,across:Number=ts-.67*vs;
            var d0:Number=Math.sqrt(gap*gap+h*h);
            var d1:Number=Math.sqrt(along*along+across*across+dh*dh);
            return ReachFit.base + ReachFit.initial*(d0-reach) + ReachFit.projected*(d1-reach)
                + ReachFit.escape*tf + ReachFit.pursuit*vf + ReachFit.crossing*Math.abs(vs)
                + ReachFit.jump*Math.abs(p.vy)*t + ReachFit.ground*ag + ReachFit.floor*bg
                + (slow ? ReachFit.slowed : 0) + (rushing ? ReachFit.ability : 0)
                + ReachFit.rise*Math.abs(h) + ReachFit.stride*tf*bg
                + ReachFit.running*Math.max(0,tf) + ReachFit.across*Math.abs(vs-ts)
                + ReachFit.predictedRise*Math.abs(dh) + ReachFit.difference*Math.abs(tf-vf);
        }
    }
}

package {
    import dust.*;
    /** Opt-in, test movie only. Export observations in a local, target-facing
     * frame. The evaluation labels are kept separate from decision inputs. */
    public final class ClawSamples {
        private var game:Match,slots:Array=[];
        public function ClawSamples(m:Match) {game=m;}
        private function begin(a:Fighter,b:Fighter,tick:int):Object {
            var p:Motor=a.body,q:Motor=b.body;
            var x:Number=q.x-p.x,z:Number=q.z-p.z;
            var gap:Number=Math.max(.001,Math.sqrt(x*x+z*z));
            x/=gap;z/=gap;
            var info:Array=[gap,q.y-p.y,a.wind,
                q.vx*x+q.vz*z,q.vz*x-q.vx*z,q.vy,
                p.vx*x+p.vz*z,p.vz*x-p.vx*z,p.vy,
                int(p.grounded),int(q.grounded),int(a.slow>0),int(a.skill>0),
                int(a.alpha),int(b.hero),int(q.climbing),int(p.climbing),
                int(b==game.me?game.arms.action=="reload":b.reload>0),
                int(b==game.me?game.arms.knife:b.melee),int(a.guarded)];
            return {actor:a,enemy:b,dx:x,dz:z,first:tick,n:a.incarnation,rival:b.incarnation,
                    damage:a.roundDamage,serum:game.serum,features:info};
        }
        private function complete(s:Object,tick:int):void {
            var a:Fighter=s.actor,b:Fighter=s.enemy,p:Motor=a.body,q:Motor=b.body;
            var hit:Boolean=a.roundDamage>s.damage || b==game.me && game.serum<s.serum;
            var cancelled:Boolean=!hit && (!a.active || a.incarnation!=s.n || !b.active || b.incarnation!=s.rival);
            var x:Number=q.x-p.x,z:Number=q.z-p.z;
            var dot:Number=Math.cos(Math.atan2(-x,-z)-a.attackYaw);
            var values:Array=s.features;
            values.push(tick-s.first,int(hit),int(cancelled),x*s.dx+z*s.dz,z*s.dx-x*s.dz,
                q.y-p.y,dot,int(game.canSee(p,q)),int(b==game.me),int(a.active));
            for (var i:int=0;i<values.length;i++) values[i]=Math.round(values[i]*10000)*.0001;
            trace("SWIPE",game.map.id,game.roundNo,tick,values.join(","));
        }
        public function step(tick:int):void {
            if (!game.started) return;
            for each (var a:Fighter in game.units) {
                if (a==game.me) continue;
                var s:Object=slots[a.id];
                if (s && (a.locked!=s.enemy || !a.infected || !a.active || a.incarnation!=s.n)) {
                    complete(s,tick);slots[a.id]=null;
                }
                if (a.infected && a.locked && a.attack==a.span && a.method=="claw") {
                    slots[a.id]=begin(a,a.locked,tick);
                }
            }
        }
    }
}

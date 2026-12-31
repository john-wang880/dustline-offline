package dust {
    /** Ultimate mother's paired discharge. Both origins are traced before
     * either contact changes a faction. Timers belong to the fighter, so
     * switching back to claws cannot refresh ammunition or bypass recovery. */
    public final class TwinPulse {
        public static const CAPACITY:int=20, HERO_DAMAGE:int=500;
        public static const REACH:Number=36, WIND:Number=.46, TELL:Number=.72;
        public var cells:int=CAPACITY;
        public var cool:Number=0,charge:Number=0,cycle:Number=0;
        public var aimX:Number,aimY:Number,aimZ:Number;
        private var refill:Number=0;
        public function TwinPulse() {}
        public function reset():void {
            cells=CAPACITY;cool=refill=0;cancel();
        }
        public function refillAll():void {cells=CAPACITY;refill=0;}
        public function cancel():void {charge=cycle=0;}
        public function get progress():Number {return cycle>0 ? 1-charge/cycle : 0;}
        public function tick(dt:Number):void {
            if (cool>0) cool=Fighter.afterTick(cool,dt);
            if (cells>=CAPACITY) return;
            refill+=dt;
            if (refill>=.999999) {
                cells=Math.min(CAPACITY,cells+1);
                refill=cells==CAPACITY ? 0 : Math.max(0,refill-1);
            }
        }
        public function player(m:Match,dt:Number,trigger:Boolean,held:Boolean):Boolean {
            var u:Fighter=m.me;
            if (!u.active || !u.alpha || !u.ascended || !m.arms.beam) {cancel();return false;}
            if (charge<=0) {
                if (!trigger || cool>0 || cells<=0) return false;
                cycle=charge=WIND;
                m.audio.play("prime",.61);
            }
            charge=Fighter.afterTick(charge,dt);
            if (charge>0) return false;
            cycle=0;cool=held?1/12:1.2;
            var h:Number=m.cam.aimYaw,p:Number=m.cam.aimPitch;
            fire(m,u,-Math.sin(h)*Math.cos(p),Math.sin(p),-Math.cos(h)*Math.cos(p));
            return true;
        }
        public function prepare(m:Match,u:Fighter,target:Fighter):Boolean {
            if (u==m.me || !u.active || !u.alpha || !u.ascended || u.attack>0 || u.locked ||
                u.lifeAge<2+u.id*.16 || cool>0 || cells<=0 || charge>0 ||
                !target || !target.active || target.infected || target.protect>0 || target.vanish>0) return false;
            var b:Motor=u.body,t:Motor=target.body;
            var d:Number=Match.distance(b,t);
            if (d<6 || d>18 || !m.canSee(b,t)) return false;
            // Capture the position once. Do not steer after the warning.
            aimX=t.x;aimY=t.chestY;aimZ=t.z;
            cycle=charge=TELL;cool=4.5+u.id*.19;
            u.yaw=Math.atan2(b.x-aimX,b.z-aimZ);
            if (target==m.me) m.audio.play("prime",.5);
            else m.spatial(u,"prime",.31,.1);
            return true;
        }
        public function bot(m:Match,u:Fighter,dt:Number):void {
            if (!u.active || !u.alpha || !u.ascended || u.stunned>0 || charge<=0) {cancel();return;}
            var b:Motor=u.body;
            b.step(dt,0,0,0,false);
            var x:Number=aimX-b.x,y:Number=aimY-b.eyeY+.083,z:Number=aimZ-b.z;
            var d:Number=Math.sqrt(x*x+y*y+z*z);
            u.yaw=Math.atan2(-x,-z);
            charge=Fighter.afterTick(charge,dt);
            if (charge>0) return;
            cycle=0;
            if (d>1) fire(m,u,x/d,y/d,z/d);
        }
        private function fire(m:Match,u:Fighter,dx:Number,dy:Number,dz:Number):void {
            if (cells<=0) return;
            if (u!=m.me || !m.console.ammo) cells--;
            refill=0;
            var left:Fighter=traceArm(m,u,dx,dy,dz,-1);
            var right:Fighter=traceArm(m,u,dx,dy,dz,1);
            if (left) m.pulseHit(u,left);
            if (right && right!=left) m.pulseHit(u,right);
            if (u==m.me) m.audio.play("pulse",.75);
            else m.spatial(u,"pulse",.57,.08);
        }
        private static function traceArm(m:Match,u:Fighter,dx:Number,dy:Number,dz:Number,side:int):Fighter {
            var p:Motor=u.body,d:Number=Math.sqrt(dx*dx+dz*dz);
            var sx:Number=side*.182*(d>.001 ? -dz/d : 1);
            var sz:Number=side*.182*(d>.001 ? dx/d : 0);
            var x:Number=p.x+sx,y:Number=p.eyeY-.083,z:Number=p.z+sz;
            var hand:Number=Math.sqrt(.182*.182+.083*.083);
            if (m.world.raycast(p.x,p.eyeY,p.z,sx,-.083,sz,hand)<hand-.0001) return null;
            var best:Number=m.world.raycast(x,y,z,dx,dy,dz,REACH);
            var victim:Fighter=null;
            for each (var f:Fighter in m.units) {
                if (f.infected || !f.active) continue;
                var q:Motor=f.body;
                var t:Number=enter(x-q.x,y-q.y,z-q.z,dx,dy,dz,q.height);
                if (t>=0 && t<best) {best=t;victim=f;}
            }
            m.bursts.push({x:x+dx*best,y:y+dy*best,z:z+dz*best,time:m.clock,type:"beam",
                           sx:x,sy:y,sz:z,caster:u.id,side:side});
            return victim;
        }
        // Intersect a finite upright torso and a head sphere. Return the
        // actual entry distance, including a grazing shot near a low wall.
        private static function enter(x:Number,y:Number,z:Number,dx:Number,dy:Number,dz:Number,h:Number):Number {
            var flat:Number=dx*dx+dz*dz;
            var side:Number=x*dx+z*dz;
            var r2:Number=x*x+z*z;
            var det:Number=side*side-flat*(r2-.345*.345);
            var hit:Number=REACH+1;
            if (det>=0 && (flat>.000001 || r2<=.345*.345)) {
                var a:Number=0,b:Number=REACH;
                if (flat>.000001) {
                    a=Math.max(0,(-side-Math.sqrt(det))/flat);
                    b=Math.min(b,(-side+Math.sqrt(det))/flat);
                }
                if (Math.abs(dy)>.000001) {
                    var feet:Number=(.01-y)/dy,neck:Number=(h-.255-y)/dy;
                    a=Math.max(a,Math.min(feet,neck));b=Math.min(b,Math.max(feet,neck));
                } else if (y<.01 || y>h-.255) b=-1;
                if (a<=b) hit=a;
            }
            y-=h-.19;
            side+=y*dy;
            det=side*side-r2-y*y+.31*.31;
            if (det>=0 && -side+Math.sqrt(det)>=0)
                hit=Math.min(hit,Math.max(0,-side-Math.sqrt(det)));
            return hit;
        }
    }
}

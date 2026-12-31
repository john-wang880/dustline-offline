package dust {
    /** Solo drills use normal motor, strike, attack AI and parry tests. Only
     * an incoming infection is exchanged for feedback so practice can loop. */
    public final class Sparring {
        private var m:Match,brain:Tactics;
        private var u:Fighter;
        private var origin:Array,base:Number,lateral:Number;
        private var direction:int=1,wait:Number=0,retreat:Number=0;
        private var progress:Number=-1;
        public var mode:int=0,durable:Boolean=false;
        public var cuts:int=0,hits:int=0,blocks:int=0,missed:int=0,dodged:int=0;
        public var result:String="",until:Number=0;
        public var lastReach:Number=0,lastAt:Number=0,lastDamage:int=0;
        public static const TITLES:Array=["固定靶","横移动靶","爪击对练"];
        public function Sparring(game:Match,ai:Tactics) {
            m=game;brain=ai;u=m.units[1];
            origin=m.map.gallery.length ? m.map.gallery[0] : m.map.start[0];
            base=origin[2]+.09;
            lateral=width();
        }
        private function free(x:Number,z:Number):Boolean {
            var h:Number=m.world.ground(x,origin[1]+.19,z);
            return Math.abs(h-origin[1])<=.19 && m.world.canStand(x,h+.021,z,1.88,.4);
        }
        private function width():Number {
            var max:Number=0;
            for (var i:int=1;i<=13;i++) {
                var test:Number=i*.20;
                if (!free(origin[0]-test,base) || !free(origin[0]+test,base)) break;
                max=test;
            }
            return Math.max(.18,max-.14);
        }
        public function reset(all:Boolean=false):void {
            if (all) {
                mode=0;durable=false;cuts=hits=blocks=missed=dodged=lastDamage=0;
                lastReach=lastAt=0;result="";until=0;
            }
            m.me.body.reset(origin[0],origin[1]+.018,origin[2]+2.1);
            m.me.yaw=0;m.me.protect=0;
            m.cam.reset(0);m.cam.pitch=-.13;
            spawn();
        }
        public function spawn():void {
            var z:Number=base;
            if (mode==2) {
                while (z>base-3.65 && free(origin[0],z-.25)) z-=.25;
            }
            u.form(true,false,false,durable?3000:360);
            u.body.reset(origin[0],origin[1]+.015,z);u.yaw=Math.PI;
            u.enemy=m.me;u.check=0;u.rest=.08;u.cool=9999;
            direction=1;progress=-1;wait=.51;retreat=0;
        }
        public function get reach():Number {return Match.distance(m.me.body,u.body);}
        public function get primed():Boolean {return u.active && u.locked==m.me && u.delayed>0;}
        public function get closing():Boolean {
            if (mode!=2 || !u.active || retreat>0 || wait>0 || primed || reach>4.7 ||
                u.stunned>0 || !m.canSee(m.me.body,u.body)) return false;
            var b:Motor=u.body,e:Motor=m.me.body;
            return (b.x-e.x)*b.vx+(b.z-e.z)*b.vz<-.9;
        }
        private function respond(line:String):void {
            until=m.clock+1.16;result=line;
        }
        public function swing(w:Arsenal):void {
            if (w.code=="C032" && w.bladeDrive.active && w.bladeDrive.teeth>1) return;
            cuts++;lastDamage=w.landed?m.lastHit:0;lastReach=reach;lastAt=w.code=="C032" && w.bladeDrive.active ? Number(w.s.saw.warm) : w.contact;
            if (w.landed) hits++;
        }
        /** Called at the same point as serum consumption in a live match. */
        public function received():void {
            missed++;progress=m.clock;
            var w:Arsenal=m.arms;
            if (w.action=="power" && BladeDrive.canDeflect(w.code) && w.age>=BladeDrive.WARD)
                respond("出刀偏早    "+Math.round(1000*(w.age-BladeDrive.WARD))+" ms");
            else respond("被爪击    试试后撤或迎击");
        }
        private function control():Boolean {
            var input:Controls=m.controls;
            var change:Boolean=input.taps[71] || input.taps[72];
            if (!(change || input.taps[84] || input.taps[82] && m.arms.knife && m.arms.code!="C035")) return false;
            if (input.taps[71]) {mode=(mode+1)%3;durable=mode!=0;}
            if (input.taps[72]) durable=!durable;
            if (change) {
                hits=cuts=blocks=missed=dodged=lastDamage=0;lastAt=lastReach=0;
                m.audio.play("action",.52);
            }
            var w:Arsenal=m.arms;
            w.cancel();w.refill();w.thrown=false;w.battery=16;w.projectiles.length=0;
            m.popups.length=0;m.bursts.length=0;m.impact=m.cueTime=m.toast=0;
            reset();
            respond(change?TITLES[mode]+"    "+u.maxHP+" HP":"已复位    弹药已补满");
            return true;
        }
        private function strafe(dt:Number):void {
            var b:Motor=u.body;
            var d:Number=b.x-origin[0];
            var speed:Number=(2.56+m.cfg.hunter*.91)*u.stride;
            if (d*direction>=lateral-.06 || b.blocked) direction=-direction;
            if (u.stunned>0) speed=0;
            b.step(dt,direction,0,speed,false);
            u.yaw=Math.atan2(b.x-m.me.body.x,b.z-m.me.body.z);
        }
        private function challenge(dt:Number):void {
            var b:Motor=u.body,p:Motor=m.me.body;
            if (retreat>0 && !primed) {
                retreat-=dt;
                var dx:Number=b.x-p.x,dz:Number=b.z-p.z;
                var d:Number=Math.max(.0001,Math.sqrt(dx*dx+dz*dz));
                var run:Number=u.stunned>0 || u.attack>u.span*.52 || d>5.3 ? 0 : 4.12*u.stride;
                b.step(dt,dx/d,dz/d,run,false);
                u.yaw=Math.atan2(dx,dz);
                return;
            }
            var armed:Boolean=primed;
            brain.step(u,dt);
            if (!armed || primed) return;
            if (m.arms.bladeDrive.deflectAt==m.clock) {
                blocks++;respond("迎击成功    反击 ×2.5");
            } else if (progress!=m.clock) {
                dodged++;respond("躲开爪击");
            }
            retreat=1.78-m.cfg.hunter*.185;
        }
        public function step(dt:Number):void {
            if (control() || !u.active || !mode) return;
            if (wait>0) {wait-=dt;u.body.step(dt,0,0,0,false);return;}
            if (mode==1) strafe(dt);
            else challenge(dt);
            if (u.body.y< -8) spawn();
        }
    }
}

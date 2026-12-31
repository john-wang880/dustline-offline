package dust {
    /**
     * Human bot sight picture. Acquisition is tied to a specific opponent
     * and life. A pilot can track through a very short occlusion but cannot
     * discharge a weapon through cover, aim backwards or fire on first sight.
     * All times are simulation seconds. The player's weapon data is unchanged.
     */
    public final class FireControl {
        private var rival:Fighter;
        private var incarnation:uint;
        private var delay:Number, focus:Number, blind:Number, recoil:Number;
        private var burst:int=0;
        private var ready:Boolean=false;
        public function FireControl() {reset();}
        public function reset():void {
            rival=null;incarnation=0;delay=focus=recoil=0;blind=1;burst=0;ready=false;
        }
        public function follow(u:Fighter,t:Fighter,dt:Number,d:Number,sight:Boolean):void {
            ready=false;
            recoil=Math.max(0,recoil-dt*1.24);
            if (!sight || !t || !t.active || t.vanish>0) {
                blind+=dt;
                focus=Math.max(0,focus-dt*2.4);
                if (blind>.18) {burst=0;u.yaw=u.pilot.yaw;}
                return;
            }
            var b:Motor=u.body,e:Motor=t.body;
            var angle:Number=Math.atan2(b.x-e.x,b.z-e.z);
            var delta:Number=Math.atan2(Math.sin(angle-u.yaw),Math.cos(angle-u.yaw));
            var diff:Number=Math.abs(delta);
            if (t!=rival || incarnation!=t.incarnation || blind>.18) {
                // Split reaction times so a group does not discharge all
                // rifles on the same tick. No shots at an old body's position.
                delay=.14+((u.id*7+t.id*5+int(t.incarnation))%9)*.015+Math.min(.16,d*.005);
                if (diff>1.72) delay+=.11;
                focus=0;burst=0;
                rival=t;incarnation=t.incarnation;
            }
            blind=0;
            delay=Math.max(0,delay-dt);
            var turn:Number=dt*(5.3+u.id%5*.32);
            u.yaw+=Math.max(-turn,Math.min(turn,delta));
            var error:Number=Math.max(0,diff-turn);
            if (error<.11) focus=Math.min(1,focus+dt*2.52);
            else focus=Math.max(0,focus-dt*2.17);
            ready=delay<=0 && error<.025+.26/Math.max(1.3,d);
        }
        public function get onTarget():Boolean {return ready;}
        // Automatic weapons are fired in bursts. Single shots and weapons
        // slower than that burst have their own (longer) recovery.
        public function fire(u:Fighter,item:Object,d:Number):void {
            ++burst;
            var interval:Number=Math.max(.061,Number(item.stats.period));
            var limit:int=(d<5 ? 8 : d<12 ? 6 : 4)+u.id%3;
            if (item.family=="机枪") limit+=4;
            if (interval>.22) burst=0;
            else if (burst>=limit) {
                burst=0;
                interval+=.14+u.id%4*.034+Math.min(.16,d*.009);
            }
            recoil=Math.min(1,recoil+(item.family=="机枪"?.144:.18));
            u.rest=interval;
        }
        public function chance(u:Fighter,t:Fighter,item:Object,d:Number):Number {
            var b:Motor=u.body,e:Motor=t.body;
            var strafe:Number=Math.abs(e.vx*Math.cos(u.yaw)-e.vz*Math.sin(u.yaw));
            var moving:Number=Math.min(1,Math.sqrt(b.vx*b.vx+b.vz*b.vz)*.21);
            var rate:Number=.89-.020*d;
            if (item.family=="狙击") rate=.48+.007*d;
            if (item.family=="冲锋") rate+=.044-.006*d;
            if (item.family=="霰弹") rate+=.087-.013*d;
            // Fast lateral motion, firing on the run, a jump and muzzle climb
            // independently make a running target harder to track.
            rate-=.026*strafe+.093*moving+.144*(1-focus)+.195*recoil;
            if (!b.grounded) rate-=.17;
            if (!e.grounded) rate-=.09;
            if (d<3.5) rate+=.08;
            return Math.max(.045,Math.min(.90,rate));
        }
        public function headChance(item:Object):Number {
            return (item.family=="狙击"?.19:.113)*(.55+.45*focus)*(1-.53*recoil);
        }
    }
}

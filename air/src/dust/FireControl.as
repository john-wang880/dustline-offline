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
        private static const SPAN:int=40;
        private var trail:Vector.<Number>=new Vector.<Number>(SPAN*7,true);
        private var samples:int=0,cursor:int=0;
        private var elapsed:Number=0;
        public var errorX:Number=0,errorY:Number=0,errorZ:Number=0;
        private var ready:Boolean=false;
        public function FireControl() {reset();}
        public function reset():void {
            rival=null;incarnation=0;delay=focus=recoil=0;blind=1;burst=0;ready=false;
            errorX=errorY=errorZ=0;samples=cursor=0;elapsed=0;
        }
        public function follow(u:Fighter,t:Fighter,dt:Number,d:Number,sight:Boolean):void {
            ready=false;elapsed+=dt;
            recoil=Math.max(0,recoil-dt*1.24);
            if (!sight || !t || !t.active || t.vanish>0) {
                blind+=dt;
                focus=Math.max(0,focus-dt*2.4);
                if (blind>.18) {burst=0;u.yaw=u.pilot.yaw;}
                return;
            }
            var b:Motor=u.body,e:Motor=t.body;
            // Track the image, not a perfect prediction. A defender can lead
            // a steady run, but must catch up after a reversal or takeoff.
            // Use seconds, not frames, so a different render rate cannot
            // grant the gunner instant tracking.
            var fresh:Boolean=t!=rival || incarnation!=t.incarnation || blind>.18;
            if (fresh) {samples=cursor=0;focus=0;}
            track(e,.149+.009*(u.id%4),.105+.015*focus+.003*(u.id%4));
            var angle:Number=Math.atan2(b.x-e.x-errorX,b.z-e.z-errorZ);
            var delta:Number=Math.atan2(Math.sin(angle-u.yaw),Math.cos(angle-u.yaw));
            var diff:Number=Math.abs(delta);
            if (fresh) {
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
        // Sample position and velocity from before the observer's
        // response delay. Interpolate across the two bracketing samples,
        // even when a preceding frame was longer than normal.
        private function track(e:Motor,lag:Number,lead:Number):void {
            var k:int=cursor*7;
            trail[k]=elapsed;trail[k+1]=e.x;trail[k+2]=e.chestY;trail[k+3]=e.z;
            trail[k+4]=e.vx;trail[k+5]=e.vy;trail[k+6]=e.vz;
            cursor=(cursor+1)%SPAN;
            if (samples<SPAN) samples++;
            var last:int=k,prior:int=k;
            var at:Number=elapsed-lag;
            for (var j:int=1;j<samples;j++) {
                last=prior;
                prior=prior==0?(SPAN-1)*7:prior-7;
                if (trail[prior]<=at) break;
            }
            var ratio:Number=last==prior?0:Math.max(0,Math.min(1,(at-trail[prior])/(trail[last]-trail[prior])));
            if (trail[prior]>at) lead=Math.min(lead,elapsed-trail[prior]);
            var x:Number=trail[prior+1]+ratio*(trail[last+1]-trail[prior+1]);
            var y:Number=trail[prior+2]+ratio*(trail[last+2]-trail[prior+2]);
            var z:Number=trail[prior+3]+ratio*(trail[last+3]-trail[prior+3]);
            var vx:Number=trail[prior+4]+ratio*(trail[last+4]-trail[prior+4]);
            var vy:Number=trail[prior+5]+ratio*(trail[last+5]-trail[prior+5]);
            var vz:Number=trail[prior+6]+ratio*(trail[last+6]-trail[prior+6]);
            errorX=Math.max(-.83,Math.min(.83,x+vx*lead-e.x));
            errorZ=Math.max(-.83,Math.min(.83,z+vz*lead-e.z));
            errorY=Math.max(-.56,Math.min(.56,y+vy*lead*.63-e.chestY));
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

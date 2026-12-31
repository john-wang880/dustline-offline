package dust {
    /**
     * A camera for an eliminated player. It never writes either fighter's
     * view or movement. When the shoulder cannot clear a wall it retracts,
     * hides the followed body, and waits for enough room before extending.
     */
    public final class Spectator {
        private var m:Match;
        private var subject:Fighter,life:uint;
        private var behind:Boolean=true,extended:Boolean=false;
        private var hold:Number=-1;
        private var yaw:Number=0,pitch:Number=0,arm:Number=0,at:Number=-10;
        public var x:Number=0,y:Number=0,z:Number=0,az:Number=0,el:Number=0;
        public function Spectator(game:Match) {m=game;}
        public function get shoulder():Boolean {return behind;}
        public function get valid():Boolean {
            return !m.me.active && !m.console.flying && subject && subject==m.watched &&
                subject.active && subject!=m.me && subject.incarnation==life;
        }
        public function get external():Boolean {return extended && valid;}
        public function reset():void {subject=null;extended=false;arm=0;at=-10;hold=-1;}
        private function pick(direction:int,all:Boolean):Fighter {
            var total:int=m.units.length;
            for (var j:int=1;j<=total;j++) {
                var k:int=(m.watched.id+total+j*direction)%total;
                var f:Fighter=m.units[k];
                if (f!=m.me && f.active && (all || f.infected==m.me.infected)) return f;
            }
            return null;
        }
        public function step(dt:Number,readKeys:Boolean):void {
            if (m.me.active || m.console.flying) {if (subject) reset();return;}
            var c:Controls=m.controls;
            var input:Boolean=readKeys && !c.held[9] && !c.held[77];
            var revisit:Boolean=!m.watched.active || m.me==m.watched || m.watched.infected!=m.me.infected;
            var prev:Boolean=input && c.taps[2];
            var next:Boolean=input && (c.taps[1] || c.taps[32]);
            if (prev || next || revisit) {
                var direction:int=prev?-1:1;
                var chosen:Fighter=pick(direction,false);
                if (!chosen && (prev || next || !m.watched.active)) chosen=pick(direction,true);
                if (chosen) m.watched=chosen;
            }
            if (!m.watched.active || m.watched==m.me) {reset();return;}
            var swap:Boolean=input && c.taps[86];
            if (swap) behind=!behind;
            var f:Fighter=m.watched,p:Motor=f.body;
            var fresh:Boolean=swap || f!=subject || f.incarnation!=life || m.clock<at || m.clock-at>.20;
            at=m.clock;subject=f;life=f.incarnation;
            var desired:Number=-.073;
            var enemy:Fighter=f.locked || f.enemy;
            if (enemy && enemy.active && f.infected!=enemy.infected && enemy.vanish<=0 && m.canSee(p,enemy.body)) {
                var q:Motor=enemy.body;
                var rx:Number=p.x-q.x,rz:Number=p.z-q.z;
                desired=Math.atan2(q.chestY+.12-p.eyeY,Math.max(.82,Math.sqrt(rx*rx+rz*rz)));
                desired=Math.max(-.66,Math.min(.64,desired));
            }
            if (fresh) {yaw=f.yaw;pitch=desired;}
            else {
                var delta:Number=Math.atan2(Math.sin(f.yaw-yaw),Math.cos(f.yaw-yaw));
                yaw+=Math.max(-dt*6.4,Math.min(dt*6.4,delta*(1-Math.exp(-dt*11.3))));
                pitch+=(desired-pitch)*(1-Math.exp(-dt*8.8));
            }
            az=yaw;el=pitch;
            x=p.x;y=p.eyeY;z=p.z;
            if (!behind) {extended=false;arm=0;return;}
            var s:Number=Math.sin(yaw),cc:Number=Math.cos(yaw);
            var range:Number=f.alpha?3.36:2.96;
            var shift:Number=f.alpha?1.08:.94;
            var dx:Number=s*range+cc*shift,dz:Number=cc*range-s*shift;
            var dy:Number=(f.alpha?.92:.79)-Math.sin(pitch)*range*.76;
            var length:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            var clear:Number=m.world.raycast(x,y,z,dx,dy,dz,length);
            // Trace the near-plane corners as well as the centre. A narrow
            // pillar can graze one side of a shoulder camera at a doorway.
            for (var j:int=0;j<4;j++) {
                var across:Number=(j&1)?.12:-.12;
                var up:Number=j>1?.105:-.105;
                clear=Math.min(clear,m.world.raycast(x+cc*across,y+up,z-s*across,dx,dy,dz,length));
            }
            // Other players can run directly between the camera and
            // the subject. Retract just far enough for a clear view,
            // without turning off any fighter's mesh or collision.
            var h:Number=dx*dx+dz*dz;
            for each (var other:Fighter in m.units) {
                if (other==f || !other.active) continue;
                q=other.body;
                rx=q.x-x;rz=q.z-z;
                var t:Number=(rx*dx+rz*dz)/h;
                if (t<=0 || t*length>clear+.63) continue;
                var gap:Number=rx*dz-rz*dx;
                var radius:Number=other.alpha?.59:.46;
                var chord:Number=radius*radius-gap*gap/h;
                if (chord<=0) continue;
                var top:Number=q.y+q.height+(other.alpha?.27:.12);
                var start:Number=Math.max(.0,t-Math.sqrt(chord/h));
                if (y+dy*start>top+.055 || y+dy*t<q.y) continue;
                clear=Math.min(clear,start*length);
            }
            var free:Number=Math.max(0,clear-.16);
            if (fresh) {arm=free;hold=-1;}
            else if (arm>free) {
                if (arm-free>.32 || extended && free<1.07) hold=at+.14;
                arm=free;
            } else if (at>=hold) arm=Math.min(free,arm+dt*(2.65+4.45*(free-arm)));
            if (fresh) extended=arm>=1.25;
            else extended=arm>=(extended?1.07:1.39);
            if (!extended) return;
            var fraction:Number=arm/length;
            x+=dx*fraction;y+=dy*fraction;z+=dz*fraction;
            var aim:Number=5.4+range*fraction;
            az=yaw+Math.atan2(shift*fraction,aim);
            el=Math.atan2(Math.tan(pitch)*5.4-dy*fraction,aim);
        }
        public function view(l:Lens):Lens {
            l.perspective(extended?59.5:65.3,.049,420);
            l.place(x,y,z,az,el,0);
            return l;
        }
    }
}

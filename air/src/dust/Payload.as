package dust {
    /** A thrown utility item. The physical path, wrist release, fuse, effects
     * and secondary hop use simulation time, never wall-clock or HUD time. */
    public final class Payload {
        public var x:Number,y:Number,z:Number,vx:Number,vy:Number,vz:Number;
        public var renderX:Number,renderY:Number,renderZ:Number,rotation:Number=0,yaw:Number;
        private var gripX:Number=0,gripY:Number=0,gripZ:Number=0;
        public var ttl:Number,age:Number=0,bounces:int=0,rest:Boolean=false;
        public var id:String,item:Object,echo:Boolean=false,low:Boolean;
        private var data:Object,life:uint,side:Number,stepper:ShellSweep=new ShellSweep();
        private var startX:Number,startY:Number,startZ:Number;
        private var hopX:Number,hopY:Number,hopZ:Number;
        private static const STEP:Number=1/120;

        public function Payload(m:Match,a:Arsenal,elapsed:Number,releaseYaw:Number,small:Boolean=false) {
            item=a.item;id=item.id;data=item.stats;low=small;
            life=m.me.incarnation;side=releaseYaw;
            ttl=Number(data.fuse)-(data.from_release?elapsed:0);
            var p:Motor=m.me.body;
            var u:Number=m.cam.aimYaw,v:Number=m.cam.aimPitch;
            var shortThrow:Boolean=a.grenadeMode==2;
            var speed:Number=shortThrow?7.8:19.5;
            var dx:Number=-Math.sin(u)*Math.cos(v),dy:Number=Math.sin(v),dz:Number=-Math.cos(u)*Math.cos(v);
            x=p.x;y=p.eyeY-.13;z=p.z;
            var sx:Number=.09*Math.cos(u)+.11*dx,sz:Number=-.09*Math.sin(u)+.11*dz;
            if (!stepper.cast(m.world,x,y,z,sx,.11*dy,sz)) {
                x+=sx;y+=.11*dy;z+=sz;
            }
            vx=dx*speed+p.vx*.24;vy=dy*speed+(shortThrow?1.48:3.18)+p.vy*.24;vz=dz*speed+p.vz*.24;
            yaw=u;
            if (item.shell) {
                // Bridge the visible release point to the physical arc over
                // 118 ms. A swept offset can never draw through a ledge.
                var pivot:Array=item.shell.pivot;
                var handX:Number=pivot[0]+.054,handY:Number=pivot[1]-.061;
                var localZ:Number=pivot[2]*Math.cos(v)+handY*Math.sin(v);
                gripX=p.x-x+handX*Math.cos(u)+localZ*Math.sin(u);
                gripY=p.eyeY-y+handY*Math.cos(v)-pivot[2]*Math.sin(v);
                gripZ=p.z-z-handX*Math.sin(u)+localZ*Math.cos(u);
            }
            sync(m);
        }
        private function sync(m:Match):void {
            var mix:Number=bounces || echo ? 0 : 1-CameraRig.smooth(0,.118,age);
            if (mix>0 && stepper.cast(m.world,x,y,z,gripX*mix,gripY*mix,gripZ*mix)) {
                gripX=gripY=gripZ=0;
            }
            renderX=x+gripX*mix;renderY=y+gripY*mix;renderZ=z+gripZ*mix;
        }
        public function get pulse():Number {
            if (!data.from_release) return 0;
            return Math.pow(.5+.5*Math.cos(37.699112*Math.log(1+Math.max(0,ttl)*1.6)),4);
        }
        public function get power():Number {
            return low && data.alternate_damage ? data.alternate_damage : data.damage;
        }
        private function fly(m:Match,dt:Number):void {
            // Integrate the free part of each chord, reflect only the inward
            // normal and sweep its remainder. This also handles floor/wall seams.
            for (var j:int=0;j<4 && dt>.00000001;j++) {
                var dx:Number=vx*dt,dy:Number=(vy-8*dt)*dt,dz:Number=vz*dt;
                var hit:Boolean=stepper.cast(m.world,x,y,z,dx,dy,dz);
                var t:Number=hit?stepper.t:1;
                x+=dx*t;y+=dy*t;z+=dz*t;
                vy-=16*dt*t;
                if (!hit) return;
                var nx:Number=stepper.nx,ny:Number=stepper.ny,nz:Number=stepper.nz;
                x+=nx*.0001;y+=ny*.0001;z+=nz*.0001;
                var inward:Number=vx*nx+vy*ny+vz*nz;
                var elastic:Number=data.effect=="bounce"?.79:.54;
                vx=(vx-2*inward*nx)*elastic;
                vy=(vy-2*inward*ny)*elastic;
                vz=(vz-2*inward*nz)*elastic;
                bounces++;dt*=1-t;
                if (ny>.68 && vx*vx+vy*vy+vz*vz<4.6225) {
                    vx=vy=vz=0;rest=true;return;
                }
                if (inward< -1.45) m.audio.play("clink",Math.min(.43,-inward*.05),0,.092);
            }
        }
        private function beginHop(m:Match):void {
            echo=true;ttl=data.delay;rest=false;
            startX=x;startY=y;startZ=z;vx=vy=vz=0;
            var offset:Number=(data.hop[0]+(data.hop[1]-data.hop[0])*m.rand())*(m.rand()<.5?-1:1);
            hopX=Math.cos(side)*offset;hopZ=-Math.sin(side)*offset;
            if (stepper.cast(m.world,x,y,z,hopX,0,hopZ)) {
                var along:Number=Math.max(0,stepper.t-.002);
                hopX*=along;hopZ*=along;
            }
            var floor:Number=m.world.ground(x+hopX,y+ShellSweep.R,z+hopZ);
            hopY=Math.max(-1.62,floor+ShellSweep.R+.001-y);
            m.audio.play("clink",.43);
        }
        private function hop(m:Match,dt:Number):void {
            var phase:Number=Math.min(1,1-(ttl-dt)/data.delay);
            var dx:Number=startX+hopX*phase-x;
            var dy:Number=startY+hopY*phase+2.96*phase*(1-phase)-y;
            var dz:Number=startZ+hopZ*phase-z;
            rest=stepper.cast(m.world,x,y,z,dx,dy,dz);
            var t:Number=rest?Math.max(0,stepper.t-.0001):1;
            x+=dx*t;y+=dy*t;z+=dz*t;
        }
        public function step(m:Match,dt:Number):Boolean {
            while (dt>.00000001) {
                var h:Number=Math.max(0,Math.min(STEP,dt,ttl));
                if (h>0 && !rest) {
                    rotation+=h*(echo?20:bounces>0?7:11);
                    if (echo) hop(m,h);else fly(m,h);
                }
                age+=h;ttl-=h;dt-=h;
                if (ttl>.00000001) continue;
                detonate(m);
                if (!data.hop || echo) return false;
                beginHop(m);
            }
            sync(m);
            return true;
        }
        private function weight(d:Number):Number {
            if (data.hop) return (d<=1.1?1:d<=2.5?.7:.31)*(echo?data.second:1);
            if (id=="D013" || id=="D015") d=Math.max(0,d-1.1)*data.radius/(data.radius-1.1);
            return 1-Math.pow(d/data.radius,1.3);
        }
        private function exposure(m:Match,f:Fighter):Number {
            var b:Motor=f.body;
            var dx:Number=x-b.x,dy:Number=y-b.eyeY,dz:Number=z-b.z;
            var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            if (m.world.raycast(b.x,b.eyeY,b.z,dx,dy,dz,d)<d-.002) return 0;
            var flat:Number=Math.sqrt(dx*dx+dz*dz);
            if (flat<=.95) return 2.4;
            var front:Number=-(Math.sin(f.yaw)*dx+Math.cos(f.yaw)*dz)/flat;
            if (front<=.000001) return 0;
            return .36+2.04*CameraRig.smooth(0,.74,front);
        }
        private function detonate(m:Match):void {
            var b:Motor=m.me.body;
            var dx:Number=b.x-x,dy:Number=b.eyeY-y,dz:Number=b.z-z;
            var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            var volume:Number=Math.max(.13,Math.min(.86,1.06-d/36));
            var stun:Boolean=data.effect=="flash",ice:Boolean=id=="D016";
            m.audio.play("blast",volume*(stun || ice?.53:echo?.79:1));
            if (stun || ice) m.audio.play(ice?"frost":"flash",volume*.75);
            m.bursts.push({x:x,y:y,z:z,time:m.clock,type:ice?"ice":"blast",utility:item,second:echo});
            // Resolve any visible shells, but never award late damage to a
            // converted thrower or apply their old flash to their new team.
            if (life!=m.me.incarnation || !m.me.active || m.me.infected) return;
            for each (var f:Fighter in m.units) {
                if (!f.infected || !f.active || f.protect>0) continue;
                b=f.body;dx=b.x-x;dy=Math.min(b.chestY,b.y+.98)-y;dz=b.z-z;
                d=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (d>data.radius) continue;
                if (stun) {
                    var time:Number=exposure(m,f);
                    if (time>0) f.interrupt(time);
                    continue;
                }
                if (m.world.raycast(x,y,z,dx,dy,dz,d)<d-.002) continue;
                if (!m.damage(m.me,f,power*weight(d),false,false,item.name,id,false) || !f.active) continue;
                if (ice) {f.slow=Math.max(f.slow,2.18);f.slowFactor=Math.min(.23,f.slowFactor);}
                if (data.effect=="daze") f.interrupt(.83);
            }
        }
    }
}

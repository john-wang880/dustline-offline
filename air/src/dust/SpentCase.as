package dust {
    /** One local ejection, in world metres. The extraction delay belongs
     * to the cycling gun. After release the casing is free of the camera. */
    public final class SpentCase {
        public var kind:int,index:int,side:int,life:uint,code:String;
        public var age:Number,x:Number,y:Number,z:Number,vx:Number,vy:Number,vz:Number;
        public var yaw:Number,spin:Number,tilt:Number,bounces:int;
        public function SpentCase() {}
        private function release(m:Match):Boolean {
            var a:Arsenal=m.arms;
            if (!m.me.active || m.me.infected || m.me.incarnation!=life || a.code!=code || a.cutting) return false;
            var p:Motor=m.me.body;
            var alpha:Number=m.cam.aimYaw,beta:Number=m.cam.aimPitch;
            var c:Number=Math.cos(alpha),s:Number=Math.sin(alpha);
            var u:Number=Math.cos(beta),v:Number=Math.sin(beta);
            var shortGun:Boolean=kind==BrassTray.SHORT;
            var low:Boolean=a.item.form=="p90" || a.item.form=="gat";
            var depth:Number=shortGun?.37:.405;
            var sx:Number=(a.item.dual?.246:shortGun?.154:.175)*side*(1-.65*a.zoom);
            var sy:Number=(low?-.203:shortGun?-.104:-.124)*(1-.66*a.zoom);
            var ahead:Number=depth*u-sy*v;
            var dx:Number=c*sx-s*ahead,dy:Number=sy*u+depth*v,dz:Number=-s*sx-c*ahead;
            var length:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            // Do not drop a new object on the other side of a nearby wall.
            if (m.world.raycast(p.x,p.eyeY,p.z,dx,dy,dz,length)<length) return false;
            x=p.x+dx;y=p.eyeY+dy;z=p.z+dz;
            var scatter:Number=Math.sin(index*13.578+side*2.12);
            var spread:Number=Math.cos(index*9.74+side*.415);
            var force:Number=(low?.55:shortGun?1.48:1.74)+scatter*.29;
            var forward:Number=.16+.37*spread;
            vx=p.vx+side*force*c-s*forward;
            vy=p.vy+(low?-1.65:1.56)+scatter*.39;
            vz=p.vz-side*force*s-c*forward;
            yaw=alpha*Lens.DEG+side*(69+scatter*31);
            spin=side*(1180+412*spread);tilt=23*scatter;
            return true;
        }
        internal function advance(m:Match,dt:Number,check:ShellSweep):Boolean {
            if (age<0) {
                age+=dt;
                if (age<0) return true;
                if (!release(m)) return false;
                dt=age;
            } else age+=dt;
            if (age>1.16 || y< -6) return false;
            if (dt<=.00001) return true;
            yaw+=spin*dt;tilt+=spin*.59*dt;
            var dx:Number=vx*dt,dy:Number=(vy-4.905*dt)*dt,dz:Number=vz*dt;
            vy-=9.81*dt;
            if (!check.cast(m.world,x,y,z,dx,dy,dz,kind==BrassTray.HULL?.014:.009)) {
                x+=dx;y+=dy;z+=dz;return true;
            }
            var nx:Number=check.nx,ny:Number=check.ny,nz:Number=check.nz;
            x+=dx*check.t+nx*.002;y+=dy*check.t+ny*.002;z+=dz*check.t+nz*.002;
            var speed:Number=vx*nx+vy*ny+vz*nz;
            if (speed>=0) return true;
            if (!bounces && speed< -1.4 && !m.console.flying && m.watched==m.me) {
                m.audio.play("clink",kind==BrassTray.HULL?.085:.13,side*.51,.23,0,"spent");
            }
            var k:Number=kind==BrassTray.HULL?1.36:1.54;
            vx=(vx-k*nx*speed)*.73;vy=(vy-k*ny*speed)*.73;vz=(vz-k*nz*speed)*.73;
            spin*=-.58;
            return ++bounces<4 && (ny<.7 || vy>.34);
        }
    }
}

package dust {
    /** Physical rounds carry their original item, charge and mode across a
     * weapon switch. All distances are metres and all times are seconds. */
    public final class Missile {
        public var x:Number,y:Number,z:Number,vx:Number,vy:Number,vz:Number;
        public var tailX:Number,tailY:Number,tailZ:Number;
        public var type:String,ice:Boolean;
        public var gravity:Number,ttl:Number=2.5,age:Number=0;
        private var item:Object,tension:Number,launcher:Boolean;
        private var skip:Object={},through:int=0,scale:Number=1;
        public function Missile(w:Arsenal,auxiliary:Boolean) {
            item=w.item;launcher=auxiliary;
            var b:Motor=w.me.body,s:Object=w.s;
            type=launcher?"blast":s.effect;
            ice=type=="snow" || item.alt=="arrowhead" && w.selector;
            tension=s.charge ? w.heat : 0;
            if (item.alt=="arrowhead" && !ice && tension>=.94) through=2;
            var speed:Number=launcher?34:type=="arrow"?71:type=="stone"?35:27;
            gravity=launcher?11.2:type=="arrow"?3.2:type=="stone"?13:6.5;
            speed*=1+.947*tension;
            gravity*=1-.642*tension;
            var yaw:Number=w.m.cam.aimYaw,pitch:Number=w.m.cam.aimPitch+(launcher?.024:0);
            x=tailX=b.x;y=tailY=b.eyeY;z=tailZ=b.z;
            vx=-Math.sin(yaw)*Math.cos(pitch)*speed;
            vy=Math.sin(pitch)*speed;
            vz=-Math.cos(yaw)*Math.cos(pitch)*speed;
        }
        private function chill(f:Fighter,direct:Boolean):void {
            if (!ice || !f.active || f.protect>0) return;
            f.slowFactor=Math.min(.23,f.slowFactor);
            f.slow=Math.max(f.slow,2.4);
            if (direct && tension>=.98 && item.alt=="arrowhead") f.interrupt(.66);
        }
        private function impact(m:Match,direct:Fighter,area:int):void {
            var data:Object=item.stats.attachment;
            var base:Number=launcher ? Number(data.damage) : Ballistics.power(item,0,tension)*scale;
            var radius:Number=launcher ? Number(data.radius || 5.75) : ice ? 4.21 : 3.34;
            var splash:Boolean=launcher || ice || item.alt!="arrowhead";
            var at:Motor=m.me.body;
            var range:Number=Math.sqrt((at.x-x)*(at.x-x)+(at.eyeY-y)*(at.eyeY-y)+(at.z-z)*(at.z-z));
            if (launcher) {
                m.audio.play("blast",.71*Math.max(.13,1-range/36));
            }
            if (ice) m.audio.play("frost",.38*Math.max(.21,1-range/34),0,.12);
            if (!launcher && direct) {
                var value:Number=Ballistics.power(item,area,tension)*scale;
                if (item.id=="A125" && ice && tension>=.98) value*=1.58;
                if (m.damage(m.me,direct,value,false,area==1,item.name,item.id)) chill(direct,true);
            }
            m.bursts.push({x:x,y:y,z:z,time:m.clock,type:launcher?"blast":ice?"ice":direct?"hit":"stone",missile:true});
            if (!splash) return;
            for each (var u:Fighter in m.units) {
                if (!u.infected || !u.active || !launcher && u==direct) continue;
                var q:Motor=u.body;
                var dx:Number=q.x-x,dy:Number=q.chestY-y,dz:Number=q.z-z;
                var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (d>=radius || m.world.raycast(x,y,z,dx,dy,dz,d)<d-.002) continue;
                var weight:Number=launcher && data.chest && direct==u ? 1 : 1-d/radius;
                var amount:Number=base*weight*(launcher?1:ice?.91:.59);
                if (m.damage(m.me,u,amount,false,false,item.name,item.id)) chill(u,false);
            }
        }
        /** Sweep the entire chord before applying gravity to the next one.
         * Stop just in front of cover, including on a near-vertical shot.
         * On penetration the unused part of this tick is swept again. */
        public function step(m:Match,dt:Number):Boolean {
            if (m.me.infected || !m.me.active) return false;
            tailX=x;tailY=y;tailZ=z;
            var left:Number=Math.min(dt,ttl);
            while (left>.0000001) {
                var span:Number=Math.min(left,1/120);
                var rise:Number=vy-.5*gravity*span;
                var speed:Number=Math.sqrt(vx*vx+rise*rise+vz*vz);
                var dx:Number=vx/speed,dy:Number=rise/speed,dz:Number=vz/speed;
                var distance:Number=speed*span;
                var length:Number=m.world.raycast(x,y,z,dx,dy,dz,distance);
                var hit:Fighter=null,area:int=0;
                for each (var u:Fighter in m.units) {
                    if (!u.active || !u.infected || u.protect>0 || skip[u.id]) continue;
                    var test:Object=Ballistics.contact(u,x,y,z,dx,dy,dz,length);
                    if (test) {length=test.t;area=test.area;hit=u;}
                }
                var wall:Boolean=!hit && length<distance;
                var advance:Number=wall?Math.max(0,length-.016):length;
                x+=dx*advance;y+=dy*advance;z+=dz*advance;
                var used:Number=length/speed;
                vy-=gravity*used;left-=used;ttl-=used;age+=used;
                if (!wall && !hit) continue;
                impact(m,hit,area);
                if (!hit || through<=0) return false;
                skip[hit.id]=true;
                through--;scale*=.87;
            }
            return ttl>.0000001;
        }
    }
}

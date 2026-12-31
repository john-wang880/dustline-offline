package dust {
    /** A trigger freezes the sight line and who was alive. Every pellet and
     * bore is resolved before a single grouped wound is committed per target.
     * No mid-shell death can expose a player directly behind the victim. */
    public final class Ballistics {
        public static function contact(f:Fighter,x:Number,y:Number,z:Number,
                                       dx:Number,dy:Number,dz:Number,limit:Number):Object {
            var q:Motor=f.body,k:Number=f.alpha ? 1.13 : 1;
            x-=q.x;y-=q.y;z-=q.z;
            var flat:Number=dx*dx+dz*dz;
            var dot:Number=x*dx+z*dz;
            var r2:Number=x*x+z*z;
            if (r2>(limit+.46)*(limit+.46) || dot>0 && r2>.21) return null;
            if (flat>.000001 && r2-dot*dot/flat>.21) return null;
            var height:Number=q.height*k;
            var neck:Number=height-.30*k;
            var leg:Number=.65*k*(1-.24*q.tuckRatio);
            // Intersect the exposed head, then the two torso sections.
            var h:Number=y-height+.165*k;
            var hd:Number=dot+h*dy;
            var det:Number=hd*hd-r2-h*h+.279*.279*k*k;
            var t:Number=limit,area:int=-1;
            if (det>=0 && -hd+Math.sqrt(det)>=0) {
                var tip:Number=Math.max(0,-hd-Math.sqrt(det));
                if (tip<t && y+dy*tip>=neck-.009) {t=tip;area=1;}
            }
            for (var n:int=0;n<2;n++) {
                var radius:Number=(n?.301:.392)*k,rr:Number=radius*radius;
                var a:Number=0,b:Number=t;
                if (flat>.000001) {
                    det=dot*dot-flat*(r2-rr);
                    if (det<0) continue;
                    a=Math.max(0,(-dot-Math.sqrt(det))/flat);
                    b=Math.min(t,(-dot+Math.sqrt(det))/flat);
                } else if (r2>rr) continue;
                var low:Number=n?.012:leg,high:Number=n?leg:neck;
                if (Math.abs(dy)>.000001) {
                    var foot:Number=(low-y)/dy,shoulder:Number=(high-y)/dy;
                    a=Math.max(a,Math.min(foot,shoulder));
                    b=Math.min(b,Math.max(foot,shoulder));
                } else if (y<low || y>high) continue;
                if (a<=b && a<t) {t=a; area=n?2:0;}
            }
            if (area<0) return null;
            // A torso extends a few centimetres beyond the movement disc.
            // A wall between its rim and its axis still counts as cover.
            var rx:Number=x+dx*t,rz:Number=z+dz*t;
            var side:Number=Math.sqrt(rx*rx+rz*rz);
            if (side>.001 && q.world.raycast(q.x+rx,q.y+y+dy*t,q.z+rz,-rx,0,-rz,side)<side-.0001) return null;
            return {t:t,b:f,area:area};
        }
        public static function surface(m:Match):Number {
            var p:Motor=m.me.body;
            var yaw:Number=m.cam.aimYaw,pitch:Number=m.cam.aimPitch;
            var dx:Number=-Math.sin(yaw)*Math.cos(pitch),dy:Number=Math.sin(pitch),dz:Number=-Math.cos(yaw)*Math.cos(pitch);
            var d:Number=m.world.raycast(p.x,p.eyeY,p.z,dx,dy,dz,114);
            for each (var f:Fighter in m.units) {
                if (!f.active || f==m.me) continue;
                var h:Object=contact(f,p.x,p.eyeY,p.z,dx,dy,dz,d);
                if (h) d=h.t;
            }
            return d<114?d:-1;
        }
        public static function power(item:Object,area:int,charge:Number=0):Number {
            var zones:Object=item.impact;
            if (!zones || !zones.base) return Number(item.stats.damage);
            var hit:Number=zones.base[area];
            if (zones.full) hit+=(zones.full[area]-hit)*Math.max(0,Math.min(1,charge));
            return hit/Math.max(1,int(item.stats.pellets));
        }
        private static function limit(w:Arsenal):int {
            if (w.code=="A117") return w.focus>=.999999 ? 6 : 3;
            if (w.s.effect=="heavy") return 3;
            if (w.s.effect=="pierce" || w.s.effect=="bolt" && w.zoom>.77) return 2;
            return 1;
        }
        /** A misfire leaves the barrel cold. A detonating round deals the
         * direct wound once, then a separate occluded splash to neighbours. */
        private static function detonate(w:Arsenal,victim:Fighter,power:Number):void {
            var q:Motor=victim.body,m:Match=w.m;
            var x:Number=q.x,y:Number=q.chestY,z:Number=q.z;
            m.bursts.push({time:m.clock,x:x,y:y,z:z,type:"blast",missile:true});
            w.audio.play("blast",.58);
            for each (var other:Fighter in m.units) {
                if (!other.active || !other.infected || other==victim) continue;
                var p:Motor=other.body,dx:Number=p.x-x,dy:Number=p.chestY-y,dz:Number=p.z-z;
                var distance:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (distance>=3.52 || m.world.raycast(x,y,z,dx,dy,dz,distance)<distance-.002) continue;
                m.damage(w.me,other,power*.58*(1-distance/3.52),false,false,w.item.name,w.code);
            }
        }
        public static function group(w:Arsenal,under:Boolean,paired:Boolean):void {
            var m:Match=w.m,p:Motor=w.me.body,s:Object=w.s;
            var x:Number=p.x,y:Number=p.eyeY,z:Number=p.z;
            var pellets:int=under?int(s.attachment.count):Math.max(1,int(s.pellets));
            var effect:String=w.powers.shot;
            if (effect=="rage") pellets=5;
            var n:int=paired ? 2 : 1;
            var cap:int=under?1:effect=="awaken"?4:effect=="rage"?2:limit(w);
            var decay:Number=Math.min(.96,Math.max(.57,Number(s.pierce || 80)*.01));
            var charge:Number=w.code=="A117" ? w.focus : s.charge ? w.heat : 0;
            var pattern:Number=under?.034:Number(s.jitter);
            var spread:Number=under?0:pattern*(.38+w.bloom*1.4+(p.grounded?0:.83))*(1-w.zoom*.84)*(w.braced?.35:1);
            var victims:Object={},order:Array=[];
            var amp:Number=effect=="awaken"?1.85:effect=="rage"?.7*Number(s.pellets)/5:1;
            for (var hand:int=0;hand<n;hand++) {
                var direction:int=paired ? (hand==0?-1:1) : w.side;
                var yaw:Number=m.cam.aimYaw+(m.rand()-m.rand())*spread;
                var pitch:Number=m.cam.aimPitch+(m.rand()-m.rand())*spread;
                var angle:Number=pellets>1?m.rand()*Math.PI*2:0;
                for (var i:int=0;i<pellets;i++) {
                    var radius:Number=pellets>2 ? pattern*2.21*Math.sqrt(i/(pellets-1))*(1-w.zoom*.224) : 0;
                    var a:Number=angle+i*2.39996323;
                    var horizontal:Number=yaw+(pellets==2 ? (i?.004:-.004) : Math.cos(a)*radius);
                    var vertical:Number=pitch+Math.sin(a)*radius;
                    var dx:Number=-Math.sin(horizontal)*Math.cos(vertical),dy:Number=Math.sin(vertical),
                        dz:Number=-Math.cos(horizontal)*Math.cos(vertical);
                    var end:Number=m.world.raycast(x,y,z,dx,dy,dz,126);
                    var hits:Array=[];
                    for each (var f:Fighter in m.units) {
                        if (!f.active || !f.infected || f.protect>0) continue;
                        var test:Object=contact(f,x,y,z,dx,dy,dz,end);
                        if (test) hits.push(test);
                    }
                    if (hits.length>1) hits.sortOn("t",Array.NUMERIC);
                    var last:Number=end;
                    for (var j:int=0;j<Math.min(cap,hits.length);j++) {
                        var info:Object=hits[j],b:Fighter=info.b;
                        last=info.t;
                        if (!victims[b.id]) {
                            victims[b.id]={f:b,total:0,head:false};
                            order.push(victims[b.id]);
                        }
                        var record:Object=victims[b.id];
                        var amount:Number;
                        if (under) {
                            var band:int=last<7 ? 0 : last<18 ? 1 : 2;
                            amount=Number(s.attachment.damage[band])/pellets;
                        } else {
                            amount=power(w.item,info.area,charge)*amp;
                            if (pellets>2) amount*=1-.62*CameraRig.smooth(7,31,last);
                            if (j>0) amount*=Math.pow(decay,j);
                        }
                        record.total+=amount;
                        record.head=record.head || info.area==1;
                    }
                    if (last<120 && (i==0 || pellets>2 && (i==pellets-1 || i<2)))
                        m.bursts.push({x:x+dx*last,y:y+dy*last,z:z+dz*last,time:m.clock,
                            type:hits.length?"hit":"stone",side:direction,enhanced:effect,gold:w.item.gold});
                }
            }
            for each (var hit:Object in order) {
                var explosive:Boolean=w.code=="B038" && m.rand()<.24;
                if (explosive) hit.total*=1.6;
                if (!m.damage(w.me,hit.f,hit.total,false,hit.head,w.item.name,w.code)) continue;
                if (effect=="rage" && hit.f.active) w.powers.light(w,hit.f);
                if (explosive) detonate(w,hit.f,hit.total);
            }
        }
    }
}

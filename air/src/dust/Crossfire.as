package dust {
    /**
     * Bots choose where to aim, not who gets hurt. A target can step behind
     * another mutant, peek over a crate, or dodge a shot meant for it. The
     * ray tests, damage bands and falloff are shared with player weapons.
     */
    public final class Crossfire {
        public static function fire(m:Match,u:Fighter,t:Fighter,gun:Object,d:Number,
                                    accuracy:Number,headChance:Number):void {
            var b:Motor=u.body,e:Motor=t.body;
            var luck:Number=m.rand(),inside:Boolean=luck<accuracy;
            var phase:Number=(inside ? luck/accuracy : (luck-accuracy)/(1-accuracy))*6.2831853;
            var band:Number=m.rand();
            var k:Number=t.alpha ? 1.13 : 1;
            var scalp:Boolean=inside && band<headChance;
            var across:Number,up:Number;
            if (inside) {
                across=Math.sin(phase)*(scalp ? .116 : .267)*k;
                up=scalp ? (e.height-.153+.072*Math.cos(phase))*k :
                    (e.height-.65+.227*Math.cos(phase))*k;
                // Low shots sometimes catch a moving leg rather than the chest.
                if (band>.909 && !e.tuckRatio && !scalp) up=.49*k;
            } else {
                var sign:Number=Math.sin(phase)<0 ? -1 : 1;
                across=sign*k*(.47+Math.min(1.65,.17+d*.069)*band);
                up=e.height*k-.53+Math.cos(phase)*(.47+Math.min(.86,.045*d));
            }
            var dx:Number=e.x-b.x,dz:Number=e.z-b.z;
            var half:Number=across/Math.max(.01,Math.sqrt(dx*dx+dz*dz));
            cast(m,u,gun,e.x+u.aim.errorX-dz*half,e.y+up+u.aim.errorY,e.z+u.aim.errorZ+dx*half,phase);
        }
        // Each shell is resolved against one instant of the world. No pellet
        // in the burst can retarget through an earlier pellet's casualty.
        public static function cast(m:Match,u:Fighter,item:Object,x:Number,y:Number,z:Number,
                                    phase:Number=0):void {
            var p:Motor=u.body;
            var sx:Number=p.x,sy:Number=p.eyeY,sz:Number=p.z;
            var ax:Number=x-sx,ay:Number=y-sy,az:Number=z-sz;
            var yaw:Number=Math.atan2(-ax,-az),pitch:Number=Math.atan2(ay,Math.sqrt(ax*ax+az*az));
            var s:Object=item.stats,pellets:int=Math.max(1,int(s.pellets));
            var hits:Array=[],victims:Array=[];
            var pierce:int=u.botCode=="A117"?3:s.effect=="heavy"?3:s.effect=="pierce"?2:1;
            var decay:Number=Math.min(.96,Math.max(.57,Number(s.pierce || 80)*.01));
            for (var i:int=0;i<pellets;i++) {
                var spread:Number=pellets>1 ? Number(s.jitter)*2.21*Math.sqrt(i/(pellets-1)) : 0;
                var arc:Number=phase+i*2.39996323;
                var h:Number=yaw+Math.cos(arc)*spread,v:Number=pitch+Math.sin(arc)*spread;
                var dx:Number=-Math.sin(h)*Math.cos(v),dy:Number=Math.sin(v),dz:Number=-Math.cos(h)*Math.cos(v);
                var limit:Number=m.world.raycast(sx,sy,sz,dx,dy,dz,126);
                hits.length=0;
                for each (var f:Fighter in m.units) {
                    if (!f.active || !f.infected || f.protect>0) continue;
                    var test:Object=Ballistics.contact(f,sx,sy,sz,dx,dy,dz,limit);
                    if (test) hits.push(test);
                }
                if (hits.length>1) hits.sortOn("t",Array.NUMERIC);
                var end:Number=limit;
                for (var j:int=0;j<Math.min(pierce,hits.length);j++) {
                    var info:Object=hits[j],b:Fighter=info.b;
                    end=info.t;
                    var wound:Object=victims[b.id];
                    if (!wound) wound=victims[b.id]={target:b,amount:0,head:false};
                    var amount:Number=Ballistics.power(item,info.area);
                    if (pellets>2) amount*=1-.62*CameraRig.smooth(7,31,end);
                    if (j>0) amount*=Math.pow(decay,j);
                    wound.amount+=amount;
                    wound.head=wound.head || info.area==1;
                }
                if (i==0 && m.cfg.effects) {
                    var rifle:Boolean=item.family=="狙击";
                    // The simulation ray starts at eye level. The short
                    // illuminated trail starts farther along that same ray.
                    var origin:Number=Math.min(end*.56,rifle?1.28:1.03);
                    m.traces.push({time:m.clock,source:u.id,id:u.ammo,heavy:rifle,
                        gold:item.gold,sx:sx+dx*origin,sy:sy+dy*origin-.11,sz:sz+dz*origin,
                        x:sx+dx*end,y:sy+dy*end,z:sz+dz*end,hit:hits.length>0,wall:limit<125.99});
                }
            }
            for each (var result:Object in victims)
                if (result) m.damage(u,result.target,result.amount,false,result.head,item.name,u.botCode);
        }
    }
}

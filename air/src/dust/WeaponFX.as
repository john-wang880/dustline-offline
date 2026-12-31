package dust {
    /** Short-lived geometry is anchored to the projection of the actual
     * muzzle / impact / pickup. No viewport-wide lurch on a missed strike. */
    public final class WeaponFX {
        private var ink:Ink;
        public function WeaponFX(canvas:Ink) {ink=canvas;}
        private static const GOLD:uint=0xffcc62,WHITE:uint=0xfff6d3,RED:uint=0xf4543c,AQUA:uint=0x75edff;
        private static function lane(u:Number,side:int):Number {return 640+side*(274-59*u);}
        private function nucleus(x:Number,y:Number,r:Number,t:Number,alpha:Number):void {
            ink.disk(x,y,r*1.78,0x29acff,.09*alpha);
            ink.disk(x,y,r*1.23,0x5affdf,.19*alpha);
            ink.ring(x,y,r*.94,0x52ffe8,1.4,.9*alpha);
            ink.disk(x,y,r*.58,0x52ddff,.83*alpha);
            ink.disk(x,y,r*.32,0xe4fff8,alpha);
            for (var j:int=0;j<5;j++) {
                var a:Number=t+j*1.256637;
                ink.line(x+r*Math.cos(a),y+r*Math.sin(a),x+r*1.44*Math.cos(a+.31),y+r*1.44*Math.sin(a+.31),WHITE,1.5,.84*alpha);
            }
        }
        private function warning(m:Match,l:Lens):void {
            var p:Fighter=m.me;
            if (m.arms.beam && p.active && m.watched==p) {
                var progress:Number=p.pulse.progress;
                var intensity:Number=.54+.46*progress;
                for (var hand:int=-1;hand<=1;hand+=2)
                    nucleus(lane(progress,hand),494-38*progress,9+progress*15,
                        hand*m.clock*5,m.cfg.effects?intensity:.33*intensity);
                if (p.pulse.charge>0) {
                    ink.box(591,400,98,4,0x05191c,.83);
                    ink.box(592,401,96*progress,2,0x6bffea);
                }
            }
            for each (var u:Fighter in m.units) {
                if (u==m.watched || !u.active || !u.alpha || u.pulse.charge<=0) continue;
                var b:Motor=u.body;
                if (!l.screen(b.x,b.chestY+.23,b.z) || !m.canSee(m.watched.body,b)) continue;
                var k:Number=u.pulse.progress;
                var r:Number=Math.min(49,(68+143*k)/Math.max(1,l.z));
                nucleus(l.x,l.y,r,m.clock*8,.94);
                ink.ring(l.x,l.y,r*(2.45-1.36*k),0x9dffed,1.5,.91);
            }
        }
        private function beamTrace(m:Match,l:Lens,b:Object,age:Number):void {
            var px:Number,py:Number,x:Number,y:Number;
            if (b.caster==m.watched.id) {
                if (!l.screen(b.x,b.y,b.z)) return;
                px=lane(1,b.side);py=456;x=l.x;y=l.y;
            } else {
                if (!l.segment(b.sx,b.sy,b.sz,b.x,b.y,b.z) ||
                    !m.canSee(m.watched.body,m.units[b.caster].body)) return;
                px=l.ax;py=l.ay;x=l.bx;y=l.by;
            }
            var fade:Number=1-age/.16;
            if (m.cfg.effects) ink.line(px,py,x,y,0x2a9eff,15,.25*fade);
            ink.line(px,py,x,y,0x32ebcc,5.7,.78*fade);
            ink.line(px,py,x,y,0xeaffff,1.8,fade);
        }
        public function draw(m:Match,h:Hands):void {
            var lens:Lens=m.cam.world,a:Arsenal=m.arms,p:Motor=m.watched.body;
            var px:Number,py:Number,age:Number,fade:Number,k:Number,how:Number;
            var col:uint;
            var x:Number,y:Number,z:Number,t:Number;
            var i:int;
            for each (var o:Object in m.drops) {
                if (o.timer>0 || m.me.infected) continue;
                var row:Array=o.p;
                if (!lens.screen(row[0],row[1]+.54,row[2]) || lens.z>23) continue;
                var dx:Number=row[0]-p.x,dy:Number=row[1]+.54-p.eyeY,dz:Number=row[2]-p.z;
                var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (m.world.raycast(p.x,p.eyeY,p.z,dx,dy,dz,d)<d-.12) continue;
                px=lens.x;py=lens.y;k=Math.max(.32,Math.min(2.6,4.92/lens.z));
                col=o.gold ? GOLD:0x71ffcf;
                var floor:Number=py+Math.min(110,224/lens.z);
                ink.poly([px-21*k,floor,px-14*k,floor-6*k,px+19*k,floor-5*k,px+24*k,floor+2*k,px+13*k,floor+6*k,px-17*k,floor+5*k],col,.38);
                ink.box(px-16*k,floor-20*k,32*k,19*k,0x152735);
                ink.box(px-13*k,floor-18*k,26*k,13*k,0x4f6b72);
                ink.box(px-18*k,floor-21*k,36*k,5*k,col);
                ink.box(px-6*k,floor-16*k,12*k,5*k,0x152837);
                ink.box(px-4*k,floor-15*k,8*k,2*k,col);
                py=floor-37*k+Math.sin(m.clock*3.8+row[0])*2;
                ink.poly([px,py-9*k,px+10*k,py,px,py+9*k,px-10*k,py],0x0c2632,.9);
                ink.line(px,py-5*k,px,py+5*k,col,2.3*k);
                ink.line(px-5*k,py,px+5*k,py,col,2.3*k);
            }
            for each (var grenade:Object in a.projectiles) if (lens.screen(grenade.x,grenade.y,grenade.z)) {
                k=Math.min(17,Math.max(3,53/lens.z));
                ink.disk(lens.x,lens.y,k+1,GOLD);
                ink.disk(lens.x,lens.y,k,0x222925);
                ink.box(lens.x-k*.75,lens.y-k*.26,k*1.5,k*.31,GOLD);
            }
            warning(m,lens);
            for each (var b:Object in m.bursts) {
                age=m.clock-b.time;
                if (b.type=="beam" && age<.16) beamTrace(m,lens,b,age);
                if (!lens.screen(b.x,b.y,b.z)) continue;
                px=lens.x;py=lens.y;
                if (b.type=="glint") {
                    // Small, foot-level afterimage only. Keep the sight line open.
                    if (age>.62 || py<448 || lens.z>6 || m.watched!=m.me || m.me.infected || !a.gold) continue;
                    fade=Math.sin(age/.62*Math.PI)*.66;
                    k=Math.min(1.75,3/lens.z);
                    for (i=-1;i<=1;i++) {
                        x=px+i*(11+age*36)*k;y=py-k*(age*43+7*(i&1));
                        ink.poly([x-10*k,y,x,y-4*k,x+10*k,y,x,y+4*k],GOLD,.33*fade);
                        ink.line(x-7*k,y,x+7*k,y,WHITE,1.55,fade);
                        ink.line(x,y-8*k,x,y+5*k,GOLD,1.4,fade);
                    }
                    continue;
                }
                var blow:Boolean=b.type=="blast" || b.type=="storm" || b.type=="ice";
                var beam:Boolean=b.type=="beam";
                col=b.type=="ice"||b.type=="storm"?AQUA:b.type=="hit"?0xc6f97b:beam?0x65ffed:0xffc85f;
                k=Math.min(2,Math.max(.23,7/lens.z));
                if (b.type=="smoke") {
                    if (age<1.2) for (i=0;i<8;i++) ink.disk(px+k*42*Math.cos(i*4.8),py-42*age+k*21*Math.sin(i*3.8),k*60*Math.min(1,age*6),0x828c91,.32*(1-age/1.2));
                    continue;
                }
                if (age>(blow?.76:.28)) continue;
                if (!blow && !beam && age<.055 && a.isGun && h.muzzle.w>.08 && a.flash>0 && a.zoom<.78 && m.cfg.effects) {
                    ink.line(h.muzzle.x,h.muzzle.y,px,py,0xffdf95,1.1,Math.max(0,.5-9*age));
                }
                fade=1-age/(blow?.76:.28);
                if (blow) {
                    var radius:Number=k*126*(1-Math.exp(-age*11));
                    ink.disk(px,py,radius,col,.28*fade);
                    ink.disk(px,py,radius*.67,WHITE,.32*fade);
                    ink.ring(px,py,radius*1.13,col,4*fade,fade);
                }
                if (m.cfg.effects) for (i=0;i<(blow?25:8);i++) {
                    t=i*2.39+Number(b.time)*30;
                    var speed:Number=(.55+.45*Math.sin(i*3.4))*k*(blow?420:209);
                    x=px+Math.cos(t)*speed*age;y=py+Math.sin(t)*speed*age+146*age*age;
                    ink.line(x,y,x+Math.cos(t)*fade*8*k,y+Math.sin(t)*fade*8*k,i%2?col:WHITE,Math.max(1,fade*2*k),fade);
                }
            }
            if (m.me.active && a.isGun && a.flash>0 && h.muzzle.w>.05 && a.zoom<.68) {
                px=h.muzzle.x;py=h.muzzle.y;
                var amber:Boolean=a.item.gold || !a.item.hero;
                col=a.item.hero && a.item.fx ? uint("0x"+a.item.fx[2]) : 0xffb040;
                k=(a.s.pellets>1 ? 47 : a.slot==1?27:34)*(.57+.47*a.flash);
                if (a.item.desc.indexOf("消声")>=0) k*=.38;
                ink.disk(px,py,k,col,.17*a.flash);ink.disk(px,py,k*.53,WHITE,.6*a.flash);
                for (i=0;i<7;i++) {
                    t=i*.898+a.chain*2.17;
                    z=k*(1+.48*Math.sin(i*13.39+a.chain*7));
                    var u:Number=Math.cos(t),v:Number=Math.sin(t);
                    ink.poly([px-5*v,py+5*u,px+z*u,py+z*v,px+5*v,py-5*u],col,a.flash);
                    ink.poly([px-3*v,py+3*u,px+z*u*.72,py+z*v*.72,px+3*v,py-3*u],WHITE,a.flash);
                }
                ink.disk(px,py,k*.26,0xffffff,a.flash);
            }
            if (a.cutting && !m.me.infected && m.cfg.effects && a.contact>0 && a.action!="alt") {
                var s:Number=(a.age-a.contact)/.128;
                if (s>-.81 && s<1.1) {
                    var turn:Number=a.side;
                    for (i=0;i<11;i++) {
                        var t1:Number=s-.043*i,t2:Number=t1-.05;
                        if (t1<-.85 || t1>.95) continue;
                        px=674-t1*315*turn;py=358+102*t1+97*t1*t1;
                        x=674-t2*315*turn;y=358+102*t2+97*t2*t2;
                        fade=(1-i/12)*(1-Math.abs(t1))*(a.heavy?.66:.33);
                        ink.line(px,py,x,y,a.item.gold?GOLD:AQUA,5*(1-i/12),fade);
                        ink.line(px,py-1,x,y-1,WHITE,1.8,fade);
                    }
                }
            }
            for each (var q:Object in m.popups) {
                if (!lens.screen(q.x,q.y,q.z)) continue;
                age=m.clock-q.time;fade=Math.min(1,(.87-age)*3);
                how=1+.26*CameraRig.impulse(age,.19,.047);
                ink.label(q.value,lens.x+q.side+24,lens.y-42*age-19,Math.round((q.head?25:19)*how),
                    q.head?GOLD:q.kill?0xff9676:WHITE,"center",110,fade,true,0,true);
            }
            if (m.hurt>0) {
                fade=m.hurt/.42;
                ink.shade(0,0,225,720,RED,RED,.32*fade,0);
                ink.shade(1055,0,225,720,RED,RED,0,.32*fade);
                var ct:Number=Math.cos(m.redAngle),st:Number=Math.sin(m.redAngle);
                px=640-st*92;py=360-ct*92;
                ink.poly([px-st*15,py-ct*15,px+ct*21,py-st*21,px-ct*21,py+st*21],RED,fade);
            }
            if (m.bodyFlash>0) {
                ink.shade(0,0,1280,130,AQUA,AQUA,m.bodyFlash*2,0,Math.PI/2);
                ink.shade(0,590,1280,130,AQUA,AQUA,0,m.bodyFlash*2,Math.PI/2);
            }
        }
    }
}

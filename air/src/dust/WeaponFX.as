package dust {
    import flash.geom.Vector3D;
    /** Short-lived geometry is anchored to the projection of the actual
     * muzzle / impact / pickup. No viewport-wide lurch on a missed strike. */
    public final class WeaponFX {
        private var ink:Ink;
        private var edges:Vector.<BladeRibbon>=Vector.<BladeRibbon>([new BladeRibbon(),new BladeRibbon()]);
        private function bladeMotion(m:Match,h:Hands):void {
            var a:Arsenal=m.arms;
            if (!a.cutting || a.contact<=0 || m.me.infected || !m.me.active || !m.cfg.effects ||
                m.watched!=m.me || !h.active || h.active.record.id!=a.code) {
                edges[0].clear();edges[1].clear();return;
            }
            var mount:Boolean=a.action=="alt";
            var blunt:Boolean=mount && a.item.alt=="butt";
            var phase:Number=(a.poseAge-a.contact)/(a.poseAge<a.contact?a.contact:a.duration-a.contact);
            var intensity:Number=CameraRig.smooth(mount?-.43:-.56,-.06,phase)*
                (1-CameraRig.smooth(.025,mount?.33:.49,phase));
            var id:String=String(h.active.record.look || a.code)+"/"+a.action+"/"+m.me.incarnation;
            var light:uint=a.item.gold?GOLD:blunt?0xcad7ea:mount?0xffc37b:AQUA;
            var single:Boolean=a.action=="slash" && a.s.style=="pair" && !a.bladeDrive.joined;
            for (var i:int=0;i<2;i++) {
                var edge:BladeRibbon=edges[i];
                if (!intensity || single && (a.side<0)!=(i==1)) {edge.clear();continue;}
                edge.record(h.contactPoint(i),id,m.clock,a.age);
                edge.paint(ink,light,intensity*(blunt?.45:a.heavy?.9:.61),blunt?.065:mount?.08:.103,
                    blunt?5.4:a.heavy?10.7:6.5,a.landed && phase<.063 && phase>=0);
            }
        }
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
                if (u==m.watched && !m.spectator.external || !u.active || !u.alpha || u.pulse.charge<=0) continue;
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
            if (b.caster==m.watched.id && !m.spectator.external) {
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
        private function flare(a:Arsenal,tip:Vector3D,strength:Number,sign:int):void {
            if (strength<=0 || tip.w<=.05) return;
            var px:Number=tip.x,py:Number=tip.y;
            var col:uint=a.item.hero && a.item.fx ? uint("0x"+a.item.fx[2]) : 0xffb040;
            if (a.powers.fx>0) col=a.powers.flash=="awaken"?0xda89ff:0xff6b25;
            else if (a.item.gold) col=GOLD;
            var k:Number=(a.report>0 ? 61 : a.s.pellets>1 ? 47 : a.slot==1?27:34)*(.57+.47*strength);
            if (a.item.desc.indexOf("消声")>=0) k*=.38;
            ink.disk(px,py,k,col,.17*strength);ink.disk(px,py,k*.53,WHITE,.6*strength);
            for (var i:int=0;i<7;i++) {
                var t:Number=i*.898+a.chain*2.17*sign;
                var z:Number=k*(1+.48*Math.sin(i*13.39+a.chain*7));
                var u:Number=Math.cos(t),v:Number=Math.sin(t);
                ink.poly([px-5*v,py+5*u,px+z*u,py+z*v,px+5*v,py-5*u],col,strength);
                ink.poly([px-3*v,py+3*u,px+z*u*.72,py+z*v*.72,px+3*v,py-3*u],WHITE,strength);
            }
            ink.disk(px,py,k*.26,0xffffff,strength);
        }
        private function vortex(l:Lens,b:Object,age:Number,full:Boolean):void {
            if (age>.36 || b.length<.25) return;
            var fade:Number=1-age/.36;
            var color:uint=b.cyclone?0xff6087:0xffc754;
            // Use the launch basis, even when the player has already turned.
            var nx:Number=Math.cos(b.az),nz:Number=-Math.sin(b.az);
            var tx:Number=-b.dy*nz,ty:Number=b.dx*nz-b.dz*nx,tz:Number=b.dy*nx;
            var run:Number=b.length*Math.min(1,age/.088+.08);
            var start:Number=Math.min(run,Math.max(.47,(age-.10)*4.35*b.length));
            if (run<=start) return;
            var waves:int=full ? 3 : 1;
            for (var j:int=0;j<waves;j++) {
                var ox:Number,oy:Number,oz:Number;
                var count:int=full?19:12;
                for (var i:int=0;i<=count;i++) {
                    var t:Number=start+(run-start)*i/count;
                    var u:Number=t/b.length;
                    var turn:Number=u*12.4+age*24+j*2.0943951;
                    var radius:Number=(.055+.66*Math.sin(Math.PI*u))*(b.cyclone?1.27:1)*Math.min(1,t*.32);
                    var a:Number=radius*Math.cos(turn),v:Number=radius*Math.sin(turn);
                    var px:Number=b.sx+t*b.dx+a*nx+v*tx;
                    var py:Number=b.sy+t*b.dy+v*ty;
                    var pz:Number=b.sz+t*b.dz+a*nz+v*tz;
                    if (i>0 && l.segment(ox,oy,oz,px,py,pz)) {
                        if (full) ink.line(l.ax,l.ay,l.bx,l.by,color,5.6*fade,.26*fade);
                        ink.line(l.ax,l.ay,l.bx,l.by,j==1?WHITE:color,1.45*fade+.85,.76*fade);
                    }
                    ox=px;oy=py;oz=pz;
                }
            }
        }
        private function charged(x:Number,y:Number,k:Number,age:Number,tone:uint):void {
            var fade:Number=1-age/.22;
            var radius:Number=(6+age*118)*k;
            if (age<.13) ink.ring(x,y,radius,tone,1.7,.71*fade);
            for (var i:int=0;i<6;i++) {
                var theta:Number=i*1.0471976+age*1.23;
                var dx:Number=Math.cos(theta),dy:Number=Math.sin(theta);
                ink.line(x+dx*radius,y+dy*radius,x+dx*(radius+6*k),y+dy*(radius+6*k),tone,2.4*fade,.91*fade);
            }
        }
        private function flight(m:Match,l:Lens,p:Missile):void {
            if (!l.screen(p.x,p.y,p.z) || l.z<.65) return;
            var x:Number=l.x,y:Number=l.y,z:Number=l.z;
            var arrow:Boolean=p.type=="arrow";
            var d:Number=Math.min(arrow?2.3:6.1,Math.max(1,(arrow?6:21)/z));
            var color:uint=p.ice ? AQUA : p.type=="blast" ? 0xff9646 : GOLD;
            var a:Number=Math.min(1,p.age*22);
            var eye:Vector3D=l.eye;
            var dx:Number=p.x-eye.x,dy:Number=p.y-eye.y,dz:Number=p.z-eye.z;
            var depth:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            if (m.world.raycast(eye.x,eye.y,eye.z,dx,dy,dz,depth)<depth-.05) return;
            if (m.cfg.effects && l.segment(p.tailX,p.tailY,p.tailZ,p.x,p.y,p.z)) {
                var vx:Number=l.ax-l.bx,vy:Number=l.ay-l.by;
                var shrink:Number=Math.min(1,57/Math.max(1,Math.sqrt(vx*vx+vy*vy)));
                ink.line(x+vx*shrink,y+vy*shrink,x,y,color,d*1.4,.64*a);
            }
            if (!arrow) ink.disk(x,y,d+1,0x101828,.79*a);
            ink.disk(x,y,d,color,a);
            ink.disk(x-.36*d,y-.28*d,d*.49,WHITE,.94*a);
        }
        private function crystal(x:Number,y:Number,k:Number,age:Number,essential:Boolean):void {
            // An open ring of short, outward ice splinters. No solid disk
            // across the sightline, even on a point-blank fully drawn shot.
            var spread:Number=1-Math.exp(-age*15);
            var fade:Number=Math.max(0,1-age/.53);
            var distance:Number=(25+47*spread)*k;
            var count:int=essential?6:12;
            for (var i:int=0;i<count;i++) {
                var angle:Number=i*Math.PI*2/count+.14;
                var dx:Number=Math.cos(angle),dy:Number=Math.sin(angle);
                var width:Number=(1.2+1.65*fade)*k;
                var length:Number=(8+10*((i*13)%7)/6)*k*fade;
                var r:Number=distance*(.90+.03*((i*3)%7));
                var u:Number=x+dx*r,v:Number=y+dy*r;
                ink.poly([u+width*dy,v-width*dx,u+dx*length,v+dy*length,
                    u-width*dy,v+width*dx,u-dx*length*.48,v-dy*length*.48],AQUA,.9*fade);
                ink.line(u,v,u+dx*length,v+dy*length,WHITE,1.34,.9*fade);
            }
        }
        private function contactMark(m:Match,l:Lens,b:Object,age:Number):void {
            if (!m.cfg.effects || age>.24 || !l.screen(b.x,b.y,b.z)) return;
            var x:Number=l.x,y:Number=l.y;
            var light:Boolean=b.ward;
            var col:uint=b.tone;
            var strength:Number=Math.min(1.24,3.1/Math.max(1,l.z));
            var fade:Number=1-age/.24;
            fade*=fade;
            var count:int=light?12:b.saw?5:b.heavy?9:6;
            var palm:Number=light?1.28:b.saw?.57:b.heavy?1.08:.86;
            for (var j:int=0;j<count;j++) {
                var angle:Number=light?j*2.4:((j%2==0?1:-1)*(.4+j*.13)+.28*Math.sin(45*b.time+j));
                var vx:Number=Math.cos(angle)*b.side,vy:Number=Math.sin(angle);
                var speed:Number=strength*palm*(192+212*Math.abs(Math.cos(j*1.64+b.time*3)));
                var d:Number=speed*age;
                var px:Number=x+vx*d,py:Number=y+vy*d+327*age*age;
                var tail:Number=Math.min(d,27*fade*palm);
                ink.line(px-vx*tail,py-vy*tail,px,py,col,3.3*fade+.3,.86*fade);
                if (j%2==0) ink.line(px-vx*tail*.72,py-vy*tail*.72,px,py,WHITE,1.4,fade);
            }
            if (age<.11) {
                var width:Number=(light?48:b.saw?14:28)*strength*fade;
                ink.poly([x-width,y+width*.36,x-width*.055,y-width*.083,x+width,y-width*.36,
                    x+width*.06,y+width*.074],WHITE,.86*fade);
                ink.disk(x,y,width*.16,col,.46*fade);
            }
        }
        private const labelsX:Vector.<Number>=new Vector.<Number>(9,true);
        private const labelsY:Vector.<Number>=new Vector.<Number>(9,true);
        private function damageNotes(m:Match,l:Lens):void {
            // Lay out the newest target first so a spray into several
            // overlapping silhouettes cannot pile every number on the face.
            var seen:int=0;
            for (var i:int=m.popups.length-1;i>=0;i--) {
                var q:Object=m.popups[i];
                var elapsed:Number=m.clock-q.time;
                if (elapsed>=.87 || !l.screen(q.x,q.y,q.z) || l.z<.21) continue;
                var zoomed:Boolean=m.arms.scoped && m.arms.zoom>.83;
                var stepX:Number=zoomed?76:Math.min(100,45+87/l.z);
                var side:int=l.x>1165 ? -1 : l.x<115 ? 1 : q.side;
                var x:Number=l.x+stepX*side;
                var y:Number=Math.min(615,Math.max(91,l.y-12))-53*elapsed;
                var multi:Boolean=q.count>1;
                if (Math.abs(x-640)<62 && Math.abs(y-360)<56) x=640+side*78;
                var stable:Number=y;
                var mirrored:Number=l.x-stepX*side;
                var overlap:Boolean=true;
                for (var pass:int=0;pass<10 && overlap;pass++) {
                    if (pass) {
                        x=pass%2?mirrored:l.x+stepX*side;
                        y=stable+int(pass/2)*(stable<200?43:-43);
                        if (x<39 || x>1241 || y<60 || y>645) continue;
                        if (Math.abs(x-640)<56 && Math.abs(y-360)<56) continue;
                    }
                    overlap=false;
                    for (var j:int=0;j<seen;j++) {
                        if (Math.abs(x-labelsX[j])<96 && Math.abs(y-labelsY[j])<42) {overlap=true;break;}
                    }
                }
                if (overlap) continue;
                if (y<60 || y>645 || x<39 || x>1241) continue;
                labelsX[seen]=x;labelsY[seen++]=y;
                var fade:Number=Math.min(1,(.87-elapsed)*3);
                var pop:Number=1+(multi?.12:.22)*CameraRig.impulse(elapsed,.15,.036);
                var tone:uint=q.head?GOLD:q.kill?0xff9266:WHITE;
                var size:int=Math.round((q.head?25:21)*pop);
                ink.label(q.value,x,y,size,tone,"center",91,fade,true,0,true);
                if (multi) {
                    ink.plate(x-19,y+size+1,38,16,0x0b131c,.78*fade,4);
                    ink.label("×"+q.count,x,y+size+1,12,tone,"center",34,fade,false,.25,true);
                }
            }
        }
        private static function clear(m:Match,l:Lens,x:Number,y:Number,z:Number):Boolean {
            var dx:Number=x-l.eye.x,dy:Number=y-l.eye.y,dz:Number=z-l.eye.z;
            var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            return m.world.raycast(l.eye.x,l.eye.y,l.eye.z,dx,dy,dz,d)>=d-.006;
        }
        private function payload(m:Match,l:Lens,p:Payload):void {
            var blink:Number=p.pulse;
            if ((!m.cfg.effects && !blink) || p.age<.102 || !l.screen(p.renderX,p.renderY,p.renderZ) ||
                !clear(m,l,p.renderX,p.renderY,p.renderZ)) return;
            var col:uint=p.item.paint;
            var k:Number=Math.max(2.6,Math.min(31,53/l.z));
            if ((blink>.075 || p.id=="D019" && p.ttl<.13) && !p.echo) {
                ink.halo(l.x,l.y,4.7*k,0xfff58f,0xff4f23,.72*blink);
                ink.ring(l.x,l.y,k*(1.3+blink),0xffe871,1.8,.23+.62*blink);
            }
            if (p.rest || !m.cfg.effects) return;
            var d:Number=Math.min(.052,Math.max(0,(p.age-.106)*.49));
            var x:Number=p.x-p.vx*d,y:Number=p.y-p.vy*d,z:Number=p.z-p.vz*d;
            if (d>0 && !p.echo && clear(m,l,x,y,z) && l.segment(p.x,p.y,p.z,x,y,z)) {
                ink.line(l.ax,l.ay,l.bx,l.by,col,Math.max(1.8,k*.36),.39);
                ink.line(l.ax,l.ay,(l.bx+2*l.ax)/3,(l.by+2*l.ay)/3,WHITE,1,.81);
            }
        }
        private function detonation(m:Match,l:Lens,b:Object,age:Number):void {
            if (age>.76 || !clear(m,l,b.x,b.y,b.z)) return;
            var id:String=b.utility.id;
            var stun:Boolean=id=="D002",ice:Boolean=id=="D016";
            var rim:uint=ice?AQUA:stun?0xe1f7ff:b.utility.gold?GOLD:b.utility.paint;
            var k:Number=Math.max(.22,Math.min(1.22,7/l.z))*(b.second?.78:1);
            var fade:Number=1-age/.76;
            var x:Number=l.x,y:Number=l.y,t:Number;
            if (ice) {if (age<.53) crystal(x,y,k,age,!m.cfg.effects);return;}
            var energy:Number=Math.max(0,1-age/(stun?.38:.29));
            var radius:Number=k*(41+136*(1-Math.exp(-age*13)));
            ink.halo(x,y,radius*1.13,stun?0xfaffff:0xfff8b8,rim,.86*energy);
            if (energy>0) {
                ink.ring(x,y,radius*.89,rim,Math.max(1,3*k*energy),energy*.7);
                if (stun) {
                    ink.line(x-radius,y,x+radius,y,WHITE,k*5,.66*energy);
                    ink.line(x,y-radius*.64,x,y+radius*.64,WHITE,k*3,.5*energy);
                }
            }
            if (!m.cfg.effects) return;
            var i:int;
            if (!stun) for (i=0;i<7;i++) {
                t=2.399*i+b.time;
                var r:Number=k*(12+age*78);
                var spread:Number=k*age*(66+24*(i%3));
                ink.halo(x+Math.sin(t)*spread,y-Math.cos(t)*spread*.6-k*age*79,
                    r*1.75,0x604636,0x2e2428,.36*fade*(1-energy));
            }
            for (i=0;i<(stun?14:28);i++) {
                t=i*2.399+b.time*11;
                var sx:Number=Math.sin(t),sy:Number=Math.cos(t);
                var speed:Number=k*(1+Math.sin(i*3.32)*.53);
                var range:Number=speed*(21+196*(1-Math.exp(-age*4.8)));
                var px:Number=x+sx*range,py:Number=y+sy*range+k*age*age*213;
                var tail:Number=fade*(5+speed*19);
                ink.line(px,py,px-sx*tail,py-sy*tail,(i%2)?rim:0xffe2ad,1+speed*1.1,fade*.7);
                if (i%3==0) ink.disk(px,py,1.6*fade*speed,WHITE,fade);
            }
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
                if (grenade is Missile) {flight(m,lens,Missile(grenade));continue;}
                payload(m,lens,Payload(grenade));
            }
            warning(m,lens);
            for each (var b:Object in m.bursts) {
                age=m.clock-b.time;
                if (b.type=="edge") {contactMark(m,lens,b,age);continue;}
                if (b.type=="storm") {vortex(lens,b,age,m.cfg.effects);continue;}
                if (b.type=="beam" && age<.16) beamTrace(m,lens,b,age);
                if (!lens.screen(b.x,b.y,b.z)) continue;
                px=lens.x;py=lens.y;
                if (b.utility) {detonation(m,lens,b,age);continue;}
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
                var blow:Boolean=b.type=="blast" || b.type=="ice";
                var beam:Boolean=b.type=="beam";
                var enhanced:Boolean=Boolean(b.enhanced);
                col=b.enhanced=="awaken"?0xda89ff:b.type=="ember" || b.enhanced=="rage"?0xff6837:
                    b.gold?GOLD:b.type=="ice"?AQUA:b.type=="hit"?0xc6f97b:beam?0x65ffed:0xffc85f;
                k=Math.min(2,Math.max(.23,7/lens.z));
                if (m.cfg.effects && enhanced && age<.22 && b.type=="hit") charged(px,py,k,age,col);
                if (b.type=="ice" && b.missile) {
                    if (age<.53) crystal(px,py,Math.min(1.18,k),age,!m.cfg.effects);
                    continue;
                }
                if (b.type=="smoke") {
                    if (age<1.2) for (i=0;i<8;i++) ink.disk(px+k*42*Math.cos(i*4.8),py-42*age+k*21*Math.sin(i*3.8),k*60*Math.min(1,age*6),0x828c91,.32*(1-age/1.2));
                    continue;
                }
                if (age>(blow?.76:.28)) continue;
                if (!blow && !beam && !b.missile && age<.055 && a.isGun && a.flash>0 && a.zoom<.78 && m.cfg.effects) {
                    var tip:Vector3D=a.item.dual ? b.side<0 ? h.leftTip : h.rightTip : h.muzzle;
                    if (tip.w>.08) {
                        var brightness:Number=Math.max(0,.64-11*age);
                        if (enhanced || b.gold) ink.line(tip.x,tip.y,px,py,col,4,.46*brightness);
                        ink.line(tip.x,tip.y,px,py,enhanced?col:0xffdf95,enhanced?2.25:1.1,brightness);
                    }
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
            if (m.me.active && a.isGun && a.flash>0 && a.zoom<.68 &&
                a.s.effect!="arrow" && a.s.effect!="snow" && a.s.effect!="stone") {
                if (a.item.dual) {
                    flare(a,h.leftTip,Math.max(0,1-18*a.leftAge),-1);
                    flare(a,h.rightTip,Math.max(0,1-18*a.rightAge),1);
                } else flare(a,h.muzzle,a.flash,1);
            }
            bladeMotion(m,h);
            damageNotes(m,lens);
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

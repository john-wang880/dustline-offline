package dust {
    import flash.display3D.*;
    import flash.geom.*;
    /** Clock mapping only. The weapon never decides when a projectile or cut
     * is emitted. Branches align magazine latches and edge crossings exactly. */
    public final class FirstPerson {
        private var ctx:Context3D,h:Hands,actors:Actors;
        public var frame:Number=0,left:Number=-1,clip:String="",progress:Number=0;
        public function FirstPerson(c:Context3D,hands:Hands,cast:Actors) {
            ctx=c;h=hands;actors=cast;
        }
        private function frameOf(r:Object,name:String,u:Number):Number {
            var span:Array=r.clips[name] || r.clips.aim;
            return span[0]+(span[1]-span[0])*Math.max(0,Math.min(1,u));
        }
        private function shot(r:Object,age:Number,sign:int):Number {
            var marks:Array=r.shots;
            if (!marks || !r.clips[marks[0]]) return frameOf(r,"shoot",Math.min(1,age/.4));
            var clipName:String=marks[0],table:Array=sign<0 && marks[3].length ? marks[3] : marks[2];
            var start:int=r.clips[clipName][0],end:int=r.clips[clipName][1];
            var hit:int=table.length ? int(table[0]) : 1;
            var next:int=table.length>1 ? Math.max(hit+1,table[1]-1) : Math.min(end-start,hit+Math.round(r.stats.period*19));
            var span:Number=Math.min(.91,Math.max(.1,r.stats.period));
            if (age>=span) return frameOf(r,"aim",.5);
            // The first pulse is the authored muzzle-open pose. Avoid playing
            // the second demonstration shot on a single trigger pull.
            var f:Number=start+hit+(next-hit)*Math.min(1,age/span);
            if (table.length==1 && r.stats.period>.64) f=start+hit+(end-start-hit)*CameraRig.smooth(0,span,age);
            return Math.min(end,f);
        }
        private function latch(t:Array,u:Number):Number {
            if (t[6]<=0) return u;
            if (t[7]>0) {
                var a:Number=Math.max(.28,t[5]-Math.min(.41,Math.max(.26,t[7]-t[6])));
                if (u<a) return u*t[6]/a;
                if (u<t[5]) return t[6]+(t[7]-t[6])*(u-a)/(t[5]-a);
                return t[7]+(1-t[7])*(u-t[5])/(1-t[5]);
            }
            var x:Number=t[5],y:Number=t[6],l:Number=y/x,r:Number=(1-y)/(1-x);
            var d:Number=2*l*r/(l+r);
            if (u<x) {var v:Number=u/x;return y*v+(d-l)*x*v*v*(v-1);}
            v=(u-x)/(1-x);
            return y+(1-y)*v+(d-r)*(1-x)*v*(1-v)*(1-v);
        }
        private function reloadProgress(a:Arsenal,t:Array,q:Number):Number {
            if (!a.s.shell) return latch(t,q);
            var k:Number=a.mag[a.slot]/a.maxima[a.slot];
            var last:Boolean=a.mag[a.slot]+1>=a.maxima[a.slot] || a.reserve[a.slot]<=1;
            var b:Number=a.firstShell?.26:0,e:Number=last?.79:1;
            if (q<b) return .105*q/b;
            if (q>e) return .906+.094*(q-e)/(1-e);
            return .105+.801*(k+(q-b)/(e-b)/a.maxima[a.slot]);
        }
        public function draw(m:Match):void {
            var a:Arsenal=m.arms,c:CameraRig=m.cam,u:Fighter=m.me;
            if (!u.active || m.watched!=u || a.scoped && a.zoom>.83) return;
            ctx.clear(0,0,0,0,1,0,Context3DClearMask.DEPTH);
            var effect:Number=m.cfg.effects?1:0;
            if (u.infected) {
                c.near.perspective(65,.02,9);
                actors.drawClaws(c.near.projection,m.clock,{alpha:u.alpha,heavy:a.heavy,side:a.side,
                    beam:a.beam,charge:u.pulse.progress,recoil:a.beam?CameraRig.impulse(a.shotAge,.24,.044):0,
                    attack:a.action=="claw"?a.u:0,contact:a.contact>0?a.contact/a.duration:.36,
                    hit:Math.max(0,u.hit),move:c.move,swayX:c.swayX*effect,swayY:c.swayY*effect,
                    lift:c.lift*effect,airborne:!u.body.grounded});
                return;
            }
            h.equip(a.powers.appearance(a));
            var r:Object=a.item,t:Array=r.t;
            var age:Number=a.poseAge,q:Number=a.u,aim:Number=a.zoom;
            var releaseMix:Number=0,releaseOrigin:Number=0;
            clip=a.action;progress=q;
            left=-1;
            var bd:BladeDrive=a.bladeDrive;
            if (bd.active) {
                clip="slash";
                var spin:Number=CameraRig.smooth(.02,.97,a.heat);
                progress=spin*(Number(r.cut[0])+effect*(.005*Math.sin(87*bd.spin)+.009*Math.sin(50.2655*bd.spin)));
            } else if (clip=="link") {
                var phase:Number=bd.joined?q:1-q;
                progress=SwingClock.linkPhase(phase);
            } else if (a.cutting) {
                var strike:Number=a.contact;
                var pull:Number=Math.min(1,age/strike);
                var follow:Number=Math.max(0,(age-strike)/(a.duration-strike));
                var both:Boolean=a.code=="C035" && bd.joined;
                progress=SwingClock.fraction(r,clip,age,strike,a.duration,a.side<0,both);
                if (SwingClock.paired(r,clip,both)) {
                    releaseMix=SwingClock.guard(a.side<0,age,strike,a.duration);
                    releaseOrigin=frameOf(r,"aim",.5);
                }
                if (!r.clips[clip]) {clip="aim";progress=.5;}
            } else if (clip=="draw") {
                progress=q+.68*q*(1-q)*(.98-q);
            } else if (clip=="reload") {
                clip=r.clips.reload?"reload":"nock";
                progress=reloadProgress(a,t,q);
            } else if (clip=="pull") {clip="throw";progress=Math.min(.37,q*.44);}
            else if (clip=="throw") progress=q<.25?.37+.225*q/.25:.595+.405*(q-.25)/.75;
            else if (a.powers.time>0 && r.clips[a.powers.gesture]) {
                clip=a.powers.gesture;progress=1-a.powers.time/a.powers.length;
            }
            else if (a.report>0 && r.clips.alt) {
                clip="alt";
                progress=CameraRig.smooth(0,1,1-a.report/.38);
            }
            else if (a.cocked && a.shotAge>.185 && r.clips.zoom) {clip="zoom";progress=.89;}
            else if (a.heat>0 && r.clips.spin && a.shotAge>=Math.max(.12,r.stats.period)) {clip="spin";progress=a.heat;}
            else if (a.tensing || a.s.charge && a.shotAge<Math.min(.66,r.stats.period)) {
                clip=r.shots[0];
                var distance:Number=Math.max(1,r.clips[clip][1]-r.clips[clip][0]);
                var stop:Number=(r.shots[2][0]-1)/distance;
                if (a.tensing) progress=Math.min(.606,stop)*a.heat;
                else {
                    var snap:Number=r.shots[2][0]/distance;
                    var opening:Number=Math.min(1,a.shotAge/Math.min(.66,r.stats.period));
                    progress=snap+(1-snap)*opening*(1.34-.34*opening);
                    if (a.shotAge<.058) {
                        releaseMix=(1-CameraRig.smooth(0,.058,a.shotAge))*.74;
                        releaseOrigin=frameOf(r,clip,Math.min(.606,stop)*a.releasePower);
                    }
                }
            }
            else if (a.tipCue>0 && r.clips.tip) {clip="tip";progress=1-a.tipCue/.56;}
            else if (a.isGun && !a.s.charge && a.shotAge<Math.min(.91,Math.max(.12,r.stats.period))) clip="shoot";
            else if (aim>.02 && r.clips.zoom) {clip="zoom";progress=aim;}
            else {clip="aim";progress=.5+.29*Math.sin(m.clock*2.04);}
            if (clip=="shoot" && !a.s.charge) {
                frame=shot(r,r.dual?a.rightAge:a.shotAge,1);
                if (r.dual) left=shot(r,a.leftAge,-1);
            } else frame=frameOf(r,clip,progress);
            // Only the hands carry turn lag. Their own lens compensates the
            // changing world FOV and leaves the reticle stable in mid-air.
            var sway:Number=effect*(1-.88*aim)*(a.cutting?.37:1);
            var step:Number=c.move*sway;
            h.x=.0043*step*Math.sin(c.phase)+.0037*sway*c.strafe;
            h.y=c.lift*sway+.0014*Math.sin(m.clock*2.21)*sway;
            h.z=.0019*step*Math.cos(c.phase*2);
            h.ry=-.49*sway*c.swayX;
            h.rx=sway*(.52*c.swayY-.018*c.hop+.021*c.land);
            h.rz=sway*(.014*c.strafe-.16*c.swayX+.0038*Math.sin(c.phase)*c.move);
            h.aim=aim;h.flash=a.flash;h.side=a.side;
            h.scale=1.0;
            h.horizontal=(a.slot==1 && !r.dual && !u.hero ? .067 : a.isGun ? .014 : .0)*(1-aim);
            h.vertical=(a.isGun ? a.slot==1 ? -.124 : -.064 : -.009)*(1-aim);
            // Cant complete hand rigs around the eye. The world camera and
            // launch origin stay fixed and a held arrow clears the reticle.
            if (a.code=="A110" || a.code=="A125") {
                var moon:Boolean=a.code=="A125";
                var full:Number=a.tensing ? CameraRig.smooth(0,1,a.heat) :
                    a.releasePower*(1-CameraRig.smooth(.02,.28,a.shotAge));
                h.scale=moon?.827:.868;
                h.horizontal+=(moon?.344:.36)-full*(moon?.019:.04);
                h.vertical-=moon?.11:.159;
                h.rz-=moon?.172:.137;
            }
            if (bd.active) {
                h.x+=.003*effect*spin*Math.sin(bd.spin*72);
                h.y+=.0016*effect*spin*Math.sin(bd.spin*95);
                h.z-=.013*spin;h.ry+=.005*spin*effect*Math.sin(bd.spin*61);
            }
            if (clip=="throw") {
                var outCast:Number=CameraRig.smooth(.402,.675,progress)*(1-CameraRig.smooth(.782,1,progress));
                h.horizontal+=.267*outCast;
                h.vertical-=.226*outCast;
                h.scale=1-.112*outCast;
            }
            if (a.code=="C035" && bd.joined && a.cutting) h.z-=.019*Math.sin(Math.PI*q);
            if (clip=="skill") {
                var sweep:Number=CameraRig.smooth(0,.23,progress)*(1-CameraRig.smooth(.69,1,progress));
                var storm:Boolean=a.code=="A120";
                h.horizontal+=(storm ? .182 : .061)*sweep;
                h.vertical-=(storm ? .216 : .064)*sweep;
                h.rz-=(storm ? .105 : .032)*sweep;
            }
            if (clip=="draw") {
                var out:Number=1-CameraRig.smooth(0,.67,q);
                var lock:Number=Math.sin(Math.PI*CameraRig.smooth(.46,1,q));
                h.x+=.016*out;h.y+=-.034*out+.006*lock;h.z-=.016*lock;
                h.rx+=-.16*out+.032*lock;h.ry+=.048*out;
                h.rz+=Number(t[1])/Lens.DEG*(out-.27*lock);
            } else if (a.cutting) {
                var load:Number=Math.sin(Math.PI*pull);
                var power:Number=Math.sin(Math.PI*CameraRig.smooth(.59,1.34,age/a.contact));
                var release:Number=Math.sin(Math.PI*CameraRig.smooth(0,.79,follow));
                var cut:Number=a.heavy?1:.61;
                if (a.action=="alt") {
                    if (r.alt=="butt") {
                        h.rx+=.31*load+.19*release;
                        h.ry+=-.28*load+.19*power+.12*release;
                        h.rz+=.32*load-.24*power-.22*release;
                        h.x+=.022*load-.024*power;h.z-=.041*power;
                        if (a.code=="A077" || a.code=="A108") {h.ry+=.93*power;h.rz-=.37*power;}
                    } else if (a.code=="A113" || a.code=="A064") {
                        h.rx+=.35*load-.14*power;h.rz-=.17*load;h.ry-=.11*load;
                        h.y+=.021*load-.017*power;h.z-=.022*power;
                    } else {
                        h.rx+=.073*load-.031*power;
                        h.ry+=.08*power-.051*load;
                        h.x-=.017*power;h.z+=.033*load-.055*power;
                        h.rz+=.09*(load-release);
                    }
                } else {
                    h.rz+=(-.117*load+.11*release)*a.side*cut;
                    h.rx+=.047*(load-release)*cut;
                    h.y+=.006*load*cut-.016*release*cut;
                    h.x+=.014*a.side*(load-release)*cut;
                    h.z+=.001*Number(t[2])*cut*(load-1.3*release);
                }
                h.z+=.017*c.pulse;h.rx+=.032*c.pulse;
                h.ry-=.02*c.direction*c.pulse;
            } else if (a.report>0) {
                var pulse:Number=CameraRig.impulse(.38-a.report,.36,.064);
                h.rx+=.069*pulse;h.z+=.027*pulse;h.rz+=.014*pulse;
            } else if (clip=="reload" || clip=="nock") {
                var tap:Number=CameraRig.impulse(age-a.reloadAt,.138,.026);
                h.y+=.0043*tap;h.rz+=.025*tap;h.rx-=.046*tap;
            } else if (a.isGun) {
                var settle:Number=Math.max(.09,Number(t[4]));
                var kick:Number=CameraRig.impulse(a.shotAge,settle,Math.min(.04,settle*.22))*(1-.73*aim);
                if (left>=0) {
                    var peakTime:Number=Math.min(.04,settle*.22);
                    var kickLeft:Number=CameraRig.impulse(a.leftAge,settle,peakTime);
                    var kickRight:Number=CameraRig.impulse(a.rightAge,settle,peakTime);
                } else {
                    h.rx+=Number(t[3])/Lens.DEG*kick;
                    h.rz+=Number(t[3])/Lens.DEG*.35*kick*a.side;
                    h.z+=Number(t[2])*.0016*kick;
                }
            }
            var mix:Number=a.reloadBlend;
            var frozen:Number=mix>0 ? frameOf(r,r.clips.reload?"reload":"nock",reloadProgress(a,t,a.loadProgress)) : -1;
            if (releaseMix>0) {mix=releaseMix;frozen=releaseOrigin;}
            h.draw(frame,left,frozen,mix,left>=0?kickLeft:0,left>=0?kickRight:0,
                   a.action=="throw" && a.confirmed);
        }
    }
}

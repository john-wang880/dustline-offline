package dust {
    /** Aim and presentation use distinct signals. Recoil influences the next
     * bullet. Head bob, land compression and knife emphasis are visual only.
     * Analytic spring decay remains stable when the render cadence varies. */
    public final class CameraRig {
        public var world:Lens=new Lens(),near:Lens=new Lens();
        public var yaw:Number=0,pitch:Number=0,hurt:Number=0;
        public var lift:Number=0,move:Number=0,phase:Number=0,strafe:Number=0;
        public var swayX:Number=0,swayY:Number=0,pulse:Number=0,direction:Number=1;
        public var land:Number=0,hop:Number=0,drop:Number=0;
        private var m:Match;
        private var kickX:Number=0,kickY:Number=0,velocityX:Number=0,velocityY:Number=0;
        private var targetMove:Number=0,age:Number=4,intensity:Number=0,landAge:Number=5;
        private var lean:Number=0,recover:Number=0,air:Number=0;
        public function CameraRig(game:Match) {m=game;}
        public function get aimPitch():Number {return pitch+kickY;}
        public function get aimYaw():Number {return yaw+kickX;}
        public function reset(az:Number):void {
            yaw=az;pitch=-.068;
            kickX=kickY=velocityX=velocityY=lean=move=swayX=swayY=land=hop=drop=0;
            lift=phase=strafe=air=recover=targetMove=pulse=intensity=hurt=0;
            landAge=age=4;direction=1;
        }
        public function look(dx:Number,dy:Number,ads:Number):void {
            var scoped:Number=(m.arms.scoped ? .256/(1+m.arms.scopeBlend) : .60)*m.cfg.scope;
            var factor:Number=.0022*m.cfg.sensitivity*(1+(scoped-1)*ads);
            yaw-=dx*factor;
            pitch=Math.max(-1.47,Math.min(1.47,pitch-dy*factor));
            swayX=Math.max(-.083,Math.min(.083,swayX+dx*factor*.31));
            swayY=Math.max(-.069,Math.min(.069,swayY+dy*factor*.22));
        }
        public function fire(value:Number,chain:int,hand:int,heavy:Boolean):void {
            var force:Number=value*(heavy ? 1.21 : .76)*(1-.47*m.arms.zoom);
            velocityY+=force*(.72+Math.min(8,chain)*.037);
            velocityX+=force*((m.rand()-.5)*.38+Math.sin(chain*1.54)*.10);
            kickY=Math.min(.099,kickY+.0031*force);
            lean+=.0031*hand*force;
            recover=Math.min(.3,recover+.026);
        }
        public function strike(heavy:Boolean,side:int,kill:Boolean,blade:Boolean):void {
            // advance() often ran before collision. Make the contact frame
            // visible immediately, even when this is the round's last cut.
            age=0;intensity=(heavy?1:.65)*(kill?1.28:.85)*(blade?1:.79);
            direction=side;pulse=intensity;
        }
        public function advance(dt:Number):void {
            var p:Motor=m.me.body;
            age+=dt;landAge+=dt;
            hurt=Math.max(0,hurt-dt);
            var speed:Number=Math.sqrt(p.vx*p.vx+p.vz*p.vz);
            targetMove=p.grounded || p.climbing ? Math.min(1,speed/5.3) : .14;
            move+=(targetMove-move)*(1-Math.exp(-dt*15));
            phase+=Math.min(7,speed)*dt*1.63;
            strafe+=((p.vx*Math.cos(yaw)-p.vz*Math.sin(yaw))/6-strafe)*(1-Math.exp(-dt*15));
            if (p.launched) hop=1;
            if (p.landed) {landAge=0;drop=Math.min(1.24,Math.max(0,(p.landSpeed-1.2)/7));}
            land=drop*impulse(landAge,.254,.075);
            hop*=Math.exp(-dt*7.5);
            air+=((p.grounded ? 0 : Math.min(1,Math.max(-1,p.vy*.118)))-air)*(1-Math.exp(-dt*15));
            lift=(-.021*land+.009*hop-.016*air+.0028*move*Math.sin(phase*2));
            pulse=age<.24 ? intensity*(Math.exp(-age*15)*Math.cos(age*31))*(1-smooth(.18,.24,age)) : 0;
            swayX*=Math.exp(-dt*14.9);swayY*=Math.exp(-dt*17.1);lean*=Math.exp(-dt*14);
            recover=Math.max(0,recover-dt);
            var k:Number=m.arms.scoped ? 18 : recover>0?14.2:18;
            var decay:Number=Math.exp(-dt*k),x:Number=kickX,y:Number=kickY;
            kickX=(x+(velocityX+k*x)*dt)*decay;
            kickY=Math.min(.121,(y+(velocityY+k*y)*dt)*decay);
            velocityX=(velocityX-k*(velocityX+k*x)*dt)*decay;
            velocityY=(velocityY-k*(velocityY+k*y)*dt)*decay;
        }
        public function view():Lens {
            if (m.console.flying) return m.console.project(world);
            if (m.spectator.valid) return m.spectator.view(world);
            var a:Arsenal=m.arms,p:Motor=m.watched.body;
            var self:Boolean=m.watched==m.me;
            var amount:Number=self && m.cfg.effects ? 1 : 0;
            var zoom:Number=self ? a.zoom : 0;
            var head:Number=amount*(1-.82*zoom);
            var stride:Number=move*head;
            // Magnification is a ratio of focal lengths, not degrees.
            var lens:Number=a.scoped ? 2*Lens.DEG*Math.atan(Math.tan(65.3/(2*Lens.DEG))/(4+4*a.scopeBlend)) : a.isGun && a.s.sight=="optic" ? 43.1 : 51.4;
            var fov:Number=65.3+zoom*(lens-65.3);
            var twist:Number=0,raise:Number=0,turn:Number=0,press:Number=0;
            if (head>0 && a.cutting && a.contact>0) {
                var ageOfPose:Number=a.poseAge;
                var wind:Number=Math.min(1,ageOfPose/a.contact);
                var rest:Number=Math.max(0,(ageOfPose-a.contact)/(a.duration-a.contact));
                var energy:Number=(a.heavy?1:.47)*(1-a.reloadBlend);
                var draw:Number=energy*impulse(wind,1,.58);
                var strike:Number=energy*ViewPose.drive(wind,rest);
                var trail:Number=energy*impulse(rest,.78,.29);
                if (a.action=="alt" && a.item.alt=="butt") {
                    twist=.014*draw-.013*strike-.009*trail;
                    turn=-.006*draw+.008*strike+.004*trail;
                    raise=.004*draw-.008*strike+.003*trail;
                } else if (a.action=="alt" && a.item.alt=="bayonet") {
                    // A straight thrust pushes along the sight line, with a
                    // narrower horizontal swing than the stock or blade.
                    press=.32*draw-.88*strike+.17*trail;
                    twist=.003*draw-.004*strike;
                    raise=.0025*draw-.0035*strike;
                } else {
                    twist=a.side*(.012*draw-.012*strike-.009*trail);
                    turn=a.side*(-.005*draw+.005*strike+.004*trail);
                    raise=.0068*draw-.004*strike-.0052*trail;
                }
            }
            world.perspective(fov+head*(land*.42-.32*hop-pulse*1.38+press),.048,420);
            var vertical:Number=.0039*stride*Math.sin(phase*2)-.034*head*land;
            var tilt:Number=head*(lean-.0037*strafe+.016*direction*pulse+twist);
            var az:Number=self ? aimYaw+head*(pulse*.009*direction+turn) : m.watched.yaw;
            var el:Number=self ? aimPitch+head*(-.0042*land-.010*pulse+raise+hurt*.083) : -.11;
            world.place(p.x,p.eyeY+vertical,p.z,az,el,tilt);
            return world;
        }
        public static function cubic(x:Number):Number {
            return x<0 ? 0 : x>1 ? 1 : x*x*(3-2*x);
        }
        public static function smooth(a:Number,b:Number,x:Number):Number {return cubic((x-a)/(b-a));}
        public static function impulse(time:Number,span:Number,peak:Number):Number {
            if (time<0 || time>=span) return 0;
            return time<peak ? cubic(time/peak) : 1-smooth(peak,span,time)-.13*Math.sin(Math.PI*smooth(peak,span,time));
        }
    }
}

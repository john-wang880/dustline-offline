package dust {
    internal final class ActorsPose {
        private static const IDLE:int = 0, WALK:int = 1, RUN:int = 2, AIR:int = 3;
        private static const LAND:int = 4, STRIKE:int = 5, RELOAD:int = 6;
        private static const DOWN:int = 7, LOW:int = 8, OFFHAND:int = 9;
        private static const MAUL:int = 6, BASH:int = 9;
        private static const BLADE:int = 10, THRUST:int = 11, SLICE:int = 12;
        private static const READY:int=13, PAIR:int=14;

        public var a:int, b:int, layer:int;
        public var model:int = -1;
        private var gait:Number, previousTime:Number = -1000;
        private var px:Number, pz:Number, angle:Number = 0;
        private var airborne:Boolean, reverse:Boolean, offhand:Boolean;
        private var lift:Number = -10, touch:Number = -10, action:Number = 0;
        private var clip:int = -1, previousFrame:int, frame:int;
        private var transition:Number = -10;
        private var tilt:Number = 0, pace:Number = 0;
        private var knife:Number = 0;
        private var motion:BodyMotion = new BodyMotion();
        private var life:int=-1;

        public function ActorsPose() {}

        private static function unit(x:Number):Number {
            return x < 0 ? 0 : (x > 1 ? 1 : x);
        }

        private static function smooth(x:Number):Number {
            x = unit(x);
            return x*x*(3-2*x);
        }

        public function update(mesh:ActorsMesh, kind:int, item:Object, time:Number,
                               constants:Vector.<Number>):void {
            var id:int = item.id, x:Number = item.x, z:Number = item.z;
            var dt:Number = time-previousTime, dx:Number = x-px, dz:Number = z-pz;
            var reset:Boolean = model != kind || life!=int(item.life) || dt > .22 || dt < 0 ||
                dx*dx+dz*dz > (.64+dt*17)*(.64+dt*17);
            var inAir:Boolean = Boolean(item.airborne);
            if (reset) {
                model = kind;life=int(item.life);
                gait = (id*.3712)%1;
                dt = dx = dz = angle = action = 0;
                airborne = reverse = false;
                touch = transition = time-1;
                offhand = Boolean(id & 1);
                clip = -1;
                knife = item.blade ? 1 : 0;
            }
            previousTime = time;
            px = x;
            pz = z;
            var bearing:Number=motion.turn(item.yaw,dt,kind<2,Number(item.wind || 0),reset);
            var c:Number = Math.cos(bearing), s:Number = Math.sin(bearing);
            var travel:Number = Math.sqrt(dx*dx+dz*dz);
            // Drive cadence from actual travel. Velocity is a useful starting
            // estimate on spawn, but cannot make a blocked actor run in place.
            var vx:Number = dt ? dx/dt : Number(item.vx || 0);
            var vz:Number = dt ? dz/dt : Number(item.vz || 0);
            var speed:Number = Math.sqrt(vx*vx+vz*vz);
            pace += (speed-pace)*(reset ? 1 : 1-Math.exp(-dt*28));
            var standing:Boolean = pace < (clip == IDLE ? .25 : .18);
            var mix:Number=BodyMotion.runMix(pace,kind);
            var running:Boolean=mix>=(clip==RUN?.455:.545);
            var dead:Number = item.dead ? unit(item.dead) : 0;
            var forward:Number = -s*vx-c*vz, sideways:Number = c*vx-s*vz;
            var steer:Number = 0;
            if (!standing && !inAir && dead == 0) {
                if (Math.abs(forward) > speed*.3) reverse = forward < 0;
                steer = speed > .08 ? Math.atan2(reverse ? sideways : -sideways, Math.abs(forward)) : angle;
                steer = Math.max(-1.03, Math.min(1.03, steer));
                // Two footfalls per cycle. These distances are measured from
                // the planted heel samples, including the alpha's body scale.
                var step:Number=BodyMotion.stride(mix,kind);
                gait += (reverse ? -travel : travel)/step;
                gait -= Math.floor(gait);
            }
            angle += (steer-angle)*(reset ? 1 : 1-Math.exp(-dt*17));
            if (inAir && !airborne) lift = time;
            if (!inAir && airborne) touch = time;
            airborne = inAir;
            var next:int = standing ? IDLE : (running ? RUN : WALK);
            var p:Number = standing ? (time*.505+id*.291)%1 : gait;
            if (dead > 0) {
                next = DOWN;
                p = dead;
            } else if (inAir) {
                next = AIR;
                p = item.vy != null ? unit(.49-Number(item.vy)*.064) : unit((time-lift)/.71);
            } else if (time-touch < (standing ? .217 : .135)) {
                next = LAND;
                p = unit((time-touch)/(standing ? .217 : .135));
            } else if (item.crouch > .46) {
                next = LOW;
                p = 0;
            }
            if (next != clip) {
                if (clip>=0 && !((clip==RUN || clip==WALK) && (next==RUN || next==WALK))) {
                    transition = time;
                    previousFrame = frame;
                }
                clip = next;
            }
            var count:int = mesh.length[clip];
            var cursor:Number = p*(clip <= RUN ? count : count-1);
            var base:int = int(cursor);
            var f:Number = cursor-base;
            a = mesh.start[clip]+base;
            b = base+1 < count ? a+1 : (clip <= RUN ? mesh.start[clip] : a);
            frame = f < .5 ? a : b;
            var layerMix:Number = 1-smooth((time-transition)/(clip == LAND ? .045 : .115));
            var upperMix:Number = 0;
            layer = layerMix > 0 ? previousFrame : frame;

            // Match the foot phase of the two gaits. A slowed runner should
            // shorten stride smoothly instead of holding an old leg pose.
            if ((clip==WALK || clip==RUN) && mix>0 && mix<1 && layerMix<.01) {
                var secondary:int=clip==RUN ? WALK : RUN;
                var length:int=mesh.length[secondary];
                layer=mesh.start[secondary]+int(gait*length+.5)%length;
                layerMix=clip==RUN ? 1-mix : mix;
            }
            var attack:Number = item.attack ? unit(item.attack) : 0;
            if (attack > 0 && (action <= 0 || attack < action-.35)) offhand = !offhand;
            action = attack;
            var load:Number = kind >= 2 && item.reload ? unit(item.reload) : 0;
            var blade:Boolean = item.blade && mesh.length[BLADE] > 0;
            knife = blade ? Math.min(1,knife+dt*9.5) : 0;
            var draw:Number=mesh.mounts && item.draw?unit(item.draw):0;
            var pair:Boolean=item.paired && !blade && !attack && !draw && !load;
            if (dead == 0 && (blade || pair || draw || attack > 0 || (load > 0 && mesh.length[RELOAD] > 0))) {
                // Foreground hands interpolate through contact. The gait
                // sample remains independent, so reloading never stops feet.
                var gesture:int = attack > 0 ? STRIKE : RELOAD;
                var marker:Number = 0;
                if (blade) {
                    gesture = BLADE;
                    marker = .38;
                } else if (kind < 2) {
                    gesture = item.heavy && mesh.length[MAUL] ? MAUL : (offhand ? OFFHAND : STRIKE);
                    marker = .36;
                } else if (kind == 4) {
                    marker = .46;
                } else if (draw) gesture=READY;
                else if (pair) gesture=PAIR;
                else if (attack>0) {
                    if (item.method=="butt") {
                        gesture=BASH;marker=.608;
                    } else if (item.method=="bayonet" || item.method=="fang") {
                        gesture=THRUST;marker=.49;
                    } else if (item.method=="saber") {
                        gesture=SLICE;marker=.458;
                    }
                }
                p = gesture==READY ? draw : pair ? (time*.64+id*.37)%1 : blade || attack > 0 ? attack : load;
                if (marker && item.contact > 0 && item.contact < 1) {
                    var contact:Number = item.contact;
                    p = p <= contact ? p*marker/contact :
                        marker+(p-contact)*(1-marker)/(1-contact);
                }
                cursor = p*(mesh.length[gesture]-1);
                base = int(cursor);
                a = mesh.start[gesture]+base;
                b = base+1 < mesh.length[gesture] ? a+1 : a;
                f = cursor-base;
                layer = frame;
                layerMix = 1;
                var onset:Number = kind >= 2 && kind < 4 && gesture == STRIKE ? .035 : .086;
                upperMix = blade ? -smooth(knife) : pair?-1 :
                    (gesture==READY ? -1 : -smooth(p/onset))*(1-smooth((p-.86)/.14));
            }

            var flash:Number = item.hit ? unit(item.hit) : 0;
            var shield:Number = item.protect ? unit(item.protect*6)*(.85+.15*Math.cos(time*14)) : 0;
            var recoil:Number = flash*flash*(1-dead);
            var tint:Number = ((id*7)%5-2)*.105;
            var hip:Number = mesh.height[a]+f*(mesh.height[b]-mesh.height[a]);
            var look:Number = Math.max(-.74,Math.min(.69,Number(item.pitch || 0)));
            tilt += (look-tilt)*(reset ? 1 : 1-Math.exp(-dt*16));
            var bend:Number = tilt*(1-dead)*(kind < 2 ? .61 : 1);
            constants[0] = c;
            constants[1] = s;
            constants[4] = x;
            constants[5] = item.y;
            constants[6] = z;
            constants[8] = f;
            constants[9] = layerMix;
            constants[10] = upperMix;
            constants[11] = recoil;
            constants[12] = Math.cos(angle)-1;
            constants[13] = Math.sin(angle);
            constants[14] = (id & 1 ? -.032 : .032)*recoil-
                motion.bank*.038*mix*(1-dead)*(inAir?0:1);
            constants[15] = -.049*recoil-upperMix*(mesh.height[layer]-hip);
            constants[32] = tint;
            constants[33] = kind < 2 ? -.05 : -.44*tint;
            constants[34] = -tint;
            constants[36] = (kind == 4 ? .32 : .064)+.057*shield;
            constants[37] = (kind < 2 ? .024 : .106)+.44*shield;
            constants[38] = (kind < 2 ? .016 : .16)+.83*shield;
            constants[44] = Math.cos(bend)-1;
            constants[45] = Math.sin(bend);
            constants[46] = kind == 1 ? 1.36 : 1.22;
        }
    }
}

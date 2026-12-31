package dust {
    /**
     * Position is the sole centre in metres. A fighter never gains altitude
     * from a horizontal collision. Tuck retracts the soles along the existing
     * jump arc and does not give the head another jump impulse.
     */
    public final class Motor {
        public static const HEIGHT:Number = 1.78;
        public static const TUCK:Number = .34;
        public static const GRAVITY:Number = 22;
        public static const JUMP:Number = 8.26;
        public static const AIR_BRAKE:Number = 13;
        public static const GRACE:Number = .085;
        public static const BUFFER:Number = .120;
        private static const EPS:Number = .00001;

        public var world:CollisionWorld;
        public var x:Number = 0, y:Number = 0, z:Number = 0;
        public var vx:Number = 0, vy:Number = 0, vz:Number = 0;
        public var local:Boolean = true;
        public var infected:Boolean = false, alpha:Boolean = false, ascended:Boolean = false;
        public var meleeOnly:Boolean = false;
        public var grounded:Boolean, climbing:Boolean, blocked:Boolean;
        public var launched:Boolean, landed:Boolean;
        public var landSpeed:Number = 0, takeoffY:Number = 0, tuckRatio:Number = 0;
        public var landX:Number = 0, landY:Number = 0, landZ:Number = 0;
        public var footfall:String = "step";

        private var grace:Number = 0, buffer:Number = 0;
        private var jumpDown:Boolean, autoTuck:Boolean, inJump:Boolean;
        private var ladderLock:Boolean, ladderDelay:Number = 0;
        private var carryX:Number = 0, carryZ:Number = 0;
        private var eyeBend:Number = 0;

        public function Motor(scene:CollisionWorld) {
            world = scene;
        }

        public function get radius():Number { return local ? .325 : .345; }
        public function get height():Number { return HEIGHT - TUCK*tuckRatio; }
        public function get eyeY():Number { return y+height-.19-eyeBend; }
        public function get chestY():Number { return y+height-.58; }
        public function get jumpSpeed():Number {
            return infected ? (ascended ? 11.59 : 10.45)+(alpha ? .36 : 0) : JUMP;
        }

        public function reset(px:Number, py:Number, pz:Number):void {
            x = px;
            y = py;
            z = pz;
            vx = vy = vz = 0;
            carryX = carryZ = tuckRatio = eyeBend = 0;
            jumpDown = ladderLock = inJump = autoTuck = false;
            launched = landed = climbing = blocked = false;
            grace = buffer = ladderDelay = landSpeed = 0;
            var h:Number = world.support(x,y+.08,z,radius);
            grounded = h != CollisionWorld.VOID && h >= y-.08-EPS;
            if (grounded) {
                y = h;
                footfall = world.surfaceSound;
            }
            takeoffY = y;
            landX = x;
            landY = y;
            landZ = z;
        }

        // dirX and dirZ are world-space. Full diagonal input is one stride.
        // Events cover the entire caller tick even when a landing and the
        // next takeoff are both inside a single slow display frame.
        /** Lock a planted support without moving the player's feet. */
        public function plant():Boolean {
            if (!grounded || climbing) return false;
            vx=vz=buffer=0;
            return true;
        }
        public function step(dt:Number, dirX:Number, dirZ:Number, speed:Number,
                             jumpHeld:Boolean, tuckHeld:Boolean = false):void {
            launched = landed = blocked = false;
            landSpeed = 0;
            if (!(dt > 0)) return;
            if (dt > .25) dt = .25;
            if (speed < 0) speed = 0;
            var l:Number = dirX*dirX+dirZ*dirZ;
            if (l > .000001) {
                l = 1/Math.sqrt(l);
                dirX *= l;
                dirZ *= l;
            } else {
                dirX = dirZ = 0;
            }
            var n:int = Math.ceil(dt*Math.max(120,speed/.12,
                                 Math.sqrt(vx*vx+vz*vz)/.12)-.000001);
            if (n < 1) n = 1;
            dt /= n;
            for (var i:int=0; i<n; i++) tick(dt,dirX,dirZ,speed,jumpHeld,tuckHeld);
        }

        /** Finish falling where the hit occurred. Never reuse a pending jump
         * or a ladder input after death, and never respawn an eliminated body. */
        public function settle(dt:Number):void {
            if (grounded || y< -9) return;
            buffer=grace=0;
            autoTuck=false;
            step(dt,0,0,0,false);
        }

        private function tick(dt:Number, dx:Number, dz:Number, speed:Number,
                              jump:Boolean, tuck:Boolean):void {
            var pressed:Boolean = jump && !jumpDown;
            jumpDown = jump;
            if (!jump) ladderLock = false;
            ladderDelay -= dt;
            eyeBend = Math.max(0,eyeBend-dt*2.6);
            if (ladderDelay <= 0 && climb(dt,dx,dz,pressed,jump)) return;
            climbing = false;
            if (grounded) grace = GRACE;
            // A fresh tap near the ascent tucks for this jump only. Taps
            // on the way down still belong to the next landing buffer.
            if (pressed && !ladderLock) {
                if (local && !infected && inJump && !grounded && vy >= -.55 && !autoTuck) {
                    autoTuck = true;
                    buffer = 0;
                } else {
                    buffer = BUFFER;
                }
            }
            var launch:Boolean = grace > 0 && (buffer > 0 || (jump && !ladderLock));
            if (launch && tuckRatio > 0 &&
                world.ceiling(x,y+height,z,radius) < y+HEIGHT-EPS) launch = false;
            if (grounded && !launch) {
                adjustTuck(dt,tuck,true);
                speed *= 1-.54*tuckRatio;
            }
            if (launch) {
                // Smooth the eye when a tucked landing immediately chains.
                eyeBend = Math.max(eyeBend,tuckRatio*TUCK);
                tuckRatio = 0;
                launched = inJump = true;
                grounded = autoTuck = false;
                takeoffY = y;
                vy = jumpSpeed;
                grace = buffer = 0;
            } else {
                if (!grounded) grace -= dt;
                buffer -= dt;
            }

            steer(dt,dx,dz,speed);
            // Finishing an existing tuck must survive the faction switch.
            // A new mutant jump still starts without the human tuck bonus.
            if (!grounded) adjustTuck(dt,inJump && (!infected || tuckRatio>0) && (tuck || autoTuck),false);
            var dy:Number = 0;
            if (!grounded) {
                dy = (vy-.5*GRAVITY*dt)*dt;
                vy -= GRAVITY*dt;
                if (dy > 0) {
                    var roof:Number = world.ceiling(x,y+height,z,radius);
                    if (y+height+dy > roof) {
                        y = roof-height;
                        vy = 0;
                    } else {
                        y += dy;
                    }
                }
            }

            var beforeX:Number = vx, beforeZ:Number = vz;
            world.slide(this,dt);
            // Preserve part of the inward drive only while deliberately
            // pressing into a face on the rise. Releasing or turning away
            // clears it. No displacement is added at contact or after it.
            if (inJump && vy > 0 && (beforeX-vx)*dx+(beforeZ-vz)*dz > 0) {
                carryX = (beforeX-vx)*.94;
                carryZ = (beforeZ-vz)*.94;
            } else {
                carryX = carryZ = 0;
            }

            if (dy <= 0) {
                var floor:Number = world.support(x,y+(grounded ? CollisionWorld.STEP : 0),z,radius);
                if (floor != CollisionWorld.VOID && floor >= y+(grounded ? -.105 : dy)-EPS) {
                    if (!grounded && vy < -.8) {
                        landed = true;
                        landSpeed = -vy;
                        landX = x;
                        landY = floor;
                        landZ = z;
                    }
                    y = floor;
                    vy = 0;
                    inJump = autoTuck = false;
                    grounded = true;
                    footfall = world.surfaceSound;
                } else {
                    y += dy;
                    grounded = false;
                }
            }
        }

        private function steer(dt:Number, dx:Number, dz:Number, speed:Number):void {
            var moving:Boolean = speed>0 && (dx!=0 || dz!=0);
            var accel:Number = grounded ? (moving ? 54 : 89) : (moving ? 38 : AIR_BRAKE);
            var length:Number;
            if (moving && carryX*dx+carryZ*dz > 0) {
                vx += carryX;
                vz += carryZ;
                length = vx*vx+vz*vz;
                if (length > speed*speed) {
                    length = speed/Math.sqrt(length);
                    vx *= length;
                    vz *= length;
                }
            }
            var ax:Number = dx*speed-vx, az:Number = dz*speed-vz;
            var change:Number = Math.sqrt(ax*ax+az*az);
            if (change <= accel*dt) {
                vx = dx*speed;
                vz = dz*speed;
                return;
            }
            var old:Number = !grounded && moving && vx*dx+vz*dz >= 0 ?
                             Math.min(speed,Math.sqrt(vx*vx+vz*vz)) : 0;
            vx += ax*(accel*dt/change);
            vz += az*(accel*dt/change);
            // While steering through a quarter turn the player can redirect
            // most of the stride. Reversals and key release still brake.
            if (old > 0 && (length = vx*vx+vz*vz) < old*old && length > EPS) {
                var gain:Number = .22+.78*old/Math.sqrt(length);
                vx *= gain;
                vz *= gain;
            }
        }

        private function adjustTuck(dt:Number, hold:Boolean, planted:Boolean):void {
            if ((hold && tuckRatio >= 1) || (!hold && tuckRatio <= 0)) return;
            var t:Number = hold ? Math.min(1,tuckRatio+dt*10) : Math.max(0,tuckRatio-dt*10);
            var shift:Number = (t-tuckRatio)*TUCK;
            if (shift < 0) {
                var room:Number = planted ?
                    world.ceiling(x,y+height,z,radius)-y-height :
                    y-world.support(x,y,z,radius);
                if (room < -shift) {
                    shift = -Math.max(0,room);
                    t = tuckRatio+shift/TUCK;
                }
            }
            if (!planted) y += shift;
            tuckRatio = t;
        }

        private function climb(dt:Number, dx:Number, dz:Number, pressed:Boolean,
                               held:Boolean):Boolean {
            if (dx == 0 && dz == 0) return false;
            var rungs:Array = world.ladders;
            for (var i:int=0; i<rungs.length; i++) {
                var l:Array = rungs[i];
                var ox:Number = x-l[0], oz:Number = z-l[2];
                if (ox < -.85 || ox > .85 || oz < -.85 || oz > .85) continue;
                var nx:Number = l[3], nz:Number = l[5];
                var depth:Number = ox*nx+oz*nz;
                if (depth < -.04 || depth > .57 || Math.abs(ox*nz-oz*nx)>.56 ||
                    y < l[1]-.1 || y > l[6]+.04 || dx*nx+dz*nz>-.48) continue;
                if (climbing && pressed) {
                    ladderDelay = .28;
                    ladderLock = true;
                    vy = 6;
                    vx = nx*4;
                    vz = nz*4;
                    launched = inJump = true;
                    takeoffY = y;
                    return false;
                }
                ladderLock = held;
                climbing = true;
                grounded = inJump = autoTuck = false;
                grace = buffer = carryX = carryZ = 0;
                adjustTuck(dt,false,true);
                var exit:Boolean = y >= l[6]-.08;
                vy = exit ? 3.2 : 4.15;
                vx = -nx*(exit ? 4.85 : 1.15);
                vz = -nz*(exit ? 4.85 : 1.15);
                y = Math.min(y+vy*dt,world.ceiling(x,y+height,z,radius)-height);
                world.slide(this,dt);
                footfall = "rung";
                return true;
            }
            return false;
        }
    }
}

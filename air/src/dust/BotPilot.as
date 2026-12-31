package dust {
    /**
     * Locomotion only. Combat selects the rival and owns all attack timing.
     * Pilots supply the same world direction, speed and jump buttons as a
     * local player. The navigator never writes positions or hit points.
     */
    public final class BotPilot {
        private var nav:BotNav;
        private var body:Motor;
        private var id:int;
        private var enemy:Motor;
        private var wasInfected:Boolean, rally:Boolean;
        private var path:Vector.<NavSpot> = new Vector.<NavSpot>();
        private var index:int;
        private var flight:NavSpot, ladder:NavSpot;
        private var jumpTuck:Boolean, needPath:Boolean;
        private var goalX:Number, goalY:Number, goalZ:Number;
        private var slotX:Number = 0, slotZ:Number = 0;
        private var clock:Number, refresh:Number, dodge:Number, stuck:Number;
        private var avoid:Number, side:Number;
        private var mx:Number, mz:Number, pace:Number;
        private var jump:Boolean, duck:Boolean, precise:Boolean;
        public var visible:Boolean,backpedal:Boolean;
        public var hunter:int=1,coordination:int=0;
        public var threatened:Boolean=false,warded:Boolean=false,inLane:Boolean=false;
        private var crossing:Number=0;
        public var cover:HunterCover;
        public var duel:SwordDodge=new SwordDodge();
        private var juke:Number=0,drive:Number=0;
        public var yaw:Number = 0;
        // Combat opts in for the duration of a weapon's finishing action.
        // Zero restores the normal ranged movement decisions.
        public var finisher:Number = 0;

        public function BotPilot(navigation:BotNav, actor:Motor, number:int) {
            nav = navigation;
            body = actor;
            body.local = false;
            id = number;
            cover=new HunterCover(body);
            reset();
        }

        public function reset():void {
            // Fighter.form resets immediately. Do not wipe freshly assigned
            // guard/evasion controls on the first tick after a change of side.
            wasInfected = body.infected;
            rally = false;
            slotX = slotZ = 0;
            path.length = 0;
            index = 0;
            flight = ladder = null;
            enemy = null;
            visible = jumpTuck = needPath = false;
            clock = refresh = stuck = avoid = 0;
            finisher = 0;backpedal=threatened=warded=false;juke=drive=0;cover.reset();duel.reset();
            inLane=false;crossing=.32+(id*5%7)*.039;
            dodge = body.infected ? .17+(id*7%11)*.029 : .63+(id*7%13)*.12;
            side = id%2 ? -1 : 1;
        }

        public function changedPost():void {
            if (!rally) return;
            // Changing a post discards the old slot, never the committed
            // flight or ladder. Resolve those before planning a new path.
            slotX=slotZ=refresh=stuck=avoid=0;index=path.length=0;needPath=false;
        }

        /** team is optional. Supply live Motor instances, never eliminated fighters. */
        public function step(dt:Number, target:Motor, speed:Number, team:Array=null):void {
            cover.advance(dt);
            if (wasInfected!=body.infected) {
                reset();
            }
            // A same-side stationary target is the rally point assigned
            // before infection. Changing rivals must not abort a jump or
            // restart all strafe timings in a crowd.
            var friendly:Boolean = target && target.infected==body.infected;
            if (target!=enemy || rally!=friendly) {
                enemy = target;
                rally = friendly;
                slotX = slotZ = 0;
                // A rifle peeking over a parapet alternates between a
                // visible body and its last observed spot. Keep the next
                // landing for the same patch of ground. Do not read the
                // old target after losing sight.
                var retain:Boolean=body.infected && hunter>0 && target && index<path.length &&
                    Math.abs(goalY-target.y)<.48 &&
                    (goalX-target.x)*(goalX-target.x)+(goalZ-target.z)*(goalZ-target.z)<3.24;
                if (!retain) {
                    index = path.length = 0;
                    needPath = false;
                    refresh = stuck = avoid = 0;
                }
            }
            if (!target || target==body || speed<=0) {
                visible = false;
                body.step(dt,0,0,0,false);
                return;
            }
            clock += dt;
            refresh -= dt;
            dodge -= dt;
            juke = Math.max(0,juke-dt);
            crossing = Math.max(0,crossing-dt);
            avoid -= dt;
            var dx:Number = target.x-body.x, dz:Number = target.z-body.z;
            var dy:Number = target.chestY-body.eyeY;
            var d:Number = Math.sqrt(dx*dx+dz*dz);
            var range:Number = Math.sqrt(d*d+dy*dy);
            if (d>.01) yaw = Math.atan2(-dx,-dz);
            visible = nav.world.raycast(body.x,body.eyeY,body.z,dx,dy,dz,range)>=range-.02;

            pace = speed;
            jump = duck = precise = false;
            mx = mz = 0;
            if (flight && body.grounded) {
                if (body.y<flight.y-.28) {
                    needPath = true;
                    refresh = 0;
                }
                flight = null;
            }
            if (ladder && body.y>=ladder.climb.y+.01 && !body.climbing) ladder = null;
            if (d>.001) { dx /= d; dz /= d; }
            var stopAt:Number = body.meleeOnly ? 2.72 : finisher;

            if (ladder) {
                approachLadder();
            } else if (flight) {
                landOn(flight);
            } else if (body.infected && !warded && (cover.active || threatened && !rally) &&
                       cover.consider(target,d,hunter,side)) {
                mx=cover.x-body.x;mz=cover.z-body.z;
                precise=true;
            } else if (rally) {
                muster(dx,dz,d,team);
            } else if (stopAt>0 && !body.infected && visible &&
                       d<stopAt && Math.abs(target.y-body.y)<1.18) {
                // Keep the blade in reach but outside the shorter claw.
                precise = true;
                if ((body.meleeOnly || backpedal) && d<stopAt-.15 && safe(-dx,-dz)) {
                    mx = -dx;
                    mz = -dz;
                }
            } else if (stopAt<=0 && !body.infected && visible && (d<19 || body.y>enemy.y+.9)) {
                kite(dx,dz,d,team);
            } else if (stopAt<=0 && !body.infected && body.grounded &&
                       body.y>enemy.y+1.1 && d<34) {
                watchEdge(dx,dz,d);
            } else if (visible && direct(dx,dz,d)) {
                pursue(dx,dz,d,team);
            } else {
                navigate(dx,dz,d);
            }

            // Don't let a passer-by drag a deliberate takeoff off its line.
            if (!precise && body.grounded && team) separate(team);
            if (!precise && avoid>0) {
                var fx:Number = mx;
                mx = .28*mx-side*mz;
                mz = .28*mz+side*fx;
            }

            body.step(dt,mx,mz,pace,jump,duck);
            if ((!visible || rally) && body.vx*body.vx+body.vz*body.vz>.14) {
                yaw = Math.atan2(-body.vx,-body.vz);
            }
            if (body.blocked && body.grounded && mx*mx+mz*mz>.02 &&
                body.vx*body.vx+body.vz*body.vz<1 && !body.climbing) {
                stuck += dt;
                if (stuck>.24) {
                    stuck = 0;
                    if (ladder) ladder = null;
                    avoid = .27;
                    side = -side;
                    refresh = 0;
                    needPath = true;
                }
            } else {
                stuck = 0;
            }
        }

        // A pursuer hidden by the lip of a roof isn't a reason to abandon
        // that roof. Move to an exposed angle or cover the same access lane.
        private function watchEdge(dx:Number,dz:Number,d:Number):void {
            path.length = index = 0;
            needPath = false;
            var sweep:Number = side*(Math.sin(clock*1.41+id)>0 ? 1 : -1);
            var approach:Number = d>4 ? .92 : .42;
            pace *= .72;
            for (var i:int=0; i<4; i++) {
                var lateral:Number = i<2 ? sweep*.54 : sweep;
                var forward:Number = i<2 ? approach : 0;
                if (i%2) lateral = -lateral;
                var ax:Number = dx*forward-dz*lateral;
                var az:Number = dz*forward+dx*lateral;
                if (!safe(ax,az)) continue;
                mx = ax;
                mz = az;
                return;
            }
            precise = true;
        }

        private function muster(dx:Number,dz:Number,d:Number,team:Array):void {
            if (team && body.grounded && d<2.7 && Math.abs(body.y-enemy.y)<.25) {
                if (slotX==0 && slotZ==0) reserveSlot(team);
                if (slotX!=0 || slotZ!=0) {
                    mx = enemy.x+slotX-body.x;
                    mz = enemy.z+slotZ-body.z;
                    d = Math.sqrt(mx*mx+mz*mz);
                    if (d<.18) mx = mz = 0;
                    pace = Math.min(pace,d*5.5);
                    precise = true;
                    return;
                }
            }
            if (body.grounded && d<.34 && Math.abs(body.y-enemy.y)<.3) {
                precise = true;
                path.length = index = 0;
                return;
            }
            if (visible && direct(dx,dz,d)) {
                mx = dx;
                mz = dz;
                path.length = index = 0;
            } else {
                navigate(dx,dz,d);
            }
            if (d<1.2 && Math.abs(body.y-enemy.y)<.25 && !jump) {
                precise = true;
                pace = Math.min(pace,Math.max(.55,d*5.5));
            }
        }

        // Sixteen fighters can be assigned to fewer than sixteen posts.
        // Keep settled allies in place and use a free patch of that roof.
        private function reserveSlot(team:Array):void {
            var occupied:Boolean = false;
            var other:Motor, dx:Number, dz:Number;
            for each (other in team) {
                if (other==body || !other || !other.grounded ||
                    Math.abs(other.y-enemy.y)>.28 || other.vx*other.vx+other.vz*other.vz>1) continue;
                dx = other.x-enemy.x;
                dz = other.z-enemy.z;
                if (dx*dx+dz*dz<.36) { occupied = true; break; }
            }
            if (!occupied) return;
            for (var i:int=0; i<8; i++) {
                var angle:Number = (id*3+i)*Math.PI/4;
                var x:Number = enemy.x+Math.cos(angle)*1.18;
                var z:Number = enemy.z+Math.sin(angle)*1.18;
                var h:Number = nav.world.ground(x,enemy.y+.05,z);
                if (Math.abs(h-enemy.y)>.07 || !nav.world.canStand(x,h,z,1.78,body.radius) ||
                    nav.world.raycast(enemy.x,enemy.y+.32,enemy.z,x-enemy.x,0,z-enemy.z,1.18)<1.18) continue;
                occupied = false;
                for each (other in team) {
                    if (other==body || !other || Math.abs(other.y-h)>.45) continue;
                    dx = other.x-x;
                    dz = other.z-z;
                    if (dx*dx+dz*dz<.87) { occupied = true; break; }
                }
                if (!occupied) {
                    slotX = x-enemy.x;
                    slotZ = z-enemy.z;
                    return;
                }
            }
        }

        private function direct(dx:Number,dz:Number,d:Number):Boolean {
            if (needPath) return false;
            if (d < 1.8 && Math.abs(body.y-enemy.y)<1.25) return true;
            if (enemy.y-body.y>.72 && enemy.grounded) return false;
            if (body.y>enemy.y+.72 && body.grounded && enemy.grounded) return false;
            // An eye or knee ray can see across the low end of a stair
            // while its vertical side still stops the boots.
            if (nav.world.raycast(body.x,body.y+.07,body.z,
                                  dx,0,dz,d)<d-.08) return false;
            if (body.grounded && !nav.world.canStand(body.x+dx*.81,body.y+.07,
                    body.z+dz*.81,body.height-.07,body.radius)) return false;
            if (body.y>1 && d>1.4 && body.grounded) {
                for (var t:Number=.8; t<d; t+=1.1) {
                    if (nav.world.ground(body.x+dx*t,body.y+.25,body.z+dz*t)<body.y-.38) return false;
                }
            }
            return true;
        }

        // Mutants cut across a moving target's path. A bounded lateral drift
        // spoils straight-line shots, fading away as the claw comes in range.
        private function pursue(dx:Number,dz:Number,d:Number,team:Array):void {
            path.length = index = 0;
            // Brake before the claw overlaps a stationary target. Carry
            // only the target's outward speed, still capped by damage and
            // post-swipe recovery. Never correct separation by pushing.
            if (body.infected && enemy.meleeOnly && hunter==2 && !warded && body.grounded &&
                duel.side && Math.abs(enemy.y-body.y)<.65) {
                // A clear side step only. Never juke off a perch or
                // interrupt a ladder approach or a jump already in flight.
                var lateralStep:Number=duel.side;
                var sx0:Number=dx*duel.turn-dz*lateralStep;
                var sz0:Number=dz*duel.turn+dx*lateralStep;
                if (!safe(sx0,sz0)) {
                    sx0=dx*duel.turn+dz*lateralStep;
                    sz0=dz*duel.turn-dx*lateralStep;
                }
                if (safe(sx0,sz0)) {
                    mx=sx0;mz=sz0;precise=true;return;
                }
            }
            if (body.infected && d<2.1 && body.grounded && Math.abs(body.y-enemy.y)<.62) {
                if (d<.88) return;
                var opening:Number=Math.max(0,enemy.vx*dx+enemy.vz*dz);
                pace=Math.min(pace,opening+Math.max(0,d-1.03)*8);
            }
            var lead:Number = Math.min(.36,d/(pace+1)*.38);
            if (body.infected) {
                lead*=Tactics.PREDICT[hunter];
                if (hunter>0 && d>1.4 && d<13) {
                    // Aim for the lane the runner is crossing. Ease back to
                    // direct pursuit for a reversal, a wall, or the last step.
                    var across:Number=enemy.vz*dx-enemy.vx*dz;
                    if (Math.abs(across)>.85) {
                        var cut:Number=Math.min(hunter==2?.88:.64,(d-.84)/Math.max(3.8,pace)*.85);
                        var sx:Number=dx-dz*across*cut/d,sz:Number=dz+dx*across*cut/d;
                        if (safe(sx,sz)) lead=Math.max(lead,cut);
                    }
                }
            }
            var flank:Number=0;
            if (body.infected && hunter>0 && d>3.2 && d<16 && body.grounded) {
                // Sidestep the line of fire, not the clock. No ritual hop
                // in a straight chase. Traversal jumps stay on the nav path.
                if (threatened && dodge<=0) {
                    side=-side;
                    var strength:Number=hunter==2?.68:.49;
                    drive=side*strength;
                    if (!safe(dx-dz*drive,dz+dx*drive)) drive=-drive;
                    if (!safe(dx-dz*drive,dz+dx*drive)) drive=0;
                    juke=.42+(id%4)*.068;
                    dodge=(hunter==2?.93:1.25)+(id*7%9)*.083;
                }
                if (juke>0) flank=drive*Math.min(1,juke/.17,(d-3.2)*.57);
            }
            if (team && coordination>0 && body.infected && hunter>0 && d>2.3 && d<15 && body.grounded) {
                // Split to the free side when several pursuers approach
                // shoulder to shoulder. Keep the last two metres straight.
                var crowd:Number = 0, balance:Number = 0;
                for (var i:int=0; i<team.length; i++) {
                    var ally:Motor = team[i] as Motor;
                    if (!ally || ally==body || !ally.infected || Math.abs(ally.y-body.y)>1.6) continue;
                    var ax:Number = ally.x-body.x, az:Number = ally.z-body.z;
                    if (ax*ax+az*az>14 || ax*dx+az*dz< -1.3) continue;
                    var lateral:Number = dx*az-dz*ax;
                    balance += Math.abs(lateral)<.12 ? -side*.4 : (lateral>0 ? 1 : -1);
                    crowd++;
                }
                if (crowd>0) {
                    var split:Number = balance==0 ? side : (balance>0 ? -1 : 1);
                    flank = flank*.43+split*Math.min(.53,.28+crowd*.09)*Math.min(1,(d-2.3)*.5)*(hunter==2?1.16:1);
                    if (!safe(dx-dz*flank,dz+dx*flank)) flank = 0;
                }
            }
            mx = dx-dz*flank+enemy.vx*lead/Math.max(1,d);
            mz = dz+dx*flank+enemy.vz*lead/Math.max(1,d);
            // Cross an exposed firing lane with a normal player jump. No
            // impulse or invulnerability, and never chase by hopping on a timer.
            if (inLane && body.infected && hunter && !warded && body.grounded && crossing<=0 &&
                pace>=3.75 && d>5.44 && d<(hunter==2?11.45:9.18) && Math.abs(body.y-enemy.y)<.92) {
                crossing=.35;
                if (clearCrossing(mx,mz,d)) {
                    jump=precise=true;
                    juke=0;
                    crossing=5.1+(id*3%7)*.29;
                }
            }
        }

        private function clearCrossing(x:Number,z:Number,d:Number):Boolean {
            var seconds:Number=2*body.jumpSpeed/Motor.GRAVITY;
            var travel:Number=seconds*pace;
            // Leave enough space to touch down on this side of the target.
            if (travel>d-1.06) return false;
            var scale:Number=travel/Math.max(.001,Math.sqrt(x*x+z*z));
            var world:CollisionWorld=nav.world;
            for (var j:int=0;j<=8;j++) {
                var f:Number=j/8;
                var px:Number=body.x+x*scale*f,pz:Number=body.z+z*scale*f;
                var t:Number=seconds*f;
                var y:Number=body.y+t*(body.jumpSpeed-.5*Motor.GRAVITY*t);
                if (!world.canStand(px,y+.015,pz,Motor.HEIGHT+.09,body.radius+.05)) return false;
                if (j>=5 && Math.abs(world.ground(px,body.y+.18,pz)-body.y)>.17) return false;
            }
            return true;
        }

        // Keep a firing lane. Give up some distance to sidestep instead of
        // backing through a wall or walking off the edge of a firing ledge.
        private function kite(dx:Number,dz:Number,d:Number,team:Array):void {
            path.length = index = 0;
            needPath = false;
            var high:Boolean = body.y>enemy.y+.8;
            var beat:Number = (clock+id*.49)%2.32;
            if (body.grounded && (d>7.2 || (high && d>4)) && beat<(high ? 1.76 : .84)) {
                // Plant for a burst. Crouch behind cover only when the
                // lower firing line can still see the rival.
                precise = true;
                if (high && beat<1.32) {
                    var dy:Number = enemy.chestY-(body.y+1.25);
                    var reach:Number = Math.sqrt(d*d+dy*dy);
                    duck = nav.world.raycast(body.x,body.y+1.25,body.z,dx*d,dy,dz*d,reach)>=reach-.02;
                }
                return;
            }
            if (!high && d<7.2 && body.grounded && dodge<=0) {
                var perch:NavSpot = nav.refuge(body,enemy,team,pace);
                dodge = perch ? 1.9 : .36;
                if (perch) {
                    landOn(perch);
                    return;
                }
                if (d<3.9 && pace>3.8 &&
                    nav.world.canStand(body.x,body.y,body.z,3.36,body.radius)) {
                    // Commit to a short diagonal evasive hop only with
                    // enough headroom and a real place to land.
                    var sx:Number = -.72*dx-dz*side*.69;
                    var sz:Number = -.72*dz+dx*side*.69;
                    var lx:Number = body.x+sx*2.6, lz:Number = body.z+sz*2.6;
                    var base:Number = nav.world.ground(lx,body.y+.18,lz);
                    if (safe(sx,sz) && base>=body.y-.25 &&
                        nav.world.canStand(lx,base,lz,Motor.HEIGHT,body.radius)) {
                        jump = true;
                        dodge = 2.55+(id%5)*.19;
                        mx = sx;
                        mz = sz;
                        precise = true;
                        return;
                    }
                }
            }
            var pressure:Number = d<5.4 ? -1.05 : d<8 ? -.46 : d>15 ? .7 : 0;
            if (backpedal && !high && d<9) pressure=-1.55;
            var drift:Number = Math.sin(clock*2.36+id*1.713);
            var strafe:Number = Math.max(-1,Math.min(1,drift*2.1))*side*(d<6.4 ? .52 : .9);
            if (high) {
                pressure = d<4 ? -.6 : 0;
                pace *= .64;
            }
            mx = dx*pressure-dz*strafe;
            mz = dz*pressure+dx*strafe;
            if (team && d<8) {
                // A second flanker changes the escape line even if the
                // player's weapon is still tracking the first rival.
                for (var j:int=0; j<team.length; j++) {
                    var other:Motor = team[j] as Motor;
                    if (!other || !other.infected || other==enemy || Math.abs(other.y-body.y)>2) continue;
                    var ox:Number = body.x-other.x, oz:Number = body.z-other.z;
                    var dist:Number = ox*ox+oz*oz;
                    if (dist>25) continue;
                    var weight:Number = .9/Math.max(1,dist);
                    mx += ox*weight;
                    mz += oz*weight;
                }
            }
            if (!body.grounded || safe(mx,mz)) return;
            mx = dx*pressure+dz*strafe;
            mz = dz*pressure-dx*strafe;
            if (safe(mx,mz)) return;
            mx = -dz*strafe;
            mz = dx*strafe;
            if (safe(mx,mz)) return;
            mx = -mx;
            mz = -mz;
            if (!safe(mx,mz)) mx = mz = 0;
        }

        private function safe(dx:Number,dz:Number):Boolean {
            var scale:Number = .84/Math.max(.001,Math.sqrt(dx*dx+dz*dz));
            var x:Number = body.x+dx*scale, z:Number = body.z+dz*scale;
            var h:Number = nav.world.support(x,body.y+.52,z,body.radius);
            return h>=body.y-.55 && nav.world.canStand(x,h,z,1.78,body.radius);
        }

        private function separate(team:Array):void {
            for (var i:int=0; i<team.length; i++) {
                var other:Motor = team[i] as Motor;
                if (!other || other==body || other.infected!=body.infected ||
                    Math.abs(other.y-body.y)>1.3) continue;
                var dx:Number = body.x-other.x, dz:Number = body.z-other.z;
                var d:Number = dx*dx+dz*dz;
                if (d>=1.21) continue;
                if (d<.0001) {
                    mx += Math.sin(id*2.4);
                    mz += Math.cos(id*2.4);
                } else {
                    var gain:Number = (1.1-Math.sqrt(d))*1.25/Math.sqrt(d);
                    mx += dx*gain;
                    mz += dz*gain;
                }
            }
        }

        private function navigate(dx:Number,dz:Number,d:Number):void {
            var moved:Number = (goalX-enemy.x)*(goalX-enemy.x)+(goalZ-enemy.z)*(goalZ-enemy.z);
            if (body.grounded && refresh<=0 && (needPath || index>=path.length ||
                moved>5 || (enemy.grounded && Math.abs(goalY-enemy.y)>.9))) {
                nav.plan(path,body,enemy,pace);
                index = 0;
                goalX = enemy.x;
                goalY = enemy.y;
                goalZ = enemy.z;
                refresh = .73+(id*7%11)*.035;
                needPath = false;
                if (path.length>1 && path[0].leap!=path[1] && path[0].climb!=path[1] &&
                    Math.abs(path[1].y-body.y)<.12 && !path[1].low) {
                    var a:NavSpot = path[1];
                    var len:Number = Math.sqrt((a.x-body.x)*(a.x-body.x)+(a.z-body.z)*(a.z-body.z));
                    if (len<1.7 && nav.world.raycast(body.x,body.y+.45,body.z,
                          a.x-body.x,0,a.z-body.z,len)>=len-.02) index = 1;
                }
            }
            while (index<path.length) {
                var point:NavSpot = path[index];
                var next:NavSpot = index+1<path.length ? path[index+1] : null;
                mx = point.x-body.x;
                mz = point.z-body.z;
                var dist:Number = Math.sqrt(mx*mx+mz*mz);
                var rise:Number = point.y-body.y;
                var climb:Boolean = next && point.climb==next;
                var leap:Boolean = next && point.leap==next;
                var ramp:Boolean = index>0 ? point.continuous(path[index-1]) :
                                   (point.slope!=null && Math.abs(rise)<.48);
                // A shoulder can catch a ladder intended for a different
                // route. Only abandon the old walk if its next node is now
                // underneath a solid floor. A normal step off a ledge still
                // needs its horizontal momentum and original descent route.
                if (body.grounded && dist<.49 && rise<-.85 && !ramp &&
                    nav.world.ground(point.x,body.y+.08,point.z)>point.y+.65) {
                    needPath=true;refresh=0;precise=true;mx=mz=0;return;
                }
                precise = climb || leap || point.low || rise>.32;
                var apex:Number = body.jumpSpeed*body.jumpSpeed/(2*Motor.GRAVITY)+
                                  (body.infected ? 0 : Motor.TUCK)-.015;
                if (dist < (climb ? .24 : leap ? .39 : .48) &&
                    Math.abs(rise)<(ramp ? .48 : .25) &&
                    !(ramp && next && next.y-body.y>apex)) {
                    if (climb) {
                        ladder = point;
                        index++;
                        approachLadder();
                        return;
                    }
                    if (leap && body.grounded) {
                        index++;
                        landOn(next);
                        return;
                    }
                    index++;
                    continue;
                }
                duck = point.low;
                if (body.grounded && !ramp && rise>.10 && dist<2.3) {
                    if (rise>apex) {
                        // The actor fell underneath a bridge, or missed
                        // the intended departure ledge. Replan from here.
                        needPath = true;
                        refresh = 0;
                        return;
                    }
                    landOn(point);
                    return;
                }
                if (climb && dist<1.15) pace = Math.min(pace,Math.max(1.1,dist*5));
                return;
            }
            mx = dx;
            mz = dz;
            if (d<.7) mx = mz = 0;
        }

        private function approachLadder():void {
            var l:Array = ladder.rung;
            var nx:Number = l[3], nz:Number = l[5];
            var across:Number = Math.max(-.59,Math.min(.59,
                ((l[0]-body.x)*nz-(l[2]-body.z)*nx)*3.4));
            mx = -nx+nz*across;
            mz = -nz-nx*across;
            precise = true;
        }

        private function landOn(goal:NavSpot):void {
            precise = true;
            mx = goal.x-body.x;
            mz = goal.z-body.z;
            if (body.grounded) {
                jump = true;
                flight = goal;
                jumpTuck = !body.infected && (goal.y-body.y>1.47 ||
                           mx*mx+mz*mz>pace*pace*.47);
            }
            duck = jumpTuck;
            if (jump || body.y<goal.y) return;
            var remaining:Number = (body.vy+Math.sqrt(Math.max(0,
                body.vy*body.vy+2*Motor.GRAVITY*(body.y-goal.y))))/Motor.GRAVITY;
            var distance:Number = Math.sqrt(mx*mx+mz*mz);
            pace = Math.min(pace,Math.max(.14,distance/Math.max(.06,remaining)));
        }
    }
}

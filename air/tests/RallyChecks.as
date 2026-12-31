package {
    import dust.BotNav;
    import dust.BotPilot;
    import dust.CollisionWorld;
    import dust.Motor;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;

    /** Team and role behaviour, independent of weapon damage and match RNG. */
    public final class RallyChecks extends Sprite {
        private const DT:Number = 1/60;
        private var scene:CollisionWorld = new CollisionWorld();
        private var levels:Array = MotionMaps.all();
        private var checks:int, errors:int, index:int;

        public function RallyChecks() {
            roles();
            addEventListener(Event.ENTER_FRAME,run);
        }

        private function check(ok:Boolean, label:String):void {
            checks++;
            if (!ok) {
                errors++;
                trace("FAIL",label);
            }
        }

        private function run(event:Event):void {
            if (index==levels.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                trace("RALLY",checks,"checks",errors,"failed");
                fscommand("quit");
                return;
            }
            var level:Object = levels[index++];
            scene.load(level.boxes,level.stairs,level.ladders);
            var nav:BotNav = new BotNav(scene,level.gaps,level.drills);
            opening(level,nav);
            var total:int = 0, onTime:int = 0, arrived:int = 0, longest:int = 0;
            for each (var post:Array in level.posts) {
                var target:Motor = new Motor(scene);
                target.reset(post[0],post[1]+.01,post[2]);
                for (var j:int=0; j<level.start.length; j++) {
                    var source:Array = level.start[j];
                    if (Math.abs(source[0]-post[0])+Math.abs(source[2]-post[2])<2) continue;
                    var p:Motor = new Motor(scene);
                    var ai:BotPilot = new BotPilot(nav,p,j+1);
                    p.reset(source[0],source[1],source[2]);
                    total++;
                    for (var i:int=0; i<1380; i++) {
                        ai.step(DT,target,4.92);
                        var dx:Number = p.x-target.x, dy:Number = p.y-target.y, dz:Number = p.z-target.z;
                        if (p.grounded && Math.abs(dy)<.23 && dx*dx+dy*dy+dz*dz<.61*.61) {
                            arrived++;
                            if (i<900) onTime++;
                            if (i>longest) longest = i;
                            break;
                        }
                    }
                    check(i<1380,"post "+level.id+" from "+source+" to "+post+" at "+p.x+","+p.y+","+p.z);
                }
            }
            trace("POSTS",level.id,arrived,total,"within 15s",onTime,"longest",longest);
        }

        private function opening(m:Object,nav:BotNav):void {
            var actors:Array = [], targets:Array = [], bots:Array = [], assigned:Array = [];
            for (var i:int=0; i<16; i++) {
                var origin:Object = m.spawns[i];
                var p:Motor = new Motor(scene);
                var ai:BotPilot = i ? new BotPilot(nav,p,i) : null;
                p.reset(origin.x,origin.y+.018,origin.z);
                actors.push(p);
                bots.push(ai);
                if (!i) continue;
                var best:int = -1, min:Number = Infinity;
                for (var j:int=0; j<m.posts.length; j++) {
                    var b:Array = m.posts[j];
                    var dx:Number = b[0]-p.x, dz:Number = b[2]-p.z;
                    var rank:Number = Math.sqrt(dx*dx+dz*dz)-1.15*b[1]+(assigned[j] ? assigned[j]*17 : 0);
                    if (rank<min) { min = rank; best = j; }
                }
                assigned[best] = assigned[best] ? assigned[best]+1 : 1;
                b = m.posts[best];
                var target:Motor = new Motor(scene);
                target.reset(b[0],b[1]+.01,b[2]);
                targets[i] = target;
            }
            for (var tick:int=0; tick<900; tick++) {
                for (i=1; i<16; i++) bots[i].step(DT,targets[i],4.92,actors);
            }
            var ready:int = 0, high:int = 0, stacked:int = 0;
            for (i=1; i<16; i++) {
                p = actors[i];
                target = targets[i];
                dx = target.x-p.x;
                dz = target.z-p.z;
                if (p.grounded && Math.abs(target.y-p.y)<.25 && dx*dx+dz*dz<2.5) {
                    ready++;
                    if (p.y>1.1) high++;
                } else {
                    trace("LATE",m.id,i,p.x.toFixed(2),p.y.toFixed(2),p.z.toFixed(2),
                          "to",target.x,target.y,target.z);
                }
                for (j=0; j<i; j++) {
                    var other:Motor = actors[j];
                    dx = other.x-p.x;
                    dz = other.z-p.z;
                    if (Math.abs(other.y-p.y)<1 && dx*dx+dz*dz<.5*.5) stacked++;
                }
            }
            trace("OPENING",m.id,ready,"of 15","high",high,"overlaps",stacked);
            check(ready==15 && high>0 && stacked==0,"rally "+m.id);
        }

        private function roles():void {
            scene.load([[0,-.5,0,60,1,60]]);
            var nav:BotNav = new BotNav(scene);
            var enemy:Motor = new Motor(scene);
            enemy.reset(0,0,0);
            var left:Motor = new Motor(scene), right:Motor = new Motor(scene);
            var a:BotPilot = new BotPilot(nav,left,1), b:BotPilot = new BotPilot(nav,right,2);
            left.infected = right.infected = true;
            left.reset(-.42,0,10);
            right.reset(.42,0,10);
            var team:Array = [enemy,left,right], widest:Number = 0;
            // The default setting deliberately disables organised flanks.
            // Test both modes with the same start, speed and target.
            for (var i:int=0; i<150; i++) {
                a.step(DT,enemy,5.6,team);
                b.step(DT,enemy,5.6,team);
                widest = Math.max(widest,right.x-left.x);
            }
            check(widest<1.45 && left.z<1.35 && right.z<1.35,"independent pursuit "+widest);
            left.reset(-.42,0,10);
            right.reset(.42,0,10);
            a.reset();b.reset();a.coordination=b.coordination=1;
            widest=0;
            for (i=0; i<150; i++) {
                a.step(DT,enemy,5.6,team);
                b.step(DT,enemy,5.6,team);
                widest = Math.max(widest,right.x-left.x);
            }
            check(widest>1.8 && left.z<1.35 && right.z<1.35,"flank and converge "+widest);
            var gunner:Motor = new Motor(scene), ai:BotPilot = new BotPilot(nav,gunner,7);
            enemy.infected = true;
            gunner.reset(0,0,12);
            var planted:int = 0, moving:int = 0;
            for (i=0; i<240; i++) {
                ai.step(DT,enemy,4.92);
                if (gunner.vx*gunner.vx+gunner.vz*gunner.vz<.04) planted++;
                else moving++;
            }
            check(moving>70 && planted>42 && gunner.z<16,"burst and strafe "+planted);
            ai.reset();
            ai.finisher = 1.87;
            gunner.reset(0,0,6);
            for (i=0; i<90; i++) ai.step(DT,enemy,4.92);
            check(gunner.z>1.5 && gunner.z<=1.87,"lunge into weapon reach "+gunner.z);
            ai.reset();
            check(ai.finisher==0,"reset drops the stale finishing target");
            gunner.meleeOnly = true;
            gunner.reset(0,0,12);
            for (i=0; i<150; i++) ai.step(DT,enemy,6.14);
            check(gunner.z>1.93 && gunner.z<2.9,"blade held in striking range "+gunner.z);
            scene.load([[0,-.5,0,60,1,60],[-1.86,.86,0,2.52,1.72,3]]);
            nav = new BotNav(scene);
            gunner.meleeOnly = false;
            gunner.reset(0,0,0);
            ai = new BotPilot(nav,gunner,13);
            var post:Motor = new Motor(scene);
            post.reset(0,0,0);
            for (i=0; i<60; i++) ai.step(DT,post,4.92);
            enemy.reset(5.6,0,0);
            var recovered:Boolean = false;
            for (i=0; i<84; i++) {
                ai.step(DT,enemy,4.92);
                if (gunner.landed && gunner.landY>=1.71) recovered = true;
            }
            check(recovered,"defender tucks onto a high crate");
        }
    }
}

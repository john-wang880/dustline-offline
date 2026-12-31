package {
    import dust.CollisionWorld;
    import dust.Motor;
    import flash.display.Sprite;
    import flash.system.fscommand;
    import flash.utils.getTimer;

    /** Input replays use only the live Motor and shipped map collision data. */
    public final class MovementChecks extends Sprite {
        private const KNIFE:Number = 6.28;
        private const RIFLE:Number = 4.92;
        private var checks:int, errors:int;
        private var w:CollisionWorld = new CollisionWorld();
        private var p:Motor = new Motor(w);

        public function MovementChecks() {
            var begin:int = getTimer();
            for each (var level:Object in MotionMaps.all()) {
                w.load(level.boxes,level.stairs,level.ladders);
                for each (var hz:int in [30,60,120]) {
                    for (var route:int=0; route<3; route++) {
                        drill(level,hz,route,KNIFE,1);
                        drill(level,hz,route,RIFLE,1);
                    }
                    drill(level,hz,2,KNIFE,0);
                    drill(level,hz,2,KNIFE,2);
                    turn(level,hz);
                }
                if (level.id == "harbor") crawl();
                for each (var s:Array in level.stairs) stairs(level.id,s);
                for each (var l:Array in level.ladders) ladder(level.id,l);
                for each (s in level.start) {
                    check(w.canStand(s[0],s[1],s[2]),"spawn "+level.id+" "+s);
                }
            }
            controls();
            walls();
            rays();
            trace("MOTOR",checks,"checks",errors,"failed",getTimer()-begin,"ms");
            fscommand("quit");
        }

        private function check(ok:Boolean, tag:String):void {
            checks++;
            if (!ok) {
                errors++;
                trace("FAIL",tag,"position",p.x.toFixed(3),p.y.toFixed(3),p.z.toFixed(3));
            }
        }

        private function drill(level:Object, hz:int, route:int, speed:Number, mode:int):void {
            var d:Object = level.drills[route];
            p.reset(d.start[0],d.start[1],d.start[2]);
            // The depot planks are separated by open slots. With the knife,
            // start the first arc early rather than sprinting over the lip.
            var startTime:Number = level.id=="depot" && route==1 && speed==KNIFE ? .1 : .4;
            var jump:int = Math.round(startTime*hz), grab:int = jump+Math.round(.1*hz);
            var maxY:Number = 0, crest:Number = -1;
            var stops:Array = [], launches:int = 0;
            var label:String = [level.id,hz,route,speed,mode].join("/");
            for (var i:int=0; i<4*hz; i++) {
                var release:Boolean = level.id=="fort" && ((route==0 && stops.length==1 && p.z<8.12) ||
                    (route==1 && p.z<18.95));
                if (level.id=="depot" && route==1 && speed==KNIFE && p.vy<0) release = true;
                p.step(1/hz,0,release ? 0 : -1,speed,mode == 1 ? i>=jump : i==jump || (mode==2 && i==grab),
                       route==2 && mode==1 && i>=grab);
                if (p.launched) launches++;
                if (!stops.length) {
                    maxY = Math.max(maxY,p.y);
                    if (crest<0 && p.y>=d.heights[0]) crest = -p.vz;
                }
                if (p.landed) {
                    var wanted:Number = mode == 0 ? 0 : d.heights[stops.length];
                    check(Math.abs(p.landY-wanted)<.002,label+" floor "+stops.length+" y="+p.landY);
                    stops.push(p.landZ.toFixed(3));
                    if (stops.length == d.heights.length || mode != 1) break;
                }
            }
            check(stops.length==(mode==1 ? d.heights.length : 1),"landings "+label);
            if (mode != 1) check(launches==1,"no double impulse "+label);
            if (route==2 && speed==KNIFE) {
                check(Math.abs(maxY-(mode==0 ? 1.552 : 1.892))<.006,"apex "+label);
                if (mode != 0) check(crest>3.5,"clear face "+label+" speed "+crest);
                if (level.id=="harbor") trace("DECK",hz,mode,stops,maxY.toFixed(3),crest.toFixed(3));
            }
        }

        private function turn(level:Object,hz:int):void {
            var start:Array = level.start[0];
            p.reset(start[0],start[1],start[2]);
            var i:int;
            for (i=0; i<Math.round(.3*hz); i++) p.step(1/hz,0,-1,KNIFE,false);
            var low:Number = KNIFE, high:Number = 0;
            for (i=0; i<Math.round(.48*hz); i++) {
                var right:Boolean = i>=Math.round(.1*hz);
                p.step(1/hz,right ? 1 : 0,right ? 0 : -1,KNIFE,i==0);
                var speed:Number = Math.sqrt(p.vx*p.vx+p.vz*p.vz);
                low = Math.min(low,speed);
                high = Math.max(high,speed);
            }
            check(low>5.4 && high<=KNIFE+.001 && p.vx>6,"turn "+level.id+" "+hz);
            if (level.id=="harbor") trace("TURN",hz,low.toFixed(3),high.toFixed(3));
        }

        private function stairs(id:String,s:Array):void {
            var dx:Number = Math.round(-Math.sin(s[5])), dz:Number = Math.round(-Math.cos(s[5]));
            var label:String = "stair "+id+" at "+s[0]+","+s[1];
            var h:Number = w.ground(s[0],s[6]+s[4]*.5+.01,s[1]);
            check(Math.abs(h-(s[6]+s[4]*.5))<.001,label+" midpoint");
            p.reset(s[0]-dx*(s[3]*.5+.48),s[6],s[1]-dz*(s[3]*.5+.48));
            var lost:int = 0;
            for (var i:int=0; i<180; i++) {
                p.step(1/60,dx,dz,KNIFE,false);
                if (!p.grounded || p.landed) lost++;
                if (p.y>=s[4]+s[6]-.001) break;
            }
            check(i<180 && !lost,label+" rise contacts="+lost);
            for (i=0; i<180; i++) {
                p.step(1/60,-dx,-dz,KNIFE,false);
                if (!p.grounded || p.landed) lost++;
                if (p.y<=s[6]+.001) break;
            }
            check(i<180 && !lost,label+" descent contacts="+lost);
        }

        private function ladder(id:String,l:Array):void {
            p.reset(l[0]+.44*l[3],l[1],l[2]+.44*l[5]);
            var count:int = 0;
            for (var i:int=0; i<Math.ceil((l[6]/4.15+.45)*60); i++) {
                p.step(1/60,-l[3],-l[5],RIFLE,true);
                if (p.launched) count++;
            }
            check(!count && !p.climbing && p.grounded && Math.abs(p.y-l[6])<.015,
                  "ladder "+id+" "+l[0]+","+l[2]+" expected "+l[6]);
        }

        private function crawl():void {
            p.reset(-17,0,3.9);
            var i:int;
            for (i=0; i<55; i++) p.step(1/60,1,0,RIFLE,false);
            check(p.x< -15.96,"standing body stopped by low tunnel");
            for (i=0; i<76; i++) p.step(1/60,1,0,RIFLE,false,true);
            check(p.x> -14 && p.x< -11,"enter passage crouched");
            for (i=0; i<15; i++) p.step(1/60,0,0,RIFLE,i==6);
            check(p.y+p.height<=1.5961 && p.grounded,"head blocked under ceiling");
            for (i=0; i<125; i++) p.step(1/60,1,0,RIFLE,false);
            check(p.x> -9.8 && p.tuckRatio==0,"stand on exit");
        }

        private function controls():void {
            w.load([[0,-.25,0,40,.5,40]]);
            var i:int, jumps:int;
            for each (var tap:int in [32,40]) {
                p.reset(0,0,0);
                jumps = 0;
                for (i=0; i<60; i++) {
                    p.step(1/60,0,0,RIFLE,i==0 || i==tap);
                    if (p.launched) jumps++;
                }
                check(jumps==(tap==32 ? 1 : 2),"landing buffer "+tap);
            }
            p.reset(0,0,0);
            var eye:Number = 0, sole:Number = 0;
            for (i=0; i<28; i++) {
                p.step(1/60,0,0,RIFLE,i==0 || i==6);
                eye = Math.max(eye,p.eyeY);
                sole = Math.max(sole,p.y);
            }
            check(Math.abs(eye-3.142)<.003 && Math.abs(sole-1.892)<.003,
                  "tuck changes soles only");
            p.reset(0,0,0);
            for (i=0; i<90; i++) p.step(1/60,1,1,KNIFE,false);
            check(Math.abs(p.vx*p.vx+p.vz*p.vz-KNIFE*KNIFE)<.001,"diagonal capped");
            var x:Number = p.x;
            for (i=0; i<20; i++) p.step(1/60,0,0,KNIFE,false);
            check((p.x-x)*Math.SQRT2<.23 && p.vx==0,"ledge brake");
            w.load([[-5,-.25,0,10,.5,10]]);
            for each (var delay:int in [5,6]) {
                p.reset(-1,0,0);
                for (i=0;i<60 && p.grounded;i++) p.step(1/60,1,0,KNIFE,false);
                for (i=0;i<delay;i++) p.step(1/60,1,0,KNIFE,false);
                p.step(1/60,1,0,KNIFE,true);
                check(p.launched==(delay==5),"edge grace "+delay);
            }
        }

        private function walls():void {
            w.load([[0,-.25,0,40,.5,40],[.1,3,0,.2,6,20]]);
            p.reset(-.326,0,6);
            for (var i:int=0;i<80;i++) p.step(1/60,1,-1,KNIFE,i==18);
            check(p.x<=-.32499 && p.vz< -4.15 && p.grounded,"diagonal slide along wall");
            p.reset(-.325,0,0);
            for (i=0;i<30;i++) p.step(1/60,1,0,KNIFE,i==0);
            p.step(1/60,-1,0,KNIFE,false);
            check(p.vx<0 && p.x<-.325,"release pressure without kick");
            w.load([[0,-.25,0,40,.5,40],[1,1,0,2,2,5]]);
            p.reset(-2,0,0);
            for (i=0;i<150;i++) p.step(1/60,1,0,KNIFE,i>=12,i>=18);
            check(p.x<=-.32499,"no suction up a 2 m crate");
        }

        private function rays():void {
            w.load([[0,-.5,0,60,1,60],[0,4,0,5,.5,5],[0,1,-8,.05,2,.02]],
                   [[10,0,4,8,4,0,0,"step"]]);
            check(w.ground(0,1,0)==0 && w.ground(0,6,0)==4.25,"bridge layers");
            check(Math.abs(w.raycast(0,1,0,0,0,-3,100)-7.99)<.001,"thin face normalized");
            check(w.raycast(0,2.5,0,0,0,-1,100)==100,"clear ray");
            check(w.raycast(0,1,0,0,1,0,10)==2.75,"ceiling ray");
            check(Math.abs(w.raycast(10,1,8,0,0,-1,20)-6)<.001,"ramp plane");
            check(Math.abs(w.raycast(10,6,0,0,-1,0,20)-4)<.001,"ramp vertical");
        }
    }
}

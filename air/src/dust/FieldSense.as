package dust {
    /**
     * Each hunter keeps its own sightings. A hidden human does not steer
     * the motor. Sounds describe a patch of ground, never a live target.
     * With no lead the hunter searches public landmarks on the map.
     */
    public final class FieldSense {
        private var memory:Array=[],visited:Array=[];
        private var destination:Motor;
        private var refresh:Number=0,timeout:Number=0;
        private var post:int=-1,tag:int=-1,last:int=-1;
        public var reason:String="";
        public function FieldSense(world:CollisionWorld) {
            destination=new Motor(world);
        }
        public function reset():void {
            focusID=-1;
            memory.length=visited.length=0;
            reason="";post=tag=last=-1;refresh=timeout=0;
        }
        // A brief preference for the last runner the bot actually saw.
        // The weighted distance can be beaten by a closer or vulnerable
        // rival. A new incarnation never inherits somebody else's focus.
        private var focusID:int=-1,focusLife:uint;
        private var focusStart:Number,focusSeen:Number;
        public function focus(f:Fighter,now:Number):void {
            if (f.id!=focusID || focusLife!=f.incarnation || now-focusSeen>.7) {
                focusID=f.id;focusLife=f.incarnation;focusStart=now;
            }
            focusSeen=now;
        }
        public function preference(f:Fighter,now:Number,hunter:int):Number {
            if (hunter<=0 || focusID!=f.id || focusLife!=f.incarnation || now-focusSeen>.7) return 0;
            return (hunter==2?3.4:2.4)*Math.max(0,1-(now-focusStart)/1.35);
        }
        private function note(m:Match,f:Fighter,x:Number,y:Number,z:Number,how:String,life:Number):void {
            var mark:Object=memory[f.id];
            if (!mark) mark=memory[f.id]={};
            mark.x=x;mark.y=y;mark.z=z;mark.revision=f.incarnation;
            mark.time=m.clock;mark.until=m.clock+life;mark.kind=how;
        }
        public function sight(m:Match,u:Fighter,f:Fighter):void {
            var p:Motor=f.body;
            note(m,f,p.x,p.y,p.z,"sight",3.9+(u.infected?m.cfg.hunter:1)*.81);
        }
        public function listen(m:Match,u:Fighter,f:Fighter,d:Number):void {
            if (f.vanish>0 || !f.active || u.infected==f.infected) return;
            var q:Motor=f.body;
            var firearm:Boolean=f==m.me ? m.arms.isGun && m.arms.shotAge<.20 :
                f.attack>0 && f.method=="shot";
            var running:Boolean=q.grounded && q.tuckRatio<.25 && q.vx*q.vx+q.vz*q.vz>7.8;
            var heard:Boolean=firearm && d<29 || running && d<9+(u.infected?m.cfg.hunter:1) || q.landed && q.landSpeed>3 && d<13;
            // A visible ally may report a sighting. No report can be
            // relayed again as a fresh sighting by a second hunter.
            if (!heard && u.infected && m.cfg.coordination) {
                for each (var ally:Fighter in m.units) {
                    if (ally==u || !ally.active || !ally.infected || !ally.pilot || ally.enemy!=f ||
                        !ally.pilot.visible || !m.canSee(ally.body,q)) continue;
                    if (m.cfg.coordination==1 && (Match.distance(ally.body,u.body)>6 || !m.canSee(u.body,ally.body))) continue;
                    heard=true;
                    break;
                }
            }
            if (!heard) return;
            var old:Object=memory[f.id];
            if (old && old.revision==f.incarnation && m.clock-old.time<.26) return;
            var grid:Number=firearm?1.6:2.25;
            var x:Number=Math.round(q.x/grid)*grid,z:Number=Math.round(q.z/grid)*grid;
            var y:Number=m.world.ground(x,q.y+.41,z);
            if (y==CollisionWorld.VOID || !m.world.canStand(x,y+.01,z,Motor.HEIGHT,q.radius)) return;
            note(m,f,x,y,z,firearm ? "gun" : "area",firearm?4.1:2.7);
            refresh=0;
        }
        public function forget(f:Fighter):void {memory[f.id]=null;}
        public function pursue(f:Fighter=null):void {
            reason="";tag=post=-1;refresh=timeout=0;last=f?f.id:-1;
        }
        public function keep(m:Match,u:Fighter,other:Fighter):Boolean {
            // Commit to the last visible corner for a short time. A distant
            // sighting should not keep turning a pursuer completely around.
            if (!u.infected || !m.cfg.hunter || last<0 || !other || other.id==last) return false;
            var mark:Object=memory[last];
            if (!mark || mark.time==m.clock && mark.kind=="sight" || m.clock-mark.time>(m.cfg.hunter==2?2.45:1.54)) return false;
            var lost:Fighter=m.units[last];
            if (!lost || !lost.active || lost.incarnation!=mark.revision || lost.vanish>0 ||
                lost.infected==u.infected) return false;
            var p:Motor=u.body;
            var x:Number=mark.x-p.x,y:Number=mark.y-p.y,z:Number=mark.z-p.z;
            var d:Number=Math.sqrt(x*x+y*y+z*z);
            if (d<1.42 || d>13 || Match.distance(p,other.body)<Math.max(4.35,d+2.65)) return false;
            return true;
        }
        // A brief, local lead can outlive an occlusion. Decisions may use
        // the observation's range, never the current location of its owner.
        public function closeLead(m:Match,u:Fighter):Boolean {
            if (!u.infected || !m.cfg.hunter) return false;
            var maxAge:Number=m.cfg.hunter==2 ? 2.26 : 1.39;
            var radius:Number=m.cfg.hunter==2 ? 15.2 : 10.3;
            for (var i:int=0;i<memory.length;i++) {
                var mark:Object=memory[i];
                if (!mark || mark.until<m.clock || m.clock-mark.time>maxAge) continue;
                var f:Fighter=m.units[i];
                if (!f || !f.active || f.infected || f.incarnation!=mark.revision || f.vanish>0) continue;
                var dx:Number=mark.x-u.body.x,dy:Number=mark.y-u.body.y,dz:Number=mark.z-u.body.z;
                if (dx*dx+dy*dy+dz*dz<radius*radius) return true;
            }
            return false;
        }
        // In the absence of a live lead, a visible landing can be
        // inspected from the ground. Only public map points are queried.
        private function inspect(m:Match,p:Motor,pt:Array):Boolean {
            var dx:Number=pt[0]-p.x,dz:Number=pt[2]-p.z;
            var height:Number=pt[1]+1.10-p.eyeY;
            var square:Number=dx*dx+dz*dz+height*height;
            if (square>324) return false;
            var d:Number=Math.sqrt(square);
            return m.world.raycast(p.x,p.eyeY,p.z,dx,height,dz,d)>=d-.06;
        }
        public function trail(m:Match,u:Fighter):Motor {
            var p:Motor=u.body,now:Number=m.clock;
            var arrived:Boolean=reason!="" && Match.distance(p,destination)<1.53;
            if (reason!="" && !arrived && refresh>now && timeout>now) return destination;
            if (arrived || timeout<=now) {
                if (post>=0) visited[post]=now;
                if (tag==last) last=-1;
                if (tag>=0 && memory[tag] && Math.abs(memory[tag].x-destination.x)<.1 &&
                    Math.abs(memory[tag].z-destination.z)<.1) memory[tag]=null;
                tag=post=-1;reason="";
            }
            refresh=now+.28;
            var best:Number=Infinity,index:int=-1;
            var mark:Object,dx:Number,dz:Number,dy:Number,cost:Number;
            for (var i:int=0;i<memory.length;i++) {
                mark=memory[i];
                if (!mark) continue;
                var f:Fighter=m.units[i];
                if (mark.until<now || !f || !f.active || f.infected==u.infected ||
                    f.incarnation!=mark.revision || f.vanish>0) {
                    memory[i]=null;continue;
                }
                dx=mark.x-p.x;dz=mark.z-p.z;dy=mark.y-p.y;
                if (dx*dx+dz*dz+dy*dy<1.5) continue;
                cost=Math.sqrt(dx*dx+dz*dz+dy*dy)+(now-mark.time)*1.66-(i==tag?1.55:0)-(i==last?3.33:0);
                if (cost<best) {index=i;best=cost;}
            }
            destination.infected=p.infected;
            if (index>=0) {
                mark=memory[index];
                if (tag!=index) timeout=now+6;
                tag=index;post=-1;reason=mark.kind;
                destination.reset(mark.x,mark.y+.014,mark.z);
                return destination;
            }
            var sweep:Boolean=u.infected && m.cfg.hunter==2;
            if (post>=0) {
                if (!sweep || timeout-now>5.4 || !inspect(m,p,m.map.posts[post])) return destination;
                visited[post]=now;
                post=-1;
            }
            // Choose among possible defensive spots without consulting
            // assignments or actual occupation. Recently cleared ones wait.
            var spots:Array=m.map.posts;
            for (i=0;i<spots.length;i++) {
                var pt:Array=spots[i];
                dx=pt[0]-p.x;dz=pt[2]-p.z;dy=pt[1]-p.y;
                cost=Math.sqrt(dx*dx+dz*dz+dy*dy);
                if (cost<2.3) continue;
                cost+=((i*11+u.id*17+i*u.id*5+m.roundNo*3)%17)*.55;
                if (sweep) {
                    // Exploring on foot is faster than climbing a tower
                    // to check an empty balcony. A real sighting or sound
                    // takes priority over this search at the next scan.
                    cost+=Math.max(0,dy)*2.3;
                    if (inspect(m,p,pt)) visited[i]=now;
                    if (visited[i]!==undefined) cost+=Math.max(0,45-(now-visited[i])*1.49);
                } else if (visited[i]!==undefined) cost+=Math.max(0,26-(now-visited[i])*1.7);
                if (cost<best) {best=cost;index=i;}
            }
            if (index<0) {pursue();return null;}
            tag=-1;post=index;reason="patrol";timeout=now+6.7;
            pt=spots[post];destination.reset(pt[0],pt[1]+.01,pt[2]);
            return destination;
        }
    }
}

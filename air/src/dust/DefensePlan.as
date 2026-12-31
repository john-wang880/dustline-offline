package dust {
    /**
     * Reserve places, never move a character directly. Posts are reached
     * through the same walk, vault and ladder controller as all other goals.
     */
    public final class DefensePlan {
        private var m:Match;
        private var sites:Array, chosen:Array=[];
        private var checkIn:Number=0,still:Number=0;
        private var px:Number=0,py:Number=0,pz:Number=0;
        private var signature:int=-1,cap:int=2;
        private var anchored:Boolean=false;
        private var pressure:Number=0;
        public static const ESCORT:int=-2;
        private var station:int=-1;
        public function get order():int {return station;}
        public function get allies():int {
            if (station<0) return 0;
            var n:int=0;
            for each (var u:Fighter in m.units) if (u!=m.me && u.postId==ESCORT && valid(u)) n++;
            return n;
        }
        public function direct(site:int):Boolean {
            if (site>=0 && (site>=m.map.posts.length || m.cfg.squad<=1 || !valid(m.me) ||
                m.parkour || m.practice || m.finale || m.over>0 || m.console.flying ||
                !m.started && m.cfg.side==2)) return false;
            if (site==station) return site>=0;
            station=site;
            still=0;anchored=false;checkIn=.35;
            arrange(roster());
            return station>=0;
        }
        public function DefensePlan(match:Match) {
            m=match;
            sites=m.map.posts.concat(m.map.reserves);
        }
        private function valid(u:Fighter):Boolean {
            return u.active && !u.hero && !(m.started?u.infected:u.starter);
        }
        private function roster():int {
            var mask:int=0;
            for each (var u:Fighter in m.units) if (valid(u)) mask|=1<<u.id;
            return mask;
        }
        public function reset():void {
            checkIn=.37;still=0;anchored=false;station=-1;
            px=m.me.body.x;py=m.me.body.y;pz=m.me.body.z;
            var initial:int=0;
            for each (var u:Fighter in m.units) {u.postId=-1;if (u.starter) initial++;}
            pressure=Math.min(1,Math.max(0,(initial/m.units.length-.36)*7.15));
            arrange(roster());
        }
        public function step(dt:Number):void {
            if (station>=0 && (!valid(m.me) || m.finale || m.cfg.squad==1 || m.over>0)) direct(-1);
            if (m.parkour || m.practice || m.finale) return;
            var p:Motor=m.me.body;
            var settled:Boolean=station<0 && valid(m.me) && p.grounded && !p.climbing &&
                p.y>1.1 && p.vx*p.vx+p.vz*p.vz<1;
            if (!settled || (p.x-px)*(p.x-px)+(p.z-pz)*(p.z-pz)>1.96 || Math.abs(p.y-py)>.39) {
                px=p.x;py=p.y;pz=p.z;still=0;
            } else still+=dt;
            checkIn-=dt;
            if (checkIn>0 && cap==m.cfg.squad) return;
            checkIn=.35;
            var watch:Boolean=still>=1.25 && m.elapsed>6 && m.cfg.squad>1;
            var live:int=roster();
            if (signature==live && watch==anchored && cap==m.cfg.squad) return;
            anchored=watch;
            arrange(live);
        }
        /** A nearby partner can call a visible target. The listener still
         * has to see the target, turn, acquire and fire. A call never moves
         * either shooter or reserves another place in the squad. */
        public function warning(listener:Fighter):Fighter {
            if (m.cfg.squad<2 || listener.postId==-1 || listener.infected || listener.hero) return null;
            var choice:Fighter=null,urgency:Number=100;
            for each (var other:Fighter in m.units) {
                if (other==listener || other==m.me || other.postId!=listener.postId ||
                    !other.active || other.infected || other.hero || !other.pilot.visible) continue;
                var f:Fighter=other.enemy;
                if (!f || !f.active || !f.infected || f.vanish>0 || f.protect>0) continue;
                var d:Number=Match.distance(other.body,f.body);
                if (d>=urgency || d>19 || Match.distance(other.body,listener.body)>9) continue;
                if (m.canSee(listener.body,other.body) && m.canSee(other.body,f.body)) {
                    choice=f;urgency=d;
                }
            }
            return choice;
        }
        public function committed(listener:Fighter,f:Fighter):Boolean {
            if (m.cfg.squad<2 || listener.postId==-1 || listener.infected || listener.hero) return false;
            for each (var other:Fighter in m.units) {
                if (other==listener || other.postId!=listener.postId || other==m.me ||
                    !other.active || other.infected || other.hero) continue;
                if (other.locked!=f && !(other.enemy==f && other.melee && other.pilot.visible)) continue;
                if (Match.distance(other.body,f.body)<4.8 && Match.distance(other.body,listener.body)<9 &&
                    m.canSee(listener.body,other.body) && m.canSee(other.body,f.body)) return true;
            }
            return false;
        }
        // When there are few defenders, score a second perch covering the
        // first one. Keep distinct high points separated. No enemy positions
        // or unrevealed identities enter this sight-line calculation.
        private function support(q:Array):Number {
            if (!pressure || cap<2 || q[1]<1.8) return 0;
            var bonus:Number=0;
            for each (var other:Array in chosen) {
                if (other[1]<1.8) continue;
                var x:Number=other[0]-q[0],z:Number=other[2]-q[2],y:Number=other[1]-q[1]-.53;
                var d:Number=Math.sqrt(x*x+y*y+z*z);
                if (d<9 || d>23) continue;
                if (m.world.raycast(q[0],q[1]+1.58,q[2],x,y,z,d)<d-.06) continue;
                bonus=Math.max(bonus,12.5-Math.abs(d-14)*.69);
            }
            return pressure*(bonus+Math.min(6,q[1])*1.25);
        }
        // A distant alert cannot aim a weapon. Guards scan the approach once
        // planted and keep moving their head at the same bounded turn speed.
        public function scan(u:Fighter,dt:Number):void {
            var p:Motor=u.body;
            var centre:Number=Math.atan2(p.x,p.z);
            var bias:Number=0;
            if (cap>1 && u.postId!=-1) {
                var position:int=0,members:int=0;
                for each (var f:Fighter in m.units) {
                    if (f==m.me || !valid(f) || f.postId!=u.postId) continue;
                    members++;
                    if (f.id<u.id) position++;
                }
                if (members>1) bias=(position/(members-1)-.5)*1.82;
            }
            var look:Number=centre+bias+Math.sin(m.clock*.91+u.id*1.4)*(bias==0?1.33:1.11);
            var delta:Number=Math.atan2(Math.sin(look-u.yaw),Math.cos(look-u.yaw));
            u.yaw+=Math.min(2.2*dt,Math.max(-2.2*dt,delta));
        }
        private function bestPost(u:Fighter):int {
            var top:Number=1e9,best:int=-1;
            for (var i:int=0;i<sites.length;i++) {
                var q:Array=sites[i];
                if (chosen.indexOf(q)>=0) continue;
                var dx:Number=u.body.x-q[0],dz:Number=u.body.z-q[2];
                var score:Number=Math.sqrt(dx*dx+dz*dz)-1.18*q[1]-support(q);
                // Use street reserves when all regular positions in this
                // area are taken. A roster can exceed the number of towers.
                if (i>=m.map.posts.length) score+=13.5;
                if (u.postId==i) score-=9.6;
                var nearest:Number=80;
                for each (var other:Array in chosen) {
                    dx=other[0]-q[0];dz=other[2]-q[2];
                    var gap:Number=Math.sqrt(dx*dx+dz*dz);
                    if (gap<nearest) nearest=gap;
                }
                score+=Math.max(0,11-nearest)*3.65+Math.max(0,6-nearest)*6;
                if (score<top) {best=i;top=score;}
            }
            return best;
        }
        private function send(u:Fighter,no:int,point:Array):void {
            if (u.postId==no && Math.abs(u.post.x-point[0])<.05 &&
                Math.abs(u.post.y-point[1])<.05 && Math.abs(u.post.z-point[2])<.05) return;
            u.postId=no;
            u.post.reset(point[0],point[1]+.01,point[2]);
            u.pilot.changedPost();
        }
        private function fill(pool:Array,no:int,point:Array,places:int):void {
            for (var j:int=0;j<places && pool.length;j++) {
                var nearest:Number=1e9,pick:int=0;
                for (var i:int=0;i<pool.length;i++) {
                    var f:Fighter=pool[i];
                    var dx:Number=point[0]-f.body.x,dz:Number=point[2]-f.body.z;
                    var cost:Number=dx*dx+dz*dz+(f.postId==no?-72:0);
                    if (cost<nearest) {nearest=cost;pick=i;}
                }
                send(pool.splice(pick,1)[0],no,point);
            }
        }
        private function arrange(mask:int):void {
            signature=mask;cap=m.cfg.squad;
            chosen.length=0;
            var waiting:Array=[];
            for each (var f:Fighter in m.units) {
                if (f==m.me) continue;
                if ((mask&(1<<f.id))!=0) waiting.push(f);
                else f.postId=-1;
            }
            if (mask&1) {
                var p:Motor=m.me.body;
                var local:Array=[p.x,p.y,p.z];
                if (station>=0) {
                    // Reserve the actual post, including the local player's
                    // place. Post selection cannot move any of the members.
                    chosen.push(sites[station]);
                    fill(waiting,ESCORT,sites[station],cap-1);
                } else {
                    chosen.push(local);
                    if (anchored) fill(waiting,ESCORT,local,cap-1);
                }
            }
            // Pick one site per group. Do not direct adjacent squads to the
            // same staircase merely because their nearest post is busy.
            while (waiting.length) {
                var leader:Fighter=waiting.shift();
                var site:int=bestPost(leader);
                if (site<0) {
                    send(leader,-1,[leader.body.x,leader.body.y,leader.body.z]);
                    continue;
                }
                var point:Array=sites[site];
                chosen.push(point);
                send(leader,site,point);
                fill(waiting,site,point,cap-1);
            }
        }
    }
}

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
        public static const ESCORT:int=-2;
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
            checkIn=.37;still=0;anchored=false;
            px=m.me.body.x;py=m.me.body.y;pz=m.me.body.z;
            for each (var u:Fighter in m.units) u.postId=-1;
            arrange(roster());
        }
        public function step(dt:Number):void {
            if (m.parkour || m.practice || m.finale) return;
            var p:Motor=m.me.body;
            var settled:Boolean=valid(m.me) && p.grounded && !p.climbing &&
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
        private function bestPost(u:Fighter):int {
            var top:Number=1e9,best:int=-1;
            for (var i:int=0;i<sites.length;i++) {
                var q:Array=sites[i];
                if (chosen.indexOf(q)>=0) continue;
                var dx:Number=u.body.x-q[0],dz:Number=u.body.z-q[2];
                var score:Number=Math.sqrt(dx*dx+dz*dz)-1.18*q[1];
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
                chosen.push(local);
                if (anchored) fill(waiting,ESCORT,local,cap-1);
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

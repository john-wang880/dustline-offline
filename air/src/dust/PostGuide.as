package dust {
    /**
     * A personal waypoint reuses the map's existing walk/jump graph. It
     * stores no opponent positions, assigns no actor transforms and never
     * spends the combat random stream. Calling partners is a separate order.
     */
    public final class PostGuide {
        // Post index, name, advice for the defender. Index into each
        // level's collision-tested posts, never a second set of coordinates.
        private static const SITES:Object={
            harbor:[
                [1,"海关仓","跳上木箱，留意东面的梯口"],
                [5,"引航站","窄箱上台，向东看信号桥"],
                [3,"后甲板","船尾收腿跳，向西看侧梯"],
                [11,"船楼","先登甲板，再上船楼俯看两侧"]],
            pass:[
                [1,"关栈","木箱上台，向西看检货廊"],
                [5,"西哨","贴墙跳箱，守住东侧梯口"],
                [3,"盐仓","高箱要收腿，注意两侧梯口"],
                [4,"东哨","从东梯上，向南看木棚"]],
            quarry:[
                [1,"锯木厂","跳箱上屋顶，向东看断桥"],
                [5,"排水房","对准窄箱，提防西面和北面"],
                [4,"东机房","高箱收腿跳，向西看吊盘"],
                [3,"车库","盯住北梯和来自断桥的跳跃"]],
            city:[
                [1,"织坊","沿木箱上台，盯住东侧货梯"],
                [7,"西风台","踩稳窄箱，向东看染坊"],
                [3,"东钟楼","高箱收腿跳，向西看吊台"],
                [6,"星廊","看住长廊和天文院的高低差"]],
            depot:[
                [1,"卸货台西","上台后注意西侧的梯子"],
                [3,"卸货台东","从北梯上台，掩护中间箱口"],
                [4,"水泵房","高箱收腿跳，留心东侧梯口"],
                [5,"过街廊桥","盯住西侧梯口，防守桥面"]],
            fort:[
                [2,"西侧高台","借双箱上台，观察南广场"],
                [3,"东侧高台","留意东街拐角的高箱"],
                [6,"东门楼","爬北梯，守住拱门长街"],
                [7,"西门楼","看好南梯，掩护西侧高台"]],
            astrolabe:[
                [1,"南望台","守住朝南的双箱入口"],
                [5,"西眺台","沿窄箱跳上，守住南侧箱口"],
                [3,"东藏馆","高箱收腿跳，向东看彩棚"],
                [2,"孤塔","守住唯一的北梯，俯看水榭"]],
            aurora:[
                [1,"南仓","双箱上台，掩护停机坪"],
                [5,"西冷库","沿墙跳窄箱，盯紧南侧"],
                [3,"实验楼","高箱收腿跳，向东看洗消台"],
                [2,"观测塔","守住唯一的南梯，俯看东泵站"]]
        };
        private var m:Match;
        private var target:Motor;
        private var life:uint;
        private var px:Number,py:Number,pz:Number,cool:Number=0;
        private var fast:Boolean=false;
        public var choices:Array,selection:int=-1;
        public var planned:Boolean=false,arrived:Boolean=false;
        public var distance:Number=0,action:String="";
        public var nextX:Number=0,nextY:Number=0,nextZ:Number=0;
        internal var path:Vector.<NavSpot>=new Vector.<NavSpot>();
        internal var first:int=0;
        public function PostGuide(game:Match) {
            m=game;
            choices=SITES[m.map.id] || [];
            target=new Motor(m.world);
        }
        public function get available():Boolean {
            return !m.parkour && !m.practice && choices.length>0;
        }
        public function get open():Boolean {
            return available && m.over==0 && m.me.active && !m.console.flying && m.me.injection<=0;
        }
        public function get active():Boolean {return selection>=0 && open && life==m.me.incarnation;}
        public function get joined():Boolean {return m.defense.order>=0 && active;}
        public function get name():String {return selection<0 ? "" : choices[selection][1];}
        public function get length():int {return path.length;}
        public function spot(i:int):Array {return m.map.posts[choices[i][0]];}
        public function get canCall():Boolean {
            return open && !m.me.infected && !m.me.hero && !m.me.marked && !m.finale &&
                m.cfg.squad>1 && (m.started || m.cfg.side!=2);
        }
        public function get callText():String {
            if (!open) return "查看地图";
            if (m.me.infected || m.me.marked || m.me.hero || m.finale) return "仅可标记个人路线";
            if (m.cfg.squad==1) return "单人守点    F2 调整小队";
            if (!m.started && m.cfg.side==2) return "变异爆发后可呼叫队友";
            if (!active) return "先选择一个守点";
            if (joined) {
                var n:int=m.defense.allies;
                return (n>0 ? n+" 人支援" : "暂无队友")+"    再按取消";
            }
            return "呼叫队友    最多 "+(m.cfg.squad-1)+" 人";
        }
        public function clear():void {
            if (m.defense.order>=0) m.defense.direct(-1);
            selection=-1;life=0;planned=arrived=false;lane=null;
            path.length=first=0;cool=distance=0;action="";
        }
        public function select(i:int):Boolean {
            if (i<0 || i>=choices.length || !open) return false;
            if (active && i==selection) return true;
            var keep:Boolean=joined && canCall;
            if (!keep && m.defense.order>=0) m.defense.direct(-1);
            selection=i;life=m.me.incarnation;
            var pt:Array=spot(i);
            target.reset(pt[0],pt[1]+.018,pt[2]);
            if (keep) m.defense.direct(choices[i][0]);
            cool=0;px=py=pz=-1000;
            planned=arrived=false;first=path.length=0;lane=null;
            update(0);
            return true;
        }
        public function input():void {
            var c:Controls=m.controls;
            if (!available || (!c.routed && !c.held[77])) return;
            var keys:int=c.routed;
            for (var i:int=0;i<4;i++) {
                if (c.held[77] && c.taps[49+i]) keys|=1<<i;
                if (keys & (1<<i)) c.taps[49+i]=false;
            }
            if (c.held[77] && c.taps[71]) keys|=16;
            if (c.held[77] && c.taps[88]) keys|=32;
            c.routed=0;
            if (c.held[9] || !open || !keys) return;
            if (keys&32) {
                if (selection>=0) {clear();m.audio.play("tick",.48);m.hint("已清除守点");}
                return;
            }
            for (i=0;i<4;i++) if (keys&(1<<i)) {
                if (select(i)) {m.audio.play("tick",.52);m.hint(name+"    "+choices[i][2],2.1);}
                break;
            }
            if ((keys&16) && active && canCall) {
                var adding:Boolean=!joined;
                m.defense.direct(adding ? choices[selection][0] : -1);
                m.audio.play("select",.46);
                m.hint(joined ? "集合点    "+name : "已取消集合",1.7);
            }
        }
        // When the chosen roof is on one of the real practice lanes, use its
        // authored touches. Weighted routing may otherwise prefer a side
        // ladder and keep pointing back after the first successful jump.
        private var lane:Object=null;
        public function get onBoxes():Boolean {return lane!=null && first<path.length;}
        private function boxes(p:Motor):Boolean {
            if (p.climbing) return false;
            for each (var run:Object in m.map.drills) {
                var x:Number=run.start[0];
                if (Math.abs(x-target.x)>4.5 || Math.abs(p.x-x)>1.24) continue;
                var levels:Array=run.heights;
                var n:int=levels.length;
                var z:Array=run.landings || run.centers;
                if (Math.abs(levels[n-1]-target.y)>.12 || Math.abs(z[n-1]-target.z)>6.3) continue;
                if (p.z>run.start[2]+1.5 || p.z<z[n-1]-.27 || p.y<-.12) continue;
                var from:int=0;
                for (var i:int=0;i<n;i++) if (p.y>=levels[i]-.13) from=i+1;
                if (from==n || p.z<z[from]+.08) continue;
                if (from && Math.abs(levels[from-1]-p.y)>.14 || !from && p.y>.14) continue;
                path.length=0;
                for (i=0;i<n;i++) path.push(new NavSpot(x,levels[i],z[i]));
                lane=run;first=from;
                return true;
            }
            return false;
        }
        private function onLane(p:Motor):void {
            if (p.landed || p.grounded) {
                // Repeated jump (landed and launched in the same time step)
                // is a valid touch even with no grounded frame in between.
                var h:Number=p.landed?p.landY:p.y;
                while (first<path.length && h>path[first].y-.12 && Math.abs(p.z-path[first].z)<2.5)
                    first++;
                if (first==path.length) {
                    lane=null;cool=0;px=-1000;
                }
            }
            if (lane && (Math.abs(p.x-lane.start[0])>1.74 || p.climbing ||
                p.z>lane.start[2]+2.1 || first>0 && p.y<path[first-1].y-.47)) {
                lane=null;planned=false;path.length=first=0;cool=0;
            }
        }
        private function laneBearing(p:Motor):void {
            var next:NavSpot=path[first];
            nextX=next.x;nextY=next.y;nextZ=next.z;
            var h:Number=first ? path[first-1].y : 0;
            if (next.y-h>1.515 && !m.me.infected) action="起跳后收腿";
            else if (p.grounded && !first && p.z-next.z>3.76) action="助跑起跳";
            else action="跳箱    "+(first+1)+" / "+path.length;
            // A landing zone extends past its centre. Keep guiding toward
            // the roof when the soles pass the centre before touching down.
            if (p.z-nextZ<.26 && first+1<path.length) nextZ=path[first+1].z;
            else if (p.z-nextZ<.26) {nextX=target.x;nextZ=target.z;}
        }
        public function update(dt:Number):void {
            if (selection<0) return;
            if (!active) {clear();return;}
            var p:Motor=m.me.body;
            if (m.defense.order>=0 && !canCall) m.defense.direct(-1);
            if (p.grounded && Math.abs(p.y-target.y)<.37 && Match.distance(p,target)<1.64) {
                planned=arrived=true;lane=null;distance=0;action="已到达";
                path.length=first=0;nextX=target.x;nextY=target.y;nextZ=target.z;
                return;
            }
            if (lane) onLane(p);
            var running:Boolean=m.me.hero || m.me.infected || m.arms.slot==2;
            var dx:Number=p.x-px,dz:Number=p.z-pz;
            cool-=dt;
            // Do not replace an actual climb with the floor directly below
            // the ladder, or redirect a player in the middle of a jump.
            if (!lane && p.grounded && !p.climbing && (arrived || cool<=0 &&
                    (!planned || fast!=running || dx*dx+dz*dz>1.69 || Math.abs(p.y-py)>.43))) {
                px=p.x;py=p.y;pz=p.z;fast=running;
                var speed:Number=m.me.hero ? 6.64 : m.me.infected ? 5.56 : running ? 6.28 : 4.92;
                first=0;
                planned=boxes(p) || m.nav.plan(path,p,target,speed);
                cool=planned?.29:.84;
                if (!planned) path.length=0;
            }
            arrived=false;
            follow(p);
            if (onBoxes) laneBearing(p);
        }
        private function follow(p:Motor):void {
            nextX=target.x;nextY=target.y;nextZ=target.z;
            if (!planned) {
                distance=Match.distance(p,target);
                action=p.grounded ? "寻找入口" : p.climbing ? "继续攀爬" : "落地重算";
                return;
            }
            var i:int;
            var a:NavSpot,b:NavSpot;
            var x:Number=p.x,y:Number=p.y,z:Number=p.z;
            var dx:Number,dy:Number,dz:Number;
            // Advance past ordinary waypoints while retaining takeoff and
            // landing anchors until the next surface has actually been hit.
            while (!lane && first<path.length) {
                b=path[first];dx=b.x-x;dz=b.z-z;
                if (Math.abs(y-b.y)>.4 || dx*dx+dz*dz>1.21) break;
                first++;
            }
            var locked:Boolean=false;
            var detail:String="";
            distance=0;action=p.climbing ? "沿梯向上" : "前往守点";
            for (i=first;i<path.length;i++) {
                a=i>0?path[i-1]:null;
                b=path[i];dx=b.x-x;dy=b.y-y;dz=b.z-z;
                var length:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (!locked) {
                    nextX=b.x;nextY=b.y;nextZ=b.z;
                    if (a && a.climb==b || b.climb && b.climb==(i+1<path.length ? path[i+1] : null))
                        detail="沿梯向上";
                    else if (b.low) detail="下蹲通过";
                    else if (b.slope && dy>.12) detail="沿坡向上";
                    else if (a && a.leap==b && dx*dx+dz*dz>8) detail="助跑起跳";
                    else if (dy>1.525 && !m.me.infected) detail="起跳后收腿";
                    else if (dy>.30) detail="跳上平台";
                    else if (dy<-.7) detail="向下落地";
                    if (detail && distance<1.4) action=detail;
                    // Point at a jump's takeoff until the local player is
                    // close enough. Don't aim across a corner to a later node.
                    locked=detail!="" || distance+length>=2.05 || b.leap!=null;
                }
                distance+=length;
                x=b.x;y=b.y;z=b.z;
            }
            dx=target.x-x;dy=target.y-y;dz=target.z-z;
            distance+=Math.sqrt(dx*dx+dy*dy+dz*dz);
            if (!locked) {nextX=target.x;nextY=target.y;nextZ=target.z;}
        }
    }
}

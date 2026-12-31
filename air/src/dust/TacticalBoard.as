package dust {
    import flash.display.BitmapData;
    import flash.geom.Matrix;

    /** The large map and minimap project the same route.
     * Positions and arrows are in metres until the final screen transform. */
    public final class TacticalBoard {
        private static const WHITE:uint=Ink.WHITE,FROST:uint=Ink.FROST,MUTED:uint=Ink.MUTED;
        private static const GOLD:uint=Ink.GOLD,AQUA:uint=Ink.AQUA,GREEN:uint=Ink.GREEN;
        private static const RED:uint=Ink.RED,BLACK:uint=Ink.BLACK,EDGE:uint=Ink.EDGE;
        private static const DARK:uint=0x0b1b29,BRIGHT:uint=0x284559;
        private static const X:Number=420,Y:Number=362;
        private var ink:Ink,game:Match,guide:PostGuide;
        private var scale:Number;
        private var atlas:String="",labels:Array=[],pins:Array=[];
        private var matrix:Matrix=new Matrix();
        public function TacticalBoard(hud:Ink) {ink=hud;}
        private function px(x:Number):Number {return X+x*scale;}
        private function py(z:Number):Number {return Y+z*scale;}
        private function free(x:Number,y:Number,w:Number):Boolean {
            if (x-w<62 || x+w>778 || y<109 || y>616) return false;
            for each (var t:Array in labels)
                if (Math.abs(t[1]-x)<w+t[3]+5 && Math.abs(t[2]-y)<21) return false;
            for each (var p:Array in pins) {
                if (Math.abs(p[0]-x)<w+17 && Math.abs(p[1]-y)<26) return false;
                if (Math.abs(p[2]-x)<w+10 && Math.abs(p[3]-y)<19) return false;
            }
            for each (var q:Array in game.map.ladders)
                if (Math.abs(px(q[0])-x)<w+5 && Math.abs(py(q[2])-y)<15) return false;
            for each (var a:Object in game.drops)
                if (Math.abs(px(a.p[0])-x)<w+6 && Math.abs(py(a.p[2])-y)<16) return false;
            return true;
        }
        private function positionLabels():void {
            atlas=game.map.id;labels.length=pins.length=0;
            var i:int;
            for (i=0;i<guide.choices.length;i++) {
                var q:Array=guide.spot(i);
                var x:Number=px(q[0]),y:Number=py(q[2]);
                var offset:Number=x>693?-18:18;
                pins.push([x+offset,y-17,x,y]);
            }
            for each (var place:Array in game.map.labels) {
                x=px(place[1]);y=py(place[2]);
                var w:Number=8+String(place[0]).length*6.8;
                for each (var delta:Array in [[0,-21],[0,23],[-w-16,0],[w+18,8],[0,-41],[0,42],[-w,23],[w,23],[0,0]]) {
                    if (!free(x+delta[0],y+delta[1],w)) continue;
                    labels.push([place[0],x+delta[0],y+delta[1],w]);
                    break;
                }
            }
        }
        public function draw(m:Match,bmp:BitmapData,resolution:Number):void {
            game=m;guide=m.guide;
            scale=Math.min(344/m.map.extents[0],238/m.map.extents[1]);
            if (atlas!=m.map.id) positionLabels();
            ink.box(0,0,1280,720,0x030c15,.76);
            ink.shade(30,16,1220,686,0x12293c,0x091520,.99,.98,1.13);
            ink.logo(54,40,.74,GOLD);
            ink.label("战术地图",92,33,25,WHITE,"left",142,1,false,1.5,true);
            ink.label("/   "+m.map.title,226,39,17,FROST);
            ink.label("人类  "+Ink.two(m.humans),555,39,17,AQUA,"right");
            ink.label(Ink.timeCode(m.remaining),616,34,24,WHITE,"center",94,1,false,0,true);
            ink.label(Ink.two(m.mutants)+"  变异",678,39,17,RED);
            ink.label("对局继续计时",1069,41,14,MUTED,"right");
            ink.plate(1092,33,37,32,BRIGHT,1,5);
            ink.label("M",1114,38,17,AQUA,"center");
            ink.label("松开返回",1146,39,16,WHITE);
            ink.box(50,86,740,552,0x081722);
            ink.border(50,86,740,552,EDGE);
            var k:Number=scale/resolution;
            matrix.setTo(k,0,0,k,X-256*k,Y-256*k);
            ink.slice(bmp,matrix,51,87,738,550);
            frame();
            entrances();
            for each (var t:Array in labels) {
                var labelColor:uint=0xc1d5df;
                ink.box(t[1]-t[3],t[2]-9,t[3]*2,18,BLACK,.64);
                ink.label(t[0],t[1],t[2]-8,13,labelColor,"center",t[3]*2-7,.97,true);
            }
            for each (var d:Object in m.drops) if (d.timer<=0 && !m.me.infected)
                crate(px(d.p[0]),py(d.p[2]),d.gold);
            if (guide.active) route(false);
            var i:int=0;
            for each (var p:Array in pins) {
                var current:Boolean=guide.active && guide.selection==i;
                var tone:uint=current?GOLD:WHITE;
                ink.line(p[2],p[3],p[0],p[1],BLACK,4);
                ink.line(p[2],p[3],p[0],p[1],tone,1.4);
                ink.ring(p[2],p[3],6,BLACK,3);
                ink.ring(p[2],p[3],6,tone,1.5);
                if (current) ink.ring(p[2],p[3],13+2*Math.sin(5*m.clock),GOLD,2,.68);
                ink.plate(p[0]-14,p[1]-12,24,24,BLACK,1,4);
                ink.plate(p[0]-12,p[1]-10,20,20,tone,1,4);
                ink.label(++i,p[0],p[1]-10,16,BLACK,"center",18);
            }
            for each (var u:Fighter in m.units) {
                if ((u==m.watched && !m.console.flying) || !u.active || u.vanish>0) continue;
                var x:Number=px(u.body.x),y:Number=py(u.body.z);
                if (u.infected) {
                    enemy(x,y);
                    if (u.alpha) ink.ring(x,y,8,Ink.ORANGE,1.5);
                } else {
                    ink.disk(x,y,5,BLACK);
                    ink.disk(x,y,3.55,AQUA);
                    if (guide.joined && u.postId==DefensePlan.ESCORT) ink.ring(x,y,7,AQUA,1.5);
                }
            }
            if (m.watched.active || m.console.flying) {
                var body:Motor=m.watched.body;
                x=px(m.console.flying ? m.console.x : body.x);
                y=py(m.console.flying ? m.console.z : body.z);
                x=Math.max(64,Math.min(775,x));y=Math.max(100,Math.min(623,y));
                ink.disk(x,y,12,BLACK,.93);
                arrow(x,y,-Math.sin(m.cam.world.yaw),-Math.cos(m.cam.world.yaw),10,GOLD);
            }
            sidebar();
            legend();
        }
        private function frame():void {
            var x:Number,y:Number;
            for (var i:int=0;i<6;i++) {
                x=112+i*123;
                ink.label(String.fromCharCode(65+i),x,94,12,MUTED,"center");
                ink.line(x,108,x,113,EDGE);
            }
            for (i=0;i<5;i++) {
                y=144+i*110;
                ink.label(i+1,64,y-7,12,MUTED,"center");
                ink.line(73,y,80,y,EDGE);
            }
            ink.label("N",765,102,14,WHITE,"center");
            arrow(765,131,0,-1,10,AQUA);
            var step:Number=10*scale;
            x=766-step;
            ink.box(x-4,606,step+8,23,BLACK,.78);
            ink.line(x,624,766,624,FROST);
            ink.line(x,619,x,626,FROST);ink.line(766,619,766,626,FROST);
            ink.label("10 m",x+step/2,607,11,FROST,"center");
        }
        private function entrances():void {
            for each (var q:Array in game.map.ladders) {
                var x:Number=px(q[0]),y:Number=py(q[2]);
                var u:Number=q[3],v:Number=q[5];
                for each (var side:int in [-1,1])
                    ink.line(x+u*5+v*3*side,y+v*5-u*3*side,
                        x-u*5+v*3*side,y-v*5-u*3*side,0x99c3d9,1.5,.9);
                for (var i:int=-3;i<=3;i+=3)
                    ink.line(x+u*i+v*3,y+v*i-u*3,x+u*i-v*3,y+v*i+u*3,0x99c3d9,1,.93);
            }
        }
        private function sidebar():void {
            ink.box(808,86,420,552,DARK,.91);
            ink.border(808,86,420,552,EDGE);
            ink.label(game.me.infected ? "进攻目标" : "防守据点",830,103,20,WHITE);
            ink.label(guide.open?"按 1 至 4 标记":"位置参考",1206,108,14,MUTED,"right");
            for (var i:int=0;i<guide.choices.length;i++) {
                var info:Array=guide.choices[i];
                var q:Array=guide.spot(i);
                var y:int=144+i*79;
                var active:Boolean=guide.active && i==guide.selection;
                var tint:uint=active?GOLD:WHITE;
                ink.shade(826,y,384,72,active?0x514027:0x19344a,active?0x2c2a22:0x11283b,1,.91);
                if (active) {
                    ink.border(826,y,384,72,0xf4b453,.8);
                    ink.box(826,y,4,72,GOLD);
                }
                ink.plate(842,y+20,30,30,active?GOLD:BRIGHT,1,5);
                ink.label(i+1,860,y+23,19,active ? BLACK : WHITE,"center",24,1,false,0,true);
                ink.label(info[1],889,y+10,19,tint);
                ink.label(info[2],889,y+40,14,active?WHITE:FROST,"left",308);
                ink.label(q[1].toFixed(1)+" m",1191,y+13,14,active?GOLD:MUTED,"right");
            }
            var inkColor:uint=guide.active?GOLD:AQUA;
            ink.box(828,468,380,1,EDGE);
            if (guide.active) {
                ink.label(guide.name+"    /    "+guide.action,830,482,17,inkColor,"left",255);
                if (!guide.arrived) ink.label((guide.planned?"约 ":"直线 ")+Math.ceil(guide.distance)+" m",1204,482,17,FROST,"right");
            } else {
                ink.label(guide.open ? "选点后显示行进路线" : "当前只能查看地图",830,483,16,FROST);
            }
            var enabled:Boolean=guide.active && guide.canCall;
            ink.plate(830,522,31,27,enabled ? AQUA:BRIGHT,1,4);
            ink.label("G",848,526,15,enabled?BLACK:MUTED,"center");
            ink.label(guide.callText,876,525,16,enabled ? AQUA:MUTED,"left",330);
            ink.plate(830,562,31,27,guide.active ? WHITE:BRIGHT,1,4);
            ink.label("X",848,566,15,guide.active?BLACK:MUTED,"center");
            ink.label("清除标记和集合指令",876,565,16,guide.active ? WHITE:MUTED);
            ink.label(guide.joined ? "队友自行赶路，交火时优先自保" :
                "数字为守点编号，右侧标注平台高度",831,605,13,MUTED);
        }
        private function legend():void {
            var y:int=665;
            arrow(68,y,0,-1,8,GOLD);ink.label("当前视角",84,y-10,15,FROST);
            ink.disk(203,y,4,AQUA);ink.label("人类",217,y-10,15,FROST);
            enemy(291,y);ink.label("变异体",306,y-10,15,FROST);
            ink.ring(397,y,7,Ink.ORANGE,1.5);enemy(397,y);
            ink.label("母体",413,y-10,15,FROST);
            if (!game.me.infected) {
                crate(488,y,false);ink.label("弹药包",504,y-10,15,FROST);
                crate(596,y,true);ink.label("黄金补给",612,y-10,15,FROST);
            }
            ink.line(836,y,869,y,GOLD,2.6);
            ink.label("行进路线",882,y-10,15,FROST);
            ink.ring(985,y,6,AQUA,1.5);ink.disk(985,y,3,AQUA);
            ink.label("支援队友",1002,y-10,15,FROST);
            ink.label("F2   小队设置",1220,y-10,15,MUTED,"right");
        }
        private function arrow(x:Number,y:Number,u:Number,v:Number,size:Number,tone:uint):void {
            var a:Number=size*u,b:Number=size*v;
            ink.poly([x+a,y+b,x-.77*a+.71*b,y-.77*b-.71*a,x-.38*a,y-.38*b,
                x-.77*a-.71*b,y-.77*b+.71*a],tone);
        }
        private function crate(x:Number,y:Number,gold:Boolean):void {
            ink.box(x-6,y-5,12,10,BLACK);
            ink.box(x-5,y-4,10,8,gold?GOLD:GREEN);
            ink.box(x-3,y-1,6,2,DARK);ink.box(x-1,y-3,2,6,DARK);
        }
        private function enemy(x:Number,y:Number):void {
            ink.poly([x-7,y,x,y-7,x+7,y,x,y+7],BLACK);
            ink.poly([x-5,y,x,y-5,x+5,y,x,y+5],RED);
        }
        private function route(mini:Boolean):void {
            if (!guide.active) return;
            var p:Motor=game.me.body;
            var x:Number=mini?110:px(p.x),y:Number=mini?107:py(p.z);
            var target:Array=guide.spot(guide.selection);
            if (guide.planned && !guide.arrived) {
                for (var i:int=guide.first;i<=guide.path.length;i++) {
                    var done:Boolean=i==guide.path.length;
                    var b:NavSpot=done?null:guide.path[i];
                    var wx:Number=done?target[0]:b.x,wz:Number=done?target[2]:b.z;
                    var xx:Number=mini ? matrix.a*wx+matrix.c*wz+matrix.tx : px(wx);
                    var yy:Number=mini ? matrix.b*wx+matrix.d*wz+matrix.ty : py(wz);
                    var dx:Number=xx-x,dy:Number=yy-y;
                    var dist:Number=Math.sqrt(dx*dx+dy*dy);
                    var leave:Boolean=false;
                    if (mini && (xx-110)*(xx-110)+(yy-107)*(yy-107)>70*70) {
                        // The preceding point is inside the disc. Compute
                        // the exit rather than drawing across the outer rim.
                        var a:Number=x-110,c:Number=y-107;
                        var dot:Number=a*dx+c*dy;
                        var t:Number=(Math.sqrt(dot*dot+(4900-a*a-c*c)*dist*dist)-dot)/(dist*dist);
                        xx=x+dx*t;yy=y+dy*t;leave=true;
                    }
                    if (dist>.3) {
                        ink.line(x,y,xx,yy,BLACK,mini?3.6:5.8,.82);
                        ink.line(x,y,xx,yy,GOLD,mini?1.8:2.8,.98);
                        if (!mini && dist>27)
                            arrow((x+xx)/2,(y+yy)/2,dx/dist,dy/dist,5.6,GOLD);
                        if (!done && !leave) ink.disk(xx,yy,mini?1.2:1.96,GOLD);
                    }
                    if (leave) {arrow(xx,yy,dx/dist,dy/dist,4.5,GOLD);return;}
                    x=xx;y=yy;
                }
            }
            if (mini && !guide.arrived && guide.planned) {
                ink.ring(x,y,5.5,GOLD,1.5);
                ink.disk(x,y,2,GOLD);
            }
        }
        public function mini(m:Match,tr:Matrix,r:Number):void {
            guide=m.guide;game=m;
            if (!guide.active || m.watched!=m.me) return;
            matrix.setTo(tr.a*r,tr.b*r,tr.c*r,tr.d*r,tr.a*256+tr.c*256+tr.tx,tr.b*256+tr.d*256+tr.ty);
            route(true);
        }
        public function bearing(m:Match,l:Lens):void {
            guide=m.guide;game=m;
            if (!guide.active || m.watched!=m.me) {
                if (guide.open && !m.started && m.elapsed<11 && !m.console.enabled) {
                    var opacity:Number=Math.min(1,11-m.elapsed);
                    ink.plate(30,207,151,24,BLACK,.79*opacity,6);
                    ink.label("按住 M   ·   选择守点",109,210,14,AQUA,"center",140,opacity);
                }
                return;
            }
            var y:int=m.console.enabled ? 241 : 212;
            var p:Motor=m.me.body;
            var x:Number=guide.nextX-p.x,z:Number=guide.nextZ-p.z;
            var d:Number=Math.max(.03,Math.sqrt(x*x+z*z));
            var u:Number=(Math.cos(l.yaw)*x-Math.sin(l.yaw)*z)/d;
            var v:Number=(Math.sin(l.yaw)*x+Math.cos(l.yaw)*z)/d;
            var tone:uint=guide.arrived?GREEN:GOLD;
            ink.plate(25,y,165,49,BLACK,.88,7);
            ink.disk(51,y+24,15,DARK);ink.ring(51,y+24,14,tone,1.4,.91);
            if (guide.arrived) {
                ink.line(44,y+24,49,y+29,GREEN,2.4);
                ink.line(49,y+29,58,y+18,GREEN,2.4);
            } else arrow(51,y+24,u,v,10,tone);
            ink.label(guide.name,76,y+5,15,WHITE,"left",73);
            ink.label((guide.arrived?"":Math.ceil(guide.distance)+"m"),178,y+6,14,tone,"right",35);
            ink.label(guide.action,76,y+25,14,tone,"left",99);
            if (guide.joined) {
                ink.plate(27,y+50,158,23,BLACK,.83,5);
                var text:String="";
                for each (var f:Fighter in m.units)
                    if (f.postId==DefensePlan.ESCORT && !f.infected && f.active && !f.hero)
                        text+=(text?"  ":"")+f.name;
                ink.label(text?"支援   "+text:"暂无队友",40,y+53,13,AQUA,"left",136);
            }
        }
    }
}

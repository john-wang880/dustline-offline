package dust {
    import flash.display.*;
    import flash.geom.*;

    public final class BattleHUD extends Ink {
        private var m:Match,a:Arsenal,me:Fighter,l:Lens;
        private var mapID:String="",plan:BitmapData,radarScale:Number=4;
        private var plateFX:WeaponFX,stamp:Bitmap,board:TacticalBoard;
        private const TINT:Array=[GOLD,GOLD,0x8fe9ff,0xffc24a,0xff624b,0xd282ff,0xa982ff,0x68efae,0x999cff,0xff5e81,0xffad35];
        public function BattleHUD(c:Controls) {
            super(c);board=new TacticalBoard(this);
            stamp=new Bitmap(Art.seal,"auto",true);
            stamp.visible=false;addChild(stamp);plateFX=new WeaponFX(this);
        }
        public function draw(game:Match,h:Hands):void {
            begin();
            m=game;me=m.me;a=m.arms;l=m.cam.world;stamp.visible=false;
            if (m.map.id!=mapID) buildRadar();
            if (mouse.held[9] || (m.over>0 && m.over<=5)) {score();end();return;}
            if (m.over>5) {
                plateFX.draw(m,h);
                if (m.impact>0) aim();
                feed();awards();resultBanner();end();return;
            }
            if (mouse.held[77]) {
                if (m.guide.available) board.draw(m,plan,radarScale);else mapScreen();
                end();return;
            }
            if (m.console.flying) {
                timer();feed();freeCamera();end();return;
            }
            if (m.console.enabled) {
                var tools:String="F3"+(m.console.god?"    无敌":"")+(m.console.ammo?"    无限弹药":"");
                plate(26,207,166,25,BLACK,.82,5);
                label(tools,109,211,13,GOLD,"center",150);
            }
            plateFX.draw(m,h);
            if (a.scoped && a.zoom>.83 && me.active) scope();
            else if (me.active) {
                aim();
                if (a.code=="A053" || a.code=="B016") beamSight(h);
            }
            var tagY:Number=motherTag();
            radar();board.bearing(m,l);
            timer();
            feed();
            vitals();
            ammo();
            attack();
            if (me.active) {
                awards();
                if (m.parkour) jumps();
                if (m.practice) duel();
            } else watch();
            if (m.cueTime>0 && me.active) {
                var v:Number=Math.min(1,m.cueTime*5);
                shade(392,576,243,25,BLACK,BLACK,0,.67*v);
                shade(635,576,253,25,BLACK,BLACK,.67*v,0);
                label(m.cue,640,579,15,GOLD,"center",460,v,true);
            }
            if (m.toast>0 && me.active && m.blade<=0 && (tagY<100 || tagY>188)) {
                v=Math.min(1,m.toast*3);
                var d:Number=Math.min(1,m.toast*5);
                shade(375,110,265,72,BLACK,BLACK,0,.53*v);
                shade(640,110,265,72,BLACK,BLACK,.53*v,0);
                label(m.message,640,113,26,GOLD,"center",447,d,true,1.2,true);
                label(m.tagline,640,151,15,WHITE,"center",443,v,true);
            }
            end();
        }
        // The one mother is identified above her actual head. Check the eye
        // ray against cover, so the marker cannot reveal a hidden opponent.
        private function motherTag():Number {
            if (!m.started || m.parkour || m.practice) return -1;
            for each (var f:Fighter in m.units) {
                if (!f.active || !f.alpha || f==m.watched || f.vanish>0) continue;
                var b:Motor=f.body;
                var crown:Number=b.y+b.height+(f.ascended?.51:.40);
                if (!l.screen(b.x,crown,b.z) || l.z<.5 || l.x<53 || l.x>1227 || l.y>702) return -1;
                var x:Number=l.x, y:Number=Math.max(98,l.y-31);
                if (a.scoped && a.zoom>.83 && (x-640)*(x-640)+(y-360)*(y-360)>265*265) return -1;
                var dx:Number=b.x-l.eye.x,dy:Number=b.eyeY+.11-l.eye.y,dz:Number=b.z-l.eye.z;
                var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (m.world.raycast(l.eye.x,l.eye.y,l.eye.z,dx,dy,dz,d)<d-.07) return -1;
                var shield:Boolean=f.guarded;
                var tint:uint=shield ? GOLD : 0xff705b;
                var half:int=f.ascended ? 70 : 56;
                var edge:Number=x-half;
                plate(edge,y,2*half,23,0x160f12,.88,5);
                plate(edge+2,y+2,half-5,19,shield?0x946b29:0xac3026,.98,4);
                label(f.ascended?"终极母体":"母体",edge+half*.5,y+3,13,WHITE,"center",half-6,1,false,0,true);
                label(f.name,x+half*.5-1,y+3,13,WHITE,"center",half-4,1,true);
                line(edge,y+23,x+half-5,y+23,tint,1.4);
                poly([x-5,y+24,x+5,y+24,x,y+29],tint);
                if (shield) {
                    box(edge+4,y-4,half*2-8,3,BLACK,.80);
                    box(edge+4,y-4,(half*2-8)*f.skill/f.wardLength,3,GOLD);
                }
                return x>362 && x<918 ? y : -1;
            }
            return -1;
        }
        private function resultBanner():void {
            var tone:uint=m.victoryHuman ? AQUA : RED;
            var rise:Number=CameraRig.smooth(0,.22,Math.min(3.16-m.blade,2.17-m.combo)+.01);
            var y:Number=64-9*(1-rise);
            shade(395,y,245,69,BLACK,BLACK,0,.77*rise);
            shade(640,y,245,69,BLACK,BLACK,.77*rise,0);
            line(556,y,724,y,tone,2,rise);
            label(m.victoryHuman?"人类胜利":"变异体胜利",640,y+3,28,WHITE,"center",300,rise,false,3,true);
            label(m.victoryHuman?"HUMANS WIN":"MUTANTS WIN",640,y+41,16,tone,"center",300,rise,false,2,true);
        }
        private function buildRadar():void {
            if (plan) plan.dispose();
            mapID=m.map.id;
            radarScale=244/Math.max(m.map.extents[0],m.map.extents[1]);
            var s:Shape=new Shape(),p:Graphics=s.graphics;
            var w:Number=m.map.extents[0]*radarScale,h:Number=m.map.extents[1]*radarScale;
            p.beginFill(0x152a39);p.drawRect(256-w,256-h,2*w,2*h);p.endFill();
            for (var k:int=-10;k<=10;k++) {
                p.lineStyle(1,0x86c7dd,.10);
                p.moveTo(256+k*24,256-h);p.lineTo(256+k*24,256+h);
                p.moveTo(256-w,256+k*24);p.lineTo(256+w,256+k*24);
            }
            for each (var q:Array in m.map.boxes) {
                var top:Number=q[1]+.5*q[4];
                if (top<=.09 || q[3]*q[5]<.17) continue;
                p.lineStyle(1,top>2 ? 0x8095a0 : 0x5c7d8a,.87);
                p.beginFill(top>5?0x435c70:top>2?0x375168:0x2b4453);
                p.drawRect(256+(q[0]-q[3]*.5)*radarScale,256+(q[2]-q[5]*.5)*radarScale,
                    q[3]*radarScale,q[5]*radarScale);p.endFill();
            }
            plan=new BitmapData(512,512,false,0x081722);plan.draw(s);
        }
        private function radar():void {
            var x:Number=110,y:Number=107,r:Number=79;
            var p:Motor=m.watched.body;
            var racing:Boolean=m.parkour && m.coach && m.coach.mode==2 &&
                m.coach.timed && !m.console.flying;
            var factor:Number=racing ? 7.26 : 3.55;
            disk(x,y,r+4,BLACK,.61);
            var transform:Matrix=new Matrix();
            transform.translate(-256-p.x*radarScale,-256-p.z*radarScale);
            transform.scale(factor/radarScale,factor/radarScale);
            transform.rotate(l.yaw);transform.translate(x,y);
            g.beginBitmapFill(plan,transform,false,true);g.drawCircle(x,y,r);g.endFill();
            poly([x,y,x-41,y-64,x,y-78,x+41,y-64],0x99ebf9,.13);
            ring(x,y,39,0xb0e4ec,1,.19);ring(x,y,r,0xb7d2dc,1.3,.83);
            for (var i:int=0;i<36;i++) {
                var t:Number=i*Math.PI/18;
                var co:Number=Math.cos(t),si:Number=Math.sin(t);
                line(x+co*(i%9?76:70),y+si*(i%9?76:70),x+co*79,y+si*79,WHITE,i%9?1:2,i%9?.38:.86);
            }
            var nearest:String="",distance:Number=1e9;
            for each (var marker:Array in m.map.labels) {
                var d:Number=(marker[1]-p.x)*(marker[1]-p.x)+(marker[2]-p.z)*(marker[2]-p.z);
                if (d<distance) {distance=d;nearest=marker[0];}
            }
            board.mini(m,transform,radarScale);
            var pt:Point;
            for each (var drop:Object in m.drops) if (drop.timer<=0 && !me.infected) {
                pt=transform.transformPoint(new Point(256+drop.p[0]*radarScale,256+drop.p[2]*radarScale));
                if ((pt.x-x)*(pt.x-x)+(pt.y-y)*(pt.y-y)<4900) {
                    box(pt.x-2,pt.y-2,4,4,drop.gold?GOLD:GREEN,.94);
                }
            }
            for each (var f:Fighter in m.units) if (f!=m.watched && f.active && f.vanish<=0) {
                pt=transform.transformPoint(new Point(256+f.body.x*radarScale,256+f.body.z*radarScale));
                var dx:Number=pt.x-x,dy:Number=pt.y-y;
                var dist:Number=Math.sqrt(dx*dx+dy*dy);
                var col:uint=f.infected?RED:AQUA;
                if (dist>71) {
                    dx/=dist;dy/=dist;
                    poly([x+dx*76,y+dy*76,x+dx*69-dy*3,y+dy*69+dx*3,
                          x+dx*69+dy*3,y+dy*69-dx*3],col,.93);
                } else if (f.infected) {
                    poly([pt.x,pt.y-5,pt.x+4,pt.y,pt.x,pt.y+5,pt.x-4,pt.y],RED);
                    if (f.alpha) ring(pt.x,pt.y,6,ORANGE);
                } else {
                    disk(pt.x,pt.y,4,BLACK);disk(pt.x,pt.y,3,AQUA);
                    if (m.guide.joined && f.postId==DefensePlan.ESCORT) ring(pt.x,pt.y,6,AQUA,1.45);
                }
            }
            if (racing) {
                coursePath(transform,m.coach.previous,AQUA,x,y,true);
                coursePath(transform,m.coach.points,GOLD,x,y,false);
            }
            poly([x,y-11,x+8,y+8,x,y+4,x-8,y+8],BLACK);
            poly([x,y-9,x+6,y+6,x,y+3,x-6,y+6],GOLD);
            // The bearing stays inside the rim, clear of the place name
            // even when the spectator is looking exactly south.
            var nx:Number=x+Math.sin(l.yaw)*62,ny:Number=y-Math.cos(l.yaw)*62;
            disk(nx,ny,8,BLACK,.87);
            label("N",nx,ny-7,11,GOLD,"center",16);
            plate(43,177,134,24,BLACK,.91,6);
            plate(50,180,24,18,PANEL,.98,4);
            line(78,182,78,196,0x506374);
            label("M",62,181,12,AQUA,"center",17);
            label(nearest || m.map.title,124,180,14,WHITE,"center",86);
        }
        // Keep the reference run on the overhead view, off the sights.
        // The small moving ring and the plot share a single clock.
        private function coursePath(t:Matrix,v:Vector.<Number>,color:uint,
                                    x:Number,y:Number,ghost:Boolean):void {
            if (v.length<6) return;
            var last:Boolean=false,px:Number=0,py:Number=0;
            var index:int=3*Math.min(v.length/3-1,int(m.runTime*JumpGuide.HZ+.5));
            for (var i:int=0;i<v.length;i+=3) {
                var u:Number=256+v[i]*radarScale,w:Number=256+v[i+2]*radarScale;
                var a:Number=t.a*u+t.c*w+t.tx,b:Number=t.b*u+t.d*w+t.ty;
                var inside:Boolean=(a-x)*(a-x)+(b-y)*(b-y)<69*69;
                if (inside && last) line(px,py,a,b,color,ghost?3.4:1.8,ghost?.82:.98);
                if (inside && ghost && i==index) {
                    ring(a,b,6,BLACK,3);
                    ring(a,b,6,AQUA,1.8);
                }
                px=a;py=b;last=inside;
            }
        }
        private function timer():void {
            if (m.parkour && m.coach && !m.console.flying) {jumpClock();return;}
            var left:int=m.humans,right:int=m.mutants;
            var mutating:Boolean=!m.started && !m.parkour && !m.practice;
            poly([447,0,833,0,813,43,727,43,710,58,570,58,553,43,467,43],BLACK,.83);
            poly([451,0,574,0,554,39,469,39],0x20688a,.65);
            poly([706,0,829,0,811,39,726,39],0x99342a,.72);
            line(469,40,555,40,AQUA,2);line(725,40,811,40,RED,2);
            line(571,56,709,56,GOLD,1.6);
            label("人类",477,12,13,0xb1efff);
            label(two(left),531,4,25,WHITE,"center",46,1,false,0,true);
            label(two(right),748,4,25,WHITE,"center",46,1,false,0,true);
            label("变异",773,12,13,0xffc1b0);
            label(m.parkour||m.practice?two(int(m.elapsed/60)%100)+":"+two(int(m.elapsed)%60):timeCode(m.remaining),
                640,3,29,!m.parkour && m.remaining<20?RED:WHITE,"center",115,1,false,1,true);
            label(m.parkour?"跳箱训练":m.practice?"近战对练":"回合   "+two(m.roundNo)+"  /  "+two(m.cfg.rounds),640,36,12,GOLD,"center",146);
            if (!m.practice && !m.parkour && m.started) {
                if (m.cures>0) {
                    plate(459,46,103,23,BLACK,.78,4);
                    label("解药回人  "+two(m.cures),511,49,13,AQUA,"center",99);
                }
                if (m.eliminated>0) {
                    plate(718,46,103,23,BLACK,.78,4);
                    label("刀杀出局  "+two(m.eliminated),769,49,13,GOLD,"center",99);
                }
            }
            if (mutating || m.finale) {
                var n:int=Math.ceil(15-m.elapsed);
                plate(552,65,169,24,BLACK,.73);
                label(mutating?"母体变身     "+two(n)+" s":"终局    /    英雄时刻",640,68,14,mutating && n>5?GOLD:RED,"center",150);
            }
        }
        private function feed():void {
            var y:Number=26;
            if (me.chain>0) {
                var accent:uint=TINT[Math.min(10,me.chain)];
                shade(1091,y,164,27,NAVY,BLACK,0,.8);
                miniMedal(1110,y+14,me.chain,1);
                label("本回合连杀",1239,y+4,14,accent,"right");
                box(1253,y,3,27,accent);
                y+=32;
            }
            for each (var entry:Object in m.events) {
                var fade:Number=Math.min(1,(4.8-(m.clock-entry.time))*3);
                var tone:uint=entry.infection?RED:entry.cut?GOLD:AQUA;
                shade(931,y,205,27,NAVY,BLACK,0,.77*fade);
                box(1136,y,119,27,BLACK,.77*fade);box(1253,y,3,27,tone,fade);
                label(entry.actor,1030,y+4,15,entry.me?GOLD:entry.infection?RED:AQUA,"right",66,fade,true);
                label((entry.head?"★ ":"")+entry.weapon,1107,y+5,13,tone,"center",123,fade);
                label(entry.target,1182,y+4,15,entry.player?GOLD:WHITE,"left",66,fade);
                if (entry.chain>=2) {
                    miniMedal(947,y+14,entry.chain,fade);
                }
                y+=31;
            }
        }
        private function miniMedal(x:Number,y:Number,n:int,alpha:Number):void {
            var col:uint=TINT[Math.min(10,n)];
            poly([x-19,y-9,x,y-12,x+19,y-9,x+12,y+8,x,y+13,x-12,y+8],col,alpha);
            poly([x-13,y-7,x,y-9,x+13,y-7,x+9,y+6,x,y+9,x-9,y+6],BLACK,.9*alpha);
            label("×"+n,x,y-8,13,col,"center",23,alpha);
        }
        private function freeCamera():void {
            var c:LocalConsole=m.console;
            var status:String=!me.active ? "已倒下" : (me.infected?"变异体":"人类")+"    "+me.hp+" HP";
            plate(24,23,279,68,BLACK,.85,9);
            label("自由镜头   /   "+c.speed+" m/s",47,33,18,AQUA);
            label(status+(c.god?"    无敌":"    仍可受击"),47,59,14,c.god?GOLD:WHITE,"left",240);
            plate(199,648,882,42,BLACK,.82,10);
            label("WASD 移动    空格上升    Ctrl 下降    滚轮调速    R 回到身后    V 俯瞰    F3 控制台",
                  640,657,17,WHITE,"center",822);
        }
        private function vitals():void {
            var f:Fighter=m.watched;
            var col:uint=f.infected?RED:f.hero?GOLD:AQUA;
            var hp:Number=Math.max(0,f.hp);
            poly([20,617,280,617,301,648,278,696,20,696],BLACK,.79);
            box(20,617,4,79,col);box(24,617,241,1,0x88a8ba,.54);
            var name:String=f.infected?f.alpha?f.ascended?"终极母体":"变异母体":"变异体":f.hero?"人类英雄":"人类守卫";
            label(name,38,625,14,col);
            if (f==me && !f.infected && !f.hero) {
                label("防抓血清   ×"+m.serum,259,625,13,m.serum?GREEN:MUTED,"right",112);
            } else if (f.guarded) label("减伤 50%",255,625,13,AQUA,"right");
            else if (f.protect>0) label("保护中",255,625,13,WHITE,"right");
            box(40,657,18,6,col);box(46,651,6,18,col);
            label(int(Math.ceil(hp)),69,641,29,hp<f.maxHP*.25?RED:WHITE,"left",111,1,false,0,true);
            label("/  "+int(f.maxHP),259,653,15,FROST,"right",98);
            box(38,680,225,6,EDGE);
            box(38,680,225*hp/f.maxHP,6,hp<=f.maxHP*.25?RED:col);
            for (var i:int=1;i<10;i++) box(38+22.5*i,680,1,6,BLACK,.52);
            if (f==me && f.active) {
                if (a.isGun && a.item.ability) {
                    var stored:Boolean=a.code=="A097" && a.powers.awoken;
                    var dragon:Number=a.code=="A113" ? a.powers.dragon : 0;
                    var active:Boolean=stored || dragon>0;
                    var ready:Boolean=a.charge>=1;
                    var hue:uint=active || ready ? GOLD : col;
                    var text:String=stored?"觉醒已装填":dragon>0?"龙威生效":a.item.ability;
                    var value:String=stored?"1 发":dragon>0?dragon.toFixed(1)+"s":ready?"就绪":int(a.charge*100)+"%";
                    plate(20,581,184,29,BLACK,.79,6);
                    box(34,585,22,20,active || ready ? GOLD : EDGE);
                    label("F",45,587,14,active || ready?BLACK:FROST,"center");
                    label(text,64,586,14,WHITE,"left",86);
                    label(value,192,586,14,hue,"right",42);
                    box(26,608,173,2,EDGE);
                    box(26,608,173*(stored?1:dragon>0?dragon/8:a.charge),2,hue);
                    return;
                }
                var skill:String=me.infected ? me.alpha?"母体护盾":Settings.STRAINS[m.cfg.strain] :
                    me.hero?"切换刀剑":a.item.ability || (a.haste>0?"无限弹药":"战斗强化");
                plate(20,581,148,29,BLACK,.75,6);
                box(34,585,22,20,me.cool>0?EDGE:col);
                label(me.hero?"V":"F",45,587,14,BLACK,"center");
                label(skill,65,586,14,WHITE,"left",75);
                if (me.infected && me.skill>0) {
                    label((Math.ceil(me.skill*10)/10).toFixed(1),154,586,14,AQUA,"right",32);
                    box(26,608,137*me.skill/(me.alpha?me.wardLength:3),2,AQUA);
                } else if (a.haste>0) {
                    label((Math.ceil(a.haste*10)/10).toFixed(1),154,586,14,GOLD,"right",32);
                    box(26,608,137*a.haste/5.5,2,GOLD);
                } else {
                    if (me.cool>0) label(Math.ceil(me.cool),154,586,14,GOLD,"right",25);
                    if (me.skill>0 || a.haste>0) box(26,608,137,2,col);
                }
            }
        }
        private function ammo():void {
            if (!me.active) return;
            var col:uint=me.infected?RED:a.item.gold?GOLD:a.item.hero?ORANGE:AQUA;
            var low:Boolean=!a.infinite && !a.bonusRound && a.isGun && a.mag[a.slot]<=a.maxima[a.slot]*.22;
            var load:Boolean=a.action=="reload" || a.loadPaused;
            poly([984,618,1259,618,1259,696,985,696,966,678],BLACK,.8);
            box(1255,618,4,78,col);box(992,618,263,1,0x9fb8c8,.45);
            if (!me.infected && !me.hero) {
                plate(1028,581,224,29,BLACK,.75,7);
                label("B    背包 "+two(m.cfg.bag+1),1048,586,14,FROST);
                label("投掷   ×"+(a.thrown?0:1),1244,586,14,a.thrown?MUTED:GOLD,"right");
                if (a.powers.ash>0 && WeaponSkills.moonItem(a.code)) {
                    plate(1087,548,166,27,BLACK,.77,6);
                    label("灰烬  +12%     "+a.powers.ash.toFixed(1)+"s",1237,552,14,0xe5b5ff,"right",146);
                }
                image(Art.icon(a.code),984,633,a.pair?88:116,56);
            } else {
                for (var j:int=0;j<3;j++) {
                    var x:Number=998+j*16;
                    poly([x,680,x+19,636,x+29,636,x+14,668],col,.87);
                }
            }
            label(a.keyName,1238,624,16,col,"right",171);
            if (a.pair && a.isGun) {
                var half:Number=Math.ceil(a.maxima[a.slot]/2);
                for (var hand:int=0;hand<2;hand++) {
                    var n:int=hand ? a.pair.right : a.pair.left;
                    var edge:int=1077+51*hand;
                    label(hand?"右":"左",edge,647,12,FROST);
                    label(a.infinite?"∞":n,edge+45,646,23,a.infinite?GOLD:n?WHITE:RED,"right",33,1,false,0,true);
                    box(edge,680,44,4,EDGE);
                    box(edge,680,44*(load?a.loadProgress:a.infinite?1:n/half),4,load?GOLD:n?col:RED);
                }
                label("/",1185,649,22,MUTED,"right");
                label(a.reserve[a.slot],1238,652,17,FROST,"right",50);
                label(load?"换弹中":"左右键独立",1086,623,12,load?GOLD:FROST,"right",96);
            } else if (a.isGun || a.beam) {
                var current:int=a.beam ? int(a.cell) : a.mag[a.slot];
                var full:int=a.beam ? TwinPulse.CAPACITY : a.reserve[a.slot];
                label(a.infinite?"∞":String(current),1166,641,35,a.infinite?GOLD:low?RED:WHITE,"right",81,1,false,0,true);
                label("/",1180,650,23,MUTED,"right");
                label(full,1238,653,18,FROST,"right",56,1,false,0,true);
                var w:Number=load?a.loadProgress:a.beam?a.cell/TwinPulse.CAPACITY:current/a.maxima[a.slot];
                box(1091,684,146,4,EDGE);
                box(1091,684,146*w,4,load?GOLD:low?RED:col);
                if (load) label(a.loadPaused ? "换弹暂停" : "换弹中",1086,623,13,GOLD,"right");
                else if (a.beam) label("3  切回利爪",1086,623,12,FROST,"right",96);
                else if (a.jam>0) label("卡壳   "+a.jam.toFixed(1)+"s",1086,623,12,RED,"right",96);
                else if (a.cycleLeft>.000001) label("复位   "+a.cycleLeft.toFixed(1)+"s",1086,623,12,GOLD,"right",96);
                else if (a.bonusRound) label(a.code=="A097"?"觉醒  ×1":"暴怒弹  ×"+int(a.charge),1086,623,12,GOLD,"right",96);
                else if (a.mounted && !a.repeatableMount) label("右键 · "+a.item.action,1086,623,12,FROST,"right",102);
                else if (a.repeatableMount) label(a.repeatHeld?"连续"+a.item.action:"长按右键 · "+a.item.action,1086,623,12,a.repeatHeld?GOLD:FROST,"right",100);
                else if (a.tensing) label(a.heat>=.9999?"满蓄力":("蓄力  "+Math.round(a.heat*100)+"%"),1086,623,12,a.selector?AQUA:GOLD,"right",96);
                else if (!a.beam && a.item.alt) label(a.secondaryState,1086,623,12,a.cocked||a.braced||a.selector||a.heat>=.99?GOLD:FROST,"right",96);
                if (low && !load && a.reserve[a.slot]>0 && !m.parkour) label("R   换弹",640,424,16,RED,"center",154,1,true);
            } else if (a.knife && (a.code=="C032" || a.code=="C035" || BladeDrive.canDeflect(a.code))) {
                bladeMeter();
            } else {
                var action:String=a.cutting ? a.heavy?"重击":"轻击" :
                    me.infected||a.knife ? "左键轻击     右键重击" :
                    a.action=="pull" ? a.grenadeMode==2?"近抛    松开投掷":"远投    松开投掷" :
                    a.action=="throw"?"投掷中":"左键远投    右键近抛";
                label(action,1238,653,15,WHITE,"right",159);
                box(1091,682,146,4,EDGE);
                box(1091,682,146*(a.action?a.u:1),4,col);
            }
        }
        private function bladeMeter():void {
            var drive:BladeDrive=a.bladeDrive;
            var title:String,value:String,gauge:Number,accent:uint;
            if (a.code=="C032") {
                var spec:Object=a.s.saw;
                gauge=a.battery/spec.duration;
                var low:Boolean=gauge+.000001<spec.restart;
                title=drive.active ? a.heat<.9999 ? "锯齿预热" : "持续锯击" :
                    low ? "充电中" : drive.blocked?"松开左键":"按住左键";
                value=drive.active && a.heat<.9999 ? (spec.warm-drive.spin).toFixed(1)+"s" :
                    low ? ((spec.restart-gauge)*spec.recovery).toFixed(1)+"s" :
                    (m.console.ammo?"∞":a.battery.toFixed(1)+"s");
                accent=low?RED:drive.active?GOLD:AQUA;
                if (drive.active && a.heat<.9999) gauge=a.heat;
                label("右键重击",1077,623,12,FROST,"right",90);
            } else if (a.code=="C035") {
                title=drive.whirl>=1?"右键烈风":"烈风";
                gauge=drive.whirl;value=gauge>=1?"就绪":int(gauge*100)+"%";
                accent=gauge>=1?GOLD:0xff7991;
                label(drive.joined?"R   拆分双镰":"R   组合长镰",1078,623,12,GOLD,"right",93);
            } else {
                var delay:Number=drive.parryUntil-m.clock;
                var ready:Boolean=!a.action && !(a.locks[a.code]>m.clock+.000001);
                title=drive.counter?"反击强化":delay>0?"迎击中":ready?"右键迎击":"收招";
                value=drive.counter?"×2.5":delay>0?delay.toFixed(2)+"s":ready?"一闪":Math.max(0,a.duration-a.age).toFixed(1)+"s";
                gauge=drive.counter||ready?1:delay>0?delay/BladeDrive.WARD:a.u;
                accent=drive.counter?GOLD:delay>0||ready?AQUA:MUTED;
            }
            label(title,1098,652,15,WHITE,"left",80);
            label(value,1238,650,17,accent,"right",57);
            box(1098,681,140,4,EDGE);
            box(1098,681,140*Math.max(0,Math.min(1,gauge)),4,accent);
        }
        private function attack():void {
            if (!me.active) return;
            var title:String,value:String;
            var fill:Number=1,accent:uint=GOLD;
            if (me.infected) {
                accent=RED;
                if (m.injection>0) {title="正在注射";value=m.injection.toFixed(1)+" s";fill=1-m.injection/2;}
                else if (m.dose>0) {title="E   注射解药";fill=m.dose/15;value=Math.ceil(m.dose)+" s";accent=GREEN;}
                else if (me.ascended && me.alpha) {
                    var ray:TwinPulse=me.pulse;
                    accent=AQUA;
                    if (!a.beam) {title="2   双束射线";value=ray.cells+" 发";fill=ray.cells/TwinPulse.CAPACITY;}
                    else if (ray.charge>0) {title="射线蓄力";fill=ray.progress;value=Math.round(100*fill)+"%";}
                    else if (ray.cool>.10) {title="射线冷却";fill=1-ray.cool/1.2;value=ray.cool.toFixed(1)+" s";}
                    else if (ray.cells==0) {title="能量恢复中";value="0 发";fill=0;}
                    else {title="长按左键";value="就绪";}
                }
                else if (m.finale && me.alpha) {title="E   终极进化";value="就绪";}
                else if (me.alpha) {title="母体感染";value=me.clawed+" 人";}
                else {title=m.ultimate && !m.finale?"击中可获解药":"感染";value=me.clawed+" 人";}
            } else if (m.parkour) {
                title="水平速度";value=Math.sqrt(me.body.vx*me.body.vx+me.body.vz*me.body.vz).toFixed(2)+" m/s";
                fill=Math.min(1,Number(parseFloat(value))/6.28);accent=AQUA;
            } else if (me.hero) {title="英雄形态";value="刀剑";}
            else {
                title=(!m.ultimate && m.strength>=250 || m.finale)?"E  变身英雄":"攻击力";
                value=m.strength+"%";fill=m.strength/250;
            }
            plate(486,646,294,50,BLACK,.82,11);
            if (!me.infected && !me.hero && !m.parkour && m.clock-m.lastBonus<1.45 && m.added>0) {
                plate(550,617,170,26,BLACK,.83,5);
                label("人类被感染    +"+m.added+"%",635,619,15,GOLD,"center",160);
            }
            label(title,516,651,16,WHITE,"left",151);
            label(value,762,647,21,accent,"right",136,1,false,0,true);
            for (var i:int=0;i<15;i++) {
                var x:Number=508+i*17;
                plate(x,678,14,8,EDGE,1,3);
                plate(x,678,14,8,accent,Math.max(0,Math.min(1,fill*15-i)),3);
            }
        }
        private function aim():void {
            var gap:Number=5+(a.knife||me.infected?2:Math.min(14,a.bloom*12+m.cam.move*3.3+(me.body.grounded?0:4)))*(1-a.zoom);
            var col:uint=me.infected?0xffc36e:0x68ffad;
            for (var i:int=0;i<4;i++) {
                var dx:Number=i==0?1:i==2?-1:0,dy:Number=i==1?1:i==3?-1:0;
                line(640+dx*(gap-1),360+dy*(gap-1),640+dx*(gap+10),360+dy*(gap+10),BLACK,3.4,.80);
                line(640+dx*gap,360+dy*gap,640+dx*(gap+9),360+dy*(gap+9),col,1.7);
            }
            if (a.tensing) {
                var tint:uint=a.selector || a.s.effect=="snow" ? AQUA : GOLD;
                line(594,393,630,401,BLACK,4.5,.71);
                line(686,393,650,401,BLACK,4.5,.71);
                for (var dir:int=-1;dir<=1;dir+=2) {
                    line(640+dir*46,393,640+dir*(46-36*a.heat),393+8*a.heat,tint,2.55,.96);
                    if (a.heat>=.9999) line(640+dir*8,402,640,404,tint,2,.91);
                }
            }
            disk(640,360,1.55,BLACK,.75);disk(640,360,1,WHITE);
            if (m.impact>0) for (i=0;i<4;i++) {
                dx=(i&1)?1:-1;dy=(i&2)?1:-1;
                var size:Number=9+10*m.impact;
                line(640+dx*size,360+dy*size,640+dx*(size+9),360+dy*(size+9),m.hitKill?RED:m.hitHead?GOLD:WHITE,3.1,Math.min(1,m.impact*16));
            }
        }
        private function beamSight(h:Hands):void {
            if (a.action || a.zoom>.78 || h.muzzle.w<=.08) return;
            var depth:Number=Ballistics.surface(m);
            if (depth<.36) return;
            var strength:Number=Math.max(.34,1-depth*.007);
            var x:Number=h.muzzle.x+1.6,y:Number=h.muzzle.y+3;
            var dx:Number=640-x,dy:Number=360-y;
            if (dx*dx+dy*dy>200) {
                if (m.cfg.effects) line(x,y,640,360,0xff3019,4.1,strength*.20);
                line(x,y,640,360,0xff5948,1.25,strength*.81);
            }
            var pulse:Number=.97+.03*Math.sin(m.clock*6);
            if (m.cfg.effects) for (var j:int=4;j>=1;j--) disk(640,360,(4+j*2.5)*pulse,0xff351a,strength*.08);
            disk(640,360,3.84,0x59120d);
            disk(640,360,3.05,0xff2b1f);
            disk(640,360,1.07,0xffdac1);
        }
        private function panorama():void {
            g.lineStyle();
            g.beginFill(0x03080e,.99);
            g.drawRect(0,0,1280,720);
            g.drawRoundRect(134,99,1012,522,258,258);
            g.endFill();
            g.lineStyle(12,BLACK,.96);
            g.drawRoundRect(134,99,1012,522,258,258);
            g.lineStyle(2,0x4696a8,.8);
            g.drawRoundRect(143,108,994,504,241,241);
            g.lineStyle();
            line(140,360,622,360,BLACK,1.65);
            line(658,360,1140,360,BLACK,1.65);
            line(640,102,640,342,BLACK,1.65);
            line(640,378,640,616,BLACK,1.65);
            for (var j:int=-15;j<=15;j++) if (j) {
                var span:Number=j%5==0?10:4;
                line(640+j*27,360-span,640+j*27,360+span,BLACK,1.86);
                if (j>-8 && j<8) line(640-span,360+27*j,640+span,360+27*j,BLACK,1.86);
            }
            for (var i:int=-1;i<=1;i+=2) {
                line(640+373*i,360,640+498*i,360,BLACK,7);
                line(640+373*i,360,640+467*i,360,AQUA,1.6,.88);
                for (j=-1;j<=1;j+=2) {
                    line(640+21*i,360+10*j,640+14*i,360+17*j,BLACK,5.1,.82);
                    line(640+21*i,360+10*j,640+14*i,360+17*j,AQUA,2.14);
                }
            }
            disk(640,360,3.6,BLACK);
            disk(640,360,2.3,m.impact>0?GOLD:AQUA);
            plate(674,502,122,29,BLACK,.79,6);
            label(a.scopeLevel==2?"8×":"4×",704,506,15,AQUA,"center",48);
            var distance:Number=Ballistics.surface(m);
            label(distance<0?"—":distance.toFixed(1)+" m",786,506,14,FROST,"right",66);
        }
        private function scope():void {
            if (a.code=="A106") {panorama();return;}
            g.lineStyle();g.beginFill(0x010409,.98);g.drawRect(0,0,1280,720);
            g.drawCircle(640,360,337);g.endFill();ring(640,360,334,BLACK,10);
            ring(640,360,325,0x274457,2,.8);
            line(310,360,970,360,BLACK,1.5);line(640,30,640,690,BLACK,1.5);
            for (var i:int=-10;i<=10;i++) if (i!=0) {
                var span:Number=i%5==0 ? 8 : 4;
                line(640+i*24,360-span,640+i*24,360+span,BLACK,2);
                line(640-span,360+i*24,640+span,360+i*24,BLACK,2);
            }
            line(313,360,481,360,BLACK,5);line(799,360,967,360,BLACK,5);line(640,527,640,686,BLACK,5);
            disk(640,360,3.6,BLACK);disk(640,360,2.4,m.impact>0?GOLD:0xff3524);
            if (a.scopeLevel>0) {
                box(679,535,64,24,BLACK,.76);
                label(a.scopeLevel==2?"8×":"4×",711,537,16,GOLD,"center",58,1,true);
                if (a.code=="A117") {
                    var complete:Boolean=a.focus>=1-.000001;
                    var hue:uint=complete?AQUA:GOLD;
                    plate(679,560,97,26,BLACK,.76,4);
                    label(complete?"满蓄    6 穿":"蓄力    "+int(a.focus*100)+"%",726,563,14,hue,"center",88);
                    box(679,585,97,3,BLACK,.75);box(679,585,97*a.focus,3,hue);
                }
            }
        }
        private function awards():void {
            var slash:Boolean=m.blade>0,combo:int=m.comboCount;
            if (m.combo<=0 && !slash) return;
            var t:Number=slash ? 3.16-m.blade-.10 : 2.17-m.combo;
            if (t<0) return;
            var fade:Number=Math.min(1,(slash ? m.blade:m.combo)*3.1);
            var s:Number=.8+.2*CameraRig.smooth(0,.085,t)+.24*CameraRig.impulse(t,.23,.078);
            var color:uint=TINT[Math.min(10,combo)];
            var x:Number=640,y:Number=slash?492:509;
            var spans:int=Math.min(5,1+int(combo*.5));
            if (slash) {
                color=GOLD;
                var w:Number=(t>1 ? 173-38*CameraRig.smooth(1.1,1.7,t):173)*s;
                stamp.visible=true;stamp.alpha=fade;
                stamp.width=w;stamp.height=w;
                stamp.x=x-.5*w;stamp.y=y-.49*w;
                if (t<.35) {
                    var lit:Number=1-t/.35;
                    line(478+60*t,594,773,417,GOLD,11,lit*.6);
                    line(488,590,793,406,WHITE,3,lit*.97);
                    for (var j:int=0;j<12;j++) {
                        var angle:Number=j*2.4;
                        var len:Number=54+t*(152+j*12);
                        line(x+Math.cos(angle)*len,y+Math.sin(angle)*len*.64,x+Math.cos(angle)*(len+16),
                            y+Math.sin(angle)*(len+16)*.64,GOLD,1.8,lit);
                    }
                }
                y=581;
            }
            if (combo>=2 || !slash) {
                if (slash) {s*=.74;color=TINT[Math.min(10,combo)];}
                for (var side:int=-1;side<=1;side+=2) {
                    for (var i:int=0;i<spans;i++) {
                        var d:Number=(84+i*11)*s,k:Number=y+i*7*s;
                        poly([x+side*d,k-19*s,x+side*(d+17*s),k-24*s,x+side*(d-2*s),k-4*s,
                              x+side*(d-16*s),k],color,fade*(1-i*.115));
                    }
                }
                poly([x-74*s,y-23*s,x,y-37*s,x+74*s,y-23*s,x+45*s,y+25*s,x,y+42*s,x-45*s,y+25*s],BLACK,.93*fade);
                poly([x-70*s,y-21*s,x,y-32*s,x+70*s,y-21*s,x+45*s,y+19*s,x,y+35*s,x-45*s,y+19*s],color,fade);
                poly([x-66*s,y-20*s,x,y-29*s,x+66*s,y-20*s,x+41*s,y+15*s,x,y+29*s,x-41*s,y+15*s],0x14222d,fade);
                label(combo>=2?String(combo):m.award,x,y-(combo>=2?30:16)*s,int((combo>=2?44:23)*s),
                    color,"center",99*s,fade,false,0,true);
                if (combo>=2) label(combo>=10?"GODLIKE":"连杀",x,y+10*s,int(13*s),WHITE,"center",93*s,fade);
            }
        }
        private function jumpClock():void {
            var guide:JumpGuide=m.coach;
            plate(536,0,208,64,BLACK,.85,13);
            var time:Number=m.runTime;
            label(time.toFixed(2)+" s",640,3,26,guide.finished?AQUA:WHITE,"center",184,1,false,1,true);
            label(!guide.timed?"自由练习":m.record>0?"最佳    "+m.record.toFixed(2)+" s":"跳箱训练",
                 640,37,14,guide.timed?GOLD:ORANGE,"center",182,1);
        }
        // A shared time axis lets the runner compare the height of each
        // jump and see late takeoffs. Keep the centre of the screen clear.
        private function racingLine(guide:JumpGuide):void {
            if (guide.mode!=2 || !guide.timed) return;
            if (guide.previous.length<6 && guide.points.length<6) return;
            var time:Number=Math.max(1.7,guide.oldTime,m.runTime);
            var h:Number=2;
            for (var i:int=1;i<guide.ledges.length;i+=3) h=Math.max(h,guide.ledges[i]+.94);
            plate(916,218,334,122,BLACK,.73,12);
            label("本次",963,229,13,WHITE);
            disk(950,238,4,GOLD);
            if (guide.previous.length>=6) {
                label("最佳",1040,229,13,WHITE);
                disk(1027,238,4,AQUA);
            }
            label("起跳高度",1228,229,13,MUTED,"right");
            line(944,319,1229,319,EDGE,1);
            for (i=1;i<guide.ledges.length;i+=3) {
                var y:Number=319-Math.max(0,guide.ledges[i])*62/h;
                line(944,y,1229,y,EDGE,1,.7);
            }
            jumpTrace(guide.previous,time,h,AQUA,false);
            jumpTrace(guide.points,time,h,GOLD,true);
        }
        private function jumpTrace(v:Vector.<Number>,duration:Number,h:Number,color:uint,live:Boolean):void {
            if (v.length<6) return;
            var px:Number=944,py:Number=319,step:Number=285/(duration*JumpGuide.HZ);
            for (var i:int=1;i<v.length;i+=3) {
                var x:Number=944+int(i/3)*step;
                var y:Number=319-62*Math.min(h,Math.max(0,v[i]))/h;
                if (i>1) line(px,py,x,y,color,live?2:3,live?.98:.88);
                px=x;py=y;
            }
            if (live) {disk(px,py,4,BLACK);disk(px,py,3,GOLD);}
        }
        private function jumps():void {
            var route:Object=m.map.drills[m.drill],guide:JumpGuide=m.coach;
            if (!route || !guide) return;
            var show:Boolean=guide.mode>0;
            var total:int=route.heights.length;
            var accent:uint=guide.finished?AQUA:GOLD;
            plate(916,24,334,show?155:109,BLACK,.82,13);
            label(route.title,945,35,21,accent,"left",218);
            label(two(m.drill+1)+" / "+two(m.map.drills.length),1231,39,15,FROST,"right");
            var i:int,x:Number;
            for (i=0;i<total;i++) {
                x=944+i*291/total;
                var color:uint=i<m.platform?AQUA:i==m.platform?GOLD:MUTED;
                box(x,72,291/total-6,4,i>m.platform?EDGE:color);
                label(Number(route.heights[i]).toFixed(2)+" m",x,81,14,color);
                if (show) label(i<m.platform?Number(guide.splits[i]).toFixed(2)+" s":i==m.platform?"下一跳":"—",
                                x,103,13,color);
            }
            if (show) {
                line(944,131,1229,131,EDGE);
                label("起跳 "+m.attempts+" 次",945,141,14,FROST);
                var detail:String=guide.lift>0?"上升 "+guide.lift.toFixed(2)+" m":"等待起跳";
                var tint:uint=WHITE;
                if (guide.split>0 && guide.oldSplit.length && guide.timed) {
                    var tied:Boolean=Math.abs(guide.delta)<.005;
                    detail=tied?"与纪录持平":(guide.delta<0?"快 ":"慢 ")+Math.abs(guide.delta).toFixed(2)+" 秒";
                    tint=tied?WHITE:guide.delta<0?AQUA:ORANGE;
                }
                label(detail,1229,141,15,tint,"right");
            }
            var base:int=show?185:139;
            label("R 重试    N 换路线    G "+(!show?"提示关":guide.mode==1?"提示开":
                guide.previous.length?"最佳轨迹":"起跳曲线"),1233,base,14,WHITE,"right",307,1,true);
            if (!show) return;
            racingLine(guide);
            if (guide.finished) return;
            if (m.toast<=0) {
                var warn:Boolean=guide.hold>0 && guide.notice.length>0;
                plate(455,82,370,34,BLACK,.69,9);
                label(guide.hint(me.body),640,88,16,warn?ORANGE:guide.high?GOLD:WHITE,"center",337,1,true);
            }
            if (!a.scoped && l.screen(guide.targetX,guide.targetY+.32,guide.targetZ) &&
                    l.z>1.38 && l.x>120 && l.x<1160 && l.y>181 && l.y<578 &&
                    Math.abs(l.x-640)+Math.abs(l.y-360)>34) {
                var sx:Number=l.x,sy:Number=l.y;
                poly([sx-12,sy-3,sx,sy+6,sx+12,sy-3,sx+12,sy+4,sx,sy+14,sx-12,sy+4],BLACK,.78);
                line(sx-9,sy,sx,sy+7,accent,3);
                line(sx,sy+7,sx+9,sy,accent,3);
            }
        }
        private function duel():void {
            var b:Fighter=m.units[1],s:Sparring=m.sparring;
            if (b.active && l.screen(b.body.x,b.body.y+2.04,b.body.z) &&
                m.canSee(me.body,b.body)) {
                var x:Number=l.x,y:Number=Math.max(91,l.y);
                box(x-66,y,132,5,BLACK,.84);box(x-66,y,132*b.hp/b.maxHP,5,RED);
                label(Math.ceil(b.hp)+" HP    ·    "+s.reach.toFixed(2)+" m",x,y-24,14,WHITE,"center",199,1,true);
            }
            var at:Number=m.console.enabled?244:217;
            shade(26,at,264,130,BLACK,BLACK,.86,.23);
            box(26,at,3,28,GOLD);
            label("G    "+Sparring.TITLES[s.mode],40,at+5,16,GOLD);
            label("H    "+int(b.maxHP)+" HP",259,at+7,13,FROST,"right");
            label("近战命中   "+s.hits+" / "+s.cuts,40,at+37,14,WHITE);
            label("T    复位",259,at+37,14,FROST,"right");
            var latest:String=s.cuts?s.lastReach.toFixed(2)+" m    /    "+Math.round(s.lastAt*1000)+
                " ms    /    "+(s.lastDamage?"伤害 "+s.lastDamage:"挥空"):"出手后显示距离、前摇和伤害";
            label(latest,40,at+64,14,FROST,"left",235);
            var guard:Boolean=BladeDrive.canDeflect(a.code);
            if (s.mode==2) {
                label("迎击 "+s.blocks+"    躲开 "+s.dodged+"    被抓 "+s.missed,40,at+94,14,AQUA,"left",238);
                if (s.primed || s.closing) {
                    var now:Boolean=s.primed && b.delayed<=BladeDrive.WARD;
                    var color:uint=guard && now ? AQUA : ORANGE;
                    plate(552,421,176,34,BLACK,.83);
                    label(!guard?"躲开爪击":now?"右键迎击":"准备迎击",640,425,15,color,"center",146,1,true);
                    box(562,449,156,3,EDGE);
                    var fill:Number=s.primed?b.delayed/b.wind:1;
                    box(562,449,156*fill,3,color);
                }
            } else label(s.mode?"跟住目标，预判横移":"按 G 切换横移、爪击训练",40,at+94,14,AQUA);
            if (s.until>m.clock) {
                var fade:Number=Math.min(1,(s.until-m.clock)*5);
                plate(26,at+132,247,30,BLACK,.75*fade,5);
                label(s.result,40,at+137,14,GOLD,"left",221,fade,true);
            }
        }
        private function watch():void {
            var f:Fighter=m.watched;
            var tone:uint=f.infected?RED:f.hero?GOLD:AQUA;
            var hint:String=m.injection>0?"恢复人类   "+m.injection.toFixed(1)+" s":
                me.out?"已被斩杀   ·   本回合出局":"复活倒计时   "+Math.max(1,Math.ceil(me.respawn));
            var eye:String=m.spectator.external?"跟肩":m.spectator.shoulder?"自动收镜":"主视角";
            // All three panels share the same baseline. No dark veil in
            // the centre where the spectator is looking for the attack.
            poly([324,617,956,617,931,696,349,696],BLACK,.84);
            line(324,617,955,617,0x96b2c0,1,.47);
            line(392,618,548,618,tone,2);
            label("观战",359,631,15,tone);
            label(f.name,408,623,26,WHITE,"left",155,1,false,0,true);
            label(hint,906,630,16,m.injection>0?GREEN:GOLD,"right",288);
            line(359,659,921,659,0xa0bace,1,.21);
            label("左键 / 空格   下一位       右键   上一位",371,668,14,FROST,"left",299);
            label("V   切换视角    ·    "+eye,905,668,14,AQUA,"right",196);
            if (!f.active || f==me) return;
            var gun:Object=m.bank.items[f.botCode];
            var title:String=f.infected ? (f.pulse.charge>0?"双束射线":"利爪") :
                f.hero?"英雄剑":f.melee?"战术短刀":gun.name;
            var status:String=f.infected ? (f.injection>0?"注射中":f.guarded?"母体护盾":
                f.skill>0?"加速中":f.recoverClaw>0?"收爪":f.locked?"出爪":"追击") :
                f.equipping>0?"切换中":f.locked?(f.hero || f.melee?"挥斩":gun.action):
                f.hero || f.melee?"近战":f.reload>0?"换弹中":f.attack>0?"射击中":"持枪";
            poly([986,617,1259,617,1259,696,961,696],BLACK,.8);
            box(1255,617,4,79,tone);box(986,617,269,1,0x9fb8c8,.45);
            label(title,1003,625,20,WHITE,"left",235,1,false,0,true);
            label(status,997,661,15,tone,"left",125);
            var detail:String=f.infected || f.hero || f.melee ?
                "连杀    "+f.chain : f.ammo+"  /  "+gun.stats.stock;
            label(detail,1237,655,20,WHITE,"right",119,1,false,0,true);
            if (!f.infected && !f.melee && !f.hero && f.reload>0) {
                box(994,686,241,3,EDGE);
                box(994,686,241*(1-Math.min(1,f.reload/Math.max(.85,gun.stats.reload))),3,AQUA);
            }
        }
        private function score():void {
            var h:ScoreHistory=m.history,b:RoundBook=h.selected;
            var drill:Boolean=m.parkour || m.practice;
            if (b==h.current) b.snapshot(m);
            var series:Boolean=m.complete && b==h.current;
            var win:int=series ? (m.victoryHuman ? 1 : -1) : b.winner;
            var result:String=win==0 ? (drill ? "训练成绩" : "战场排行") : (win>0 ? "人类" : "变异体")+(series ? "赢得比赛" : "胜利");
            var tone:uint=win==0 ? GOLD : win>0 ? AQUA : RED;
            box(0,0,1280,720,BLACK,.58);
            box(117,22,1046,676,NAVY,.975);
            shade(117,22,1046,53,0x213749,NAVY,1,.22);
            box(117,22,1046,3,tone);
            logo(138,38,.86,tone);
            label(result,181,34,26,tone,"left",225);
            if (win!=0) label(win>0 ? "HUMANS WIN" : "MUTANTS WIN",434,40,18,tone,"left",180,1,false,1,true);
            else label(m.map.title+"    /    "+Settings.MODES[m.cfg.mode],408,42,16,FROST);
            if (!drill) {
                label("回合   "+two(b.round)+" / "+two(m.cfg.rounds),766,41,16,b==h.current ? WHITE : GOLD,"center");
                label("人类   "+two(b.humanWins),994,37,22,AQUA,"right");
                label(":",1010,35,24,MUTED,"center");
                label(two(b.mutantWins)+"   变异",1027,37,22,RED);
            }
            line(139,111,1141,111,EDGE);
            var captions:Array=drill ? ["训练排行"] : ["全场排行","回合表现","变异记录"];
            for (var i:int=0;i<captions.length;i++) {
                var x:int=140+i*151;
                if (i==h.panel) {
                    shade(x,75,144,36,GOLD,GOLD,.015,.18,Math.PI*.5);
                    box(x,108,144,3,GOLD);
                }
                label(captions[i],x+72,80,17,i==h.panel ? GOLD : FROST,"center");
            }
            if (drill) {
                label(m.practice ? "G 切换目标    ·    H 调整血量    ·    T 复位" : "R 重来    ·    N 下一条路线",144,120,16,FROST);
            } else {
                if (b==h.current) {
                    label(b.winner ? "回合结束" : b.open ? "对局进行中" : "准备阶段",1126,82,15,FROST,"right");
                } else label(m.map.title+"    /    历史回合",1126,82,15,GOLD,"right");
                if (b.open) {
                    label("开局  "+b.opening,154,122,16,WHITE);
                    label("+  感染  "+b.infections,266,122,16,RED);
                    label("−  回人  "+b.returns,397,122,16,AQUA);
                    label("−  出局  "+b.eliminations,527,122,16,FROST);
                    label("=  变异体  "+b.mutants,656,120,19,WHITE);
                    label(b.pending ? b.pending+" 人注射中" : "含待复活",855,123,14,b.pending ? GREEN : MUTED,"center");
                    line(937,121,937,142,EDGE);
                    label("人类攻击力",957,122,15,FROST);
                    label(b.power+"%",1125,118,21,GOLD,"right");
                } else {
                    label("变异倒计时    "+Math.ceil(Math.max(0,b.time-165))+" 秒",155,120,17,GOLD);
                    label("变身名单将在倒计时结束后公布",1124,122,15,MUTED,"right");
                }
            }
            if (h.panel==2) historyRows(h,b);
            else scoreRows(b,h.panel==0);
            line(140,624,1140,624,EDGE);
            if (!drill) {
                label("←  →   切换栏目",152,638,15,WHITE);
                if (h.books.length>1) label("PgUp / PgDn   切换回合",319,638,15,WHITE);
                if (h.panel==2) label("↑  ↓   翻页      End   最新",550,638,15,WHITE);
                var help:String=h.panel==2 ? "红色为新增变异体，蓝色为恢复人类。注射完成才扣减人数。" :
                    h.panel==1 ? "刀杀包含刺刀和枪托。已注射的变异体被刀杀后仍会回人。血清已抵挡 "+b.rows[0].guard+" 次爪击。" :
                    "连杀按回合累计，感染与复活保留连杀。只有新增感染会提升人类攻击力。";
                label(help,152,664,14,MUTED,"left",800);
            }
            var follow:String=m.complete ? "Enter   返回大厅" : m.over>0 ?
                (mouse.held[9] ? "倒计时已暂停    ·    Enter  下一回合" : "Enter   下一回合    "+Math.ceil(m.over)+" s") : "松开 Tab 返回战斗";
            label(follow,1128,636,16,GOLD,"right",304);
            if (m.over>0 && !m.complete && !mouse.held[9]) label("按住 Tab 暂停倒计时",1128,664,14,FROST,"right");
        }
        private function scoreRows(b:RoundBook,total:Boolean):void {
            var titles:Array=total ? ["排名","队员","阵营","击杀","感染","连杀","阵亡","累计伤害","本轮","总分"] :
                ["排名","队员","开局","击杀","爆头","刀杀","感染","回人","阵亡","回合伤害","得分"];
            var pos:Array=total ? [176,231,416,514,601,683,765,921,1019,1118] :
                [176,231,404,494,566,638,709,778,849,1014,1118];
            box(140,154,1000,28,0x203546);
            var i:int,j:int;
            for (i=0;i<titles.length;i++) label(titles[i],pos[i],159,14,FROST,i==1 ? "left" : i==0 || i==2 ? "center" : "right");
            var rows:Array=b.sorted(total);
            for (i=0;i<rows.length;i++) {
                var r:Object=rows[i],y:int=184+i*27,col:uint=r.id==0 ? GOLD : r.side==4 ? MUTED : WHITE;
                if (r.id==0) {box(140,y,1000,26,0x4b4030);box(140,y,4,26,GOLD);}
                else if ((i&1)==0) box(140,y,1000,26,0x142738);
                var team:int=total ? r.side : r.initial;
                var side:String=team==4 ? "已出局" : team==3 ? "母体" : team==2 ? "变异体" : team==1 ? "英雄" : "人类";
                if (!total && !b.open) side="待定";
                if (total && r.waiting) side+=" · 倒地";
                if (total && r.pending) side="注射中";
                var row:Array=total ? [i+1,r.name,side,r.frags,r.infects,r.chain,r.down,r.totalDamage,r.points,r.total] :
                    [i+1,r.name,side,r.kills,r.heads,r.cuts,r.converts,r.cures,r.lost,r.damage,r.points];
                for (j=0;j<row.length;j++) {
                    var color:uint=j==2 ? team==4 ? MUTED : team>=2 ? RED : AQUA : j==row.length-1 ? GOLD :
                        total && j==5 && r.chain>1 ? TINT[Math.min(10,r.chain)] : col;
                    label(row[j],pos[j],y+3,15,color,j==1 ? "left" : j==0 || j==2 ? "center" : "right",j==2 ? 103 : 120);
                }
            }
        }
        private function historyRows(h:ScoreHistory,b:RoundBook):void {
            box(140,154,1000,28,0x203546);
            var head:Array=["剩余时间","事件","发起人","目标 / 药源","方式","变化","变异体","人类攻击力"];
            var px:Array=[201,331,460,576,716,907,993,1116];
            for (var i:int=0;i<head.length;i++)
                label(head[i],px[i],159,14,FROST,i<2 ? "center" : i<5 ? "left" : "right");
            var names:Object={start:"开局变身",infect:"新增感染",inject:"开始注射","return":"恢复人类",out:"刀杀出局",saved:"刀杀 · 已注射"};
            if (!b.open) label("等待变异爆发",640,370,19,MUTED,"center");
            for (i=h.end-1;i>=h.first;i--) {
                var lineItem:Object=b.lines[i],y:int=185+(h.end-1-i)*36;
                var tone:uint=lineItem.kind=="infect" ? RED : lineItem.kind=="return" ? AQUA :
                    lineItem.kind=="out" ? GOLD : lineItem.kind=="start" ? ORANGE : FROST;
                var mine:Boolean=lineItem.actor==me.name || lineItem.target==me.name;
                if (mine) box(140,y,1000,35,0x433b2e);
                else if (((h.end-i)&1)==1) box(140,y,1000,35,0x142738);
                label(timeCode(lineItem.seconds),201,y+7,16,FROST,"center");
                disk(263,y+17,3.5,tone);
                label(names[lineItem.kind],331,y+7,16,tone,"center",120);
                label(lineItem.actor,460,y+7,16,lineItem.actor==me.name ? GOLD : WHITE);
                label(lineItem.target || "—",576,y+7,16,lineItem.target==me.name ? GOLD : FROST);
                label(lineItem.reason,716,y+8,15,WHITE,"left",151);
                label(lineItem.delta==0 ? "—" : (lineItem.delta>0 ? "+" : "")+lineItem.delta,907,y+6,17,tone,"right");
                label(lineItem.count,993,y+6,17,WHITE,"right");
                label(lineItem.power+"%",1116,y+6,17,lineItem.gain ? GOLD : FROST,"right");
            }
            if (b.open) {
                label("最近事件在上    ·    "+(h.first+1)+" - "+h.end+"  /  "+b.lines.length+" 条",153,591,15,FROST);
                label(h.end==b.lines.length ? "最新记录" : "正在回看",1125,590,15,h.end==b.lines.length ? AQUA : GOLD,"right");
            }
        }
        private function mapScreen():void {
            box(0,0,1280,720,BLACK,.67);
            box(232,36,816,648,NAVY,.95);
            label(m.map.title,270,59,24,GOLD);
            label("松开 M 返回",1012,63,16,FROST,"right");
            image(plan,362,100,556,556);
            var factor:Number=radarScale*556/512;
            for each (var q:Array in m.map.labels) label(q[0],640+q[1]*factor,362+q[2]*factor,13,FROST,"center",90,1,true);
            for each (var u:Fighter in m.units) if (u.active && u.vanish<=0) {
                var x:Number=640+factor*u.body.x,y:Number=378+factor*u.body.z;
                disk(x,y,5,u==me?GOLD:u.infected?RED:AQUA);
                if (u==me) {ring(x,y,9,GOLD,1.5);line(x,y,x-Math.sin(l.yaw)*17,y-Math.cos(l.yaw)*17,GOLD,2);}
            }
        }
    }
}

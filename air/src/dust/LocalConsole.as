package dust {
    /**
     * Local, per-process practice switches. The command field understands
     * only these names and values. Nothing is evaluated, sent, or saved.
     * Fly moves a second camera and never edits a Motor or its momentum.
     */
    public final class LocalConsole {
        public static const KEYS:Array=["god","ammo","fly"];
        public static const TITLES:Array=["上帝模式","无限弹药","自由飞行"];
        public static const NOTES:Array=["免伤、免感染，保留防抓血清","枪械、枪挂、投掷物与射线不限量","角色留在原地，镜头自由观察全场"];
        public static const SPEEDS:Array=[3,7,14,28,48];

        public var god:Boolean=false,ammo:Boolean=false,flying:Boolean=false;
        public var pace:int=1;
        public var line:String="",result:String="",previous:String="";
        public var error:Boolean=false;
        public var x:Number=0,y:Number=0,z:Number=0,yaw:Number=0,pitch:Number=0;
        public function LocalConsole() {}
        public function get enabled():Boolean {return god || ammo || flying;}
        public function get speed():int {return SPEEDS[pace];}
        public function has(key:String):Boolean {
            return key=="god" ? god : key=="ammo" ? ammo : key=="fly" ? flying :
                key=="all" && god && ammo && flying;
        }
        public function open():void {line=result="";error=false;}
        public function submit(m:Match):void {
            var raw:String=line;
            line="";
            if (raw.length>0) execute(m,raw);
        }
        public function execute(m:Match,raw:String):void {
            var tokens:Array=raw.toLowerCase().match(/\S+/g);
            if (!tokens || !tokens.length) return;
            error=false;
            var key:String=tokens[0];
            if (key=="help" && tokens.length==1) {
                result="god / ammo / fly / all    加 on 或 off 指定开关，reset 全关";
                return;
            }
            if (key=="reset" && tokens.length==1) {key="all";tokens.push("off");}
            var index:int=KEYS.indexOf(key);
            if (key!="all" && index<0 || tokens.length>2 ||
                tokens.length==2 && ["on","off","1","0"].indexOf(tokens[1])<0) {
                error=true;result="命令无效，输入 help 查看用法";
                return;
            }
            previous=raw;
            var active:Boolean=tokens.length==1 ? !has(key) : tokens[1]=="on" || tokens[1]=="1";
            if (key=="all" || key=="god") god=active;
            if (key=="all" || key=="ammo") {
                ammo=active;
                if (active && m) fill(m);
            }
            if ((key=="all" || key=="fly") && active!=flying) {
                flying=active;
                if (m) {
                    if (active) {m.arms.cancel();follow(m);}
                    else if (m.me.active) m.watched=m.me;
                }
            }
            result=(key=="all" ? "全部功能" : TITLES[index])+(active ? "已开启" : "已关闭");
            if (flying && !god) result+="    飞行中角色仍会受到攻击";
            if (!m && active) result+="    进入对局生效";
        }
        public function type(m:Match,code:int):void {
            if (code>=96 && code<=105) code-=48;
            if (code==13) {submit(m);return;}
            if (code==8) {line=line.slice(0,-1);return;}
            if (code==46 || code==40) {line="";return;}
            if (code==38) {line=previous;return;}
            if (!line.length && code>=48 && code<=52) {
                execute(m,code==48 ? "reset" : code==52 ? "all on" : KEYS[code-49]);
                return;
            }
            if (line.length<36 && (code>=65 && code<=90 || code==32 && line.length>0 ||
                code>=48 && code<=57)) line+=String.fromCharCode(code).toLowerCase();
        }
        public function fill(m:Match):void {
            m.arms.refill();m.arms.thrown=false;m.arms.battery=16;
            m.me.pulse.refillAll();
        }
        public function start(m:Match):void {
            if (ammo) fill(m);
            if (flying) follow(m);
        }
        public function follow(m:Match):void {
            var p:Motor=m.me.body;
            var best:Number=-Infinity;
            // Seek a view behind the character, checking other angles when
            // a wall, lintel or ceiling blocks the initial offset.
            for (var i:int=0;i<12;i++) {
                var angle:Number=m.cam.yaw+(i%2 ? -1 : 1)*int((i+1)/2)*Math.PI/6;
                var a:Number=Math.sin(angle),c:Number=Math.cos(angle);
                var distance:Number=m.world.raycast(p.x,p.eyeY,p.z,a,.46,c,5.75)-.25;
                var score:Number=distance-.215*i;
                if (score<=best) continue;
                best=score;
                var d:Number=Math.max(0,distance)/Math.sqrt(1+.46*.46);
                x=p.x+a*d;y=p.eyeY+d*.46;z=p.z+c*d;
                yaw=angle;pitch=-.5;
            }
        }
        public function overview(m:Match):void {
            x=0;y=36;z=9;yaw=0;pitch=-1.33;
        }
        public function move(m:Match,dt:Number):void {
            var c:Controls=m.controls;
            if (c.taps[82]) {follow(m);return;}
            if (c.taps[86]) {overview(m);return;}
            c.turn(dt);
            if (c.wheel) pace=Math.min(SPEEDS.length-1,Math.max(0,pace-c.wheel));
            var k:Vector.<Boolean>=c.held;
            var factor:Number=.0022*m.cfg.sensitivity;
            yaw-=c.dx*factor;
            pitch=Math.max(-1.56,Math.min(1.56,pitch-c.dy*factor));
            var f:Number=int(k[87])-int(k[83]),s:Number=int(k[68])-int(k[65]);
            var h:Number=int(k[32])-int(k[17] || k[67]);
            var d:Number=Math.min(.1,dt)*speed/Math.max(1,Math.sqrt(f*f+s*s+h*h));
            var sn:Number=Math.sin(yaw),cs:Number=Math.cos(yaw);
            var w:Number=m.map.extents[0]+5,l:Number=m.map.extents[1]+5;
            x=Math.max(-w,Math.min(w,x+d*(cs*s-sn*f)));
            z=Math.max(-l,Math.min(l,z-d*(sn*s+cs*f)));
            y=Math.max(.45,Math.min(48,y+d*h));
        }
        public function project(l:Lens):Lens {
            l.perspective(71);l.place(x,y,z,yaw,pitch,0);
            return l;
        }
    }
}

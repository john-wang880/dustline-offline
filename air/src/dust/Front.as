package dust {
    /** The lobby, pause screen and armory live on the same stage. Opening any
     * of them changes neither the desktop window nor the display mode. */
    public final class Front extends Ink {
        private var cfg:Settings,bank:Archive;
        private var audio:AudioBus,local:LocalConsole;
        private var page:String="lobby",prev:String="",origin:String="",changed:Boolean=true;
        private var game:Match;
        private var slot:int=0,section:int=0,pending:int=0,search:String="",typing:Boolean=false;
        private var edit:Array,choose:String="",lineage:int=0;
        private var activeMap:int=0;
        private var beforeGold:Array=[];
        private var lowFootball:Boolean;
        private static const GOLD_KITS:Array=[["A127","B006","C003","D009"],
            ["A030","B009","C011","D009"],["A031","B015","C009","D009"]];
        private static const SLOTS:Array=["主武器","副武器","近战","投掷"];
        private static const HINTS:Array=[
            "挠中人类获得解药，最后 45 秒开启英雄对决",
            "守住据点，攻击力达到 250% 时可变身英雄",
            "练习起跳、空中收腿和连续登箱，自由切换路线",
            "手持近战武器、枪托或刺刀，反复测试出手节奏"];
        public var viewer:ArmoryView;
        public function Front(keys:Controls,prefs:Settings,data:Archive,sound:AudioBus,session:LocalConsole=null) {
            super(keys);cfg=prefs;bank=data;audio=sound;activeMap=cfg.map;local=session || new LocalConsole();
        }
        public function refresh():void {changed=true;}
        public function open(p:String,session:Match,from:String=""):void {
            prev=from || page;page=p;game=session;changed=true;
            if (p=="bag" && prev!="inspect") {
                origin=prev;pending=cfg.bag;edit=[];beforeGold=[];lowFootball=cfg.lowFootball;
                for each (var kit:Array in cfg.bags) edit.push(kit.concat());
                slot=game && game.arms.slot<4 ? game.arms.slot : 0;
                pickSlot(slot);
            }
            if (p=="inspect") viewer=new ArmoryView(bank,edit[pending][slot]);
            if (p=="maps") activeMap=cfg.map;
            if (p=="console") {local.open();drag=-1;}
            if (p=="options" && prev!="console") {origin=prev;activeMap=cfg.map;drag=-1;rulePage=false;}
        }
        public function render(dt:Number):String {
            if (!changed && !mouse.focusLost && !mouse.pointer && !mouse.menuKeys.length && !mouse.wheel && !mouse.taps[1] && page!="inspect") return "";
            changed=false;begin();
            var result:String="";
            if (page=="lobby") result=lobby();
            else if (page=="pause") result=pauseScreen();
            else if (page=="console") result=consoleScreen();
            else if (page=="bag") result=armory();
            else if (page=="options") result=options();
            else if (page=="strains") result=strains();
            else if (page=="maps") result=maps();
            else if (page=="inspect") result=inspector(dt);
            end();
            return result;
        }
        private function tick():void {changed=true;audio.play("tick",.35);}
        private function arrow(x:Number,y:Number,col:uint,back:Boolean=false):void {
            var d:Number=back?-1:1;
            line(x-3*d,y-6,x+3*d,y,col,2);line(x+3*d,y,x-3*d,y+6,col,2);
        }
        private function keyCap(txt:String,x:Number,y:Number,w:Number=25,accent:uint=0xe0edf5):void {
            box(x,y,w,22,BLACK,.75);border(x+.5,y+.5,w-1,21,accent,.62);
            label(txt,x+w*.5,y+4,13,accent,"center",w-4);
        }
        private function button(t:String,x:Number,y:Number,w:Number,h:Number,hot:Boolean=false,primary:Boolean=false,size:int=17):Boolean {
            var over:Boolean=within(x,y,w,h);
            var color:uint=primary ? over?0xffdb72:GOLD : hot ? 0x324452 : over ? 0x28435a : 0x112434;
            box(x,y,w,h,color,primary?1:.93);
            if (primary) {
                poly([x+w-13,y,x+w,y,x+w,y+13],NAVY);
                box(x,y+h-3,w,3,0xe38d32);
            } else {
                border(x+.5,y+.5,w-1,h-1,hot?GOLD:over?AQUA:EDGE,hot?1:.88);
                if (hot) {box(x,y+h-3,w,3,GOLD);poly([x+w-12,y,x+w,y,x+w,y+12],GOLD);}
            }
            label(t,x+w*.5,y+(h-size)*.5-1,size,primary?BLACK:hot?GOLD:over?WHITE:FROST,"center",w-13);
            return over && mouse.taps[1];
        }
        private function row(t:String,x:Number,y:Number,names:Array,idx:int,w:Number=250,h:Number=34):int {
            label(t,x,y+(h-16)*.5,16,FROST);
            var d:Number=(w-(names.length-1)*4)/names.length;
            for (var i:int=0;i<names.length;i++)
                if (button(String(names[i]),x+84+i*(d+4),y,d,h,idx==i,false,15)) {tick();idx=i;}
            return idx;
        }
        private function navTitle(title:String,sub:String):void {
            logo(36,27,.88,GOLD);label(title,90,19,31,WHITE,"left",410,1,false,1);
            label(sub,90,59,12,MUTED,"left",540,1,false,2);
            line(36,87,1244,87,EDGE);
        }
        private function darkPage():void {
            box(0,0,1280,720,BLACK);
            shade(0,0,1280,720,0x173145,0x08101b,1,.55,.72);
            for (var j:int=0;j<19;j++) line(690+j*66,0,65+j*66,720,0x3e6176,1,.09);
        }
        private function lobby():String {
            var k:Vector.<Boolean>=mouse.taps;
            image(Art.level(cfg.map),273,0,1115,627);
            shade(216,0,550,634,0x05101a,0x05101a,1,.02);
            shade(390,0,890,193,0x05111c,0x05111c,.75,0,Math.PI*.5);
            shade(305,260,975,350,0x06101a,0x06101a,0,1,Math.PI*.5);
            box(0,595,1280,125,0x060f19);
            poly([0,0,462,0,400,720,0,720],0x091622,.97);
            line(461,0,399,720,0x7999aa,1,.25);
            poly([457,0,462,0,451,128,446,128],GOLD);
            logo(35,30,.66,GOLD);label("DUSTLINE",77,26,20,WHITE,"left",168,1,false,3,true);
            label(Settings.VERSION,219,30,14,GOLD,"left",56,1,false,1);
            label("赤砂防线",34,65,56,WHITE,"left",365,1,false,3,true);
            label("S U R V I V A L    /    变 异 战",40,140,13,GOLD);
            var mode:int=cfg.mode;
            for (var i:int=0;i<4;i++) {
                var x:Number=37+i%2*188,y:Number=183+int(i/2)*54;
                if (button(Settings.MODES[i],x,y,179,46,i==mode,false,18) || k[49+i]) {
                    cfg.mode=i;tick();
                }
            }
            if (mode<2 && cfg.lobbyAdvice) label(cfg.lobbyAdvice,37,299,14,cfg.warn?ORANGE:AQUA,"left",365);
            else label(HINTS[mode],37,299,14,FROST,"left",360);
            line(37,337,402,337,EDGE);
            if (mode<2) {
                cfg.count=[12,16][row("人数",37,357,["12 人","16 人"],cfg.count==16?1:0,278)];
                cfg.rounds=Settings.ROUNDS[row("回合",37,401,["5","7","13"],Settings.ROUNDS.indexOf(cfg.rounds),278)];
                cfg.side=row("阵营",37,445,Settings.SIDES,cfg.side,278);
                cfg.difficulty=row("队友武器",37,489,Settings.LEVELS,cfg.difficulty,278);
                cfg.hunter=row("变异体 AI",37,533,Settings.HUNTERS,cfg.hunter,278);
                cfg.infect=row("感染",37,577,["常规","一爪感染"],int(cfg.infect),278)==1;
                cfg.serum=row("防抓血清",37,621,["关闭","本人 ×5"],int(cfg.serum),278)==1;
                cfg.checkRules();
                label("开局变异体",37,674,15,FROST);
                if (button("−",122,664,44,34) && cfg.starters>1) {cfg.starters--;tick();cfg.save();}
                if (button("+",214,664,44,34) && cfg.starters<cfg.count-1) {cfg.starters++;tick();cfg.save();}
                label(cfg.starters,190,668,19,GOLD,"center");
                label((cfg.count-cfg.starters)+" 人类 对 "+cfg.starters+" 变异体",270,674,14,cfg.warn?ORANGE:MUTED,"left",132);
            } else {
                label(mode==2?"跳跃动作":"近战动作",38,360,22,WHITE);
                var lines:Array=mode==2 ? [
                    ["WASD","移动，落地后松开可以急停"],["空格","起跳，长按可以连续起跳"],["Ctrl","空中收腿，也可再按空格"],
                    ["N","换路线"],["R","回到起点"],["G","切换提示和个人最佳轨迹"]] : [
                    ["G","固定靶、横移、爪击三种训练"],["H","切换 360 和 3000 血量"],["T","复位并补满弹药"],
                    ["右键","重刀，或长按使用刺刀、枪托"],["B","选 C025 等武器练迎击"]];
                for (i=0;i<lines.length;i++) {
                    keyCap(lines[i][0],37,412+i*44,65,GOLD);label(lines[i][1],118,412+i*44,16,FROST,"left",280);
                }
            }
            if (button("控制台  F3",946,21,125,38,local.enabled,false,15)||k[114]) return "console";
            if (button("设置  F2",1084,21,111,38,false,false,15)||k[75]||k[113]) return "options";
            if (button("×",1205,21,41,38,false,false,24)) return "exit";
            for (i=0;i<4;i++) {
                var a:String=cfg.kit[i];x=496+i*118;
                box(x,91,112,59,BLACK,.72);
                image(Art.icon(a),x+3,95,106,51);
                box(x,148,112,2,bank.items[a].gold?GOLD:bank.items[a].hero?RED:AQUA,.7);
            }
            keyCap("B",497,55,24);label("背包  "+two(cfg.bag+1),534,56,15,WHITE,"left",210,1,true);
            if (clicked(491,53,485,100) || k[66]) return "bag";
            label("作战区域     /     "+two(cfg.map+1),480,376,15,GOLD,"left",470,1,true,1.5);
            label(Settings.TITLES[cfg.map],475,405,45,WHITE,"left",495,1,true,1.2,true);
            label(Settings.DESCRIPTIONS[cfg.map],483,467,16,FROST,"left",410,1,true,1.3);
            if (button("全部地图    N",1102,447,140,39,false,false,15)||k[78]) return "maps";
            var countMaps:int=Settings.MAPS.length;
            var card:Number=Math.floor((764-6*(countMaps-1))/countMaps);
            for (i=0;i<countMaps;i++) {
                x=478+(card+6)*i;y=508;
                crop(Art.level(i),x,y,card,68);
                if (cfg.map!=i) box(x,y,card,68,BLACK,within(x,y,card,68)?.02:.26);
                shade(x,y+22,card,46,BLACK,BLACK,0,1,Math.PI*.5);
                border(x,y,card,68,cfg.map==i?GOLD:within(x,y,card,68)?WHITE:EDGE,1,cfg.map==i?2:1);
                label(Settings.TITLES[i],x+card*.5,y+41,15,cfg.map==i?GOLD:WHITE,"center",card-8,1,true);
                if (clicked(x,y,card,68)) {cfg.map=i;cfg.drill=0;tick();}
            }
            if (button("配置背包    B",477,623,177,61,false,false,18)) return "bag";
            if (button("变异技能    Z",671,623,175,61,false,false,18) || k[90]) return "strains";
            if (button("进入战场       ENTER",864,623,378,61,false,true,23)||k[13]||k[32]) return "start";
            arrow(1206,654,BLACK);arrow(1214,654,BLACK);
            return "";
        }
        private function mapKeys(k:Vector.<Boolean>,vertical:Boolean=true):void {
            var total:int=Settings.MAPS.length;
            for (var i:int=0;i<total;i++) if (k[49+i] || k[97+i]) {activeMap=i;tick();}
            if (k[37] || k[39]) {activeMap=(activeMap+(k[37]?total-1:1))%total;tick();}
            if (vertical && (k[38] || k[40])) {
                activeMap=activeMap<4?Math.min(activeMap+4,total-1):activeMap-4;tick();
            }
        }

        // Four columns fit a 16:9 photograph plus name and landmark strip.
        // Keep the numbers stable when maps are added to an existing save.
        private function maps():String {
            var total:int=Settings.MAPS.length;
            darkPage();navTitle("选择作战区域","MAP SELECT     /     "+two(total));
            if (button("返回    ESC",1105,27,139,38) || mouse.taps[27]) return "lobby";
            mapKeys(mouse.taps);
            for (var i:int=0;i<total;i++) {
                var x:Number=37+305*(i%4),y:Number=112+244*int(i/4);
                var over:Boolean=within(x,y,291,222);
                if (clicked(x,y,291,222)) {activeMap=i;tick();}
                var pick:Boolean=i==activeMap;
                var accent:uint=pick?GOLD:over?AQUA:EDGE;
                box(x,y,291,222,pick?0x20394c:over?0x1a3042:NAVY);
                image(Art.level(i),x,y,291,164);
                shade(x,y,291,55,BLACK,BLACK,.46,0,Math.PI*.5);
                shade(x,y+96,291,68,BLACK,BLACK,0,.85,Math.PI*.5);
                keyCap(String(i+1),x+13,y+13,25,pick?GOLD:WHITE);
                if (i==cfg.map) {
                    box(x+222,y+12,56,24,BLACK,.85);
                    label("当前",x+250,y+14,14,AQUA,"center");
                }
                label(Settings.TITLES[i],x+15,y+129,23,pick?GOLD:WHITE,"left",246,1,true);
                label(Settings.DESCRIPTIONS[i],x+15,y+181,15,pick?WHITE:FROST);
                border(x,y,291,222,accent,1,pick?2:1);
                if (pick) {
                    box(x,y+219,291,3,GOLD);
                    poly([x+274,y+222,x+291,y+205,x+291,y+222],GOLD);
                }
            }
            line(37,606,1244,606,EDGE);
            label(Settings.TITLES[activeMap],38,628,24,GOLD);
            label(Settings.TIPS[activeMap],170,633,17,WHITE,"left",765);
            label("方向键或数字 1 至 "+total+" 选图    ·    Enter 确认",38,666,15,MUTED);
            if (button("确认地图",988,628,256,56,false,true,20) || mouse.taps[13]) {
                cfg.map=activeMap;cfg.drill=0;return "lobby";
            }
            return "";
        }
        private function pauseScreen():String {
            box(0,0,1280,720,BLACK,.67);
            poly([412,89,878,89,878,608,851,635,412,635],NAVY,.97);
            box(412,88,466,4,GOLD);
            label("战斗暂停",460,134,35,WHITE);
            if (button("控制台   F3",696,135,134,38,local.enabled,false,15) || mouse.taps[114]) return "console";
            label(Settings.TITLES[cfg.map]+"     /     "+Settings.MODES[cfg.mode],460,192,16,FROST);
            if (button("继续战斗    ESC",460,247,370,58,false,true,21) || mouse.taps[27] || mouse.taps[13]) return "play";
            if (button("对局设置    F2",460,319,370,55)||mouse.taps[75]||mouse.taps[113]) return "options";
            if (!game.me.infected && !game.me.hero && game.me.active) {
                if (button("调整背包    B",460,389,370,55)||mouse.taps[66]) return "bag";
            } else label("当前形态无法更换背包",645,407,16,MUTED,"center");
            if (button("返回大厅",460,459,370,55)) return "lobby";
            if (button("退出游戏",460,529,370,55)) return "exit";
            return "";
        }
        private var drag:int=-1,rulePage:Boolean=false;
        private static const KNOBS:Array=["鼠标灵敏度","开镜灵敏度","音效音量","护盾持续","开启间隔","每次感染","开局变异体"];
        private function slider(i:int,y:Number):void {
            var x:Number=242,w:Number=238;
            var low:Number=[.1,.1,0,1,1,0,1][i],hi:Number=[4,4,1,5,90,100,cfg.count-1][i];
            var value:Number=[cfg.sensitivity,cfg.scope,cfg.vol,cfg.ward,cfg.interval,cfg.bonus,cfg.starters][i];
            var hover:Boolean=within(x-7,y-2,w+14,39);
            var direction:int=0;
            if (button("−",187,y,35,35)) direction=-1;
            if (button("+",558,y,35,35)) direction=1;
            if (mouse.wheel && hover) direction=-mouse.wheel;
            if (mouse.taps[1] && hover) drag=i;
            if (drag==i || direction) {
                var next:Number=direction ? value+direction*(i>=3?1:.05) : low+(hi-low)*(mouse.mx-x)/w;
                value=Math.round(Math.max(low,Math.min(hi,next))*100)/100;
                if (i==0) cfg.sensitivity=value;
                else if (i==1) cfg.scope=value;
                else if (i==2) cfg.vol=value;
                else {
                    value=Math.round(value);
                    if (i==3) cfg.ward=value;
                    else if (i==4) cfg.interval=value;
                    else if (i==5) cfg.bonus=value;
                    else cfg.starters=value;
                    cfg.checkRules();
                    if (i==4) value=cfg.interval;
                }
                if (!mouse.held[1]) drag=-1;
                if (direction || mouse.released[1]) tick();
            }
            var d:Number=w*(value-low)/(hi-low),accent:uint=hover || drag==i ? WHITE : GOLD;
            label(KNOBS[i],62,y+7,16,FROST);
            box(x,y+15,w,5,EDGE);box(x,y+15,d,5,accent);
            if (i<2) box(x+w*.9/3.9,y+24,1,4,MUTED);
            disk(x+d,y+17.5,7,accent);
            disk(x+d,y+17.5,3,NAVY);
            var unit:String=i>=3 ? (i==6?value+" 人":i==5?"+"+value+"%":value+" 秒") : (i==2 ? Math.round(value*100)+"%" : value.toFixed(2)+"×");
            label(unit,546,y+7,16,WHITE,"right",61);
        }
        private function mutationRules():void {
            label("母体护盾与攻击力",62,128,21,WHITE);
            if (button("恢复默认",464,122,129,32,false,false,14)) {
                cfg.resetRules();drag=-1;tick();
            }
            slider(3,178);slider(4,235);
            label("开启时开始冷却，下一次开盾时应用调整。",62,291,15,MUTED);
            label("只限母体    /    减伤 50%    /    进化和复活保留冷却",62,318,15,AQUA);
            line(62,358,592,358,EDGE);
            slider(5,386);
            label(cfg.mode==1?"每次感染提高攻击力。可按变英雄时的幸存人数选择加成。":"每感染一人提高人类攻击力，击杀不加，上限 250%。",62,441,15,MUTED);
            label("100%  →  "+(100+cfg.bonus)+"%",62,475,25,GOLD,"left",184);
            if (cfg.mode==1) {
                var people:int=cfg.count-cfg.starters;
                var alive:int=cfg.heroShortfall ? 0 : people-cfg.heroAfter();
                var first:int=cfg.minimumBonus(people);
                var second:int=cfg.minimumBonus(people,100,2);
                if (first<0) label("至少需 3 名人类开局",588,478,17,ORANGE,"right",316);
                else if (alive>=2 || alive==1 && second<0)
                    label("感染 "+cfg.heroAfter()+" 人，余 "+alive+" 人时可变英雄",588,478,17,AQUA,"right",316);
                else {
                    if (alive==0) {
                        if (button("余 1 人   +"+first+"%",258,472,157,40,false,true,15)) {
                            cfg.bonus=first;drag=-1;tick();
                        }
                    } else label("余 1 人可变英雄",337,480,15,AQUA,"center",155);
                    if (second>0 && button("余 2 人   +"+second+"%",430,472,162,40,false,false,15)) {
                        cfg.bonus=second;drag=-1;tick();
                    }
                }
            }
            slider(6,534);
            label("变异体配合",667,128,21,WHITE);
            cfg.coordination=row("协作程度",667,178,["各自追击","就近配合","协同围猎"],cfg.coordination,466,40);
            label(["各选目标，自行追击。","只配合 6 米内看得见的同伴。","分配追击目标，从不同方向包抄。"][cfg.coordination],751,239,16,AQUA);
            cfg.hunter=row("个人难度",667,292,Settings.HUNTERS,cfg.hunter,466,40);
            label(Settings.HUNTS[cfg.hunter],751,354,15,MUTED);
            line(667,401,1217,401,EDGE);
            cfg.squad=1+row("人类小队",667,424,["1 人","2 人","3 人","4 人"],cfg.squad-1,466,40);
            label(cfg.squad==1?"各自守点，不安排随行队友。":"按住 M 选点，按 G 可叫 "+(cfg.squad-1)+" 名队友。上限含你本人。",667,478,15,AQUA);
            label("下回合 "+(cfg.count-cfg.starters)+" 名人类 对 "+cfg.starters+" 名变异体，含 1 名母体。",667,514,16,FROST);
            var info:String=cfg.overrun ? cfg.pressureHint : "第 15 秒原地变身，开局不增加攻击力。";
            var alert:Boolean=cfg.overrun;
            if (cfg.mode==1) {
                if (game && game.started && game.over<=0) {
                    var left:int=cfg.heroAfter(game.strength);
                    alert=left<0 || left>=game.humans;
                    info=left==0 ? "当前攻击力已满，幸存者可按 E 变身。" :
                        alert ? "当前回合  ·  按现有攻击力与人数，幸存者无法变英雄。" :
                        "当前回合  ·  再有 "+left+" 人被感染，攻击力达到 250%。";
                } else if (cfg.heroShortfall) {
                    alert=true;
                    info=cfg.bonus==0 ? "感染加成已关闭，攻击力将保持 100%。" :
                        "需感染 "+cfg.heroAfter()+" 人，当前配置无法解锁英雄。";
                }
            }
            label(info,667,548,16,alert ? ORANGE : MUTED,"left",535);
        }
        private function options():String {
            darkPage();navTitle("对局设置","F2      /      键鼠、画面与本地对局");
            var k:Vector.<Boolean>=mouse.taps;
            var i:int,x:Number,y:Number;
            if (mouse.focusLost) drag=-1;
            mapKeys(k,false);
            if (k[38] || k[40]) {cfg.hunter=(cfg.hunter+(k[38]?1:2))%3;tick();}
            if (k[189] || k[187] || k[109] || k[107]) {
                cfg.sensitivity=Settings.speed(cfg.sensitivity+(k[189] || k[109] ? -.05 : .05));tick();
            }
            label(game ? "对局已暂停" : "本地单人",1242,39,16,AQUA,"right");
            box(36,111,586,485,NAVY,.97);box(642,111,602,485,NAVY,.97);
            box(36,111,4,48,GOLD);box(642,111,4,48,GOLD);
            if (button("控制台   F3",990,27,128,40,local.enabled,false,15)||k[114]) return "console";
            if (button("常规设置",660,27,138,40,!rulePage,false,16)) {rulePage=false;drag=-1;tick();}
            if (button("变异规则    Tab",806,27,176,40,rulePage,false,16)) {rulePage=true;drag=-1;tick();}
            if (k[9]) {rulePage=!rulePage;drag=-1;tick();changed=true;}
            if (rulePage) mutationRules();
            else {
            label("操作与音画",62,128,21,WHITE);
            if (button("重置灵敏度",464,122,129,32,false,false,14)) {
                cfg.sensitivity=cfg.scope=1;drag=-1;tick();
            }
            for (i=0;i<3;i++) slider(i,177+i*57);
            label("滚轮微调    ·    战斗中按 − / + 调整当前视角灵敏度",62,349,14,MUTED,"left",520);
            line(62,383,592,383,EDGE);
            cfg.effects=row("镜头动效",62,401,["关闭","开启"],int(cfg.effects),447,39)==1;
            cfg.voice=row("英文播报",62,460,["关闭","开启"],int(cfg.voice),447,39)==1;
            cfg.highDetail=row("画面细节",62,519,["流畅","精细"],int(cfg.highDetail),447,39)==1;

            label("作战区域",667,128,21,WHITE);
            label("数字键 1 – "+Settings.MAPS.length+"    /    点击预览",1217,133,14,MUTED,"right");
            for (i=0;i<Settings.MAPS.length;i++) {
                x=668+139*(i%4);y=170+113*int(i/4);
                var hover:Boolean=within(x,y,131,100);
                if (clicked(x,y,131,100)) {activeMap=i;tick();}
                var current:Boolean=i==activeMap;
                crop(Art.level(i),x,y,131,100);
                if (!current && !hover) box(x,y,131,100,BLACK,.23);
                shade(x,y+37,131,63,BLACK,BLACK,.04,.98,Math.PI*.5);
                label(Settings.TITLES[i],x+10,y+70,16,current?GOLD:WHITE,"left",114,1,true);
                keyCap(String(i+1),x+8,y+8,22,current?GOLD:WHITE);
                if (cfg.map==i) {
                    box(x+80,y+8,43,21,BLACK,.88);
                    label("当前",x+101,y+10,13,AQUA,"center");
                }
                border(x,y,131,100,current?GOLD:hover?WHITE:EDGE,1,current?2:1);
            }
            line(667,405,1217,405,EDGE);
            cfg.hunter=row("变异体 AI",667,421,Settings.HUNTERS,cfg.hunter,466,39);
            label(Settings.HUNTS[cfg.hunter],751,467,14,MUTED);
            cfg.difficulty=row("队友武器",667,506,Settings.LEVELS,cfg.difficulty,466,39);
            label(game ? "武器档位从下一回合生效" : "只影响人类队友的配枪",751,552,14,MUTED);
            }
            var swap:Boolean=activeMap!=cfg.map;
            label(swap ? Settings.TITLES[cfg.map]+"   →   "+Settings.TITLES[activeMap] :
                "当前地图    /    "+Settings.TITLES[cfg.map],38,617,20,swap?GOLD:WHITE);
            label(swap && game ? "确认换图将重新开局并重置本场比分，Esc 保留当前对局" :
                "F11 切换全屏    ·    除地图外，其余调整自动保存在本机",38,656,15,swap&&game?ORANGE:MUTED,"left",650);
            var cancel:Boolean=button(swap?"取消换图    ESC":"返回    ESC",698,622,205,58,false,false,17) || k[27] || k[113] || k[75];
            var ok:Boolean=button(swap ? (game?"换图并重开":"选择地图") : (game?"继续战斗":"确认并返回"),919,622,325,58,false,true,21) || k[13];
            if (cancel || ok) {
                drag=-1;
                if (swap && ok && !cancel) {cfg.map=activeMap;cfg.drill=0;}
                cfg.save();
                if (!game) return "lobby";
                if (cancel) return origin=="pause"?"pause":"play";
                return swap ? "start" : "play";
            }
            return "";
        }
        private function consoleScreen():String {
            var k:Vector.<Boolean>=mouse.taps;
            if (k[27] || k[114]) return prev;
            for each (var code:int in mouse.menuKeys) local.type(game,code);
            if (!game) darkPage();
            else box(0,0,1280,720,BLACK,.67);
            box(213,51,854,620,BLACK,.48);
            poly([222,46,1058,46,1058,634,1034,658,222,658],NAVY,.99);
            shade(222,46,836,97,0x224460,0x102132,.95,.55);
            box(222,46,836,3,GOLD);
            line(258,85,269,94,AQUA,4);line(269,94,258,103,AQUA,4);
            box(273,102,15,4,AQUA);
            label("本地控制台",303,72,31,WHITE,"left",310,1,false,1);
            label("只对本人有效    /    重启游戏后关闭",979,82,15,FROST,"right",393);
            if (button("×",1004,63,37,36,false,false,23)) return prev;
            label(game?"对局已暂停":"进入对局后生效",259,148,15,AQUA);
            label("F3    /    返回",1020,148,14,MUTED,"right");
            for (var i:int=0;i<3;i++) {
                var id:String=LocalConsole.KEYS[i];
                var y:int=179+i*78;
                var hot:Boolean=within(258,y,763,68);
                if (hot && mouse.taps[1]) {local.execute(game,id);tick();}
                var on:Boolean=local.has(id);
                var col:uint=on ? AQUA : hot ? WHITE : MUTED;
                box(258,y,763,68,hot ? 0x27445a : on ? 0x143341 : PANEL);
                if (on) box(258,y,3,68,AQUA);
                keyCap(String(i+1),278,y+23,28,col);
                label(LocalConsole.TITLES[i],326,y+19,22,WHITE);
                label(LocalConsole.NOTES[i],476,y+23,16,FROST,"left",323);
                label(id,857,y+23,16,MUTED,"right",62);
                label(on?"开启":"关闭",882,y+22,16,col);
                box(940,y+23,54,22,on?0x217b80:EDGE);
                box(on?968:944,y+26,22,16,col);
            }
            label("命令行",259,427,17,WHITE);
            label("god on     /     ammo off     /     fly     /     help",1019,429,14,MUTED,"right");
            box(258,458,621,48,BLACK);box(258,504,621,2,local.error?RED:AQUA);
            label(">",275,467,22,AQUA);
            label(local.line+"_",301,468,20,WHITE,"left",557);
            if (button("执行    回车",891,458,130,48)) {local.submit(game);tick();}
            label(local.result || "按 1、2、3 分别切换，也可以输入命令后按回车",
                259,518,15,local.error?RED:GOLD,"left",760);
            line(258,560,1020,560,EDGE);
            if (button("4    全开",258,581,153,49)) {local.execute(game,"all on");tick();}
            if (button("0    全关",425,581,153,49)) {local.execute(game,"reset");tick();}
            if (button("返回    ESC",820,581,201,49,false,true,19)) return prev;
            return "";
        }
        private function pickSlot(index:int):void {
            slot=index;typing=false;search="";
            choose=edit[pending][slot];
            section=int(bank.ids[slot].indexOf(choose)/12);
            changed=true;
        }
        private function slotFor(id:String):int {return "ABCD".indexOf(id.charAt(0));}
        private function armory():String {
            darkPage();
            navTitle("作战背包","LOADOUT     /     240");
            var k:Vector.<Boolean>=mouse.taps;
            var i:int,j:int,x:Number,y:Number,id:String,r:Object,over:Boolean;
            var wasTyping:Boolean=typing;
            if (typing) {
                for each (var key:int in mouse.menuKeys) {
                    if (key==8) search=search.substr(0,Math.max(0,search.length-1));
                    else if (key==27 || key==191) {typing=false;search="";}
                    else if (key==13) {
                        if (bank.items[search] && slotFor(search)>=0) {
                            slot=slotFor(search);edit[pending][slot]=search;pickSlot(slot);tick();
                        }
                    } else if (key>=65 && key<=68) search=String.fromCharCode(key);
                    else if (key>=48 && key<=57 && search.length<4) {
                        if (!search.length) search="ABCD".charAt(slot);
                        search+=String.fromCharCode(key);
                    }
                }
            }
            if (clicked(781,28,294,39) || !wasTyping && k[191]) {typing=true;search="";tick();}
            box(781,28,294,39,BLACK,.77);border(781,28,294,39,typing?GOLD:EDGE);
            label(typing ? "编号   "+search+"_" : "/    输入装备编号   如 A080",796,39,15,typing?GOLD:FROST);
            if (button("返回    ESC",1094,28,150,39) || !wasTyping && k[27]) return game?origin=="pause"?"pause":"play":"lobby";
            for (i=0;i<3;i++) {
                if (button("背包 "+two(i+1),36+i*104,110,98,40,pending==i,false,15)) {
                    pending=i;pickSlot(slot);tick();
                }
            }
            for (i=0;i<4;i++) {
                y=166+110*i;id=edit[pending][i];r=bank.items[id];
                box(36,y,306,100,i==slot?0x243947:within(36,y,306,100)?PANEL:NAVY);
                border(36,y,306,100,i==slot?GOLD:EDGE);
                box(36,y,4,100,i==slot?GOLD:EDGE);
                label((i+1)+"    "+SLOTS[i],53,y+17,14,i==slot?GOLD:MUTED);
                label(r.name,53,y+52,17,WHITE,"left",131);
                image(Art.icon(id),177,y+10,159,76);
                if (clicked(36,y,306,100) || !wasTyping && k[49+i]) {pickSlot(i);tick();}
            }
            var list:Array=bank.ids[slot];
            var pages:int=Math.ceil(list.length/12);
            label(SLOTS[slot],371,113,19,WHITE);
            label(list.length+" 件",478,118,14,FROST);
            var q:int=0;
            if (button("‹",1029,106,39,39,false,false,23) || k[37] || mouse.wheel<0) q=-1;
            if (button("›",1202,106,39,39,false,false,23) || k[39] || mouse.wheel>0) q=1;
            if (q) {section=(section+pages+q)%pages;tick();}
            label(two(section+1)+"   /   "+two(pages),1135,116,17,FROST,"center");
            for (i=0;i<12;i++) {
                j=section*12+i;
                if (j>=list.length) break;
                id=list[j];r=bank.items[id];
                x=373+(i%4)*220;y=166+int(i/4)*132;
                over=within(x,y,210,122);
                var current:Boolean=edit[pending][slot]==id;
                var accent:uint=r.hero?RED:r.gold?GOLD:AQUA;
                shade(x,y,210,122,over||current?0x294057:PANEL,0x0c1823,1,1,Math.PI*.5);
                border(x,y,210,122,current?GOLD:over?AQUA:EDGE,1,current?2:1);
                box(x+1,y+1,2,25,accent);
                label(id,x+11,y+7,12,MUTED);
                if (r.hero || r.gold) label(r.hero?"英雄":"黄金 ×2",x+198,y+7,12,accent,"right");
                image(Art.icon(id),x+22,y+15,166,79);
                label(r.name,x+11,y+94,15,current?GOLD:WHITE,"left",156);
                if (current) label("已选",x+199,y+95,12,GOLD,"right");
                if (over && mouse.taps[1]) {typing=false;edit[pending][slot]=choose=id;tick();}
            }
            r=bank.items[edit[pending][slot]];
            var stats:Object=r.stats;
            var info:String=r.family+"    /    "+r.action;
            if (slot<2) info+="      伤害 "+Math.round(stats.damage*Math.max(1,int(stats.pellets)))+"    弹匣 "+stats.stock+"    换弹 "+Number(stats.reload).toFixed(2)+" s";
            if (slot==2) info+="      重击 "+stats.strong+"    距离 "+Number(stats.reach).toFixed(2)+" m    命中 "+Number(stats.wind).toFixed(2)+" s";
            if (slot==3) {
                if (r.id=="D015" && (button(lowFootball?"K   低威力 342":"K   高威力 1300",1051,604,193,30,false,false,14)
                    || !wasTyping && k[75])) {lowFootball=!lowFootball;tick();}
                var damage:int=lowFootball && stats.alternate_damage ? stats.alternate_damage : stats.damage;
                info=r.family+"    /    "+(damage?"伤害 "+damage:"正面致盲")+
                    "    半径 "+Number(stats.radius).toFixed(1)+" m    "+(stats.from_release?"松开":"脱手")+"后 "+stats.fuse+" s";
            }
            label(r.name,373,572,20,GOLD,"left",310);
            label(info,1243,577,14,FROST,"right",564);
            var detail:String=r.desc;
            if (r.id=="D015") detail="撞地高弹跳    /    所有背包的足球统一采用所选威力";
            if (r.id=="D002") detail="直视最多眩晕 2.4 秒，转身或躲到掩体后可避开";
            if (r.id=="D011") detail="首次爆炸后向侧面弹跳，0.42 秒后再次爆炸，威力为首次的 65%";
            if (r.id=="D016") detail="冰霜减速 2.18 秒，无法穿过墙体";
            label(detail,373,610,15,WHITE,"left",r.id=="D015"?652:839);
            if (button("动作预览    I",37,630,305,56,false,false,18) || !wasTyping && k[73]) return "inspect";
            if (button(beforeGold[pending]?"G   还原配装":"G   黄金套装",789,641,174,51,false,false,17) || !wasTyping && k[71]) {
                if (beforeGold[pending]) {edit[pending]=beforeGold[pending];beforeGold[pending]=null;}
                else {
                    beforeGold[pending]=edit[pending].concat();
                    for (i=0;i<4;i++)
                        if (!bank.items[edit[pending][i]].gold) edit[pending][i]=GOLD_KITS[pending][i];
                }
                pickSlot(slot);tick();
            }
            label("本包黄金 "+bank.pieces(edit[pending])+"/4    ·    全背包备弹 +"+bank.magazines(edit)+" 匣",373,643,16,GOLD,"left",404);
            var moon:int=WeaponSkills.pieces(edit[pending]);
            if (moon) {
                var feature:String=moon==4 ? "双鱼伤害 ×1.72" : moon==3 ? "击杀触发灰烬 4 秒" :
                    moon==2 ? "套装枪械备弹 +1 匣" : "再配一件增加套装备弹";
                label("暗月 "+moon+"/4    ·    "+feature,373,671,14,AQUA,"left",404);
            } else label("每件加一匣，取最高件数    /    同包两件开启幻影",373,671,14,MUTED,"left",404);
            if (button("确认装备    B",984,641,260,51,false,true,18) || !wasTyping && (k[66] || k[13])) {
                cfg.bags=edit;cfg.bag=pending;cfg.lowFootball=lowFootball;cfg.save();
                if (game) game.arms.bagChange();
                return game?origin=="pause"?"pause":"play":"lobby";
            }
            return "";
        }
        private static const PREVIEW_LABELS:Object={aim:"持握",draw:"切出",shoot:"射击",alt:"副动作",
            reload:"装填",power:"重刀",slash:"轻刀","throw":"投掷",nock:"上弦",pull:"蓄力",
            spin:"预热",skill:"技能",zoom:"瞄准",link:"连接",rest:"待机",tip:"箭头",recover:"收势"};
        private function inspector(dt:Number):String {
            var v:ArmoryView=viewer;
            shade(0,0,1280,183,BLACK,BLACK,.97,0,Math.PI*.5);
            shade(0,503,1280,217,BLACK,BLACK,0,.98,Math.PI*.5);
            label(v.item.id,37,34,18,GOLD);
            label(v.item.name,126,23,31,WHITE,"left",522);
            if (button("返回背包    ESC",1043,23,197,44)||mouse.taps[27]||mouse.taps[73]) return "bag";
            if (v.looks.length>1) {
                if (button(v.lookName+"     "+(v.model+1)+" / "+v.looks.length+"     R",706,23,306,44,false,false,16)
                    || mouse.taps[82]) {v.change();tick();}
            }
            if (mouse.taps[32]) v.paused=!v.paused;
            if (mouse.taps[37] || mouse.taps[39]) {
                v.paused=true;
                v.tick((mouse.taps[39]?1:-1)/(v.attack?60:24));
            }
            if (mouse.wheel) v.select(v.index+mouse.wheel);
            if (button(v.speed.toFixed(v.speed==.25?2:1)+" ×    S",1107,612,134,39,false,false,16) || mouse.taps[83]) {
                v.rate=(v.rate+1)%3;tick();
            }
            for (var i:int=0;i<v.clips.length;i++) {
                var caption:String=PREVIEW_LABELS[v.clips[i]];
                if (v.item.id=="C032" && v.clips[i]=="slash") caption="锯击";
                if (button(caption,37+113*i,612,105,39,i==v.index,false,16) || mouse.taps[49+i]) {
                    v.select(i);tick();
                }
            }
            if (!v.paused) v.tick(dt*v.speed);
            if (v.attack) {
                if (button("命中帧    H",939,612,149,39,false,false,16) || mouse.taps[72]) v.stopAtHit();
                var text:String=v.motor?"预热 0.60 秒    /    每秒 8 次":"命中  "+v.contact.toFixed(3)+" s    /    周期  "+v.period.toFixed(3)+" s";
                label(text+"    /    距离  "+v.reach.toFixed(2)+" m",38,75,16,FROST,"left",640,.95,true);
                var x:Number=39,y:Number=588,width:Number=1199;
                var at:Number=v.age/v.period,mark:Number=v.contact/v.period;
                box(x,y,width,3,EDGE,.92);
                box(x,y,width*at,3,at>=mark?AQUA:GOLD);
                for (i=0;i<(v.motor?8:1);i++) {
                    var point:Number=x+width*(mark+(v.motor?i*v.item.stats.period/v.period:0));
                    line(point,y-7,point,y+6,GOLD,2);
                }
                disk(x+width*at,y+1,5,WHITE);
                if (v.pair) label(v.second?"左手":"右手",37,551,15,GOLD,"left",90,1,true);
            }
            label("空格 "+(v.paused?"继续":"暂停")+"      方向键 逐帧      滚轮 切换动作      S 播放速度",37,675,15,FROST);
            label("FRAME    "+(1+int(v.frame))+"    /    "+v.item.frames,1243,675,15,GOLD,"right",361);
            return "";
        }
        private function strains():String {
            darkPage();navTitle("变异技能","MUTATION    /    普通变异体");
            var info:Array=["持续 3 秒，冷却 30 秒","潜行 1.4 秒，加速 3 秒","立即恢复 950 生命","解除减速，快速脱身","减速附近人类"];
            for (var i:int=0;i<Settings.STRAIN_SLOTS.length;i++) {
                var x:Number=66+392*(i%3)+(i<3?0:196),y:Number=146+173*int(i/3);
                var id:int=Settings.STRAIN_SLOTS[i];
                var active:Boolean=cfg.strain==id;
                box(x,y,361,150,active?0x2b3c48:PANEL);
                border(x,y,361,150,active?GOLD:EDGE);
                label(two(i+1),x+25,y+17,16,active?GOLD:MUTED);
                label(Settings.STRAINS[id],x+25,y+49,26,WHITE);label(info[i],x+25,y+99,16,FROST);
                label((3000+(cfg.enhance?1000:0))+" HP",x+334,y+49,20,RED,"right");
                if (clicked(x,y,361,150)||mouse.taps[49+i]) {cfg.strain=id;tick();}
            }
            cfg.enhance=row("强化",66,533,["关闭","生命 +1000"],int(cfg.enhance),302,41)==1;
            label("普通变异体按 F 加速 3 秒并触发所选技能，冷却 30 秒。母体开盾仅减伤 50%。",66,615,16,FROST);
            if (button("确认    ENTER",900,593,310,60,false,true,20)||mouse.taps[13]||mouse.taps[27]||mouse.taps[90]) {
                cfg.save();return "lobby";
            }
            return "";
        }
    }
}

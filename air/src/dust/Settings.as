package dust {
    import flash.net.SharedObject;
    public final class Settings {
        public static const VERSION:String="0.10.0";
        public static const MAPS:Array=["harbor","pass","quarry","city","depot","fort","astrolabe","aurora"];
        public static const TITLES:Array=["赤湾船坞","白砾关城","雾岭矿场","星井古城","沙港货场","日灼要塞","风蚀星台","极光隔离站"];
        public static const DESCRIPTIONS:Array=[
            "岸桥 · 货柜 · 三段登舰","瞭望塔 · 城墙 · 侧门","矿道 · 栈桥 · 落差",
            "井口 · 环廊 · 石拱","货台 · 长廊 · 跳台","外墙 · 斜坡 · 中庭","星仪 · 孤塔 · 双门桥",
            "雪岭 · 风机 · 观测廊桥"];
        public static const TIPS:Array=[
            "从海关木箱上屋顶，或在船尾收腿跳上甲板。",
            "先用三连跳上关栈，再从西侧跳到检货廊。",
            "排水房的窄箱要对准中线，起重机的高箱要空中收腿。",
            "织坊货梯适合起步，换走钟楼要学会收腿。",
            "沿墙跳过踏板，落稳再转向，前方的高箱需要收腿。",
            "从南广场起跳，踩过双箱后提防东街的转角。",
            "南望台守箱口，孤塔守北梯。东藏馆可以跳到彩棚。",
            "看守北廊的西侧楼梯，或者收腿跳上东实验楼。"];
        // Saved strain indices remain stable across older trial builds.
        public static const STRAINS:Array=["加速","潜行","再生","加速","突围","束缚"];
        public static const STRAIN_SLOTS:Array=[0,1,2,4,5];
        public static const ROUNDS:Array=[5,7,13];
        public static const SIDES:Array=["人类","母体","随机"];
        public static const LEVELS:Array=["基础","标准","精英"];
        public static const HUNTERS:Array=["简单","标准","困难"];
        public static const HUNTS:Array=[
            "正面追击为主，出爪后恢复较慢",
            "寻找落单目标，预判走位出爪",
            "拦截走位，侧移避剑，出爪后较快恢复"];
        public static const MODES:Array=["终极变异","经典变异","跳箱训练","近战对练"];
        public var map:int=0,mode:int=0,count:int=16,rounds:int=7,side:int=0,difficulty:int=1,hunter:int=1;
        public var squad:int=2;
        public var bag:int=0,drill:int=0,strain:int=0;
        public var ward:int=3,interval:int=30,bonus:int=25,coordination:int=0,starters:int=6;
        // In classic a defender must still be human when the bar fills.
        // Keep manual room choices intact, even when a hero is unreachable.
        public function heroAfter(strength:int=100):int {
            return strength>=250 ? 0 : bonus>0 ? Math.ceil((250-strength)/bonus) : -1;
        }
        public function minimumBonus(humans:int,strength:int=100,keep:int=1):int {
            if (strength>=250) return 0;
            if (keep<1 || humans<=keep) return -1;
            var n:int=Math.ceil((250-strength)/(humans-keep));
            return n<=100 ? n : -1;
        }
        public function get heroShortfall():Boolean {
            return mode==1 && (bonus<=0 || heroAfter()>=count-starters);
        }
        public function get lobbyAdvice():String {
            if (heroShortfall) {
                var n:int=minimumBonus(count-starters);
                if (n>0) return "本局无法变英雄。按 F2 将每次感染调到 +"+n+"% 或更高。";
                return "本局无法变英雄。请增加人类人数或减少变异体。";
            }
            if (overrun) return pressureHint;
            if (mode==1) return "累计感染 "+heroAfter()+" 人，幸存者按 E 可变身英雄";
            return "";
        }
        public function get warn():Boolean {return overrun || heroShortfall;}
        public function get overrun():Boolean {return count-starters<=Math.max(2,int(count*.2));}
        public function get pressureHint():String {
            return "仅剩 "+(count-starters)+" 名人类，容易被迅速感染。可减少开局变异体。";
        }
        public function resetRules():void {ward=3;interval=30;bonus=25;coordination=0;starters=6;squad=2;}
        public function checkRules():void {
            ward=Math.min(5,Math.max(1,ward));
            interval=Math.min(90,Math.max(ward,interval));
            bonus=Math.min(100,Math.max(0,bonus));
            squad=Math.min(4,Math.max(1,squad));
            coordination=Math.min(2,Math.max(0,coordination));
            starters=Math.min(count-1,Math.max(1,starters));
        }
        public var serum:Boolean=true,infect:Boolean=false,voice:Boolean=true,effects:Boolean=true;
        public var vol:Number=.74,sensitivity:Number=1,scope:Number=1,enhance:Boolean=false,highDetail:Boolean=true;
        private static const DEFAULTS:Array=[["A080","B006","C002","D009"],["A113","B036","C012","D016"],["A009","B003","C032","D010"]];
        public var lowFootball:Boolean=false;
        public var bags:Array=[DEFAULTS[0].concat(),DEFAULTS[1].concat(),DEFAULTS[2].concat()];
        public var times:Object={},guide:int=1;
        private var so:SharedObject;
        private static const SAVED:Array=["map","mode","count","rounds","side","difficulty","hunter","scope","bag","serum","infect","voice","effects","vol","sensitivity","bags","strain","enhance","highDetail","ward","interval","bonus","coordination","starters","squad","lowFootball","times","guide"];
        public function Settings(persist:Boolean=true,shared:Boolean=false) {
            if (!persist) return;
            try {
                // The launcher supplies a dedicated save directory. A stable
                // scope follows the user between different extraction paths.
                so=shared ? SharedObject.getLocal("Dustline9","/") : SharedObject.getLocal("Dustline9");
                if (!so && shared) so=SharedObject.getLocal("Dustline9");
                var d:Object=so.data;
                if (d.version==1) for each (var k:String in SAVED) if (d.hasOwnProperty(k)) this[k]=d[k];
            } catch (e:Error) {trace("Local preferences unavailable",e);}
        }
        public static function speed(x:Number):Number {
            if (!isFinite(x)) return 1;
            return Math.min(4,Math.max(.1,Math.round(x*100)*.01));
        }
        public function validate(bank:Archive):void {
            if (!times || times is Array || times is String || times is Number || times is Boolean) times={};
            if (guide<0 || guide>2) guide=1;
            map=Math.min(MAPS.length-1,Math.max(map,0));mode=Math.min(3,Math.max(mode,0));
            if (count!=12) count=16;
            if (ROUNDS.indexOf(rounds)<0) rounds=7;
            bag=Math.min(2,Math.max(0,bag));side=Math.min(2,Math.max(0,side));
            difficulty=Math.min(2,Math.max(0,difficulty));
            hunter=Math.min(2,Math.max(0,hunter));
            if (STRAIN_SLOTS.indexOf(strain)<0) strain=0;
            checkRules();
            sensitivity=speed(sensitivity);scope=speed(scope);
            vol=isFinite(vol) ? Math.min(1,Math.max(0,vol)) : .74;
            // Always copy into fresh arrays. A corrupt or older local save
            // may omit a bag, share its slots, or reference retired IDs.
            var restored:Array=[];
            for (var b:int=0;b<3;b++) {
                var bagSlots:Array=bags && bags[b] is Array ? bags[b] as Array : [];
                var valid:Array=[];
                for (var k:int=0;k<4;k++) {
                    var id:String=bagSlots[k] is String ? bagSlots[k] : "";
                    if (bank.ids[k].indexOf(id)<0) id=DEFAULTS[b][k];
                    valid.push(bank.ids[k].indexOf(id)>=0 ? id : bank.ids[k][0]);
                }
                restored.push(valid);
            }
            bags=restored;
        }
        public function save():void {
            if (!so) return;
            try {
                so.data.version=1;
                for each (var k:String in SAVED) so.data[k]=this[k];
                so.flush();
            } catch (e:Error) {trace("Local save unavailable",e);}
        }
        public function get kit():Array {return bags[bag];}
    }
}

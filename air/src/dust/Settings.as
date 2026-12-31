package dust {
    import flash.net.SharedObject;
    public final class Settings {
        public static const MAPS:Array=["harbor","pass","quarry","city","depot","fort"];
        public static const TITLES:Array=["赤湾船坞","白砾关城","雾岭矿场","星井古城","沙港货场","日灼要塞"];
        public static const DESCRIPTIONS:Array=[
            "岸桥 · 货柜 · 三段登舰","瞭望塔 · 城墙 · 侧门","矿道 · 栈桥 · 落差",
            "井口 · 环廊 · 石拱","货台 · 长廊 · 跳台","外墙 · 斜坡 · 中庭"];
        public static const ROUNDS:Array=[5,7,13];
        public static const SIDES:Array=["人类","母体","随机"];
        public static const LEVELS:Array=["基础","标准","精英"];
        public static const MODES:Array=["终极变异","经典变异","跳箱训练","近战对练"];
        public var map:int=0,mode:int=0,count:int=16,rounds:int=7,side:int=0,difficulty:int=1;
        public var bag:int=0,drill:int=0,strain:int=0;
        public var serum:Boolean=true,infect:Boolean=false,voice:Boolean=true,effects:Boolean=true;
        public var vol:Number=.74,sensitivity:Number=1,enhance:Boolean=true,highDetail:Boolean=true;
        public var bags:Array=[["A080","B006","C002","D009"],["A113","B036","C012","D016"],["A009","B003","C032","D010"]];
        private var so:SharedObject;
        private static const SAVED:Array=["map","mode","count","rounds","side","difficulty","bag","serum","infect","voice","effects","vol","sensitivity","bags","strain","enhance","highDetail"];
        public function Settings() {
            try {
                so=SharedObject.getLocal("Dustline9");
                var d:Object=so.data;
                if (d.version==1) for each (var k:String in SAVED) if (d.hasOwnProperty(k)) this[k]=d[k];
            } catch (e:Error) {trace("Local preferences unavailable",e);}
        }
        public function validate(bank:Archive):void {
            map=Math.min(MAPS.length-1,Math.max(map,0));mode=Math.min(3,Math.max(mode,0));
            if (count!=12) count=16;
            if (ROUNDS.indexOf(rounds)<0) rounds=7;
            bag=Math.min(2,Math.max(0,bag));side=Math.min(2,Math.max(0,side));
            difficulty=Math.min(2,Math.max(0,difficulty));
            for (var b:int=0;b<3;b++) for (var k:int=0;k<4;k++) {
                if (bank.ids[k].indexOf(bags[b][k])<0) bags[b][k]=bank.ids[k][0];
            }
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

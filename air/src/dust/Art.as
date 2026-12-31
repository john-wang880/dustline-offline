package dust {
    import flash.display.*;
    import flash.text.Font;
    import flash.geom.Rectangle;
    import flash.geom.Point;

    public final class Art {
        [Embed(source="../../assets/dust.ttf",fontName="Dust",mimeType="application/x-font-truetype",embedAsCFF="false")]
        private static const Type:Class;
        [Embed(source="../../../combat_art/finish.png")] private static const Seal:Class;
        [Embed(source="../../../locker_assets/atlas.png")] private static const Sheet:Class;
        [Embed(source="../../../arenas/harbor.jpg")] private static const Harbor:Class;
        [Embed(source="../../../arenas/pass.jpg")] private static const Pass:Class;
        [Embed(source="../../../arenas/quarry.jpg")] private static const Quarry:Class;
        [Embed(source="../../../arenas/city.jpg")] private static const City:Class;
        [Embed(source="../../../arenas/depot.jpg")] private static const Depot:Class;
        [Embed(source="../../../arenas/fort.jpg")] private static const Fort:Class;
        [Embed(source="../../../arenas/astrolabe.jpg")] private static const Astrolabe:Class;

        [Embed(source="../../../arenas/aurora.jpg")] private static const Aurora:Class;
        private static var maps:Array=[Harbor,Pass,Quarry,City,Depot,Fort,Astrolabe,Aurora];
        private static var sheets:Array=[],imageCache:Object={};
        private static var atlas:BitmapData,medal:BitmapData;
        public static function fonts():void {Font.registerFont(Type);}
        public static function level(id:int):BitmapData {
            if (!sheets[id]) {var make:Class=maps[id];sheets[id]=new make().bitmapData;}
            return sheets[id];
        }
        public static function icon(key:String):BitmapData {
            var slot:int="ABCD".indexOf(key.charAt(0));
            if (slot<0) return null;
            if (!imageCache[key]) {
                if (!atlas) atlas=new Sheet().bitmapData;
                var k:int=int(key.substring(1))-1+int([0,142,181,221][slot]);
                var bmp:BitmapData=new BitmapData(300,144,true,0);
                bmp.copyPixels(atlas,new Rectangle(k%12*300,int(k/12)*144,300,144),new Point());
                imageCache[key]=bmp;
            }
            return imageCache[key];
        }
        public static function get seal():BitmapData {
            if (!medal) medal=new Seal().bitmapData;
            return medal;
        }
    }
}

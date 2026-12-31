package dust {
    import flash.display.*;
    import flash.text.*;
    import flash.geom.*;
    import flash.filters.DropShadowFilter;

    /** Retained text fields, immediate geometry. All measurements refer to
     * 1280 x 720 stage pixels, independently of the native window dimensions. */
    public class Ink extends Sprite {
        public static const WHITE:uint=0xf3f7fc,FROST:uint=0xc3d5e3,MUTED:uint=0x88a5bb;
        public static const GOLD:uint=0xffc655,ORANGE:uint=0xff9446,RED:uint=0xff6455;
        public static const AQUA:uint=0x61e4ed,GREEN:uint=0x92f6bd,SKY:uint=0x6cb7ff;
        public static const BLACK:uint=0x060f19,NAVY:uint=0x0e1c2a,PANEL:uint=0x142739,EDGE:uint=0x385164;
        protected var g:Graphics;
        protected var mouse:Controls;
        private var words:Vector.<TextField>=new Vector.<TextField>();
        private var formats:Object={},ids:Array=[],sh:Array=[];
        private var n:int=0;
        private var soft:Array=[new DropShadowFilter(1.3,90,0x040913,.92,2.5,2.5,2,1)];
        public function Ink(c:Controls) {
            mouse=c;g=graphics;mouseEnabled=mouseChildren=false;
        }
        public function begin():void {n=0;g.clear();visible=true;}
        public function end():void {
            while (n<words.length && words[n].visible) words[n++].visible=false;
        }
        public function label(text:*,x:Number,y:Number,size:int=16,color:uint=0xf3f7fc,
                              align:String="left",maxWidth:Number=900,alpha:Number=1,shadow:Boolean=false,
                              spacing:Number=0,slant:Boolean=false):TextField {
            var f:TextField;
            if (n==words.length) {
                f=new TextField();
                f.embedFonts=true;f.autoSize=TextFieldAutoSize.LEFT;
                f.selectable=f.mouseEnabled=f.multiline=f.wordWrap=false;
                f.antiAliasType=AntiAliasType.ADVANCED;
                words.push(f);addChild(f);
            } else f=words[n];
            var key:String=size+"-"+color+"-"+spacing;
            var txt:String=String(text);
            if (ids[n]!=key) {
                if (!formats[key]) {
                    var style:TextFormat=new TextFormat("Dust",size,color);
                    style.letterSpacing=spacing;
                    formats[key]=style;
                }
                f.defaultTextFormat=formats[key];f.text=txt;
                f.setTextFormat(formats[key]);ids[n]=key;
            } else if (f.text!=txt) f.text=txt;
            if (sh[n]!==shadow) {f.filters=shadow?soft:[];sh[n]=shadow;}
            f.visible=true;f.alpha=Math.min(1,Math.max(0,alpha));
            var w:Number=f.textWidth,scale:Number=Math.min(1,maxWidth/Math.max(w,1));
            var px:Number=Math.round(x-(align=="center"?w*scale*.5:align=="right"?w*scale:0)-2);
            var py:Number=Math.round(y-2-size*.20);
            if (slant || f.transform.matrix.c!=0) f.transform.matrix=new Matrix(scale,0,slant?-.16:0,1,px+(slant?size*.14:0),py);
            else {f.scaleX=scale;f.x=px;f.y=py;}
            n++;
            return f;
        }
        public function box(x:Number,y:Number,w:Number,h:Number,col:uint,alpha:Number=1):void {
            if (w<=0 || h<=0 || alpha<=0) return;
            g.lineStyle();g.beginFill(col,alpha);g.drawRect(x,y,w,h);g.endFill();
        }
        public function border(x:Number,y:Number,w:Number,h:Number,col:uint,alpha:Number=1,weight:Number=1):void {
            g.lineStyle(weight,col,alpha,true);g.drawRect(x,y,w,h);g.lineStyle();
        }
        public function disk(x:Number,y:Number,r:Number,col:uint,alpha:Number=1):void {
            if (r<=0 || alpha<=0) return;
            g.lineStyle();g.beginFill(col,alpha);g.drawCircle(x,y,r);g.endFill();
        }
        public function halo(x:Number,y:Number,r:Number,core:uint,rim:uint,a:Number):void {
            if (a<=0 || r<=0) return;
            var m:Matrix=new Matrix();m.createGradientBox(2*r,2*r,0,x-r,y-r);
            g.lineStyle();g.beginGradientFill(GradientType.RADIAL,[core,rim,rim],[a,a*.51,0],[0,113,255],m);
            g.drawCircle(x,y,r);g.endFill();
        }
        public function ring(x:Number,y:Number,r:Number,col:uint,weight:Number=1,alpha:Number=1):void {
            g.lineStyle(weight,col,alpha);g.drawCircle(x,y,r);g.lineStyle();
        }
        public function line(x:Number,y:Number,xx:Number,yy:Number,col:uint,w:Number=1,a:Number=1):void {
            if (a<=0) return;
            g.lineStyle(w,col,a,false,"normal","none");g.moveTo(x,y);g.lineTo(xx,yy);g.lineStyle();
        }
        public function poly(points:Array,col:uint,alpha:Number=1):void {
            if (alpha<=0) return;
            g.lineStyle();g.beginFill(col,alpha);g.moveTo(points[0],points[1]);
            for (var k:int=2;k<points.length;k+=2) g.lineTo(points[k],points[k+1]);
            g.lineTo(points[0],points[1]);g.endFill();
        }
        public function plate(x:Number,y:Number,w:Number,h:Number,col:uint,a:Number=1,skew:Number=9):void {
            poly([x+skew,y,x+w+skew,y,x+w,y+h,x,y+h],col,a);
        }
        public function shade(x:Number,y:Number,w:Number,h:Number,c0:uint,c1:uint,a0:Number,a1:Number,angle:Number=0):void {
            var matr:Matrix=new Matrix();matr.createGradientBox(w,h,angle,x,y);
            g.lineStyle();g.beginGradientFill(GradientType.LINEAR,[c0,c1],[a0,a1],[0,255],matr);
            g.drawRect(x,y,w,h);g.endFill();
        }
        public function image(bmp:BitmapData,x:Number,y:Number,w:Number,h:Number):void {
            if (!bmp || w<=0 || h<=0) return;
            var mat:Matrix=new Matrix(w/bmp.width,0,0,h/bmp.height,x,y);
            g.lineStyle();g.beginBitmapFill(bmp,mat,false,true);g.drawRect(x,y,w,h);g.endFill();
        }
        public function slice(bmp:BitmapData,mat:Matrix,x:Number,y:Number,w:Number,h:Number):void {
            g.lineStyle();g.beginBitmapFill(bmp,mat,false,true);g.drawRect(x,y,w,h);g.endFill();
        }
        public function crop(bmp:BitmapData,x:Number,y:Number,w:Number,h:Number):void {
            if (!bmp || w<=0 || h<=0) return;
            var k:Number=Math.max(w/bmp.width,h/bmp.height);
            var m:Matrix=new Matrix(k,0,0,k,x+(w-k*bmp.width)*.5,y+(h-k*bmp.height)*.5);
            g.lineStyle();g.beginBitmapFill(bmp,m,false,true);g.drawRect(x,y,w,h);g.endFill();
        }
        public function within(x:Number,y:Number,w:Number,h:Number):Boolean {
            return mouse.mx>=x && mouse.my>=y && mouse.mx<x+w && mouse.my<y+h;
        }
        public function clicked(x:Number,y:Number,w:Number,h:Number):Boolean {
            return mouse.taps[1] && within(x,y,w,h);
        }
        public function logo(x:Number,y:Number,scale:Number,col:uint):void {
            for (var i:int=0;i<3;i++) {
                var j:Number=x+i*scale*12;
                poly([j,y+27*scale,j+10*scale,y,j+19*scale,y,j+9*scale,y+27*scale],col,i==1?.64:1);
            }
        }
        public static function two(i:int):String {return i<10?"0"+i:String(i);}
        public static function timeCode(sec:Number):String {
            var t:int=Math.max(0,Math.ceil(sec));return two(int(t/60))+":"+two(t%60);
        }
    }
}

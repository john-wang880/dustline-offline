package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.geom.Vector3D;
    import flash.system.fscommand;
    /** Pure transform checks. No dependency on GPU drivers or test models. */
    public final class WristChecks extends Sprite {
        private var n:int,errors:int;
        private var keys:Vector.<Number>=new Vector.<Number>(3*Wrist.STEP,true);
        private var out:Vector.<Number>=new Vector.<Number>(68,true);
        public function WristChecks() {addEventListener(Event.ENTER_FRAME,run);}
        private function check(ok:Boolean,key:String):void {
            n++;if (!ok) {errors++;trace("FAIL",key,n);}
        }
        private function near(x:Number,y:Number):Boolean {return Math.abs(x-y)<.0001;}
        private function seed(i:int,spin:Number):void {
            var c:Number=Math.cos(spin),s:Number=Math.sin(spin);
            var g:int=i*Wrist.STEP;
            for (var hand:int=0;hand<2;hand++) {
                var k:int=g+12*hand;
                keys[k]=c;keys[k+1]=-s;keys[k+2]=0;keys[k+3]=i+hand*2;
                keys[k+4]=s;keys[k+5]=c;keys[k+6]=0;keys[k+7]=i*.3;
                keys[k+8]=0;keys[k+9]=0;keys[k+10]=1;keys[k+11]=-i*.4;
            }
            keys[g+24]=i*.07;keys[g+25]=i*.005;keys[g+26]=-i*.09;keys[g+27]=i*.45;
        }
        private function axis(i:int):Vector3D {return new Vector3D(out[i+48],out[i+52],out[i+56]);}
        private function blend():void {
            for each (var spin:Number in [Math.PI*.25,Math.PI,.02,Math.PI*1.98,4.4]) {
                seed(0,0);seed(1,spin);seed(2,.3);
                for (var j:int=0;j<=12;j++) for (var i:int=0;i<=20;i++)
                    for (var h:int=0;h<2;h++) {
                        out[8]=i/20;out[9]=1;out[10]=-j/12;
                        Wrist.setFrame(out,keys,h!=0,0,1,2);
                        var x:Vector3D=axis(0),y:Vector3D=axis(1),z:Vector3D=axis(2);
                        check(near(x.length,1) && near(y.length,1) && near(z.length,1),"constant length");
                        check(near(x.dotProduct(y),0) && near(z.dotProduct(x),0) &&
                            near(x.crossProduct(y).dotProduct(z),1),"right handed basis");
                        var p:Number=i/20*(j/12)+2*(1-j/12);
                        check(near(out[51],p+2*h) && near(out[55],p*.3) && near(out[59],-p*.4),"on palm");
                        check(near(out[60],p*.07) && near(out[61],p*.005) &&
                            near(out[62],-p*.09) && near(out[63],p*.45),"shared mag and flash");
                    }
            }
        }
        private function camera():void {
            out[8]=out[9]=out[10]=0;
            Wrist.setFrame(out,keys,false,0,1,2);
            var p:Vector3D=new Vector3D();
            out[0]=0;out[1]=1;out[4]=3;out[5]=5;out[6]=7;
            out[46]=1;out[44]=-1;out[45]=1;out[14]=.05;out[15]=-.1;
            Wrist.project(out,1.2,1.7,-.9,p);
            check(near(p.x,3.7)&&near(p.y,6.8)&&near(p.z,5.75),"pitch, yaw and flinch order");
            out[0]=1;out[1]=out[44]=out[45]=out[14]=out[15]=0;
            Wrist.project(out,1.2,1.7,-.9,p);
            check(near(p.x,4.2)&&near(p.y,6.7)&&near(p.z,6.1),"zero pose");
        }
        private function trail(hz:int):void {
            var path:EdgePath=new EdgePath();
            var it:Object={method:"butt",code:"A080",attack:.49,contact:.5,life:7};
            var g:Object={hx:-.32,hy:.16,hz:0,ex:.59,ey:.22,ez:0};
            var dt:Number=1/hz,t:Number=0;
            path.sample(t,it,g,out);
            check(path.count==1 && near(path.points[path.index].x,out[4]-.32) &&
                path.extension==0,"stock uses heel");
            path.sample(t,it,g,out);
            check(path.count==1,"paused");
            for (var step:int=0;step<hz;step++) {
                t+=dt;out[4]+=.02;path.sample(t,it,g,out);
                check(path.count==Math.min(EdgePath.SIZE,step+2) && path.stamp==t &&
                    near(path.points[path.index].x,out[4]-.32),"sampled tip");
            }
            it.method="bayonet";it.code="A033";t+=dt;
            path.sample(t,it,g,out);
            check(path.count==1 && near(path.points[path.index].x,out[4]+.59),"not a stock");
            it.method="saber";it.code="A120";t+=dt;
            path.sample(t,it,g,out);
            check(path.count==1 && path.points[path.index].x>out[4]+1,"powered blade");
            it.life++;t+=dt;path.sample(t,it,g,out);
            check(path.count==1,"incarnation reset");
            out[4]+=4;t+=dt;path.sample(t,it,g,out);
            check(path.count==1,"position discontinuity");
            t+=.31;path.sample(t,it,g,out);check(path.count==1,"frame gap");
            it.blade=true;t+=dt;path.sample(t,it,g,out);
            check(path.mode=="knife" && !path.extension,"blade");
            it.dead=.1;t+=dt;path.sample(t,it,g,out);check(!path.count,"dead");
            it.dead=0;it.attack=0;t+=dt;path.sample(t,it,g,out);check(!path.count,"idle");
            it.blade=false;it.attack=.41;it.method="shot";t+=dt;path.sample(t,it,g,out);
            check(!path.count,"never during gunfire");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            blend();camera();
            for each (var hz:int in [30,60,120,144]) trail(hz);
            trace("WRIST checks",n,"errors",errors);
            fscommand("quit");
        }
    }
}

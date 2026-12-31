package {
    import dust.*;
    import flash.display.Sprite;
    import flash.system.fscommand;
    import flash.events.Event;

    public final class BodyChecks extends Sprite {
        private var count:int,errors:int;
        public function BodyChecks() {addEventListener(Event.ENTER_FRAME,test);}
        private function check(ok:Boolean,what:String):void {
            count++;if (!ok) {errors++;trace("FAIL",what,count);}
        }
        private function gap(y:Number):Number {return Math.abs(Math.atan2(Math.sin(y),Math.cos(y)));}
        private function test(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,test);
            var body:BodyMotion=new BodyMotion();
            for each (var hz:int in [20,30,60,90,120,144]) {
                var dt:Number=1/hz;
                for (var kind:int=0;kind<5;kind++) {
                    var angle:Number=body.turn(Math.PI-.027,dt,kind<2,0,true);
                    var next:Number=body.turn(-Math.PI+.019,dt,kind<2,0,false);
                    check(next>angle && gap(next+Math.PI-.019)<.002,"angle wrap");
                    angle=body.turn(0,dt,kind<2,0,true);
                    for (var i:int=0;i<hz;i++) {
                        next=body.turn(-3.12,dt,kind<2,0,false);
                        check(Math.abs(next-angle)<dt*8.66 && next<=angle+.00001,"continuous turn");
                        angle=next;
                    }
                    check(gap(next+3.12)<.0001 && Math.abs(body.bank)<.009,"settle");
                    for each (var wind:Number in [.166666667,.205,.25,.27,.39]) {
                        angle=body.turn(-1.79,dt,kind<2,0,true);
                        for (var t:Number=0;t<wind-.000001;t+=dt)
                            angle=body.turn(1.318,dt,kind<2,wind-t,false);
                        check(gap(angle-1.318)<.00001,"contact heading "+hz+"/"+wind);
                    }
                }
            }
            for (kind=0;kind<5;kind++) {
                var before:Number=BodyMotion.stride(0,kind),current:Number;
                for (i=0;i<=105;i++) {
                    current=BodyMotion.stride(BodyMotion.runMix(i*.1,kind),kind);
                    check(current>=before && current-before<.12,"continuous stride "+kind);
                    before=current;
                }
                check(Math.abs(current-(kind==1?3.9984:kind==0?3.36:1.94))<.01,"running stride");
            }
            trace("BODY checks",count,"errors",errors);
            fscommand("quit");
        }
    }
}

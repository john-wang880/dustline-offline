package {
    import dust.Controls;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.events.MouseEvent;
    import flash.system.fscommand;
    /** Actual Stage events exercise menu, capture, edge wrapping and focus. */
    public final class InputChecks extends Sprite {
        private var ctl:Controls,count:int,errors:int;
        public function InputChecks() {
            ctl=new Controls(stage);
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(good:Boolean,desc:String):void {
            ++count;
            if (!good) {++errors;trace("FAIL",desc,ctl.dx,ctl.dy,ctl.mx,ctl.my);}
        }
        private function move(x:Number,y:Number,kind:String="mouseMove"):void {
            stage.dispatchEvent(new MouseEvent(kind,true,false,x,y));
        }
        private function near(x:Number,y:Number):Boolean {
            return Math.abs(ctl.dx-x)<.056 && Math.abs(ctl.dy-y)<.056;
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            move(170,80);
            check(near(0,0) && ctl.mx==170 && ctl.my==80,"menu coordinates");
            ctl.nativeWrap=true;
            ctl.capture(true);
            move(600,320);
            check(near(0,0),"no menu-to-world jump");
            var scales:Array=[1,1.25,1.5,2,3,4];
            for each (var factor:Number in scales) {
                ctl.losePointer();move(540,270);
                for (var i:int=1;i<=120;i++) move(540+i/factor,270-i/factor);
                check(near(120/factor,-120/factor),"one-pixel travel at "+factor);
                ctl.endFrame();
                for (i=119;i>=0;i--) move(540+i/factor,270-i/factor);
                check(near(-120/factor,120/factor),"reverse at "+factor);
            }
            ctl.losePointer();move(1228,368);
            move(108.4,368.5);
            check(near(0,.5),"clip correction preserves orthogonal motion");
            ctl.endFrame();move(1245.4,358);
            check(near(17,-10.5),"horizontal return with coalesced motion");
            ctl.losePointer();move(618,22);move(618.3,652.4);
            check(near(.3,0),"vertical return, fine horizontal motion");
            ctl.endFrame();move(616,11.4);
            check(near(-2.3,-11),"vertical edge with real travel");
            ctl.losePointer();move(112,176);
            move(112.5,175.75,MouseEvent.RIGHT_MOUSE_DOWN);move(113,175.5);
            check(near(1,-.5) && ctl.taps[2] && ctl.held[2],"aim on right click");
            ctl.endFrame();move(113,175.5,MouseEvent.RIGHT_MOUSE_DOWN);
            check(!ctl.taps[2] && ctl.held[2],"holding right is not a second scope click");
            move(113.5,176,MouseEvent.RIGHT_MOUSE_UP);
            check(near(.5,.5) && !ctl.held[2] && ctl.released[2],"right up keeps aim");
            move(115,181,MouseEvent.MOUSE_DOWN);
            stage.dispatchEvent(new Event(Event.DEACTIVATE));
            check(ctl.focusLost && !ctl.held[1] && !ctl.held[2] && near(0,0),"focus loss clears trigger");
            stage.dispatchEvent(new Event(Event.ACTIVATE));
            move(1082,521);
            check(near(0,0),"no refocus snap");
            ctl.capture(false);move(913,643);
            check(near(0,0) && ctl.mx==913 && ctl.my==643,"menu capture release");
            trace("INPUT checks",count,"errors",errors);
            fscommand("quit");
        }
    }
}

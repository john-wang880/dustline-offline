package dust {
    import flash.events.*;
    import flash.display.Stage;
    import flash.ui.Mouse;
    public final class Controls {
        public var held:Vector.<Boolean>=new Vector.<Boolean>(256,true);
        public var taps:Vector.<Boolean>=new Vector.<Boolean>(256,true);
        public var released:Vector.<Boolean>=new Vector.<Boolean>(256,true);
        public var dx:Number=0,dy:Number=0,mx:Number=640,my:Number=360;
        public var wheel:int=0;
        public var focusLost:Boolean=false,captured:Boolean=false;
        public var pointer:Boolean=false,menuKeys:Array=[];
        public var nativeWrap:Boolean=false;
        // Preserve chords even if M goes up before the next simulation tick.
        public var routed:int=0;
        private var seen:Boolean=false;

        public function Controls(s:Stage) {
            s.addEventListener(KeyboardEvent.KEY_DOWN,keyDown);
            s.addEventListener(KeyboardEvent.KEY_UP,keyUp);
            s.addEventListener(MouseEvent.MOUSE_DOWN,mouseButton);
            s.addEventListener(MouseEvent.MOUSE_UP,mouseButton);
            s.addEventListener(MouseEvent.RIGHT_MOUSE_DOWN,mouseButton);
            s.addEventListener(MouseEvent.RIGHT_MOUSE_UP,mouseButton);
            s.addEventListener(MouseEvent.MOUSE_MOVE,moved);
            s.addEventListener(MouseEvent.MOUSE_WHEEL,scroll);
            s.addEventListener(Event.DEACTIVATE,lost);
            s.addEventListener(Event.ACTIVATE,activated);
        }
        public function capture(on:Boolean):void {
            if (on!=captured) {
                captured=on;seen=false;
                if (on) Mouse.hide();else Mouse.show();
                clear();
            }
        }
        public function losePointer():void {seen=false;dx=dy=0;}
        private function scroll(e:MouseEvent):void {wheel+=e.delta>0 ? -1 : 1;}
        private function activated(e:Event):void {losePointer();}
        private function lost(e:Event):void {clear();focusLost=true;losePointer();}
        private function keyDown(e:KeyboardEvent):void {
            var k:int=e.keyCode;
            if (k<=0 || k>=256) return;
            if (!held[k]) {
                taps[k]=true;menuKeys.push(k);
                if (held[77] && !held[9]) {
                    if (k>=49 && k<=52) routed|=1<<(k-49);
                    if (k==71) routed|=16;
                    if (k==88) routed|=32;
                }
            }
            held[k]=true;
            if (k==9 || k==32) e.preventDefault();
        }
        private function keyUp(e:KeyboardEvent):void {
            if (e.keyCode>0 && e.keyCode<256) {
                held[e.keyCode]=false;released[e.keyCode]=true;
            }
        }
        private function mouseButton(e:MouseEvent):void {
            var k:int=e.type==MouseEvent.RIGHT_MOUSE_DOWN || e.type==MouseEvent.RIGHT_MOUSE_UP ? 2 : 1;
            var down:Boolean=e.type==MouseEvent.MOUSE_DOWN || e.type==MouseEvent.RIGHT_MOUSE_DOWN;
            if (down && !held[k]) taps[k]=true;
            if (!down) released[k]=true;
            held[k]=down;
            // A button event may carry a newer position than the last motion.
            // Account for it once, then use it as the next event's origin.
            moved(e);
        }
        private function moved(e:MouseEvent):void {
            var u:Number=e.stageX-mx,v:Number=e.stageY-my;
            // The small Windows host wraps an invisible cursor inside its own
            // foreground game window. Synthetic discontinuities aren't turns.
            if (seen && captured) {
                if (nativeWrap) {
                    // The foreground host shifts the cursor by 7/8 of the
                    // viewport. A single event may also include real travel.
                    // A physical pixel is only 0.50 stage units at 1440p and
                    // 0.33 at 4K. Only round residuals on the axis and event
                    // which actually wrapped, never ordinary slow aiming.
                    if (Math.abs(u)>610) {
                        u+=u>0 ? -1120 : 1120;
                        if (Math.abs(u)<.55) u=0;
                    }
                    if (Math.abs(v)>340) {
                        v+=v>0 ? -630 : 630;
                        if (Math.abs(v)<.55) v=0;
                    }
                }
                if (Math.abs(u)<610) dx+=u;
                if (Math.abs(v)<340) dy+=v;
            }
            mx=e.stageX;my=e.stageY;seen=true;pointer=true;
        }
        public function turn(dt:Number):void {
            if (!captured || !seen || nativeWrap) return;
            if (mx<5) dx-=dt*680;else if (mx>1275) dx+=dt*680;
            if (my<4) dy-=dt*350;else if (my>716) dy+=dt*350;
        }
        public function endFrame():void {
            dx=dy=0;wheel=0;routed=0;pointer=false;focusLost=false;menuKeys.length=0;
            for (var k:int=0;k<256;k++) taps[k]=released[k]=false;
        }
        public function clear():void {
            endFrame();
            for (var k:int=0;k<256;k++) held[k]=false;
        }
    }
}

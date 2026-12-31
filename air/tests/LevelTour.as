package {
    import dust.Archive;
    import dust.Lens;
    import dust.Levels;
    import dust.Settings;
    import flash.display.Sprite;
    import flash.display.Stage3D;
    import flash.display.StageScaleMode;
    import flash.display3D.Context3D;
    import flash.events.ErrorEvent;
    import flash.events.Event;
    import flash.utils.ByteArray;
    import flash.utils.getTimer;

    /**
     * Offline renderer check. Place its SWF beside the same data directory
     * as the game. Both quality settings exercise the same six views.
     * -Ptour=lighting visits tunnels, then moving landmarks at two times.
     */
    [SWF(width="864", height="486", frameRate="60", backgroundColor="#16232F")]
    public final class LevelTour extends Sprite {
        private static const HOLD:int = 16;
        private var archive:Archive = new Archive();
        private var lens:Lens = new Lens();
        private var context:Context3D;
        private var materials:ByteArray;
        private var level:Levels;
        private var current:int, step:int, stamp:int;
        private var lighting:Boolean;
        private var views:int;

        public function LevelTour() {
            lighting = (loaderInfo.parameters.tour == "lighting");
            stage.scaleMode = StageScaleMode.NO_SCALE;
            var view:Stage3D = stage.stage3Ds[0];
            view.addEventListener(Event.CONTEXT3D_CREATE, ready);
            view.addEventListener(ErrorEvent.ERROR, failed);
            view.requestContext3D("auto", "baseline");
        }

        private function failed(e:ErrorEvent):void {
            trace("LEVEL ERROR", e.text);
        }

        private function ready(event:Event):void {
            context = stage.stage3Ds[0].context3D;
            context.enableErrorChecking = true;
            context.configureBackBuffer(864,486,0,true);
            lens.perspective(67);
            var files:Array = ["common.dat"];
            for each (var id:String in Settings.MAPS) files.push(id+".dat");
            archive.load(files,start);
        }

        private function start():void {
            materials = archive.unpack("common.dat");
            addEventListener(Event.ENTER_FRAME, render);
        }

        private function place(index:int):void {
            var mark:Array = level.drills[0].start;
            var x:Number = mark[0], y:Number = mark[1]+1.53, z:Number = mark[2];
            var yaw:Number = 0, pitch:Number = -.04;
            if (index == 1) {
                mark = level.start[0];
                x = mark[0]; y = mark[1]+1.55; z = mark[2]; pitch = -.12;
            } else if (index == 2) {
                x += .42; y += 1.37; z -= 3.65; yaw = .05; pitch = -.33;
            } else if (index == 3 || index == 4) {
                mark = level.drills[index-2].start;
                x = mark[0]; y = mark[1]+1.53; z = mark[2];
                if (index == 4) pitch = .066;
            } else if (index == 5) {
                mark = level.posts[3];
                x = mark[0]; y = mark[1]+1.53; z = mark[2];
                yaw = Math.atan2(x+6, z+3); pitch = -.21;
            }
            lens.place(x,y,z,yaw,pitch,0);
        }

        private function lightView(slot:int):void {
            // First two shots compare the shade below each crossing with
            // its sunlit entrance. Later pairs keep the camera fixed.
            lens.perspective(67);
            if (slot < 2) {
                var k:Number = slot ? 6 : 1.4;
                var y:Number = slot ? 1.55 : 1.046;
                var pitch:Number = slot ? -.081 : 0;
                switch (level.id) {
                    case "harbor": lens.place(-13-k,y,3.9,-Math.PI*.5,pitch,0); break;
                    case "pass": lens.place(-7.453-k,y,-.865,-Math.PI*.5,pitch,0); break;
                    case "quarry": lens.place(-5.3,y,1.844-k,Math.PI,pitch,0); break;
                    case "city": lens.place(-6.53-k,1.42,1.1,-Math.PI*.5,pitch,0); break;
                    case "depot": lens.place(2.3,slot ? 2.5 : 1.42,9.7+k,0,slot ? -.19 : 0,0); break;
                    case "fort": lens.place(3,1.5,-3+k,0,-.046,0); break;
                }
            } else if (level.id == "harbor" && slot < 4) {
                lens.perspective(36);
                lens.place(-18.6,25,-39,0,.41,0);
            } else if (level.id == "harbor") {
                lens.perspective(37);
                lens.place(10,6,-31,0,-.306,0);
            } else if (level.id == "pass") {
                lens.perspective(21);
                lens.place(17,15.1,-22.1,0,.104,0);
            } else if (level.id == "quarry") {
                lens.perspective(34);
                lens.place(-3,15.8,-8.3,0,.076,0);
            }
        }

        private function render(event:Event):void {
            if (level && step == views*HOLD) {
                level.dispose();
                level = null;
                step = 0;
                if (++current == Settings.MAPS.length) {
                    removeEventListener(Event.ENTER_FRAME, render);
                    trace("LEVEL DONE");
                    return;
                }
            }
            if (!level) {
                var name:String = Settings.MAPS[current];
                level = new Levels(context, archive.unpack(name+".dat"), materials);
                if (level.id != name || level.spawns.length < 16) throw new Error(name);
                views = 12;
                if (lighting) {
                    views = 2;
                    if (name == "harbor") views = 6;
                    if (name == "pass" || name == "quarry") views = 4;
                }
                trace("LEVEL MAP",level.id,level.spawns.length);
            }
            var frame:int = step%HOLD;
            var index:int = int(step/(2*HOLD));
            var high:Boolean = int(step/HOLD)%2 == 0;
            var slot:int = high ? index : index+6;
            var seconds:Number = step/60.;
            if (lighting) {
                slot = int(step/HOLD);
                seconds = slot%2 ? 1.12 : 0;
                high = true;
                if (frame == 0) lightView(slot);
            } else if (frame == 0) place(index);
            context.clear(.15,.03,.13,1,1);
            level.draw(lens.vp,lens.eye,seconds,high);
            context.present();
            if (frame == 3) trace("LEVEL ANGLE",level.id+"-"+slot);
            if (frame == HOLD-9) stamp = getTimer();
            if (frame == HOLD-1) trace("LEVEL TIME",slot,(getTimer()-stamp)/8);
            step++;
        }
    }
}

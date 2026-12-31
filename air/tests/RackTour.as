package {
    import dust.*;
    import flash.display.*;
    import flash.display3D.*;
    import flash.events.*;
    import flash.system.fscommand;
    import flash.utils.getTimer;

    /** Exercise the full desktop asset load, palette reconstruction, GPU
     * upload and draw. This entry point is excluded from the release. */
    [SWF(width="768",height="432",frameRate="60",backgroundColor="#172534")]
    public final class RackTour extends Sprite {
        private var bank:Archive=new Archive(),hands:Hands,c:Context3D;
        private var codes:Array=[],cursor:int,total:int,millis:int,elapsed:int;
        public function RackTour() {
            var slot:Stage3D=stage.stage3Ds[0];
            slot.addEventListener(Event.CONTEXT3D_CREATE,ready);
            slot.requestContext3D("auto","baseline");
        }
        private function ready(e:Event):void {
            c=stage.stage3Ds[0].context3D;
            c.configureBackBuffer(768,432,0,true);
            c.enableErrorChecking=true;
            bank.load(["kit.json","finish.dat"],begin);
        }
        private function begin():void {
            hands=new Hands(c,bank);
            for (var id:String in bank.items) codes.push(id);
            for (id in bank.forms) codes.push(id);
            codes.sort();
            elapsed=getTimer();
            addEventListener(Event.ENTER_FRAME,draw);
        }
        private function draw(e:Event):void {
            if (cursor==codes.length) {
                removeEventListener(Event.ENTER_FRAME,draw);
                trace("RACK",cursor,total,millis,getTimer()-elapsed);
                hands.dispose();fscommand("quit");return;
            }
            var id:String=codes[cursor++];
            var t:int=getTimer();
            hands.equip(id);
            var cost:int=getTimer()-t;
            millis+=cost;
            var take:Take=hands.active,r:Object=take.record;
            var lo:int=r.clips.draw[0],hi:int=r.frames-1;
            var sum:Number=0;
            for each (var pos:Number in [lo,(hi+lo)*.31,hi]) {
                take.sample(pos);
                for (var j:int=0;j<take.v.length;j+=7) sum+=take.v[j]*(j+1);
            }
            if (!isFinite(sum) || id!=(r.look || r.id)) throw new Error("Invalid take "+id);
            total+=r.frames;
            var span:Array=r.clips.aim;
            c.clear(.07,.16,.24);
            hands.draw((span[0]+span[1])*.5);
            c.present();
            trace("TAKE",id,cost,r.frames,sum.toFixed(6));
        }
    }
}

package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;

    /** Exhaustively drive the offline inspector without a live Match. */
    public final class ViewerChecks extends Sprite {
        private var bank:Archive=new Archive();
        private var count:int,errors:int,entries:int,looks:int,clips:int,paired:int;
        private var v:ArmoryView;
        public function ViewerChecks() {
            bank.items=MotionKit.items();
            bank.attachForms(MotionLooks.forms());
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,what:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",v.form,v.action,what,v.age,v.frame);}
        }
        private function near(a:Number,b:Number):Boolean {return Math.abs(a-b)<.00001;}
        private function frameOK(bounds:Array):Boolean {
            var n:Number=v.frame;
            return isFinite(n) && n>=bounds[0]-.00001 && n<=bounds[1]+.00001 && n<v.item.frames &&
                bank.visual(v.visual).id==v.item.id;
        }
        private function impact(span:Array):void {
            check(v.reach>0 && v.contact>0 && v.contact<v.period,"positive contact window");
            v.stopAtHit();
            check(v.paused && !v.second && near(v.age,v.contact),"first contact");
            var peak:Number=v.action=="alt"?v.item.point:v.item.cut[v.action=="power"?1:0];
            if (v.joined) peak=v.action=="power"?.515625:.3269231;
            var captured:Number=(v.frame-span[0])/(span[1]-span[0]);
            check(v.motor ? Math.abs(peak-captured)<.016 : near(captured,peak),"authored impact");
            v.stopAtHit();
            if (v.pair) {
                paired++;
                check(v.second && near(v.age,v.contact),"opposite hand same time");
                check(near(v.frame,span[0]+(span[1]-span[0])*v.item.cut[2]),"opposite impact");
                check(near(SwingClock.guard(true,v.age,v.contact,v.period),0),"guard fully open");
                v.stopAtHit();
            }
            check(near(v.time,v.contact),"hit toggle returns to origin");
            if (!v.motor) {
                var boundary:Number=v.pair ? .5*(v.item.cut[0]+v.item.cut[2]) : 1;
                if (!v.item.clips[v.action]) {
                    // A077 rotates the whole resting pose around the stock.
                    // PoseChecks verifies the full 3D path and its endpoints.
                    check(v.item.id=="A077" && v.action=="alt","only synthetic motion");
                    boundary=.5;
                }
                v.time=v.period-.00000001;
                check(near(v.frame,span[0]+(span[1]-span[0])*boundary),"ending boundary");
            }
        }
        private function inspect(id:String):void {
            entries++;
            v=new ArmoryView(bank,id);
            check(v.form==id && v.action=="aim" && v.clips.length<=8,"first frame");
            var n:int=0;
            for (var k:String in v.item.clips) n++;
            if (v.item.alt=="butt" && !v.item.clips.alt) {
                check(id=="A077" && v.clips.indexOf("alt")>=0,"procedural weapon stock");
                n++;
            }
            check(v.clips.length==n,"every authored clip available");
            for (var i:int=0;i<v.looks.length;i++) {
                if (i) looks++;
                check(v.lookName.length>0 && v.model==i && bank.visual(v.form).id==id,"form lookup");
                for (var j:int=0;j<v.clips.length;j++) {
                    clips++;v.select(j);
                    var span:Array=v.item.clips[v.action] || v.item.clips.aim;
                    check(!v.paused && v.time==0 && v.period>0 && isFinite(v.period),"select");
                    var all:Boolean=frameOK(span);
                    for each (var offset:Number in [-1/60,.17,.054,1.03,3.4,-7.17]) {
                        v.tick(offset);
                        all=all && v.age>=0 && v.age<v.period && frameOK(span);
                    }
                    check(all,"reverse/forward bounds");
                    v.select(j);
                    if (v.attack) impact(span);
                    else if (v.action=="link") {
                        v.time=v.period*.5;
                        var mid:String=v.looks[i<2?1-i:i+(v.joined?-3:3)];
                        check(v.visual==mid && frameOK(span),"preserve potential while linked");
                        v.time=v.period-.05;
                        check(v.visual==v.form,"restored default form");
                    }
                    else {
                        v.stopAtHit();check(v.time==0 && !v.paused,"no false hit marker");
                    }
                }
                v.select(-1);check(v.index==v.clips.length-1,"previous wraps");
                v.select(v.clips.length);check(v.index==0,"next wraps");
                v.change();
            }
            check(v.form==id,"skin cycle");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            for (var id:String in bank.items) inspect(id);
            check(entries==248 && looks==27 && paired>=9,"full armory");
            trace("CATALOG",entries,"items",looks,"variants",clips,"clips",paired,"paired slashes");
            trace("VIEWER",count,"checks",errors,"errors");fscommand("quit");
        }
    }
}

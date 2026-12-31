package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Exercise each trigger edge and action clock with real catalog data. */
    public final class ActionChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function ActionChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,what:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",game.map.id,what);}
        }
        private function loadLevel(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);
            data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            cfg.resetRules();cfg.side=0;cfg.count=16;cfg.starters=1;
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            game=new Match(new Levels(null,data),cfg,bank,audio,input,720757+cursor);
        }
        private var w:Arsenal,me:Fighter,hz:int=60;
        private function preset(id:String):void {
            input.clear();cfg.bag=0;
            cfg.bags[0]=["A012","B006","C002","D009"];
            var n:int="ABCD".indexOf(id.charAt(0));
            cfg.bags[0][n]=id;
            game.start();game.started=game.autoTest=true;
            game.world.load([[0,-.5,0,110,1,110]]);
            me=game.me;w=game.arms;
            for each (var f:Fighter in game.units) {
                f.form(f!=me);f.body.reset(f==me?0:12+f.id,0,0);f.protect=0;
            }
            game.cam.reset(0);game.cam.pitch=0;
            w.reset(true);w.select(n,true);
        }
        private function step(n:int=1):void {
            for (var i:int=0;i<n;i++) {game.step(1/hz);input.endFrame();}
        }
        private function down(k:int):void {
            if (!input.held[k]) input.taps[k]=true;
            input.held[k]=true;
        }
        private function up(k:int):void {
            input.released[k]=input.held[k];input.held[k]=false;
        }
        private function tap(k:int):void {down(k);step();up(k);step();}
        private function singleAction():void {
            preset("B034");
            var n:int=w.mag[1];
            down(1);step(hz);check(n==w.mag[1] && !w.cocked,"requires hammer");
            down(2);step(hz);check(n==w.mag[1] && w.cocked,"no stored firing on cock");
            up(1);step();down(1);step(hz);
            check(w.mag[1]==n-1 && w.cocked && !w.aimed,"one deliberate round");
            up(1);step();tap(1);check(w.mag[1]==n-2,"second click");
            step(int(.24*hz));down(1);step();up(1);up(2);step(hz);
            check(w.mag[1]==n-2 && !w.cocked,"release cancels queued round");
            down(1);down(2);step();check(w.mag[1]==n-3,"simultaneous press");
            up(1);tap(82);check(!w.cocked && w.action=="reload","reload releases hammer");
            step(6*hz);tap(1);check(!w.cocked && w.mag[1]==n,"recock after reload");
            up(2);step();down(2);step();tap(49);tap(50);step(hz);
            check(!w.cocked,"switch never inherits hammer");
        }
        private function plant():void {
            preset("A031");down(32);step(2);tap(2);
            check(!w.braced && !me.body.grounded,"no air support");
            up(32);step(hz);down(87);step(int(.21*hz));
            check(me.body.grounded && Math.abs(me.body.vz)>3,"running");
            tap(2);var z:Number=me.body.z;
            check(w.braced && me.body.vz==0,"support stops momentum");
            down(32);step(hz);
            check(z==me.body.z && me.body.y==0,"support locks movement and takeoff");
            up(32);tap(2);step(int(hz*.3));
            check(!w.braced && me.body.z<z-.8,"release support");
            preset("A023");
            var n:int=w.mag[0];
            down(2);step(hz);
            check(w.heat>=.99 && !w.aimed && n==w.mag[0],"spin without firing");
            down(1);step();check(w.mag[0]==n-1,"fire on warm trigger");
            up(1);up(2);step(hz);check(w.heat==0,"spin decays");
            down(1);step(int(.45*hz));check(w.mag[0]==n-1,"cold start");
            step(int(.16*hz));check(w.mag[0]<n-1,"warm after delay");
        }
        private function bursts():void {
            for (var id:String in bank.items) {
                if (bank.items[id].alt!="selector") continue;
                preset(id);var n:int=w.mag[w.slot];
                tap(2);check(w.burstMode,id+" toggle");
                down(1);step(hz*2);
                check(w.mag[w.slot]==n-3 && w.burst==0,id+" one burst per click");
                up(1);step();tap(1);step(hz);
                check(w.mag[w.slot]==n-6,id+" next burst");
                var at:int=w.slot;
                w.select(2,true);w.select(at,true);
                check(w.burstMode,id+" preserve setting");
                w.mag[at]=2;tap(1);step(int(.24*hz));
                check(w.mag[at]==0 && w.burst==0,id+" last two rounds");
                tap(82);if (id=="B032") check(w.duration==2,"burst reload");
            }
        }
        private function dual():void {
            for each (var id:String in ["A086","A101","A124"]) {
                preset(id);
                var p:DualFeed=w.pair;
                var n:int=w.mag[0],half:int=n/2;
                check(p && p.left==half && p.right==half,id+" split");
                down(1);step();up(1);
                check(p.left==half-1 && p.right==half && w.side==-1 && w.leftAge==0 && w.rightAge>2,id+" left");
                down(2);step();up(2);
                check(p.left==half-1 && p.right==half-1 && w.side==1 && w.rightAge==0 && w.leftAge>0,id+" immediate right");
                step(hz);down(1);down(2);step();up(1);up(2);
                check(w.mag[0]==n-4 && p.left==p.right && w.leftAge==0 && w.rightAge==0 && w.side==0,id+" simultaneous");
                step(hz);down(1);step(hz);up(1);
                check(p.left<half-8 && p.right==half-2 && p.left+p.right==w.mag[0],id+" hold");
                var l:int=p.left,r:int=p.right;
                w.select(1,true);w.select(0,true);
                check(w.pair==p && w.pair.left==l && w.pair.right==r,id+" maintained on switch");
                step(hz);down(1);step(hz*4);up(1);
                check(p.left==0 && p.right==r && w.mag[0]==r && !w.action,id+" independent dry");
                tap(1);check(p.right==r && !w.action,id+" no stealing");
                tap(2);check(p.right==r-1 && w.mag[0]==r-1,id+" right remains");
                w.reserve[0]=3;tap(82);step(hz*6);
                check(p.left==3 && p.right==r-1 && w.mag[0]==r+2 && w.reserve[0]==0,id+" partial fill");
                w.refill();check(p.left==half && p.right==half && w.mag[0]==n,id+" full fill");
                game.console.execute(game,"ammo on");down(1);down(2);step(hz*2);up(1);up(2);
                check(p.left==half && p.right==half && w.mag[0]==n && w.shotAge<.15,id+" unlimited pair");
                game.console.execute(game,"ammo off");step(hz);down(2);step();up(2);step();
                check(p.left==half && p.right==half-1 && w.mag[0]==n-1,id+" restore normal");
            }
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                singleAction();plant();bursts();dual();
            }
            trace("ACTIONS",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

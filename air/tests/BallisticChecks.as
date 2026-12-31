package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Grouped ammunition, penetration, projectiles and hard-cover regressions. */
    public final class BallisticChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function BallisticChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,what:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",game.map.id,hz,w.code,what);}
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
        private function park(n:int,d:Number,side:Number=0):Fighter {
            var f:Fighter=game.units[n];
            f.body.reset(side,0,-d);
            return f;
        }
        private function aim(d:Number,y:Number=1.11):void {
            game.cam.reset(0);game.cam.pitch=Math.atan2(y-me.body.eyeY,d);
        }
        private function attachment():void {
            var table:Array=["A051","A083","A093"];
            for each (var id:String in table) {
                preset(id);
                var stock:int=id=="A093"?4:5;
                check(w.aux==stock && w.auxMax==stock && !w.needAmmo(),"starts full");
                var mag:int=w.mag[0];
                var v:Fighter=park(1,3);aim(3);
                var other:Fighter=park(2,3,2);
                down(2);step();up(2);
                check(w.aux==stock-1 && w.mag[0]==mag && w.needAmmo() && w.auxRest>.96,"separate stock");
                check(w.report==.38 && !w.cutting && w.attackWait==(id=="A093"?.647:.817),"dedicated cycle");
                check(w.projectiles.length==(id=="A093" ? 0 : 1),"ballistic path");
                if (id=="A093") {
                    check(v.hp==2000 && other.hp==3000 && game.popups.length==1 && game.lastHit==1000,"five grouped pellets");
                } else {
                    check(v.hp==3000,"takes time to travel");
                    step(int(hz*.2));
                    check(v.hp<3000 && other.hp<3000 && other.hp>v.hp && game.popups.length==2,"splash applied once");
                    check(id=="A083" ? v.hp==3000-391 : v.hp>2390 && v.hp<2490,"distinct explosive power");
                }
                step(int(hz*.42));
                if (id!="A093") {
                    tap(1);check(mag==w.mag[0],"primary blocked briefly by tube");
                    step(int(hz*.18));
                } else step(int(hz*.33));
                tap(1);check(w.mag[0]==mag-1 && w.aux==stock-1,"main barrel independent of auxiliary cooldown");
                w.select(1,true);w.select(0,true);
                if (w.auxRest>.11) {
                    tap(2);check(w.aux==stock-1,"cannot skip cooldown by re-equipping");
                }
                step(hz*2);
                var aux:int=w.aux;
                tap(2);check(w.aux==aux-1,"second discharge");
                cfg.kit[0]=id=="A051"?"A093":"A051";w.bagChange();
                check(w.aux==w.auxMax,"a second weapon has a separate pool");
                cfg.kit[0]=id;w.bagChange();step(hz*.60);
                check(w.aux==stock-2 && w.auxRest>.12,"change bag retains stock and cooldown");
                w.aux=0;step(hz*2);tap(2);check(w.aux==0 && w.report==0 && !w.projectiles.length,"dry click");
                w.refill();check(w.aux==stock && w.mag[0]==mag && !w.needAmmo(),"pickup refills both");
                me.cool=0;tap(70);tap(2);check(w.aux==stock && w.report>0,"enhancement conserves auxiliary rounds");
                w.reset(true);check(w.aux==stock && w.auxRest==0 && w.report==0 && !w.projectiles.length,"new round clean");
            }
            preset("A083");
            var behind:Fighter=park(1,5.19),front:Fighter=park(2,4.79,1.2);
            game.world.addBox(0,1,-5,4,3,.022);
            aim(5);tap(2);step(int(hz*.4));
            check(behind.hp==3000 && front.hp<3000 && game.popups.length==1,"thin wall contains splash "+behind.hp+" "+front.hp+" "+game.popups.length+" "+game.lastHit);
            preset("A003");behind=park(1,5.36);aim(5.36);
            game.world.addBox(0,1,-5,4,3,.021);
            tap(1);check(behind.hp==3000,"rifle ignores torso rim through a partition");
            step(hz);
            check(behind.hp==3000 && !game.popups.length,"occlusion is independent of popup lifetime");
            preset("A003");behind=park(1,5.36);aim(5.36,1.64);
            game.world.addBox(0,.65,-5,4,1.3,.021);
            tap(1);check(behind.hp==2580 && game.hitHead,"head exposed above low wall");
            preset("A051");var fly:Fighter=park(1,12);
            aim(12,1.36);tap(2);w.select(2,true);step(hz);
            check(fly.hp<3000 && !w.isGun && !fly.out,"projectile persists through weapon change");
        }
        private function grouping():void {
            for (var id:String in bank.items) {
                var stats:Object=bank.items[id].stats;
                if ("AB".indexOf(id.charAt(0))<0 || !(stats.pellets>1)) continue;
                preset(id);aim(1.27);
                var v:Fighter=park(1,1.27),back:Fighter=park(2,2.51);
                tap(1);
                var value:int=bank.items[id].impact.base[0];
                check(v.hp==3000-value && game.lastHit==value && game.popups.length==1 && back.hp==3000,
                    "whole shell once "+game.lastHit+"/"+value);
                check(me.roundDamage==value && v.stride>=.20-.00001 && v.stride<=.50+.00001,"one bounded slowdown");
                preset(id);aim(1.27);
                v=park(1,1.27);back=park(2,2.51);
                v.hp=1;tap(1);
                check(!v.active && back.hp==3000 && me.roundDamage==1 && game.events.length==1 && me.chain==1,"no phantom penetration");
                check(game.strength==100,"kills never change attack strength");
            }
            preset("A093");
            aim(2);v=park(1,2);
            v.form(true,true);v.skill=3;v.hp=3000;
            tap(2);
            check(v.hp==2500 && game.popups.length==1 && game.lastHit==500,"one shield per volley");
            preset("A093");aim(2);v=park(1,2);game.strength=125;tap(2);
            check(v.hp==1750 && game.popups.length==1,"infection amplifier scales entire shell only once");
            preset("A093");aim(22);v=park(1,22);tap(2);
            check(v.hp>=2700 && v.hp<=2940 && (3000-v.hp)%60==0,"far underbarrel band");
            preset("A093");aim(11);v=park(1,11);tap(2);
            check(v.hp>=2300 && v.hp<=2860 && (3000-v.hp)%140==0,"mid underbarrel band");
        }
        private function penetration():void {
            var i:int,first:int;
            var f:Fighter;
            for (var round:int=0;round<3;round++) {
                preset("A117");
                var cap:int=round==0?3:round==1?6:2;
                for (i=1;i<=7;i++) {f=park(i,2+i*1.32);f.hp=f.maxHP=15000;}
                aim(5,1.15);
                if (round==2) game.world.addBox(0,1,-5.16,4,3,.02);
                tap(2);step(round==0?int(hz*.4):int(hz*1.4));
                check(round==0?w.focus<.5:w.focus>=.99999,"scope charge");
                tap(1);
                check(game.popups.length==cap && w.focus<.04,"penetration cap "+cap+" actual "+game.popups.length);
                first=0;
                for (i=1;i<=7;i++) {
                    var harm:int=15000-game.units[i].hp;
                    if (i==1) first=harm;
                    check(i>cap ? harm==0 : harm>0 && Math.abs(harm-first*Math.pow(.842,i-1))<1.2,"depth decay "+i+"/"+cap+" "+harm);
                }
            }
            preset("A003");aim(6);park(1,6);park(2,3);
            tap(1);
            check(game.units[1].hp==3000 && game.units[2].hp==2895,"nearer torso blocks later ray independent of list");
            preset("A003");aim(4,1.64);park(1,4);tap(1);
            check(game.hitHead && game.lastHit==420,"head");
            preset("A003");aim(4,.42);park(1,4);tap(1);
            check(!game.hitHead && game.lastHit==78,"feet");
            preset("A003");aim(5,1.62);park(1,5);game.units[1].body.tuckRatio=1;
            tap(1);check(!game.lastHit,"line passes over crouched head");
        }
        private function drawAndRelease(seconds:Number):void {
            down(1);step(int(seconds*hz));up(1);step();
        }
        private function flight():void {
            var v:Fighter,q:Fighter,side:Fighter;
            for each (var id:String in ["A048","A056","A110","A125","B014","B020","B028"]) {
                preset(id);
                v=park(1,11);
                v.hp=v.maxHP=15000;aim(11,1.27);
                if (w.s.charge) drawAndRelease(1.41);else {down(1);step();up(1);}
                check(w.projectiles.length==1 && v.hp==15000,"requires real flight");
                check(w.mag[w.slot]==w.maxima[w.slot]-1,"one round on release");
                var bow:Boolean=w.item.alt=="arrowhead";
                var expected:int=w.item.impact[w.s.charge?"full":"base"][0];
                w.select(2,true);
                step(int(hz*.64));
                check(v.hp==15000-expected,"power frozen when switching "+(15000-v.hp)+"/"+expected);
                check(game.popups.length==1,"splash excludes direct hit");
                check(v.slow>0 && v.stride>=.20-.00001 && (!bow || !v.stunned),"bounded slow");
                if (id=="B028") check(v.slow>1,"snow chills");
                preset(id);aim(7);v=park(1,7);
                game.world.addBox(0,1,-6.51,4,3,.035);
                if (w.s.charge) drawAndRelease(1.41);else tap(1);
                step(hz);
                check(v.hp==3000 && w.projectiles.length==0,"thin wall blocks flight and splash");
            }
            preset("A110");game.cam.pitch=0;
            for (var n:int=1;n<=4;n++) {v=park(n,n*1.43);v.hp=v.maxHP=10000;}
            drawAndRelease(1.41);step(int(hz*.22));
            check(game.units[1].hp<game.units[2].hp && game.units[2].hp<game.units[3].hp &&
                game.units[3].hp<10000 && game.units[4].hp==10000 && game.popups.length==3,"full tension through three");
            preset("A110");v=park(1,2);q=park(2,3.05);
            game.world.addBox(0,1,-2.49,4,3,.014);
            drawAndRelease(1.41);step(int(hz*.22));
            check(v.hp<3000 && q.hp==3000,"contact re-sweep stops at partition");
            preset("A125");v=park(1,4);q=park(2,5.5,1);
            aim(4);tap(2);drawAndRelease(1.41);step(int(hz*.19));
            check(v.hp==3000-Math.round(518*1.58) && v.stunned>.35 && v.slow>1.95,"charged ice hit");
            check(q.hp<3000 && q.slow>1 && q.stunned<=0,"chill radius");
            preset("A110");v=park(1,.06);
            drawAndRelease(1.4);step(int(hz*.18));
            check(v.hp<3000 && game.popups.length==1,"inside target at launch hits only once");
        }
        private function tension():void {
            for each (var id:String in ["A110","A125","B014","B020","B028"]) {
                preset(id);
                var start:int=w.mag[w.slot];
                var span:Number=w.slot==0?1.3:.89;
                down(1);step(Math.round(span*.5*hz));
                check(w.tensing && Math.abs(w.heat-.5)<.022 && w.mag[w.slot]==start,"half draw holds");
                step(Math.round(span*.6*hz));
                check(w.tensing && w.heat==1 && w.mag[w.slot]==start,"full draw holds");
                up(1);step();
                check(w.mag[w.slot]==start-1 && !w.tensing && w.releasePower==1 && w.shotAge==0,"single release");
                tap(1);step(hz*2);
                check(w.mag[w.slot]==start-1 && w.heat==0 && !w.tensing,"early tap never leaks through cooldown");
                down(1);step(int(hz*.2));input.clear();step(hz);
                check(!w.tensing && w.heat==0 && w.mag[w.slot]==start-1,"focus loss cancels shot");
                down(1);up(1);step();
                check(w.mag[w.slot]==start-2 && !w.tensing,"subframe tap");
                step(hz*2);down(1);step(int(.3*hz));tap(82);up(1);step();
                check((id=="B028" ? !w.action : w.action=="reload") && !w.tensing && !w.heat && w.mag[w.slot]==start-2,"reload cancels tension including stream");
                if (w.slot==0) {
                    step(6*hz);tap(2);
                    check(w.selector && w.tipCue>.46,"tip cue");
                    down(1);step(2);
                    check(w.selector && w.tensing && w.tipCue==0,"pull interrupts tip cue");
                    tap(51);up(1);step(hz);
                    check(!w.tensing && !w.heat && w.mag[0]==start,"switch cancels without release");
                }
            }
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                attachment();grouping();penetration();flight();tension();
            }
            trace("BALLISTICS",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Blade timing, motor drive, multi-target cuts and the claw parry. */
    public final class BladeChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function BladeChecks() {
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
        private function near(n:Number,t:Number):Boolean {return Math.abs(n-t)<.00001;}
        private function sawing():void {
            preset("C032");
            var n:BladeDrive=w.bladeDrive;
            var victim:Fighter=park(2,1.83),next:Fighter=park(1,2.4);
            victim.yaw=next.yaw=Math.PI;
            victim.hp=150000;
            var hp:int=victim.hp,i:int;
            aim(1.83);
            down(1);step(.6*hz-1);
            check(n.active && n.teeth==0 && w.battery==16 && victim.hp==hp,"silent teeth during windup");
            step();
            check(n.teeth==1 && near(w.battery,16) && victim.hp==hp-122 && next.hp==3000,
                "first tooth at 600 ms carries 45% and stops at first body");
            for (i=1;i<4*hz;i++) {
                step();
                var want:int=1+Math.floor(i*8/hz+.000001);
                check(n.teeth==want && near(w.battery,16-i/hz),"steady eighths t="+i);
            }
            check(victim.hp==hp-n.teeth*122 && next.hp==3000 && game.strength==100,"no extras through target");
            up(1);step();
            check(!n.active && !n.blocked && !w.heat && !w.action,"released brake");
            step(hz*5);check(near(w.battery,16),"five second regeneration");
            tap(1);step(hz);
            check(n.teeth==32 && !n.active && w.battery==16,"short tap cannot latch");
            down(1);step(.6*hz);down(2);step();
            check(!n.active && w.action=="power" && w.heavy,"instant priority for heavy");
            up(1);up(2);step(Math.ceil(w.contact*hz));
            check(w.landed && victim.slow>0 && victim.slowFactor<=.36,"heavy slows");
            step(hz);down(1);step(.5*hz);w.select(0,true);step(3);w.select(2,true);step(hz);
            check(!n.active && n.blocked && w.battery==16,"holding through switches does not restart saw");
            up(1);step();down(1);step(.5*hz);
            check(n.active && !n.blocked,"fresh press");
            w.disarm();input.clear();step();
            check(!n.active && !n.blocked && w.heat==0,"focus loss stops motor and sound");
            preset("C032");n=w.bladeDrive;
            down(1);step(hz*16.6-1);
            check(n.teeth==128 && n.active && near(w.battery,1/hz),"no tick loss before empty");
            step();check(!n.active && n.blocked && w.battery==0 && n.teeth==128,"exact empty lock");
            up(1);step();down(1);step();check(n.blocked && !n.active,"early trigger remains blocked");
            step(hz);check(n.blocked && !n.active && w.battery>=3.2,"no autofire across recharge threshold");
            up(1);step();down(1);step(.6*hz);check(n.active && n.teeth==129 && !n.blocked,"restart on fresh press");
            up(1);step();w.battery=.001;down(2);step();
            check(w.action=="power","manual heavy independent of motor");
            up(2);step(hz);game.console.ammo=true;down(1);step(hz*3);
            var left:Number=w.battery;step(hz);
            check(n.active && near(w.battery,left),"local unlimited charge preserves period");
            input.clear();game.console.ammo=false;
            trace("SAW",hz,"Hz, teeth before drain",128,"last",n.teeth);
        }
        private function guard():void {
            for each (var id:String in ["C025","C026","C028","C029"]) {
                preset(id);
                var enemy:Fighter=park(1,1.87);
                var prior:int=enemy.infects;
                enemy.hp=24000;enemy.yaw=Math.PI;
                game.serum=5;aim(1.87);
                down(2);step();up(2);
                var n:BladeDrive=w.bladeDrive;
                check(w.action=="power" && near(n.parryUntil,game.clock+.165),id+" guard on windup");
                step(Math.ceil(.165*hz)-1);
                check(game.scratch(enemy,me,true) && n.counter && n.parryUntil<0,id+" deflect before boundary");
                check(game.serum==5 && !me.infected && me.hp==100 && near(enemy.stunned,.63) &&
                    enemy.dose==0 && enemy.infects==prior,id+" no serum consumed or dose granted");
                check(game.scratch(game.units[2],me,false) && game.serum==4 && n.counter,id+" second claw not parried");
                step(Math.ceil(w.contact*hz)-Math.ceil(.165*hz)+1);
                check(enemy.hp==24000-Math.round(w.item.impact.heavy[0]*2.5) && !n.counter,
                    id+" one counter multiplier");
                step(hz);down(2);step();up(2);step(Math.ceil(.165*hz));
                check(game.scratch(enemy,me,true) && !n.counter && game.serum==3,id+" late claw uses serum");
                step(hz);
                down(2);step();up(2);w.select(0,true);w.select(2,true);tap(2);
                check(!w.action && n.parryUntil<0 && !n.counter,id+" switch cannot refresh guard");
            }
            preset("C025");game.serum=0;enemy=park(1,2);
            enemy.form(true,true,true);enemy.protect=0;down(2);step();
            check(game.pulseHit(enemy,me) && me.infected && !w.bladeDrive.counter,"guard never blocks rays");
            preset("C002");game.serum=1;down(2);step();
            check(game.scratch(game.units[1],me,false) && game.serum==0,"ordinary knife cannot parry");
        }
        private function edges():void {
            preset("C035");var b:BladeDrive=w.bladeDrive;
            var a:Fighter=park(1,3.46),side:Fighter=park(2,2.16,1.86);
            a.yaw=side.yaw=Math.PI;aim(3.46,.99);
            tap(82);check(b.joined && w.action=="link" && w.duration==BladeDrive.LINK,"R link");
            tap(82);check(b.joined,"block R during transition");step(hz);
            down(2);step();up(2);
            check(near(w.contact,w.s.wind*1.22) && near(w.duration,w.s.wind*2.7*1.22),"combined windup and recovery");
            step(Math.ceil(w.contact*hz));
            check(a.hp==3000-Math.round(1.48*w.item.impact.heavy[0]) && side.hp<3000,"linked reach, sweep and damage");
            step(hz);tap(82);step(hz);
            check(!b.joined,"R split");
            var hp:int=a.hp,sHP:int=side.hp;
            tap(2);step(hz);check(a.hp==hp && side.hp==sHP,"unlinked point cannot hit distant or lateral");
            var first:Fighter=park(4,1.6),far:Fighter=park(3,2.3);
            first.yaw=far.yaw=Math.PI;
            tap(2);step(hz);check(first.hp<3000 && far.hp==3000,"point stops on nearest even if unordered");
            w.select(0,true);step(hz*24);
            check(b.whirl==1,"stored while carried");
            w.select(2,true);
            a=park(1,8);side=park(2,14,1.13);var back:Fighter=park(5,-1.42);
            var past:Fighter=park(6,15.5),wide:Fighter=park(7,7,2.56);
            var off:Fighter=park(8,10,-1.55);
            game.world.load([[0,-.5,0,110,1,110],[-1.295,1.5,-7.53,.56,3,.33]]);
            aim(10,1.23);hp=a.hp;sHP=side.hp;
            first.hp=5;
            tap(2);step(Math.ceil(w.contact*hz));
            check(!first.active && first.out && game.strength==100,"physical elimination before wave");
            check(a.hp==hp-1320 && side.hp==sHP-1320,"15 m cyclone column");
            check(back.hp==3000 && past.hp==3000 && wide.hp==3000 && off.hp==3000,"cyclone geometry and lateral cover");
            check(b.whirl>=.36 && b.whirl<.37,"one kill refunds 36 percent");
            step(hz);b.whirl=1;hp=a.hp;
            park(3,-3,4); // keep the second strike free of melee refunds
            game.world.load([[0,-.5,0,110,1,110],[0,1.6,-4.8,4,3.2,.7]]);
            tap(2);step(hz);check(a.hp==hp && b.whirl<.05,"column stops at wall");
            preset("C038");
            var cut:Array=[];
            for (var i:int=1;i<=8;i++) {
                var az:Number=(i-1)*Math.PI*.25;
                cut.push(park(i,2.2*Math.cos(az),2.2*Math.sin(az)));
            }
            game.world.load([[0,-.5,0,110,1,110],[0,1.5,1.74,.67,3,.15]]);
            aim(2.2,1);tap(2);step(hz);
            for (i=0;i<8;i++) check(i==4?cut[i].hp==3000:cut[i].hp<3000,"all-around sweep wall "+i);
            for each (var id:String in ["C013","C034"]) {
                preset(id);a=park(1,2);a.yaw=Math.PI;
                aim(2);tap(2);step(Math.ceil(w.contact*hz));
                check(a.stunned>.60 && a.body.z==-2 && a.body.vz==0,"stun without knockback "+id);
            }
        }
        private function wardrobe():void {
            var tables:Object={C035:4,A117:10,A118:16,B036:19,A121:22,C038:25};
            for (var id:String in tables) {
                preset(id);
                var s:WeaponSkills=w.powers;
                check(s.appearance(w)==id && s.rank(id)==0,id+" starts at base");
                for (var i:int=0;i<5;i++) {
                    var target:Fighter=park(i+1,3);
                    target.hp=1;
                    var expected:int=Math.min(i,3),n:int=int(tables[id])+expected-1;
                    check(s.rank(id)==expected && s.appearance(w)==(i?"H"+(n<10?"00":"0")+n:id),id+" grade "+i);
                    if (id=="C035") {
                        w.bladeDrive.joined=true;
                        check(s.appearance(w)=="H00"+(i?n+3:1),"joined at grade "+i);
                        w.bladeDrive.joined=false;
                    }
                    if (id=="A117") {
                        w.focus=1;
                        check(s.appearance(w)==(i?"H0"+(n+3):"H002"),"focus at grade "+i);
                        w.focus=0;
                    }
                    game.damage(me,target,2,w.knife,false,"test",id);
                    check(s.rank(id)==Math.min(i+1,3) && game.strength==100,id+" own progress only");
                    var old:int=w.slot;
                    w.select(old?0:2,true);w.select(old,true);
                    check(s.rank(id)==Math.min(i+1,3),id+" no switch reset");
                }
                me.form(true);w.reset(false);me.form(false);w.reset(false);
                check(s.rank(id)==3,id+" persists through form");
                w.reset(true);check(s.rank(id)==0,id+" reset for next round");
            }
            preset("A097");w.powers.awoken=true;
            check(w.powers.appearance(w)=="H003","awakening keeps lifted panels");
            w.powers.awoken=false;check(w.powers.appearance(w)=="A097","spent form returns to stock");
        }
        private function impactGroups():void {
            preset("A097");
            var b:Fighter=park(1,2),c:Fighter=park(2,4);
            game.damage(me,b,34,false,false,"single",w.code);
            game.clock+=.08;
            game.damage(me,c,27,false,false,"single",w.code);
            game.clock+=.05;
            game.damage(me,b,51,false,true,"single",w.code);
            var rows:Array=game.popups,last:Object=rows[rows.length-1];
            check(rows.length==2 && last.count==2 && last.value==85 && game.lastHit==51 && last.head,
                "group by victim with latest damage intact");
            game.damage(me,b,81,true,false,"cut",w.code);
            check(rows.length==3 && rows[2].value==81,"separate mounted cut");
            game.clock+=.24;
            game.damage(me,b,75,true,false,"cut",w.code);
            check(rows.length==4 && rows[3].value==75,"group expires after .235s");
            game.damage(me,b,18,false,false,"pistol","B003");
            game.damage(me,b,16,false,false,"rifle",w.code);
            check(rows.length==6 && rows[5].value==16,"fresh weapon");
            b.form(true);
            game.damage(me,b,24,false,false,"rifle",w.code);
            check(rows.length==7 && rows[6].value==24,"fresh life");
            for (var n:int=0;n<8;n++) {
                game.clock+=.25;
                game.damage(me,b,3,false,false,"rifle",w.code);
            }
            check(rows.length==9 && rows[0].value==24,"bounded list");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                sawing();guard();edges();wardrobe();impactGroups();
            }
            trace("BLADES",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

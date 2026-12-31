package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Feed indicators, optical sights, ammo set ledgers and special rounds. */
    public final class FeedChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function FeedChecks() {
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
        private function reloadCycles():void {
            preset("B019");
            var initial:int=w.mag[1];
            down(1);step();up(1);
            check(w.mag[1]==initial-1 && near(w.cycleLeft,2),"flint reset starts");
            w.select(0,true);step(int(hz*.75));w.select(1,true);tap(1);
            check(w.mag[1]==initial-1 && w.cycleLeft>1,"cannot skip indexing by switching");
            step(hz*2);w.mag[1]=1;
            var n:int=w.reserve[1];
            down(1);step();up(1);step(hz*2-1);
            check(w.action=="reload" && !w.mag[1] && w.reserve[1]==n,"last round still indexing");
            step();
            check(!w.action && w.mag[1]==initial && w.reserve[1]==n-initial && w.cycleLeft<.00001,"last round and reload share a clock");
            w.mag[1]=1;w.reserve[1]=3;
            tap(1);w.select(0,true);step(3*hz);w.select(1,true);step();
            check(w.mag[1]==3 && w.reserve[1]==0,"partial reserve kept while stowed");
            preset("B022");w.mag[1]--;
            tap(82);check(near(w.duration,2.22),"partial reload standard");
            step(3*hz);w.mag[1]=0;
            tap(82);check(near(w.duration,2.22*.65),"empty chamber 35 percent faster");
            w.select(0,true);w.select(1,true);tap(82);
            check(near(w.duration,2.22*.65),"interruption preserves initial speedup");
            step(2*hz);w.mag[1]=0;tap(82);
            check(near(w.duration,2.22),"speedup ends after first full refill");
            preset("B028");w.mag[1]=1;w.reserve[1]=4;
            down(1);step(hz);up(1);step();
            check(w.mag[1]==0,"snow release spends one");
            step();check(!w.action && w.mag[1]==4 && !w.reserve[1] && w.attackWait>.8,"immediate replenishment, recovery maintained");
            w.select(0,true);w.select(1,true);tap(1);
            check(w.mag[1]==4 && !w.tensing,"stow cannot evade recovery");
            step(hz*2);down(1);step(int(.3*hz));tap(82);step(2*hz);
            check(w.heat==0 && !w.tensing && w.mag[1]==4,"cancel waits until release");
            up(1);step();tap(1);
            check(w.mag[1]==3,"new tap after manual cancel");
        }
        private function optics():void {
            var count:int=0;
            for (var id:String in bank.items) {
                if (bank.items[id].stats.sight!="optic") continue;
                count++;preset(id);down(2);step(int(hz*.58));
                check(w.aimed && w.zoom==1 && !w.scopeLevel,"hold optic");
                up(2);step(int(hz*.62));check(!w.aimed && !w.zoom,"optic releases");
            }
            check(count==13,"catalog optic count "+count);
            preset("A106");down(2);step(hz);check(w.scopeLevel==1,"wide scope first click");
            up(2);step();tap(2);step(hz);check(w.scopeLevel==2,"wide scope second click");
            tap(2);step(hz);check(!w.aimed && !w.scopeLevel,"wide scope exit");
            preset("B016");var opponent:Fighter=park(1,6);aim(6);
            var dist:Number=Ballistics.surface(game);
            check(dist>5.5 && dist<6,"laser stops on victim");
            game.world.addBox(0,1,-2.017,4,3,.02);
            dist=Ballistics.surface(game);
            check(dist>2 && dist<2.03,"laser stops on cover");
            game.cam.yaw=Math.PI;game.cam.pitch=.22;
            check(Ballistics.surface(game)<0,"laser fades in empty sky");
        }
        private function revolver():void {
            preset("B038");
            var jammed:int=0,splash:int=0,normal:int=0;
            var a:Fighter=park(1,2),b:Fighter=park(2,2,1.7);
            a.maxHP=a.hp=b.maxHP=b.hp=9999999;
            // Use an empty test world except for the two targets. Keep time
            // local to the trigger so the long sample never ends a round.
            for (var i:int=0;i<400;i++) {
                w.mag[1]=6;var hp:int=a.hp,side:int=b.hp;aim(2);
                down(1);game.clock+=1/hz;w.step(1/hz);up(1);input.endFrame();
                if (w.jam>0) {
                    jammed++;
                    check(a.hp==hp && b.hp==side && w.mag[1]==5 && w.attackWait==.92,"misfire has no bullet");
                } else if (b.hp<side) {
                    splash++;check(hp-a.hp==298 && side-b.hp<hp-a.hp,"direct and blast amounts");
                } else {normal++;check(hp-a.hp==186,"ordinary hit");}
                game.clock+=1;w.step(1);input.endFrame();
                game.bursts.length=0;
            }
            trace("REVOLVER",hz,jammed,splash,normal);
            check(jammed>=5 && jammed<=46 && splash>=45 && splash<=145 && normal>206,"detonation and jam distribution");
        }
        private function lunar():void {
            var old:Array=cfg.bags;
            cfg.bags=[["A124","B037","C002","D001"],["A012","B001","C002","D001"],["A012","B001","C002","D001"]];
            preset("A124");
            cfg.bags[0]=["A124","B037","C002","D001"];w.reset(true);
            var clip:int=w.maxima[0],side:int=w.maxima[1],cap:int=w.full[0],other:int=w.full[1];
            check(w.goldMags==0 && w.moon==2 && clip==70 && side==14,"pair clip size");
            check(w.reserve[0]==cap && w.reserve[1]==other,"full initial pool");
            cfg.kit[1]="B001";w.bagChange();
            check(w.reserve[0]==cap-clip && w.full[0]==cap-clip,"one piece removes set store");
            w.mag[0]-=5;w.reserve[0]-=37;
            cfg.kit[1]="B037";w.bagChange();
            check(w.reserve[0]==cap-37 && w.mag[0]==clip-5,"restore detached set rounds only");
            w.reserve[0]-=49;w.mag[1]-=3;w.reserve[1]-=7;
            for (var iter:int=0;iter<3;iter++) {
                cfg.kit[1]="B001";w.bagChange();
                check(w.reserve[0]==cap-clip-37,"consume set rounds first");
                cfg.kit[1]="B037";w.bagChange();
                check(w.reserve[0]==cap-86 && w.reserve[1]==other-7,"no reserve farming");
                check(w.mag[0]==clip-5 && w.mag[1]==side-3,"no instant reload");
            }
            me.form(true);w.reset(false);me.form(false);w.reset(false);
            check(w.reserve[0]==cap-86 && w.reserve[1]==other-7 && w.mag[0]==clip-5,
                "preserve both magazines through raw state reset");
            w.refill();check(w.reserve[1]==other && w.mag[0]==clip && w.reserve[0]==cap,"supply fills all stores");
            cfg.kit[1]="B001";w.bagChange();cfg.kit[1]="B037";w.bagChange();
            check(w.reserve[0]==cap && w.reserve[1]==other,"supply restores detached segment");
            var f:Fighter=park(1,5),hp:int;
            f.hp=1;game.damage(me,f,100,false,false,"test","A124");
            check(w.powers.ash==0 && game.strength==100,"two pieces never activate ash");
            cfg.kit[2]="C036";w.bagChange();
            f=park(2,5);f.hp=1;game.damage(me,f,100,true,true,"test","C036");
            check(w.moon==3 && w.powers.ash==4 && f.out && game.strength==100,"blade charge independent of strength");
            f=park(3,6);hp=f.hp;game.damage(me,f,100,false,false,"test","B037");
            check(f.hp==hp-100,"trigger frame excludes other hits");
            step();hp=f.hp;game.damage(me,f,100,false,false,"test","B037");
            check(f.hp==hp-112,"ash affects lunar sidearm");
            hp=f.hp;game.damage(me,f,100,false,false,"test","A012");
            check(f.hp==hp-100,"ash does not affect unrelated weapon");
            cfg.kit[3]="D018";w.bagChange();
            hp=f.hp;game.damage(me,f,100,false,false,"test","A124");
            check(f.hp==hp-193 && w.moon==4,"full set stacks with ash");
            step(hz*4-1);hp=f.hp;game.damage(me,f,100,false,false,"test","A124");
            check(w.powers.ash==0 && f.hp==hp-172 && game.strength==100,"exact ash duration and full set");
            cfg.bags[1][1]="B006";w.bagChange();
            check(w.goldMags==1 && w.reserve[0]==cap+clip && w.reserve[1]==other+side,
                "gold from other bag stacks with current set");
            w.reserve[0]-=58;
            cfg.bags[1][1]="B001";w.bagChange();
            check(w.reserve[0]==cap && w.reserve[1]==other,"gold consumed before moon");
            cfg.bags[1][1]="B006";w.bagChange();
            check(w.reserve[0]==cap+clip-58,"gold rounds remain spent");
            cfg.bags=old;
        }
        private function fullCure():void {
            preset("A051");
            var attacker:Fighter=park(1,1),target:Fighter=park(2,2);
            var backup:Fighter=park(3,12);
            target.form(false);backup.form(false);
            target.protect=backup.protect=me.protect=0;game.serum=0;
            w.mag[0]-=7;w.mag[1]-=3;w.reserve[0]-=22;w.reserve[1]-=9;w.aux=0;
            var prior:int=w.mag[0];
            check(game.scratch(attacker,me,true) && me.infected,"real infection");
            check(w.saved.A051.clip==prior,"spending saved on form change");
            check(game.scratch(me,target,true) && me.dose>0,"earned cure on own contact");
            down(69);step();up(69);check(game.injection==2 && me.infected,"start injection");
            check(game.damage(backup,me,20000,true,true,"test","C002") && !me.active && !me.out,
                "committed injection survives a blade");
            step(2*hz-1);check(!me.active && me.infected && game.injection>0,"no refill before final tick");
            step();check(me.active && !me.infected && me.returns==1,"redeployment finishes");
            check(w.mag[0]==w.maxima[0] && w.mag[1]==w.maxima[1] && w.reserve[0]==w.full[0] &&
                w.reserve[1]==w.full[1] && w.aux==w.auxMax && !w.needAmmo(),"redeployment refills both weapons");
            check(game.strength==150 && me.chain==1 && me.clawed==1,"only two infections count and streak stays");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                reloadCycles();optics();revolver();lunar();fullCure();
            }
            trace("FEED",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

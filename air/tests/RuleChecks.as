package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** A clock-controlled exercise of the real Match, Fighter and loadouts. */
    public final class RuleChecks extends Sprite {
        private const DT:Number=1/60;
        private var bank:Archive=new Archive(),cfg:Settings=new Settings(false),input:Controls;
        private var arena:Levels,game:Match,me:Fighter,mother:Fighter,runner:Fighter,ally:Fighter;
        private var count:int,errors:int;
        public function RuleChecks() {
            var bytes:ByteArray=new ByteArray();
            bytes.endian=Endian.LITTLE_ENDIAN;
            bytes.writeUTFBytes("DLV1");bytes.writeUnsignedInt(0);
            bytes.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            bytes.position=4;bytes.writeUnsignedInt(bytes.length-8);
            arena=new Levels(null,bytes);
            bank.items=MotionKit.items();
            for (var id:String in bank.items) {
                var slot:int="ABCD".indexOf(id.charAt(0));
                if (slot>=0) bank.ids[slot].push(id);
            }
            cfg.vol=0;cfg.infect=true;cfg.validate(bank);
            input=new Controls(stage);
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,msg:String):void {
            count++;if (ok) return;
            errors++;trace("FAIL",msg,"#",count);
        }
        private function advance(n:int):void {
            while(n-->0) game.step(DT);
        }
        private function start(mode:int=0,side:int=0,size:int=16,opening:int=6):void {
            input.clear();
            cfg.mode=mode;cfg.side=side;cfg.count=size;cfg.resetRules();cfg.starters=opening;cfg.checkRules();
            var s:AudioBus=new AudioBus(cfg);s.quiet=true;
            game=new Match(arena,cfg,bank,s,input,97403+side+size);
            game.autoTest=true;
            me=game.me;mother=null;
            for each(var f:Fighter in game.units) if (f.marked) {
                check(mother==null,"only one booked");mother=f;
            }
            check(mother!=null && (side==2 || (mother==me)==(side==1)),"mother follows selection");
            var countBooked:int=0;
            for each (f in game.units) if (f.starter) countBooked++;
            check(countBooked==opening && (side==2 || me.starter==(side==1)),"opening roster and forced side");
            cfg.starters=opening==1?2:1;
            advance(899);
            check(game.mutants==0 && !mother.infected && !game.started,"not yet at fifteen seconds");
            var poses:Array=[];
            for each (f in game.units) poses[f.id]=[f.body.x,f.body.y,f.body.z,f.yaw];
            var view:Number=game.cam.yaw;
            advance(1);
            for each (f in game.units) if (f.starter) {
                var pos:Array=poses[f.id];
                check(Math.abs(f.body.x-pos[0])+Math.abs(f.body.z-pos[2])<.001 &&
                      Math.abs(f.body.y-pos[1])<.016 && f.yaw==pos[3] && game.cam.yaw==view,
                      "no spawn or turn on outbreak "+f.id);
            }
            check(game.mutants==opening && mother.alpha && game.started && mother.protect==0,"one vulnerable mother and the chosen count at fifteen");
            cfg.starters=opening;
            runner=ally=null;
            for each (f in game.units) {
                check(f.infected==f.starter && f.alpha==f.marked && (f==mother || !f.guarded),"no accidental mother or reassignment");
                if (f!=me && !f.infected) {
                    if (!runner) runner=f;
                    else if (!ally) ally=f;
                }
            }
            check(mother.hp==(mode==0 ? 11000 : 7000),"mother vitality");
        }
        private function shield(side:int):void {
            start(0,side);
            check(cfg.ward==3 && cfg.interval==30 && cfg.bonus==25 && cfg.coordination==0,"factory values");
            check(mother.rush(cfg) && mother.skill==3 && mother.cool==30,"start three second ward");
            var hp:Number=mother.hp;
            game.damage(ally,mother,1000,true,true,"重刀");
            check(mother.hp==hp-500 && mother.skill==3 && mother.stunned==0,"drawn blade does not break ward");
            cfg.ward=2;cfg.interval=9;
            advance(179);
            check(mother.skill>0 && mother.skill<DT+.0001 && !mother.rush(cfg),"last protected frame");
            advance(1);
            check(mother.skill==0 && mother.cool==27,"expiry already consumed three seconds of cooldown");
            game.damage(ally,mother,500,false,false,"枪击");
            check(mother.hp==hp-1000 && Math.abs(mother.stride-.20)<.001,"unprotected damage with grounded slowdown");
            game.damage(ally,mother,500,false,true,"爆头");
            check(Math.abs(mother.stride-.2)<.001,"slow capped at 80 percent");
            game.damage(ally,mother,50000,false,false,"击杀");
            advance(300);
            check(mother.active && mother.alpha && mother.cool==22 && mother.protect==0,"respawn keeps cooldown");
            mother.form(true,true,true);
            check(mother.cool==22 && !mother.guarded && !mother.rush(cfg),"evolution is not a refill");
            advance(1319);
            check(!mother.rush(cfg) && mother.cool>0,"1799th tick");
            advance(1);
            check(mother.rush(cfg) && mother.skill==2 && mother.cool==9 && mother.guarded,"recast on tick 1800 adopts changed settings");
            check(game.strength==100,"kills do not change team attack");
            game.damage(ally,mother,250,false,false,"枪击");
            check(mother.guarded && mother.hp==mother.maxHP-125,"evolved guard also stops exactly half");
            check(Math.abs(mother.stride-(.5-77/320*.30))<.001,"ward keeps normal slowdown at the damage actually taken");
            advance(120);
            check(!mother.guarded && mother.skill==0 && mother.cool==7,"temporary absorption cleaned");
            cfg.ward=99;cfg.interval=1;cfg.bonus=145;cfg.coordination=4;cfg.checkRules();
            check(cfg.ward==5 && cfg.interval==5 && cfg.bonus==100 && cfg.coordination==2,"safe rule range");
        }
        private function meter(mode:int):void {
            start(mode);
            var box:Object={p:[me.body.x,me.body.y,me.body.z],timer:0,gold:true};
            game.drops.push(box);
            advance(1);
            check(box.timer>0 && game.strength==100,"gold supply only changes ammunition");
            game.damage(me,mother,2380,false,false,"步枪");
            game.damage(ally,mother,16000,false,true,"协助");
            check(game.strength==100 && !mother.active,"assist, damage and headshot leave attack alone");
            mother.form(true,true);
            game.damage(me,mother,16000,false,false,"枪击");
            check(game.strength==100 && !mother.active,"gun kill only scores");
            mother.form(true,true);
            game.damage(me,mother,16000,true,true,"刺刀");
            check(game.strength==100 && mother.out && me.chain==2,"knife kill keeps streak and score only");
            mother.form(true,true);
            cfg.infect=false;
            game.scratch(mother,runner,false);
            check(!runner.infected && game.strength==100,"nonlethal claw leaves attack alone");
            for (var k:int=1;k<=7;k++) {
                human(runner);
                game.scratch(mother,runner,true);
                check(runner.infected && game.strength==Math.min(100+25*k,250),"one bonus per infection "+k);
            }
            cfg.infect=true;
        }
        private function serum(mode:int):void {
            start(mode);
            mother.hp=1200;
            for (var i:int=1;i<=5;i++) {
                check(game.scratch(mother,me,true),"claw contact");
                check(me.hp==100 && !me.infected && game.serum==5-i && game.strength==100,"personal serum block "+i);
            }
            runner.body.vy=3.75;runner.body.tuckRatio=.67;
            var origin:Array=[runner.body.x,runner.body.y,runner.body.z,runner.yaw];
            game.scratch(mother,runner,true);
            check(runner.body.x==origin[0] && runner.body.y==origin[1] && runner.body.z==origin[2] &&
                  runner.body.vy==3.75 && runner.body.tuckRatio==.67 && runner.yaw==origin[3],
                  "infected mid-jump at contact position");
            check(runner.infected && !runner.alpha && runner.maxHP==3000 && runner.protect==0 && !runner.guarded,"unshielded runner");
            check(mother.hp==1200 && mother.dose==0 && game.strength==125,"mother does not heal or earn antidote");
            var oldHP:Number=mother.hp;
            game.damage(ally,mother,100,false,false,"步枪");
            check(mother.hp==oldHP-125 && game.strength==125,"teammate uses shared infection bonus");
            runner.hp=100;
            game.scratch(runner,ally,true);
            check(runner.hp==3000 && !runner.alpha && game.strength==150 && ally.infected,"runner heal, bonus only on success");
            check(runner.dose==(mode==0?15:0),"mode-specific dose");
            game.scratch(mother,me,true);
            check(me.infected && !me.alpha && me.maxHP==3000,"sixth swipe converts");
            me.clawed=8;input.taps[88]=true;advance(1);input.clear();
            check(!me.alpha,"cannot promote via X or swipes");
        }
        private function human(u:Fighter):void {u.form(false);u.protect=0;}
        private function injection():void {
            start();
            me.form(true);game.arms.reset(false);
            for (var i:int=0;i<3;i++) {
                human(runner);cfg.infect=false;
                game.scratch(me,runner,false);
                check(!runner.infected && me.dose==15 && me.injection==0,"nonlethal swipe earns a dose");
                game.perform();
                check(me.injection==2 && me.dose==0 && !game.scratch(me,runner,true),"second attack blocked during injection");
                advance(23);
                if (i>0) game.damage(ally,me,100000,i==2,false,"刺刀");
                check(me.active==(i==0) && !me.out,"ordinary death and cut cannot override injection");
                advance(96);
                check(me.infected && me.injection>0 && me.injection<.018,"119 ticks still a mutant");
                advance(1);
                check(!me.infected && me.active && me.returns==i+1 && me.protect>0 && game.watched==me,"return at frame 120");
                me.protect=0;game.scratch(mother,me,true);
                me.form(true);game.arms.reset(false);
            }
            runner.form(true);human(ally);
            game.scratch(runner,ally,false);advance(50);
            check(runner.injection==0 && runner.dose>0 && !ally.infected,"bot keeps chasing after a scratch");
            game.scratch(runner,ally,true);advance(50);
            check(ally.infected && runner.injection>0 && runner.dose==0,"bot initiates after securing an infection");
            human(me);game.damage(me,runner,40000,true,false,"枪托");advance(120);
            check(!runner.infected && runner.active && runner.returns==1,"bot completes cure through stock kill");
            runner.form(true);human(ally);game.scratch(runner,ally,false);
            game.damage(me,runner,40000,true,false,"刺刀");advance(350);
            check(runner.out && !runner.active && runner.dose==0 && runner.returns==1,"uncommitted cut stays dead");
            human(ally);me.form(true);game.arms.reset(false);
            game.remaining=45.3;game.scratch(me,ally,false);game.perform();advance(120);
            check(game.finale && me.active && !me.infected && me.returns==4,"final window honors prior commitment");
            me.form(true);human(ally);game.scratch(me,ally,false);game.perform();
            check(me.dose==0 && me.injection==0,"no new injection during the final phase");
        }
        private function finalScore():void {
            start();
            for each (var f:Fighter in game.units) if (f!=ally && f!=mother) f.form(true);
            game.arms.reset(false);
            human(ally);cfg.infect=true;game.scratch(me,ally,true);game.perform();advance(119);
            check(game.humans==0 && game.over==0,"last survivor injection defers result");
            advance(1);
            check(game.humans==1 && game.over==0 && me.active && !me.infected,"human returns in time");
            game.roundNo=cfg.rounds;game.humanWins=1;game.mutantWins=cfg.rounds-2;
            game.remaining=DT;advance(1);
            check(game.won && game.complete && !game.victoryHuman,"announce match instead of last round");
            start(1);
            game.roundNo=cfg.rounds;game.humanWins=cfg.rounds-2;game.mutantWins=1;
            for each (f in game.units) if (f!=mother) f.form(true);
            advance(1);
            check(!game.won && game.complete && game.victoryHuman,"human series victory on lost round");
        }
        private function retreat():void {
            start();
            var t:Tactics=new Tactics(game),base:Array=arena.gallery.length ? arena.gallery[0] : arena.start[0];
            game.units=Vector.<Fighter>([me,runner]);
            game.team=[me.body,runner.body];
            for (var kind:int=0;kind<2;kind++) for (var level:int=0;level<3;level++) {
                cfg.hunter=level;
                human(me);game.serum=5;
                me.body.reset(base[0],base[1]+.018,base[2]+1.25);
                runner.form(true,kind>0);
                runner.body.reset(base[0],base[1]+.018,base[2]);
                runner.rest=0;runner.lifeAge=4;runner.cool=0;runner.rush(cfg);
                var i:int;
                for (i=0;i<19 && !runner.recoverClaw;i++) {
                    runner.tick(DT);t.step(runner,DT);
                }
                var before:Number=Match.distance(me.body,runner.body);
                check(game.serum==4 && runner.recoverClaw>0 && (kind==1 || runner.skill==0),"claw spends one serum and ends pursuit boost");
                for (i=0;i<32;i++) {
                    me.body.step(DT,0,1,4.92,false);
                    runner.tick(DT);t.step(runner,DT);
                }
                var after:Number=Match.distance(me.body,runner.body);
                trace("RETREAT",kind,level,before,after);
                check(game.serum==4 && after>2.10 && after>before+1.2,"can retreat outside claw reach");
                runner.recoverClaw=0;runner.skill=kind==1?0:2;
                game.damage(me,runner,950,false,true,"狙击");
                var z0:Number=runner.body.z;
                for (i=0;i<26;i++) {runner.tick(DT);t.step(runner,DT);}
                check(Math.abs(runner.stride-.20)<.001 && runner.body.z-z0<.80 && runner.body.z>=z0,
                      "slow wins against rush and never pushes back");
            }
            cfg.hunter=1;
        }
        private function surge():void {
            start();
            game.world.load([[0,-.5,0,180,1,180]]);
            me.body.reset(0,0,0);game.cam.reset(0);
            me.form(true);game.arms.reset(false);
            cfg.strain=1;input.held[87]=true;input.taps[70]=true;
            advance(1);input.endFrame();advance(31);
            check(me.skill>0 && me.vanish>0 && me.cool>29 && Math.abs(me.body.vz+5.56*1.55)<.001,
                  "camouflage and acceleration share the same top speed");
            me.slow=.65;me.slowFactor=.20;
            advance(21);
            check(me.vanish>0 && Math.abs(me.body.vz+5.56*.2)<.001,
                  "stealth cannot override hit slowdown");
            advance(128);
            check(me.skill==0 && me.vanish<=0 && me.cool>26,"boost ends after three seconds");
            me.form(false);game.arms.reset(false);
            me.vanish=1;advance(24);
            check(Math.abs(me.body.vz+4.92*1.25)<.001,"human keeps the post-cure escape");
            input.clear();cfg.strain=0;
        }
        private function advice():void {
            var room:Settings=new Settings(false);
            room.count=12;room.mode=1;
            check(room.heroAfter()==6 && room.heroShortfall && room.minimumBonus(6)==30 && room.minimumBonus(6,100,2)==38,"six versus six shortfall");
            check(room.lobbyAdvice.indexOf("30%")>=0 && room.starters==6 && room.bonus==25,"advice is optional");
            room.bonus=30;
            check(room.heroAfter()==5 && !room.heroShortfall && room.heroAfter(239)==1,"last human can transform");
            room.bonus=0;
            check(room.heroAfter()==-1 && room.heroAfter(250)==0 && room.heroShortfall,"disabled gain");
            for each (var n:int in [12,16]) {
                room.count=n;
                for (var k:int=1;k<n;k++) {
                    var h:int=n-k;
                    room.starters=k;
                    var minimum:int=room.minimumBonus(h),pair:int=room.minimumBonus(h,100,2);
                    for (var gain:int=0;gain<=100;gain++) {
                        room.bonus=gain;room.mode=1;
                        var shortfall:Boolean=100+(h-1)*gain<250;
                        check(room.heroShortfall==shortfall &&
                            (minimum<0 || gain<minimum)==shortfall,"every room threshold");
                        check((pair<0 || gain<pair)==(100+(h-2)*gain<250),"two survivors");
                        room.mode=0;
                        check(!room.heroShortfall,"ultimate remains timed");
                    }
                }
            }
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            advice();
            start(0,2,12);start(1,2,12);
            start(0,0,12,11);start(1,1,16,15);start(0,0,16,1);start(1,0,16,8);
            shield(1);shield(0);meter(0);meter(1);
            serum(1);serum(0);injection();finalScore();retreat();surge();
            trace("RULES checks",count,"errors",errors);
            fscommand("quit");
        }
    }
}

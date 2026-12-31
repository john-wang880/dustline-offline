package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Two world-space emitters, a single charge and a readable AI tell. */
    public final class PulseChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function PulseChecks() {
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
        private var mother:Fighter,hero:Fighter,other:Fighter;
        private function arena(local:Boolean=true):void {
            input.clear();game.start();game.started=game.finale=game.autoTest=true;
            game.remaining=39;game.elapsed=141;game.serum=5;
            game.world.load([[0,-.5,0,110,1,110]]);
            mother=game.units[local?0:1];hero=game.units[local?1:0];other=game.units[2];
            for each (var u:Fighter in game.units) {
                u.form(u==mother,u==mother || u==hero || u==other,true);
                u.protect=0;u.lifeAge=10;
                u.body.reset(u==mother || u==hero?0:u.id+9,0,u==mother?0:-9);
            }
            game.cam.reset(0);game.cam.pitch=0;
            game.arms.reset(true);
            if (local) game.arms.select(1,true);
            game.watched=game.me;
        }
        private function advance(n:int,hz:int=60):void {
            for (var i:int=0;i<n;i++) {game.step(1/hz);input.endFrame();}
        }
        private function fire(hz:int=60):void {
            input.taps[1]=true;advance(Math.ceil(hz*TwinPulse.WIND),hz);
        }
        private function timing(hz:int):void {
            arena();
            check(game.arms.beam && game.arms.cell==20,"initial cells");
            var wait:int=Math.ceil(hz*TwinPulse.WIND);
            input.taps[1]=true;advance(wait-1,hz);
            check(mother.pulse.charge>0 && hero.hp==7000 && game.arms.cell==20,"charge before impact");
            advance(1,hz);
            check(hero.hp==6500 && game.arms.cell==19 && game.bursts.length==2,"one wave for two hands "+hz);
            check(mother.roundDamage==500 && game.strength==100,"single attribution");
            game.arms.select(2,true);game.arms.select(1,true);
            input.taps[1]=true;advance(Math.floor(.93*hz),hz);
            check(hero.hp==6500 && game.arms.cell==19,"switching preserves cooldown");
            advance(hz-Math.floor(.93*hz),hz);
            check(game.arms.cell==20 && mother.pulse.cool>0,"one cell per second");
            advance(Math.ceil(.2*hz),hz);
            check(mother.pulse.cool==0,"single tap recovers in 1.2 s");
            input.held[1]=true;advance(2*hz,hz);
            check(hero.hp==5000 && game.arms.cell==17,"held trigger repeat "+hz+" hp="+hero.hp);
            game.arms.select(2,true);advance(hz,hz);
            check(game.arms.cell==18 && mother.pulse.charge==0 && hero.hp==5000,"stow cancels charge only");
        }
        private function geometry():void {
            arena();
            hero.body.x=-.456;other.body.x=.456;other.body.z=-11;
            fire();
            check(hero.hp==6500 && other.hp==6500 && game.arms.cell==19,"two distinct targets");
            arena();
            other.body.x=0;other.body.z=-11;
            fire();
            check(hero.hp==6500 && other.hp==7000,"first body stops both lanes");
            arena();game.world.addBox(0,1,-4,3,3,.18);fire();
            check(hero.hp==7000 && game.bursts.length==2 && game.bursts[1].z> -4,"wall stops both lanes");
            // Put a thin mask between the eye and one emitter at the exact
            // discharge tick, after the Motor has already resolved movement.
            arena();game.world.addBox(-.108,1.50,0,.057,.6,.54);
            mother.pulse.player(game,TwinPulse.WIND,true,false);
            check(hero.hp==6500 && game.bursts.length==1 && game.bursts[0].side==1,"emitter behind cover");
            arena();hero.body.z=-37;fire();
            check(hero.hp==7000 && Math.abs(game.bursts[0].z+36)<.001,"reach");
            arena();hero.body.tuckRatio=1;game.cam.pitch=.02;fire();
            check(hero.hp==7000,"crouch clears a high beam");
            arena();hero.body.tuckRatio=1;game.cam.pitch=-.08;fire();
            check(hero.hp==6500,"crouched torso");
            arena();hero.body.y=6;hero.body.grounded=false;hero.body.z=-4;
            game.cam.pitch=.90;
            mother.pulse.player(game,1,true,false);
            check(hero.hp==6500,"inclined ray");
        }
        private function warning():void {
            arena(false);
            check(mother.pulse.prepare(game,mother,hero),"bot starts attack");
            var unspent:int=mother.pulse.cells;
            hero.body.x=2.3;
            for (var j:int=0;j<44;j++) mother.pulse.bot(game,mother,DT);
            check(hero.hp==7000 && mother.pulse.cells==unspent-1,"sidestep after warning works");
            check(!mother.pulse.prepare(game,mother,hero),"no immediate re-cast");
            arena(false);
            var pilot:Tactics=new Tactics(game);
            mother.rest=0;mother.enemy=hero;mother.check=5;
            pilot.step(mother,DT);
            check(mother.pulse.charge==TwinPulse.TELL,"live tactics requests pulse at medium range");
            for (j=0;j<43;j++) {mother.tick(DT);pilot.step(mother,DT);}
            check(hero.hp==7000 && mother.pulse.charge>0,"visible .72 second warning");
            mother.tick(DT);pilot.step(mother,DT);
            check(hero.hp==6500 && mother.pulse.cells==19 && game.serum==5,"AI uses same damage and ammo");
            arena(false);
            mother.pulse.prepare(game,mother,hero);
            game.world.addBox(0,1,-3,3,3,.15);
            for (j=0;j<44;j++) mother.pulse.bot(game,mother,DT);
            check(hero.hp==7000,"cover gained during windup");
            arena(false);
            mother.pulse.prepare(game,mother,hero);
            game.damage(hero,mother,60000,false,false,"测试");
            check(mother.pulse.charge==0,"death clears pending cast");
            arena(false);hero.form(false);hero.protect=0;
            check(game.scratch(mother,hero,true) && game.serum==4 && !hero.infected,"serum stops claw");
            check(game.pulseHit(mother,hero) && game.serum==4 && hero.infected,"serum guards claws only");
            check(game.strength==125 && mother.clawed==1 && mother.returns==0,"one conversion");
            check(!game.pulseHit(mother,hero) && game.strength==125,"no duplicated conversion");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            loadLevel(maps[0]);
            for each (var hz:int in [30,60,120]) timing(hz);
            geometry();warning();
            var l:Lens=new Lens();
            l.perspective(65);l.place(0,0,0,0,0,0);
            check(l.segment(-9,0,-3,9,0,-3) && Math.abs(l.ax)<.01 && Math.abs(l.bx-1280)<.01,
                  "both beam endpoints beyond opposing edges");
            check(l.segment(.2,.3,-7,.2,-.1,1) && l.by<=720.001 && l.bx<=1280.001,
                  "missed beam passes the viewer");
            check(l.segment(0,0,-2,0,0,1) && l.by==360 && l.bx==640,"center ray clipped before dividing");
            check(!l.segment(1,2,1,-1,-2,1),"both behind eye");
            check(!l.segment(-3,0,-1,-4,1,-2),"misses view entirely");
            trace("PULSE",count,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

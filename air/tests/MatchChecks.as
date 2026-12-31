package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;
    import flash.utils.getTimer;

    /**
     * Runs the live match, weapons, camera, scoring, respawns and 15 pilots.
     * The local fighter receives scripted key and mouse inputs only.
     * Build the test metadata with motion_maps.py and the game's kit.json.
     */
    public final class MatchChecks extends Sprite {
        private var options:Object;
        private var probe:MatchTelemetry;
        private var swipe:ClawSamples;
        private var levels:Array = MotionMaps.all();
        private var bank:Archive = new Archive();
        private var cfg:Settings = new Settings(false);
        private var input:Controls;
        private var game:Match;
        private var levelIndex:int, rounds:int, hz:int, start:int;
        private var seed:uint, mode:int, first:int;
        private var me:Fighter, rival:Fighter;
        private var tick:int, landings:int, sample:int, initialKills:int, initialDown:int;
        private var clock:int, errors:int, wins:int, matches:int, early:int;
        private var finalRounds:int, permanent:int;
        private var duration:Number = 0;
        private var alphaRounds:int, alphaSurvived:int, humanRounds:int, humanSurvived:int;
        private var snapshots:Array, initial:Boolean, entered:Boolean;
        private var firstInfection:Number, turned:Number;
        private const TIMES:Array = [20,30,45,60,90,120,135,165];

        public function MatchChecks() {
            options = loaderInfo.parameters;
            rounds = options.rounds ? int(options.rounds) : 2;
            hz = options.hz ? int(options.hz) : 60;
            seed = options.seed ? uint(options.seed) : 24091;
            mode = int(options.mode);
            first = int(options.first);
            cfg.count = int(options.count)==12 ? 12 : 16;
            cfg.hunter = options.hunter!=null ? int(options.hunter) : 1;
            cfg.difficulty = options.difficulty ? int(options.difficulty) : 1;
            cfg.mode = mode;
            cfg.rounds = Math.max(5,rounds);
            cfg.vol = 0;
            cfg.voice = false;
            cfg.infect = options.lethal=="1";
            cfg.serum = options.serum!="0";
            cfg.starters = options.starters!=null ? int(options.starters) : 6;
            cfg.squad = options.squad!=null ? int(options.squad) : 2;
            cfg.bonus = options.bonus!=null ? int(options.bonus) : 25;
            cfg.checkRules();
            cfg.enhance = options.enhance=="1";
            cfg.coordination=options.coordination!=null ? int(options.coordination) : 0;
            cfg.sensitivity = 1;
            cfg.strain = cfg.bag = 0;
            cfg.bags = [["A080","B006","C002","D009"],["A113","B036","C012","D016"],["A009","B003","C032","D010"]];
            if (options.arena) {
                var selected:Array=[];
                for each (var arena:Object in levels) {
                    if (String(options.arena).split(",").indexOf(arena.id)>=0) selected.push(arena);
                }
                levels=selected;
            }
            bank.items = MotionKit.items();
            input = new Controls(stage);
            clock = getTimer();
            trace("RUN",seed,hz,rounds,mode,cfg.difficulty,"hunter",cfg.hunter,"count",cfg.count,"input",options.idle ? "idle" : "scripted");
            addEventListener(Event.ENTER_FRAME,advance);
        }

        private function check(ok:Boolean, why:String):void {
            if (!ok) { errors++; trace("FAIL",game.map.id,game.roundNo,why); }
        }

        private function beginMap():Boolean {
            if (levelIndex>=levels.length) return false;
            var meta:Object = levels[levelIndex++];
            var bytes:ByteArray = new ByteArray();
            bytes.endian = Endian.LITTLE_ENDIAN;
            bytes.writeUTFBytes("DLV1");
            bytes.writeUnsignedInt(0);
            bytes.writeUTFBytes(JSON.stringify(meta));
            bytes.position = 4;
            bytes.writeUnsignedInt(bytes.length-8);
            var level:Levels = new Levels(null,bytes);
            cfg.map = Settings.MAPS.indexOf(level.id);
            cfg.side = first;
            var audio:AudioBus = new AudioBus(cfg);
            audio.quiet = true;
            game = new Match(level,cfg,bank,audio,input,seed+cfg.map*1019);
            beginRound();
            return true;
        }

        private function beginRound():void {
            input.clear();
            tick = landings = sample = 0;
            snapshots = [];
            firstInfection = turned = -1;
            entered = false;
            me = game.me;
            if (options.metrics=="1") probe=new MatchTelemetry(game,hz);
            if (options.swipes=="1") swipe=new ClawSamples(game);
            initial = me.marked;
            initialKills = me.kills;
            initialDown = me.down;
            rival = null;
            start = getTimer();
            check(initial==(cfg.side==1),"local starting side");
            check(game.units.length==cfg.count && !game.autoTest,"full roster");
            trace("BEGIN",game.map.id,game.roundNo,initial ? "mother" : "human",game.ultimate);
        }

        private function press(k:int, value:Boolean):void {
            input.taps[k] = value && !input.held[k];
            input.released[k] = !value && input.held[k];
            input.held[k] = value;
        }

        // Run the opening box lane, defend that position in short bursts,
        // and approach a visible rival with melee. No direct calls to hit,
        // infect, reposition, select a bot target, or set health.
        private function drive():void {
            if (options.idle || !me.active) return;
            var p:Motor = me.body;
            if (!game.started) {
                var d:Object = game.map.drills[0];
                var run:Boolean = game.elapsed<3.8 && landings<d.heights.length;
                if (game.map.id=="fort" && landings==1 && p.z<8.12) run = false;
                press(87,run);
                press(32,game.elapsed>=.4 && game.elapsed<3.6 && landings<d.heights.length);
                return;
            }
            if (tick%int(hz/5)==0 || !rival || !rival.active || rival.infected==me.infected) {
                rival = null;
                var best:Number = Infinity;
                for each (var other:Fighter in game.units) {
                    if (!other.active || other.infected==me.infected || other.vanish>0) continue;
                    var score:Number = Match.distance(p,other.body)+(game.canSee(p,other.body) ? 0 : 30);
                    if (score<best) { rival = other; best = score; }
                }
            }
            if (!rival) return;
            var q:Motor = rival.body;
            var distance:Number = Match.distance(p,q);
            var yaw:Number = Math.atan2(p.x-q.x,p.z-q.z);
            var pitch:Number = Math.atan2(q.chestY-p.eyeY,
                Math.sqrt((p.x-q.x)*(p.x-q.x)+(p.z-q.z)*(p.z-q.z)));
            var ax:Number = yaw-game.cam.yaw+.031*Math.sin(game.elapsed*7.6);
            ax = Math.atan2(Math.sin(ax),Math.cos(ax));
            var ay:Number = pitch-game.cam.pitch+.021*Math.sin(game.elapsed*5.9);
            input.dx = -Math.max(-5/hz,Math.min(5/hz,ax*.21))/.0022;
            input.dy = -Math.max(-4/hz,Math.min(4/hz,ay*.21))/.0022;
            var close:Boolean = me.infected || me.hero;
            var clear:Boolean = game.canSee(p,q);
            press(87,close && Math.abs(ax)<1 && distance>(me.hero ? 2 : 1.1));
            press(32,close && p.grounded && (p.blocked || q.y>p.y+.68 && distance<3));
            press(70,me.infected && me.cool<=0 && distance<10 && clear);
            press(69,game.finale && ((!me.infected && !me.hero) || me.alpha && !me.ascended));
            press(1,clear && Math.abs(ax)<.16 && !close && (tick%hz)<hz*.81);
            press(2,clear && Math.abs(ax)<.44 && close && distance<(me.hero ? 3.2 : 1.92));
        }

        private function advance(event:Event):void {
            if (!game && !beginMap()) {
                removeEventListener(Event.ENTER_FRAME,advance);
                trace("MATCHES",matches,"humanWins",wins,"mutantWins",matches-wins,
                    "finalWave",finalRounds,"meanSeconds",(duration/Math.max(1,matches)).toFixed(2),
                    "permanent",permanent,"early",early,"uninfected",humanSurvived,humanRounds,
                    "motherNotEliminated",alphaSurvived,alphaRounds,"errors",errors,"ms",getTimer()-clock);
                fscommand("quit");
                return;
            }
            for (var i:int=0; i<240; i++) {
                input.endFrame();
                if (game.over>0) {
                    cfg.side = (first+game.roundNo)%2;
                    input.taps[13] = true;
                    game.step(1/hz);
                    beginRound();
                }
                drive();
                game.step(1/hz);
                tick++;
                if (probe) probe.step(tick);
                if (swipe) swipe.step(tick);
                if (!game.started && me.body.landed) landings++;
                if (!entered && game.started) {
                    check(game.elapsed>=15-.000001 && game.elapsed<=15+1.1/hz && game.mutants==cfg.starters,"incubation");
                    entered = true;
                }
                if (game.started && game.humans<cfg.count-cfg.starters && firstInfection<0) firstInfection = game.elapsed;
                if (me.infected && turned<0) turned = game.elapsed;
                if (sample<TIMES.length && game.elapsed>=TIMES[sample]) {
                    snapshots.push(game.humans);
                    sample++;
                }
                if (game.over>0 || tick>181*hz) {
                    check(game.over>0 && game.elapsed<181,"round termination");
                    if (game.elapsed<20) early++;
                    if (game.won) wins++;
                    if (game.finale) finalRounds++;
                    duration += game.elapsed;
                    matches++;
                    if (initial) {
                        alphaRounds++;
                        if (!me.out) alphaSurvived++;
                    } else {
                        humanRounds++;
                        if (!me.infected) humanSurvived++;
                    }
                    var damage:int = 0, cuts:int = 0, mothers:int=0, recoveries:int=0, converted:int=0;
                    for each (var f:Fighter in game.units) {
                        damage += f.roundDamage;
                        if (f.alpha) mothers++;
                        recoveries+=f.returns;converted+=f.clawed;
                        if (f!=me) check(f.returns<=f.clawed,"AI cure must follow a personal infection");
                        check(!(f.alpha && (f.dose>0 || f.injection>0)),"mother cure");
                        check(f.alpha || !f.guarded,"unshielded runner");
                        check(f.body.y>-4 && isFinite(f.body.x+f.body.y+f.body.z),"actor stayed in arena");
                        if (f.out) cuts++;
                    }
                    check(mothers==1,"one mother per round");
                    check(game.strength==Math.min(250,100+converted*cfg.bonus),"team attack tracks only infections");
                    check(game.mutants==cfg.starters+converted-recoveries-cuts,"mutant roster accounting");
                    check(game.eliminated==cuts && game.cures==recoveries && game.infections==converted,"team HUD event counters");
                    var sheet:RoundBook=game.history.current;
                    check(sheet.winner==(game.won ? 1 : -1) && sheet.mutants==game.mutants &&
                        sheet.power==game.strength && sheet.infections==converted && sheet.returns==recoveries &&
                        sheet.eliminations==cuts && sheet.opening==cfg.starters,"Tab ledger and actual roster");
                    var rp:int=100,roster:int=0,doses:int=0;
                    for each (var entry:Object in sheet.lines) {
                        if (entry.kind=="inject") doses++;
                        if (entry.kind=="return") doses--;
                        roster+=entry.delta;rp+=entry.gain;
                        check(rp==entry.power && entry.count==roster && roster>=0 && roster<=cfg.count &&
                            (entry.kind=="infect" || entry.gain==0) && doses>=0,"running record");
                    }
                    check(rp==game.strength && roster==game.mutants && doses==sheet.pending,"complete record");
                    for each (f in game.units) {
                        var r:Object=sheet.rows[f.id];
                        check(r.kills+r.converts==f.chain && r.converts==f.clawed && r.cures==f.returns &&
                            r.damage==f.roundDamage && r.points==f.roundPoints,"Tab round totals");
                    }
                    permanent += cuts;
                    trace("RESULT",game.map.id,game.roundNo,initial ? "mother" : "human",
                          game.won ? "humans" : "mutants",game.elapsed.toFixed(2),
                          "first",firstInfection.toFixed(2),"humanTrace",snapshots.join("/"),
                          "left",game.humans,game.mutants,"cuts",cuts,"damage",damage,
                          "local",turned.toFixed(2),me.kills-initialKills,me.down-initialDown,
                          "boxes",landings,"ms",getTimer()-start,"remedies",recoveries,"probe",probe ? JSON.stringify(probe.stats) : "-");
                    if (game.roundNo>=rounds || tick>181*hz) { game = null; break; }
                }
            }
        }
    }
}

package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Reconcile the live roster against the timeline without reading the HUD. */
    public final class LogChecks extends Sprite {
        private var input:Controls,cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var g:Match,h:ScoreHistory,b:RoundBook,me:Fighter,mother:Fighter;
        private var runners:Array=[],humans:Array=[],count:int,errors:int;
        public function LogChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function verify(ok:Boolean,why:String):void {
            count++;
            if (!ok) {errors++;trace("FAIL",g.map.id,g.roundNo,why,count);}
        }
        private function tick(n:int=1):void {
            while (n-->0) {g.step(1/60);input.endFrame();}
        }
        private function tap(code:int):void {input.taps[code]=true;tick();}
        private function setup(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);
            data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            cfg.resetRules();cfg.side=0;cfg.count=16;cfg.starters=6;
            cfg.infect=false;cfg.serum=true;cfg.mode=0;
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            input.clear();g=new Match(new Levels(null,data),cfg,bank,audio,input,4201);
            g.autoTest=true;h=g.history;b=h.current;me=g.me;
            tick(899);b.snapshot(g);
            verify(!b.open && b.lines.length==0 && !b.opening,"hide outbreak");
            for each (var row:Object in b.rows) verify(!row.initial && row.side==0,"no early flag");
            cfg.starters=9;tick();
            verify(b.opening==6 && b.lines.length==1 && b.power==100,"real opening, not preferences");
            runners=[];humans=[];
            for each (var f:Fighter in g.units) {
                if (f.alpha) mother=f;
                else if (f.infected) runners.push(f);
                else if (f!=me) humans.push(f);
            }
            verify(b.lines[0].actor==mother.name && b.rows[mother.id].initial==3,"one mother");
        }
        private function balance():void {
            tick();b.snapshot(g);
            verify(b.mutants==g.mutants && b.infections==g.infections && b.returns==g.cures &&
                b.eliminations==g.eliminated && b.power==g.strength,"round totals");
            var n:int=0,p:int=100,wait:int=0;
            for each (var line:Object in b.lines) {
                n+=line.delta;p+=line.gain;
                if (line.kind=="infect") verify(line.delta==1 && line.target.length>0,"source -> target");
                else verify(!line.gain,"attacks only increase on an infection");
                verify(line.power==p && line.count==n && n>=0 && n<=cfg.count,"running balance");
                if (line.kind=="inject") wait++;
                if (line.kind=="return") wait--;
            }
            verify(wait==b.pending && n==g.mutants && p==g.strength,"pending balance");
            for each (var f:Fighter in g.units) {
                var r:Object=b.rows[f.id];
                verify(r.name==f.name && r.kills+r.converts==f.chain && r.converts==f.clawed &&
                    r.cures==f.returns && r.damage==f.roundDamage && r.points==f.roundPoints,
                    "personal totals "+f.id);
            }
        }
        private function exercise():void {
            var a:Fighter=runners[0],t:Fighter=humans[0],v:Fighter=humans[1];
            for (var i:int=0;i<5;i++) g.scratch(a,me,false);
            verify(b.rows[0].guard==5 && b.lines.length==1 && !a.dose,"blocked hits");
            g.scratch(a,t,false);tick(45);
            verify(a.dose>0 && !a.secured && b.lines.length==1,"AI claw only");
            g.scratch(a,t,false);tick(60);
            verify(a.injection>0 && b.pending==1 && b.infections==1 && b.returns==0 &&
                b.lines[2].target==t.name && b.lines[2].reason=="感染得药","AI inject after conversion");
            g.damage(me,a,24000,true,true,"刺刀");
            verify(!a.out && b.lines[3].kind=="saved" && !b.eliminations,"cut into confirmed dose");
            tick(120);verify(!a.infected && b.returns==1 && !b.pending,"single debit");
            g.damage(me,runners[1],24000,true,true,"枪托");
            g.damage(me,runners[2],24000,false,false,"枪");
            verify(b.rows[0].kills==3 && b.rows[0].cuts==2 && b.rows[0].heads==2 &&
                b.eliminations==1 && b.power==125,"gun vs cut and heads");
            balance();
            tick(250);balance();
            cfg.bonus=17;
            for (i=0;i<9;i++) {
                g.scratch(mother,me,true);
                verify(me.infected && me.chain==3 && !mother.dose,"recurring infections, same chain");
                v.hp=100;
                g.scratch(me,v,false);
                verify(v.hp==44 && !v.infected && me.dose>0,"player can use nonlethal swipe");
                tap(69);verify(me.injection>0 && b.pending==1 &&
                    b.lines[b.lines.length-1].reason=="有效爪击得药","player dose source");
                tick(121);verify(!me.infected && b.rows[0].cures==i+1 && !b.pending,"unlimited successful doses");
                tick(121);
            }
            balance();
            verify(g.strength==250 && b.infections==10 && b.returns==10,"dynamic bonus cap");
            input.held[9]=true;
            tap(37);verify(h.panel==2 && h.end==b.lines.length,"timeline");
            tap(38);var anchor:int=h.end;
            var time:Number=g.remaining;
            g.damage(me,runners[3],25000,true,false,"刀");
            tick(61);verify(h.end==anchor && g.remaining<time-1,"keep cursor while game runs");
            tap(38);verify(h.end==anchor-ScoreHistory.PAGE,"older");
            tap(40);verify(h.end==anchor,"newer");
            tap(35);verify(h.end==b.lines.length,"end");
            g.remaining=.01;tick(350);
            var frozen:Number=g.over;
            tick(60);verify(frozen>0 && frozen<=5 && g.over==frozen && g.roundNo==1,"hold after round");
            var cached:String=JSON.stringify(b);
            tap(13);verify(g.roundNo==2 && h.books.length==2 && h.current!=b &&
                h.panel==0 && !me.chain && me.kills==4,"next round");
            tap(33);verify(h.selected==b && b.winner==1 && JSON.stringify(b)==cached,"previous round");
            tap(34);verify(h.selected==h.current && !h.current.open,"current round");
            tap(33);input.held[9]=false;tick();
            verify(h.panel==0 && h.selected==h.current,"reopen on current totals");
            tick(902);verify(h.current.opening==9 && JSON.stringify(b)==cached,"snapshot survives next round");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            for each (var meta:Object in MotionMaps.all()) {setup(meta);exercise();}
            trace("HISTORY checks",count,"errors",errors);
            fscommand("quit");
        }
    }
}

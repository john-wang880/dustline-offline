package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Diagnostic with no preassigned goal. The sentry is stationary
     * and fires audible blanks. A hunter has to find the rooftop and
     * complete a real claw attack using normal perceptions and physics. */
    public final class AssaultChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match,brain:Tactics;
        private var count:int,errors:int,paths:int,success:int,lost:int,late:int,extended:int;
        private var ticks:int=2100;
        private const DT:Number=1/60;
        public function AssaultChecks() {
            input=new Controls(stage);bank.items=MotionKit.items();
            if (loaderInfo.parameters.extended=="1") ticks=3600;
            cfg.vol=0;cfg.voice=cfg.effects=false;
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
            cfg.resetRules();cfg.mode=1;cfg.side=0;cfg.count=16;cfg.starters=1;
            cfg.hunter=2;cfg.infect=true;
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            game=new Match(new Levels(null,data),cfg,bank,audio,input,720757+cursor);
            game.started=true;brain=new Tactics(game);
        }
        private function assault(slot:int):void {
            var point:Array=game.guide.spot(slot);
            var actor:int=0;
            for each (var sp:Object in game.map.spawns) {
                var h:Fighter=game.units[15],u:Fighter=game.units[1+actor%14];
                var verbose:Boolean=loaderInfo.parameters.explain==game.map.id+"_"+(slot+1)+"_"+actor;
                for each (var f:Fighter in game.units) f.active=false;
                game.strength=100;
                var before:int=u.clawed;
                u.form(true);h.form(false);
                h.protect=u.rest=0;h.yaw=Math.PI;
                var p:Motor=u.body,q:Motor=h.body;
                q.reset(point[0],point[1]+.018,point[2]);p.reset(sp.x,sp.y+.018,sp.z);
                u.yaw=Number(sp.yaw);game.team=[p,q];
                paths++;
                var d:Number=Match.distance(p,q),nearest:Number=d,first:int=-1,seen:int=-1;
                var switches:int=0,jumps:int=0,attacks:int=0,climbs:int=0;
                var turns:int=0,known:Boolean=false,ok:Boolean=true,lastX:Number=0,lastZ:Number=0;
                for (var i:int=0;i<ticks && !h.infected;i++) {
                    game.clock+=DT;
                    h.method="shot";h.attack=(i%78<24)?.12:0;
                    var x:Number=p.x,y:Number=p.y,z:Number=p.z;
                    u.tick(DT);brain.step(u,DT);
                    var visible:Boolean=u.enemy!=null;
                    if (visible && seen<0) seen=i;
                    if (first<0 && (visible || u.senses.reason!="" && u.senses.reason!="patrol")) first=i;
                    if (u.wind>0 && u.attack==u.span) attacks++;
                    if (known!=visible) switches++;
                    known=visible;
                    if (p.launched) jumps++;
                    if (p.climbing) climbs++;
                    var dx:Number=p.x-x,dz:Number=p.z-z;
                    if (dx*dx+dz*dz>.0225 || Math.abs(p.y-y)>.46 || !isFinite(p.x+p.y+p.z) || p.y<-.2) ok=false;
                    if (i%18==0) {
                        if (p.vx*lastX+p.vz*lastZ< -11) turns++;
                        lastX=p.vx;lastZ=p.vz;
                    }
                    if (verbose && (i%18==0 || p.launched))
                        trace("HUNT",i,p.x.toFixed(2),p.y.toFixed(2),p.z.toFixed(2),known?"enemy":u.senses.reason,
                            p.launched,p.climbing,u.pilot.cover.active,u.skill.toFixed(2));
                    nearest=Math.min(nearest,Match.distance(p,q));
                }
                if (h.infected) success++;
                if (i>2100) extended++;
                if (d<29) check(h.infected && i<=2100,"same-area hunter reached an audible roof");
                if (first<0) lost++;
                if (first>=0 && i-first>960) late++;
                trace("ASSAULT",game.map.id,slot+1,actor,d.toFixed(1),nearest.toFixed(2),i,first,seen,
                    jumps,climbs,turns,switches,attacks,int(h.infected));
                check(ok,"valid motion "+slot+" start "+actor);
                if (h.infected) check(first>=0 && seen>=0 && u.clawed==before+1 && game.strength==125,"must find, see and infect");
                actor++;
            }
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                check(paths>=512 && success>=paths*.98 && late<=3,"most searches find a loud opponent");
                trace("ASSAULTS",success,"/",paths,"over35",extended,"unknown",lost,"late",late,count,"checks",errors,"errors");
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for (var i:int=0;i<4;i++) assault(i);
        }
    }
}

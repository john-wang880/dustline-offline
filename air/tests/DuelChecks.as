package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Duel field. The hero and pursuers use the shipping Tactics and
     * contact code, with no manipulation after their starting positions. */
    public final class DuelChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive(),keys:Controls;
        private var m:Match,hero:Fighter,ai:Tactics,group:Array;
        private var checks:int=0,errors:int=0;
        public function DuelChecks() {
            cfg.mode=1;cfg.vol=0;cfg.voice=false;cfg.effects=false;cfg.side=0;
            bank.items=MotionKit.items();keys=new Controls(stage);
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,key:String):void {
            if (!ok) {trace("FAIL",m.map.id,key,checks);errors++;}
            checks++;
        }
        private function fresh(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            var audio:AudioBus=new AudioBus(cfg);audio.quiet=true;
            m=new Match(new Levels(null,data),cfg,bank,audio,keys,3611);ai=new Tactics(m);
            m.world.load([[0,-.5,0,130,1,130]]);
        }
        private function place(count:int,seed:int,canRush:Boolean):void {
            m.clock=20;m.over=0;
            m.started=m.autoTest=true;m.strength=250;
            for each (var f:Fighter in m.units) f.active=false;
            var before:Boolean=(seed&1)==1;
            hero=m.units[before?14:1];
            hero.form(false,true,true);hero.protect=hero.rest=0;
            hero.body.reset(0,0,0);
            var a0:Number=(seed%5)*.42;
            hero.yaw=a0+((seed%3)-1)*.55;
            group=[];
            for (var j:int=0;j<count;j++) {
                f=m.units[2+(seed*7+j)%11];
                group.push(f);
                f.form(true);f.rest=0;f.cool=canRush?0:30;f.lifeAge=2;
                var a:Number=a0+(j==0?0:(j%2==1?1:-1)*(.22+.126*(seed%10)));
                var gap:Number=3.18+(seed%12)*.39+j*.32;
                f.body.reset(-Math.sin(a)*gap,0,-Math.cos(a)*gap);f.yaw=a+Math.PI;
            }
        }
        private function play(n:int,hz:int,level:int,canRush:Boolean):void {
            cfg.hunter=level;
            var dt:Number=1/hz;
            var swung:int=0,cuts:int=0,starts:int=0,hits:int=0;
            var firsts:int=0,both:int=0,time:Number=0,late:int=0;
            var inspect:Boolean=Boolean(loaderInfo.parameters.detail);
            for (var j:int=0;j<24;j++) {
                place(n,j,canRush);
                var cut:int=0,damaged:Boolean=false;
                for (var t:int=0;t<4*hz;t++) {
                    m.clock+=dt;
                    m.team.length=0;
                    for each (var f:Fighter in m.units) if (f.active) {
                        f.tick(dt);
                        m.team.push(f.body);
                    }
                    var alive:int=0;
                    for each (f in m.units) if (f.active) {
                        var last:int=f.roundDamage;
                        ai.step(f,dt);
                        if (f==hero) {
                            if (f.attack>0 && f.attack==f.span) swung++;
                            if (f.roundDamage>last) {cuts++;cut++;}
                        } else {
                            if (f.attack>0 && f.attack==f.span) starts++;
                            if (f.roundDamage>last) {hits++;damaged=true;}
                            if (f.active) alive++;
                        }
                    }
                    if (inspect && n==1 && hz==60 && level==2 && (j==5 || j==12)) {
                        f=group[0];
                        trace("DUELT",j,int(canRush),t,Match.distance(f.body,hero.body).toFixed(2),f.pilot.duel.side,
                            f.attack.toFixed(2),hero.attack.toFixed(2),hero.hp,f.hp);
                    }
                    if (!alive || cut==n || hero.infected) break;
                }
                if (damaged) firsts++;
                if (cut==n) both++;
                if (t>=hz*4) late++;
                time+=t*dt;
                check(!hero.infected && hero.hp<=7000,"hero state");
                for each (f in group) check(!f.active?f.out:f.hp==3000,"clean contact");
            }
            if (n==1 && level==2 && !canRush) check(firsts>=18,"step into claw range before the blade falls");
            check(starts>=hits && swung>=cuts && swung>0 && starts>0,"attack counters");
            trace("DUELS",hz,level,n,int(canRush),swung,cuts,starts,hits,firsts,both,time.toFixed(1),late);
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            fresh(MotionMaps.all()[0]);
            for each (var hz:int in [30,60,120])
                for (var level:int=1;level<=2;level++)
                    for (var n:int=1;n<=3;n++) {
                        play(n,hz,level,false);
                        play(n,hz,level,true);
                    }
            trace("DUEL checks",checks,"errors",errors);
            fscommand("quit");
        }
    }
}

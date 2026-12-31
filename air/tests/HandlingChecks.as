package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.geom.Vector3D;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    public final class HandlingChecks extends Sprite {
        private var bank:Archive=new Archive(),input:Controls;
        private var arena:Levels,n:int,errors:int;
        private const DT:Number=1/60;
        public function HandlingChecks() {
            var bytes:ByteArray=new ByteArray();
            bytes.endian=Endian.LITTLE_ENDIAN;
            bytes.writeUTFBytes("DLV1");bytes.writeUnsignedInt(0);
            bytes.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            bytes.position=4;bytes.writeUnsignedInt(bytes.length-8);
            arena=new Levels(null,bytes);
            bank.items=MotionKit.items();
            input=new Controls(stage);
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,msg:String):void {
            if (!ok) {errors++;trace("FAIL",msg,n);}
            n++;
        }
        private function round(fx:Boolean=true):Match {
            input.clear();
            var cfg:Settings=new Settings(false);
            cfg.mode=3;cfg.vol=0;cfg.effects=fx;cfg.bags[0]=["A033","B006","C003","D009"];
            var sound:AudioBus=new AudioBus(cfg);sound.quiet=true;
            var game:Match=new Match(arena,cfg,bank,sound,input,25321);
            game.autoTest=true;
            game.arms.select(0,true);
            game.units[1].maxHP=game.units[1].hp=1000000;
            return game;
        }
        private function fire(g:Match,ticks:int):Array {
            var ejected:int=0,bounces:int=0,hits:int=0,damage:int=0;
            for (var i:int=0;i<ticks;i++) {
                input.held[1]=i<80;input.taps[1]=i==0;
                var hp:int=g.units[1].hp;
                g.step(DT);input.endFrame();
                if (hp>g.units[1].hp) {hits++;damage+=hp-g.units[1].hp;}
                for each (var p:SpentCase in g.brass.items) {
                    if (p.age<0) continue;
                    ejected=Math.max(p.index,ejected);
                    check(isFinite(p.x+p.y+p.z+p.tilt+p.yaw+p.vx+p.vy+p.vz) && p.y>-.11,"finite sweep");
                    if (p.bounces) bounces++;
                }
            }
            check(g.brass.items.length==0,"expire cases");
            check(hits>0 && damage>0,"contact with range target");
            if (g.cfg.effects) check(ejected>=10 && bounces>0,"cases fly, settle and bounce");
            else check(!ejected,"turn off effects");
            return [g.arms.mag[0],g.arms.reserve[0],hits,damage,g.me.points,g.me.kills,g.cam.aimPitch,g.cam.aimYaw,g.rand()];
        }
        private function pool(g:Match):void {
            var tray:BrassTray=g.brass,a:Arsenal=g.arms;
            a.side=0;
            for (var i:int=0;i<50;i++) tray.fire(a);
            check(tray.items.length==BrassTray.LIMIT,"bounded pool");
            check(tray.items[0].side==-1 && tray.items[1].side==1,"independent ports");
            tray.step(g,.045);
            check(tray.items.length==BrassTray.LIMIT && tray.items[0].vx*tray.items[1].vx<0,"opposite paths");
            var x:Number=tray.items[0].x,z:Number=tray.items[0].z;
            g.cam.look(640,0,0);tray.step(g,.001);
            check(Math.abs(tray.items[0].x-x)<.01 && Math.abs(tray.items[0].z-z)<.01,"remains in world");
            g.cfg.effects=false;tray.step(g,DT);check(!tray.items.length,"disable clears pool");
            g.cfg.effects=true;tray.fire(a);a.select(2,true);tray.step(g,.063);
            check(!tray.items.length,"cancel unextracted case after a switch");
        }
        private function cycle(r:Object):void {
            var span:Number=CycleClock.span(r),port:Number=CycleClock.port(r);
            var m:Array=r.shots,clip:Array=r.clips[m[0]];
            check(port==BrassTray.delay(r) && port>0 && port<span*.54,"manual release "+r.id);
            check(CycleClock.sample(r,0)==clip[0]+m[2][0],"first authored pulse "+r.id);
            var end:int=m[2].length>1 ? clip[0]+m[2][1]-1 : clip[1];
            check(CycleClock.sample(r,span)==end,"return without a second shot");
            if (r.id=="A041") check(Math.abs(CycleClock.sample(r,port)-57)<.001,"pump at rear stop");
            for each (var fps:int in [30,60,120]) {
                var previous:Number=clip[0],opened:Boolean=false;
                for (var n:int=0;n<Math.ceil(span*fps)+1;n++) {
                    var p:ViewPose=new ViewPose();
                    CycleClock.move(p,r,n/fps);
                    var f:Number=CycleClock.sample(r,n/fps);
                    check(f>=previous && f<=end && isFinite(p.x+p.y+p.z+p.rx+p.ry+p.rz) &&
                        Math.abs(p.rz)<=.25 && Math.abs(p.z)<.034,"safe rack travel "+r.id);
                    if (p.z>.016) opened=true;
                    previous=f;
                }
                check(opened && p.y==0 && p.z==0 && p.rx==0 && p.ry==0 && p.rz==0,"rest at end");
            }
        }
        private function ribbon():void {
            var r:BladeRibbon=new BladeRibbon(),p:Vector3D=new Vector3D(650,402);
            for (var i:int=0;i<40;i++) {
                p.x-=3;r.record(p,"C003",i/120,i/120);
                check(r.count==Math.min(18,i+1),"bounded blade history");
            }
            r.record(p,"C003",39/120,39/120);check(r.count==18,"pause");
            r.record(p,"C003",.4,.001);check(r.count==1,"new slash");
            r.record(p,"C003",.42,.021);check(r.count==2,"move");
            r.record(p,"C002",.43,.031);check(r.count==1,"equipment");
            r.record(p,"C002",.62,.04);check(r.count==1,"frame gap");
            r.record(null,"C002",.64,.06);check(r.count==0,"off camera");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            var types:Array=[0,0,0,0,0];
            for (var id:String in bank.items) {
                var r:Object=bank.items[id],kind:int=BrassTray.kind(r);
                types[kind]++;
                if (kind && CycleClock.manual(r)) cycle(r);
                check(kind>=0 && kind<=4 && (!kind || BrassTray.delay(r)>0 &&
                    BrassTray.delay(r)<r.stats.period),"ejection delay "+id);
            }
            for each (id in ["A084","A135","A110","A125","A095","B038","B014","B019","B028","C002","D009"])
                check(!BrassTray.kind(bank.items[id]),"no casing "+id);
            check(BrassTray.kind(bank.items.B006)==1 && BrassTray.kind(bank.items.A033)==2 &&
                  BrassTray.kind(bank.items.A009)==3 && BrassTray.kind(bank.items.A041)==4,"four profiles");
            check(BrassTray.delay(bank.items.A009)>.21 && BrassTray.delay(bank.items.A041)>.1,"manual extraction");
            var shown:Array=fire(round(),180),hidden:Array=fire(round(false),180);
            check(shown.join(",")==hidden.join(","),"effects preserve damage, ammo, score, recoil and RNG");
            pool(round());ribbon();
            trace("SHELLS",types.join("/"),"REPLAY",shown.join("/"));
            trace("HANDLING",n,"checks",errors,"errors");
            fscommand("quit");
        }
    }
}

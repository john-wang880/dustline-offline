package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Compare one outbreak step with an uninterrupted human trajectory. */
    public final class TransitionChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private const DT:Number=1/60;
        public function TransitionChecks() {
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
        private function setup(p:Motor,at:Array,pose:int):void {
            p.reset(at[0],at[1]+.015,at[2]);
            if (pose==0) return;
            for (var i:int=0;i<14;i++)
                p.step(DT,0,0,0,(pose>=2 && i==0) || (pose==4 && i==4),pose==1 || pose==3);
        }
        private function compare(p:Motor,q:Motor):Boolean {
            return Math.abs(p.x-q.x)+Math.abs(p.y-q.y)+Math.abs(p.z-q.z)+
                Math.abs(p.vx-q.vx)+Math.abs(p.vy-q.vy)+Math.abs(p.vz-q.vz)+
                Math.abs(p.eyeY-q.eyeY)+Math.abs(p.tuckRatio-q.tuckRatio)<.000001 &&
                p.climbing==q.climbing && p.grounded==q.grounded;
        }
        private function conversion(at:Array,pose:int,hz:int,side:int):void {
            input.clear();cfg.side=side;cfg.serum=false;cfg.infect=true;
            game.start();game.autoTest=true;
            game.elapsed=15-1/hz;game.remaining=165+1/hz;
            var p:Motor=game.me.body,q:Motor=new Motor(game.world);
            setup(p,at,pose);setup(q,at,pose);
            input.held[67]=pose==1 || pose==3;
            game.cam.yaw=.713;game.cam.pitch=-.193;
            game.step(1/hz);q.step(1/hz,0,0,0,false,input.held[67]);
            var kind:String=pose+" at "+hz+"Hz, side "+side;
            check(game.started && game.me.infected==(side==1),"selection "+kind);
            if (side==0) {
                for each (var f:Fighter in game.units) if (f.alpha) {
                    p.vx=q.vx=2.03;p.vz=q.vz=-1.14;
                    game.me.protect=0;
                    check(game.scratch(f,game.me,true),"claw registered "+kind);
                    break;
                }
            }
            check(game.me.infected && game.me.alpha==(side==1) && game.me.protect==0,"conversion "+kind);
            check(compare(p,q),"unbroken trajectory "+kind+" y="+p.y+" expect "+q.y);
            var lens:Lens=game.cam.view();
            check(game.watched==game.me && Math.abs(game.cam.yaw-.713)<.000001 &&
                  Math.abs(game.cam.pitch+.193)<.000001 &&
                  Math.abs(lens.eye.x-q.x)+Math.abs(lens.eye.z-q.z)<.000001 && Math.abs(lens.eye.y-q.eyeY)<.005,
                  "camera stays with body "+kind);
            for (var i:int=0;i<3;i++) {
                game.step(1/hz);q.step(1/hz,0,0,0,false,input.held[67]);
                check(compare(p,q),"continued trajectory "+kind+" step "+i);
            }
        }
        private function remains(f:Fighter):Object {
            for each (var row:Object in game.drawItems()) if (row.id==f.id) return row;
            return null;
        }
        private function casualties(post:Array):void {
            input.clear();cfg.side=0;cfg.starters=3;
            game.start();game.autoTest=true;game.elapsed=15-DT;
            game.step(DT);
            var targets:Array=[];
            for each (var f:Fighter in game.units) if (f.infected) targets.push(f);
            var down:Fighter=targets[0],gun:Fighter=targets[1],last:Fighter=targets[2];
            setup(down.body,post,2);
            check(!down.body.grounded,"test starts midair");
            game.damage(game.me,down,99999,true,true,"刺刀");
            game.damage(game.me,gun,99999,false,false,"步枪");
            check(down.out && !gun.out,"melee eliminates, rifle respawns");
            var i:int;
            for (i=0;i<104;i++) game.step(DT);
            var row:Object=remains(down);
            check(row!=null && row.dead==1 && !row.airborne && Math.abs(row.y-post[1])<.06,
                "grounded final melee pose at post "+post+" height "+(row?row.y:"missing"));
            check(remains(gun)==null && !gun.active,"rifle casualty expires before respawn");
            check(game.team.indexOf(down.body)<0 && game.eliminated==1 && game.strength==100,
                "body is not a target, obstacle, infection or attack bonus");
            for (i=0;i<270;i++) game.step(DT);
            check(gun.active && remains(gun).dead==0 && down.out && !down.active && remains(down)!=null,
                "only the gun victim returns");
            game.damage(game.me,gun,99999,true,false,"枪托");
            game.damage(game.me,last,99999,true,false,"重刀");
            game.step(DT);
            var clock:Number=game.remaining,clip:int=game.arms.mag[0];
            check(game.over>8 && game.arms.stamp>0 && game.blade>3,"reserve final strike time before scores");
            input.held[1]=input.held[2]=true;
            for (i=0;i<89;i++) game.step(DT);
            check(game.arms.stamp<=0 && game.blade>1.5 && game.over>5 && game.remaining==clock &&
                  game.arms.mag[0]==clip,"stamp sound and icon without post-win shooting or timer");
            check(game.over>0 && game.won && game.eliminated==3 && game.strength==100,
                "final cut ends round without stat gain");
            check(remains(gun).dead==1 && remains(last).dead==1 && remains(down).dead==1,
                "last fall completes behind the results banner");
            for (i=0;i<110;i++) game.step(DT);
            check(game.over<=5 && game.over>4.6 && game.blade<=0 && game.combo<=0,
                  "full medal duration then scoreboard");
            input.clear();
            game.start();
            check(remains(down).dead==0 && down.active && !down.out && game.eliminated==0,
                "new round clears old casualties");
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                trace("TRANSITION maps",cursor,"checks",count,"errors",errors);
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for each (var hz:int in [30,60,120])
                for (var pose:int=0;pose<5;pose++)
                    for (var side:int=0;side<2;side++)
                        conversion(game.map.posts[pose%3],pose,hz,side);
            for (var site:int=0;site<3;site++) casualties(game.map.posts[site]);
        }
    }
}

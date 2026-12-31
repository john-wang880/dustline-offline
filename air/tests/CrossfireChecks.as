package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Real projectile contacts for all 25 bot guns, including intervening bodies. */
    public final class CrossfireChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var game:Match,first:Fighter,second:Fighter,guard:Fighter,ally:Fighter;
        private var kit:Array=[],errors:int,count:int;
        public function CrossfireChecks() {
            bank.items=MotionKit.items();cfg.voice=false;cfg.vol=0;
            var b:ByteArray=new ByteArray();
            b.endian=Endian.LITTLE_ENDIAN;
            b.writeUTFBytes("DLV1");b.writeUnsignedInt(0);
            b.writeUTFBytes(JSON.stringify(MotionMaps.all()[0]));
            b.position=4;b.writeUnsignedInt(b.length-8);
            var sound:AudioBus=new AudioBus(cfg);sound.quiet=true;
            game=new Match(new Levels(null,b),cfg,bank,sound,new Controls(stage),3080);
            first=game.units[2];second=game.units[3];guard=game.units[4];ally=game.units[5];
            for (var d:int=0;d<3;d++) {
                cfg.difficulty=d;game.start();
                for each (var f:Fighter in game.units)
                    if (kit.indexOf(f.botCode)<0) kit.push(f.botCode);
            }
            game.started=game.autoTest=true;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,msg:String):void {
            count++;if (ok) return;
            errors++;trace("FAIL",guard.botCode,msg,count);
        }
        private function place(id:String,distance:Number=6,alpha:Boolean=false):Object {
            game.world.load([[0,-.5,0,200,1,200]]);
            for each (var u:Fighter in game.units) u.active=false;
            guard.form(false);guard.botCode=id;
            guard.body.reset(0,0,0);guard.yaw=0;guard.ammo=30;
            ally.form(false);ally.body.reset(0,0,-.84);
            first.form(true,alpha,false,20000);first.body.reset(0,0,-distance);
            second.form(true,false,false,20000);second.body.reset(0,0,-distance-3);
            cfg.effects=true;game.traces.length=0;
            return bank.items[id];
        }
        private function line(id:String):void {
            var gun:Object=place(id,2.9);
            var pierce:Boolean=id=="A117";
            var base:Number=gun.impact.base[0];
            Crossfire.cast(game,guard,gun,0,first.body.chestY,-2.9);
            check(first.hp==20000-base,"centre mass "+(20000-first.hp)+" expected "+base);
            check((second.hp<20000)==pierce && ally.hp==100,"front blocker, pierce and ally");
            var entry:Object=game.traces[0];
            check(game.traces.length==1 && entry.source==guard.id && entry.hit &&
                entry.z< -2.4 && (pierce?entry.z< -5.4:entry.z> -3),"visual contact");
            check(first.slow>0 && first.body.z==-2.9 && first.body.vz==0,"slow without impulse");
            gun=place(id,6);
            game.world.addBox(0,1.1,-2,5,2.2,.16);
            Crossfire.cast(game,guard,gun,0,first.body.chestY,-6);
            check(!game.traces[0].hit && game.traces[0].wall &&
                Math.abs(game.traces[0].z+1.92)<.001 && first.hp==20000 && second.hp==20000,"solid cover");
            gun=place(id,8);
            first.body.reset(4,0,-3);second.body.reset(0,0,-8);
            Crossfire.cast(game,guard,gun,0,second.body.chestY,-8);
            check(first.hp==20000 && second.hp<20000 && !game.events.length,"clear second actor");
            if (gun.stats.pellets>1) {
                gun=place(id,2);first.hp=1;
                var frags:int=guard.kills;
                Crossfire.cast(game,guard,gun,0,first.body.chestY,-2);
                check(guard.kills==frags+1 && !first.active && second.hp==20000 &&
                    first.respawn>0 && !first.out,"no new lane between pellets");
                gun=place(id,19);
                Crossfire.cast(game,guard,gun,0,first.body.chestY,-19);
                check(first.hp<20000 && first.hp>20000-base*.6,"real spread and falloff");
            } else {
                for (var i:int=0;i<2;i++) {
                    gun=place(id,6,i>0);second.active=false;
                    Crossfire.cast(game,guard,gun,0,(Motor.HEIGHT-.165)*(i?1.13:1),-6);
                    check(first.hp==20000-gun.impact.base[1],"head contact "+i);
                    gun=place(id,6,i>0);second.active=false;
                    Crossfire.cast(game,guard,gun,0,.34,-6);
                    check(first.hp==20000-gun.impact.base[2],"lower contact "+i);
                }
            }
            gun=place(id,3.4,true);first.rush(cfg);
            var power:int=first.hp;
            Crossfire.cast(game,guard,gun,0,1.21,-3.4);
            var loss:int=power-first.hp;
            gun=place(id,3.4,true);cfg.effects=false;
            Crossfire.cast(game,guard,gun,0,1.21,-3.4);
            check(!game.traces.length && Math.round((20000-first.hp)*.5)==loss,"shield halves final damage");
            game.events.length=0;
        }
        private function tracking(hz:int):void {
            var gun:Object=place("A033",9);
            var step:Number=1/hz,control:FireControl=guard.aim;
            for (var i:int=0;i<hz;i++) control.follow(guard,first,step,9,true);
            check(control.onTarget && Math.abs(control.errorX)+Math.abs(control.errorY)<.001,"stationary acquisition");
            var p:Motor=first.body;
            for (i=0;i<hz/2;i++) {p.step(step,1,0,5.69,false);control.follow(guard,first,step,9,true);}
            check(control.onTarget && control.errorX<-.072 && control.errorX>-.42,"lead on steady crossing "+hz+" "+control.errorX);
            var peak:Number=0;
            for (i=0;i<hz/5;i++) {
                p.step(step,-1,0,5.69,false);
                control.follow(guard,first,step,9,true);
                peak=Math.max(peak,control.errorX);
            }
            check(peak>.39 && peak<.84,"reversal makes real opening "+hz+" "+peak);
            for (i=0;i<hz;i++) {p.step(step,0,0,0,false);control.follow(guard,first,step,9,true);}
            check(control.onTarget && Math.abs(control.errorX)<.015,"settle on stop");
            for (i=0;i<hz/5;i++) {p.step(step,0,0,0,true);control.follow(guard,first,step,9,true);}
            check(control.errorY<-.14 && control.errorY>=-.56,"jump lag "+control.errorY);
            control.follow(guard,first,step,9,false);
            check(!control.onTarget,"cover prevents discharge");
            first.form(true);p.reset(0,0,-9);
            control.follow(guard,first,step,9,true);
            check(!control.onTarget && Math.abs(control.errorY)<.001 && Math.abs(control.errorX)<.001,"new life cancels old lead");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            check(kit.length==25,"complete arsenal "+kit.length);
            for each (var id:String in kit) line(id);
            for each (var hz:int in [30,60,120]) tracking(hz);
            var gun:Object=place("A080");
            for (var i:int=0;i<48;i++) {
                first.hp=second.hp=20000;
                var f:Number=first.body.z;
                Crossfire.fire(game,guard,second,gun,9,.78,.12);
                check(second.hp==20000,"target behind first row");
                check(first.body.z==f && second.body.z==-9,"no push");
            }
            game.start();check(!game.traces.length,"clear stale effects");
            trace("CROSSFIRE guns",kit.length,"checks",count,"errors",errors);
            fscommand("quit");
        }
    }
}

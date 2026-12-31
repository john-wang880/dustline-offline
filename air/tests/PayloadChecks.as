package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Real releases, fuse timing, ricochets, areas and exposure. */
    public final class PayloadChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int;
        private var marks:Object={};
        public function PayloadChecks() {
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
        private function throwOne(id:String,key:int,quick:Boolean):void {
            preset(id);
            var record:Object=w.item;
            check(record.shell && record.shell.parts.length>0 && record.shell.scale>.5,
                id+" has a released shell and a pivot");
            down(key);step(quick?1:hz);
            check(w.action=="pull" && !w.thrown && !w.projectiles.length,"held in hand");
            up(key);
            var released:Number=game.clock;
            var wait:int=0;
            while (!w.projectiles.length && wait++<hz) step();
            if (!w.projectiles.length) {check(false,id+" failed to launch");return;}
            var shell:Payload=w.projectiles[0];
            check(w.thrown && w.confirmed && w.action=="throw" && w.projectiles.length==1,"single release");
            check(shell.id==id && shell.vz<0 && shell.vz==(key==1?-19.5:-7.8),"long or short");
            var start:Number=record.stats.from_release?released:game.clock-1/hz;
            check(near(shell.ttl+game.clock-start,Number(record.stats.fuse)),id+" correct fuse epoch");
            check(isFinite(shell.renderX+shell.renderY+shell.renderZ) && shell.rotation>0,"shell pose");
            var i:int=0,first:Boolean=false,stable:Boolean=true;
            while (w.projectiles.length && i++<hz*5) {
                var before:Boolean=shell.echo;
                step();
                stable=stable && shell.y>.086 && isFinite(shell.x+shell.y+shell.z);
                if (before!=shell.echo) {
                    first=true;
                    check(id=="D011" && near(shell.ttl+game.clock-start,1.90),"second fuse includes remainder");
                }
            }
            check(!w.projectiles.length && stable && shell.bounces>0,id+" floor and lifespan");
            check(first==(id=="D011") && w.thrown && w.slot==0,"correct count, auto-return");
            var duration:Number=game.clock-start-Number(record.stats.fuse)-(first?.42:0);
            check(duration>=-.000001 && duration<1/hz+.000001,"detonation at expected tick");
            var marker:Object=game.bursts[game.bursts.length-1];
            if (marker) check(marker.utility==record && near(marker.x,shell.x) && near(marker.y,shell.y) &&
                near(marker.z,shell.z) && marker.second==first,"visual and physical blast agree");
            else check(false,"missing blast");
            if (!first) {
                var tag:String=id+"-"+key;
                if (hz==30) marks[tag]=[shell.x,shell.y,shell.z,shell.bounces];
                var all:Array=marks[tag];
                if (!record.stats.from_release)
                    check(near(all[0],shell.x) && near(all[1],shell.y) && near(all[2],shell.z) &&
                        all[3]==shell.bounces,"frame-rate independent path "+id);
            }
            tap(52);
            check(w.slot!=3 && !w.projectiles.length,"spent until new round");
            me.form(true);w.reset(false);me.form(false);w.reset(false);w.select(3,true);
            check(w.slot!=3 && w.thrown,"infection and cure cannot refill");
            w.reset(true);w.select(3,true);check(!w.thrown && w.slot==3,"fresh supply");
        }
        private function prime(id:String):Payload {
            preset(id);
            var p:Payload=new Payload(game,w,0,0,cfg.lowFootball);
            p.x=p.z=0;p.y=.09;p.rest=true;p.ttl=.004;
            return p;
        }
        private function blast():void {
            cfg.lowFootball=false;
            var s:Payload=prime("D015");
            var target:Fighter=park(1,0),nearby:Fighter=park(2,2),far:Fighter=park(3,8);
            target.body.vx=-3.2;target.body.vz=-1.8;
            cfg.lowFootball=true;
            s.step(game,1/hz);
            check(target.hp==1700 && nearby.hp>1700 && nearby.hp<3000 && far.hp==3000,"falloff and full value");
            check(near(target.body.vx,-3.2) && near(target.body.vz,-1.8) && target.body.z==0 &&
                target.slow>0 && target.slowFactor>=.2,"slow, zero impulse");
            s=prime("D015");target=park(1,0);cfg.lowFootball=false;s.step(game,1/hz);
            check(target.hp==2658,"reduced value fixed on launch");
            s=prime("D013");target=park(1,0);s.step(game,1/hz);
            check(target.hp==2640,"near cake");
            s=prime("D009");target=park(1,0);s.y=target.body.chestY;
            s.step(game,1/hz);
            check(near(target.stunned,.83) && target.hp<=2240,"gold damage and daze");
            s=prime("D017");target=park(1,0);target.delayed=.031;target.locked=me;
            s.step(game,1/hz);
            check(near(target.stunned,.83) && target.locked==null && !target.delayed,"stun breaks attack");
            s=prime("D016");target=park(1,0);target.slowFactor=.2;target.slow=.3;
            s.step(game,1/hz);
            check(near(target.slow,2.18) && target.slowFactor==.2 && !target.stunned,"chill retains stronger slow");
            s=prime("D001");target=park(1,0);nearby=park(2,0);
            nearby.form(true,true,false,3000);nearby.skill=2;
            s.step(game,1/hz);
            check(Math.abs((3000-target.hp)*.5-(3000-nearby.hp))<=.5,"mother shield");
            target=game.units[1];
            s=prime("D018");target=park(1,0);target.hp=3;s.step(game,1/hz);
            check(!target.active && !target.out && target.respawn>0 && game.strength==100 &&
                game.events[0].weapon==s.item.name && !game.events[0].cut,"kill eligible for respawn");
        }

        private function exposure():void {
            var s:Payload=prime("D002");
            var front:Fighter=park(1,4),back:Fighter=park(2,4,1),side:Fighter=park(3,4),
                hidden:Fighter=park(4,6,5),rightBelow:Fighter=park(5,0),far:Fighter=park(6,12);
            front.yaw=hidden.yaw=far.yaw=Math.PI;
            back.yaw=rightBelow.yaw=0;
            side.yaw=Math.PI*.5625;
            game.world.addBox(2.5,2,-3,2,4,.008);
            s.step(game,1/hz);
            check(near(front.stunned,2.4) && near(rightBelow.stunned,2.4),"exposed or underfoot");
            check(back.stunned==0 && far.stunned==0 && hidden.stunned==0,"turn, range and cover");
            check(side.stunned>.36 && side.stunned<2.4,"oblique eye line");
            check(front.hp==3000 && me.roundDamage==0 && !front.slow && !game.popups.length,"flash only");
            for each (var id:String in ["D001","D002","D009","D016","D017"]) {
                s=prime(id);front=park(1,2);front.yaw=Math.PI;
                game.world.addBox(0,2,-1,4,4,.006);
                s.step(game,1/hz);
                check(!front.slow && front.hp==3000 && !front.stunned,"thin partition "+id);
                s=prime(id);front=park(1,2);front.yaw=Math.PI;
                me.form(true);me.form(false);s.step(game,1/hz);
                check(!front.slow && front.hp==3000 && !front.stunned && game.bursts.length==1,
                    "old life only draws a burst "+id);
            }
        }
        private function doubleBurst():void {
            var s:Payload=prime("D011"),target:Fighter=park(1,0);
            var near:Fighter=park(2,2),outer:Fighter=park(3,3.6);
            check(s.step(game,.004) && s.echo && s.ttl==.42,"hop armed");
            check(target.hp==2648 && near.hp==2754 && outer.hp==2891,"three close bands");
            s.step(game,.21);
            check(s.y>.8 && s.y<.84 && Math.abs(s.x)>.44 && Math.abs(s.x)<1.81 && s.z==0,"side hop");
            target.body.reset(s.x*2,0,0);
            check(!s.step(game,.21) && game.bursts.length==2 && target.hp==2419,"second is 65 percent");
            s=prime("D011");
            game.world.addBox(0,.495,0,14,.006,4);
            s.step(game,.25);
            check(s.rest && s.y<.41 && s.y>.398,"low ceiling clips upward hop");
            var prev:Number=s.x;
            check(!s.step(game,.22) && s.x==prev,"no jump through ceiling");
            s=prime("D011");game.world.addBox(.56,1,0,.01,2,4);game.world.addBox(-.56,1,0,.01,2,4);
            s.step(game,.5);
            check(Math.abs(s.x)<.469 && Math.abs(s.x)>.455,"side stop before rail");
        }
        private function physics():void {
            var s:Payload=prime("D001");
            s.rest=false;s.y=1.6;s.vx=5;s.vy=1.2;s.vz=-18;s.ttl=3;
            game.world.addBox(0,2,-1,20,4,.004);
            s.step(game,.089);
            check(s.bounces==1 && s.vx>0 && s.vz>0 && s.z>-.912,"reflect only wall component");
            check(s.renderZ==s.z && s.renderY==s.y,"visible and actual positions align on contact");
            s=prime("D019");s.rest=false;s.y=.38;s.vy=0;s.vx=s.vz=0;s.ttl=3.2;
            s.step(game,2.2);
            check(s.rest && s.y>.087 && s.y<.089 && s.vy==0 && s.vz==0 && s.vx==0,"sleeps without jitter");
            s=prime("D001");game.world.load([],[[0,0,4,5,2,0,0]]);
            s.rest=false;s.y=2;s.vz=s.vx=0;s.vy=-4;s.ttl=1;
            s.step(game,.234);
            check(s.bounces==1 && s.vz>1.5 && s.y>1.06,"downhill deflection");
            s=prime("D015");s.rest=false;s.y=1.4;s.vx=s.vz=0;s.vy=-2;s.ttl=2;
            s.step(game,.48);var higher:Number=s.y;
            s=prime("D003");s.rest=false;s.y=1.4;s.vx=s.vz=0;s.vy=-2;s.ttl=2;
            s.step(game,.48);check(higher>s.y+.16,"football rebounds higher");
            s=prime("D003");s.rest=false;s.y=1.4;s.vz=-100;s.vx=s.vy=0;s.ttl=2;
            game.world.addBox(0,1,-4.02,3,2,.002);
            s.step(game,.045);
            check(s.vz>0 && s.z>-4,"large step does not tunnel through thin seam");
        }
        private function safety():void {
            preset("D019");down(1);step(hz);
            w.disarm();input.clear();step(hz);
            check(!w.thrown && w.slot==3 && !w.action && !w.projectiles.length,"menu cannot release held grenade");
            down(2);step(hz);tap(49);up(2);step(hz);
            check(!w.thrown && !w.projectiles.length,"manual switch cancels pull");
            preset("D019");w.select(0,true);tap(52);down(1);step();up(1);
            var start:Number=game.clock;
            step(hz);
            check(w.projectiles.length==1 && near(w.projectiles[0].ttl+game.clock-start,3.2),
                "release captured during draw");
            w.reset(true);check(!w.projectiles.length,"round reset");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);loadLevel(maps[0]);
            for each (var rate:int in [30,60,120]) {
                hz=rate;
                for (var id:String in bank.items) if (id.charAt(0)=="D") {
                    throwOne(id,1,true);throwOne(id,2,false);
                }
                blast();exposure();doubleBurst();physics();safety();
            }
            trace("PAYLOAD",count,"checks",errors,"errors");fscommand("quit");
        }
    }
}

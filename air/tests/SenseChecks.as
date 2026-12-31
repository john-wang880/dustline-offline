package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** No current position through a wall, no magical targets on patrol. */
    public final class SenseChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive(),keys:Controls;
        private var g:Match,brain:Tactics,runner:Fighter,h:Fighter,helper:Fighter;
        private var errors:int=0,n:int=0;
        public function SenseChecks() {
            bank.items=MotionKit.items();keys=new Controls(stage);cfg.vol=0;cfg.voice=false;
            addEventListener(Event.ENTER_FRAME,run);
        }
        private function check(ok:Boolean,label:String):void {
            n++;if (!ok) {errors++;trace("FAIL",g.map.id,cfg.hunter,label,n);}
        }
        private function fresh(meta:Object):void {
            var data:ByteArray=new ByteArray();
            data.endian=Endian.LITTLE_ENDIAN;
            data.writeUTFBytes("DLV1");data.writeUnsignedInt(0);
            data.writeUTFBytes(JSON.stringify(meta));
            data.position=4;data.writeUnsignedInt(data.length-8);
            var sound:AudioBus=new AudioBus(cfg);sound.quiet=true;
            g=new Match(new Levels(null,data),cfg,bank,sound,keys,39062);
            g.autoTest=g.started=true;brain=new Tactics(g);
            runner=g.units[1];h=g.units[2];helper=g.units[3];
        }
        private function init(wall:Boolean=true):void {
            g.world.load([[0,-.5,0,140,1,140]]);
            for each (var u:Fighter in g.units) u.active=false;
            cfg.coordination=0;
            runner.form(true);h.form(false);helper.form(true);helper.active=false;
            runner.body.reset(0,0,0);runner.yaw=0;runner.cool=30;
            h.body.reset(.18,0,-8.56);h.protect=0;h.yaw=0;
            if (wall) cover();
        }
        private function cover():void {g.world.addBox(0,1.65,-3,5,3.3,.36);}
        private function think(dt:Number=1/60):void {
            g.clock+=dt;runner.tick(dt);brain.step(runner,dt);
        }
        private function hidden():void {
            init();think();
            check(!runner.enemy && runner.senses.reason=="patrol" && !runner.pilot.visible,"stationary in cover");
            check(!runner.senses.closeLead(g,runner),"no injection delay for silent unknown targets");
            init();h.body.vx=4.6;h.body.tuckRatio=1;think();
            check(!runner.enemy && runner.senses.reason=="patrol","crouched approach");
            init();h.body.vx=4.6;think();
            var goal:Motor=runner.senses.trail(g,runner);
            check(!runner.enemy && runner.senses.reason=="area" && goal!=h.body &&
                Math.abs(goal.x-h.body.x)>.1 && Match.distance(goal,h.body)<1.8,"running noise patch");
            init();h.body.reset(11.44,0,-19.4);
            h.method="shot";h.attack=.1;think();
            check(!runner.enemy && runner.senses.reason=="gun" && !runner.locked,"firearm report");
            init();h.body.vx=5;h.method="shot";h.attack=.1;h.vanish=2;think();
            check(!runner.enemy && runner.senses.reason=="patrol","invisible fighter");
            init(false);think();
            check(runner.enemy==h && runner.pilot.visible,"open sight");
            var oldX:Number=h.body.x,oldZ:Number=h.body.z;
            cover();h.body.reset(3.3,0,-10.1);think();
            goal=runner.senses.trail(g,runner);
            check(!runner.enemy && !runner.pilot.visible && runner.senses.reason=="sight" &&
                goal.x==oldX && goal.z==oldZ,"break live steering at corner");
            check(runner.senses.closeLead(g,runner)==(cfg.hunter>0),"short pursuit after occlusion");
            h.body.reset(-2.53,0,-8.9);
            for (var i:int=0;i<16;i++) think();
            goal=runner.senses.trail(g,runner);
            check(!runner.enemy && goal.x==oldX && goal.z==oldZ,"quiet direction reversal");
            g.clock+=7;goal=runner.senses.trail(g,runner);
            check(runner.senses.reason=="patrol" && !runner.senses.closeLead(g,runner),"expired sighting");
            init(false);think();cover();h.form(false);h.body.reset(3,0,-12);
            think();g.clock+=.34;goal=runner.senses.trail(g,runner);
            check(runner.senses.reason=="patrol","old body invalid");
        }
        private function observe(gun:String,x:Number,z:Number,expect:Boolean,label:String):void {
            init(false);
            runner.body.reset(x,0,z);
            h.body.reset(0,0,0);
            h.botCode=gun;h.ammo=12;
            h.postId=-1;h.yaw=0;h.rest=0;
            brain.step(h,1/60);
            check((h.enemy==runner)==expect && h.ammo==12,"direction "+label);
        }
        private function sector():void {
            observe("A003",0,12,false,"behind");
            observe("A003",0,5,true,"footsteps");
            observe("A003",12,-1,false,"periphery");
            observe("A003",10,-4,true,"rifle");
            observe("A009",10,-4,false,"narrow scope");
            observe("A003",0,-29,false,"outside rifle");
            observe("A009",0,-29,true,"long range");
            observe("A009",0,-38,false,"out of sight");
            cover();h.check=0;
            brain.step(h,1/60);
            check(!h.enemy && h.ammo==12,"no tracking through wall");
            init(false);runner.form(true,true);runner.rush(cfg);think();
            check(runner.pilot.warded && !runner.pilot.cover.active,"first frame guard");
        }
        private function relay():void {
            for (var range:int=0;range<2;range++) for (var policy:int=0;policy<3;policy++) {
                init();cfg.coordination=policy;helper.active=true;
                helper.body.reset(range==0?5.2:12,0,0);helper.enemy=h;helper.pilot.visible=true;
                check(g.canSee(runner.body,helper.body) && g.canSee(helper.body,h.body),"relay setup");
                think();
                var expected:Boolean=policy==2 || policy==1 && !range;
                check((runner.senses.reason=="area")==expected && !runner.enemy && !runner.pilot.visible,
                    "single observer sharing policy "+policy+"/"+range);
            }
        }
        private function flat(hz:int):void {
            init(false);
            var jumped:Boolean=false,peak:Number=0,swerved:Number=0,firstDodge:Number=4;
            h.body.reset(0,0,-12);
            for (var step:int=0;step<int(1.5*hz);step++) {
                think(1/hz);
                peak=Math.max(peak,Math.abs(runner.body.x));
                if (runner.body.launched) jumped=true;
            }
            check(peak<.01 && !jumped && runner.body.z< -5,"run straight without fire "+hz);
            init(false);h.body.reset(0,0,-13);h.attack=.2;h.method="shot";
            for (step=0;step<int(1.57*hz);step++) {
                think(1/hz);
                swerved=Math.max(swerved,Math.abs(runner.body.x));
                if (swerved>.025 && firstDodge==4) firstDodge=step/hz;
                if (runner.body.launched) jumped=true;
            }
            check(cfg.hunter==0 || firstDodge>.12 && firstDodge<.6,"first evasion latency "+firstDodge);
            check(!jumped && (cfg.hunter==0 ? swerved<.01 : swerved>.38),"fire-responsive sidestep "+hz);
        }
        private function crossing(hz:int,ceiling:Boolean,shield:Boolean):void {
            init(false);
            if (shield) {
                runner.form(true,true);
                runner.rush(cfg);
            }
            if (ceiling) g.world.addBox(0,3.4,-6,24,.4,19);
            h.body.reset(0,0,-13);h.yaw=Math.PI;
            h.attack=.17;h.method="shot";
            var jumps:int=0,landed:Boolean=false,peak:Number=0;
            var launch:Number=0,hang:Number=0;
            for (var i:int=0;i<2.46*hz;i++) {
                think(1/hz);
                if (runner.body.launched) {jumps++;launch=i;}
                if (runner.body.landed && jumps>0) {
                    landed=true;
                    hang=(i-launch+1)/hz;
                }
                peak=Math.max(peak,runner.body.y);
            }
            if (cfg.hunter==0 || ceiling || shield) {
                check(!jumps,"no lane jump without clearance or while shielded "+hz);
            } else {
                check(jumps==1 && peak>2.45 && peak<2.50 && landed &&
                    Math.abs(hang-.95)<.051,"single regular jump "+hz+" "+jumps+" "+peak+" "+hang);
            }
        }
        private function commitment():void {
            init(false);think();cover();
            var point:Motor=h.body;
            point.reset(3.1,0,-10.6);
            var other:Fighter=g.units[4];
            other.form(false);other.protect=0;other.active=true;other.body.reset(15,0,3);
            runner.check=0;think();
            check(cfg.hunter==0 ? runner.enemy==other :
                !runner.enemy && runner.senses.reason=="sight","remember the closer corner");
            other.body.reset(.5,0,.91);runner.check=0;think();
            check(runner.enemy==other,"immediate threat can displace stale trail");
        }
        private function priorities():void {
            init(false);think();
            var s:FieldSense=runner.senses,at:Number=g.clock;
            var w:Number=s.preference(h,at,cfg.hunter);
            check(cfg.hunter==0 ? w==0 : w>0,"brief bias on visible contact");
            check(s.preference(helper,at,cfg.hunter)==0,"no spill to an unrelated fighter");
            s.focus(h,at+.48);
            check(Math.abs(s.preference(h,at+.54,cfg.hunter)-w*.60)<.001,"sustained pursuit decays");
            check(s.preference(h,at+1.24,cfg.hunter)==0,"sight did not refresh");
            s.focus(h,at+1.33);
            check(s.preference(h,at+1.33,cfg.hunter)==w,"can reacquire after a break");
            h.form(false);
            check(s.preference(h,at+1.34,cfg.hunter)==0,"same ID, new life");
            s.focus(h,at+1.36);runner.form(true);
            check(s.preference(h,at+1.37,cfg.hunter)==0,"hunter reset");
        }
        private function diagonal():void {
            init(false);
            var c:HunterCover=runner.pilot.cover;
            h.body.reset(0,0,-13);
            check(!c.consider(h.body,13,cfg.hunter,1),"open ground has no cover");
            // Right side of the lane is safe. A direct line remains open.
            g.world.addBox(1.72,1.6,-6,2.3,3.2,1.05);
            c.reset();
            var found:Boolean=c.consider(h.body,13,cfg.hunter,1);
            check(g.canSee(runner.body,h.body),"initially visible");
            if (cfg.hunter==0) {check(!found,"easy does not detour");return;}
            check(found && c.active && c.x>.49 && c.z< -1 && c.picks==1,"valid diagonal "+c.x+" "+c.z);
            var last:Number=Match.distance(runner.body,h.body);
            var p:Motor=new Motor(g.world);p.reset(c.x,0,c.z);
            check(!g.canSee(h.body,p) && Match.distance(p,h.body)<last-1,"actual occlusion and progress");
            var x:Number=c.x,z:Number=c.z;
            h.body.reset(-6,0,-15);
            c.consider(h.body,16,cfg.hunter,1);
            check(c.x==x && c.z==z,"avoid following a moving wall target");
            check(!c.consider(h.body,3,cfg.hunter,1),"close pursuit overrides cover");
            h.body.reset(0,0,-13);c.advance(2.52);
            check(!c.consider(h.body,13,cfg.hunter,1) && c.picks==1,"avoid circling back to the same cover");
            c.advance(3.2);
            check(c.consider(h.body,13,cfg.hunter,1) && c.picks==2,"ready to use that corner again");
            c.reset();h.body.reset(0,0,-13);
            g.world.addBox(1.4,.5,-1.3,2.57,1,.55);
            check(!c.consider(h.body,13,cfg.hunter,1),"no route through a fence");
            c.reset();
            check(!c.active && c.picks==0,"cover state resets on respawn");
        }
        private function run(e:Event):void {
            removeEventListener(Event.ENTER_FRAME,run);
            for each (var meta:Object in MotionMaps.all()) {
                fresh(meta);
                for (var level:int=0;level<=2;level++) {
                    cfg.hunter=level;
                    hidden();sector();relay();commitment();priorities();diagonal();
                    for each (var hz:int in [30,60,120]) {
                        flat(hz);
                        crossing(hz,false,false);
                        crossing(hz,true,false);
                        crossing(hz,false,true);
                    }
                }
            }
            trace("SENSE checks",n,"errors",errors);
            fscommand("quit");
        }
    }
}

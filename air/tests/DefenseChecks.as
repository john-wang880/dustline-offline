package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Verify actual assignments, then walk to a real elevated position. */
    public final class DefenseChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int,arrivals:int;
        private const DT:Number=1/60;
        public function DefenseChecks() {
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
        private function checkAssignment(expect:int,tag:String):Fighter {
            var members:Object={},escort:Fighter,total:int=0,largest:int=0,ready:Boolean=true,assigned:int=0;
            for each (var f:Fighter in game.units) if (f!=game.me && f.active && !f.hero &&
                    !(game.started ? f.infected : f.starter)) {
                var id:int=f.postId;
                if (id==DefensePlan.ESCORT) {total++;escort=f;}
                if (id==-1) ready=false;
                members[id]=int(members[id])+1;
                largest=Math.max(largest,int(members[id])+(id==DefensePlan.ESCORT?1:0));
                assigned++;
            }
            check(ready && assigned>0 && largest<=cfg.squad && total==expect,
                  tag+" assigned "+assigned+" largest "+largest+" escort "+total+" cap "+cfg.squad);
            return escort;
        }
        private function prepare():void {
            cfg.starters=6;
            for each (var level:int in [0,1,2]) {
                cfg.hunter=level;
                game.start();
                var reserved:Object={},count:int=0;
                for each (var f:Fighter in game.units) if (f.starter) {
                    count++;
                    var index:int=-1;
                    for (var i:int=0;i<game.map.spawns.length;i++) {
                        var sp:Object=game.map.spawns[i];
                        if (Math.abs(sp.x-f.post.x)+Math.abs(sp.z-f.post.z)<.01) index=i;
                    }
                    check(index>=0 && !reserved[index] && !f.infected,"staging on separate spawn "+index+" level "+level);
                    reserved[index]=true;
                }
                check(count==6 && !game.started,"fixed starter list "+level);
            }
            cfg.hunter=1;
        }
        private function station(site:int):void {
            cfg.starters=6;cfg.squad=2;
            game.start();
            var p:Motor=game.me.body,point:Array=game.map.posts[site];
            p.reset(point[0],point[1]+.018,point[2]);
            var support:Fighter=null;
            var arrived:int=0,excellent:Boolean=true;
            for (var i:int=1;i<900;i++) {
                game.step(DT);
                if (i==300) checkAssignment(0,"early");
                if (i==405) support=checkAssignment(1,"anchor");
                if (support && !arrived && support.body.grounded && Math.abs(p.y-support.body.y)<.36 &&
                        Match.distance(p,support.body)<2.7) arrived=i;
                if (support && support.postId!=DefensePlan.ESCORT) excellent=false;
            }
            check(excellent && p.grounded && Math.abs(p.y-point[1])<.31,"stable support "+site);
            if (arrived) arrivals++;
            trace("POST",game.map.id,site,"time",arrived/60,"distance",support?Match.distance(p,support.body):-1);
            var before:Array=[];
            for each (var actor:Fighter in game.units)
                before.push([actor.body.x,actor.body.y,actor.body.z]);
            game.step(DT);
            var moved:Boolean=false;
            for each (actor in game.units) {
                var coords:Array=before[actor.id];
                if (Math.abs(actor.body.x-coords[0])+Math.abs(actor.body.z-coords[2])>.20 ||
                        Math.abs(actor.body.y-coords[1])>.44) moved=true;
            }
            check(!moved && game.mutants==6 && game.strength==100,"in-place reveal during navigation");
            for each (var cap:int in [1,4,3,2]) {
                cfg.squad=cap;game.defense.step(DT);
                checkAssignment(cap-1,"live change");
            }
            if (support) {
                support.form(true);
                game.defense.step(.37);
                checkAssignment(1,"replace");
                check(support.postId==-1,"infected guard leaves post");
                support.form(false);
                game.defense.step(.37);
                checkAssignment(1,"rejoin");
            }
        }
        private function sightLine():void {
            game.start();game.started=true;
            game.world.load([[0,-.5,0,100,1,100]]);
            cfg.squad=2;
            for each (var u:Fighter in game.units) {
                u.active=false;u.postId=-1;
            }
            var front:Fighter=game.units[1],rear:Fighter=game.units[2],rival:Fighter=game.units[3];
            front.form(false);rear.form(false);rival.form(true);
            front.active=rear.active=rival.active=true;
            front.postId=rear.postId=1;
            front.body.reset(0,0,0);rear.body.reset(2,0,0);
            rival.body.reset(0,0,-10);rival.protect=0;
            front.pilot.visible=true;front.enemy=rival;
            var plan:DefensePlan=game.defense;
            check(plan.warning(rear)==rival,"local partner knows a visible threat");
            rear.yaw=Math.PI;rear.check=rear.rest=rear.protect=0;
            var ammo:int=rear.ammo;
            new Tactics(game).step(rear,DT);
            check(rear.enemy==rival && rear.ammo==ammo && !rear.locked && Math.abs(rear.yaw-Math.PI)<.15,
                "must turn and acquire after a call");
            front.pilot.visible=false;
            check(!plan.warning(rear),"lost sight");
            front.pilot.visible=true;
            rival.vanish=.4;
            check(!plan.warning(rear),"hidden target");
            rival.vanish=0;
            front.postId=2;
            check(!plan.warning(rear),"separate sites");
            front.postId=1;
            rival.body.reset(0,0,-3);front.melee=true;
            check(plan.committed(rear,rival),"partner is drawing a blade");
            cfg.squad=1;
            check(!plan.warning(rear) && !plan.committed(rear,rival),"independent guard");
            cfg.squad=2;
            front.form(true);
            check(!plan.warning(rear) && !plan.committed(rear,rival),"infected partner cannot call");
            front.form(false);front.postId=1;front.enemy=rival;
            front.pilot.visible=true;front.melee=true;
            rear.body.reset(11,0,0);
            check(!plan.warning(rear) && !plan.committed(rear,rival),"out of earshot");
            rear.body.reset(2,0,0);
            game.world.addBox(1,1,0,.19,3,2);
            check(!plan.warning(rear) && !plan.committed(rear,rival),"wall cuts off support");
            game.world.load([[0,-.5,0,100,1,100]]);
            game.world.addBox(0,1,-1.5,6,4,.32);
            check(!plan.warning(rear) && !plan.committed(rear,rival),"no tag through cover");
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                var expected:int=maps.length*3;
                check(arrivals>=expected-2,"escorts arrive before outbreak on all but two runs");
                trace("DEFENSE checks",count,"arrivals",arrivals,"/",expected,"errors",errors);
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);
            for (var i:int=1;i<=4;i++) {
                cfg.squad=i;game.defense.step(.4);
                checkAssignment(0,"one initial mutant");
            }
            prepare();
            for each (var id:int in game.map.id=="fort"?[2,3,6]:[1,3,5]) station(id);
            sightLine();
        }
    }
}

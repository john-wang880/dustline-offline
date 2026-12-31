package {
    import dust.*;
    import flash.display.Sprite;
    import flash.events.Event;
    import flash.events.KeyboardEvent;
    import flash.system.fscommand;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Verify actual assignments, then walk to a real elevated position. */
    public final class PostChecks extends Sprite {
        private var cfg:Settings=new Settings(false),bank:Archive=new Archive();
        private var maps:Array=MotionMaps.all(),cursor:int;
        private var input:Controls,game:Match;
        private var count:int,errors:int,arrivals:int;
        private var pairs:int,pathCount:int;
        private const DT:Number=1/60;
        public function PostChecks() {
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
        private function paths():void {
            var g:PostGuide=game.guide;
            var watched:Motor=game.me.body;
            check(g.choices.length==4 && !g.active,"four available posts");
            var ids:Object={};
            for (var i:int=0;i<g.choices.length;i++) {
                var id:int=g.choices[i][0];
                check(!ids[id] && id>=0 && id<game.map.posts.length,"unique post "+id);
                ids[id]=true;
                var top:Array=g.spot(i);
                var total:int=0;
                for each (var sp:Object in game.map.spawns) {
                    g.clear();
                    watched.reset(sp.x,sp.y+.018,sp.z);
                    var x:Number=watched.x,y:Number=watched.y,z:Number=watched.z;
                    var ok:Boolean=g.select(i);
                    if (ok && g.planned) total++;
                    pairs++;
                    check(ok && g.planned && isFinite(g.distance) && g.distance>=0 && g.distance<165 &&
                        g.distance+.001>=Match.distance(watched,goal(top)) || g.arrived,
                        g.name+" plan "+sp.x+"/"+sp.z+" distance "+g.distance);
                    check(watched.x==x && watched.y==y && watched.z==z,"route leaves feet in place");
                    var n:int=game.nav.searches;
                    for (var j:int=0;j<30;j++) g.update(DT);
                    check(game.nav.searches==n,"no stationary per-frame search");
                }
                pathCount+=total;
                watched.reset(top[0],top[1]+.018,top[2]);
                g.update(.46);
                check(g.arrived && g.distance==0 && watched.grounded && watched.y>=2,
                      g.name+" arrival "+watched.y);
                trace("ROUTE",game.map.id,g.name,total,"of",game.map.spawns.length,"height",watched.y);
            }
        }
        private function goal(pt:Array):Motor {
            var q:Motor=new Motor(game.world);
            q.reset(pt[0],pt[1]+.018,pt[2]);
            return q;
        }
        private function key(code:int,down:Boolean):void {
            stage.dispatchEvent(new KeyboardEvent(down ? KeyboardEvent.KEY_DOWN :
                KeyboardEvent.KEY_UP,true,false,0,code));
        }
        private function chord(code:int):void {
            key(77,true);key(code,true);key(code,false);key(77,false);
        }
        private function advance():void {game.step(DT);input.endFrame();}
        private function commands():void {
            var g:PostGuide=game.guide;
            cfg.starters=6;cfg.squad=3;game.start();
            var p:Motor=game.me.body;
            var x:Number=p.x,z:Number=p.z;
            check(!g.active && game.defense.order<0 && input.routed==0,"new round");
            for (var i:int=0;i<4;i++) {
                chord(49+i);
                advance();
                check(g.active && g.selection==i && game.arms.slot==0 && !g.joined,
                      "quick tap never equips "+(i+1));
                check(x==p.x && z==p.z,"stationary player");
            }
            chord(71);advance();
            check(g.joined && game.defense.allies==2,"call two");
            var pt:Array=g.spot(g.selection);
            for each (var f:Fighter in game.units) if (f.postId==DefensePlan.ESCORT) {
                check(!f.starter && f.post.x==pt[0] && f.post.z==pt[2] &&
                      Math.abs(f.post.y-pt[1])<.04,"assigned to selected post");
            }
            chord(49);advance();
            check(g.joined && g.selection==0 && game.defense.order==g.choices[0][0] &&
                game.defense.allies==2,"move the order");
            cfg.squad=2;advance();
            check(game.defense.allies==1,"live squad change");
            chord(71);advance();
            check(!g.joined && g.active && !game.defense.allies,"cancel keeps route");
            cfg.squad=1;chord(71);advance();
            check(!g.canCall && !g.joined && game.defense.allies==0,"no solo recruits");
            cfg.squad=2;chord(71);advance();
            chord(88);advance();
            check(!g.joined && !g.active && game.defense.order<0,"full reset");
            key(9,true);chord(50);advance();key(9,false);input.endFrame();
            check(!g.active,"tab has priority");
            key(77,true);key(51,true);stage.dispatchEvent(new Event(Event.DEACTIVATE));
            advance();check(!g.active && !input.routed && !input.held[77],"lost focus");
            chord(51);advance();chord(71);advance();
            game.me.form(true);g.update(DT);
            check(!g.active && game.defense.order<0 && !g.canCall,"infection cancels support");
            check(g.select(3) && g.active && !g.canCall,"private mutant route");
            game.me.active=false;g.update(DT);
            check(!g.active && !g.select(1),"no dead orders");
            cfg.side=2;game.start();
            check(!g.canCall,"no role leakage");
            cfg.side=0;game.start();chord(50);advance();chord(71);advance();
            game.me.form(false,true,true);g.update(DT);
            check(!g.active && !g.canCall && game.defense.order<0,"hero releases support");
            game.start();game.console.flying=true;chord(51);advance();
            check(!g.active && !g.canCall,"no detached input");
            game.console.flying=false;game.start();key(51,true);key(51,false);advance();
            check(!g.active && game.arms.slot==2,"weapon keys still work");
        }
        private function rally(index:int):void {
            cfg.squad=2;cfg.side=0;cfg.starters=6;
            game.start();
            chord(49+index);advance();chord(71);advance();
            var ally:Fighter;
            for each (var f:Fighter in game.units) if (f.postId==DefensePlan.ESCORT) ally=f;
            check(ally!=null,"guard assigned");
            if (!ally) return;
            var p:Motor=ally.body;
            var arrived:int=0,smooth:Boolean=true;
            for (var i:int=3;i<900;i++) {
                var x:Number=p.x,y:Number=p.y,z:Number=p.z;
                advance();
                if (Math.abs(x-p.x)+Math.abs(z-p.z)>.2 || Math.abs(y-p.y)>.45) smooth=false;
                if (p.grounded && Math.abs(p.y-ally.post.y)<.33 && Match.distance(p,ally.post)<2.7) {
                    arrived=i;break;
                }
            }
            if (arrived) arrivals++;
            trace("GUARD",game.map.id,index+1,arrived,ally.name,Match.distance(p,ally.post).toFixed(1));
            check(smooth && ally.postId==DefensePlan.ESCORT,"walked without warp "+index);
        }
        private function run(e:Event):void {
            if (cursor>=maps.length) {
                removeEventListener(Event.ENTER_FRAME,run);
                check(pathCount==pairs && pairs>=512,"all spawns tested");
                check(arrivals>=28,"preparation time");
                trace("POSTS",pathCount,"/",pairs,"routes",arrivals,"arrivals",count,"checks",errors,"errors");
                fscommand("quit");return;
            }
            loadLevel(maps[cursor++]);input.clear();
            paths();commands();
            for (var i:int=0;i<4;i++) rally(i);
        }
    }
}

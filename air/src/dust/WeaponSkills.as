package dust {
    /** Weapon energy is scoped to an item and a round. A second bullet, five
     * pellets or four victims of the same trigger cannot farm extra charges. */
    public final class WeaponSkills {
        private static const FORMS:Object={C035:4,A117:10,A118:16,B036:19,A121:22,C038:25};
        private var ranks:Object={};
        public function rank(id:String):int {return int(ranks[id] || 0);}
        private static function code(n:int):String {return "H"+(n<10?"00":"0")+n;}
        public function appearance(w:Arsenal):String {
            var id:String=w.code;
            if (id=="A097" && awoken) return "H003";
            if (!(id in FORMS)) return id;
            var grade:int=rank(id);
            var n:int=grade>0 ? int(FORMS[id])+grade-1 : 0;
            if (id=="C035") {
                var linked:Boolean=w.bladeDrive.joined;
                if (w.action=="link" && (linked?w.u:1-w.u)<.46) linked=false;
                else if (w.action=="link") linked=true;
                if (linked) n=grade==0?1:n+3;
            } else if (id=="A117" && w.focus>=1-.000001) n=grade==0?2:n+3;
            return n ? code(n) : id;
        }
        private static const CLOCK:Object={A097:20,A113:25,A118:10,A120:22};
        private static const HIT:Object={A097:.13,A113:.08,A120:.08,A121:.34};
        public static function moonItem(id:String):Boolean {
            return id=="A124" || id=="B037" || id=="C036" || id=="D018";
        }
        public static function pieces(items:Array):int {
            var n:int=0;
            for each (var code:String in items) if (moonItem(code)) n++;
            return n;
        }
        public var ash:Number=0;
        private var ashAt:Number=-1;
        public function moonScale(id:String,count:int,now:Number):Number {
            if (!moonItem(id)) return 1;
            var k:Number=ash>0 && ashAt<now-.000001 ? 1.12 : 1;
            return id=="A124" && count==4 ? k*1.72 : k;
        }
        private var energy:Object={},contacts:Object={},burns:Object={};
        public var dragon:Number=0,fast:Number=0,awoken:Boolean=false,rage:Boolean=false;
        public var shot:String="",flash:String="",fx:Number=0;
        public var gesture:String="",time:Number=0,length:Number=0;
        public function WeaponSkills() {}
        public function reset(newRound:Boolean):void {
            if (newRound) {energy={};contacts={};ranks={};}
            burns={};ashAt=-1;ash=dragon=fast=fx=0;awoken=rage=false;
            shot=flash="";lower();
        }
        public function lower():void {gesture="";time=0;}
        public function cue(name:String,seconds:Number):void {
            gesture=name;time=length=seconds;
        }
        public function level(id:String):Number {return Number(energy[id] || 0);}
        public function extra(id:String):Boolean {
            return id=="A097" && awoken || id=="A121" && rage && level(id)>=1;
        }
        private function gain(w:Arsenal,id:String,add:Number):void {
            if (id=="A097" && awoken || id=="A113" && dragon>0 || id=="A118" && fast>0) return;
            var before:Number=level(id);
            var now:Number=Math.min(id=="A121"?3:1,before+add);
            if (Math.abs(now-Math.round(now))<.000001) now=Math.round(now);
            energy[id]=now;
            if (int(now)>int(before) && w.code==id) {
                w.audio.play("clink",.39,.09,.17);
                if (w.item.ability) w.m.hint(w.item.ability+"已充满    按 F 释放",1.17);
            }
        }
        public function landed(w:Arsenal,id:String,head:Boolean,dead:Boolean,direct:Boolean):void {
            if (!id) return;
            if (direct && !shot && (id in CLOCK || id in HIT) && contacts[id]!==w.m.clock) {
                contacts[id]=w.m.clock;
                if (id in HIT) gain(w,id,HIT[id]);
            }
            if (!dead) return;
            if (id in FORMS && rank(id)<3) ranks[id]=rank(id)+1;
            if (id=="C035") w.bladeDrive.gain(w,.36);
            if (moonItem(id) && w.moon>=3) {
                if (ash<=0) ashAt=w.m.clock;
                ash=4;
                w.audio.play("heal",.32,.07,.12);
            }
            if (w.kit[0]!=id) return;
            if (id=="A078" || id=="A120" && head)
                w.mag[0]=Math.min(w.maxima[0],w.mag[0]+(id=="A078"?5:2));
        }
        public function light(w:Arsenal,f:Fighter):void {
            // The final tick never leaks through death, cure or reinfection.
            burns[f.id]={form:f.incarnation,next:w.m.clock+1,remaining:4,name:w.item.name};
        }
        public function tick(w:Arsenal,dt:Number):void {
            if (time>0) {time=Fighter.afterTick(time,dt);if (time==0) lower();}
            if (fx>0) {fx=Fighter.afterTick(fx,dt);if (fx==0) flash="";}
            ash=Fighter.afterTick(ash,dt);
            dragon=Fighter.afterTick(dragon,dt);
            fast=Fighter.afterTick(fast,dt);
            if (w.me.hero || w.me.infected || !w.me.active) return;
            var id:String=w.kit[0];
            if (id in CLOCK) {
                var period:Number=id=="A118" && id in contacts && w.m.clock-contacts[id]<=1.25?7:Number(CLOCK[id]);
                gain(w,id,dt/period);
            }
            for (var key:String in burns) {
                var pending:Object=burns[key];
                var f:Fighter=w.m.units[int(key)];
                if (!f.active || !f.infected || f.incarnation!=pending.form) {delete burns[key];continue;}
                if (w.m.clock+.000001<pending.next) continue;
                pending.next+=1;
                if (--pending.remaining<=0) delete burns[key];
                if (w.m.damage(w.me,f,100,false,false,pending.name,"A121",false))
                    w.m.bursts.push({time:w.m.clock,x:f.body.x,y:f.body.chestY,z:f.body.z,type:"ember",missile:true});
            }
        }
        public function fired(w:Arsenal):void {
            lower();shot=flash="";fx=0;
            if (w.code=="A097" && awoken) {
                awoken=false;shot="awaken";
                w.audio.play("ion",.59,.12);
                w.m.hint("觉醒一击",.73);
            } else if (w.code=="A121" && rage && level("A121")>=1) {
                energy.A121-=1;
                rage=energy.A121>=1;
                shot="rage";
                w.audio.play("ember",.52,.09);
            }
            if (shot) {flash=shot;fx=.19;}
        }
        public function right(w:Arsenal):void {
            if (w.code=="A118") {
                if (fast>0 || level(w.code)<1) {
                    w.m.hint(fast>0 ? "狂热生效中" : "狂热蓄能    "+int(level(w.code)*100)+"%",.91);
                    return;
                }
                fast=2.5;energy.A118=0;
                cue("alt",.39);w.audio.play("dash",.7);
                w.m.hint("狂热    2.5 秒内移速提升 40%",1.17);
            } else if (w.code=="A121") {
                if (!rage && level(w.code)<1) {w.m.hint("命中蓄能    最多储存 3 发暴怒弹",1.2);return;}
                rage=!rage;cue("alt",.31);
                w.m.hint(rage ? "暴怒弹    左键发射" : "普通霰弹",.9);
                w.audio.play("select",.61,.08);
            }
        }
        public function activate(w:Arsenal):void {
            var id:String=w.code;
            if (w.action || w.loadPaused || id=="A120" && w.attackWait>.000001) {
                w.m.hint(w.action=="reload"?"换弹中    稍后释放":"收招中    稍后释放",.81);
                return;
            }
            if (id=="A097" && awoken) {w.m.hint("觉醒已装填    左键发射",1);return;}
            if (id=="A113" && dragon>0) {w.m.hint("龙威生效中",1);return;}
            if (level(id)<1) {w.m.hint("命中变异体蓄能    "+int(level(id)*100)+"%",.96);return;}
            energy[id]=0;
            cue("skill",id=="A113"?.55:.54);
            if (id=="A113") {
                dragon=8;w.m.hint("龙威    8 秒内射击不耗弹");
                w.audio.play("roar",.54,.04);
            } else if (id=="A097") {
                awoken=true;w.m.hint("觉醒已装填    左键发射");
                w.audio.play("prime",.81,.1);
            } else {
                storm(w,false);
                w.attackWait=.58;w.locks[w.code]=w.m.clock+.58;
                w.m.cam.fire(Number(w.s.kick)*1.76,1,1,true);
                w.m.hint("能量风暴",.72);
            }
        }
        /** A directed column clipped to the first wall, with a second
         * visibility test for a target near the edge of the column. */
        public function storm(w:Arsenal,cyclone:Boolean):void {
            var p:Motor=w.me.body,m:Match=w.m;
            var yaw:Number=m.cam.aimYaw,pitch:Number=m.cam.aimPitch;
            var dx:Number=-Math.sin(yaw)*Math.cos(pitch),dy:Number=Math.sin(pitch),dz:Number=-Math.cos(yaw)*Math.cos(pitch);
            var x:Number=p.x,y:Number=p.eyeY,z:Number=p.z;
            var length:Number=m.world.raycast(x,y,z,dx,dy,dz,cyclone?15:38);
            var width:Number=cyclone?1.86:1.26;
            var label:String=cyclone?"烈风":"能量风暴";
            for each (var f:Fighter in m.units) {
                if (!f.active || !f.infected || f.protect>0) continue;
                var q:Motor=f.body;
                var rx:Number=q.x-x,ry:Number=q.chestY-y,rz:Number=q.z-z;
                var depth:Number=dx*rx+dy*ry+dz*rz;
                var d2:Number=rx*rx+ry*ry+rz*rz;
                if (depth<0 || depth>length || d2-depth*depth>width*width) continue;
                var d:Number=Math.sqrt(d2);
                if (m.world.raycast(x,y,z,rx,ry,rz,d)<d-.002) continue;
                m.damage(w.me,f,cyclone?1320:1100,false,false,label,w.code,false);
            }
            m.bursts.push({time:m.clock,x:x+dx*length,y:y+dy*length,z:z+dz*length,
                sx:x,sy:y,sz:z,dx:dx,dy:dy,dz:dz,length:length,az:yaw,type:"storm",cyclone:cyclone,missile:true});
            w.audio.play("jump_arc",.78,.05);
        }
    }
}

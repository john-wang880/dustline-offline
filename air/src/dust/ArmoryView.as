package dust {
    /** An isolated armory preview. It never edits the combat kit, magazine,
     * progression, skill energy or the sim's random number generator. */
    public final class ArmoryView {
        private static const ORDER:Array=["aim","draw","shoot","alt","reload","power","slash",
            "throw","nock","pull","spin","skill","zoom","link","tip","recover","rest"];
        private static const RATES:Array=[1,.5,.25];
        public var clips:Array=[],looks:Array=[],index:int=0,model:int=0,rate:int=0;
        public var paused:Boolean=false,time:Number=0;
        public var item:Object;
        public function ArmoryView(bank:Archive,id:String) {
            item=bank.items[id];
            for each (var k:String in ORDER) if (item.clips[k] || k=="alt" && item.alt=="butt") clips.push(k);
            for (var key:String in bank.forms) if (bank.forms[key].id==id) looks.push(key);
            looks.sort();looks.unshift(id);
        }
        public function get action():String {return clips[index];}
        public function get speed():Number {return RATES[rate];}
        public function get form():String {return looks[model];}
        public function get joined():Boolean {
            return item.id=="C035" && (model==1 || model>=5);
        }
        public function get lookName():String {
            var label:String=model?"潜能 "+model:"初始";
            if (item.id=="A097" && model) return "觉醒";
            if (item.id=="C035" || item.id=="A117") {
                var hot:Boolean=model==1 || model>=5;
                var n:int=model<2?0:hot?model-4:model-1;
                var title:String=item.id=="C035" ? hot?"长镰":"双镰" : hot?"满蓄":"普通";
                return title+"    "+(n?"潜能 "+n:"初始");
            }
            return label;
        }
        public function get attack():Boolean {
            return action=="slash" || action=="power" ||
                action=="alt" && Arsenal.hasBladeOrStock(item.alt);
        }
        public function get pair():Boolean {return SwingClock.paired(item,action,joined);}
        public function get motor():Boolean {return item.id=="C032" && action=="slash";}
        public function get contact():Number {
            if (motor) return item.stats.saw.warm;
            return attack ? SwingClock.at(item,action,joined) : 0;
        }
        public function get period():Number {
            if (motor) return contact+8*item.stats.period;
            if (attack) return SwingClock.lengthOf(item,action,joined);
            if (action=="draw") return Math.max(.16,item.t[0]);
            if (action=="link") return 2*BladeDrive.LINK+.96;
            var span:Array=item.clips[action];
            return (span[1]+1-span[0])/24;
        }
        public function get reach():Number {
            if (joined) return .72+item.stats.reach*(action=="slash"?.91:1);
            if (action=="alt") return item.reach;
            return item.stats.reach*(action=="slash"?.91:1);
        }
        public function get second():Boolean {return pair && time>=period;}
        public function get age():Number {return second ? time-period : time;}
        public function select(n:int):void {
            index=(n%clips.length+clips.length)%clips.length;time=0;paused=false;
        }
        public function change():void {
            model=(model+1)%looks.length;
            time=0;
        }
        public function tick(dt:Number):void {
            var length:Number=period*(pair?2:1);
            time=((time+dt)%length+length)%length;
        }
        public function stopAtHit():void {
            if (!attack) return;
            time=pair && Math.abs(time-contact)<.001 ? contact+period : contact;
            paused=true;
        }
        public function get phase():Number {
            if (action!="link") return 0;
            var x:Number=(time-.21)/BladeDrive.LINK;
            var v:Number=Math.max(0,Math.min(1,x,2+.54/BladeDrive.LINK-x));
            return joined?1-v:v;
        }
        public function get visual():String {
            if (action!="link" || looks.length!=8) return form;
            var linked:Boolean=phase>=.46;
            if (linked==joined) return form;
            if (model<=1) return looks[linked?1:0];
            return looks[model+(linked?3:-3)];
        }
        public function get frame():Number {
            var span:Array=item.clips[action];
            if (!span) return .5*(item.clips.aim[0]+item.clips.aim[1]);
            var f:Number=time/period;
            if (motor) {
                f=CameraRig.smooth(.02,.97,Math.min(1,time/contact))*
                    (item.cut[0]+.005*Math.sin(87*time)+.009*Math.sin(50.2655*time));
            } else if (attack) f=SwingClock.fraction(item,action,age,contact,period,second,joined);
            else if (action=="link") f=SwingClock.linkPhase(phase);
            else if (action=="draw") f+=.68*f*(1-f)*(.98-f);
            else return Math.min(span[1],span[0]+time*24);
            return span[0]+(span[1]-span[0])*Math.max(0,Math.min(1,f));
        }
        public function draw(h:Hands):void {
            h.equip(visual);
            h.x=h.y=h.z=h.rx=h.ry=h.rz=0;
            h.aim=h.flash=h.horizontal=h.vertical=h.elbows=0;
            h.scale=.94;
            if (action=="draw") h.drawIn(item.t,age/period);
            if (attack && !motor) {
                h.swing(item,action,Math.min(1,age/contact),Math.max(0,(age-contact)/(period-contact)),
                    action!="slash",second?-1:1);
            }
            var span:Array=item.clips.aim;
            var mix:Number=pair?SwingClock.guard(second,age,contact,period):0;
            h.draw(frame,-1,(span[0]+span[1])*.5,mix);
        }
    }
}

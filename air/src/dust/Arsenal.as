package dust {
    import flash.geom.Vector3D;

    /** Input is latched only once per physics step. All contact and audio cues
     * are crossings on the same clock that the foreground sampler consumes. */
    public final class Arsenal {
        public var m:Match,me:Fighter,audio:AudioBus,ctl:Controls;
        public var code:String="",item:Object,s:Object,slot:int=0,prev:int=1;
        public var kit:Array=[],mag:Array=[0,0],reserve:Array=[0,0],maxima:Array=[0,0],full:Array=[0,0];
        public var saved:Object={},locks:Object={},thrown:Boolean=false;
        public var report:Number=0,tipCue:Number=0,releasePower:Number=0;
        public function get tensing():Boolean {return isGun && s.charge && arming;}
        public function get auxMax():int {
            if (!kit.length || me.hero || me.infected) return 0;
            var mod:Object=m.bank.items[kit[0]].stats.attachment;
            return mod ? int(mod.stock) : 0;
        }
        public function get aux():int {return auxMax && saved[kit[0]] ? int(saved[kit[0]].aux) : 0;}
        public function set aux(n:int):void {
            if (auxMax && saved[kit[0]]) saved[kit[0]].aux=Math.max(0,Math.min(n,auxMax));
        }
        public function get auxRest():Number {
            if (!isGun || !s.attachment) return 0;
            return Math.max(0,Number(saved[code].ready || 0)-m.clock);
        }
        public var action:String="",age:Number=0,duration:Number=1,contact:Number=0,landed:Boolean=false;
        public var heavy:Boolean=false,confirmed:Boolean=false,side:int=1;
        public var reloadAt:Number=0,rackAt:Number=0,drawAt:Number=0,stamp:Number=0;
        public var zoom:Number=0,aimed:Boolean=false,braced:Boolean=false,selector:Boolean=false;
        public var scopeLevel:int=0,scopeBlend:Number=0,focus:Number=0;
        public var cocked:Boolean=false;
        private var flintCue:Number=0;
        private var untilRelease:Boolean=false;
        public var jam:Number=0;
        public function get burstMode():Boolean {return isGun && selector && item.alt=="selector";}
        public var attackWait:Number=0,shotAge:Number=10,rightAge:Number=10,leftAge:Number=10;
        public var chain:int=0,flash:Number=0,bloom:Number=0,heat:Number=0;
        public var powers:WeaponSkills=new WeaponSkills(),haste:Number=0;
        public function get rush():Number {return powers.fast;}
        public function get charge():Number {return powers.level(code);}
        public function get bonusRound():Boolean {return isGun && powers.extra(code);}
        public var beam:Boolean=false,battery:Number=16;
        public function get cell():int {return me.pulse.cells;}
        public var projectiles:Array=[],grenadeMode:int=0,projected:Number=0;
        private var releasedAt:Number=-1,releaseYaw:Number=0;
        public var gold:Boolean=false,goldMags:int=0,moon:int=0,attackBuffer:Number=0;
        public var pair:DualFeed,burst:int=0,stun:Number=0;
        public var antic:Number=0,gap:Number=0,wingAt:Number=0,firstShell:Boolean=false;
        private var bufferKey:int=0,after:Number=0,swish:Boolean,mechanism:Boolean;
        public var bladeDrive:BladeDrive=new BladeDrive();
        private var freeAmmo:Number=0,pause:Number=0,arming:Boolean=false;
        private var meleeHand:int=1,lastShot:Number=-10;
        private var mountedHeld:Boolean=false,suppressRight:Boolean=false;
        private var pausedLoad:Object;
        private var fromReload:Boolean=false;
        private var shotGate:Object={};
        private function get lastCycle():Number {
            return Math.max(Number(shotGate[code] || 0),Number(locks[code] || 0));
        }
        private var wounded:Array=[];
        public function Arsenal(game:Match) {m=game;me=m.me;audio=m.audio;ctl=m.controls;}
        public function get isGun():Boolean {return !me.infected && !me.hero && slot<2;}
        public function get secondaryState():String {
            switch (item.alt) {
                case "selector": return selector ? "三连发" : s.single ? "单发" : "连续射击";
                case "arrowhead": return selector ? "冰霜箭" : "锥头箭";
                case "warm": return heat>=.99 ? "预热就绪" : heat>0 ? "预热 "+int(heat*100)+"%" : "右键预热";
                case "cock": return cocked ? "已待击" : "按住右键待击";
                case "brace": return braced ? "已架枪" : "右键架枪";
                case "rage": return (powers.rage?"暴怒弹  ":"储能  ")+int(charge)+" / 3";
                case "rush": return rush>0?"狂热  "+rush.toFixed(1)+" s":"狂热  "+int(charge*100)+"%";
                case "scatter": case "launcher": return auxRest>.000001 ?
                    item.action+" "+auxRest.toFixed(1)+"s" : item.action+"  ×"+aux;
            }
            return String(item.action || "");
        }
        public function get knife():Boolean {return !me.infected && (me.hero || slot==2);}
        public function get scoped():Boolean {return isGun && s.sight=="scope";}
        public function get u():Number {return Math.min(1,age/Math.max(.001,duration));}
        public function get cutting():Boolean {return action=="power" || action=="slash" || action=="alt" || action=="claw";}
        public function get infinite():Boolean {return isGun && (freeAmmo>0 || m.console.ammo || code=="A113" && powers.dragon>0);}
        public static function hasBladeOrStock(kind:String):Boolean {
            return kind=="bayonet" || kind=="butt" || kind=="saber" || kind=="fang";
        }
        public function get mounted():Boolean {
            return isGun && hasBladeOrStock(item.alt);
        }
        public function get repeatableMount():Boolean {
            return isGun && (item.alt=="butt" || item.alt=="bayonet");
        }
        public function get loadPaused():Boolean {return pausedLoad!=null;}
        public function get loadProgress():Number {
            return pausedLoad ? pausedLoad.age/pausedLoad.duration : action=="reload" ? u : 0;
        }
        public function get repeatHeld():Boolean {return mountedHeld && ctl.held[2];}
        // A contact hold belongs to the drawing clock. A confirmed hit and a
        // miss always reach the next legal strike on exactly the same tick.
        public function get poseAge():Number {
            if (!cutting || !landed || age<contact || pause<=0) return age;
            var tail:Number=duration-contact;
            return contact+Math.max(0,age-contact-pause)*tail/Math.max(.01,tail-pause);
        }
        public function get reloadBlend():Number {
            if (!pausedLoad || action!="alt") return 0;
            var x:Number=fromReload ? 1-CameraRig.smooth(0,Math.min(.105,contact*.46),age) : 0;
            if (!repeatHeld && !(attackBuffer>0 && bufferKey==2))
                x=Math.max(x,1-CameraRig.smooth(0,Math.min(.12,(duration-contact)*.49),duration-age));
            return x;
        }
        public function disarm():void {
            // A held mount must never turn into a free heavy knife hit or claw after a switch.
            bladeDrive.brake(this,false);
            if (code=="C032" && ctl.held[1] && !ctl.taps[1]) bladeDrive.blocked=true;
            suppressRight=ctl.held[2] && !ctl.taps[2];
            mountedHeld=cocked=false;if (pair) pair.clear();
            if (arming) {arming=false;heat=0;}
            if (action=="pull" && releasedAt<0) {action="";age=0;grenadeMode=0;}
            bufferKey=0;attackBuffer=0;
        }
        public function get keyName():String {return me.infected ? (beam ? "双束射线" : me.alpha ? "母体利爪" : "变异利爪") : item.name;}
        public function reset(newRound:Boolean):void {
            if (!newRound && code && saved[kit[0]]) remember();
            if (newRound) {saved={};locks={};shotGate={};thrown=false;projectiles.length=0;stamp=0;battery=16;}
            powers.reset(newRound);bladeDrive.reset(this,newRound);haste=freeAmmo=0;beam=false;
            prev=1;slot=0;kit=me.hero ? ["E004","E007"] : m.cfg.kit.concat();
            if (me.infected) {code="";item=s={};slot=2;cancel();pair=null;return;}
            if (!me.hero) pouch(newRound);
            select(0,true);
        }
        private function pouch(fresh:Boolean):void {
            moon=WeaponSkills.pieces(kit);
            gold=m.bank.pieces(kit)>=2;
            goldMags=m.bank.magazines(m.cfg.bags);
            for (var k:int=0;k<2;k++) {
                var id:String=kit[k];
                var a:Object=m.bank.items[id],w:Object=a.stats;
                var extra:int=id=="A069"?2:3;
                if (a.family=="霰弹" || id=="A060" || id=="A086") extra++;
                var cellFeed:Boolean=w.effect=="cell";
                var baseClip:int=w.stock+(cellFeed?200:0),baseStore:int=cellFeed?0:w.reserve+w.stock*extra;
                var unit:int=cellFeed?100:w.stock;
                var lunar:Boolean=moon>=2 && WeaponSkills.moonItem(id);
                maxima[k]=baseClip+(cellFeed?unit*goldMags:0);
                full[k]=baseStore+(cellFeed?0:unit*(goldMags+(lunar?1:0)));
                if (fresh || !saved[id]) saved[id]={clip:baseClip,store:baseStore,bonus:[unit,unit,unit,unit,unit],
                    aux:w.attachment ? int(w.attachment.stock) : 0,ready:0};
                var ledger:Object=saved[id];
                mag[k]=ledger.clip;reserve[k]=ledger.store;
                if (lunar) reserve[k]+=ledger.bonus[4];
                for (var j:int=0;j<goldMags;j++) {
                    if (cellFeed) mag[k]+=ledger.bonus[j];
                    else reserve[k]+=ledger.bonus[j];
                }
            }
        }
        private function remember():void {
            // The menu may have replaced cfg.bags. Save the old loadout using
            // its own magazine count, keeping detached rounds per weapon.
            for (var i:int=0;i<2;i++) {
                var w:Object=m.bank.items[kit[i]].stats,entry:Object=saved[kit[i]];
                var pool:Boolean=w.effect=="cell";
                var unit:int=pool?100:w.stock;
                var rounds:int=pool?mag[i]:reserve[i],cap:int=pool?maxima[i]:full[i];
                var lunar:Boolean=moon>=2 && WeaponSkills.moonItem(kit[i]);
                var filled:Boolean=rounds==cap,base:int=filled ? cap-unit*(goldMags+(lunar?1:0)) : pool?entry.clip:entry.store;
                if (lunar) {
                    entry.bonus[4]=Math.min(filled?unit:entry.bonus[4],Math.max(0,rounds-base));
                    rounds-=entry.bonus[4];
                }
                for (var j:int=0;j<goldMags;j++) {
                    entry.bonus[j]=Math.min(filled?unit:entry.bonus[j],Math.max(0,rounds-base));
                    rounds-=entry.bonus[j];
                }
                entry.clip=pool?rounds:mag[i];entry.store=pool?0:rounds;
            }
        }
        public function bagChange():void {
            if (me.infected || me.hero) return;
            remember();
            var active:int=slot;
            kit=m.cfg.kit.concat();pouch(false);
            select(active==3 && thrown ? 0 : active,false);
        }
        public function needAmmo():Boolean {
            return mag[0]<maxima[0] || mag[1]<maxima[1] || reserve[0]<full[0] || reserve[1]<full[1] ||
                aux<auxMax;
        }
        public function refill():void {
            if (me.infected || me.hero) return;
            pausedLoad=null;
            for (var i:int=0;i<2;i++) {mag[i]=maxima[i];reserve[i]=full[i];}
            aux=auxMax;
            if (pair) pair.sync(mag[slot]);
            if (action=="reload") {action="";attackWait=0;}
        }
        public function cancel():void {
            me.pulse.cancel();disarm();bladeDrive.cancel(this);pausedLoad=null;fromReload=false;
            action="";age=zoom=flash=pause=report=tipCue=releasePower=attackWait=attackBuffer=heat=antic=0;
            scopeLevel=0;scopeBlend=focus=0;
            shotAge=rightAge=leftAge=10;aimed=braced=landed=confirmed=arming=false;
            untilRelease=false;flintCue=jam=0;releasedAt=-1;grenadeMode=0;
            powers.lower();selector=false;burst=0;bufferKey=0;chain=0;contact=0;stun=0;
        }
        public function select(index:int,silent:Boolean=false):void {
            if (me.infected) {
                if (me.ascended && me.alpha && (index==1 || index==2)) {
                    beam=index==1;cancel();slot=index;audio.play("action",.5);
                }
                return;
            }
            if (index<0 || index>=kit.length || (index==3 && thrown)) return;
            if (!silent && index==slot && code==kit[index]) return;
            if (slot!=index) prev=slot;
            slot=index;code=kit[index];item=m.bank.items[code];s=item.stats;cancel();
            pair=null;meleeHand=1;
            if (code=="B038" && locks[code]>m.clock) jam=locks[code]-m.clock;
            if (isGun && saved[code]) {
                selector=Boolean(saved[code].selector);
                if (s.effect=="split") {
                    if (!saved[code].pair) saved[code].pair=new DualFeed(mag[slot]);
                    pair=saved[code].pair;pair.clear();pair.sync(mag[slot]);
                }
            }
            if (silent) return;
            action="draw";duration=Math.max(.16,item.t[0]);drawAt=duration*.61;
            attackWait=duration;
            if (slot==2 || me.hero) audio.play(code=="C002" ? "steel_draw" : "unsheathe",.68);
            else audio.play(slot==1 ? "sidearm" : slot==3 ? "prime" : "draw",.55);
            mechanism=false;
        }
        private function switchKeys():void {
            var k:Vector.<Boolean>=ctl.taps;
            if (k[49]) select(0);else if (k[50]) select(1);
            else if (k[51]) select(2);else if (k[52]) select(3);
            else if (k[81] || k[86] || ctl.wheel) {
                if (me.infected) {if (me.ascended && me.alpha) select(beam?2:1);return;}
                var n:int=me.hero ? 2 : thrown ? 3 : 4;
                select(ctl.wheel || k[86] ? (slot+(ctl.wheel<0?-1:1)+n)%n : prev<n ? prev : 0);
            }
        }
        private function ageEffects(dt:Number):void {
            shotAge+=dt;rightAge+=dt;leftAge+=dt;
            if (report>0) report=Fighter.afterTick(report,dt);
            if (tipCue>0) tipCue=Fighter.afterTick(tipCue,dt);
            if (jam>0) jam=Fighter.afterTick(jam,dt);
            if (flintCue>0) {
                flintCue=Fighter.afterTick(flintCue,dt);
                if (!flintCue) audio.play("bolt_close",.64,.14,.20);
            }
            flash=Math.max(0,flash-dt*18);
            bloom=Math.max(0,bloom-dt*2.9);
            if (shotAge>.21) chain=0;
            if (stamp>0) {stamp-=dt;if (stamp<=0) audio.play("stamp_only",.87);}
        }
        /** Release the finishing strike and play its delayed impact sound.
         * No input, ammunition transfer, projectile or new hit is possible. */
        public function endPose(dt:Number):void {
            ageEffects(dt);
            if (cutting && confirmed && age+dt<duration) age+=dt;
            else {action="";age=0;pausedLoad=null;}
            zoom=Math.max(0,zoom-dt*5);
            aimed=braced=selector=false;
        }
        public function step(dt:Number):void {
            ageEffects(dt);
            if (haste>0) haste-=dt;
            if (freeAmmo>0) freeAmmo=Fighter.afterTick(freeAmmo,dt);
            powers.tick(this,dt);bladeDrive.tick(this,dt);
            if (stun>0) stun-=dt;
            attackWait=Math.max(-.022,attackWait-dt);
            attackBuffer-=dt;
            if (m.injection>0 || m.console.flying) return;
            if (!ctl.held[2] || ctl.taps[2]) suppressRight=false;
            switchKeys();
            if (ctl.taps[70]) skill();
            if (ctl.taps[82] && code=="C035" && !action) {mechanism=false;bladeDrive.link(this);}
            if (ctl.taps[82] && isGun && !m.parkour) {
                if (s.charge) {
                    arming=false;heat=attackBuffer=0;
                    untilRelease=ctl.held[1];
                }
                if (!s.feed || mag[slot]>0) reload();
            }
            if (!ctl.held[2] || !repeatableMount) mountedHeld=false;
            if (ctl.taps[2] && repeatableMount) mountedHeld=ctl.held[2];
            // Physical edges, independent of the trigger buffer and bolt
            // cycle. Holding RMB never steps from 4x to 8x automatically.
            if (scoped && ctl.taps[2] && me.active) {
                scopeLevel=(scopeLevel+1)%3;
                aimed=scopeLevel>0;
                audio.play("action",.43,0,.028);
            }
            var hammer:Boolean=isGun && item.alt=="cock";
            if (hammer) {
                if (!ctl.held[2] || ctl.released[2] || action=="reload" || suppressRight) {
                    cocked=false;
                    attackBuffer=0;
                } else if (ctl.taps[2] && !cocked) {
                    cocked=true;audio.play("clink",.53,.09,.094);
                }
                if (ctl.taps[1] && !cocked) m.hint("先按住右键待击，再单击左键",1.1);
            }
            if (pair && (ctl.taps[1] || ctl.taps[2])) {
                var buffer:Number=action=="draw" ? Math.min(.295,duration-age+.03) : .128;
                pair.press(ctl,m.clock+buffer);
                if (me.vanish>0) {me.vanish=0;me.protect=0;}
            } else if (hammer ? ctl.taps[1] && cocked : ctl.taps[1] || ctl.taps[2] && !scoped) {
                bufferKey=ctl.taps[2] && !scoped && !hammer ? 2 : 1;
                attackBuffer=action=="draw" ? Math.min(.295,Math.max(.145,duration-age+.03)) : .133;
                if (slot==3 && !me.infected && (!action || action=="draw")) {
                    grenadeMode=bufferKey;releasedAt=-1;
                    if (action=="draw") attackBuffer=Math.max(attackBuffer,duration-age+.04);
                }
                if (mounted && ctl.taps[2]) {
                    if (action=="alt" && duration-age>.12) attackBuffer=0;
                    if (action=="reload") attackBuffer=Math.max(.20,Math.min(.45,lastCycle-m.clock+.02));
                }
                if (me.vanish>0) {me.vanish=0;me.protect=0;}
            }
            if (slot==3 && grenadeMode && releasedAt<0 && (ctl.released[grenadeMode] || !ctl.held[grenadeMode])) {
                // Match.clock already points to the end of this update.
                // Edge events were collected at the beginning of the step.
                releasedAt=Math.max(0,m.clock-dt);releaseYaw=m.cam.aimYaw;
            }
            if (holdAim()) aimed=ctl.held[2] && !suppressRight && !action;
            var sight:Boolean=aimed && action!="reload";
            zoom+=(Number(sight)-zoom)*(1-Math.exp(-dt*(sight ? 23 : 19)));
            if (zoom<.001) zoom=0;else if (zoom>.999) zoom=1;
            scopeBlend=scopeLevel==2 ? Math.min(1,scopeBlend+10*dt) : Math.max(0,scopeBlend-10*dt);
            focus=code=="A117" && sight ? Math.min(1,focus+dt/1.32) : 0;
            // Take priority over a reload's final round transfer, even when
            // the magazine is empty. Leave a shotgun's current shell intact.
            if (action=="reload" && wantsMount() && lastCycle<=m.clock+.000001) {
                holdReload();
                return;
            }
            updateAction(dt);
            if (pausedLoad && !action && !wantsMount()) {
                resumeReload();
                return;
            }
            if (isGun && !action && s.feed && mag[slot]<=0) autoFeed();
            var left:Boolean=ctl.held[1],right:Boolean=ctl.held[2] && !suppressRight;
            var pressed:int=attackBuffer>0 ? bufferKey : 0;
            if (pair) {
                if (action || !me.active) return;
                pair.sync(mag[slot]);
                var hands:int=pair.pull(m,infinite,Math.max(.045,Number(s.period))*(haste>0?.86:1),suppressRight);
                if (hands) shoot(false,hands);
                else if (!infinite && mag[slot]==0 && (left || right || ctl.taps[1] || ctl.taps[2])) reload();
                return;
            }
            if (isGun && s.charge) {drawString(dt,left,pressed);return;}
            if (isGun && (item.alt=="warm" || item.alt=="brace")) {
                var priming:Boolean=!action && (left || right || braced);
                if (item.alt=="brace" && (left || pressed==1) && !action) heat=1;
                heat=Math.max(0,Math.min(1,heat+dt*(priming ? 1.9 : -2.6)));
            }
            if (action=="reload" && s.shell && pressed==1 && mag[slot]>0) {
                action="";attackWait=0;
            }
            if (action=="pull" && releasedAt>=0 && age>=.22) {
                action="throw";age=0;duration=.43;contact=.108;confirmed=false;
            }
            if (action || attackWait>.000001 || !me.active) return;
            if (code && locks[code]>m.clock+.000001) return;
            if (isGun && (s.attachment || s.feed) && shotGate[code]>m.clock+.000001) return;
            if (beam) {
                if (me.pulse.player(m,dt,left || pressed==1,left)) {
                    flash=1;shotAge=0;attackBuffer=0;
                }
            } else if (knife || me.infected) {
                if (code=="C032") {
                    if (pressed==1) {pressed=0;attackBuffer=0;}
                    if (right || pressed==2 || !left) {
                        bladeDrive.brake(this,true);
                        if (right || pressed==2) swing(true);
                    } else if (bladeDrive.advance(this,dt)) {
                        hitMelee();shotAge=0;
                    }
                } else if (pressed || right || left) swing(pressed?pressed==2:right);
            } else if (slot==3 && pressed) {
                grenadeMode=pressed;action="pull";age=0;duration=.32;audio.play("prime",.64);
            } else if (isGun) {
                if (pressed==2 || wantsMount()) secondary();
                else if (pressed==1 || burst>0 || left && !hammer && !burstMode && (!s.single || item.alt=="warm")) {
                    if (hammer && !cocked) return;
                    if (item.alt=="warm" && heat<.99) return;
                    if (mag[slot]>0 || infinite || bonusRound) shoot(false);
                    else reload();
                }
            }
            if (pressed) attackBuffer=0;
        }
        /** Holding a bow or sling builds tension only when its previous shot
         * has recovered. A complete tap in one low-rate frame still fires. */
        private function drawString(dt:Number,left:Boolean,pressed:int):void {
            if (untilRelease) {
                if (!left) untilRelease=false;
                attackBuffer=0;
                return;
            }
            if (action || !me.active) return;
            if (pressed==2 || ctl.taps[2]) {
                secondary();
                attackBuffer=0;
            }
            if (attackWait>.000001 || s.feed && shotGate[code]>m.clock+.000001) return;
            if (mag[slot]<=0 && !infinite) {reload();return;}
            if (!arming && (left || ctl.taps[1] || pressed==1)) {
                arming=true;tipCue=attackBuffer=0;
                audio.play(s.effect=="stone" ? "elastic" : s.effect=="snow" ? "pump" : "strap",.28,-.03,.14);
            }
            if (arming && left) {
                var before:Number=heat;
                heat=Math.min(1,heat+dt/(slot==0?1.30:.89));
                if (heat>.99999) heat=1;
                if (heat==1 && before<1) audio.play("clink",.31,.03,.10);
            }
            if (arming && (ctl.released[1] || !left && (ctl.taps[1] || pressed==1))) {
                releasePower=heat;
                shoot(false);
                arming=false;heat=0;attackBuffer=0;
            } else if (!left) {
                // Losing focus clears both pressed buttons without firing.
                arming=false;heat=0;
            }
        }
        private function wantsMount():Boolean {
            return mounted && me.active && (repeatHeld || (attackBuffer>0 && bufferKey==2));
        }
        private function holdReload():void {
            pausedLoad={age:age,duration:duration,seated:mechanism,racked:swish};
            attackBuffer=0;
            swing(true);
            fromReload=true;
        }
        private function resumeReload():void {
            action="reload";age=pausedLoad.age;duration=pausedLoad.duration;
            mechanism=pausedLoad.seated;swish=pausedLoad.racked;
            attackWait=duration-age;pausedLoad=null;fromReload=false;
        }
        private function updateAction(dt:Number):void {
            if (!action) return;
            age+=dt;
            if (action=="link" && !mechanism && age>=duration*.55) {
                mechanism=true;audio.play("bolt_close",.55);audio.play("steel_ring",.25,.12);
            }
            if (action=="draw" && !mechanism && age>=drawAt) {
                mechanism=true;audio.play(knife ? "steel_ring" : slot==1 ? "bolt_close" : "clink",knife ? .25 : .4);
            }
            if (cutting) {
                if (!swish && age>=wingAt) {
                    swish=true;
                    var windCue:String=me.infected ? "claw" : heavy ? "steel_swish" : "swing";
                    if (action=="alt") windCue=item.alt=="butt" ? "bash" : item.alt=="saber" ? "jump_arc" :
                        item.alt=="fang" ? "swing" : "lunge";
                    audio.play(windCue,heavy ? .82 : .58);
                }
                if (!confirmed && age+.000001>=contact) {
                    confirmed=true;
                    hitMelee();
                    if (landed) {
                        pause=me.infected ? .019 : mounted ? (m.hitKill ? .062 : .037) : heavy ? .044 : .024;
                    }
                }
            } else if (action=="reload") {
                if (!mechanism && age>=reloadAt) {
                    mechanism=true;audio.play(s.shell ? "shell_seat" : s.feed=="singleCycle"?"round_seat":"mag_seat",.73);
                }
                if (!swish && age>=rackAt) {swish=true;audio.play(s.shell?"pump":"bolt_close",.51);}
            } else if (action=="throw" && !confirmed && age>=contact) {
                confirmed=true;thrown=!m.console.ammo;
                projectiles.push(new Payload(m,this,Math.max(0,m.clock-releasedAt-dt),releaseYaw,m.cfg.lowFootball));
                audio.play("throw",.67);
            }
            if (age+.000001<duration || action=="pull") return;
            var last:String=action;
            action="";age=0;
            if (last=="reload") {
                var n:int=Math.min(reserve[slot],maxima[slot]-mag[slot]);
                if (s.shell) n=Math.min(1,n);
                topUp(n);
                if (s.shell && !ctl.held[1] && mag[slot]<maxima[slot] && reserve[slot]>0) reload(true);
            } else if (last=="throw") select(prev<3 ? prev : 0);
        }
        // Tube-fed snowballs roll directly into the empty chamber. The
        // five-shot flintlock indexes during a single two-second cycle,
        // even when the player has stowed it and brought it back out.
        public function get cycleLeft():Number {
            return isGun && s.feed=="singleCycle" ? Math.max(0,Number(shotGate[code] || 0)-m.clock) : 0;
        }
        private function topUp(count:int):void {
            if (count<=0) return;
            if (mag[slot]==0 && s.first_empty) saved[code].usedFast=true;
            if (pair) pair.load(count);
            mag[slot]+=count;reserve[slot]-=count;
        }
        private function autoFeed():Boolean {
            if (!isGun || !s.feed) return false;
            if (mag[slot]>0 || infinite) return s.feed=="stream";
            if (reserve[slot]<=0) return true;
            var wait:Number=cycleLeft;
            if (wait>.000001) {
                duration=Number(s.period);
                action="reload";age=duration-wait;attackWait=wait;
                reloadAt=duration*.56;rackAt=duration*.92;
                mechanism=age>=reloadAt;swish=age>=rackAt;
                aimed=false;
            } else {
                topUp(Math.min(maxima[slot],reserve[slot]));
                audio.play("round_seat",.51,-.05,.15);
            }
            return true;
        }
        private function holdAim():Boolean {
            return isGun && s.sight=="optic" && !item.alt;
        }
        public function reload(nextShell:Boolean=false):void {
            if (!isGun || action || report>0 || mag[slot]>=maxima[slot] || reserve[slot]<=0) return;
            if (s.feed && autoFeed()) return;
            aimed=scopeLevel>0;burst=0;arming=cocked=false;heat=tipCue=0;powers.lower();
            action="reload";age=0;shotAge=rightAge=leftAge=10;
            duration=code=="B032" && burstMode ? 2 : Math.max(.48,Number(s.reload));
            if (s.shell) duration=Math.max(.31,duration/maxima[slot])+(nextShell ? 0 : .185);
            if (s.first_empty && !mag[slot] && !saved[code].usedFast) duration*=Number(s.first_empty);
            duration*=haste>0 ? .72 : 1;
            attackWait=duration;
            firstShell=!nextShell;
            reloadAt=Math.min(.89,Math.max(.26,item.t[5]))*duration;
            rackAt=duration*.91;mechanism=swish=false;
            if (!nextShell) audio.play("unlatch",.68);
        }
        private function swing(strong:Boolean):void {
            fromReload=false;powers.lower();
            heavy=strong;landed=confirmed=swish=false;pause=0;age=0;
            aimed=false;shotAge=rightAge=leftAge=10;
            if (me.infected) {
                action="claw";duration=strong?.54:.32;contact=strong?.203:.078;side=-side;
            } else if (knife) {
                action=strong ? "power" : "slash";
                var both:Boolean=code=="C035" && bladeDrive.joined;
                contact=SwingClock.at(item,action,both);
                duration=SwingClock.lengthOf(item,action,both);
                side=1;
                if (s.style=="pair" && !strong && !both) {side=meleeHand;meleeHand*=-1;}
                bladeDrive.prepare(this);
                if (strong) audio.play("steel_mass",.44);
            } else {
                action="alt";contact=SwingClock.at(item,action);duration=SwingClock.lengthOf(item,action);side=1;
                audio.play(item.alt=="butt" ? "strap" : "flick",.42);
            }
            attackWait=duration;
            if (code && !m.parkour) locks[code]=m.clock+duration;
            wingAt=Math.max(.001,contact-(heavy ? .103 : .061));
            me.attack=me.span=duration;me.heavy=strong;
        }
        private function secondary():void {
            switch (item.alt) {
                case "butt":case "bayonet":case "fang":case "saber":swing(true);return;
                case "launcher":case "scatter":
                    if (auxRest>.000001) return;
                    if (aux<=0 && !infinite) {
                        audio.play("clink",.52);
                        m.hint("下挂弹药已耗尽    寻找补给箱",1.15);return;
                    }
                    if (!infinite) aux--;
                    saved[code].ready=m.clock+Number(s.attachment.interval);
                    report=.38;
                    shoot(true);
                    return;
                case "warm":case "cock":return;
                case "brace":
                    if (!braced && !me.body.plant()) {m.hint("落地后才能架枪");return;}
                    braced=!braced;audio.play("bolt_close",.81);m.hint(braced ? "架枪    右键收起支架" : "解除架枪");return;
                case "selector":case "arrowhead":
                    if (burst>0) return;
                    selector=!selector;if (saved[code]) saved[code].selector=selector;
                    if (item.alt=="arrowhead") {
                        if (!arming) tipCue=.56;
                        audio.play("clink",.60,.09);
                        m.hint(selector?"冰霜箭    命中减速":"锥头箭    满弓穿透",.91);
                    } else {
                        audio.play("action",.64);
                        m.hint(selector ? "三连发" : s.single ? "单发" : "连续射击");
                    }
                    return;
                case "rush":case "rage":powers.right(this);return;
            }
            if (holdAim()) return;
            if (s.sight!="hip" && s.sight!="dual") {
                aimed=!aimed;audio.play("action",.43);
            }
        }
        private function skill():void {
            if (me.hero) return;
            if (isGun && item.ability) {powers.activate(this);return;}
            if (me.cool>0) return;
            if (me.infected) {
                if (!me.rush(m.cfg)) return;
                audio.play("roar",.71);m.hint(me.alpha ? "母体护盾    减伤 50%" : "加速    持续 3 秒    冷却 30 秒");
                if (!me.alpha) {
                    switch(m.cfg.strain) {
                        case 1: me.vanish=1.4;break;
                        case 2: me.hp=Math.min(me.maxHP,me.hp+950);break;
                        case 4: me.slow=0;me.toxin=0;m.hint("突围    解除减速");break;
                        case 5:
                            for each (var b:Fighter in m.units)
                                if (!b.infected && b.active && Match.distance(b.body,me.body)<8) b.toxin=2.1;
                            break;
                    }
                }
                return;
            }
            me.hp=Math.min(me.maxHP,me.hp+45);haste=freeAmmo=5.5;me.cool=22;
            audio.play("heal",.67);m.hint("战斗强化    5.5 秒内射击不耗弹");
        }
        private function shoot(secondaryShot:Boolean,hands:int=0):void {
            if (arming && heat<.07) heat=.07;
            if (burstMode && !burst) burst=3;
            if (burst>0) burst--;
            if (mag[slot]<=1 && !infinite) burst=0;
            var rounds:int=hands==3?2:1;
            if (!secondaryShot && !infinite && !bonusRound) mag[slot]-=rounds;
            if (code=="B038" && m.rand()<.06) {
                jam=attackWait=.92;locks[code]=m.clock+jam;
                audio.play("clink",.79,.15);
                m.hint("铁管左轮    卡壳",.91);
                return;
            }
            if (s.feed=="singleCycle") flintCue=.45;
            powers.fired(this);
            side=hands ? (hands==3?0:hands==1?-1:1) : item.dual ? (side>=0?-1:1) : 1;
            if (side>=0) rightAge=0;
            if (side<=0) leftAge=0;
            shotAge=0;chain++;flash=1;
            bloom=Math.min(1,bloom+(braced?.044:.16));
            var launcher:Boolean=secondaryShot && item.alt=="launcher";
            if (launcher || s.effect=="arrow" || s.effect=="stone" || s.effect=="snow") {
                projectiles.push(new Missile(this,launcher));
            } else Ballistics.group(this,secondaryShot,hands==3);
            var enhanced:Boolean=powers.shot!="";
            powers.shot="";
            if (code=="A117") focus=0;
            if (item.alt=="arrowhead") tipCue=0;
            var high:Boolean=s.sight=="scope";
            var gain:Number=secondaryShot ? 1.92 : enhanced ? 1.39 : braced?.36:hands==3?1.43:1;
            m.cam.fire(Number(s.kick)*gain,chain,side,high);
            var rest:Number=Math.max(.045,Number(s.period));
            if (secondaryShot) rest=launcher ? .817 : .647;
            if (burstMode) {
                rest=burst>0 ? rest*.632 : .173;
                if (code=="B032") rest=burst>0 ? .07 : .36;
            }
            if (m.clock-lastShot>.28) attackWait=0;
            if (secondaryShot || s.feed=="singleCycle") attackWait=rest;
            else if (hands) attackWait=Math.max(0,Math.min(pair.leftReady,pair.rightReady)-m.clock);
            else attackWait+=rest*(haste>0?.86:1);
            if (mounted || secondaryShot || s.feed) shotGate[code]=m.clock+attackWait;
            lastShot=m.clock;
            if (secondaryShot) {
                if (launcher) {
                    audio.play("cannon",.82,.07);
                    audio.play("clink",.57,.19);
                } else audio.play("buck",.827,.07);
                return;
            }
            var soundKey:String=s.effect=="stone" ? "elastic" : s.effect=="snow" ? "pump" :
                s.effect=="arrow" ? "string" : high ? "sniper" : item.family=="霰弹" ? "buck" :
                item.family=="机枪" ? "belt" : slot==1 ? "pistol" : item.family=="冲锋" ? "smg" :
                item.family=="弩箭" ? "string" : item.form=="ak" ? "carbine" : "rifle";
            if (item.desc && item.desc.indexOf("消声")>=0) soundKey="suppressed";
            if (hands==3) {
                audio.play(soundKey,.51,-.31,0);
                audio.play(soundKey,.51,.31,0);
            } else audio.play(soundKey,high?.84:.69,hands?.28*side:side<0?-.085:.032);
        }
        private function hitMelee():void {
            var p:Motor=me.body;
            var yaw:Number=m.cam.aimYaw,pitch:Number=m.cam.aimPitch;
            var dx:Number=-Math.sin(yaw),dz:Number=-Math.cos(yaw);
            var range:Number=me.infected ? heavy?2.10:1.82 : knife ? Number(s.reach)*(heavy?1:.91) : item.reach;
            var cone:Number=me.infected ? .71 : knife ? (heavy?.59:.70) : item.alt=="butt"?.55:.85;
            var isBayonet:Boolean=mounted && item.alt=="bayonet";
            var sawing:Boolean=code=="C032" && bladeDrive.active && !heavy;
            var linked:Boolean=code=="C035" && bladeDrive.joined;
            var cyclone:Boolean=code=="C035" && heavy && bladeDrive.whirl>=1;
            var spinCut:Boolean=code=="C038" && heavy;
            var parried:Boolean=knife && bladeDrive.counter;
            var point:Boolean=sawing || heavy && knife && !linked && (s.style=="pair" || s.style=="point");
            bladeDrive.counter=false;bladeDrive.parryUntil=-1;
            if (linked) {range+=.72;if (heavy) cone=.41;}
            if (cyclone) bladeDrive.whirl=0;
            var cutKills:Boolean=false,cutHeads:Boolean=false;
            var targets:Array=[];
            for each (var b:Fighter in m.units) {
                if (!b.active || b.infected==me.infected || b.protect>0) continue;
                var q:Motor=b.body,rx:Number=q.x-p.x,rz:Number=q.z-p.z;
                var h:Number=Math.sqrt(rx*rx+rz*rz);
                var offset:Number=rx*dx+rz*dz;
                if (isBayonet ? h>=range || offset<=0 : h>range+.12 || !spinCut && offset<Math.max(-.1,h*cone-.29)) continue;
                var height:Number=p.eyeY+Math.tan(pitch)*Math.max(h,.16)-q.y;
                var band:Number=b.alpha ? 1.13 : 1;
                var critical:Boolean=isBayonet ? height>=1.24*band && height<=2.46*band : height>q.height-.46 && height<q.height+.36;
                var lateral:Number=Math.abs(rx*dz-rz*dx);
                if (isBayonet && lateral>(critical?1.32:1.05)) continue;
                if (point && (offset<=0 || lateral>(critical?.735:.60))) continue;
                if (height<-.27 || height>Math.max(q.height+.48,isBayonet?2.46*band:0) || !m.canSee(p,q)) continue;
                targets.push({b:b,rank:isBayonet||point?h:h+(h-offset)*2,head:critical,
                    rear:rx*(-Math.sin(b.yaw))+rz*(-Math.cos(b.yaw))>h*.54});
            }
            targets.sortOn("rank",Array.NUMERIC);
            var total:int=spinCut ? targets.length : knife && heavy && (me.hero || linked || s.style=="wide" || s.style=="chop") ? 4 : 1;
            landed=false;
            for (var j:int=0;j<Math.min(targets.length,total);j++) {
                var t:Object=targets[j];b=t.b;
                if (me.infected) {landed=m.scratch(me,b,heavy)||landed;continue;}
                var key:String=knife && !heavy?"base":"heavy";
                if (t.rear && knife && item.impact && item.impact[heavy?"ambush":"rear"]) key=heavy?"ambush":"rear";
                var amount:Number=heavy ? s.strong : s.damage;
                if (item.impact && item.impact[key])
                    amount=item.impact[key][t.head?1:0];
                else if (t.head) amount*=3.30;
                if (!(amount>0)) amount=knife ? 470 : 485;
                if (sawing) amount*=.45;
                if (parried) amount*=2.5;
                if (linked) amount*=1.48;
                if (m.damage(me,b,amount,true,t.head,isBayonet && t.head ? "刺刀爆头" : knife ? item.name : item.action,code)) {
                    landed=true;
                    cutKills=cutKills || m.hitKill;cutHeads=cutHeads || t.head;
                    if (m.cfg.effects) {
                        q=b.body;
                        var face:Number=Math.max(.12,Match.distance(p,q)-.32);
                        var at:Number=p.eyeY+face*Math.tan(pitch);
                        m.bursts.push({type:"edge",time:m.clock,side:side,saw:sawing,heavy:heavy,ward:false,
                            tone:item.alt=="saber"||item.gold?0xffd169:bladeDrive.joined && code=="C035"?0xff497f:
                                code=="C032"?0xff9946:parried?0x64ecfe:0xff8444,
                            x:q.x-.22*dx,y:Math.min(q.y+q.height,Math.max(q.y+.28,at)),z:q.z-.22*dz});
                    }
                    if (b.active && heavy && s.effect=="stun") b.interrupt(.68);
                    if (b.active && (code=="C032" && heavy || s.effect=="slow")) {
                        b.slowFactor=b.slow>.076 ? Math.min(.36,b.slowFactor) : .36;
                        b.slow=Math.max(.6,b.slow);
                    }
                    if (s.effect=="heal") me.hp=Math.min(me.maxHP,me.hp+130);
                }
            }
            // Resolve the physical edge first, so the remote wave cannot
            // change a direct blade elimination into a recoverable ranged hit.
            if (cyclone) powers.storm(this,true);
            if (landed && !me.infected) {
                m.hitKill=m.hitKill || cutKills;m.hitHead=m.hitHead || cutHeads;
            }
            var wall:Number=m.world.raycast(p.x,p.eyeY,p.z,dx*Math.cos(pitch),Math.sin(pitch),dz*Math.cos(pitch),range);
            if (landed) {
                var finish:Boolean=m.hitKill;
                if (me.infected) audio.play("bite",.71);
                else if (sawing) {
                    if (finish) audio.play("hew_bite_finish",.75);
                    else audio.play("impact_pop",.36,0,.21);
                } else if (knife) {
                    audio.play(heavy ? "steel_thunk" : "bite",.84);
                    if (finish) audio.play(heavy?"hew_bite_finish":"finish",.78);
                    else audio.play(heavy?"hew_bite":"impact_pop",.54);
                } else {
                    var cue:String=item.alt=="butt" ? "bash" : "pierce";
                    audio.play(cue+(finish?"_finish":""),.81);
                }
                if (!sawing || finish) m.cam.strike(heavy,side,finish,knife);
            } else if (wall<range) {
                audio.play("clink",.54,0,sawing?.17:0);
                m.bursts.push({x:p.x+dx*Math.cos(pitch)*wall,y:p.eyeY+Math.sin(pitch)*wall,
                    z:p.z+dz*Math.cos(pitch)*wall,time:m.clock,type:"stone",side:1});
            }
            if (m.sparring) m.sparring.swing(this);
            if (m.autoTest) trace("CONTACT",code,action,contact,age,landed,m.hitKill,m.clock);
        }
        public function flights(dt:Number):void {
            for (var i:int=projectiles.length-1;i>=0;i--) {
                var p:Object=projectiles[i];
                if (!p.step(m,dt)) projectiles.splice(i,1);
            }
        }
    }
}

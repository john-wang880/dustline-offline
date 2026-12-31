package dust {
    import flash.geom.Vector3D;

    /** Input is latched only once per physics step. All contact and audio cues
     * are crossings on the same clock that the foreground sampler consumes. */
    public final class Arsenal {
        public var m:Match,me:Fighter,audio:AudioBus,ctl:Controls;
        public var code:String="",item:Object,s:Object,slot:int=0,prev:int=1;
        public var kit:Array=[],mag:Array=[0,0],reserve:Array=[0,0],maxima:Array=[0,0],full:Array=[0,0];
        public var aux:int=0,saved:Object={},locks:Object={},thrown:Boolean=false;
        public var action:String="",age:Number=0,duration:Number=1,contact:Number=0,landed:Boolean=false;
        public var heavy:Boolean=false,confirmed:Boolean=false,side:int=1;
        public var reloadAt:Number=0,rackAt:Number=0,drawAt:Number=0,stamp:Number=0;
        public var zoom:Number=0,aimed:Boolean=false,braced:Boolean=false,selector:Boolean=false;
        public var scopeLevel:int=0,scopeBlend:Number=0,focus:Number=0;
        public var attackWait:Number=0,shotAge:Number=10,rightAge:Number=10,leftAge:Number=10;
        public var chain:int=0,flash:Number=0,bloom:Number=0,heat:Number=0;
        public var charge:Number=0,haste:Number=0,rush:Number=0,rage:Boolean=false;
        public var cell:Number=20,beam:Boolean=false,beamWarm:Number=0,battery:Number=16;
        public var projectiles:Array=[],grenadeMode:int=0,projected:Number=0;
        public var gold:Boolean=false,goldMags:int=0,attackBuffer:Number=0;
        public var split:int=0,burst:int=0,stun:Number=0;
        public var antic:Number=0,gap:Number=0,wingAt:Number=0,firstShell:Boolean=false;
        private var bufferKey:int=0,after:Number=0,swish:Boolean,mechanism:Boolean;
        private var spin:Number=0,freeAmmo:Number=0,pause:Number=0,arming:Boolean=false;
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
        public function get knife():Boolean {return !me.infected && (me.hero || slot==2);}
        public function get scoped():Boolean {return isGun && s.sight=="scope";}
        public function get u():Number {return Math.min(1,age/Math.max(.001,duration));}
        public function get cutting():Boolean {return action=="power" || action=="slash" || action=="alt" || action=="claw";}
        public function get infinite():Boolean {return isGun && freeAmmo>0;}
        public function get mounted():Boolean {
            return isGun && (item.alt=="bayonet" || item.alt=="butt");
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
            suppressRight=ctl.held[2] && !ctl.taps[2];
            mountedHeld=false;
            bufferKey=0;attackBuffer=0;
        }
        public function get keyName():String {return me.infected ? (beam ? "终极射线" : me.alpha ? "母体利爪" : "变异利爪") : item.name;}
        public function reset(newRound:Boolean):void {
            if (newRound) {saved={};locks={};shotGate={};thrown=false;projectiles.length=0;stamp=0;battery=16;}
            charge=haste=freeAmmo=rush=0;beam=false;cell=20;beamWarm=0;spin=0;
            prev=1;slot=0;kit=me.hero ? ["E004","E007"] : m.cfg.kit.concat();
            if (me.infected) {code="";item=s={};slot=2;cancel();return;}
            if (!me.hero) pouch(newRound);
            select(0,true);
        }
        private function pouch(fresh:Boolean):void {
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
                maxima[k]=baseClip+(cellFeed?unit*goldMags:0);
                full[k]=baseStore+(cellFeed?0:unit*goldMags);
                if (fresh || !saved[id]) saved[id]={clip:baseClip,store:baseStore,bonus:[unit,unit,unit,unit]};
                var ledger:Object=saved[id];
                mag[k]=ledger.clip;reserve[k]=ledger.store;
                for (var j:int=0;j<goldMags;j++) {
                    if (cellFeed) mag[k]+=ledger.bonus[j];
                    else reserve[k]+=ledger.bonus[j];
                }
            }
            aux=m.bank.items[kit[0]].alt=="scatter" ? 4 : 5;
        }
        public function bagChange():void {
            if (me.infected || me.hero) return;
            // The menu already replaced cfg.bags. Save the old loadout using
            // its own magazine count, keeping detached rounds per weapon.
            for (var i:int=0;i<2;i++) {
                var w:Object=m.bank.items[kit[i]].stats,entry:Object=saved[kit[i]];
                var pool:Boolean=w.effect=="cell";
                var unit:int=pool?100:w.stock;
                var rounds:int=pool?mag[i]:reserve[i],cap:int=pool?maxima[i]:full[i];
                var filled:Boolean=rounds==cap,base:int=filled?cap-unit*goldMags:pool?entry.clip:entry.store;
                for (var j:int=0;j<goldMags;j++) {
                    entry.bonus[j]=Math.min(filled?unit:entry.bonus[j],Math.max(0,rounds-base));
                    rounds-=entry.bonus[j];
                }
                entry.clip=pool?rounds:mag[i];entry.store=pool?0:rounds;
            }
            var active:int=slot;
            kit=m.cfg.kit.concat();pouch(false);
            select(active==3 && thrown ? 0 : active,false);
        }
        public function needAmmo():Boolean {
            return mag[0]<maxima[0] || mag[1]<maxima[1] || reserve[0]<full[0] || reserve[1]<full[1] ||
                aux<(m.bank.items[kit[0]].alt=="scatter" ? 4 : 5);
        }
        public function refill():void {
            if (me.infected || me.hero) return;
            pausedLoad=null;
            for (var i:int=0;i<2;i++) {mag[i]=maxima[i];reserve[i]=full[i];}
            aux=m.bank.items[kit[0]].alt=="scatter" ? 4 : 5;
            if (action=="reload") {action="";attackWait=0;}
        }
        public function cancel():void {
            disarm();pausedLoad=null;fromReload=false;
            action="";age=zoom=flash=pause=attackWait=attackBuffer=heat=antic=0;
            scopeLevel=0;scopeBlend=focus=0;
            shotAge=rightAge=leftAge=10;aimed=braced=landed=confirmed=arming=rage=false;
            selector=false;burst=0;bufferKey=0;chain=0;contact=0;stun=0;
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
            if (rush>0) rush-=dt;
            if (stun>0) stun-=dt;
            attackWait=Math.max(-.022,attackWait-dt);
            attackBuffer-=dt;
            if (m.injection>0) return;
            if (!ctl.held[2] || ctl.taps[2]) suppressRight=false;
            switchKeys();
            if (ctl.taps[70]) skill();
            if (ctl.taps[82] && isGun && !m.parkour) reload();
            if (!ctl.held[2] || !mounted) mountedHeld=false;
            if (ctl.taps[2] && mounted) mountedHeld=ctl.held[2];
            // Physical edges, independent of the trigger buffer and bolt
            // cycle. Holding RMB never steps from 4x to 8x automatically.
            if (scoped && ctl.taps[2] && me.active) {
                scopeLevel=(scopeLevel+1)%3;
                aimed=scopeLevel>0;
                audio.play("action",.43,0,.028);
            }
            if (ctl.taps[1] || ctl.taps[2] && !scoped) {
                bufferKey=ctl.taps[2] && !scoped ? 2 : 1;
                attackBuffer=action=="draw" ? Math.min(.295,Math.max(.145,duration-age+.03)) : .133;
                if (mounted && ctl.taps[2]) {
                    if (action=="alt" && duration-age>.12) attackBuffer=0;
                    if (action=="reload") attackBuffer=Math.max(.20,Math.min(.45,lastCycle-m.clock+.02));
                }
                if (me.vanish>0) {me.vanish=0;me.protect=0;}
            }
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
            var left:Boolean=ctl.held[1],right:Boolean=ctl.held[2] && !suppressRight;
            var pressed:int=attackBuffer>0 ? bufferKey : 0;
            if (isGun && s.charge) {
                if (left && action=="") {arming=true;heat=Math.min(1,heat+dt*1.43);}
                if (ctl.released[1] && arming) {
                    if (attackWait<=0 && (mag[slot]>0 || infinite)) shoot(false);
                    arming=false;heat=0;attackBuffer=0;
                }
                if (pressed==2 && action=="") {secondary();attackBuffer=0;}
                if (mag[slot]<=0 && !left && !infinite) reload();
                return;
            }
            if (isGun && (item.alt=="warm" || item.alt=="brace" || item.alt=="cock")) {
                var priming:Boolean=left || right || braced;
                heat=Math.max(0,Math.min(1,heat+dt*(priming ? 1.9 : -2.6)));
            }
            if (action=="reload" && s.shell && pressed==1 && mag[slot]>0) {
                action="";attackWait=0;
            }
            if (action=="pull" && !ctl.held[grenadeMode] && age>=.22) {
                action="throw";age=0;duration=.43;contact=.108;confirmed=false;
            }
            if (action || attackWait>.000001 || !me.active) return;
            if (code && locks[code]>m.clock+.000001) return;
            if (beam) {
                if (left || pressed==1) {
                    beamWarm+=dt;
                    if (beamWarm>=.17 && cell>=1) {
                        cell--;attackWait=.25;flash=1;shotAge=0;
                        audio.play("pulse",.68);ray(true,-.055,0);ray(true,.055,0);
                    }
                } else {beamWarm=0;cell=Math.min(20,cell+dt);}
            } else if (knife || me.infected) {
                if (code=="C032" && (left || pressed==1) && pressed!=2) {
                    heat=Math.min(1,heat+dt/.6);
                    if (heat>=1 && battery>.1) {
                        if (m.clock-spin>.21) {audio.play("saw_drive",.36,0,.7);spin=m.clock;}
                        battery-=.125;attackWait=.125;heavy=false;contact=.04;
                        hitMelee();shotAge=0;
                    }
                } else {
                    if (heat>0) audio.play("saw_brake",.37);
                    heat=0;
                    if (pressed || right || left) swing(pressed ? pressed==2 : right);
                }
            } else if (slot==3 && pressed) {
                grenadeMode=pressed;action="pull";age=0;duration=.32;audio.play("prime",.64);
            } else if (isGun) {
                if (pressed==2 || wantsMount()) secondary();
                else if (pressed==1 || burst>0 || left && (!s.single || item.alt=="warm")) {
                    if (item.alt=="warm" && heat<.99) return;
                    if (mag[slot]>0 || freeAmmo>0) shoot(false);
                    else reload();
                }
            }
            if (pressed) attackBuffer=0;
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
            if (action=="draw" && !mechanism && age>=drawAt) {
                mechanism=true;audio.play(knife ? "steel_ring" : slot==1 ? "bolt_close" : "clink",knife ? .25 : .4);
            }
            if (cutting) {
                if (!swish && age>=wingAt) {
                    swish=true;
                    audio.play(me.infected ? "claw" : action=="alt" ? item.alt=="butt" ? "bash" : "lunge" :
                        heavy ? "steel_swish" : "swing",heavy ? .82 : .58);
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
                    mechanism=true;audio.play(s.shell ? "shell_seat" : "mag_seat",.73);
                }
                if (!swish && age>=rackAt) {swish=true;audio.play(s.shell?"pump":"bolt_close",.51);}
            } else if (action=="throw" && !confirmed && age>=contact) {
                confirmed=true;thrown=true;launch(false);
            }
            if (age+.000001<duration || action=="pull") return;
            var last:String=action;
            action="";age=0;
            if (last=="reload") {
                var n:int=Math.min(reserve[slot],maxima[slot]-mag[slot]);
                if (s.shell) n=Math.min(1,n);
                mag[slot]+=n;reserve[slot]-=n;
                if (s.shell && !ctl.held[1] && mag[slot]<maxima[slot] && reserve[slot]>0) reload(true);
            } else if (last=="throw") select(prev<3 ? prev : 0);
        }
        public function reload(nextShell:Boolean=false):void {
            if (!isGun || action || mag[slot]>=maxima[slot] || reserve[slot]<=0) return;
            aimed=scopeLevel>0;burst=0;arming=false;heat=0;
            action="reload";age=0;shotAge=rightAge=leftAge=10;
            duration=Math.max(.48,Number(s.reload));
            if (s.shell) duration=Math.max(.31,duration/maxima[slot])+(nextShell ? 0 : .185);
            duration*=haste>0 ? .72 : 1;
            attackWait=duration;
            firstShell=!nextShell;
            reloadAt=Math.min(.89,Math.max(.26,item.t[5]))*duration;
            rackAt=duration*.91;mechanism=swish=false;
            if (!nextShell) audio.play("unlatch",.68);
        }
        private function swing(strong:Boolean):void {
            fromReload=false;
            heavy=strong;landed=confirmed=swish=false;pause=0;age=0;
            aimed=false;shotAge=rightAge=leftAge=10;
            if (me.infected) {
                action="claw";duration=strong?.54:.32;contact=strong?.203:.078;side=-side;
            } else if (knife) {
                action=strong ? "power" : "slash";
                contact=strong ? Number(s.wind) : Math.max(.061,Math.min(.112,Number(s.period)*.234375));
                duration=strong ? Math.max(.52,contact*2.7) : Math.max(.245,Math.min(.66,s.period));
                side=1;
                if (s.style=="pair" && !strong) {side=meleeHand;meleeHand*=-1;}
                if (strong) audio.play("steel_mass",.44);
            } else {
                action="alt";contact=item.mount[0];duration=item.mount[1];side=1;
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
                    if (aux>0) {
                        aux--;
                        if (item.alt=="launcher") {launch(true);attackWait=.76;audio.play("cannon",.8);}
                        else shoot(true);
                    } else m.hint("下挂弹药已耗尽");
                    return;
                case "warm":case "cock":return;
                case "brace":
                    braced=!braced;audio.play("bolt_close",.81);m.hint(braced ? "架枪    稳定性提高" : "解除架枪");return;
                case "selector":case "arrowhead":
                    selector=!selector;audio.play("action",.64);
                    m.hint(item.alt=="selector" ? selector ? "三连发" : "常规射击" : selector ? "冰霜箭" : "普通箭");return;
                case "rush":if (me.cool<=0) {rush=2.5;me.cool=11;audio.play("surge",.56);}return;
                case "rage":rage=!rage;m.hint(rage ? "暴怒弹" : "常规射击");return;
            }
            if (s.sight!="hip" && s.sight!="dual") {
                aimed=!aimed;audio.play("action",.43);
            }
        }
        private function skill():void {
            if (me.cool>0 || me.hero) return;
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
            if (item.ability) {
                if (code!="A113" && charge<1) {m.hint("持续命中目标蓄能");return;}
                if (code=="A113") freeAmmo=8;
                else if (code=="A097") freeAmmo=4.5;
                else if (code=="A120") {
                    for each (var f:Fighter in m.units)
                        if (f.infected && f.active && Match.distance(me.body,f.body)<10 && m.canSee(me.body,f.body))
                            m.damage(me,f,1150,false,false,"能量风暴");
                    m.bursts.push({time:m.clock,x:me.body.x,y:me.body.chestY,z:me.body.z,type:"storm"});
                }
                charge=0;me.cool=18;m.hint(item.ability+"    已激活");audio.play("surge",.77);
            } else {
                me.hp=Math.min(me.maxHP,me.hp+45);haste=freeAmmo=5.5;me.cool=22;
                audio.play("heal",.67);m.hint("战斗强化    5.5 秒内射击不耗弹");
            }
        }
        private function shoot(secondaryShot:Boolean):void {
            if (arming && heat<.07) heat=.07;
            if (selector && item.alt=="selector" && !burst) burst=3;
            if (burst>0) burst--;
            if (mag[slot]<=1 && !infinite) burst=0;
            if (!secondaryShot && freeAmmo<=0) mag[slot]--;
            side=item.dual ? -side : 1;
            if (side==1) rightAge=0;else leftAge=0;
            shotAge=0;chain++;flash=1;
            bloom=Math.min(1,bloom+(braced?.044:.16));
            var pellets:int=secondaryShot?5:Math.max(1,int(s.pellets));
            for (var i:int=0;i<pellets;i++) ray(false,0,i,secondaryShot);
            if (code=="A117") focus=0;
            var high:Boolean=s.sight=="scope";
            var gain:Number=braced?.36:1;
            m.cam.fire(Number(s.kick)*gain,chain,side,high);
            var rest:Number=Math.max(.045,Number(s.period));
            if (secondaryShot) rest=.64;
            if (selector && item.alt=="selector") rest=burst>0?.069:.268;
            if (m.clock-lastShot>.28) attackWait=0;
            attackWait+=rest*(haste>0?.86:1);
            if (mounted) shotGate[code]=m.clock+attackWait;
            lastShot=m.clock;
            var soundKey:String=high ? "sniper" : item.family=="霰弹" || secondaryShot ? "buck" :
                item.family=="机枪" ? "belt" : slot==1 ? "pistol" : item.family=="冲锋" ? "smg" :
                item.family=="弩箭" ? "string" : item.form=="ak" ? "carbine" : "rifle";
            if (item.desc && item.desc.indexOf("消声")>=0) soundKey="suppressed";
            audio.play(soundKey,high?.84:.69,side<0?-.085:.032);
        }
/** Hit volumes are intersected on the original sightline. Recoil is
         * applied after testing the outgoing round, and never moves a victim. */
        private function ray(laser:Boolean,offset:Number,pellet:int,under:Boolean=false):void {
            var p:Motor=me.body;
            var x:Number=p.x+Math.cos(m.cam.yaw)*offset,z:Number=p.z-Math.sin(m.cam.yaw)*offset;
            var y:Number=p.eyeY;
            var spread:Number=laser?0:Number(s.jitter)*(.38+bloom*1.4+(p.grounded?0:.83))*(1-zoom*.84)*(braced?.35:1);
            var yaw:Number=m.cam.aimYaw+(m.rand()-m.rand())*spread;
            var pitch:Number=m.cam.aimPitch+(m.rand()-m.rand())*spread;
            var dx:Number=-Math.sin(yaw)*Math.cos(pitch),dy:Number=Math.sin(pitch),dz:Number=-Math.cos(yaw)*Math.cos(pitch);
            var end:Number=m.world.raycast(x,y,z,dx,dy,dz,126);
            var best:Number=end,victim:Fighter=null,head:Boolean=false,feet:Boolean=false;
            var candidates:Array=[];
            var through:Boolean=!laser && code=="A117" && zoom>.88;
            for each (var b:Fighter in m.units) {
                if (!b.active || b.infected==me.infected || b.protect>0) continue;
                var q:Motor=b.body;
                var rx:Number=q.x-x,rz:Number=q.z-z;
                var t:Number=(rx*dx+rz*dz)/Math.max(.001,dx*dx+dz*dz);
                if (t<0 || t>end+.15 || !through && t>best+.4) continue;
                var cy:Number=y+dy*t-q.y;
                if (cy<-.04 || cy>q.height+.19) continue;
                var gap:Number=(rx-t*dx)*(rx-t*dx)+(rz-t*dz)*(rz-t*dz);
                var r:Number=cy>q.height-.26?.248:cy<.68?.301:.392;
                r*=b.alpha?1.17:1.;
                if (gap>r*r) continue;
                var near:Number=t-Math.sqrt(Math.max(0,r*r-gap));
                if (near>=end) continue;
                if (through) candidates.push({t:near,b:b,head:cy>=q.height-.31,feet:cy<.65});
                if (near<best) {best=near;victim=b;head=cy>=q.height-.31;feet=cy<.65;}
            }
            if (victim) {
                if (laser) {
                    if (pellet==0 && victim==lastBeamVictim && lastBeamClock==m.clock) return;
                    lastBeamVictim=victim;lastBeamClock=m.clock;m.scratch(me,victim,true);
                } else if (through) {
                    candidates.sortOn("t",Array.NUMERIC);
                    for (var c:int=0;c<Math.min(4,candidates.length);c++) {
                        var info:Object=candidates[c];
                        ball(info.b,info.head,info.feet,under,1-.14*c);
                    }
                } else ball(victim,head,feet,under,1);
            }
            if (pellet==0 && best<120) m.bursts.push({x:x+dx*best,y:y+dy*best,z:z+dz*best,time:m.clock,
                type:laser ? "beam" : victim ? "hit" : "stone",side:side});
        }
        private var lastBeamVictim:Fighter,lastBeamClock:Number=-1;
        private function ball(victim:Fighter,head:Boolean,feet:Boolean,under:Boolean,energy:Number):void {
            var power:Number=Number(s.damage);
            if (item.impact && item.impact.base) {
                var area:int=head?1:feet?2:0;
                var zones:Object=item.impact;
                power=zones.base[area];
                var fraction:Number=code=="A117" ? focus : s.charge ? heat : 0;
                if (zones.full) power+=(zones.full[area]-power)*fraction;
                // The archive records a complete shell. Each ray carries
                // only its pellet's share of that total.
                power/=Math.max(1,int(s.pellets));
            }
            if (under) power=81*(head ? 2.8 : 1);
            if (code=="A097" && freeAmmo>0) power*=1.65;
            if (rage && charge>=1) {power*=3;charge=0;}
            if (m.damage(me,victim,power*energy,false,head,item.name)) {
                if (selector && item.alt=="arrowhead") {victim.slow=1.5;victim.slowFactor=.30;}
            }
        }
        private function hitMelee():void {
            var p:Motor=me.body;
            var yaw:Number=m.cam.aimYaw,pitch:Number=m.cam.aimPitch;
            var dx:Number=-Math.sin(yaw),dz:Number=-Math.cos(yaw);
            var range:Number=me.infected ? heavy?2.10:1.82 : knife ? Number(s.reach)*(heavy?1:.91) : item.reach;
            var cone:Number=me.infected ? .71 : knife ? (heavy?.59:.70) : item.alt=="butt"?.55:.85;
            var isBayonet:Boolean=mounted && item.alt=="bayonet";
            var targets:Array=[];
            for each (var b:Fighter in m.units) {
                if (!b.active || b.infected==me.infected || b.protect>0) continue;
                var q:Motor=b.body,rx:Number=q.x-p.x,rz:Number=q.z-p.z;
                var h:Number=Math.sqrt(rx*rx+rz*rz);
                var offset:Number=rx*dx+rz*dz;
                if (isBayonet ? h>=range || offset<=0 : h>range+.12 || offset<Math.max(-.1,h*cone-.29)) continue;
                var height:Number=p.eyeY+Math.tan(pitch)*Math.max(h,.16)-q.y;
                var band:Number=b.alpha ? 1.13 : 1;
                var critical:Boolean=isBayonet ? height>=1.24*band && height<=2.46*band : height>q.height-.46 && height<q.height+.36;
                if (isBayonet && Math.abs(rx*dz-rz*dx)>(critical?1.32:1.05)) continue;
                if (height<-.27 || height>Math.max(q.height+.48,isBayonet?2.46*band:0) || !m.canSee(p,q)) continue;
                targets.push({b:b,rank:isBayonet?h:h+(h-offset)*2,head:critical,
                    rear:rx*(-Math.sin(b.yaw))+rz*(-Math.cos(b.yaw))>h*.54});
            }
            targets.sortOn("rank",Array.NUMERIC);
            var total:int=knife && heavy && (me.hero || s.style=="wide" || s.style=="chop") ? 4 : 1;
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
                if (m.damage(me,b,amount,true,t.head,isBayonet && t.head ? "刺刀爆头" : knife ? item.name : item.action)) {
                    landed=true;
                    if (code=="C032" || s.effect=="slow") {b.slow=.6;b.slowFactor=.36;}
                    if (s.effect=="heal") me.hp=Math.min(me.maxHP,me.hp+130);
                }
            }
            var wall:Number=m.world.raycast(p.x,p.eyeY,p.z,dx*Math.cos(pitch),Math.sin(pitch),dz*Math.cos(pitch),range);
            if (landed) {
                var finish:Boolean=m.hitKill;
                if (me.infected) audio.play("bite",.71);
                else if (knife) {
                    audio.play(heavy ? "steel_thunk" : "bite",.84);
                    if (finish) audio.play(heavy?"hew_bite_finish":"finish",.78);
                    else audio.play(heavy?"hew_bite":"impact_pop",.54);
                } else {
                    var cue:String=item.alt=="butt" ? "bash" : "pierce";
                    audio.play(cue+(finish?"_finish":""),.81);
                }
                m.cam.strike(heavy,side,finish,knife);
            } else if (wall<range) {
                audio.play("clink",.54);
                m.bursts.push({x:p.x+dx*Math.cos(pitch)*wall,y:p.eyeY+Math.sin(pitch)*wall,
                    z:p.z+dz*Math.cos(pitch)*wall,time:m.clock,type:"stone",side:1});
            }
            if (m.autoTest) trace("CONTACT",code,action,contact,age,landed,m.hitKill,m.clock);
        }
        private function launch(mounted:Boolean):void {
            var p:Motor=me.body;
            var u:Number=m.cam.aimYaw,v:Number=m.cam.aimPitch+(mounted?.04:.14);
            var speed:Number=mounted?28:grenadeMode==1?17.48:8.85;
            var dx:Number=-Math.sin(u)*Math.cos(v),dy:Number=Math.sin(v),dz:Number=-Math.cos(u)*Math.cos(v);
            projectiles.push({x:p.x,y:p.eyeY-.12,z:p.z,vx:dx*speed+p.vx*.57,vy:dy*speed+(mounted?0:1.7),vz:dz*speed+p.vz*.57,
                power:mounted?510:s.damage,radius:mounted?9:s.radius,ttl:mounted?2.8:s.fuse,id:code,name:item.name,
                type:mounted?"blast":s.effect,mounted:mounted,twice:code=="D011"});
            audio.play("throw",.67);
        }
        public function flights(dt:Number):void {
            for (var i:int=projectiles.length-1;i>=0;i--) {
                var p:Object=projectiles[i];
                p.ttl-=dt;p.vy-=(p.mounted?7:16)*dt;
                var r:Number=Math.sqrt(p.vx*p.vx+p.vy*p.vy+p.vz*p.vz);
                var d:Number=m.world.raycast(p.x,p.y,p.z,p.vx,p.vy,p.vz,r*dt+.064);
                if (d<r*dt+.064) {
                    if (p.mounted) p.ttl=0;
                    else {
                        var ground:Number=m.world.ground(p.x,p.y+.17,p.z);
                        if (p.y-ground<.26 && p.vy<0) {p.vy*=-.42;p.y=ground+.09;p.vx*=.69;p.vz*=.69;}
                        else {p.vx*=-.55;p.vz*=-.55;p.vy*=.7;}
                        if (r>2.4) audio.play("clink",.3,0,.09);
                    }
                } else {p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;}
                if (p.mounted) for each (var u:Fighter in m.units) if (u.active && u.infected) {
                    var dx:Number=p.x-u.body.x,dz:Number=p.z-u.body.z;
                    if (dx*dx+dz*dz<.29 && Math.abs(p.y-u.body.chestY)<.91) p.ttl=0;
                }
                if (p.ttl<=0) {
                    explode(p);
                    if (p.twice) {p.twice=false;p.ttl=.42;p.vy=4;p.vx+=3;}
                    else projectiles.splice(i,1);
                }
            }
        }
        private function explode(p:Object):void {
            audio.play(p.type=="flash" ? "flash" : "blast",.76);
            m.bursts.push({x:p.x,y:p.y,z:p.z,time:m.clock,type:p.id=="D016"?"ice":p.type=="smoke"?"smoke":"blast"});
            for each (var u:Fighter in m.units) if (u.infected && u.active) {
                var q:Motor=u.body;
                var dx:Number=q.x-p.x,dy:Number=q.chestY-p.y,dz:Number=q.z-p.z;
                var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (d>p.radius || m.world.raycast(p.x,p.y,p.z,dx,dy,dz,d)<d-.2) continue;
                m.damage(me,u,p.power*(1-.79*d/p.radius),false,false,p.name);
                if (p.id=="D016" || p.type=="flash" || p.type=="daze") {
                    u.slow=2.58;u.slowFactor=.30;u.rest=Math.max(u.rest,1.55);
                }
            }
        }
    }
}

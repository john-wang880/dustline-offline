package dust {
    import flash.media.SoundChannel;

    /** Mechanics that only exist on particular blades. The saw uses seconds
     * of remaining motor time. Its contact clock is independent of rendering
     * and never restarts on a hit, miss or frame-rate change. */
    public final class BladeDrive {
        public static const WARD:Number=.165;
        public static const LINK:Number=.46;
        public var joined:Boolean=false,whirl:Number=0;
        public var parryUntil:Number=-1,counter:Boolean=false,deflectAt:Number=-1;
        public var active:Boolean=false,blocked:Boolean=false,spin:Number=0,nextTooth:Number=0;
        public var teeth:int=0;
        private var sound:SoundChannel,nextPlay:Number;
        private var saw:Object;
        public function BladeDrive() {}
        public static function canDeflect(id:String):Boolean {
            return id=="C025" || id=="C026" || id=="C028" || id=="C029";
        }
        public function reset(w:Arsenal,fresh:Boolean):void {
            cancel(w);
            if (fresh) {
                joined=false;whirl=0;teeth=0;
                var gear:Object=w.m.bank.items.C032;
                saw=gear ? gear.stats.saw : null;
                w.battery=saw ? saw.duration : 16;
            }
            deflectAt=-1;
        }
        public function cancel(w:Arsenal):void {
            parryUntil=-1;counter=false;
            brake(w,false);
        }
        public function prepare(w:Arsenal):void {
            counter=false;
            parryUntil=w.heavy && canDeflect(w.code) ? w.m.clock+WARD : -1;
        }
        public function parry(w:Arsenal,enemy:Fighter):Boolean {
            var m:Match=w.m;
            if (m.clock>=parryUntil-.000001 || w.action!="power" || w.confirmed || !canDeflect(w.code)) return false;
            parryUntil=-1;counter=true;deflectAt=m.clock;
            enemy.interrupt(.63);
            m.bodyFlash=.12;
            if (m.cfg.effects) {
                var p:Motor=enemy.body;
                m.bursts.push({type:"edge",time:m.clock,ward:true,tone:0x55eaff,
                    x:p.x,y:p.chestY+.24,z:p.z,side:1});
            }
            m.hint("一闪    ·    反击伤害 ×2.5",.84);
            w.audio.play("shield",.73);
            w.audio.play("steel_ring",.51,.09,.14);
            return true;
        }
        public function tick(w:Arsenal,dt:Number):void {
            if (!w.ctl.held[1]) blocked=false;
            if (active && (w.code!="C032" || !w.me.active || w.me.infected || w.m.console.flying)) brake(w,false);
            if (saw && !active && w.battery<saw.duration) {
                w.battery=Math.min(saw.duration,w.battery+saw.duration*dt/saw.recovery);
                if (w.battery+.000001>=saw.duration) w.battery=saw.duration;
            }
            if (!w.me.infected && !w.me.hero && w.me.active && w.kit[2]=="C035") gain(w,dt/24);
        }
        public function gain(w:Arsenal,value:Number):void {
            if (whirl>=1) return;
            whirl+=value;
            if (whirl>=1-.000001) {
                whirl=1;
                if (w.code=="C035") {
                    w.audio.play("clink",.44,.1);
                    w.m.hint("烈风已就绪    ·    右键释放",1.1);
                }
            }
        }
        public function link(w:Arsenal):void {
            if (w.action || w.attackWait>.000001 || w.locks.C035>w.m.clock+.000001) return;
            joined=!joined;
            w.action="link";w.age=0;w.duration=LINK;w.attackWait=LINK;
            w.attackBuffer=0;w.locks.C035=w.m.clock+LINK;
            w.audio.play("strap",.55);
            w.m.hint(joined?"组合长镰    ·    横扫":"拆分双镰    ·    速击",.85);
        }
        private function run(w:Arsenal,offset:Number):void {
            if (sound) sound.stop();
            sound=w.audio.play("saw_drive",.50,.05,0,offset);
            // Resume after the start-up sound on subsequent revolutions.
            nextPlay=spin+2.06-offset;
        }
        public function brake(w:Arsenal,release:Boolean):void {
            if (!active) return;
            if (sound) {sound.stop();sound=null;}
            if (w.audio.record) trace("BRAKE",w.audio.frame);
            if (release) w.audio.play("saw_brake",.26+.31*Math.min(1,spin/saw.warm));
            active=false;spin=0;nextTooth=0;w.heat=0;w.landed=false;
        }
        /** Returns true only on a physical tooth contact. A held left button
         * cannot restart an exhausted battery until a new press. */
        public function advance(w:Arsenal,dt:Number):Boolean {
            if (blocked || !saw) return false;
            if (!active) {
                if (!w.m.console.ammo && w.battery+.000001<saw.restart*saw.duration) {
                    blocked=true;
                    w.m.hint("电量不足    ·    恢复到 20% 后重新按左键",1.1);
                    return false;
                }
                active=true;spin=0;nextTooth=saw.warm;
                w.heavy=false;w.side=1;w.contact=0;w.landed=false;
                run(w,0);
            }
            var before:Number=spin;
            spin+=dt;w.heat=Math.min(1,spin/saw.warm);
            if (spin+.000001<saw.warm) return false;
            if (!w.m.console.ammo) {
                w.battery=Math.max(0,w.battery-Math.max(0,spin-Math.max(before,saw.warm)));
                if (w.battery<=.000001) {
                    w.battery=0;blocked=true;brake(w,true);
                    return false;
                }
            }
            if (spin+.000001>=nextPlay) run(w,.69);
            if (spin+.000001<nextTooth) return false;
            teeth++;nextTooth+=w.s.period;
            return true;
        }
    }
}

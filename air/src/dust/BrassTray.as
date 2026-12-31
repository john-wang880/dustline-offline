package dust {
    /** Short-lived spent cases. Their pool, scatter sequence and sound gate
     * are separate from damage, spread, drops and AI hearing. */
    public final class BrassTray {
        public static const SHORT:int=1,STANDARD:int=2,LONG:int=3,HULL:int=4,LIMIT:int=24;
        public var items:Vector.<SpentCase>=new Vector.<SpentCase>();
        private var free:Vector.<SpentCase>=new Vector.<SpentCase>();
        private var sweep:ShellSweep=new ShellSweep();
        private var sequence:int=0;
        public function BrassTray() {}

        public static function kind(r:Object):int {
            if (!r || !r.id || "AB".indexOf(r.id.charAt(0))<0 || r.family=="左轮" ||
                r.family=="弩箭" || r.family=="特种" || r.form=="caseless" ||
                r.form=="energy" || r.stats.effect=="cell") return 0;
            if (r.family=="霰弹") return HULL;
            if (r.family=="狙击") return LONG;
            if (r.id.charAt(0)=="B" || r.family=="冲锋") return SHORT;
            return STANDARD;
        }
        public static function delay(r:Object):Number {
            if (CycleClock.manual(r)) return CycleClock.port(r);
            return r.family=="霰弹"?.047:.024;
        }
        public function clear():void {
            while (items.length) free.push(items.pop());
            sequence=0;
        }
        public function fire(a:Arsenal):void {
            if (!a.m.cfg.effects || !a.isGun) return;
            var shell:int=kind(a.item);
            if (!shell) return;
            if (a.side<=0) load(a,-1,shell);
            if (a.side>=0) load(a,1,shell);
        }
        private function load(a:Arsenal,side:int,kind:int):void {
            if (items.length==LIMIT) free.push(items.shift());
            var e:SpentCase=free.length ? free.pop() : new SpentCase();
            e.code=a.code;e.side=side;e.kind=kind;
            e.index=++sequence;e.life=a.me.incarnation;
            e.age=-delay(a.item);e.bounces=0;
            items.push(e);
        }
        public function step(m:Match,dt:Number):void {
            if (!items.length) return;
            if (!m.cfg.effects) {clear();return;}
            for (var i:int=items.length-1;i>=0;i--) {
                var e:SpentCase=items[i];
                if (e.advance(m,dt,sweep)) continue;
                free.push(e);
                items[i]=items[items.length-1];items.pop();
            }
        }
    }
}

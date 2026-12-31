package dust {
    /**
     * A round's ledger. Only transitions that affect the roster, and their
     * causes, go in the timeline. A regular gun death is still on the team.
     * Rows hold values, never live Fighter or Motor references.
     */
    public final class RoundBook {
        public var lines:Array=[],rows:Array=[];
        public var round:int,opening:int=0,infections:int=0,returns:int=0,eliminations:int=0;
        public var humanWins:int,mutantWins:int,winner:int=0,power:int=100;
        public var open:Boolean=false,pending:int=0;
        public var time:Number=180;
        public function get mutants():int {return opening+infections-returns-eliminations;}
        public function RoundBook(m:Match) {
            round=m.roundNo;humanWins=m.humanWins;mutantWins=m.mutantWins;
            for each (var f:Fighter in m.units) {
                rows[f.id]={id:f.id,name:f.name,initial:0,kills:0,heads:0,cuts:0,lost:0,
                    converts:0,cures:0,source:"",cause:"",guard:0};
            }
        }
        public function snapshot(m:Match,finished:Boolean=false):void {
            if (winner) return;
            time=m.remaining;humanWins=m.humanWins;mutantWins=m.mutantWins;
            if (finished) winner=m.won ? 1 : -1;
            for each (var f:Fighter in m.units) {
                var r:Object=rows[f.id];
                r.side=f.out ? 4 : f.alpha ? 3 : f.infected ? 2 : f.hero ? 1 : 0;
                r.waiting=!f.active && !f.out;
                r.pending=f.injection>0;
                r.total=f.points;r.points=f.roundPoints;r.damage=f.roundDamage;
                r.frags=f.kills;r.down=f.down;r.infects=f.infects;
                r.totalDamage=f.damage;r.chain=f.chain;
            }
        }
        public function outbreak(m:Match):void {
            open=true;
            var mother:Fighter;
            for each (var f:Fighter in m.units) if (f.infected) {
                if (f.alpha) mother=f;
                rows[f.id].initial=f.alpha ? 3 : 2;opening++;
            }
            append(m,"start",mother ? mother.name : "","", "母体 1    普通 "+(opening-1),opening);
        }
        public function infect(m:Match,a:Fighter,b:Fighter,ray:Boolean,heavy:Boolean):void {
            if (!open) return;
            rows[a.id].converts++;rows[b.id].lost++;infections++;
            append(m,"infect",a.name,b.name,ray ? "双束射线" : heavy ? "重爪" : "轻爪",1);
        }
        public function earned(a:Fighter,b:Fighter,converted:Boolean):void {
            if (!open || a.dose<=0) return;
            var r:Object=rows[a.id];
            // A bot's dose is only secured by a successful conversion.
            // A player can earn a fresh dose by landing a damaging swipe.
            if (a.id!=0 && !converted) return;
            r.source=b.name;r.cause=converted ? "感染" : "有效爪击";
        }
        public function inject(m:Match,a:Fighter):void {
            if (!open) return;
            var r:Object=rows[a.id];
            pending++;
            append(m,"inject",a.name,r.source,r.cause+"得药",0);
        }
        public function recover(m:Match,a:Fighter):void {
            if (!open) return;
            var r:Object=rows[a.id];
            r.cures++;returns++;pending--;
            append(m,"return",a.name,"","解药生效",-1);
            r.source=r.cause="";
        }
        public function kill(m:Match,a:Fighter,b:Fighter,cut:Boolean,head:Boolean,weapon:String):void {
            if (!open) return;
            var r:Object=rows[a.id];r.kills++;rows[b.id].lost++;
            if (head) r.heads++;
            if (cut) {
                r.cuts++;
                if (b.out) eliminations++;
                append(m,b.out ? "out" : "saved",a.name,b.name,weapon+(head ? "  ·  爆头" : ""),b.out ? -1 : 0);
            }
        }
        private function append(m:Match,kind:String,actor:String,target:String,reason:String,delta:int):void {
            lines.push({kind:kind,actor:actor,target:target,reason:reason,delta:delta,
                seconds:m.remaining,power:m.strength,gain:m.strength-power,count:mutants});
            power=m.strength;
        }
        public function sorted(total:Boolean):Array {
            var order:Array=rows.concat();
            order.sort(function(a:Object,b:Object):Number {
                return (total ? b.total-a.total : 0) || b.points-a.points ||
                    (total ? b.totalDamage-a.totalDamage : b.damage-a.damage) || a.id-b.id;
            });
            return order;
        }
    }
}

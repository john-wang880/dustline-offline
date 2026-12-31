package dust {
    /** Tab is momentary in combat. Only the post-round countdown can be held. */
    public final class ScoreHistory {
        public static const PAGE:int=11;
        public var books:Array=[],current:RoundBook;
        public var panel:int=0,index:int=0;
        private var endLine:int=0;
        public function ScoreHistory() {}
        public function get selected():RoundBook {return books[index];}
        public function get end():int {return endLine ? endLine : selected.lines.length;}
        public function get first():int {return Math.max(0,end-PAGE);}
        public function begin(m:Match):void {
            current=new RoundBook(m);
            books.push(current);reset();
        }
        private function reset():void {
            index=books.length-1;panel=endLine=0;
        }
        public function input(m:Match):void {
            var c:Controls=m.controls;
            if (!c.held[9] && !(m.over>0 && m.over<=5)) {
                reset();return;
            }
            if (m.practice || m.parkour) return;
            var t:Vector.<Boolean>=c.taps;
            if (t[37] || t[39]) {
                panel=(panel+(t[37]?2:1))%3;
                endLine=0;
            }
            if (t[33] || t[34]) {
                index=Math.min(books.length-1,Math.max(0,index+(t[33]?-1:1)));
                endLine=0;
            }
            if (panel!=2) return;
            // Anchor older pages by absolute entry index. New events should
            // not move the row a player is reading while the match continues.
            if (t[38] && first>0) endLine=first;
            if (t[40] && endLine) {
                endLine+=PAGE;
                if (endLine>=selected.lines.length) endLine=0;
            }
            if (t[35]) endLine=0;
        }
    }
}

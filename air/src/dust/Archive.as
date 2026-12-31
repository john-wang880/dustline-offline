package dust {
    import flash.events.*;
    import flash.net.*;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Raw files live beside the local movie. Each kit slot is an independently
     * compressed block. Opening the menu never decompresses the entire armory. */
    public final class Archive {
        public var files:Object={};
        public var rigs:Object, banks:Array, ids:Array=[[],[],[],[]];
        private var catalog:Object;
        public var forms:Object={};
        public function visual(id:String):Object {return forms[id] || catalog[id];}
        public function attachForms(info:Object):void {
            forms={};
            if (!info) return;
            for (var look:String in info) {
                var addon:Object=info[look],stock:Object=catalog[addon.base];
                if (!stock || catalog[look]) throw new Error("Unknown base for "+look);
                var view:Object={};
                for (var k:String in stock) view[k]=stock[k];
                view.look=look;view.sections=addon.sections;view.block=addon.block;
                forms[look]=view;
            }
        }
        public function get items():Object {return catalog;}
        public function pieces(bag:Array):int {
            var count:int=0;
            for (var i:int=0;i<4;i++) {
                var id:String=bag[i];
                if (id && id.charAt(0)=="ABCD".charAt(i) && catalog[id] && catalog[id].gold) count++;
            }
            return count;
        }
        public function magazines(bags:Array):int {
            var most:int=0;
            for each (var bag:Array in bags) most=Math.max(most,pieces(bag));
            return most;
        }
        public function set items(ledger:Object):void {
            // Never edit kit.json or the shared replay fixture. Both players
            // and computer-controlled defenders read the same tuned copy.
            catalog={};
            for (var id:String in ledger) {
                var raw:Object=ledger[id];
                var alt:String=raw.alt;
                var mount:Boolean=(alt=="bayonet" || alt=="butt");
                var edge:Boolean=id.charAt(0)=="C" || id=="E004" || id=="E007";
                if (!edge && !mount && alt!="saber" && alt!="fang" && (!raw.gold && raw.family!="狙击" || "ABCD".indexOf(id.charAt(0))<0)) {
                    catalog[id]=raw;
                    continue;
                }
                var rec:Object={},stats:Object={},impact:Object={};
                var key:String;
                for (key in raw) rec[key]=raw[key];
                for (key in raw.stats) stats[key]=raw.stats[key];
                if (mount) {
                    if (alt=="bayonet") rec.reach=4.20;
                    if (id=="B006") rec.mount=[.24,.66];
                    else if (id=="A097") rec.mount=[.42,.96];
                    else if (id=="A100") rec.mount=[.43,.87];
                    else if (id=="A077") rec.mount=[.54,1.04];
                    else if (id!="A064" && id!="A113")
                        rec.mount=alt=="butt" ? [.53,1] : [.30,.80];
                }
                if (!raw.impact || !raw.impact.base) {catalog[id]=rec;continue;}
                var sniper:Number=raw.family=="狙击" ? (stats.period<.7 ? 1.8 : 2.3) : 1;
                for (key in raw.impact) {
                    var zones:Array=[];
                    for each (var value:Number in raw.impact[key])
                        zones.push(Math.round(value*sniper)*(raw.gold ? 2 : 1));
                    if (zones.length>1 && (edge || key=="heavy" && (mount || alt=="fang" || alt=="saber"))) zones[1]=Math.round(zones[1]*1.50);
                    impact[key]=zones;
                }
                stats.damage=impact.base[0]/Math.max(1,int(stats.pellets));
                if (id.charAt(0)=="C") stats.strong=impact.heavy[0];
                rec.impact=impact;rec.stats=stats;catalog[id]=rec;
            }
        }
        public var report:Function;
        private var queue:Array, ready:Function, first:Boolean=true;
        private var reader:URLLoader=new URLLoader(), reading:String;

        public function Archive() {
            reader.dataFormat=URLLoaderDataFormat.BINARY;
            reader.addEventListener(Event.COMPLETE,complete);
            reader.addEventListener(IOErrorEvent.IO_ERROR,failed);
            reader.addEventListener(SecurityErrorEvent.SECURITY_ERROR,failed);
        }
        public function load(names:Array,done:Function):void {
            queue=names.concat();ready=done;next();
        }
        private function next():void {
            if (!queue.length) {ready();return;}
            reading=String(queue.shift());
            if (report!=null) report(reading,queue.length);
            reader.load(new URLRequest("data/"+reading));
        }
        private function failed(e:Event):void {
            trace("DATA ERROR",reading,e);
            if (report!=null) report(reading,-1);
        }
        private function complete(e:Event):void {
            var b:ByteArray=reader.data as ByteArray;
            b.endian=Endian.LITTLE_ENDIAN;
            files[reading]=b;
            if (reading=="kit.json") {
                var meta:Object=JSON.parse(b.readUTFBytes(b.length));
                items=meta.weapons;rigs=meta.rigs;banks=meta.banks;
                attachForms(meta.forms);
                poses=meta.poses as Array;pages=[];indices=[];
                var sorted:Array=[];
                for (var key:String in items) sorted.push(key);
                for each (key in sorted.sort()) {
                    var k:int="ABCD".indexOf(key.charAt(0));
                    if (k>=0) ids[k].push(key);
                }
                queue=queue.concat(banks);
                delete files[reading];
            }
            next();
        }
        public function unpack(file:String):ByteArray {
            var b:ByteArray=files[file];
            b.position=0;b.uncompress();b.position=0;b.endian=Endian.LITTLE_ENDIAN;
            delete files[file];return b;
        }
        // The compact format stores each exact skin palette only once.
        // Unpack only the requested take. Eight pages retain at most 1.8 MiB.
        private var poses:Array;
        private var pages:Array=[],indices:Array=[];
        public function motion(record:Object):ByteArray {
            var src:ByteArray=take(record.block);
            if (!poses || !poses.length) return src;
            var out:ByteArray=new ByteArray();
            out.endian=Endian.LITTLE_ENDIAN;
            var parts:int=record.sections.length*48,base:int=0;
            for (var i:int=0;i<record.frames;i++) {
                src.readBytes(out,base,80);
                var code:int=src.readUnsignedShort();
                var page:int=code>>7,slot:int=page&7;
                if (indices[slot]!==page) {
                    if (page>=poses.length) throw new Error("Missing palette "+record.id);
                    pages[slot]=take(poses[page]);
                    indices[slot]=page;
                }
                var data:ByteArray=pages[slot];
                data.position=(code&127)*1824;
                data.readBytes(out,base+80,1824);
                if (parts) src.readBytes(out,base+1904,parts);
                base+=1904+parts;
            }
            src.readBytes(out,base);
            out.position=0;
            return out;
        }
        public function take(block:Array):ByteArray {
            var b:ByteArray=files[banks[block[0]]];
            var d:ByteArray=new ByteArray();
            b.position=block[1];b.readBytes(d,0,block[2]);
            d.uncompress();d.position=0;d.endian=Endian.LITTLE_ENDIAN;
            return d;
        }
    }
}

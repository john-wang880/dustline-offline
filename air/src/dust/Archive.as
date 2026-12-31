package dust {
    import flash.events.*;
    import flash.net.*;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Raw files live beside the local movie. Each kit slot is an independently
     * compressed block. Opening the menu never decompresses the entire armory. */
    public final class Archive {
        public var files:Object={};
        public var items:Object, rigs:Object, banks:Array, ids:Array=[[],[],[],[]];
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
        public function take(block:Array):ByteArray {
            var b:ByteArray=files[banks[block[0]]];
            var d:ByteArray=new ByteArray();
            b.position=block[1];b.readBytes(d,0,block[2]);
            d.uncompress();d.position=0;d.endian=Endian.LITTLE_ENDIAN;
            return d;
        }
    }
}

package dust {
    import flash.display3D.*;
    import flash.utils.ByteArray;
    import flash.utils.Endian;

    /** Rigid parts are shared across every holder. Upload only the weapons
     * that actually appear, then submit them in a single shader pass. */
    internal final class CarryRack {
        private var c:Context3D,prog:Program3D;
        private var table:Object={};
        private var pool:ByteArray=new ByteArray();
        private var holders:Array=[],config:Array=[],levels:Array=[];
        private var size:int=0;
        public function CarryRack(context:Context3D,bytes:ByteArray) {
            c=context;
            if (bytes.readUTFBytes(4)!="RACK") throw new Error("Missing carried equipment");
            var count:int=bytes.readUnsignedInt();
            if (count<240 || count>512) throw new Error("Invalid equipment count");
            pool.endian=Endian.LITTLE_ENDIAN;
            for (var q:int=0;q<count;q++) {
                var name:String=bytes.readUTFBytes(4);
                var hand:int=bytes.readUnsignedInt();
                if (hand==1) name+="L";
                var n:int=bytes.readUnsignedInt();
                var near:int=bytes.readUnsignedInt(),far:int=bytes.readUnsignedInt();
                var block:int=n*24+2*(near+far);
                if (table[name] || hand<0 || hand>1 || n<=0 || n>65535 ||
                    near<3 || far<3 || near%3 || far%3 || near>196605 || far>near ||
                    block+36>bytes.bytesAvailable) throw new Error("Invalid weapon "+name);
                table[name]={offset:pool.length,n:n,near:near,far:far,
                    x:bytes.readFloat(),y:bytes.readFloat(),z:bytes.readFloat(),
                    hx:bytes.readFloat(),hy:bytes.readFloat(),hz:bytes.readFloat(),
                    ex:bytes.readFloat(),ey:bytes.readFloat(),ez:bytes.readFloat()};
                bytes.readBytes(pool,pool.length,block);
            }
            prog=GPU.program(c,ActorsShader.mounted(),"mov oc, v0");
        }
        private function upload(g:Object):void {
            pool.position=g.offset;
            var v:VertexBuffer3D=c.createVertexBuffer(g.n,6);
            v.uploadFromByteArray(pool,pool.position,0,g.n);
            pool.position+=24*g.n;
            var len:int=g.near+g.far;
            var ii:Vector.<uint>=new Vector.<uint>(len,true);
            for (var k:int=0;k<len;k++) {
                var index:int=pool.readUnsignedShort();
                if (index>=g.n) throw new Error("Carried weapon vertex missing");
                ii[k]=index;
            }
            var ib:IndexBuffer3D=c.createIndexBuffer(len);
            ib.uploadFromVector(ii,0,len);
            g.v=v;g.ib=ib;
        }
        public function paired(code:String):Boolean {return table[code+"L"]!=null;}
        public function take(mesh:ActorsMesh,pose:ActorsPose,code:String,vc:Vector.<Number>,
                             lod:int,left:Boolean,edge:EdgePath=null,item:Object=null,time:Number=0):void {
            var g:Object=table[code+(left?"L":"")];
            if (!g) return;
            if (!g.v) upload(g);
            var storage:Vector.<Number>=config[size];
            if (!storage) config[size]=storage=new Vector.<Number>(68,true);
            for (var i:int=0;i<48;i++) storage[i]=vc[i];
            Wrist.setFrame(storage,mesh.mounts,left,pose.a,pose.b,pose.layer);
            storage[64]=g.x;storage[65]=g.y;storage[66]=g.z;
            storage[67]=storage[63]*.032;
            if (edge) edge.sample(time,item,g,storage);
            holders[size]=g;levels[size]=lod;size++;
        }
        public function draw():int {
            if (!size) return 0;
            var tris:int=0;
            for (var q:int=4;q<8;q++) c.setVertexBufferAt(q,null);
            c.setProgram(prog);
            for (var i:int=0;i<size;i++) {
                var g:Object=holders[i];
                var far:Boolean=levels[i]==2;
                var n:int=(far?g.far:g.near)/3;
                c.setProgramConstantsFromVector("vertex",4,config[i],17);
                c.setVertexBufferAt(0,g.v,4,"bytes4");
                c.setVertexBufferAt(1,g.v,3,"bytes4");
                c.setVertexBufferAt(2,g.v,0,"float3");
                c.setVertexBufferAt(3,g.v,5,"bytes4");
                c.drawTriangles(g.ib,far ? g.near : 0,n);
                tris+=n;
            }
            size=0;
            return tris;
        }
        public function dispose():void {
            for each (var g:Object in table) if (g.v) {
                g.v.dispose();g.ib.dispose();
            }
            prog.dispose();pool.clear();
        }
    }
}

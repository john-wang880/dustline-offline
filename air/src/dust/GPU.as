package dust {
    import com.adobe.utils.AGALMiniAssembler;
    import flash.display3D.Context3D;
    import flash.display3D.Program3D;
    import flash.utils.ByteArray;

    public final class GPU {
        public static function program(context:Context3D, vertex:String, fragment:String):Program3D {
            var asm:AGALMiniAssembler = new AGALMiniAssembler();
            var v:ByteArray = asm.assemble("vertex",vertex,1);
            if (asm.error) throw new Error("Vertex AGAL: "+asm.error);
            var f:ByteArray = asm.assemble("fragment",fragment,1);
            if (asm.error) throw new Error("Fragment AGAL: "+asm.error);
            var p:Program3D = context.createProgram();
            p.upload(v,f);
            return p;
        }
    }
}

package mx.core {
    import flash.display.Bitmap;
    import flash.display.BitmapData;
    /** Minimal native Flash asset bridge. No Flex components or runtime. */
    public class BitmapAsset extends Bitmap {
        public function BitmapAsset(data:BitmapData=null, snapping:String="auto", smooth:Boolean=false) {
            super(data,snapping,smooth);
        }
    }
}

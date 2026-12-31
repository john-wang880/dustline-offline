package dust {
    import flash.media.Sound;
    import flash.media.SoundTransform;
    import flash.media.SoundChannel;
    import flash.media.SoundMixer;

    /** Close foley and the announcer have independent voice budgets. */
    public final class AudioBus {
        private var instances:Object={},last:Object={},cfg:Settings;
        private var announcer:SoundChannel;
        public var timer:Number=0,record:Boolean=false;
        public var frame:int=0,quiet:Boolean=false;
        private var callAt:Number=0,callName:String="";
        public function AudioBus(options:Settings) {cfg=options;}
        public function clear():void {
            SoundMixer.stopAll();callName="";last={};announcer=null;
        }
        public function step(dt:Number):void {
            timer+=dt;
            if (callName && timer>=callAt) {
                if (announcer) announcer.stop();
                announcer=play(callName,.93);
                callName="";
            }
        }
        public function call(combo:int,cut:Boolean,head:Boolean,zombie:Boolean):void {
            if (!cfg.voice) return;
            var name:String=combo>=2 ? ["","","2","3","4","5","6","seven","eight","nine","ten","godlike"][Math.min(11,combo)] :
                cut ? "blade" : head ? "head" : zombie ? "infect" : "";
            if (name) {callName="call_"+name;callAt=timer+(cut ? .205 : .082);}
        }
        public function play(key:String,gain:Number=1,pan:Number=0,interval:Number=0):SoundChannel {
            if (!key || gain<=.005 || quiet || cfg.vol==0) return null;
            if (interval>0 && last[key]!=null && timer-last[key]<interval) return null;
            last[key]=timer;
            var sound:Sound=instances[key] as Sound;
            if (!sound) {
                var make:Class=Cues.bank[key] as Class;
                if (!make) {trace("Unknown cue",key);return null;}
                instances[key]=sound=new make();
            }
            if (record) trace("CUE",frame,key,gain*cfg.vol,pan);
            return sound.play(0,0,new SoundTransform(gain*cfg.vol,pan));
        }
    }
}

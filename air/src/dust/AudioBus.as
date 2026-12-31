package dust {
    import flash.media.Sound;
    import flash.media.SoundTransform;
    import flash.media.SoundChannel;
    import flash.media.SoundMixer;

    /** Close foley and the announcer have independent voice budgets. */
    public final class AudioBus {
        private var instances:Object={},last:Object={},loudness:Object={},cfg:Settings;
        private var announcer:SoundChannel;
        public var timer:Number=0,record:Boolean=false;
        public var frame:int=0,quiet:Boolean=false;
        private var callAt:Number=0,callName:String="";
        private var resultAt:Number=0,resultName:String="",voiceEnd:Number=0;
        public function AudioBus(options:Settings) {cfg=options;}
        public function clear():void {
            SoundMixer.stopAll();last={};loudness={};clearVoice();
        }
        public function clearVoice():void {
            if (announcer) announcer.stop();
            announcer=null;callName=resultName="";voiceEnd=0;
        }
        public function outcome(human:Boolean):void {
            if (!cfg.voice || quiet) return;
            resultName=human?"call_humans":"call_mutants";resultAt=timer+.4;
            // Collapse the middle line if three calls would outlast the break.
            if (callName && voiceEnd>timer &&
                voiceEnd-timer+duration(callName)+duration(resultName)+.26>5) callName="";
        }
        private function duration(key:String):Number {
            var snd:Sound=sample(key);
            return snd ? snd.length*.001 : 0;
        }
        private function say(key:String):void {
            if (announcer) announcer.stop();
            announcer=play(key,.93);
            voiceEnd=timer+(announcer ? duration(key)+.13 : 0);
        }
        public function step(dt:Number):void {
            timer+=dt;
            if (!cfg.voice) {
                if (callName || resultName || announcer) clearVoice();
                return;
            }
            if (timer<voiceEnd) return;
            if (callName) {
                if (timer>=callAt) {say(callName);callName="";}
            } else if (resultName && timer>=resultAt) {
                say(resultName);resultName="";
            }
        }
        public function call(combo:int,cut:Boolean,head:Boolean,zombie:Boolean):void {
            if (!cfg.voice) return;
            var name:String=combo>=2 ? ["","","2","3","4","5","6","seven","eight","nine","ten","godlike"][Math.min(11,combo)] :
                cut ? "blade" : head ? "head" : zombie ? "infect" : "";
            if (name) {callName="call_"+name;callAt=timer+(cut ? .205 : .082);}
        }
        private function sample(key:String):Sound {
            var sound:Sound=instances[key] as Sound;
            if (!sound) {
                var make:Class=Cues.bank[key] as Class;
                if (!make) {trace("Unknown cue",key);return null;}
                instances[key]=sound=new make();
            }
            return sound;
        }
        public function play(key:String,gain:Number=1,pan:Number=0,interval:Number=0,offset:Number=0,
                             group:String=""):SoundChannel {
            if (!key || gain<=.005 || quiet || cfg.vol==0) return null;
            var gate:String=group || key;
            // A far shot earlier on this tick must not mute a close shot.
            // Protected channels (local weapon, announcer) stay separate.
            if (interval>0 && last[gate]!=null && timer-last[gate]<interval &&
                (!group || gain<=1.68*loudness[gate])) return null;
            last[gate]=timer;loudness[gate]=gain;
            var sound:Sound=sample(key);
            if (!sound) return null;
            if (record) {
                if (offset>0) trace("CUE",frame,key,gain*cfg.vol,pan,offset);
                else trace("CUE",frame,key,gain*cfg.vol,pan);
            }
            return sound.play(offset*1000,0,new SoundTransform(gain*cfg.vol,pan));
        }
    }
}

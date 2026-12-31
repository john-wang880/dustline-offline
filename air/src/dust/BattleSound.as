package dust {
    /** Listener-space combat, reload and footstep cues. Close weapons share
     * the normal first-person samples at a smaller gain. Each side of the
     * distant group has its own voice gate, separate from the watched gun. */
    public final class BattleSound {
        private var m:Match;
        public var cue:String="",group:String="";
        public var volume:Number=0,pan:Number=0,spacing:Number=0;
        public function BattleSound(game:Match) {m=game;}

        public static function report(item:Object,pistol:Boolean=false):String {
            var s:Object=item.stats;
            var high:Boolean=s.sight=="scope";
            var soundKey:String=s.effect=="stone" ? "elastic" : s.effect=="snow" ? "pump" :
                s.effect=="arrow" ? "string" : high ? "sniper" : item.family=="霰弹" ? "buck" :
                item.family=="机枪" ? "belt" : pistol ? "pistol" : item.family=="冲锋" ? "smg" :
                item.family=="弩箭" ? "string" : item.form=="ak" ? "carbine" : "rifle";
            if (item.desc && item.desc.indexOf("消声")>=0) soundKey="suppressed";
            return soundKey;
        }
        public function mix(u:Fighter,key:String,gain:Number,interval:Number=0):Boolean {
            var fly:Boolean=m.console.flying,watch:Boolean=m.spectator.valid;
            var current:Boolean=!fly && m.watched==u;
            var x:Number=fly?m.console.x:watch?m.spectator.x:m.watched.body.x;
            var y:Number=fly?m.console.y:watch?m.spectator.y:m.watched.body.eyeY;
            var z:Number=fly?m.console.z:watch?m.spectator.z:m.watched.body.z;
            var yaw:Number=fly?m.console.yaw:watch?m.spectator.az:m.watched==m.me?m.cam.yaw:m.watched.yaw;
            var dx:Number=u.body.x-x,dy:Number=u.body.chestY-y,dz:Number=u.body.z-z;
            var d:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
            cue=group="";volume=pan=spacing=0;
            if (d>39 || !key || gain<=0) return false;
            var shot:Boolean=key=="distant";
            var step:Boolean=key=="step" || key=="rung" || key=="plate" || key=="plank" || key=="jump";
            if (step && (u.vanish>0 || d>12.5 && !current)) return false;
            pan=(dx*Math.cos(yaw)-dz*Math.sin(yaw))/Math.max(1,d)*(current?.28:.85);
            var channel:String=pan<0?"L":"R";
            cue=key;spacing=interval;
            group=current?"focus/"+key:"world/"+key;
            var rolloff:Number=.021;
            if (shot) {
                var gun:Object=m.bank.items[u.botCode];
                if (gun && (current || d<11.25)) {
                    cue=report(gun,u.botCode.charAt(0)=="B");
                    group=current?"focus/gun":"near/"+channel;
                    gain=current?.54:cue=="sniper"?.45:.325;
                    spacing=current?0:.063;
                    rolloff=.017;
                } else {
                    group="far/"+channel;
                    gain=.29;spacing=.091;rolloff=.0084;
                    if (gun && gun.desc && gun.desc.indexOf("消声")>=0) gain*=.36;
                }
            } else if (step) {
                group=current?"focus/step":"walk/"+channel;
                spacing=current?.083:.164;rolloff=.043;
                if (!current && u.infected==m.watched.infected) gain*=.69;
            }
            if (!current && d>1.4 && m.world.raycast(x,y,z,dx,dy,dz,d)<d-.32) gain*=.38;
            volume=gain/(1+rolloff*(current?Math.min(1,d*d):d*d));
            return volume>.005;
        }
        public function send(u:Fighter,key:String,gain:Number,interval:Number=0):void {
            if (mix(u,key,gain,interval)) m.audio.play(cue,volume,pan,spacing,0,group);
        }
        public function motion(u:Fighter,dt:Number,before:Number):void {
            var p:Motor=u.body;
            if (!u.active || u.vanish>0 || u.injection>0) {u.footsteps=0;return;}
            var watch:Boolean=m.watched==u && !m.console.flying;
            if (p.launched) send(u,"jump",watch?.39:.22,.13);
            if (p.landed && p.landSpeed>2.1) {
                send(u,p.footfall,watch?.47:.31,.11);
                u.footsteps=0;
            } else if ((p.grounded || p.climbing) && p.tuckRatio<.42) {
                u.footsteps+=Math.sqrt(p.vx*p.vx+p.vz*p.vz+p.vy*p.vy)*dt;
                var step:Number=u.infected?u.alpha?1.97:1.69:1.93;
                if (u.footsteps>=step) {
                    u.footsteps-=step;
                    send(u,p.footfall,watch?.3:u.infected?.245:.178,.16);
                }
            }
            if (u.infected || u.hero || u.melee || u.reload==before) return;
            if (before<=0 && u.reload>0) {send(u,"unlatch",watch?.52:.24,.17);return;}
            var gun:Object=m.bank.items[u.botCode];
            if (!gun) return;
            var span:Number=Math.max(.85,Number(gun.stats.reload));
            var at:Number=(1-Math.min(.89,Math.max(.26,gun.t[5])))*span;
            if (before>at && u.reload<=at)
                send(u,gun.stats.shell?"shell_seat":gun.stats.feed=="singleCycle"?"round_seat":"mag_seat",watch?.6:.29,.15);
            if (before>span*.09 && u.reload<=span*.09)
                send(u,gun.stats.shell?"pump":"bolt_close",watch?.43:.24,.12);
        }
    }
}

package dust {
    /** Extra information for jump practice. Never changes a motor, camera,
     * shot or nav path. Sampled positions are stored locally in centimetres. */
    public final class JumpGuide {
        public static const HZ:Number=15;
        private static const SAMPLE:Number=1/HZ;
        private static const LIMIT:int=300;
        private static const CLEAR:Number=Motor.JUMP*Motor.JUMP/(2*Motor.GRAVITY);
        public var mode:int=1;
        public var current:int=0,finished:Boolean=false;
        public var oldTime:Number=0,best:Number=0,split:Number=0,delta:Number=0;
        public var oldSplit:Array=[],splits:Array=[];
        public var previous:Vector.<Number>=new Vector.<Number>();
        public var points:Vector.<Number>=new Vector.<Number>();
        public var ledges:Vector.<Number>=new Vector.<Number>();
        public var notice:String="",hold:Number=0;
        public var timed:Boolean=true,improved:Boolean=false;
        public var approach:Number=0,offset:Number=0,height:Number=0;
        public var lift:Number=0,reach:Number=0;
        private var cfg:Settings,route:Object,token:String;
        private var platforms:Vector.<Solid>=new Vector.<Solid>();
        private var sampleTime:Number=0,tuck:Number=0,origin:Number=0;
        private var airborne:Boolean=false;

        public function JumpGuide() {}
        public function reset(map:Levels,world:CollisionWorld,settings:Settings,id:int):void {
            cfg=settings;route=map.drills[id];token=map.id+"_"+id;
            mode=cfg.guide;
            // Prefer the supplied safe landing, falling back to the centre
            // of the worn stripe on older, irregular training courses.
            current=0;finished=false;timed=true;improved=false;airborne=false;
            notice="";hold=split=delta=lift=tuck=origin=sampleTime=reach=0;
            oldTime=best=0;points.length=previous.length=ledges.length=platforms.length=0;
            splits=[];oldSplit=[];
            for (var i:int=0;i<route.heights.length;i++) {
                var x:Number=route.start[0],y:Number=route.heights[i];
                var z:Number=(route.landings || route.centers)[i];
                var found:Solid=null;
                for each (var s:Solid in world.near(x,z)) {
                    if (s.ramp || Math.abs(s.top-y)>.05 || !s.overlaps(x,z,.16)) continue;
                    if (!found || s.back>found.back) found=s;
                }
                platforms.push(found);
                ledges.push(x,y,found?Math.min(found.back-.38,Math.max(z,found.back-.86)):z);
            }
            restore();
        }

        private function restore():void {
            var a:Array=cfg.times[token] as Array;
            if (!a || a.length!=3 || !(a[1] is Array) || !(a[2] is String) ||
                !isFinite(a[0]) || a[0]<=0 || a[1].length!=route.heights.length) return;
            var last:Number=0;
            for each (var t:Number in a[1]) {
                if (!isFinite(t) || t<=last || t>a[0]) return;
                last=t;
            }
            if (Math.abs(a[0]-last)>.0001) return;
            oldTime=best=Number(a[0]);
            oldSplit=a[1].concat();
            var raw:String=a[2];
            if (!raw.length || raw.length>LIMIT*9 || raw.length%9 || /[^a-z0-9]/.test(raw)) return;
            for (var i:int=0;i<raw.length;i+=3) {
                var n:Number=(parseInt(raw.substr(i,3),36)-10000)*.01;
                if (Math.abs(n)>99) {previous.length=0;return;}
                previous.push(n);
            }
        }
        private function packed():String {
            if (points.length>=LIMIT*3) return "";
            var raw:String="";
            for each (var n:Number in points) {
                if (!isFinite(n) || Math.abs(n)>99) return "";
                raw+=("00"+(10000+Math.round(n*100)).toString(36)).substr(-3);
            }
            return raw;
        }
        public function cycle():void {
            mode=(mode+1)%3;
            cfg.guide=mode;
            cfg.save();
        }
        public function get high():Boolean { return height>CLEAR+.002; }
        public function get tucked():Boolean { return tuck>.56; }
        public function get targetX():Number { return ledges[current*3]; }
        public function get targetY():Number { return ledges[current*3+1]; }
        public function get targetZ():Number { return ledges[current*3+2]; }
        public function frame(p:Motor,dt:Number,time:Number,success:Boolean):void {
            hold=Math.max(0,hold-dt);
            if (finished) return;
            var s:Solid=platforms[current];
            offset=p.x-targetX;
            var front:Number=s?s.back:targetZ+.74;
            approach=p.z-front;
            if (!airborne || p.launched && !p.landed) height=targetY-(p.launched?p.takeoffY:p.y);
            if (p.launched && !p.landed) begin(p);
            if (time>0 && time>=sampleTime && points.length<LIMIT*3) {
                points.push(p.x,p.y,p.z);
                sampleTime+=SAMPLE;
            }
            if (airborne) {
                lift=Math.max(lift,p.y-p.takeoffY);
                tuck=Math.max(tuck,p.tuckRatio);
                reach=Math.max(0,origin-p.z);
            }
            if (success) {
                split=time;
                delta=oldSplit.length?time-Number(oldSplit[current]):0;
                splits.push(split);
                current++;
                notice="";hold=0;airborne=false;
                if (current>=route.heights.length) {
                    finished=true;
                    if (timed && time>0 && (best<=0 || time<best)) {
                        improved=true;best=time;
                        cfg.times[token]=[time,splits.concat(),packed()];
                        cfg.save();
                    }
                    return;
                }
                height=targetY-(p.landed?p.landY:p.y);
            } else if (p.landed && airborne) {
                hold=1.37;
                if (s && (p.landX<s.left-.14 || p.landX>s.right+.14))
                    notice=p.landX<targetX?"偏左，往右对正箱面":"偏右，往左对正箱面";
                else if (high && lift<height-.012 && !tucked)
                    notice="高度不够，起跳后再点空格收腿";
                else if (s && p.landZ<s.front-.12) notice="越过落点，落地前松开前进";
                else if (p.landZ>front+p.radius+.27 && origin-front>2.35)
                    notice="起跳偏早，再靠近箱沿";
                else if (p.landY<targetY-.1 && lift<height-.016)
                    notice=high?"收腿再早一点，按到落稳":"没跳够高，先回上一层";
                else if (p.landY<targetY-.1) notice="保持前进，瞄准箱沿中间";
                else notice="偏离路线，按 R 重试";
                airborne=false;
            }
            // A held jump can land and re-launch in the same 60 Hz frame.
            if (p.launched && p.landed) begin(p);
        }
        private function begin(p:Motor):void {
            origin=p.z;
            tuck=lift=reach=0;
            height=targetY-p.takeoffY;
            airborne=true;
        }
        public function hint(p:Motor):String {
            if (finished) return "";
            if (hold>0 && notice.length) return notice;
            if (airborne) {
                if (high) return tucked?"已收腿    保持前进":"再点空格或按 Ctrl 收腿";
                return "空中微调    落稳再转向";
            }
            if (Math.abs(offset)>1.26) return offset<0?"向右对齐落点":"向左对齐落点";
            if (approach>2.3) return "向前助跑    靠近箱沿起跳";
            if (approach<-.48) return "寻找下一处标记    R 重试";
            return high?"空格起跳    再点空格收腿":"空格起跳    按住可连跳";
        }
    }
}

package dust {
    import flash.geom.Matrix3D;
    import flash.geom.Vector3D;

    /** Two-link IK for stocks and melee swings. The weapon and fingers
     * remain locked to their original tracks while the elbows bend under
     * the sights. All operations here use the disposable GPU palette. */
    public final class ArmReach {
        // Rest coordinates of joints 8–10 across the 39 hand rigs. Joints
        // 28–30 are mirrored across the X axis. Values are in metres.
        private static const REST:Array=[
            [.2,1.46,0,.28,1.1462,-.0115,.3232,.8859,.0325],
            [.222,1.48,0,.315,1.1584,-.0115,.3652,.8926,.0325],
            [.181,1.435,0,.2555,1.1281,-.0115,.2957,.873,.0325],
            [.2295,1.52,0,.3385,1.196,-.0115,.3974,.9259,.0325]];
        private static const INDEX:Array=[-1,0,1,0,1,0,0,2,2,2,2,1,0,2,2,0,1,2,2,2,2,2,2,2,2,0,1,2,2,0,2,0,0,1,3,1,2,3,3,0];
        private static const inverse:Matrix3D=new Matrix3D();
        private static const turn:Matrix3D=new Matrix3D();
        private static const raw:Vector.<Number>=new Vector.<Number>(16,true);

        private static function joint(v:Vector.<Number>,k:int,bind:Array,n:int,side:int):Vector3D {
            var x:Number=-side*bind[n],y:Number=bind[n+1],z:Number=bind[n+2];
            return new Vector3D(v[k]*x+v[k+1]*y+v[k+2]*z+v[k+3],
                         v[k+4]*x+v[k+5]*y+v[k+6]*z+v[k+7],
                         v[k+8]*x+v[k+9]*y+v[k+10]*z+v[k+11]);
        }
        private static function blend(a:Vector3D,b:Vector3D,f:Number):Vector3D {
            var c:Vector3D=b.subtract(a);
            c.scaleBy(f);c.incrementBy(a);return c;
        }
        private static function rotate(v:Vector.<Number>,k:int,from:Vector3D,to:Vector3D,
                                       start:Vector3D,finish:Vector3D):void {
            var axis:Vector3D=from.crossProduct(to);
            var len:Number=axis.normalize();
            turn.identity();
            turn.appendTranslation(-start.x,-start.y,-start.z);
            if (len>.0000001) turn.appendRotation(Lens.DEG*Math.atan2(len,from.dotProduct(to)),axis);
            turn.appendTranslation(finish.x,finish.y,finish.z);
            turn.copyRawDataTo(raw);
            for (var j:int=k;j<k+4;j++) {
                var x:Number=v[j],y:Number=v[j+4],z:Number=v[j+8];
                v[j]=raw[0]*x+raw[4]*y+raw[8]*z;
                v[j+4]=raw[1]*x+raw[5]*y+raw[9]*z;
                v[j+8]=raw[2]*x+raw[6]*y+raw[10]*z;
            }
            v[k+3]+=raw[12];v[k+7]+=raw[13];v[k+11]+=raw[14];
        }
        private static function solve(v:Vector.<Number>,bind:Array,sign:int,weight:Number):void {
            var k:int=sign==1?0:228;
            var shoulder:Vector3D=joint(v,k+12,bind,0,sign);
            var elbow:Vector3D=joint(v,k+24,bind,3,sign);
            var wrist:Vector3D=joint(v,k+36,bind,6,sign);
            var upper:Vector3D=elbow.subtract(shoulder);
            var fore:Vector3D=wrist.subtract(elbow);
            var a:Number=upper.length,b:Number=fore.length;
            if (a<.02 || b<.02) return;
            var target:Vector3D=inverse.transformVector(sign>0?
                new Vector3D(.148,-.218,-.138):new Vector3D(-.165,-.205,-.039));
            var base:Vector3D=blend(shoulder,target,weight);
            var line:Vector3D=wrist.subtract(base);
            var dist:Number=line.normalize();
            if (dist<.00001) return;
            // If necessary the shoulder follows the swing. Never lengthen
            // either limb or break the wrist so it can reach further.
            var d:Number=Math.max(Math.abs(a-b)+.001,Math.min(dist,a+b-.001));
            if (dist!=d) base=blend(wrist,base,d/dist);
            var along:Number=(d*d+a*a-b*b)/(2*d);
            var radius:Number=Math.sqrt(Math.max(0,a*a-along*along));
            var pole:Vector3D=inverse.transformVector(new Vector3D(sign*.48,-.63,-.16));
            var bend:Vector3D=blend(elbow,pole,weight).subtract(base);
            var off:Number=bend.dotProduct(line);
            bend.x-=line.x*off;bend.y-=line.y*off;bend.z-=line.z*off;
            if (bend.normalize()<.000001) return;
            bend.scaleBy(radius);line.scaleBy(along);
            bend.incrementBy(line);bend.incrementBy(base);
            v[k+3]+=base.x-shoulder.x;v[k+7]+=base.y-shoulder.y;v[k+11]+=base.z-shoulder.z;
            rotate(v,k+12,upper,bend.subtract(base),shoulder,base);
            rotate(v,k+24,fore,wrist.subtract(bend),elbow,bend);
        }
        public static function apply(v:Vector.<Number>,model:Matrix3D,rig:String,w:Number):void {
            if (w<=0 || !rig || rig.charAt(0)!="P") return;
            var id:int=int(rig.substr(1));
            if (id<1 || id>=INDEX.length) return;
            inverse.copyFrom(model);
            if (!inverse.invert()) return;
            var bind:Array=REST[INDEX[id]];
            solve(v,bind,1,w);
            solve(v,bind,-1,w);
        }
    }
}

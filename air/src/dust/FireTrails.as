package dust {
    import flash.display3D.*;
    /**
     * Small pieces of visible tracer and impact sparks, drawn into the
     * world's depth buffer before hands. Do not show an opponent through
     * a doorway by projecting an unoccluded line on the HUD.
     */
    internal final class FireTrails {
        private static const LIMIT:int=192;
        private var c:Context3D,prog:Program3D,vertices:VertexBuffer3D,indices:IndexBuffer3D;
        private var data:Vector.<Number>=new Vector.<Number>(LIMIT*4*6,true);
        private var n:int,eyeX:Number,eyeY:Number,eyeZ:Number;
        public function FireTrails(context:Context3D) {
            c=context;prog=GPU.program(c,"mov v0, va1\nm44 op, va0, vc0","mov oc, v0");
            var faces:Vector.<uint>=new Vector.<uint>();
            for (var i:int=0;i<LIMIT*4;i+=4) faces.push(i,i+1,i+2,i+1,i+3,i+2);
            vertices=c.createVertexBuffer(LIMIT*4,6);
            indices=c.createIndexBuffer(faces.length);
            indices.uploadFromVector(faces,0,faces.length);
        }
        private function point(i:int,x:Number,y:Number,z:Number,r:Number,g:Number,b:Number):void {
            data[i]=x;data[i+1]=y;data[i+2]=z;
            data[i+3]=r;data[i+4]=g;data[i+5]=b;
        }
        private function strip(x:Number,y:Number,z:Number,dx:Number,dy:Number,dz:Number,
                               width:Number,r:Number,g:Number,b:Number):void {
            if (n>=LIMIT) return;
            var a:Number=x-eyeX,t:Number=y-eyeY,v:Number=z-eyeZ;
            var rx:Number=dy*v-dz*t,ry:Number=dz*a-dx*v,rz:Number=dx*t-dy*a;
            var norm:Number=rx*rx+ry*ry+rz*rz;
            if (norm<.0000001) return;
            var k:Number=width/Math.sqrt(norm);
            rx*=k;ry*=k;rz*=k;
            var base:int=24*n++;
            point(base,x-rx*.24,y-ry*.24,z-rz*.24,0,0,0);
            point(base+6,x+rx*.24,y+ry*.24,z+rz*.24,0,0,0);
            point(base+12,x+dx-rx,y+dy-ry,z+dz-rz,r,g,b);
            point(base+18,x+dx+rx,y+dy+ry,z+dz+rz,r,g,b);
        }
        public function draw(m:Match,l:Lens):void {
            if (!m.traces.length || !m.cfg.effects) return;
            n=0;eyeX=l.eye.x;eyeY=l.eye.y;eyeZ=l.eye.z;
            for each (var b:Object in m.traces) {
                if (!m.console.flying && b.source==m.watched.id) continue;
                var age:Number=m.clock-b.time;
                var dx:Number=b.x-b.sx,dy:Number=b.y-b.sy,dz:Number=b.z-b.sz;
                var length:Number=Math.sqrt(dx*dx+dy*dy+dz*dz);
                if (length<.55) continue;
                var ex:Number=b.x-eyeX,ey:Number=b.y-eyeY,ez:Number=b.z-eyeZ;
                var distance:Number=Math.sqrt(ex*ex+ey*ey+ez*ez);
                // Never draw a full-screen stripe on a hit to the viewer.
                var guard:Number=Math.min(1,Math.max(0,(distance-.34)*.65));
                var heavy:Boolean=b.heavy;
                var flight:Number=Math.max(.046,Math.min(.115,length*.0045));
                var end:Number=Math.min(1,(age+.009)/flight);
                var start:Number=Math.max(0,end-Math.min(.51,4.7/length));
                var t:Number=(end-start),light:Number=(heavy?.97:.72)*guard*(1-age/(flight+.024));
                if (light>0 && (heavy || (b.id+b.source)%2==0)) {
                    var vx:Number=b.sx+start*dx,vy:Number=b.sy+start*dy,vz:Number=b.sz+start*dz;
                    var depth:Number=(vx-eyeX)*l.forward.x+(vy-eyeY)*l.forward.y+(vz-eyeZ)*l.forward.z;
                    var width:Number=(heavy?.011:.007)+Math.min(28,Math.max(0,depth))*.0011;
                    if (depth>.72) {
                        strip(vx,vy,vz,dx*t,dy*t,dz*t,width,light,light*(b.gold?.76:.61),light*.27);
                        if (heavy) strip(vx,vy,vz,dx*t,dy*t,dz*t,width*2.4,light*.16,light*.085,.012);
                    }
                }
                if (distance<1.1 || distance>28 || !b.hit && !b.wall) continue;
                var u:Number=(age-.54*flight)/.102;
                if (u<0 || u>1) continue;
                var size:Number=(heavy?.21:.145)*(.35+u);
                // Move towards the shooter a little to avoid coplanar sparks.
                var off:Number=.055/length;
                for (var j:int=0;j<(heavy?5:3);j++) {
                    var theta:Number=b.id*.44+j*2.47,scale:Number=size*(.89+.12*j);
                    vx=Math.cos(theta)*scale-dx*off;
                    vy=(.55+.77*Math.sin(theta))*scale-dy*off-u*u*.07;
                    vz=Math.sin(theta)*scale-dz*off;
                    light=(1-u)*(.7+.13*j);
                    strip(b.x-dx*off+vx*u,b.y-dy*off+vy*u,b.z-dz*off+vz*u,
                        vx*.45,vy*.45,vz*.45,.007+distance*.00068,
                        light,light*(b.hit?.33:.78),light*.22);
                }
            }
            if (!n) return;
            c.setCulling("none");c.setDepthTest(false,"lessEqual");
            c.setBlendFactors("one","one");c.setProgram(prog);
            c.setProgramConstantsFromMatrix("vertex",0,l.vp,true);
            vertices.uploadFromVector(data,0,n*4);
            c.setVertexBufferAt(0,vertices,0,"float3");
            c.setVertexBufferAt(1,vertices,3,"float3");
            c.drawTriangles(indices,0,n*2);
            c.setVertexBufferAt(0,null);c.setVertexBufferAt(1,null);
            c.setBlendFactors("one","zero");c.setDepthTest(true,"lessEqual");
        }
        public function dispose():void {
            prog.dispose();vertices.dispose();indices.dispose();
        }
    }
}

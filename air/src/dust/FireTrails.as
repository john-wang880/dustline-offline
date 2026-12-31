package dust {
    import flash.display3D.*;
    import flash.geom.Vector3D;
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
        private var paths:Array=[];
        public function path(id:int,item:Object):EdgePath {
            var result:EdgePath=paths[id];
            if (EdgePath.method(item)) {
                if (!result) paths[id]=result=new EdgePath();
                return result;
            }
            if (result) result.clear();
            return null;
        }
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
        private function stroke(h:EdgePath,l:Lens):void {
            var a:Vector3D=h.points[h.index];
            var depth:Number=(a.x-eyeX)*l.forward.x+(a.y-eyeY)*l.forward.y+(a.z-eyeZ)*l.forward.z;
            if (depth<.57 || depth>17) return;
            var stock:Boolean=h.mode=="butt",sweep:Boolean=h.mode=="saber" || h.mode=="knife";
            var span:Number=stock?.058:sweep?.106:.084;
            var scale:Number=h.intensity*CameraRig.smooth(.57,1.27,depth);
            var width:Number=(sweep?.017:.012)+depth*.00083;
            var light:Number;
            if (h.extension>0) {
                var base:Vector3D=h.base;
                light=scale*.94;
                strip(base.x,base.y,base.z,a.x-base.x,a.y-base.y,a.z-base.z,width*3,
                      h.red*light*.27,h.green*light*.27,h.blue*light*.27);
                strip(base.x,base.y,base.z,a.x-base.x,a.y-base.y,a.z-base.z,width,
                      h.red*light,h.green*light,h.blue*light);
            }
            // Use a stable length of time at 30, 60 and 120 Hz. A tapered
            // core and a wider low-energy rim share one world depth test.
            for (var j:int=1;j<h.count;j++) {
                var b:Vector3D=h.points[(h.index-j+EdgePath.SIZE)%EdgePath.SIZE];
                var age:Number=h.stamp-b.w;
                if (age>span+.001) break;
                var f:Number=1-age/(span+.02);
                light=scale*f*(stock?.45:.81);
                var x:Number=a.x-b.x,y:Number=a.y-b.y,z:Number=a.z-b.z;
                if (x*x+y*y+z*z>.00005) {
                    strip(b.x,b.y,b.z,x,y,z,width*f,h.red*light,h.green*light,h.blue*light);
                    if (!stock) strip(b.x,b.y,b.z,x,y,z,width*(1+f*2),h.red*light*.21,h.green*light*.18,h.blue*light*.16);
                }
                a=b;
            }
        }
        private function spark(b:Object,age:Number):void {
            var x:Number=b.x-eyeX,y:Number=b.y-eyeY,z:Number=b.z-eyeZ;
            var range:Number=Math.sqrt(x*x+y*y+z*z);
            var u:Number=age/(b.finish?.168:.115);
            if (u<0 || u>=1 || range<.88 || range>20) return;
            var steel:Boolean=b.melee=="butt",arc:Boolean=b.melee=="saber" || b.melee=="sword";
            var scale:Number=(steel?.21:arc?.35:.29)*(b.finish?1:.8);
            var width:Number=.007+range*.00076;
            var size:Number=scale*(.16+u*.88);
            var length:Number=scale*(.46-.25*u);
            var amt:Number=(1-u)*CameraRig.smooth(.88,1.5,range);
            for (var j:int=0;j<(b.finish?9:6);j++) {
                var angle:Number=b.id*.74+b.source*.34+j*2.4;
                var speed:Number=.68+(j*13%11)*.063;
                var dx:Number=Math.cos(angle)*speed,dz:Number=Math.sin(angle)*speed;
                var dy:Number=(Math.sin(angle*2.31)+.33)*speed-u*.6;
                var light:Number=amt*(.95+.24*(j%3));
                strip(b.x+dx*size,b.y+dy*size,b.z+dz*size,dx*length,dy*length,dz*length,
                    width*(1.26-.46*u),light*(arc?.33:steel?.67:1),light*(arc||steel?.84:.61),light*(arc||steel?1:.17));
            }
        }
        public function draw(m:Match,l:Lens):void {
            if (!m.cfg.effects || !paths.length && !m.traces.length) return;
            n=0;eyeX=l.eye.x;eyeY=l.eye.y;eyeZ=l.eye.z;
            for each (var h:EdgePath in paths) if (h && h.count && h.stamp==m.clock) stroke(h,l);
            for each (var b:Object in m.traces) {
                if (!m.console.flying && !m.spectator.external && b.source==m.watched.id) continue;
                var age:Number=m.clock-b.time;
                if (b.melee) {spark(b,age);continue;}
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

/* Local animation reader, limited to the single-skeleton, full-rate exports
   produced by scripts/cast/interchange.py. No third-party URLs are followed. */
(() => {
 'use strict';
 const requireIt=(x,message='动作文件结构不符合本库的格式')=>{if(!x)throw Error(message)};
 const formats={5121:Uint8Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array};
 const sizes={SCALAR:1,VEC2:2,VEC3:3,VEC4:4,MAT4:16};
 const clamp=(x,a,b)=>Math.max(a,Math.min(x,b));
 const unbase64=text=>{
   if(Uint8Array.fromBase64)return Uint8Array.fromBase64(text);
   const src=atob(text),b=new Uint8Array(src.length);
   for(let i=0;i<b.length;i++)b[i]=src.charCodeAt(i);
   return b;
 };
 const vector=(a,b,x=1,y=1)=>[a[0]*x+b[0]*y,a[1]*x+b[1]*y,a[2]*x+b[2]*y];
 const dot=(a,b)=>a[0]*b[0]+a[1]*b[1]+a[2]*b[2];
 const cross=(a,b)=>[a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]];
 const scale=(a,x)=>[a[0]*x,a[1]*x,a[2]*x];
 const unit=a=>scale(a,1/Math.max(1e-12,Math.hypot(...a)));
 const right=d=>unit(cross([0,1,0],d));
 // Column-major matrices, matching WebGL and glTF.
 function product(a,b,m) {
   for(let k=0;k<16;k+=4){
     const x=b[k],y=b[k+1],z=b[k+2],w=b[k+3];
     m[k]=x*a[0]+y*a[4]+z*a[8]+w*a[12];
     m[k+1]=x*a[1]+y*a[5]+z*a[9]+w*a[13];
     m[k+2]=x*a[2]+y*a[6]+z*a[10]+w*a[14];
     m[k+3]=x*a[3]+y*a[7]+z*a[11]+w*a[15];
   }
   return m;
 }
 function trs(node,frame,m) {
   if(node.matrix){m.set(node.matrix);return}
   const t=node.translation,q=node.rotation,s=node.scale;
   const i=t.length===3?0:frame*3,j=q.length===4?0:frame*4,k=s.length===3?0:frame*3;
   const x=q[j],y=q[j+1],z=q[j+2],w=q[j+3];
   const f=2/Math.max(x*x+y*y+z*z+w*w,1e-10),a=s[k],b=s[k+1],c=s[k+2];
   m[0]=(1-f*(y*y+z*z))*a;m[1]=f*(x*y+w*z)*a;m[2]=f*(x*z-w*y)*a;m[3]=0;
   m[4]=f*(x*y-w*z)*b;m[5]=(1-f*(x*x+z*z))*b;m[6]=f*(y*z+w*x)*b;m[7]=0;
   m[8]=f*(x*z+w*y)*c;m[9]=f*(y*z-w*x)*c;m[10]=(1-f*(x*x+y*y))*c;m[11]=0;
   m[12]=t[i];m[13]=t[i+1];m[14]=t[i+2];m[15]=1;
 }
 function projection(d,center,ratio,height,depth=10,fov=0,near=.048){
   const r=right(d),u=unit(cross(d,r)),f=fov?1/Math.tan(fov/2):2/height;
   const m=new Float32Array(16);
   for(let i=0;i<3;i++){
     m[i*4]=r[i]*f/ratio;m[i*4+1]=u[i]*f;
     m[i*4+2]=d[i]*(fov?-(depth+near)/(depth-near):-1/depth);
     m[i*4+3]=fov?-d[i]:0;
   }
   m[12]=-dot(center,r)*f/ratio;m[13]=-dot(center,u)*f;
   m[14]=fov?((depth+near)*dot(center,d)-2*depth*near)/(depth-near):dot(center,d)/depth;
   m[15]=fov?dot(center,d):1;
   return m;
 }
 function poseView(item,frame,mode,ratio,offset) {
   const q=item.camera;
   let c,base,span,near=.048,fov=0;
   const track=item.tracks;
   const ix=frame*13;
   const angles=(yaw,pitch)=>[Math.sin(yaw)*Math.cos(pitch),Math.sin(pitch),Math.cos(yaw)*Math.cos(pitch)];
   const target=[track[ix+2],track[ix+3],track[ix+4]];
   if(mode===0){
      base=angles(track[ix],track[ix+1]);c=target;
      span=track[ix+5]*Math.max(1,4/(3*ratio));
   }else{
      const [,eye,axis,size,cutoff]=q.lenses[mode-1];
      base=axis;near=cutoff;
      if(size>0){
        // Center at subject depth for orbit controls, preserving the original 2D center.
        const ref=dot(target,base);
        c=vector(eye,base,1,ref-dot(eye,base));
        span=size*Math.max(1/Math.max(1,q.aspect),Math.min(1,q.aspect)/ratio);
      }else{
        c=eye;
        const half=Math.tan(-size*.5)/Math.max(1,q.aspect);
        fov=2*Math.atan(half*Math.max(1,q.aspect/ratio)/offset.zoom);
        span=0;
      }
   }
   const pitch=clamp(Math.asin(clamp(base[1],-1,1))+offset.pitch,-1.5,1.5);
   const d=angles(Math.atan2(base[0],base[2])+offset.yaw,pitch);
   const r=right(d),u=unit(cross(d,r));
   const pivot=vector(vector(c,r,1,offset.panX),u,1,offset.panY);
   const height=span/offset.zoom;
   return {d,right:r,height,pivot,fov,burst:track.subarray(ix+6,ix+10),burstRGB:track.subarray(ix+10,ix+13),
     matrix:projection(d,pivot,ratio,height,fov?100:10,fov,near)};
 }
 function unpack(blob){
   const gl=new DataView(blob);
   const u=k=>gl.getUint32(k,true);
   requireIt(blob.byteLength>24&&u(0)===0x46546c67&&u(4)===2&&u(8)===blob.byteLength&&u(16)===0x4e4f534a);
   const len=u(12),at=len+28;
   requireIt(len<blob.byteLength-28&&u(20+len)+at===blob.byteLength&&u(24+len)===0x004e4942);
   const data=JSON.parse(new TextDecoder().decode(new Uint8Array(blob,20,len)));
   function read(index){
     const ac=data.accessors[index],v=data.bufferViews[ac.bufferView],Type=formats[ac.componentType],n=sizes[ac.type];
     requireIt(Type&&n&&!v.buffer&&!ac.sparse&&(!v.byteStride||v.byteStride===n*Type.BYTES_PER_ELEMENT));
     const size=n*ac.count,start=ac.byteOffset||0;
     requireIt(size>0&&start>=0&&size*Type.BYTES_PER_ELEMENT+start<=v.byteLength);
     const values=new Type(blob,at+(v.byteOffset||0)+start,size);
     if(!ac.normalized)return values;
     const unit=1/((2**(Type.BYTES_PER_ELEMENT*8))-1);
     return Float32Array.from(values,x=>unit*x);
   }
   return {data,read,maps:ArchiveSurfaces.read(data,blob,at)};
 }
 function rig(buffer,code,buildGeometry=true) {
   const {data:g,read,maps}=unpack(buffer);
   const meta=g.asset.extras,seq=g.animations[0],skin=g.skins[0];
   requireIt(meta.id===code&&meta.fps===24&&seq.name==='Preview'&&g.skins.length===1);
   const count=meta.takes.at(-1).end,total=g.nodes.length+skin.joints.length;
   requireIt(total<=256&&count>=2&&count<=2000);
   const lookup=new Map(),order=[];
   const states=g.nodes.map((o,i)=>{
     lookup.set(o.name,i);
     return {matrix:o.matrix,translation:o.translation||[0,0,0],rotation:o.rotation||[0,0,0,1],
       scale:o.scale||[1,1,1],parent:-1,children:o.children||[]};
   });
   states.forEach((node,i)=>{for(const k of node.children){requireIt(states[k].parent===-1);states[k].parent=i}});
   states.forEach((node,i)=>{if(node.parent<0)order.push(i)});
   for(const i of order)order.push(...states[i].children);
   requireIt(order.length===states.length);
   const checked=new Set();
   for(const channel of seq.channels){
     const s=seq.samplers[channel.sampler],{node,path}=channel.target;
     requireIt(!s.interpolation||s.interpolation==='LINEAR');
     if(!checked.has(s.input)){
       const time=read(s.input);
       requireIt(time.length===count&&time.every((t,i)=>Math.abs(t-i/24)<.00002));
       checked.add(s.input);
     }
     requireIt(['translation','rotation','scale'].includes(path));
     const values=read(s.output);
     requireIt(values.length===count*(path==='rotation'?4:3));
     states[node][path]=values;
   }
   const inv=read(skin.inverseBindMatrices);
   const n=skin.joints.length,bank=new Float32Array(total*16);
   const slice=(a,j)=>a.subarray(j*16,j*16+16);
   const inverse=skin.joints.map((_,k)=>slice(inv,k)),world=states.map((_,k)=>slice(bank,k+n));
   const deform=skin.joints.map((_,k)=>slice(bank,k)),local=new Float32Array(16);
   const fades=new Float32Array(count).fill(1),rule=meta.opacity;
   if(rule){
     const clip=meta.takes.find(t=>t.key===rule.clip),stops=rule.normalizedTime;
     for(let i=clip.start;i<=clip.end;i++){
       const x=(i-clip.start)/(clip.end-clip.start);
       let k=1;while(k<stops.length-1&&x>stops[k])k++;
       const u=(x-stops[k-1])/(stops[k]-stops[k-1]);
       fades[i-1]=rule.alpha[k-1]+(rule.alpha[k]-rule.alpha[k-1])*u*u*(3-2*u);
     }
   }
   let frame=-1;
   const pointer=name=>world[lookup.get(name)].subarray(12,15);
   const hips=pointer('Hips'),left=pointer('Foot.L'),right=pointer('Foot.R');
   function update(stamp){
     if(frame!==stamp){
       requireIt(stamp>=0&&stamp<count&&Number.isInteger(stamp),'动作超出帧范围');
       for(const k of order){
         const nd=states[k];
         if(nd.parent<0)trs(nd,stamp,world[k]);
         else{trs(nd,stamp,local);product(world[nd.parent],local,world[k])}
       }
       for(let k=0;k<n;k++)product(world[skin.joints[k]],inverse[k],deform[k]);
       frame=stamp;
     }
     return {bank,opacity:fades[frame],hips,left,right};
   }
   const geo=buildGeometry?geometry(g,read,meta,maps):null;
   return {update,pointer,geo,meta,count,joints:n,nodes:g.nodes.length,bank,total};
 }

 function geometry(g,read,meta,maps) {
   const batches=[],n=g.skins[0].joints.length;
   let vertices=0,opaque=0,blended=0;
   g.nodes.forEach((nd,i)=>{
     if(nd.mesh==null)return;
     for(const p of g.meshes[nd.mesh].primitives){
       requireIt(p.mode==null||p.mode===4);
       const skin=nd.skin!=null,m=g.materials[p.material],shade=m.pbrMetallicRoughness;
       const amount=g.accessors[p.attributes.POSITION].count,indices=g.accessors[p.indices].count;
       const base=shade.baseColorFactor||[1,1,1,1],bright=m.extensions?.KHR_materials_emissive_strength?.emissiveStrength??1;
       const energy=scale(m.emissiveFactor||[0,0,0],bright);
       const fade=!!meta.opacity&&skin&&!meta.opacity.preserve.includes(m.name.split(' ').at(-1));
       const translucent=base[3]<.994;
       if(translucent)blended+=indices;else opaque+=indices;
       batches.push({p,amount,skin,base,energy,node:i+n,metal:shade.metallicFactor??1,
                       rough:shade.roughnessFactor??1,fade,offset:vertices,translucent});
       vertices+=amount;
     }
   });
   requireIt(vertices<1500000&&vertices>0&&opaque>0&&opaque+blended<6000000);
   const texCoords=maps.encoded.length?new Float32Array(3*vertices):null;
   const v=new Float32Array(25*vertices),solids=new Uint32Array(opaque),alpha=new Uint32Array(blended);
   let a=0,b=0;
   for(const batch of batches){
     const {p,amount,skin,base,energy,node,metal,rough,fade,offset}=batch;
     const m=p.attributes;
     const pos=read(m.POSITION),normal=read(m.NORMAL),tint=m.COLOR_0!=null?read(m.COLOR_0):null;
     const tex=ArchiveSurfaces.surface(g,p,read,amount);
     if(tex)for(let k=0;k<amount;k++) {
       const j=(k+offset)*3;
       texCoords[j]=tex.uv[k*2];texCoords[j+1]=tex.uv[k*2+1];texCoords[j+2]=tex.layer;
     }
     const joint=skin&&read(m.JOINTS_0),weights=skin&&read(m.WEIGHTS_0);
     const idx=read(p.indices);
     if(batch.translucent){for(const i of idx)alpha[b++]=offset+i}
     else{for(const i of idx)solids[a++]=offset+i}
     for(let k=0;k<amount;k++){
       const j=(k+offset)*25,r=k*3,t=k*4;
       for(let c=0;c<3;c++){
         v[j+c]=pos[r+c];v[j+c+3]=normal[r+c];v[j+10+c]=energy[c];
       }
       for(let c=0;c<4;c++){
         v[j+c+6]=base[c]*(tint?tint[t+c]:1);
         if(skin){v[j+c+14]=weights[t+c];v[j+c+18]=joint[t+c]}
       }
       if(!skin){v[j+14]=1;v[j+18]=node}
       v[j+13]=metal;v[j+22]=rough;v[j+23]=fade?1:0;v[j+24]=1;
     }
   }
   return {v,solids,alpha,vertices,texCoords,maps,triangles:(opaque+blended)/3};
 }
 function track(encoded){
   const raw=unbase64(encoded),v=new Int16Array(raw.buffer,raw.byteOffset,raw.length/2);
   return Float32Array.from(v,k=>k/2048);
 }
 globalThis.ArchiveRig={rig,unbase64,clamp,unit,scale,right,vector,poseView,projection,track};
})();

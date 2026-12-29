/* Draw the same materials and skin transforms as scripts/playblast.py.
   Shader text is included from scripts/screen/ by scripts/stage.py. */
(() => {
 'use strict';
 const R=globalThis.ArchiveRig;
 const attributes=['position','normal','color','energy','weights','joint','props','grain'];
 const widths=[3,3,4,4,4,4,3];
 const shaderList=/*#GLSL#*/{};
 function stage(canvas) {
   const gl=canvas.getContext('webgl2',{depth:false,antialias:false,alpha:false,powerPreference:'high-performance',preserveDrawingBuffer:false});
   if(!gl)throw Error('当前浏览器未开启 WebGL 2，可切换视频或下载模型');
   const hdr=!!(gl.getExtension('EXT_color_buffer_float')||gl.getExtension('EXT_color_buffer_half_float'));
   const life=[],frame=[],mesh=[];
   const own=(list,kind)=>{
     const obj=gl['create'+kind]();
     if(!obj)throw Error('浏览器显存不足');
     list.push(()=>gl['delete'+kind](obj));return obj;
   };
   const release=list=>{while(list.length)list.pop()()};
   function check(){
     const error=gl.getError();
     if(error!==gl.NO_ERROR)throw Error('三维渲染失败，WebGL '+error.toString(16));
   }
   function compile(key,type) {
     const shader=gl.createShader(type);
     let s=shaderList[key].replace('#version 330','#version 300 es\nprecision highp float;\nprecision highp int;\nprecision highp sampler2D;\nprecision highp sampler2DShadow;\nprecision highp sampler2DArray;');
     if(key==='pbr.frag'&&!hdr)s=s.replace('rgba=vec4(col,base.a);','rgba=vec4(col/(1.+col*.87),base.a);');
     gl.shaderSource(shader,s);gl.compileShader(shader);
     if(!gl.getShaderParameter(shader,gl.COMPILE_STATUS)){
       const error=gl.getShaderInfoLog(shader);gl.deleteShader(shader);
       throw Error(key+' '+error);
     }
     return shader;
   }
   function create(vert,frag,skin=false){
     const program=own(life,'Program');
     const v=compile(vert,gl.VERTEX_SHADER),f=compile(frag,gl.FRAGMENT_SHADER);
     gl.attachShader(program,v);gl.attachShader(program,f);
     if(skin)attributes.forEach((key,i)=>gl.bindAttribLocation(program,i,key));
     gl.linkProgram(program);gl.deleteShader(v);gl.deleteShader(f);
     if(!gl.getProgramParameter(program,gl.LINK_STATUS))throw Error(gl.getProgramInfoLog(program));
     gl.useProgram(program);
     if(skin)gl.uniformBlockBinding(program,gl.getUniformBlockIndex(program,'Skeleton'),0);
     const locations={};
     for(let i=0;i<gl.getProgramParameter(program,gl.ACTIVE_UNIFORMS);i++){
       const name=gl.getActiveUniform(program,i).name;
       locations[name]=gl.getUniformLocation(program,name);
     }
     return {use:()=>gl.useProgram(program),mat:(key,v)=>gl.uniformMatrix4fv(locations[key],false,v),
       int:(key,v)=>gl.uniform1i(locations[key],v),value:(key,v)=>gl.uniform1f(locations[key],v),
       set:(key,v)=>gl['uniform'+v.length+'fv'](locations[key],v)};
   }
   const p=create('skin.vert','pbr.frag',true);
   p.int('shadow_map',5);p.int('finishes',6);
   const z=create('skin.vert','depth.frag',true),blur=create('quad.vert','blur.frag');
   blur.int('image',0);
   const film=create('quad.vert','develop.frag');
   film.int('image',0);film.int('glare',1);film.int('linear_depth',2);film.int('smoothing',1);
   const ubo=own(life,'Buffer');
   gl.bindBuffer(gl.UNIFORM_BUFFER,ubo);gl.bufferData(gl.UNIFORM_BUFFER,256*64,gl.DYNAMIC_DRAW);
   gl.bindBufferBase(gl.UNIFORM_BUFFER,0,ubo);
   gl.blendFunc(gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA);
   function texture(w,h,depth=false,shadow=false){
     const tex=own(frame,'Texture');
     gl.bindTexture(gl.TEXTURE_2D,tex);
     const filter=depth&&!shadow?gl.NEAREST:gl.LINEAR;
     gl.texStorage2D(gl.TEXTURE_2D,1,depth?gl.DEPTH_COMPONENT24:hdr?gl.RGBA16F:gl.RGBA8,w,h);
     for(const k of [gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER])gl.texParameteri(gl.TEXTURE_2D,k,filter);
     for(const k of [gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T])gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE);
     if(shadow){
       gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_COMPARE_MODE,gl.COMPARE_REF_TO_TEXTURE);
       gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_COMPARE_FUNC,gl.LEQUAL);
     }
     gl.bindTexture(gl.TEXTURE_2D,null);
     return tex;
   }
   function target(w,h,colour,depth) {
     const obj=own(frame,'Framebuffer');
     gl.bindFramebuffer(gl.FRAMEBUFFER,obj);
     const attach=(type,tex)=>gl.framebufferTexture2D(gl.FRAMEBUFFER,type,gl.TEXTURE_2D,tex,0);
     if(colour)attach(gl.COLOR_ATTACHMENT0,colour);
     else{gl.drawBuffers([gl.NONE]);gl.readBuffer(gl.NONE)}
     if(depth)attach(gl.DEPTH_ATTACHMENT,depth);
     if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)throw Error('浏览器无法建立三维渲染画布');
     return {use(){gl.bindFramebuffer(gl.FRAMEBUFFER,obj);gl.viewport(0,0,w,h)},colour,depth,w,h};
   }
   function multisample(width,height){
     const colour=hdr?gl.RGBA16F:gl.RGBA8,depth=gl.DEPTH_COMPONENT24;
     const sizes=key=>Array.from(gl.getInternalformatParameter(gl.RENDERBUFFER,key,gl.SAMPLES)||[]);
     const supported=sizes(depth);
     const samples=Math.max(0,...sizes(colour).filter(k=>k<=4&&k>1&&supported.includes(k)));
     if(samples<2)return null;
     const obj=own(frame,'Framebuffer');gl.bindFramebuffer(gl.FRAMEBUFFER,obj);
     function add(kind,format){
       const rb=own(frame,'Renderbuffer');
       gl.bindRenderbuffer(gl.RENDERBUFFER,rb);
       gl.renderbufferStorageMultisample(gl.RENDERBUFFER,samples,format,width,height);
       gl.framebufferRenderbuffer(gl.FRAMEBUFFER,kind,gl.RENDERBUFFER,rb);
     }
     add(gl.COLOR_ATTACHMENT0,colour);add(gl.DEPTH_ATTACHMENT,depth);
     gl.bindRenderbuffer(gl.RENDERBUFFER,null);
     if(gl.checkFramebufferStatus(gl.FRAMEBUFFER)!==gl.FRAMEBUFFER_COMPLETE)return null;
     return {samples,
       use(){gl.bindFramebuffer(gl.FRAMEBUFFER,obj);gl.viewport(0,0,width,height)},
       resolve(){main.use();gl.bindFramebuffer(gl.READ_FRAMEBUFFER,obj);
         gl.blitFramebuffer(0,0,width,height,0,0,width,height,gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT,gl.NEAREST);
         gl.bindFramebuffer(gl.READ_FRAMEBUFFER,null);
       }
     };
   }
   let w=0,h=0,D,main,glow,mask,actor,current,ms;
   function resize(width,height,detail){
     const next=detail?1280:640;
     if(width===w&&height===h&&D===next)return;
     release(frame);w=canvas.width=width;h=canvas.height=height;D=next;
     mask=target(D,D,null,texture(D,D,true,true));
     main=target(w,h,texture(w,h),texture(w,h,true));
     ms=detail?multisample(w,h):null;
     const a=Math.max(1,Math.floor(w/4)),b=Math.max(1,Math.floor(h/4));
     glow=[0,1].map(()=>target(a,b,texture(a,b)));
     gl.bindFramebuffer(gl.FRAMEBUFFER,null);
     p.use();p.value('step_uv',1.07/D);check();
   }
   const bind=(unit,tex)=>{gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(gl.TEXTURE_2D,tex)};
   function batch(owner,vertices,solids,alpha=null,texCoords=null) {
     const vao=own(owner,'VertexArray');
     gl.bindVertexArray(vao);
     const buffer=own(owner,'Buffer');
     gl.bindBuffer(gl.ARRAY_BUFFER,buffer);
     gl.bufferData(gl.ARRAY_BUFFER,vertices,gl.STATIC_DRAW);
     let offset=0;
     widths.forEach((width,idx)=>{
       gl.enableVertexAttribArray(idx);gl.vertexAttribPointer(idx,width,gl.FLOAT,false,100,offset);offset+=4*width;
     });
     if(texCoords){
       gl.bindBuffer(gl.ARRAY_BUFFER,own(owner,'Buffer'));
       gl.bufferData(gl.ARRAY_BUFFER,texCoords,gl.STATIC_DRAW);
       gl.enableVertexAttribArray(7);gl.vertexAttribPointer(7,3,gl.FLOAT,false,12,0);
     }
     const idx=own(owner,'Buffer'),all=new Uint32Array(solids.length+(alpha?.length||0));
     all.set(solids);if(alpha)all.set(alpha,solids.length);
     gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,idx);gl.bufferData(gl.ELEMENT_ARRAY_BUFFER,all,gl.STATIC_DRAW);
     gl.bindVertexArray(null);
     const n=solids.length,m=alpha?.length||0;
     return {opaque(){gl.bindVertexArray(vao);gl.drawElements(gl.TRIANGLES,n,gl.UNSIGNED_INT,0)},
       transparent(){if(m){gl.bindVertexArray(vao);gl.drawElements(gl.TRIANGLES,m,gl.UNSIGNED_INT,n*4)}}};
   }
   const plane=new Float32Array(100);
   [[-100,-100],[-100,100],[100,100],[100,-100]].forEach(([x,z],k)=>{
     const j=25*k;
     plane.set([x,-.004,z,0,1,0],j);plane[j+9]=1;plane[j+24]=-1;
   });
   const floor=batch(life,plane,new Uint32Array([0,1,2,2,3,0]));
   function load(rig) {
     release(mesh);
     const array=ArchiveSurfaces.upload(gl,rig.geo.maps);
     mesh.push(()=>gl.deleteTexture(array));
     actor=batch(mesh,rig.geo.v,rig.geo.solids,rig.geo.alpha,rig.geo.texCoords);
     current=rig;check();
   }
   const post=()=>gl.drawArrays(gl.TRIANGLES,0,3);
   function draw(item,i,camera,offset,options){
     if(!current||!main)return;
     const {bank,opacity,hips,left,right}=current.update(i);
     const cam=R.poseView(item,i,camera,w/h,offset),eye=cam.d,side=cam.right;
     const key=R.unit(R.vector(R.vector(eye,side,.84,-.754),[0,1.36,0]));
     const lamp=R.projection(key,[0,1,.422],1,4.17,5);
     gl.bindBuffer(gl.UNIFORM_BUFFER,ubo);gl.bufferSubData(gl.UNIFORM_BUFFER,0,bank);
     gl.enable(gl.DEPTH_TEST);gl.disable(gl.BLEND);gl.depthMask(true);
     mask.use();gl.clear(gl.DEPTH_BUFFER_BIT);
     z.use();z.mat('camera',lamp);z.value('opacity',opacity);actor.opaque();
     (ms||main).use();bind(5,mask.depth);gl.clearColor(.0061,.009,.016,1);
     gl.clear(gl.COLOR_BUFFER_BIT|gl.DEPTH_BUFFER_BIT);
     p.use();p.mat('camera',cam.matrix);p.mat('light_space',lamp);
     p.value('opacity',opacity);p.set('view_dir',eye);p.set('right_dir',side);p.set('key_dir',key);
     p.set('eye',cam.pivot);p.value('perspective_on',cam.fov>0?1:0);
     p.set('hips',hips);p.set('foot_l',left);p.set('foot_r',right);p.set('burst',cam.burst);p.set('burst_rgb',cam.burstRGB);
     actor.opaque();if(options.floor)floor.opaque();
     gl.enable(gl.BLEND);gl.depthMask(false);actor.transparent();
     gl.disable(gl.BLEND);gl.depthMask(true);
     gl.disable(gl.DEPTH_TEST);gl.bindVertexArray(null);
     if(ms)ms.resolve();
     if(options.glow){
       blur.use();bind(0,main.colour);
       glow[1].use();blur.int('first',1);post();
       glow[0].use();bind(0,glow[1].colour);blur.int('first',0);
       blur.set('tap',[1.05/glow[0].w,0]);post();
       glow[1].use();bind(0,glow[0].colour);blur.set('tap',[0,1.05/glow[0].h]);post();
     }
     gl.bindFramebuffer(gl.FRAMEBUFFER,null);gl.viewport(0,0,w,h);
     bind(0,main.colour);bind(1,glow[1].colour);bind(2,main.depth);
     film.use();film.value('span',cam.fov?-1:cam.height);
     film.value('exposure',options.exposure);film.value('bloom',options.glow?(hdr?.275:1.035):0);
     post();check();
     return cam;
   }
   function dispose(){release(mesh);release(frame);release(life);current=null;actor=null}
   return {load,draw,resize,dispose,hdr,gl,get samples(){return ms?.samples||1}};
 }
 globalThis.ArchiveStage=stage;
})();

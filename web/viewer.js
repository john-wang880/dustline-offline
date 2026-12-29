/* Static glTF inspection for this archive. Vanilla WebGL 2, no network requests.
   Only translation nodes and packed, indexed triangle meshes are supported.
   WebGL drawing is driven by input and resize events, with no animation loop. */
(function (root) {
  'use strict';
  const origin = [0, 0, 0];
  const clamp = (x, low, high) => Math.max(low, Math.min(x, high));
  const guard = test => { if (!test) throw Error('模型不符合本图鉴的 GLB 格式。'); };

  function parse(buffer, id) {
    const raw = new DataView(buffer);
    const word = offset => raw.getUint32(offset, true);
    guard(raw.byteLength >= 32 && word(0) === 0x46546c67 && word(4) === 2);
    guard(word(8) === buffer.byteLength && word(16) === 0x4e4f534a);
    const length = word(12), bin = 28 + length;
    guard(bin < raw.byteLength && word(bin - 4) === 0x004e4942 && bin + word(bin - 8) === raw.byteLength);
    const doc = JSON.parse(new TextDecoder().decode(new Uint8Array(buffer, 20, length)));
    const top = doc.scenes[doc.scene || 0].nodes;
    guard(top.length === 1 && doc.nodes[top[0]].extras?.id === id);
    const maps=ArchiveSurfaces.read(doc,buffer,bin);
    function read(k, width=3) {
      const isIndex=width===1;
      const a = doc.accessors[k], v = doc.bufferViews[a.bufferView];
      const Types = {5126:Float32Array, 5125:Uint32Array, 5123:Uint16Array, 5121:Uint8Array};
      const Type = Types[a.componentType];
      guard(!a.sparse && !v.buffer && !v.byteStride && Type && a.count > 0);
      guard(Number.isSafeInteger(a.count) && a.count<=5000000);
      guard(isIndex ? a.type==='SCALAR'&&Type!==Float32Array&&!a.normalized :
            a.type==='VEC'+width && (Type===Float32Array||width===4&&a.normalized&&[5121,5123].includes(a.componentType)));
      const count = a.count * width;
      const offset = (v.byteOffset || 0) + (a.byteOffset || 0);
      guard((a.byteOffset || 0) + count * Type.BYTES_PER_ELEMENT <= v.byteLength);
      guard(Number.isSafeInteger(offset)&&offset>=0&&offset+count*Type.BYTES_PER_ELEMENT<=doc.buffers[0].byteLength);
      const values=new Type(buffer,bin+offset,count);
      return a.normalized ? Float32Array.from(values,x=>x/(Type===Uint8Array?255:65535)) : values;
    }
    const lo = [Infinity, Infinity, Infinity], hi = [-Infinity, -Infinity, -Infinity];
    const parts = [], seen = new Set();
    let pointCount = 0, total = 0;
    function visit(index, offset) {
      const node = doc.nodes[index];
      guard(node && !seen.has(index) && !node.scale && !node.rotation && !node.matrix);
      seen.add(index);
      const at = offset.map((p,i) => p + (node.translation || origin)[i]);
      if (node.mesh !== undefined) {
        const part = {label:node.name.replace(/^[A-Z]\d{3} /, ''), start:total, enabled:true, surfaces:[]};
        guard(node.extras['目录编号'] === id);
        for (const p of doc.meshes[node.mesh].primitives) {
          guard((p.mode ?? 4) === 4);
          const pos = read(p.attributes.POSITION);
          const norm = read(p.attributes.NORMAL);
          const indices=read(p.indices,1);
          const tint=p.attributes.COLOR_0==null?null:read(p.attributes.COLOR_0,4);
          const tex=ArchiveSurfaces.surface(doc,p,read,pos.length/3);
          guard(!tint||tint.length===pos.length/3*4);
          guard(pos.length === norm.length && indices.length % 3 === 0);
          const mat = doc.materials[p.material], pbr = mat.pbrMetallicRoughness || {};
          const intensity = mat.extensions?.KHR_materials_emissive_strength?.emissiveStrength || 1;
          const color = (pbr.baseColorFactor || [1,1,1,1]).slice(0,3);
          const emit = (mat.emissiveFactor || origin).map(x => x * intensity);
          const properties = [...color, pbr.metallicFactor ?? 1, pbr.roughnessFactor ?? 1, ...emit];
          guard(properties.length === 8 && properties.every(Number.isFinite));
          part.surfaces.push({pos, norm, indices, properties, at, tint, tex});
          total += indices.length;
          pointCount += pos.length / 3;
        }
        part.count = total - part.start;
        guard(part.count > 0);
        parts.push(part);
      }
      for (const child of node.children || []) visit(child, at);
    }
    visit(top[0], origin);
    guard(parts.length === doc.meshes.length && seen.size === doc.nodes.length);
    // 3 position, 3 normal, 3 base color, 2 metal/rough, 3 emission.
    // Add UV and the 1-based image layer for the illustrated studies.
    guard(total>0&&total<9000000&&pointCount>0&&pointCount<2000000);
    const stride=maps.encoded.length?17:14;
    const vertices = new Float32Array(stride * pointCount);
    const triangles = new Uint32Array(total);
    const lines = new Uint32Array(total * 2);
    let cursor = 0, atPoint = 0;
    for (const part of parts) {
      for (const {pos, norm, indices, properties, at, tint, tex} of part.surfaces) {
        const base = atPoint;
        for (let i=0; i<pos.length; i+=3) {
          const idx = atPoint++ * stride;
          for (let axis=0; axis<3; axis++) {
            const x = pos[i+axis] + at[axis];
            lo[axis] = Math.min(lo[axis], x);
            hi[axis] = Math.max(hi[axis], x);
            vertices[idx+axis] = x;
            vertices[idx+axis+3] = norm[i+axis];
          }
          vertices.set(properties,idx+6);
          if(tint)for(let axis=0;axis<3;axis++)vertices[idx+6+axis]*=tint[4*(i/3)+axis];
          if(tex){
            const j=2*(i/3);
            vertices[idx+14]=tex.uv[j];vertices[idx+15]=tex.uv[j+1];vertices[idx+16]=tex.layer;
          }
        }
        for (let i=0; i<indices.length; i+=3) {
          const a=indices[i]+base, b=indices[i+1]+base, c=indices[i+2]+base;
          guard(Math.max(a,b,c)<atPoint);
          triangles[cursor]=a; triangles[cursor+1]=b; triangles[cursor+2]=c;
          const j=cursor*2;
          lines[j]=a; lines[j+1]=b; lines[j+2]=b; lines[j+3]=c; lines[j+4]=c; lines[j+5]=a;
          cursor+=3;
        }
      }
      delete part.surfaces;
    }
    const center = lo.map((x,i) => (x+hi[i])/2);
    const span = lo.map((x,i) => hi[i]-x);
    guard(span.every(x => x>0 && Number.isFinite(x)) && cursor===total && pointCount===atPoint);
    return {id, parts, vertices, triangles, lines, center, span, stride,maps};
  }

  // Orthographic orbit about the visual centre. Keep the same framing on rotation.
  function rotation(yaw,pitch) {
    const c=Math.cos(yaw), s=Math.sin(yaw), a=Math.cos(pitch), b=Math.sin(pitch);
    return [c, b*s, -a*s, 0, a, b, s, -b*c, a*c];
  }
  function frame(span, rotation, w, h) {
    const extent = axis => span.reduce((v,d,i) => v + Math.abs(rotation[3*i+axis])*d, 0);
    const inset = Math.min(63, h*.21);
    const fit = Math.min(.91*w / extent(0), (h-2*inset) / extent(1));
    return [2*fit/w, 2*fit/h, -1.8/Math.hypot(...span)];
  }

  const vertexSource = `#version 300 es
  precision highp float;
  layout(location=0) in vec3 position;
  layout(location=1) in vec3 normal;
  layout(location=2) in vec3 base;
  layout(location=3) in vec2 surface;
  layout(location=4) in vec3 emission;
  layout(location=5) in vec3 grain;
  out vec3 texCoord;
  uniform mat3 view;
  uniform vec3 center;
  uniform vec3 scale;
  uniform vec2 pan;
  out vec3 N;
  out vec3 color;
  out vec2 material;
  out vec3 glow;
  void main() {
    vec3 p = view * (position-center) * scale;
    gl_Position = vec4(p.xy + pan,p.z,1.0);
    N=view*normal;
    color=base;
    material=surface;
    glow=emission;
    texCoord=grain;
  }`;
  const fragmentSource = `#version 300 es
  precision highp float;
  in vec3 N;
  in vec3 color;
  in vec2 material;
  in vec3 glow;
  in vec3 texCoord;
  uniform highp sampler2DArray finishes;
  uniform bool wire;
  uniform bool bright;
  out vec4 pixel;
  float sat(float v) { return clamp(v,0.0,1.0); }
  void main() {
    if (wire) {
      pixel=vec4(bright ? vec3(.08,.19,.24) : vec3(.56,.96,.89),1.0);
      return;
    }
    vec3 n=normalize(N);
    if (!gl_FrontFacing) n=-n;
    vec3 v=vec3(0.0,0.0,1.0);
    vec3 key=normalize(vec3(-.52,.83,.63));
    vec3 rim=normalize(vec3(.32,.71,-.68));
    vec3 fill=normalize(vec3(.95,-.05,.35));
    float metal=material.x, rough=clamp(material.y,.07,.99);
    vec3 paint=color;
    if(texCoord.z>.5) {
      vec3 dye=texture(finishes,vec3(texCoord.xy,texCoord.z-1.)).rgb;
      paint*=mix(dye/12.92,pow((dye+.055)/1.055,vec3(2.4)),step(vec3(.04045),dye));
    }
    vec3 f0=mix(vec3(.046),paint,metal);
    float fres=pow(1.0-sat(dot(n,v)),4.0);
    vec3 albedo=paint*(.58+.24*n.y+.98*sat(dot(n,key))+.32*sat(dot(n,fill)));
    albedo+=paint*vec3(.61,.88,1.15)*sat(dot(n,rim));
    vec3 r=reflect(-v,n);
    float highlight=pow(sat(dot(r,key)),mix(125.0,3.0,rough))*(2.7-rough);
    float stripe=pow(sat(1.0-abs(r.y-.52)*1.8),mix(8.0,1.2,rough));
    vec3 spec=f0*(highlight+.62*stripe+.14*sat(n.y+.35));
    spec+=mix(vec3(.35,.43,.48),vec3(.52,.68,.79),metal)*fres*(1.0-.5*rough);
    vec3 c=max(vec3(0.0),albedo+spec+glow*.70);
    c=c/(1.0+c*.44);
    c=pow(c,vec3(1.0/2.2));
    pixel=vec4(c,1.0);
  }`;

  function program(gl) {
    const p=gl.createProgram();
    for (const [type,source] of [[gl.VERTEX_SHADER,vertexSource],[gl.FRAGMENT_SHADER,fragmentSource]]) {
      const shader=gl.createShader(type);
      gl.shaderSource(shader,source);
      gl.compileShader(shader);
      if (!gl.getShaderParameter(shader,gl.COMPILE_STATUS)) throw Error(gl.getShaderInfoLog(shader));
      gl.attachShader(p,shader);
      gl.deleteShader(shader);
    }
    gl.linkProgram(p);
    if (!gl.getProgramParameter(p,gl.LINK_STATUS)) throw Error(gl.getProgramInfoLog(p));
    return p;
  }

  class Viewer {
    constructor(canvas) {
      this.canvas=canvas;
      this.gl=canvas.getContext('webgl2',{alpha:true,antialias:true,depth:true});
      if (!this.gl) throw Error('浏览器没有开启 WebGL 2，仍可查看渲染图或在 Blender 导入 GLB。');
      this.init();
      this.wire=false;
      this.bright=false;
      this.input();
      this.watch=new ResizeObserver(() => this.draw());
      this.watch.observe(canvas);
      canvas.addEventListener('webglcontextlost', e => {e.preventDefault();});
      canvas.addEventListener('webglcontextrestored', () => {
        this.init();
        if (this.mesh) this.load(this.mesh);
      });
    }
    init() {
      const gl=this.gl;
      this.program=program(gl);
      gl.useProgram(this.program);
      this.texture=null;
      gl.uniform1i(gl.getUniformLocation(this.program,'finishes'),6);
      this.u=Object.fromEntries(['view','center','scale','pan','wire','bright']
        .map(name => [name,gl.getUniformLocation(this.program,name)]));
      gl.clearColor(0,0,0,0);
      gl.enable(gl.DEPTH_TEST);
      gl.depthFunc(gl.LEQUAL);
      this.buffers=[];
    }
    clear() {
      if(this.texture)this.gl.deleteTexture(this.texture);
      this.texture=null;
      for (const buf of this.buffers) this.gl.deleteBuffer(buf);
      this.buffers=[];
      this.mesh=null;
      this.gl.clear(this.gl.COLOR_BUFFER_BIT | this.gl.DEPTH_BUFFER_BIT);
    }
    load(mesh) {
      this.clear();
      const gl=this.gl;
      this.mesh=mesh;
      this.texture=ArchiveSurfaces.upload(gl,mesh.maps);
      const make = (where,data) => {
        const b=gl.createBuffer();
        this.buffers.push(b);
        gl.bindBuffer(where,b);
        gl.bufferData(where,data,gl.STATIC_DRAW);
        return b;
      };
      make(gl.ARRAY_BUFFER,mesh.vertices);
      let offset=0;
      if(mesh.stride===14){
        gl.disableVertexAttribArray(5);
        gl.vertexAttrib3f(5,0,0,0);
      }
      (mesh.stride===14?[3,3,3,2,3]:[3,3,3,2,3,3]).forEach((size,ix) => {
        gl.enableVertexAttribArray(ix);
        gl.vertexAttribPointer(ix,size,gl.FLOAT,false,mesh.stride*4,offset*4);
        offset+=size;
      });
      this.tris=make(gl.ELEMENT_ARRAY_BUFFER,mesh.triangles);
      this.lines=make(gl.ELEMENT_ARRAY_BUFFER,mesh.lines);
      this.preset('reset');
    }
    preset(id) {
      const presets={front:[0,0],rear:[Math.PI,0],top:[0,Math.PI*.5],reset:[-.31,.19]};
      [this.yaw,this.pitch]=presets[id] || presets.reset;
      this.basis=rotation(this.yaw,this.pitch);
      this.pan=[0,0];
      this.zoom=1;
      this.draw();
    }
    // A peer can follow pointer, keyboard and preset changes without reloading GLBs.
    follow(other) {
      this.yaw=other.yaw;
      this.pitch=other.pitch;
      this.basis=other.basis.slice();
      this.pan=other.pan.slice();
      this.zoom=other.zoom;
      this.draw(false);
    }
    draw(broadcast=true) {
      if (!this.mesh || !this.canvas.clientWidth || !this.canvas.clientHeight || this.gl.isContextLost()) return;
      const gl=this.gl, mesh=this.mesh, c=this.canvas;
      const w=c.clientWidth, h=c.clientHeight, ratio=Math.min(root.devicePixelRatio || 1,2);
      if (Math.round(w*ratio)!==c.width || Math.round(h*ratio)!==c.height) {
        c.width=Math.round(w*ratio); c.height=Math.round(h*ratio);
      }
      gl.viewport(0,0,c.width,c.height);
      gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT);
      const f=frame(this.sharedSpan || mesh.span,this.basis,w,h);
      gl.uniformMatrix3fv(this.u.view,false,rotation(this.yaw,this.pitch));
      gl.uniform3fv(this.u.center,mesh.center);
      gl.uniform3f(this.u.scale,f[0]*this.zoom,f[1]*this.zoom,f[2]);
      gl.uniform2fv(this.u.pan,this.pan);
      gl.uniform1i(this.u.wire,this.wire?1:0);
      gl.uniform1i(this.u.bright,this.bright?1:0);
      gl.bindBuffer(gl.ELEMENT_ARRAY_BUFFER,this.wire ? this.lines : this.tris);
      const k=this.wire ? 2 : 1;
      for (const part of mesh.parts) {
        if (part.enabled) gl.drawElements(this.wire?gl.LINES:gl.TRIANGLES,part.count*k,gl.UNSIGNED_INT,part.start*4*k);
      }
      if (broadcast && this.peer?.mesh) this.peer.follow(this);
    }
    magnify(amount,x=0,y=0) {
      const zoom=clamp(this.zoom*amount,.34,7);
      this.pan=this.pan.map((p,i) => {
        const center=i===0?x:y;
        return center+(p-center)*zoom/this.zoom;
      });
      this.zoom=zoom;
      this.draw();
    }
    input() {
      const c=this.canvas, touch=new Map();
      const distance = () => {
        const [a,b]=touch.values();
        return a && b ? Math.max(1,Math.hypot(a.x-b.x,a.y-b.y)) : 1;
      };
      c.addEventListener('pointerdown',e => {
        c.focus({preventScroll:true});
        c.setPointerCapture(e.pointerId);
        touch.set(e.pointerId,{x:e.clientX,y:e.clientY,pan:e.shiftKey||e.button!==0});
      });
      c.addEventListener('pointermove',e => {
        const p=touch.get(e.pointerId);
        if (!p || !this.mesh) return;
        const dx=e.clientX-p.x, dy=e.clientY-p.y, start=distance();
        p.x=e.clientX;
        p.y=e.clientY;
        if (touch.size>1 || p.pan || e.shiftKey) {
          this.pan[0]+=2*dx/c.clientWidth/touch.size;
          this.pan[1]-=2*dy/c.clientHeight/touch.size;
          if (touch.size>1) this.magnify(distance()/start);
        } else {
          this.yaw+=dx*.008;
          this.pitch+=dy*.008;
        }
        this.draw();
      });
      for (const event of ['pointerup','pointercancel','lostpointercapture']) {
        c.addEventListener(event,e => touch.delete(e.pointerId));
      }
      c.addEventListener('contextmenu',e => e.preventDefault());
      c.addEventListener('dblclick',() => this.preset('reset'));
      c.addEventListener('wheel',e => {
        e.preventDefault();
        if (!this.mesh) return;
        const box=c.getBoundingClientRect();
        const d=(e.deltaMode ? 22 : 1)*e.deltaY;
        this.magnify(Math.exp(-.0014*clamp(d,-400,400)),
          (e.clientX-box.left)*2/box.width-1,1-(e.clientY-box.top)*2/box.height);
      },{passive:false});
      c.addEventListener('keydown',e => {
        if (!this.mesh) return;
        switch(e.key) {
          case '0':this.preset('reset');break;
          case '=':case '+':this.magnify(1.24);break;
          case '-':case '_':this.magnify(1/1.24);break;
          case 'a':case 'A':this.yaw-=.16;break;
          case 'd':case 'D':this.yaw+=.16;break;
          case 'w':case 'W':this.pitch-=.16;break;
          case 's':case 'S':this.pitch+=.16;break;
          default:return;
        }
        e.preventDefault();
        this.draw();
      });
    }
  }
  root.ArmoryView={parse,rotation,frame,vertexSource,fragmentSource,Viewer};
})(globalThis);

// Verify the real geometry adapter on every generated model. No npm dependencies.
'use strict';
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');
const zlib = require('node:zlib');
const directory = path.resolve(__dirname,'..');
require('../web/surfaces.js');
require('../web/viewer.js');
const {parse,rotation,frame} = globalThis.ArmoryView;
const page = process.argv[2] || path.join(directory,'index.html');
const m = readFileSync(page,'utf8').match(/<script type="application\/json" id="data">(.*?)<\/script>/s);
assert(m);
const {rows,mode,pics,groups,embedded={}}=JSON.parse(m[1]);
const sum={files:0,parts:0,pointCount:0,triangles:0,images:0};
const raw = data => data.buffer.slice(data.byteOffset, data.byteOffset+data.byteLength);
const hash = data => crypto.createHash('sha256').update(data).digest('hex');
for (const r of rows) {
  const base=r.fileRoot||'';
  if (base) assert.equal(base,'editions/02/arms/');
  const bytes = readFileSync(path.join(directory,base,'glb',r.id+'.glb'));
  if(embedded[r.id]){
    assert.equal(mode,'single');
    assert.equal(zlib.gunzipSync(Buffer.from(embedded[r.id],'base64')).compare(bytes),0,r.id);
  }
  assert.equal(hash(bytes),r.sha256);
  assert.equal(bytes.length,r.bytes);
  if(mode==='project') {
    for (const relative of (base?[base+'studio/'+r.studio,base+'action/'+r.id+'.blend',base+'equipped/'+r.id+'.blend']:
        ['studio/'+r.chapter+'/'+r.studio, 'library/'+r.chapter+'.blend', 'complete/Archive16.blend'])) {
      assert(require('node:fs').statSync(path.join(path.dirname(page),relative)).size>8000,relative);
    }
  }
  if (mode==='packed') {
    const script=readFileSync(path.join(path.dirname(page),'models',r.id+'.js'),'utf8');
    const match=script.match(/^globalThis\.receiveArchiveModel\("([A-Z]\d{3})","([a-zA-Z0-9+/=]+)"\)\n?$/);
    assert(match);
    assert.equal(match[1],r.id);
    const unpacked=zlib.gunzipSync(Buffer.from(match[2],'base64'));
    assert.equal(unpacked.compare(bytes),0,r.id);
  }
  const cover=mode==='project' ? readFileSync(path.join(path.dirname(page),pics[r.id]||'renders/'+r.id+'.webp')) :
    Buffer.from(pics[r.id].split(',')[1],'base64');
  assert.equal(cover.toString('ascii',8,12),'WEBP');
  sum.images++;
  if (!sum.files) assert.throws(()=>parse(raw(bytes),'BAD'));
  const mesh=parse(raw(bytes),r.id);
  assert.equal(mesh.parts.length,r.parts,r.id);
  assert.equal(mesh.triangles.length,r.triangles*3,r.id);
  assert.equal(mesh.lines.length,r.triangles*6,r.id);
  assert.equal(mesh.parts.reduce((i,p)=>i+p.count,0),mesh.triangles.length);
  assert(mesh.parts.every(p=>p.label && p.enabled));
  const n=mesh.vertices.length/mesh.stride;
  for (const x of mesh.vertices) assert(Number.isFinite(x));
  for (const ix of mesh.lines) assert(ix<n);
  const variants=[[0,0],[Math.PI,0],[0,Math.PI/2],[-.31,.19]];
  for (const pose of variants) {
    const view=rotation(...pose);
    for (const [w,h] of [[372,310],[820,547]]) {
      const scale=frame(mesh.span,view,w,h);
      for (let i=0;i<3;i++) {
        const mag=mesh.span.reduce((x,s,j)=>x+Math.abs(s*view[j*3+i]*scale[i]),0);
        assert(mag>0 && mag<2,r.id+' projection');
      }
    }
  }
  assert.equal(r.chapter.slice(0,2),String(groups.indexOf(r.group)+1).padStart(2,'0'));
  sum.parts+=mesh.parts.length;
  sum.pointCount+=n;
  sum.triangles+=r.triangles;
  sum.files++;
  if (sum.files%50===0) console.log('MODELS',sum.files);
}
assert.equal(new Set(rows.map(r=>r.id)).size,rows.length);
assert(rows.length > 0);
console.log('VIEWER_OK',mode,sum);

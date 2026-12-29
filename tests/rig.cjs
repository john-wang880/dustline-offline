/* Generate a binary stream of independently evaluated browser samples.
 * Driven by tests/stage_read.py; stdout is reserved for pose data. */
'use strict';
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const {once}=require('node:events');
const ROOT=path.join(__dirname,'..');
require('../web/surfaces.js');
require('../web/stage/rig.js');
const R=globalThis.ArchiveRig;
const get=k=>JSON.parse(fs.readFileSync(path.join(ROOT,'catalog',k+'.json'),'utf8'));
const camera=get('lenses'),tracks=get('follow');
const off={yaw:0,pitch:0,zoom:1,panX:0,panY:0};
async function output(){
 for(const code of process.argv.slice(2)){
   assert(/^[A-Z]\d{3}$/.test(code));
   const file=path.join(ROOT,'PV'.includes(code[0])?'repertory':'playback',code+'.glb');
   const buffer=fs.readFileSync(file),rig=R.rig(buffer.buffer.slice(buffer.byteOffset,buffer.byteOffset+buffer.byteLength),code);
   const item={camera:camera[code],tracks:R.track(tracks[code].frames)};
   assert.equal(item.tracks.length,13*rig.count);
   const v=rig.geo.v;
   for(let j=0;j<v.length;j+=25){
     const w=v[j+14]+v[j+15]+v[j+16]+v[j+17];
     assert(Math.abs(w-1)<.0005);
     for(let k=0;k<4;k++)assert(v[j+18+k]>=0&&v[j+18+k]<rig.total);
   }
   for(const ibo of [rig.geo.solids,rig.geo.alpha])for(let k=0;k<ibo.length;k++)assert(ibo[k]<rig.geo.vertices);
   const bytes=new Float32Array(rig.count*(rig.total*16+1));let pos=0;
   for(let i=0;i<rig.count;i++){
     const {bank,opacity}=rig.update(i);
     bytes.set(bank,pos);pos+=bank.length;bytes[pos++]=opacity;
     const lens=R.poseView(item,i,0,1.32,off);
     assert(lens.height>.15&&lens.matrix.every(Number.isFinite));
   }
   for(let j=1;j<=item.camera.lenses.length;j++)for(const ratio of [.72,1.3333,1.7778,2.1]){
     const view=R.poseView(item,item.camera.reference-1,j,ratio,off);
     assert(view.matrix.every(Number.isFinite));
   }
   const info=new Uint32Array([rig.count,rig.total,rig.geo.vertices,rig.geo.triangles]);
   for(const b of [Buffer.from(info.buffer),Buffer.from(bytes.buffer)]){
     if(!process.stdout.write(b))await once(process.stdout,'drain');
   }
 }
}
output().catch(e=>{console.error(e);process.exitCode=1});

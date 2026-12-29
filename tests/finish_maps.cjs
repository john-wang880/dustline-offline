/* Compare each static model to the animated texture set, including vertex colours.
 * A user-supplied file may have a different ID, an invalid image extent, or a URI.
 * The archive loader must reject these before touching WebGL or any external path. */
'use strict';
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
require('../web/surfaces.js');
require('../web/viewer.js');
require('../web/stage/rig.js');
const dir=process.argv[2]||path.resolve(__dirname,'../editions/02/arms');
const ids=process.argv[3]?.split(',')||fs.readdirSync(path.join(dir,'reports')).filter(f=>/^[A-F][0-9]{3}\.json$/.test(f)).map(f=>f.slice(0,4));
assert(ids.length>0);
function bytes(file,id){
  const b=fs.readFileSync(path.join(dir,file,id+'.glb'));
  return b.buffer.slice(b.byteOffset,b.byteOffset+b.byteLength);
}
let textures=0,regions=0,vertices=0;
for(const uid of ids){
  const raw=bytes('glb',uid);
  const mesh=ArmoryView.parse(raw,uid),{maps}=mesh;
  const rig=ArchiveRig.rig(bytes('playback',uid),uid);
  assert.equal(maps.encoded.length,rig.geo.maps.encoded.length);
  assert.equal(mesh.stride,maps.encoded.length?17:14);
  // Blender can number the same maps differently if a rig has other materials.
  const digests=images=>images.map(x=>x.extent+':'+require('node:crypto').createHash('sha256').update(x.png).digest('hex')).sort();
  assert.deepEqual(digests(maps.encoded),digests(rig.geo.maps.encoded));
  const n=new DataView(raw).getUint32(12,true);
  const doc=JSON.parse(new TextDecoder().decode(new Uint8Array(raw,20,n)));
  const test=change=>{
    const copy=structuredClone(doc);
    change(copy);
    assert.throws(()=>ArchiveSurfaces.read(copy,raw,n+28),/纹理/);
  };
  test(data=>data.buffers[0].uri='external.bin');
  if(maps.encoded.length){
    test(data=>data.images[0].uri='external.png');
    test(data=>data.images[0].mimeType='image/jpeg');
    test(data=>data.bufferViews[data.images[0].bufferView].byteOffset=raw.byteLength);
    test(data=>data.textures[0].source=10000);
    const bad=raw.slice(0);
    new DataView(bad).setUint32(maps.encoded[0].png.byteOffset+16,128*1024,false);
    assert.throws(()=>ArmoryView.parse(bad,uid),/纹理/);
    const byLayer=new Set(),layers=new Set();
    for(let i=0;i<mesh.vertices.length;i+=mesh.stride){
      const layer=mesh.vertices[i+16];
      if(layer===0)continue;
      vertices++;layers.add(layer);
      assert(Number.isInteger(layer)&&layer>0&&layer<=maps.encoded.length);
      assert(Number.isFinite(mesh.vertices[i+14])&&Number.isFinite(mesh.vertices[i+15]));
    }
    for(let i=2;i<rig.geo.texCoords.length;i+=3){
      const layer=rig.geo.texCoords[i];
      if(layer)byLayer.add(layer);
    }
    assert.deepEqual(layers,byLayer);
    assert.equal(layers.size,maps.encoded.length);
  }
  textures+=maps.encoded.length;regions+=mesh.parts.length;
}
console.log('GLB_MAPS_OK',ids.length,'items',regions,'parts',textures,'maps',vertices,'mapped vertices');

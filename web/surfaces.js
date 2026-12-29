/* A small, local-only subset of glTF. Only the packed RGB PNGs used by the
   optional finish studies are accepted. A file can never supply a URL. */
(() => {
  'use strict';
  const guard=ok=>{if(!ok)throw Error('纹理数据与模型目录不符。')};
  function read(doc,buffer,base){
    guard(doc.buffers?.length===1&&doc.buffers[0].uri===undefined);
    const limit=doc.buffers[0].byteLength;
    guard(Number.isSafeInteger(limit)&&limit>0&&base+limit<=buffer.byteLength&&buffer.byteLength-base-limit<=3);
    const images=doc.images||[],textures=doc.textures||[];
    guard(images.length<=8&&images.length===textures.length);
    const encoded=images.map(image=>{
      guard(image.uri===undefined&&image.mimeType==='image/png'&&Number.isInteger(image.bufferView));
      const view=doc.bufferViews[image.bufferView];
      guard(view&&view.buffer===0&&!view.byteStride);
      const offset=view.byteOffset??0,size=view.byteLength;
      guard(Number.isSafeInteger(offset)&&offset>=0&&Number.isSafeInteger(size)&&size>=57&&size<=4194304&&offset+size<=limit);
      const png=new DataView(buffer,base+offset,size);
      guard(png.getUint32(0)===0x89504e47&&png.getUint32(4)===0x0d0a1a0a&&png.getUint32(8)===13&&png.getUint32(12)===0x49484452);
      const extent=png.getUint32(16);
      guard([128,256,512,1024].includes(extent)&&png.getUint32(20)===extent);
      guard(png.getUint8(24)===8&&png.getUint8(25)===2&&png.getUint32(size-8)===0x49454e44);
      return {extent,png:new Uint8Array(buffer,base+offset,size)};
    });
    for(const texture of textures){
      guard(texture.sampler===undefined&&Number.isInteger(texture.source)&&encoded[texture.source]);
    }
    return {encoded,size:Math.max(1,...encoded.map(v=>v.extent))};
  }
  // Zero in the third texture coordinate means untextured. Indices start at one.
  function surface(doc,part,readAccessor,count){
    const map=doc.materials[part.material].pbrMetallicRoughness?.baseColorTexture;
    if(!map)return null;
    const set=map.texCoord??0;
    guard((set===0||set===1)&&Number.isInteger(map.index)&&doc.textures?.[map.index]);
    const key=part.attributes['TEXCOORD_'+set];
    guard(key!=null&&doc.accessors[key]?.type==='VEC2');
    const uv=readAccessor(key,2);
    guard(uv.length===count*2);
    for(const x of uv)guard(Number.isFinite(x)&&Math.abs(x)<10000);
    return {layer:1+doc.textures[map.index].source,uv};
  }
  async function prepare(maps){
    if(!maps.encoded.length||maps.pixels)return;
    const n=maps.size;
    const pixels=await Promise.all(maps.encoded.map(async data=>{
      const bitmap=await createImageBitmap(new Blob([data.png],{type:'image/png'}),
        {colorSpaceConversion:'none',premultiplyAlpha:'none'});
      try {
        guard(bitmap.width===data.extent&&bitmap.height===data.extent);
        const c=document.createElement('canvas');
        c.width=c.height=n;
        const ctx=c.getContext('2d',{alpha:false});
        ctx.imageSmoothingEnabled=true;ctx.imageSmoothingQuality='high';
        ctx.drawImage(bitmap,0,0,n,n);
        return new Uint8Array(ctx.getImageData(0,0,n,n).data.buffer);
      } finally {bitmap.close()}
    }));
    maps.pixels=pixels;
  }
  function upload(gl,maps,unit=6) {
    const n=maps.size,planes=maps.pixels||[new Uint8Array([255,255,255,255])];
    guard(!maps.encoded.length||maps.pixels?.length===maps.encoded.length);
    const target=gl.TEXTURE_2D_ARRAY,t=gl.createTexture();
    gl.activeTexture(gl.TEXTURE0+unit);gl.bindTexture(target,t);
    // The shader converts the authored sRGB tints into the material's linear space.
    gl.texStorage3D(target,1+Math.log2(n),gl.RGBA8,n,n,planes.length);
    planes.forEach((pixels,i)=>gl.texSubImage3D(target,0,0,0,i,n,n,1,gl.RGBA,gl.UNSIGNED_BYTE,pixels));
    gl.texParameteri(target,gl.TEXTURE_MAG_FILTER,gl.LINEAR);
    gl.texParameteri(target,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);
    gl.texParameteri(target,gl.TEXTURE_WRAP_S,gl.REPEAT);
    gl.texParameteri(target,gl.TEXTURE_WRAP_T,gl.REPEAT);
    gl.generateMipmap(target);gl.activeTexture(gl.TEXTURE0);
    return t;
  }
  globalThis.ArchiveSurfaces={read,surface,prepare,upload};
})();

"""Audit the assembled binary glTF, including the vertex and index buffers.

Requires NumPy. Optional --compare checks the counts measured in the .blend
read-back pass. Both checks operate on delivered files.
"""
from pathlib import Path
from collections import Counter
import json, argparse, csv, struct, hashlib, sys
import numpy as np

ROOT=Path(__file__).resolve().parents[1]
TYPES={5126:'<f4',5125:'<u4',5123:'<u2',5121:'u1'}
WIDTH={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}
def rows(path):
    with path.open(encoding='utf-8-sig') as f:
        return {r['id']:r for r in csv.DictReader(f)}

def load_glb(path):
    raw=path.read_bytes()
    assert struct.unpack_from('<4sII',raw)==(b'glTF',2,len(raw)) and len(raw)%4==0,path
    n,kind=struct.unpack_from('<I4s',raw,12)
    assert kind==b'JSON' and n%4==0,path
    doc=json.loads(raw[20:20+n])
    size,kind=struct.unpack_from('<I4s',raw,20+n)
    assert kind==b'BIN\0' and n+28+size==len(raw),path
    assert len(doc['buffers'])==1 and 0<=size-doc['buffers'][0]['byteLength']<=3,path
    assert not any('uri' in obj for group in ('buffers','images') for obj in doc.get(group,[])),path
    assert not any(doc.get(k) for k in ['skins','animations','cameras','extensionsRequired']),path
    assert doc['asset']['version']=='2.0'
    return doc,memoryview(raw)[28+n:]

def audit(path,r,reference=None):
    doc,blob=load_glb(path)
    uid=path.stem
    meshes=doc['meshes']
    materials=doc['materials']
    used=set()
    assert len(doc['scenes'])==1 and len(doc['scenes'][0]['nodes'])==1,uid
    def read(n):
        attr=doc['accessors'][n]
        view=doc['bufferViews'][attr['bufferView']]
        assert 'sparse' not in attr and view['buffer']==0
        dtype=np.dtype(TYPES[attr['componentType']])
        width=WIDTH[attr['type']]
        stride=view.get('byteStride',dtype.itemsize*width)
        offset=view.get('byteOffset',0)+attr.get('byteOffset',0)
        assert offset%int(dtype.itemsize)==0 and attr['count']>0
        assert attr.get('byteOffset',0)+(attr['count']-1)*stride+width*dtype.itemsize<=view['byteLength'],uid
        assert view.get('byteOffset',0)+view['byteLength']<=len(blob),uid
        return np.ndarray(buffer=blob,dtype=dtype,shape=(attr['count'],width),offset=offset,strides=(stride,dtype.itemsize))
    tx={}
    seen=set()
    def walk(n,at):
        assert n not in seen,uid
        seen.add(n)
        node=doc['nodes'][n]
        assert not any(k in node for k in ['matrix','rotation','scale']),uid
        pos=at+np.asarray(node.get('translation',[0.,0.,0.]))
        assert np.isfinite(pos).all()
        if 'mesh' in node:
            assert node['mesh'] not in tx and node['extras']['目录编号']==uid
            assert node['extras']['部件'] and node['extras']['实体数']>0
            tx[node['mesh']]=pos
        for child in node.get('children',[]):walk(child,pos)
    top=doc['scenes'][0]['nodes'][0]
    extras=doc['nodes'][top]['extras']
    assert all(extras[k]==v for k,v in r.items()),uid
    walk(top,np.zeros(3))
    assert len(seen)==len(doc['nodes']) and set(tx)==set(range(len(meshes)))
    lo=np.full(3,np.inf)
    hi=-lo
    tris=points=zero=0
    for idx,mesh in enumerate(meshes):
        assert mesh['primitives'] and mesh['name'].startswith(uid)
        for primitive in mesh['primitives']:
            assert primitive.get('mode',4)==4,uid
            att=primitive['attributes']
            verts,normal,uv=(read(att[k]) for k in ('POSITION','NORMAL','TEXCOORD_0'))
            assert np.isfinite(verts).all() and len(verts)==len(normal)==len(uv)
            norm=np.einsum('ij,ij->i',normal,normal)
            assert np.isfinite(norm).all() and np.allclose(norm,1,rtol=2e-4),(uid,norm.min(),norm.max())
            assert -1e-5<=uv.min()<=uv.max()<=1.00001,uid
            a=doc['accessors'][att['POSITION']]
            minimum,maximum=verts.min(0),verts.max(0)
            assert np.allclose(a['min'],minimum) and np.allclose(a['max'],maximum)
            lo=np.minimum(lo,minimum+tx[idx])
            hi=np.maximum(hi,maximum+tx[idx])
            tri=read(primitive['indices']).reshape(-1,3)
            assert tri.dtype.kind=='u' and tri.max()<len(verts),uid
            assert 0<=primitive['material']<len(materials)
            used.add(primitive['material'])
            p,q,s=verts[tri].astype(np.float64).transpose((1,0,2))
            cross=np.cross(q-p,s-p)
            zero+=int((np.einsum('ij,ij->i',cross,cross)==0).sum())
            tris+=len(tri)
            points+=len(verts)
    assert np.allclose(hi-lo,np.asarray(extras['原始包围盒'])[[0,2,1]],atol=2e-5),uid
    assert len(used)==len(materials)>=2
    if reference:
        for k,value in [('parts',len(meshes)),('triangles',tris),('materials',len(materials))]:
            assert value==int(reference[k]),(uid,k,value,reference[k])
    return {'id':uid,'name':r['name'],'parts':len(meshes),'materials':len(materials),'points':points,'triangles':tris,
            'zero_area':zero,'bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()}

def main():
    p=argparse.ArgumentParser()
    p.add_argument('directory',nargs='?',type=Path,default=ROOT/'glb')
    p.add_argument('--compare',type=Path)
    p.add_argument('--out',type=Path)
    p.add_argument('--partial',action='store_true')
    args=p.parse_args()
    refs=rows(args.compare) if args.compare else {}
    cats=rows(ROOT/'catalog/armory.csv')
    files=sorted(f for f in args.directory.glob('*.glb') if not f.name.startswith('.'))
    assert len(files)>0
    if not args.partial:
        assert {f.stem for f in files}==set(cats)
        if args.compare:assert set(refs)==set(cats)
    output=[]
    for path in files:
        result=audit(path,cats[path.stem],refs.get(path.stem))
        if result['zero_area']:print('ZERO',path.name,result['zero_area'])
        output.append(result)
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.DictWriter(f,fieldnames=output[0],lineterminator='\n')
            w.writeheader()
            w.writerows(output)
    print('GLB',len(files),{k:sum(i[k] for i in output) for k in ('parts','points','triangles','zero_area','bytes')})
    assert not any(i['zero_area'] for i in output)
if __name__=='__main__':main()

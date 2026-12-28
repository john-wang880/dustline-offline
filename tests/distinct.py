"""Identify repeated surface layouts or identical material assignments.

Strip file metadata, names, hierarchy, pivots, UV splits, primitive ordering
and triangle winding. Compare world-space triangles quantized to 1e-5 artwork
units. A common geometry signature is fine for distinct finishes.
"""
from collections import defaultdict
from pathlib import Path
from hashlib import sha256
import argparse, csv, json
import numpy as np
from glb_check import ROOT, load_glb, TYPES, WIDTH, rows

def as_bytes(array):
    return np.ascontiguousarray(array).view(np.dtype((np.void, array.dtype.itemsize*array.shape[-1]))).reshape(-1)

def signatures(path):
    doc,blob=load_glb(path)
    def acc(idx):
        attr=doc['accessors'][idx]
        view=doc['bufferViews'][attr['bufferView']]
        width=WIDTH[attr['type']]
        dtype=np.dtype(TYPES[attr['componentType']])
        return np.ndarray(buffer=blob,dtype=dtype,shape=(attr['count'],width),
                          offset=attr.get('byteOffset',0)+view.get('byteOffset',0),
                          strides=(view.get('byteStride',dtype.itemsize*width),dtype.itemsize))
    materials=[]
    for m in doc['materials']:
        payload={k:v for k,v in m.items() if k not in ('name','extras')}
        serialized=json.dumps(payload,sort_keys=True,separators=(',',':'))
        materials.append(sha256(serialized.encode()).digest()[:16])
    triangles=[]
    assignments=[]
    def append(n,position):
        node=doc['nodes'][n]
        assert not set(node).intersection(['matrix','rotation','scale'])
        position=position+node.get('translation',[0,0,0])
        if 'mesh' in node:
            for prim in doc['meshes'][node['mesh']]['primitives']:
                p=acc(prim['attributes']['POSITION']).astype(np.float64)+position
                index=acc(prim['indices']).reshape(-1,3)
                triangles.append(np.rint(p*1e5).astype('<i4')[index].reshape(-1,3))
                assignments.append(np.full(index.shape[0],materials[prim['material']],dtype='V16'))
        for i in node.get('children',[]):append(i,position)
    for n in doc['scenes'][0]['nodes']:append(n,np.zeros(3,dtype=np.float64))
    # Canonical numbering follows sorted world coordinates, independent of GLB order.
    cloud,inds=np.unique(as_bytes(np.concatenate(triangles)),return_inverse=True)
    indices=np.sort(inds.reshape(-1,3).astype('<u4'),axis=1)
    plain=sha256(cloud.tobytes())
    coated=plain.copy()
    plain.update(np.sort(as_bytes(indices)).tobytes())
    table=np.column_stack((indices,np.concatenate(assignments).view('<u4').reshape(-1,4)))
    coated.update(np.sort(as_bytes(table)).tobytes())
    return plain.hexdigest(),coated.hexdigest()

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('directory',type=Path,nargs='?',default=ROOT/'glb')
    p.add_argument('--out',type=Path)
    args=p.parse_args()
    items=rows(ROOT/'catalog/armory.csv')
    geom=defaultdict(list)
    art=defaultdict(list)
    results={}
    assert {p.stem for p in args.directory.glob('*.glb')}==set(items)
    for uid in sorted(items):
        raw,paint=signatures(args.directory/(uid+'.glb'))
        geom[raw].append(uid)
        art[paint].append(uid)
        results[uid]=(raw,paint)
        if len(results)%40==0:print('COMPARED',len(results),flush=True)
    if args.out:
        with args.out.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.writer(f,lineterminator='\n')
            w.writerow(['id','name','same_layout','geometry_sha256','appearance_sha256'])
            for uid,(raw,paint) in results.items():
                peers=[k for k in geom[raw] if k!=uid]
                w.writerow([uid,items[uid]['name'],'|'.join(peers),raw,paint])
    for ids in geom.values():
        if len(ids)>1:print('SAME LAYOUT',','.join(ids))
    print('DISTINCT',len(results),'files',len(geom),'layouts',len(art),'with material')
    repeats=[ids for ids in art.values() if len(ids)>1]
    if repeats:raise ValueError('Duplicate triangles and materials: '+str(repeats))

if __name__=='__main__':main()

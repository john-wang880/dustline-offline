"""Read both native scenes and verify every exported transform against them."""
import argparse
import json
from pathlib import Path
import struct
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Quaternion, Vector

sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parent))
from register import ROOT,META,filenames,sha

AXIS=Matrix(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
WIDTH={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}


def read_glb(path):
    data=path.read_bytes()
    magic,version,size,jlen,jtag=struct.unpack_from('<4sIII4s',data)
    assert (magic,version,size,jtag)==(b'glTF',2,len(data),b'JSON')
    doc=json.loads(data[20:20+jlen])
    length,tag=struct.unpack_from('<I4s',data,20+jlen)
    buf=memoryview(data)[28+jlen:]
    assert tag==b'BIN\0' and len(buf)==length
    assert 'uri' not in doc['buffers'][0] and not doc.get('cameras')
    def accessor(i):
        src=doc['accessors'][i]
        assert src['componentType']==5126
        view=doc['bufferViews'][src['bufferView']]
        n=WIDTH[src['type']]
        position=view.get('byteOffset',0)+src.get('byteOffset',0)
        out=np.ndarray((src['count'],n),dtype='<f4',buffer=buf,offset=position,
                       strides=(view.get('byteStride',4*n),4))
        assert np.isfinite(out).all()
        return out
    return doc,accessor


def tracks(doc,accessor,motion):
    animations=doc.get('animations',[])
    assert len(animations)==int(motion)
    keys={}
    if not motion:return keys
    clip=animations[0]
    assert clip['name']=='Preview'
    for channel in clip['channels']:
        target=channel['target']
        sample=clip['samplers'][channel['sampler']]
        times=accessor(sample['input'])[:,0]
        values=accessor(sample['output'])
        assert len(times)==len(values)
        if len(times)==48:
            assert np.allclose(times,np.arange(48)/24,atol=1e-6)
        else:
            assert np.allclose(values,values[0],atol=1e-6)
            values=np.repeat(values[:1],48,axis=0)
        keys[(target['node'],target['path'])]=values
    assert len(keys)>=3
    return keys


def check_model(uid,base,motion):
    files=filenames(uid)
    native,portable=[base/files[int(motion)*2+i] for i in range(2)]
    doc,accessor=read_glb(portable)
    data=tracks(doc,accessor,motion)
    bpy.ops.wm.open_mainfile(filepath=str(native),load_ui=False,use_scripts=False)
    scene=bpy.context.scene
    assert not list(bpy.data.libraries)
    assert not [im for im in bpy.data.images if im.source=='FILE' and not im.packed_file and im.filepath]
    if uid=='E049':
        assert scene.use_nodes and any(n.type=='R_LAYERS' for n in scene.node_tree.nodes)
        assert not any(n.type=='IMAGE' for n in scene.node_tree.nodes)
    assert scene['模型编号']==uid and scene.render.fps==24
    assert scene.camera and scene.render.film_transparent
    assert len([o for o in scene.objects if o.type=='CAMERA'])==5
    assert scene.frame_current==(17 if motion else 1)
    if motion:assert (scene.frame_start,scene.frame_end)==(1,48)
    coll=next(c for c in bpy.data.collections if c.asset_data)
    assert coll.preview and min(coll.preview.image_size)>0
    assert len(coll.children)==1+int(motion)
    assert len(doc['scenes'])==1
    glroot=doc['nodes'][doc['scenes'][0]['nodes'][0]]
    assert glroot['extras']['id']==uid
    root=scene.objects[glroot['name']]
    assert root.type=='EMPTY' and root.location.length<1e-6
    assert (root.scale-Vector((1,1,1))).length<1e-6
    idx={node['name']:i for i,node in enumerate(doc['nodes']) if 'mesh' in node}
    objects={obj.name:obj for obj in coll.all_objects if obj.type=='MESH'}
    assert objects.keys()==idx.keys() and set(idx.values())==set(glroot['children'])
    triangles=vertices=paths=0
    for name,obj in objects.items():
        assert obj.parent==root
        assert bool(obj.animation_data)==any(node==idx[name] for node,_ in data)
        mesh=obj.data
        assert len(mesh.materials)>0 and mesh.uv_layers.active
        bm=bmesh.new()
        bm.from_mesh(mesh)
        assert all(e.is_manifold and e.is_contiguous for e in bm.edges),name
        assert min(f.calc_area() for f in bm.faces)>1e-13,name
        bm.free()
        uv=np.empty(2*len(mesh.loops),np.float32)
        mesh.uv_layers.active.data.foreach_get('uv',uv)
        assert np.isfinite(uv).all() and uv.min()>=-1e-5 and uv.max()<=1.00001,name
        triangles+=len(mesh.loop_triangles)
        vertices+=len(mesh.vertices)
        glmesh=doc['meshes'][doc['nodes'][idx[name]]['mesh']]
        tri=0
        for primitive in glmesh['primitives']:
            attrs=primitive['attributes']
            assert {'POSITION','NORMAL','TEXCOORD_0'}<=attrs.keys()
            assert primitive.get('mode',4)==4
            tri+=doc['accessors'][primitive['indices']]['count']//3
        assert tri==len(mesh.loop_triangles),(name,tri,len(mesh.loop_triangles))
    worst=closure=0.
    first={}
    for frame in range(48 if motion else 1):
        scene.frame_set(frame+1)
        for name,obj in objects.items():
            i=idx[name]
            def pose(key,default):
                if (i,key) in data:return data[i,key][frame]
                return doc['nodes'][i].get(key,default)
            x,y,z,w=pose('rotation',(0,0,0,1))
            matrix=Matrix.LocRotScale(Vector(pose('translation',(0,0,0))),
                Quaternion((w,x,y,z)),Vector(pose('scale',(1,1,1))))
            expected=AXIS@obj.matrix_local@AXIS.transposed()
            delta=float(np.abs(np.asarray(matrix)-np.asarray(expected)).max())
            worst=max(worst,delta)
            if frame==0:first[name]=np.asarray(matrix)
            if frame==47:
                closure=max(closure,float(np.abs(np.asarray(matrix)-first[name]).max()))
            paths+=1
            assert delta<1e-5,(name,frame,delta)
    assert closure<1e-5,(uid,closure)
    return {'id':uid,'mode':'FX' if motion else 'static','objects':len(objects),
            'materials':len(doc['materials']),'triangles':triangles,'vertices':vertices,
            'channels':len(data),'sampled_frames':48 if motion else 1,'transforms':paths,
            'max_transform_error':round(worst,10),'loop_error':round(closure,10),
            'blend_sha256':sha(native),'glb_sha256':sha(portable)}


if __name__=='__main__':
    parser=argparse.ArgumentParser()
    parser.add_argument('--only',default=','.join(META))
    parser.add_argument('--base',type=Path,default=ROOT)
    parser.add_argument('--report',type=Path)
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    rows=[]
    for uid in args.only.split(','):
        for motion in (False,True):
            row=check_model(uid,args.base.resolve(),motion)
            print('ANNEX_CHECK',row,flush=True)
            rows.append(row)
    if args.report:
        args.report.write_text(json.dumps(rows,indent=2,ensure_ascii=False)+'\n',encoding='utf-8')

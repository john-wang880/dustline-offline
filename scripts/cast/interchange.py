"""Portable glTF scene with baked animation. Copy slices by accessor, not mesh."""
from pathlib import Path
import json,struct,bpy,os,sys
from .form import *
def parse(path):
    with Path(path).open('rb') as src:
        magic,version,total,jlen,jtag=struct.unpack('<4sIII4s',src.read(20))
        assert magic==b'glTF' and version==2 and jtag==b'JSON'
        gltf=json.loads(src.read(jlen))
        blen,btag=struct.unpack('<I4s',src.read(8))
        buf=bytearray(src.read())
        assert btag==b'BIN\0' and len(buf)==blen and blen+jlen+28==total
    return gltf,buf
def write(path,d,buf):
    d['buffers'][0]['byteLength']=len(buf)
    spec=json.dumps(d,ensure_ascii=False,separators=(',',':')).encode('utf-8')
    spec+=b' '*(-len(spec)%4)
    buf+=b'\0'*(-len(buf)%4)
    with path.open('wb') as dest:
        dest.write(struct.pack('<4sIII4s',b'glTF',2,28+len(spec)+len(buf),len(spec),b'JSON'))
        dest.write(spec);dest.write(struct.pack('<I4s',len(buf),b'BIN\0'));dest.write(buf)
def slices(doc,buf,segments):
    """Linear 24 fps curves share one data region across named animation takes."""
    animations=doc['animations']
    assert len(animations)==1,len(animations)
    base=animations[0];base['name']='Preview'
    ac=doc['accessors'];views=doc['bufferViews']
    def seconds(a):
        v=views[a['bufferView']]
        assert a['componentType']==5126 and a['type']=='SCALAR' and v.get('byteStride',4)==4
        return list(struct.unpack_from('<%df'%a['count'],buf,v.get('byteOffset',0)+a.get('byteOffset',0)))
    times={s['input']:seconds(ac[s['input']]) for s in base['samplers']}
    start=min(q[0] for q in times.values())
    total=segments[-1]['end']
    for input,x in times.items():
        assert len(x)==total and max(abs(val-start-i/24) for i,val in enumerate(x))<.0001,(total,len(x),x[:4])
        if abs(start)>.0001:
            a=ac[input];v=views[a['bufferView']]
            new=[i/24 for i in range(total)]
            struct.pack_into('<%df'%total,buf,v.get('byteOffset',0)+a.get('byteOffset',0),*new)
            a['min']=[0.];a['max']=[new[-1]]
    for sec in segments:
        snip={'name':sec['key'],'extras':{'label':sec['title']},'samplers':[],'channels':base['channels']}
        n=sec['end']-sec['start']+1
        index=len(ac)
        time_abs=ac[base['samplers'][0]['input']]
        ac.append({**time_abs,'count':n,'min':[0.],'max':[(n-1)/24]})
        seen={}
        for s in base['samplers']:
            assert s.get('interpolation','LINEAR')=='LINEAR'
            out=s['output'];a=ac[out]
            if out not in seen:
                assert a['type'] in ('VEC3','VEC4') and a['componentType']==5126
                assert a['count']==total and not a.get('sparse')
                width=views[a['bufferView']].get('byteStride',{'VEC3':12,'VEC4':16}[a['type']])
                offset=a.get('byteOffset',0)+width*(sec['start']-1)
                assert width*(n-1)+offset<views[a['bufferView']]['byteLength']
                new={**a,'count':n,'byteOffset':offset}
                for key in ('min','max'):new.pop(key,None)
                seen[out]=len(ac);ac.append(new)
            snip['samplers'].append({**s,'input':index,'output':seen[out]})
        animations.append(snip)
def export(path,groups,segments):
    from export_glb import portable_materials
    path=path.resolve()
    path.parent.mkdir(exist_ok=True,parents=True)
    bpy.ops.object.select_all(action='DESELECT')
    obs=[ob for coll in groups for ob in coll.all_objects if ob.type in ('MESH','EMPTY','ARMATURE')]
    for ob in obs:
        ob.hide_set(False)
        ob.select_set(True)
    painted=any(o.type=='MESH' and o.data.color_attributes.get('Weather') for o in obs)
    if painted:
        # Bake the wear multiplier into COLOR_0. Procedural relief stays in Blender.
        for mat in {m for ob in obs if ob.type=='MESH' for m in ob.data.materials}:
            node=mat.node_tree.nodes.get('Principled BSDF')
            if mat.get('blink'):
                mat.node_tree.animation_data_clear()
                node.inputs['Alpha'].default_value=1.
            for link in list(node.inputs['Roughness'].links):mat.node_tree.links.remove(link)
            node.inputs['Roughness'].default_value=mat.roughness
    portable_materials([('',o) for o in obs if o.type=='MESH'])
    bpy.context.view_layer.update()
    out=path.with_name('.'+path.stem+'.tmp.glb')
    status=bpy.ops.export_scene.gltf(filepath=str(out),check_existing=False,
        use_selection=True,export_format='GLB',export_yup=True,export_extras=True,
        export_texcoords=True,export_normals=True,export_materials='EXPORT',export_cameras=False,
        export_vertex_color='ACTIVE' if painted else 'MATERIAL',
        export_lights=False,export_skins=True,export_morph=False,export_apply=False,
        export_animations=True,export_animation_mode='SCENE',export_anim_scene_split_object=False,
        export_frame_range=True,export_frame_step=1,export_force_sampling=True,
        export_bake_animation=True,export_rest_position_armature=True,export_optimize_animation_size=False,
        export_influence_nb=4,export_all_influences=False)
    if 'FINISHED' not in status or not out.is_file():raise RuntimeError(path)
    doc,data=parse(out)
    assert len(doc['skins'])==1
    # glTF skinning is in scene coordinates. Reparent only identity transforms.
    joints=set(doc['skins'][0]['joints'])
    roots=doc['scenes'][doc.get('scene',0)]['nodes']
    for i,parent in enumerate(doc['nodes']):
        moved=[j for j in parent.get('children',[]) if 'skin' in doc['nodes'][j]]
        if not moved:continue
        assert i in roots and i not in joints
        assert not set(parent).intersection(('matrix','scale','rotation','translation'))
        for j in moved:
            child=doc['nodes'][j]
            assert not set(child).intersection(('matrix','scale','rotation','translation'))
            parent['children'].remove(j)
            roots.append(j)
        if not parent['children']:parent.pop('children')
    slices(doc,data,segments)
    doc['asset']['extras']={'series':'Archive16','id':path.stem,'fps':24,'takes':segments}
    if path.stem=='V004':
        doc['asset']['extras']['opacity']={'clip':'fade','normalizedTime':[0,.27,.397,.729,.927,1],
               'alpha':[1,1,.05,.05,1,1],'preserve':['glow','heart','light','FX']}
    n_nodes=len(doc['nodes'])
    write(out,doc,data)
    os.replace(out,path)
    return dict(clips=len(doc['animations']),nodes=n_nodes,skin_bones=len(doc['skins'][0]['joints']))

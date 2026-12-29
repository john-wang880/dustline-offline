"""File adapters for Blender, glTF, full-body playback and near-camera editions."""
import bpy
import hashlib
import json
import struct
from pathlib import Path

from cast import interchange
from export_glb import portable_materials
from . import build_static, build_fx, dress, ITEMS
from ledger import ROOT
from .calibration import OVERRIDES, calibrated, profile_for

TYPES={'studio':'blend','glb':'glb','stills':'png',
       'action':'blend','actionglb':'glb','effects':'png',
       'equipped':'blend','playback':'glb','foreground':'blend','foreglb':'glb'}
TARGETS=tuple(TYPES)
SETS={'static':TARGETS[:3],'fx':TARGETS[3:6],'held':TARGETS[6:8],'first':TARGETS[8:]}
DEPS={'foreglb':'playback','foreground':'equipped'}

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def preview(study,path,width,samples):
    scene=study.scene
    old=scene.cycles.samples,scene.render.resolution_percentage,scene.render.filepath
    dims=scene.render.resolution_x,scene.render.resolution_y
    scene.cycles.samples=samples
    scene.render.resolution_percentage=100
    scene.render.resolution_x=width
    scene.render.resolution_y=round(width*dims[1]/dims[0])
    scene.render.filepath=str(path)
    bpy.ops.render.render(write_still=True)
    scene.cycles.samples,scene.render.resolution_percentage,scene.render.filepath=old
    scene.render.resolution_x,scene.render.resolution_y=dims
    if not study.effects:
        with bpy.context.temp_override(id=study.collection):
            bpy.ops.ed.lib_id_load_custom_preview(filepath=str(path))

def portable(study,path):
    animated=bool(study.effects)
    painted=any(o.data.color_attributes.get('Weather') for _,o in study.pairs)
    portable_materials(study.pairs)
    bpy.ops.object.select_all(action='DESELECT')
    for o in list(study.collection.objects)+([] if not animated else list(study.effects.objects)):
        o.hide_set(False)
        o.select_set(True)
    bpy.context.view_layer.update()
    tmp=path.with_name('.'+path.stem+'.tmp.glb')
    state=bpy.ops.export_scene.gltf(filepath=str(tmp),check_existing=False,
        use_selection=True,export_format='GLB',export_yup=True,export_extras=True,
        export_texcoords=True,export_normals=True,export_materials='EXPORT',export_cameras=False,
        export_lights=False,export_skins=False,export_morph=False,export_apply=False,
        export_vertex_color='ACTIVE' if painted else 'MATERIAL',
        export_animations=animated,export_animation_mode='SCENE',export_anim_scene_split_object=False,
        export_frame_range=True,export_frame_step=1,export_force_sampling=True,
        export_bake_animation=True,export_optimize_animation_size=False)
    assert 'FINISHED' in state and tmp.stat().st_size>1024
    document,blob=interchange.parse(tmp)
    if animated:
        clip,=document['animations']
        clip['name']='Preview'
        # Blender numbers this scene from 1. Most players seek to frame 1 at zero.
        for idx in {s['input'] for s in clip['samplers']}:
            accessor=document['accessors'][idx]
            view=document['bufferViews'][accessor['bufferView']]
            assert accessor['count']==48 and accessor['componentType']==5126
            assert accessor['type']=='SCALAR' and view.get('byteStride',4)==4
            pos=view.get('byteOffset',0)+accessor.get('byteOffset',0)
            times=struct.unpack_from('<48f',blob,pos)
            assert max(abs(t-times[0]-j/24) for j,t in enumerate(times))<1e-5
            struct.pack_into('<48f',blob,pos,*(j/24 for j in range(48)))
            accessor.update(min=[0.],max=[47/24])
    else:
        assert not document.get('animations')
    document['asset']['extras']={'series':'Archive16','edition':2,'id':study.uid,'fps':24,
                                'frames':48 if animated else 1,'name':ITEMS[study.uid]['name']}
    if painted:
        from .patina import embed
        embed(document,blob)
    interchange.write(tmp,document,blob)
    tmp.replace(path)

def foreground(uid,source,path):
    from forearms import viewmodel,camera_layout,compare
    bpy.ops.wm.open_mainfile(filepath=str(source),load_ui=False,use_scripts=False)
    scene=bpy.context.scene
    profile=profile_for(uid,viewmodel.read(uid))
    scene['archive16_id']=uid
    scene['archive16_variant']='gear'
    scene['archive16_file']='equipped/'+source.name
    scene['archive16_sha256']=digest(source)
    cams=viewmodel.configure(scene,uid,profile)
    scene['archive16_profile']=json.dumps(profile,ensure_ascii=False)
    scene['检索名']=ITEMS[uid]['name']
    camera_layout(scene,cams['hip'])
    spans={t['key']:(t['start'],t['end']) for t in json.loads(scene['段落'])}
    frame=scene.frame_current
    worst=0.
    for f in range(1,scene.frame_end+1):
        scene.frame_set(f)
        for s,cam in cams.items():
            expected=viewmodel.preset(profile,s,spans.get('reload'),f)
            worst=max(worst,compare(cam,expected))
    scene.frame_set(frame)
    bpy.context.preferences.filepaths.save_version=0
    from equip import save
    save(path)
    return {'camera_samples':scene.frame_end*len(cams),'error':worst}

def foreglb(uid,source,path):
    import foreglb as front
    clip=front.Clip(source)
    doc,lut=front.foreground(clip)
    doc['asset']['extras']['source_sha256']=digest(source)
    payload=front.Payload()
    payload.compact(doc,clip.blob)
    if doc.get('images'):
        from .patina import copy_images
        copy_images(clip,doc,payload)
    with calibrated(front,uid) as profile:
        if uid in OVERRIDES:doc['asset']['extras']['framing']=profile
        front.attach(clip,doc,payload)
        tmp=path.with_name('.'+path.stem+'.tmp.glb')
        payload.save(tmp,doc)
        report=front.check(clip,tmp,lut)
        if uid in OVERRIDES:report['framing']=profile
    report['path']='foreglb/'+path.name
    report['source_sha256']=digest(source)
    tmp.replace(path)
    return report

def export(uid,root,targets=None,width=1600,samples=24):
    """A targets subset writes only the requested products and their dependencies."""
    if isinstance(targets,str):targets=targets.split(',')
    requested={k for key in targets or TARGETS for k in SETS.get(key,(key,))}
    if requested-set(TARGETS):raise ValueError(requested-set(TARGETS))
    requested.update(DEPS[k] for k in list(requested) if k in DEPS)
    if root==ROOT.resolve():raise ValueError('Choose the edition directory, never the original archive.')
    files={k:root/k/(uid+'.'+ext) for k,ext in TYPES.items() if k in requested}
    for f in files.values():f.parent.mkdir(parents=True,exist_ok=True)
    report=dict(id=uid,name=ITEMS[uid]['name'],edition=2,source=ITEMS[uid]['source'])
    from equip import create,save,courier
    for group,builder in [('static',build_static),('fx',build_fx)]:
        native,glb,png=SETS[group]
        if not requested.intersection(SETS[group]):continue
        study=builder(uid)
        report[group]=study.report()
        if png in files:preview(study,files[png],width,samples)
        if native in files:save(files[native])
        if glb in files:portable(study,files[glb])
    if requested.intersection(SETS['held']):
        if uid=='A093':
            from .tyrant import package
            stats,groups,(scene,rig,book,samples)=package(create,courier(uid))
        else:
            stats,groups,(scene,rig,book,samples)=create(uid,courier(uid),True)
        parts=dress(book,samples,groups[1],groups[2])
        stats['edition_meshes']=len(parts)
        stats['edition_motion']=sum(o.animation_data is not None for _,o in parts)
        report['held']=stats
        if 'equipped' in files:save(files['equipped'])
        if 'playback' in files:
            path=files['playback']
            stats.update(interchange.export(path,groups,stats['segments']))
            doc,blob=interchange.parse(path)
            doc['asset']['extras']['edition']=2
            if any(m.get('finish_map') for m in bpy.data.materials):
                from .patina import embed
                embed(doc,blob)
            interchange.write(path,doc,blob)
    if 'foreground' in files:report['foreground']=foreground(uid,files['equipped'],files['foreground'])
    if 'foreglb' in files:report['foreglb']=foreglb(uid,files['playback'],files['foreglb'])
    report['files']={k:dict(path=f.relative_to(root).as_posix(),bytes=f.stat().st_size,sha256=digest(f))
                     for k,f in files.items()}
    path=root/'reports'/(uid+'.json')
    path.parent.mkdir(exist_ok=True)
    path.write_text(json.dumps(report,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    print('ARM_EDITION',uid,len(files),'files',sum(v['bytes'] for v in report['files'].values()),flush=True)
    return report

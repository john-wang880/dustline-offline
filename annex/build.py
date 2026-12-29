"""Rebuild a numbered annex from the armory checkout using Blender 4.3."""
from pathlib import Path
import sys
sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE),str(HERE.parent/'scripts')]

import bpy
import numpy as np
from math import radians
from mathutils import Matrix,Vector
import argparse
import geometry as g
import design
from register import META,SOURCES,filenames
from finishes import srgb
from shelf import uv_project,screen_style
from workshop import studio,aim


def surface(name,_palette):
    if name in bpy.data.materials:return bpy.data.materials[name]
    color, metal, rough, *extras = design.PAINT[name]
    power, opacity, grain = (extras + [0,1,''][len(extras):])[:3]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    rgb = srgb(color)
    m.diffuse_color = rgb[:3]+(opacity,)
    m.metallic = metal
    m.roughness = rough
    tree = m.node_tree
    shader = tree.nodes.get('Principled BSDF')
    ports = shader.inputs
    ports['Base Color'].default_value = rgb
    ports['Metallic'].default_value = metal
    ports['Roughness'].default_value = rough
    if power:
        ports['Emission Color'].default_value = rgb
        ports['Emission Strength'].default_value = power
    if opacity<1:
        m.surface_render_method = 'BLENDED'
        ports['Alpha'].default_value = opacity
    if grain or metal>.45:
        # Procedural microrelief only on native materials. No external images.
        coords = tree.nodes.new('ShaderNodeTexCoord')
        coords.location = (-1030,-140)
        pattern = tree.nodes.new('ShaderNodeTexNoise')
        pattern.location = (-795,-140)
        pattern.inputs['Scale'].default_value = {'stone':85,'leather':440,'cloth':520}.get(grain,300)
        pattern.inputs['Detail'].default_value = 2.
        tree.links.new(coords.outputs['Object'],pattern.inputs['Vector'])
        bump = tree.nodes.new('ShaderNodeBump')
        bump.location = (-355,-140)
        bump.inputs['Distance'].default_value = {'stone':.0025,'leather':.00055,'cloth':.0007}.get(grain,.00016)
        bump.inputs['Strength'].default_value = .61 if grain else .23
        tree.links.new(pattern.outputs['Fac'],bump.inputs['Height'])
        tree.links.new(bump.outputs['Normal'],ports['Normal'])
        if grain=='cloth':ports['Sheen Weight'].default_value=.13
    return m


def assemble(scene,uid,motion):
    title,group,kind,study,effect,view,notes = META[uid]
    scene.name = uid+' · '+study
    scene['模型编号'] = uid
    scene['资料名'] = title
    scene['类别'] = kind
    scene['说明'] = notes
    scene.render.fps = 24
    scene.frame_start,scene.frame_end = 1,48
    top = bpy.data.collections.new(uid+' · '+study+(' FX' if motion else ''))
    scene.collection.children.link(top)
    root = bpy.data.objects.new(uid+' · '+study,None)
    root.empty_display_size=.035
    top.objects.link(root)
    root['id'] = uid
    root['名称'] = title
    root['外观'] = study
    root['类别'] = kind
    root['说明'] = '原创展示道具，美术比例'
    lines = [scene.name,'资料名    '+title,group+'  /  '+kind,'',notes,
        '以截至 2016 年的资料名检索。三维造型、材质及光效由本库独立设计。',
        '根节点位于原点。按数字键盘 0 进入相机，在场景属性中可切换五个镜头。',
        '按 F12 渲染透明背景。编辑模式下将指针移到零件上按 L 选择相连部分。']
    if motion:
        lines += ['',effect+'    24 帧/秒，48 帧。按空格播放，第 17 帧为展示帧。',
                  '可在大纲视图中关闭 02 集合，单独查看主体。']
    for code,date,term,url,note in SOURCES:
        if code==uid:lines += ['',date+'    '+term+'    '+note,url]
    bpy.data.texts.new('阅读说明.txt').write('\n'.join(lines)+'\n')
    objects = {}
    tracks = {}
    g.material = surface
    for fx in range(2 if motion else 1):
        coll = bpy.data.collections.new('02 · '+effect if fx else '01 · '+study)
        top.children.link(coll)
        g.begin({'features':'','shape':'annex','finish':'iron'})
        if fx:tracks = getattr(design,uid+'_fx')()
        else:getattr(design,uid)()
        for _,obj in g.make_meshes(coll,uid):
            label = obj['部件']
            assert label not in objects,label
            obj.parent = root
            objects[label] = obj
            uv_project(obj.data)
    bpy.context.view_layer.update()
    assert tracks.keys()<=objects.keys()
    for name,obj in objects.items():
        pivot = (Vector(obj.bound_box[0])+Vector(obj.bound_box[6]))*.5
        if name in tracks:pivot = Vector(tracks[name][0])*.01
        obj.data.transform(Matrix.Translation(-pivot))
        obj.data.update()
        obj.location = pivot
        if name not in tracks:continue
        for frame in range(1,49):
            offset,angles,scale = tracks[name][1]((frame-1)/47)
            obj.location = pivot+Vector(offset)*.01
            obj.rotation_euler = tuple(map(radians,angles))
            obj.scale = (scale,)*3 if isinstance(scale,(int,float)) else scale
            for prop in ('location','rotation_euler','scale'):
                obj.keyframe_insert(data_path=prop,frame=frame)
        obj.animation_data.action.name = uid+' · '+name
        for curve in obj.animation_data.action.fcurves:
            for key in curve.keyframe_points:key.interpolation='LINEAR'
    if motion:
        for n,caption in [(1,'起始'),(17,effect),(48,'收束')]:
            scene.timeline_markers.new(caption,frame=n)
    scene.frame_set(17 if motion else 1)
    bpy.context.view_layer.objects.active = root
    root.select_set(True)
    return top,list(objects.values())


def photograph(scene,objects,view,motion):
    angles = [view,(0,-1,0),(0,1,0),(0,-.00001,1),(-.67,1,.32)]
    names = ['01 · 展示','02 · 正面','03 · 反面','04 · 俯视','05 · 后侧']
    cam,lights = studio(scene,32,1600,1600)
    scene.cycles.use_denoising = bool(getattr(__import__('_cycles'),'with_openimagedenoise',False))
    scene.render.threads_mode = 'FIXED'
    scene.render.threads = 1
    scene.cycles.denoising_quality = "BALANCED"
    scene.cycles.denoising_prefilter = "FAST"
    scene.cycles.max_bounces = 3
    scene.cycles.transparent_max_bounces = 10
    scene.render.image_settings.compression = 28
    # Project actual vertices instead of enclosing boxes. Every frame is fit,
    # including the moving trails and the tips of the ice crystals.
    eyes = []
    for i,(angle,name) in enumerate(zip(angles,names)):
        eye = cam
        if i:
            eye = cam.copy()
            eye.data = cam.data.copy()
            lights.objects.link(eye)
        eye.name = eye.data.name = name
        eye.location = Vector(angle).normalized()
        aim(eye,(0,0,0))
        eyes.append(eye)
    axes = np.concatenate([np.asarray(eye.rotation_euler.to_matrix())[:,:2] for eye in eyes],axis=1)
    axes = np.concatenate((np.eye(3),axes),axis=1).astype('float32')
    verts = []
    for obj in objects:
        array = np.empty(3*len(obj.data.vertices),np.float32)
        obj.data.vertices.foreach_get('co',array)
        verts.append(array.reshape(-1,3))
    low,high = np.full(13,np.inf),np.full(13,-np.inf)
    for frame in range(1,49 if motion else 2):
        scene.frame_set(frame)
        for obj,v in zip(objects,verts):
            if frame>1 and not obj.animation_data:continue
            m = np.asarray(obj.matrix_world,dtype=np.float32)
            projected = (v@m[:3,:3].T+m[:3,3])@axes
            low = np.minimum(low,projected.min(axis=0))
            high = np.maximum(high,projected.max(axis=0))
    center = Vector((low[:3]+high[:3])/2)
    size = max(high[:3]-low[:3])
    for obj in lights.objects:
        if obj.type=='LIGHT':
            obj.location = obj.location*size+center
            obj.data.size *= size
            obj.data.size_y *= size
            obj.data.energy *= .85*size**2
            obj.hide_select=True
        obj.hide_set(True)
    for i,eye in enumerate(eyes):
        j=3+i*2
        delta=(low[j:j+2]+high[j:j+2])*.5-np.asarray(center)@axes[:,j:j+2]
        eye.location=eye.location*size*3+center+eye.rotation_euler.to_matrix()@Vector((*delta,0))
        eye.data.ortho_scale = max(high[j:j+2]-low[j:j+2])*1.13
        eye.data.clip_start=.001
        eye.data.display_size=size*.1
    camera=eyes[0]
    scene.camera=camera
    scene.frame_set(17 if motion else 1)
    screen_style()
    for screen in bpy.data.screens:
        for area in screen.areas:
            if area.type!='VIEW_3D':continue
            space=area.spaces.active
            space.show_gizmo=True
            region=space.region_3d
            region.view_distance=1.57*camera.data.ortho_scale
            region.view_location=center
            region.view_rotation=camera.rotation_euler.to_quaternion()
            region.view_perspective='ORTHO'


def translucent_mask(scene):
    # Cycles returns premultiplied RGB but leaves the noisy coverage mask out
    # of OpenImageDenoise. Filter coverage, guided by the already clean RGB.
    scene.use_nodes=True
    tree=scene.node_tree
    tree.nodes.clear()
    image=tree.nodes.new('CompositorNodeRLayers')
    image.location=(-550,90)
    mask=tree.nodes.new("CompositorNodeMath")
    mask.operation='GREATER_THAN'
    mask.inputs[1].default_value=.015
    mask.location=(-520,-210)
    guide=tree.nodes.new("CompositorNodeMixRGB")
    guide.location=(-280,-185)
    guide.blend_type='ADD'
    guide.inputs[0].default_value=1.
    smooth=tree.nodes.new('CompositorNodeBilateralblur')
    smooth.location=(-60,-60)
    smooth.iterations=1
    smooth.sigma_space=3.8
    smooth.sigma_color=.54
    opaque=tree.nodes.new('CompositorNodeMath')
    opaque.operation='GREATER_THAN'
    opaque.inputs[1].default_value=.97
    opaque.location=(-60,215)
    clean=tree.nodes.new('CompositorNodeMixRGB')
    clean.location=(165,80)
    result=tree.nodes.new('CompositorNodeComposite')
    result.location=(380,90)
    link=tree.links.new
    link(image.outputs['Alpha'],mask.inputs[0])
    link(image.outputs['Image'],guide.inputs[1])
    link(mask.outputs[0],guide.inputs[2])
    link(image.outputs['Image'],smooth.inputs[0])
    link(guide.outputs[0],smooth.inputs[1])
    link(image.outputs['Alpha'],opaque.inputs[0])
    link(opaque.outputs[0],clean.inputs[0])
    link(smooth.outputs[0],clean.inputs[1])
    link(image.outputs['Image'],clean.inputs[2])
    link(clean.outputs[0],result.inputs[0])


def save(uid,motion,args):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    scene=bpy.context.scene
    top,objects=assemble(scene,uid,motion)
    photograph(scene,objects,META[uid][5],motion)
    paths=[args.out/key for key in filenames(uid)]
    start=2 if motion else 0
    blend,glb,picture=paths[start],paths[start+1],paths[5 if motion else 4]
    for path in [blend,glb,picture]:path.parent.mkdir(exist_ok=True,parents=True)
    if uid=="E049":translucent_mask(scene)
    scene.render.filepath=str(picture)
    scene.render.resolution_x=scene.render.resolution_y=args.width
    scene.cycles.samples=args.samples
    bpy.ops.render.render(write_still=True)
    print('ANNEX_RENDER',uid,'FX' if motion else 'STILL',picture,flush=True)
    if args.draft:return
    top.asset_mark()
    top.asset_data.description=META[uid][0]+' · '+META[uid][2]+(' · '+META[uid][4] if motion else '')
    top.asset_data.author='Archive 16'
    for tag in (uid,*META[uid][:4]):top.asset_data.tags.new(tag)
    with bpy.context.temp_override(id=top):
        bpy.ops.ed.lib_id_load_custom_preview(filepath=str(picture))
    assert top.preview and min(top.preview.image_size)>0
    scene.render.filepath='//frames/'+uid+'-'
    scene.render.resolution_x=scene.render.resolution_y=1600
    scene.cycles.samples=32
    assert 'FINISHED' in bpy.ops.wm.save_as_mainfile(filepath=str(blend),compress=True,check_existing=False)
    portable(glb,motion)
    print('ANNEX_MODEL',uid,blend.stat().st_size,glb.stat().st_size,flush=True)


def portable(glb,motion):
    for m in bpy.data.materials:
        if not m.use_nodes:continue
        node=m.node_tree.nodes.get('Principled BSDF')
        if node:
            for link in list(node.inputs['Normal'].links):m.node_tree.links.remove(link)
    assert 'FINISHED' in bpy.ops.export_scene.gltf(filepath=str(glb),check_existing=False,
        export_format='GLB',export_yup=True,export_extras=True,export_texcoords=True,
        export_materials='EXPORT',export_normals=True,export_lights=False,export_cameras=False,
        export_animations=motion,export_force_sampling=True,export_frame_range=True,
        export_anim_slide_to_zero=True,export_animation_mode='ACTIVE_ACTIONS',
        export_nla_strips_merged_animation_name='Preview',use_active_scene=True)


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--out',default=HERE,type=Path)
    parser.add_argument('--only',default=','.join(META))
    parser.add_argument('--width',default=1200,type=int)
    parser.add_argument('--samples',default=12,type=int)
    parser.add_argument('--draft',action='store_true')
    parser.add_argument('--mode',choices=['still','fx','both'],default='both')
    args=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else [])
    args.out=args.out.resolve()
    if args.draft and args.out==HERE:raise ValueError('Use an external --out for drafts')
    for uid in args.only.split(','):
        if args.mode!='fx':save(uid,False,args)
        if args.mode!='still':save(uid,True,args)


if __name__=='__main__':main()

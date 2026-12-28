"""Stage for portraits and motion. Light energy scales to the whole figure."""
from .form import *

def collection(name):
    c=bpy.data.collections.new(name)
    bpy.context.scene.collection.children.link(c)
    return c
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    bpy.context.scene.unit_settings.system='METRIC'
    scene=bpy.context.scene
    scene.render.engine='CYCLES'
    scene.render.fps=24
    scene.frame_start=1;scene.frame_end=48
    scene.cycles.samples=32
    scene.cycles.use_denoising=True
    scene.cycles.max_bounces=4
    scene.cycles.diffuse_bounces=2
    scene.cycles.glossy_bounces=2
    scene.cycles.transmission_bounces=2
    scene.cycles.use_adaptive_sampling=True
    scene.cycles.adaptive_threshold=.048
    scene.cycles.use_animated_seed=False
    scene.render.threads_mode='FIXED'
    scene.render.threads=3
    scene.render.resolution_percentage=100
    scene.render.image_settings.file_format='PNG'
    scene.render.image_settings.color_mode='RGB'
    scene.render.image_settings.compression=12
    scene.view_settings.view_transform='AgX'
    scene.view_settings.look='AgX - Medium High Contrast'
    scene.view_settings.exposure=-.66
    return scene
def point(camera,target):
    camera.rotation_euler=(V(target)*unit-camera.location).to_track_quat('-Z','Y').to_euler()
def cam(coll,label,loc,target,scale=0,fov=51):
    ob=bpy.data.objects.new(label,bpy.data.cameras.new(label))
    coll.objects.link(ob)
    ob.location=V(loc)*unit
    point(ob,target)
    ob.data.lens=fov
    ob.data.clip_start=.015;ob.data.clip_end=120
    if scale:
        ob.data.type='ORTHO'
        ob.data.ortho_scale=scale*unit
    ob.data.display_size=.12
    return ob
def illuminate(c,scale=1,style='blue'):
    s=bpy.context.scene
    s.world=bpy.data.worlds.new('Stage')
    w=s.world
    w.use_nodes=True
    bg=w.node_tree.nodes.get('Background')
    bg.inputs[0].default_value=(.31,.385,.55,1)
    bg.inputs[1].default_value=.31
    # Keep the studio's ambient light and fade the distant floor into the horizon.
    nodes=w.node_tree.nodes;links=w.node_tree.links
    path=nodes.new('ShaderNodeLightPath')
    horizon=nodes.new('ShaderNodeBackground')
    horizon.inputs[0].default_value=(.0035,.0064,.0129,1.)
    blend=nodes.new('ShaderNodeMixShader')
    path.location=(-640,50);bg.location=(-320,0);horizon.location=(-320,-200)
    blend.location=(-30,30)
    links.new(path.outputs['Is Camera Ray'],blend.inputs[0])
    links.new(bg.outputs['Background'],blend.inputs[1])
    links.new(horizon.outputs['Background'],blend.inputs[2])
    links.new(blend.outputs[0],nodes.get('World Output').inputs[0])
    for name,loc,energy,size,depth,col,focus in [
          ('Key',(-235,-278,329),261,1.85,2.56,'fff2df',(0,0,117)),
          ('Softbox',(197,-153,196),153,1.38,2.08,'d9eaff',(0,-15,105)),
          ('Kick',(-68,-207,89),57,.62,1.3,'ffd7bb',(0,0,78)),
          ('Top',(-23,123,323),284,1.89,1.69,'cce6ff',(0,0,144)),
          ('Rim',(153,91,208),221,.92,2.23,'74d8ff' if style=='blue' else '85fcdf',(0,0,123)),
          ('Edge',(-163,52,105),155,.52,2.13,'ffa05f' if style=='blue' else 'fd815e',(0,0,91))]:
        data=bpy.data.lights.new(name,'AREA')
        data.shape='RECTANGLE'
        data.energy=energy*scale**2
        data.size=size*scale;data.size_y=depth*scale
        data.color=rgb(col)[:3]
        obj=bpy.data.objects.new(name,data)
        obj.location=V(loc)*unit*scale
        c.objects.link(obj);point(obj,V(focus)*scale)
    floor=Sculpt('Stage',{**BASE,'floor':('253344',.045,.71,.095),'ring':('45647a',.25,.56,.18)})
    floor.section('Floor')
    floor.tube((0,0,-11),(0,0,-.24),1320,'floor',64,be=0)
    floor.section('Cove')
    # A continuous circular studio cove keeps the low first-person view seamless.
    profile=[(1000,-.29)]+[(1090+840*sin(a),-.24+840*(1-cos(a))) for a in
              (i*pi/48 for i in range(25))]+[(1930,4300)]
    rings=[[(r*cos(-j*tau/80),r*sin(-j*tau/80),z) for j in range(80)] for r,z in profile]
    floor.grid(rings,'floor',True,caps=False)
    floor.section('Floor')
    floor.hoop((0,0,-.23),Z,59*scale,.23,'ring',112,6)
    floor.hoop((0,0,-.23),Z,60*scale,.082,'ring',112,6)
    for j in range(24):
        with floor.local(R('Z',15*j)):
            floor.box((0,57.79*scale,-.23),(.41,1.74 if j%3==0 else .71,.08),'ring',.011)
    for ob in floor.finish(None,c,False):
        if ob.name.endswith("Cove"):
            ob.visible_shadow=False;ob.visible_diffuse=False;ob.visible_glossy=False
def portrait(camera_group,h,wide=0,side=-1,yoffset=0):
    s=bpy.context.scene
    w=max(h*.765,wide)
    s.render.resolution_y=1440
    s.render.resolution_x=round(1440*w/h/2)*2
    center=V((0,yoffset,h*.425))
    s.camera=cam(camera_group,'01 · 全身',center+V((h*.94*side,-h*2.16,h*.38)),center,max(h,w))
    return s.camera
def render(s,out,w=None,samples=6,denoise=True,threads=3):
    if w:
        h=s.render.resolution_y
        s.render.resolution_y=round(h*w/s.render.resolution_x/2)*2
        s.render.resolution_x=w
    s.cycles.samples=samples;s.cycles.use_denoising=denoise
    s.render.threads=threads
    s.render.filepath=str(out)
    bpy.ops.render.render(write_still=True)

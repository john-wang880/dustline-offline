"""Fit orthographic portraits to evaluated, deformed meshes."""
from .stage import *
import numpy as np
def focus(scene,obs,camera,eye=(.41,-1,.16),pad=1.149):
    bpy.context.view_layer.update()
    dep=bpy.context.evaluated_depsgraph_get()
    d=V(eye).normalized()
    rot=(-d).to_track_quat('-Z','Y')
    inv=rot.inverted().to_matrix().to_4x4()
    low=np.array([1e6]*3);high=-low
    for ob in obs:
        if ob.type!='MESH':continue
        ev=ob.evaluated_get(dep)
        vertices=ev.data.vertices
        transform=np.array(inv@ev.matrix_world)
        coords=np.empty(len(vertices)*3,dtype=np.float32)
        vertices.foreach_get('co',coords)
        v=coords.reshape(-1,3)@transform[:3,:3].T+transform[:3,3][None,:]
        low=np.minimum(low,v.min(axis=0));high=np.maximum(high,v.max(axis=0))
    assert np.all(low<high)
    center=rot@V((low+high)/2)
    a=scene.render.resolution_x/scene.render.resolution_y
    w,h,_=high-low
    camera.data.type='ORTHO'
    camera.data.ortho_scale=max(w*max(1,1/a),h*max(1,a))*pad
    camera.location=center+d*6.31
    camera.rotation_euler=rot.to_euler()
    scene.camera=camera
    return center
def moody(stage,b):
    """Less fill, neutral edge lighting and a low amber catchlight."""
    scale=(b.hip+b.torso)/146
    illuminate(stage,scale)
    for ob in stage.objects:
        if ob.type=='LIGHT':
            ob.data.energy*=dict(Key=.96,Softbox=.38,Kick=.41,Top=.67,Rim=.76,Edge=.87).get(ob.name,1)
    sc=bpy.context.scene;sc.view_settings.exposure=-.94
    sc.world.node_tree.nodes.get('Background').inputs[1].default_value=.18
    sc.cycles.max_bounces=3;sc.cycles.diffuse_bounces=1;sc.cycles.glossy_bounces=2

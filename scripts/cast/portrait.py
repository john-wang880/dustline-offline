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

def deformed_hull(model,samples):
    """Conservative projection bounds for every vertex with non-zero skin weight.

    Orthonormal cameras are linear. At any frame a skinned vertex stays inside
    the convex hull of its moved rest points. Include the eight rest box corners
    of each contributing bone before any camera projection.
    """
    from collections import defaultdict
    groups=defaultdict(list)
    for part in model.sections.values():
        points=np.array(part.verts,dtype=np.float64)*100
        for (bone,weight),indices in part.weights.items():
            if weight>0:groups[bone].append(points[indices])
    spans=[];bones=[]
    for bn,clouds in groups.items():
        cloud=np.concatenate(clouds,axis=0)
        a,b=cloud.min(axis=0),cloud.max(axis=0)
        spans.append(np.array([[x,y,z,1.] for x in (a[0],b[0]) for y in (a[1],b[1]) for z in (a[2],b[2])]))
        bones.append(bn)
    matrices=np.array([[list(map(tuple,q.pose.move(bn))) for bn in bones] for q in samples])
    hull=(matrices@np.array(spans).transpose((0,2,1)))[:,:,:3,:]
    return np.ascontiguousarray(hull.transpose((0,1,3,2)).reshape(-1,3))
def frame_hull(cam,scene,cloud,eye,pad=1.09):
    d=V(eye).normalized();r=(-d).to_track_quat('-Z','Y')
    a=scene.render.resolution_x/scene.render.resolution_y
    space=cloud@np.array(r.to_matrix())
    low,high=space.min(axis=0),space.max(axis=0)
    x,y,z=(low+high)/2
    w,h,_=high-low
    cam.data.type='ORTHO'
    cam.data.ortho_scale=max(w*max(1,1/a),h*max(1,a))*unit*pad
    cam.location=(r@V((x,y,z)))*unit+d*9.38
    cam.rotation_euler=r.to_euler()
    return min(1.-w*max(1/a,1.)*unit/cam.data.ortho_scale,1.-h*max(1.,a)*unit/cam.data.ortho_scale)/2

def shoot(scene,stage,actors,model,book,samples,preview,fxcloud=None):
    # The first two cameras have identical angles for seamless timeline review.
    scene.render.resolution_x=1280;scene.render.resolution_y=1520
    b=book.b;sk=book.sk;h=(b.hip+b.torso+b.neck+21*b.skull)
    def camera(label):
        return cam(stage,label,(71,-305,131),(0,0,109),200)
    theta={'wind':-.44,'choir':.23,'vine':.33,'silk':.38,'iron':-.33,
        'orchid':-.26,'matron':.41,'eclipse':-.38}.get(book.kind,.43)
    eye=(theta,-1,.133)
    one=camera('01 · 形象')
    two=camera('02 · 全程动作')
    three=camera('03 · 背部')
    four=camera('04 · 侧面')
    points=deformed_hull(model,samples)
    margins=[]
    for ob,d in [(two,eye),(four,(1,-.14,.091)),(three,(-.41,1,.121))]:
        margins.append(frame_hull(ob,scene,points,d))
    q=samples[preview-1]
    p=q.pose.start('Head')+Z*(10.44*b.skull)
    cam(stage,'05 · 面部',p+V((.54,-1,.08))*h,p,59*b.skull)
    if fxcloud is not None and len(fxcloud):
        six=camera('06 · 技能全景')
        pack=np.concatenate((points,np.array(fxcloud)),axis=0)
        margins.append(frame_hull(six,scene,pack,(.72,-1,.24),1.109))
    scene.frame_set(preview)
    center=focus(scene,actors,one,eye,1.142)
    assert min(margins)>.035
    return center,round(min(margins),6)


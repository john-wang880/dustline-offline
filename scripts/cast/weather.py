"""Vertex-painted patina and surface relief. No reference artwork is embedded."""
import numpy as np
from .form import *
def pigments(role):
    dermis,bruise,pants,top,trim,glow,light=role.colors
    tissue=shade(dermis,1.19)
    return {**BASE,'cloth':(pants,.045,.8),'fold':(shade(pants,.73),.01,.81),
        'strap':(shade(pants,1.62),.055,.71),'rib':(shade(pants,.62),.005,.84),
        'plate':(top,.26,.55),'coat':(top,.014,.82),'coat2':(shade(top,1.24),.035,.71),
        'coat3':(shade(top,.69),.01,.85),'stripe':(trim,.17,.53),
        'skin':(tissue,.014,.57),'brow':(shade(dermis,.97),.016,.58),
        'flesh':(shade(bruise,1.26),.026,.44),'vein':(shade(bruise,.78),.017,.59),
        'marrow':(bruise,.022,.37),'spot':(shade(dermis,.66),.012,.63),
        'lip':('81524e',.01,.45),'stain':('5c302b',.035,.59),'scar':('ba7466',.018,.53),
        'gum':('56292c',.033,.48),'throat':('270f18',.016,.74),'cavity':('10090c',.006,.8),
        'enamel':('cdbb94',.122,.37),'ivory':('ded0b1',.16,.32),
        'claw':('493b35',.28,.42),'nail':('857359',.26,.54),
        'ground':('493c36',.11,.77),'sole':('24201d',.052,.67),
        'wet':('252422',.071,.19),'eye':('f0dec2',.075,.18),
        'hair':('231b1d' if role.kind=='orchid' else '352d29',.064,.49),
        'silk':('483338' if role.kind=='orchid' else '5d5044',.082,.44),
        'glow':(glow,.09,.28,2.19),'warm':(glow,.06,.38,.61),
        'visor':('202a30',.5,.21),'heart':(light,.026,.21,3.28),'light':(light,.03,.17,1.24),
        'rust':('835339',.41,.61),'iron':('73695c',.75,.48),
        'steel':('565f63',.68,.43),'case':('32373a',.64,.57),
        'blade':('a19a90',.81,.33),'edge':('deddd6',.82,.23),
        'plate2':(shade(top,1.55),.53,.45),'plate3':(shade(top,.68),.36,.48),
        'tar':('191616',.12,.64),'hide':('493127',.08,.59),'wax':('734e35',.102,.45),
        'belt':('382e24',.08,.65),'accent':(trim,.31,.49),
        'mask':('59553d',.04,.66),'pad':('504f3e',.128,.74),
        'wrap':('b2a58d',.01,.86),'wrap2':('867762',.024,.82),
        'powder':('ccc3a9',.022,.83),'ink':('242327',.03,.72),
        'coat4':('3d353b',.07,.58),'rose':('83213c',.12,.47),'lace':('665061',.08,.63)
       }

def noise(coords,seed):
    """Smooth coherent value noise, fixed in the object's undeformed rest space."""
    lo=np.floor(coords).astype(np.int64)
    f=coords-lo
    f=f*f*(3-2*f)
    result=np.zeros(len(lo))
    table=np.random.default_rng(seed).uniform(-1,1,32768)
    base=lo[:,0]+239*lo[:,1]+4001*lo[:,2]
    for j in range(8):
        a=j&1;b=(j>>1)&1;c=j>>2
        w=(f[:,0] if a else 1-f[:,0])*(f[:,1] if b else 1-f[:,1])*(f[:,2] if c else 1-f[:,2])
        key=base+a+239*b+4001*c
        result+=w*table[key%len(table)]
    return result
def paint(actors,index):
    """A baked multiplier: oxidised edges, fabric grime and mottled skin tones."""
    shaders=set()
    for ob in actors:
        mesh=ob.data
        n=len(mesh.vertices)
        p=np.empty(n*3,dtype=np.float32)
        mesh.vertices.foreach_get('co',p)
        co=p.reshape(n,3)*100
        nor=np.empty(n*3,dtype=np.float32)
        mesh.vertices.foreach_get('normal',nor)
        nor=nor.reshape(n,3)
        ep=np.empty(len(mesh.edges)*2,dtype=np.int32)
        mesh.edges.foreach_get('vertices',ep)
        edges=ep.reshape(-1,2)
        delta=co[edges[:,1]]-co[edges[:,0]]
        delta/=np.maximum(.01,np.linalg.norm(delta,axis=1)).reshape(-1,1)
        a=np.sum(-delta*nor[edges[:,0]],axis=1)
        b=np.sum(delta*nor[edges[:,1]],axis=1)
        curvature=np.bincount(ep,weights=np.stack([a,b],axis=1).ravel(),minlength=n)/np.maximum(1,np.bincount(ep,minlength=n))
        p=co*.139
        large=noise(p,index)
        med=noise(p*2.942,index+17)
        fine=noise(p*12.311,index+59)
        dry=noise(p*np.array([4.3,3.7,.66]),index+81)
        dirt=np.clip((8-co[:,2])*.057,0,.4)
        shade=np.clip(.755+.224*large+.184*med+.18*fine+.107*dry-dirt+
                    .34*np.maximum(0,curvature-.16)+1.27*np.minimum(curvature,0),.16,1)
        red=np.clip((-large*.31-med*.47+fine*.21)-.28,0,.47)
        gold=np.clip(.355*med+.294*dry-.27,0,.28)
        col=np.stack([shade*(1+red*.21),shade*(1-red*.54),
                      shade*(1-red*.46-gold*.61),np.ones(n)],axis=1).clip(0,1)
        attr=mesh.color_attributes.new('Weather','FLOAT_COLOR','POINT')
        attr.data.foreach_set('color',col.astype(np.float32).ravel())
        mesh.color_attributes.active_color=attr
        shaders.update(mesh.materials[:])
        ob['表面']='Weather · 顶点颜色'
    for mat in shaders:
        nt=mat.node_tree;n=nt.nodes;add=nt.links.new
        bs=n.get('Principled BSDF')
        code=mat.name.split(' ',1)[-1]
        base=n.new('ShaderNodeVertexColor');base.layer_name='Weather'
        base.location=(-663,366)
        combo=n.new('ShaderNodeMixRGB');combo.blend_type='MULTIPLY'
        combo.inputs[0].default_value=1
        combo.inputs[1].default_value=mat.diffuse_color
        combo.location=(-367,369)
        add(base.outputs['Color'],combo.inputs[2])
        add(combo.outputs[0],bs.inputs['Base Color'])
        if code in ('eye','visor','heart','glow','warm','light','wet','edge','cavity'):continue
        pos=n.new('ShaderNodeTexCoord');pos.location=(-1095,61)
        nf=n.new('ShaderNodeTexNoise');nf.location=(-837,63)
        add(pos.outputs['Object'],nf.inputs['Vector'])
        nf.inputs['Scale'].default_value=177 if code in ('skin','brow','flesh') else 86
        nf.inputs['Detail'].default_value=3.75;nf.inputs['Roughness'].default_value=.72
        bump=n.new('ShaderNodeBump');bump.location=(-343,33)
        add(nf.outputs['Fac'],bump.inputs['Height'])
        bump.inputs['Distance'].default_value=.00051
        bump.inputs['Strength'].default_value=.31
        add(bump.outputs[0],bs.inputs['Normal'])
        adjust=n.new('ShaderNodeMixRGB');adjust.blend_type='MULTIPLY'
        adjust.location=(-354,-218);adjust.inputs[0].default_value=.42
        dull=min(1,mat.roughness*1.26)
        adjust.inputs[1].default_value=(dull,dull,dull,1.)
        add(nf.outputs[0],adjust.inputs[2]);add(adjust.outputs[0],bs.inputs['Roughness'])


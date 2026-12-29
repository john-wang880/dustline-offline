"""Procedural, self-contained finish maps for the natural-material studies."""
import functools
import struct
import zlib

import bpy
import numpy as np

@functools.lru_cache(maxsize=8)
def pigments(kind):
    # Relative sRGB tints. Solid PBR colours remain meaningful without textures.
    n=512 if kind=='walnut' else 256
    y,x=np.mgrid[0:n,0:n].astype(float)/n
    rng=np.random.default_rng(16+sum(map(ord,kind)))
    tau=2.*np.pi
    def noise(w,h):
        a=x*w
        b=y*h
        i=a.astype(int)%w
        j=b.astype(int)%h
        u=a%1
        v=b%1
        u*=u*(3.-2.*u)
        v*=v*(3.-2.*v)
        grid=rng.random((h,w))*2.-1.
        return ((grid[j,i]*(1-u)+grid[j,(i+1)%w]*u)*(1-v)
              +(grid[(j+1)%h,i]*(1-u)+grid[(j+1)%h,(i+1)%w]*u)*v)
    if kind=='walnut':
        # Curved annual bands, a pair of tiny eyes and narrow bands of early wood.
        p=y+.052*noise(3,6)+.023*noise(2,3)+.0045*noise(6,24)
        for a,b in ((.23,.41),(.63,.66)):
            dx=(x-a+.5)%1-.5
            dy=(y-b+.5)%1-.5
            d=dx*dx*34+dy*dy*162
            p+=.099*np.exp(-d)
        phase=p*19+.22*noise(4,27)+.066*noise(33,150)
        line=np.sin(tau*phase)*.5+.5
        fine=np.cos(67*tau*p+noise(9,92)*2.1)*.5+.5
        band=.083*np.sin(tau*7*p)+.033*noise(37,151)
        value=.916+.81*band-.079*line-.119*line**7-.062*fine**3
        value+=.026*noise(18,394)+.011*rng.normal(size=x.shape)
        rgb=np.stack((value+.06,value-.019,(value-.049)**1.21),axis=2)
    else:
        coarse=noise(5,6)
        brush=noise(14,238)
        salt=rng.normal(size=x.shape)
        if kind=='blue':
            scuff=noise(12,26)
            v=.93+.041*coarse+.049*brush+.024*salt-.036*scuff**2
            for _ in range(47):
                a,b=rng.random(2)
                dx,dy=(x-a+.5)%1-.5,(y-b+.5)%1-.5
                r=rng.uniform(.014,.11)
                d=dx**2/r**2+(dy+dx*rng.uniform(-.47,.47))**2/.0019**2
                v+=np.exp(-d)*rng.uniform(-.27,.16)
            rgb=np.stack((v-.013,v,v+.018),axis=2)
        elif kind=='squash':
            pores=np.clip((noise(53,69)+.53*noise(147,129)-.78)*2.9,0.,1.)
            bloom=noise(9,7)+.49*noise(16,35)
            v=.929+.034*coarse+.037*bloom+.029*salt+.094*pores
            rgb=np.stack((v+.034,v+.05*pores,v-.027),axis=2)
        elif kind=='rubber':
            v=.91+.024*coarse+.043*noise(83,83)+.047*salt
            rgb=np.stack((v,v,v),axis=2)
        elif kind=='weave':
            v=.84+.017*coarse+.034*salt+.037*brush
            v+=.09*(np.cos(23*tau*x)*np.cos(23*tau*y))+.055*np.sin(46*tau*(x+y))
            rgb=np.stack((v,v,v),axis=2)
        elif kind=='folded':
            bands=17*y+1.08*noise(3,4)+.04*noise(6,23)
            v=.9+.023*salt+.04*brush-.13*(.5+.5*np.cos(tau*bands))**4
            v+=.07*np.sin(3*tau*bands)
            rgb=np.stack((v+.031,v,v+.007),axis=2)
        else:raise KeyError(kind)
    return np.rint(np.clip(rgb,0.,1.)*255).astype('u1')

@functools.lru_cache(maxsize=8)
def encoded(kind):
    pixels=pigments(kind)
    h,w,_=pixels.shape
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    rows=b''.join(b'\x00'+row.tobytes() for row in pixels[::-1])
    return (b'\x89PNG\r\n\x1a\n'
            +chunk(b'IHDR',struct.pack('>IIBBBBB',w,h,8,2,0,0,0))
            +chunk(b'IDAT',zlib.compress(rows,6))+chunk(b'IEND',b''))

def swatch(kind):
    tag='A16 · '+kind
    if tag in bpy.data.images:return bpy.data.images[tag]
    colors=pigments(kind)/255.
    h,w,_=colors.shape
    a=np.ones((h,w,4),dtype=np.float32)
    a[:,:,:3]=np.where(colors<.04045,colors/12.92,((colors+.055)/1.055)**2.4)
    image=bpy.data.images.new(tag,width=w,height=h,alpha=False)
    image.pixels.foreach_set(a.ravel())
    image.file_format='PNG'
    image.update()
    image.pack()
    assert image.packed_file
    return image

def shade(mat,kind):
    if mat.get('finish_map')==kind:return
    mat['finish_map']=kind
    tree=mat.node_tree
    bsdf=tree.nodes.get('Principled BSDF')
    for n in list(tree.nodes):
        if n not in (bsdf,tree.nodes.get('Material Output')):tree.nodes.remove(n)
    def node(tag,x,y):
        v=tree.nodes.new('ShaderNode'+tag)
        v.location=(x,y)
        return v
    def connect(a,out,b,inp):
        tree.links.new(a.outputs[out],b.inputs[inp])
    uv=node('UVMap',-1150,-118)
    uv.uv_map='Grain'
    image=node('TexImage',-934,-67)
    image.image=swatch(kind)
    connect(uv,'UV',image,'Vector')
    shade=node('MixRGB',-543,113)
    shade.blend_type='MULTIPLY'
    shade.inputs[0].default_value=1.
    shade.inputs[1].default_value=mat.diffuse_color
    connect(image,'Color',shade,2)
    tint=node('VertexColor',-541,319)
    tint.layer_name='Weather'
    multiply=node('MixRGB',-287,274)
    multiply.blend_type='MULTIPLY'
    multiply.inputs[0].default_value=1.
    connect(tint,'Color',multiply,1)
    connect(shade,0,multiply,2)
    connect(multiply,0,bsdf,'Base Color')
    relief=node('Bump',-342,-211)
    relief.inputs['Strength'].default_value=.16 if kind=='walnut' else .11
    relief.inputs['Distance'].default_value=.00017 if kind=='walnut' else .00008
    connect(image,'Color',relief,'Height')
    connect(relief,'Normal',bsdf,'Normal')
    if kind in ('walnut','folded'):
        bsdf.inputs['Coat Weight'].default_value=.34
        bsdf.inputs['Coat Roughness'].default_value=.24

def coat(pairs,design):
    for _,obj in pairs:
        mesh=obj.data
        textured=False
        for material in mesh.materials:
            role=material.name.split(' · ')[0]
            if role in design.patterns:
                shade(material,design.patterns[role])
                textured=True
        if not textured:continue
        v=np.empty((len(mesh.vertices),3),'f')
        mesh.vertices.foreach_get('co',v.ravel())
        idx=np.empty(len(mesh.loops),'i')
        mesh.loops.foreach_get('vertex_index',idx)
        x,y,z=v[idx].T
        grain=mesh.uv_layers.new(name='Grain',do_init=False)
        a,b=(.25,-.94) if obj['部件']=='握把' else (.97,.19)
        uv=np.column_stack(((a*x+b*z+y*.48)/.32,(a*z-b*x-y*.53)/.176))
        # Keep both UV sets inside their unit squares for portable previewers.
        lo,hi=uv.min(axis=0),uv.max(axis=0)
        uv=.5+(uv-.5*(lo+hi))/max(1.,np.max(hi-lo))*.97
        grain.data.foreach_set('uv',uv.astype('f').ravel())
        mesh.uv_layers.active_index=0
        colors=mesh.color_attributes.new(name='Weather',type='BYTE_COLOR',domain='CORNER')
        local=.952+.025*np.cos(34*x+21*y)*np.sin(51*z-22*x)
        local+=.023*np.sin(124*x+94*y-71*z)
        color=np.ones((len(local),4),dtype='f')
        color[:,:3]=local[:,None]
        colors.data.foreach_set('color',color.ravel())
        mesh.color_attributes.active_color=colors
        mesh.update()

def embed(doc,blob):
    """Portable exporters strip node links, so link the tint maps after packing."""
    images={}
    for i,material in enumerate(doc['materials']):
        m=bpy.data.materials.get(material['name'])
        kind=m.get('finish_map') if m else None
        if not kind:continue
        if kind not in images:
            content=encoded(kind)
            index=len(doc['bufferViews'])
            blob.extend(b'\0'*(-len(blob)%4))
            doc['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(content)))
            blob.extend(content)
            blob.extend(b'\0'*(-len(blob)%4))
            image=len(doc.setdefault('images',[]))
            doc['images'].append(dict(name='Archive16 '+kind,bufferView=index,mimeType='image/png'))
            images[kind]=len(doc.setdefault('textures',[]))
            doc['textures'].append(dict(source=image))
        material['pbrMetallicRoughness']['baseColorTexture']=dict(index=images[kind],texCoord=0)
        for mesh in doc['meshes']:
            for g in mesh['primitives']:
                if g.get('material')==i:
                    assert {'TEXCOORD_1','COLOR_0'}<=set(g['attributes'])

    for mesh in doc['meshes']:
        materials=[doc['materials'][prim['material']] for prim in mesh['primitives']]
        if not any('baseColorTexture' in m.get('pbrMetallicRoughness',{}) for m in materials):continue
        mesh.setdefault('extras',{}).update(uv0='Grain',uv1='Panels')
        for prim in mesh['primitives']:
            a=prim['attributes']
            a['TEXCOORD_0'],a['TEXCOORD_1']=a['TEXCOORD_1'],a['TEXCOORD_0']

def copy_images(source,doc,payload):
    for image in doc.get('images',[]):
        view=source.doc['bufferViews'][image['bufferView']]
        start=view.get('byteOffset',0)
        png=source.blob[start:start+view['byteLength']]
        assert png.startswith(b'\x89PNG\r\n\x1a\n')
        image['bufferView']=payload.add_data({},png)

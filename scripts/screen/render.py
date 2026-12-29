"""Headless OpenGL render of native skinned GLB animation using Mesa EGL."""
from pathlib import Path
import moderngl as gl
import numpy as np
import time
from .take import *
SRCS=Path(__file__).parent
def source(file):return (SRCS/file).read_text(encoding='utf-8')
class Renderer:
    def __init__(self,w=960,h=720,samples=2,depth=1024,bloom=.275):
        self.size=(w,h);self.ratio=w/h;self.shadows=depth;self.samples=samples if samples>1 else 0
        self.bloom=bloom
        self.ctx=c=gl.create_standalone_context(backend='egl',require=330)
        self.opaque=c.program(vertex_shader=source('skin.vert'),fragment_shader=source('pbr.frag'))
        self.zpass=c.program(vertex_shader=source('skin.vert'),fragment_shader=source('depth.frag'))
        self.blur=c.program(vertex_shader=source('quad.vert'),fragment_shader=source('blur.frag'))
        self.finish=c.program(vertex_shader=source('quad.vert'),fragment_shader=source('develop.frag'))
        self.skin=c.buffer(reserve=256*64,dynamic=True)
        self.skin.bind_to_uniform_block(0)
        for p in (self.opaque,self.zpass):p['Skeleton'].binding=0
        self.opaque['finishes'].value=6
        self.opaque['shadow_map'].value=5;self.opaque['step_uv'].value=1.07/depth
        self.mask=c.depth_texture((depth,depth))
        self.mask.repeat_x=self.mask.repeat_y=False
        self.mask.filter=(gl.LINEAR,gl.LINEAR);self.mask.compare_func='<='
        self.zbuf=c.framebuffer(depth_attachment=self.mask)
        def image(size,fmt='f2'):
            tex=c.texture(size,4,dtype=fmt)
            tex.filter=(gl.LINEAR,gl.LINEAR)
            tex.repeat_x=tex.repeat_y=False
            return tex
        self.smaller=(w//4,h//4)
        self.linear=image(self.size);self.glow=[image(self.smaller) for _ in range(2)]
        self.canvas=image(self.size,'f1')
        self.glowfb=[c.framebuffer([tex]) for tex in self.glow]
        self.last=c.framebuffer([self.canvas])
        self.ztex=c.depth_texture(self.size)
        self.ztex.compare_func=''
        self.ztex.filter=(gl.NEAREST,gl.NEAREST)
        self.ztex.repeat_x=self.ztex.repeat_y=False
        self.depth=c.depth_renderbuffer(self.size,samples=self.samples) if self.samples else self.ztex
        if self.samples:
            self.col=c.renderbuffer(self.size,4,samples=self.samples,dtype='f2')
            self.target=c.framebuffer([self.col],self.depth)
            self.resolved=c.framebuffer([self.linear],self.ztex)
        else:self.target=c.framebuffer([self.linear],self.depth)
        self.screen=c.vertex_array(self.finish,[]);self.soft=c.vertex_array(self.blur,[])
        self.blur['image'].value=0;self.finish['image'].value=0;self.finish['glare'].value=1
        self.finish['smoothing'].value=1
        self.finish['linear_depth'].value=2
        c.multisample=True
        self.finish['exposure'].value=.946
        self.finish['bloom'].value=bloom
        self.current=None;self.res=[];self.model=None
        c.blend_func=gl.SRC_ALPHA,gl.ONE_MINUS_SRC_ALPHA
        self.frames=0
    def clean(self):
        for a in self.res[::-1]:a.release()
        self.res=[];self.current=None
    def release(self):
        self.clean()
        self.ctx.release()
    def load(self,draw):
        if self.current is draw:return
        self.clean()
        self.current=draw
        c=self.ctx
        def add(ob):self.res.append(ob);return ob
        array=finish_array(draw)
        layers,n,_,_=array.shape
        maps=add(c.texture_array((n,n,layers),4,array.tobytes(),dtype='f1'))
        maps.build_mipmaps()
        maps.use(6)
        def batch(prog,v,tr,chart=None):
            spec='3f 3f 4f 4f 4f 4f 3f'
            layout=[(v,spec,'position','normal','color','energy','weights','joint','props')]
            if chart is not None:layout.append((chart,'3f','grain'))
            return add(c.vertex_array(prog,layout,
                     index_buffer=tr,index_element_size=4,skip_errors=True))
        v=add(c.buffer(draw.vertices));isolid=add(c.buffer(draw.opaque))
        chart=add(c.buffer(draw.texcoords)) if draw.texcoords is not None else None
        self.main=batch(self.opaque,v,isolid,chart)
        self.caster=batch(self.zpass,v,isolid)
        self.blend=batch(self.opaque,v,add(c.buffer(draw.alpha)),chart) if draw.alpha is not None else None
        floor,tr=draw.floor()
        self.floor=batch(self.opaque,add(c.buffer(floor)),add(c.buffer(tr)))
    def draw(self,sample,view,stage=True,read=True):
        draw=self.current;c=self.ctx;self.frames+=1
        h=draw.waypoints['Hips'][sample]
        p=self.opaque;z=self.zpass
        aspect=self.ratio
        self.skin.write(transpose_bytes(draw.bank[sample]))
        direction=view.direction()
        right=unit(np.cross(UP,direction))
        light=unit(direction*.84-right*.754+UP*1.36)
        spot=ortho(light,np.array([0.,1.,.422]),4.17,depth=5.)
        light_space=transpose_bytes(spot)
        self.zbuf.use();self.zbuf.clear(depth=1.)
        c.enable_only(gl.DEPTH_TEST)
        z['camera'].write(light_space)
        z['opacity'].value=float(draw.clip.opacity[sample])
        self.caster.render()
        self.mask.use(5)
        self.target.use()
        self.target.clear(.0061,.009,.016,1.,depth=1.)
        p['camera'].write(transpose_bytes(view.matrix(aspect)))
        p['light_space'].write(light_space)
        p['opacity'].value=float(draw.clip.opacity[sample])
        p['view_dir'].value=vec(direction)
        p['right_dir'].value=vec(right)
        p['key_dir'].value=vec(light)
        p['eye'].value=vec(view.d)
        p['perspective_on'].value=float(view.fov>0)
        p['hips'].value=vec(h)
        p['foot_l'].value=vec(draw.waypoints['Foot.L'][sample])
        p['foot_r'].value=vec(draw.waypoints['Foot.R'][sample])
        glow=draw.light_sources[sample]
        p['burst'].value=vec(glow[:4])
        p['burst_rgb'].value=vec(glow[4:])
        c.multisample=True
        self.main.render()
        if stage:self.floor.render()
        if self.blend is not None:
            c.enable(gl.BLEND)
            self.target.depth_mask=False
            self.blend.render()
            self.target.depth_mask=True
        c.enable_only(0)
        if self.samples:c.copy_framebuffer(self.resolved,self.target)
        if self.bloom:
            self.linear.use(0)
            self.glowfb[1].use()
            self.blur['first'].value=1
            self.soft.render(vertices=3)
            self.glow[1].use(0)
            self.glowfb[0].use()
            self.blur['first'].value=0
            self.blur['tap'].value=(1.05/self.smaller[0],0.)
            self.soft.render(vertices=3)
            self.glow[0].use(0)
            self.glowfb[1].use()
            self.blur['tap'].value=(0.,1.05/self.smaller[1])
            self.soft.render(vertices=3)
        self.linear.use(0);self.glow[1].use(1);self.ztex.use(2)
        self.finish['span'].value=float(view.height if not view.fov else -1.)
        self.last.use();self.screen.render(vertices=3)
        if read:return self.last.read(components=3,alignment=1)
    def pixels(self,frame,view):
        w,h=self.size
        return np.frombuffer(self.draw(frame,view),np.uint8).reshape(h,w,3)[::-1,:,:].copy()


def finish_array(draw):
    """Decode the authored, internal albedo images. Use the same array as WebGL."""
    if draw.texcoords is None:return np.full((1,1,1,4),255,dtype=np.uint8)
    from io import BytesIO
    from PIL import Image
    source=draw.clip
    doc=source.doc
    layers=[]
    for entry in doc['images']:
        assert 'uri' not in entry and entry['mimeType']=='image/png'
        view=doc['bufferViews'][entry['bufferView']]
        start=view.get('byteOffset',0);end=start+view['byteLength']
        assert view['buffer']==0 and 0<=start<end<=len(source.blob)
        with Image.open(BytesIO(source.blob[start:end])) as layer:
            assert layer.format=='PNG' and layer.width==layer.height and layer.width in (128,256,512,1024)
            layers.append(layer.convert('RGBA'))
    n=max(v.width for v in layers)
    return np.stack([np.asarray(v.resize((n,n),Image.Resampling.LANCZOS)) for v in layers])

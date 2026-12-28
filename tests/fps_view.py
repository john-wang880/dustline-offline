"""Rasterize the projected view-model masks for the gameplay camera, independent of Godot.

Solid shapes, arms and temporary sweeps are three different labels. All
visibility values are ratios of the full frame, not wireframe bounds.
"""
import argparse,sys,csv,json,time
from pathlib import Path
import moderngl as gl
import numpy as np
from math import sin,cos
from PIL import Image,ImageDraw
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from screen.take import Clip,lens,transpose_bytes
from ledger import ROOT
from dustline.framing import config,PRESETS,camera_at
VSHADER="""#version 330
layout(std140) uniform Skeleton {mat4 node[256];};
uniform mat4 view;
uniform int release_items;
in vec3 position;
in vec4 bones;
in vec4 weights;
in vec3 rgb;
out vec3 label;
void main(){
    mat4 t=node[int(bones.x)]*weights.x;
    if(weights.y>0.)t+=node[int(bones.y)]*weights.y;
    if(weights.z>0.)t+=node[int(bones.z)]*weights.z;
    if(weights.w>0.)t+=node[int(bones.w)]*weights.w;
    label=rgb;
    gl_Position=(release_items>0 && label.g<.5) ? vec4(2.,2.,2.,1.) : view*t*vec4(position,1.);
}
"""
F_SHADER="""#version 330
in vec3 label;
out vec4 rgb;
void main(){rgb=vec4(label,1.);}
"""
DIMS=(160,90)
PALETTE=np.array([[22,34,47],[241,170,86],[106,184,205],[211,77,101]],'uint8')
def projection(p,w,h):
    x,y,z,pitch,yaw,fov,*near=p
    direction=np.array([cos(pitch)*sin(yaw),-sin(pitch),cos(pitch)*cos(yaw)])
    pos=np.array([x,y,z])
    return transpose_bytes(lens(pos,pos+direction,w/h,fov,near[0] if near else .048,65.))

class Probe:
    def __init__(self,w,h):
        self.w=w;self.h=h
        c=self.ctx=gl.create_standalone_context(backend='egl',require=330)
        self.prog=p=c.program(vertex_shader=VSHADER,fragment_shader=F_SHADER)
        p['Skeleton'].binding=0
        self.mats=c.buffer(reserve=256*64,dynamic=True)
        self.mats.bind_to_uniform_block(0)
        self.fb=c.simple_framebuffer((w,h),components=4,dtype='f1')
        c.enable(gl.DEPTH_TEST)
        self.fb.use();self.loaded=[]
    def load(self,clip):
        c=self.ctx
        for item in self.loaded[::-1]:item.release()
        self.loaded=[]
        self.clip=clip
        self.bank=clip.matrix_bank()
        self.last=None
        arrays=[];idx=[];count=0
        for i,skin,m,attrs,tri in clip.primitives():
            name=clip.nodes[i]['name']
            if skin and name[5:7] not in ['04','05']:continue
            pos=attrs['POSITION'];n=len(pos)
            a=np.zeros((n,14),'f')
            a[:,:3]=pos
            if skin:
                a[:,3:7]=attrs['JOINTS_0']
                a[:,7:11]=attrs['WEIGHTS_0']
                a[:,12]=1
            else:
                a[:,3]=len(clip.joints)+i
                a[:,7]=1.
                # FX objects fold to 1e-5 in neutral poses.
                fx=any(k in name for k in ('Shot','Sweep','Ring',' FX '))
                a[:,13 if fx else 11]=1
            arrays.append(a);idx.append(tri.astype(np.uint32)+count);count+=n
        verts=c.buffer(np.concatenate(arrays))
        elems=c.buffer(np.concatenate(idx))
        self.vao=c.vertex_array(self.prog,[(verts,'3f 4f 4f 3f','position','bones','weights','rgb')],index_buffer=elems)
        self.loaded.extend([verts,elems,self.vao])
        self.hip=config(clip)
    def sample(self,f,settings):
        self.mats.write(transpose_bytes(self.bank[f]))
        a,b=self.clip.span.get('throw',(0,0))
        self.prog['release_items'].value=int(a<=f<b and (f-a)/(b-a-1)>.61)
        if settings!=self.last:
            self.prog['view'].write(projection(settings,self.w,self.h));self.last=settings
        self.fb.clear()
        self.vao.render()
        img=np.frombuffer(self.fb.read(components=3,alignment=1),dtype=np.uint8).reshape(self.h,self.w,3)[::-1]
        return img

def measure(buf):
    w,h=buf.shape[1],buf.shape[0]
    visible=np.any(buf,axis=2)
    c=int(np.any(visible[h//2-2:h//2+2,w//2-2:w//2+2]))
    hbuf,wbuf=np.nonzero(buf[:,:,0])
    return np.array([np.mean(visible),len(wbuf)/(w*h),c,
                wbuf.mean()/w if len(wbuf) else -1,hbuf.mean()/h if len(wbuf) else -1,
                hbuf.min()/h if len(hbuf) else -1,np.max(visible[:h//3].sum(1))/w,
                np.mean(visible[-1])])
def report(probe,all_frames):
    c=probe.clip; settings=probe.hip
    frames,stamps,labels=[],[],[]
    for tag,(lo,hi) in c.span.items():
        if tag=='Preview' or tag in ['recover','rest']:continue
        if not all_frames and tag not in ['aim','reload','power','throw','shoot','slash']:continue
        if all_frames:seq=range(lo,hi)
        elif tag=='aim':seq=[c.sample(tag)]
        else:seq=list(range(lo,hi,max(1,(hi-lo)//4)))
        for f in seq:
            labels.append(tag)
            stamps.append(f+1)
            frames.append(measure(probe.sample(f,camera_at(c,settings,f))))
    a=np.stack(frames)
    aim=measure(probe.sample(c.sample('aim'),settings['hip']))
    ads=measure(probe.sample(c.sample('zoom' if 'zoom' in c.span else 'aim'),settings['aim']))
    high=int(np.argmax(a[:,0]))
    idle_frames=a[[i for i,x in enumerate(labels) if x=='aim']]
    return dict(id=c.code,preset=settings['kind'],tested=len(a),peak_clip=labels[high],idle=aim[0],
        visible=aim[1],center_free=1-int(idle_frames[:,2].max()),mean_x=aim[3],mean_y=aim[4],top=aim[5],
        low_edge=aim[7],peak=a[high,0],frame=stamps[high],high_width=a[:,6].max(),
        reload=max([r[0] for f,r in zip(stamps,a) if c.span.get('reload',(0,0))[0]<f<=c.span.get('reload',(0,0))[1]] or [0]),
        ads=ads[0],ads_body=ads[1],ads_clear=1-int(ads[2]))

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument('--only',default='')
    ap.add_argument('--report',type=Path)
    ap.add_argument('--images',type=Path)
    ap.add_argument('--all-frames',action='store_true')
    ap.add_argument('--check',action='store_true')
    ap.add_argument('--width',type=int,default=DIMS[0])
    ap.add_argument('--height',type=int,default=DIMS[1])
    ap.add_argument('--frames',default='aim:50,ads:50,action:44,reload:48')
    args=ap.parse_args()
    probe=Probe(args.width,args.height)
    paths=sorted((ROOT/'playback').glob('*.glb'))
    if args.only:
        paths=[p for key in args.only.split(',') for p in paths if p.stem.startswith(key)]
    rows=[];index=json.loads(PRESETS.read_text()) if args.check else None
    if args.images:args.images.mkdir(parents=True,exist_ok=True)
    now=time.monotonic()
    for p in paths:
        c=Clip(p);probe.load(c)
        if index:assert probe.hip==index[c.code],c.code
        if args.report:
            row=report(probe,args.all_frames)
            rows.append({k:round(float(v),6) if isinstance(v,np.floating) else v for k,v in row.items()})
        if args.images:
            pieces=[]
            for key in args.frames.split(','):
                tag,t=key.split(':')
                mode='aim' if tag=='ads' else 'hip'
                if tag=='ads':tag='zoom' if 'zoom' in c.span else 'aim'
                if tag=='action':tag=next(k for k in ('power','throw','pull','shoot') if k in c.span)
                if tag=='reload' and tag not in c.span:tag='slash' if 'slash' in c.span else 'throw' if 'throw' in c.span else 'aim'
                f=c.sample(tag,float(t)*.01)
                img=probe.sample(f,probe.hip[mode] if mode=='aim' else camera_at(c,probe.hip,f))
                pixels=PALETTE[((img[:,:,0]>0)+2*(img[:,:,1]>0)+3*(img[:,:,2]>0)).astype(int)]
                h,w=pixels.shape[:2]
                pixels[h//2-2:h//2+3,w//2]=245
                pixels[h//2,w//2-2:w//2+3]=245
                pic=Image.fromarray(pixels)
                ImageDraw.Draw(pic).text((3,1),c.code+' '+str(f+1)+(' ADS' if mode=='aim' else ''),fill='#ddeef6')
                pieces.append(np.asarray(pic))
            Image.fromarray(np.concatenate(pieces,axis=1)).save(args.images/(p.stem+'.png'))
        if len(rows) and len(rows)%20==0:print('LENS_CHECK',len(rows),p.stem,round(time.monotonic()-now,1),flush=True)
    if args.report:
        with args.report.open('w',encoding='utf-8-sig') as f:
            wr=csv.DictWriter(f,fieldnames=rows[0],lineterminator='\n')
            wr.writeheader();wr.writerows(rows)
        print('LENS_OK',len(rows),'poses',sum(x['tested'] for x in rows),'peak',max(x['peak'] for x in rows),flush=True)

if __name__=='__main__':main()

"""Batch the skinned and rigid surfaces of one sample for a GL 3.3 stage."""
from pathlib import Path
from dataclasses import dataclass
import numpy as np
from sampler import Clip
from math import radians,sin,cos,tan
UP=np.array([0.,1.,0.],dtype='f')
def unit(v):
    a=np.asarray(v,dtype='f')
    return a/max(.000001,float(np.linalg.norm(a)))
def basis(eye):
    d=unit(eye);right=unit(np.cross(UP,d));up=unit(np.cross(d,right))
    return np.stack([right,up,d])
def ortho(d,center,height,ratio=1.,depth=10.):
    axes=basis(d)
    a=np.eye(4,dtype='f')
    a[:3,:3]=axes*np.array([2/(height*ratio),2/height,-1/depth],dtype='f')[:,None]
    a[:3,3]=-a[:3,:3]@np.asarray(center)
    return a
def lens(point,target,ratio,fov=60.,near=.018,far=50.):
    bz=basis(np.asarray(point)-np.asarray(target))
    view=np.eye(4,dtype='f');view[:3,:3]=bz
    view[:3,3]=-bz@np.asarray(point)
    f=1/tan(radians(fov/2))
    perspective=np.array([[f/ratio,0.,0.,0.],[0.,f,0.,0.],[0.,0.,-(far+near)/(far-near),-2*far*near/(far-near)],[0.,0.,-1.,0.]],'f')
    return perspective@view
def transpose_bytes(v):return np.ascontiguousarray(v.swapaxes(-1,-2),'f').tobytes()
def vec(v):return tuple(float(x) for x in v)
def cube(lo,hi):
    return np.where(np.array([[j&1,j&2,j&4] for j in range(8)],bool),hi,lo)
@dataclass
class View:
    d:tuple
    center:tuple
    height:float
    fov:float=0.
    def matrix(self,ratio):
        if self.fov:return lens(self.d,self.center,ratio,self.fov)
        return ortho(self.d,self.center,self.height,ratio)
    def direction(self):
        return unit(np.array(self.d)-np.array(self.center)) if self.fov else unit(self.d)
    @classmethod
    def fit(cls,points,d,ratio,pad=1.11):
        axes=basis(d)
        trimmed=points@axes.T
        a=trimmed.min(axis=0);b=trimmed.max(axis=0)
        target=axes.T@((a+b)/2)
        size=max((b[0]-a[0])/ratio,b[1]-a[1])
        return cls(d,vec(target),max(size*pad,.08))

class Draw:
    def __init__(self,clip):
        self.clip=clip
        self.bank=clip.matrix_bank()
        self.skin_count=n=len(clip.joints)
        self.waypoints={key:clip.position(key) for key in ('Hips','Hand.L','Hand.R','Foot.L','Foot.R','Head','UpperChest')}
        assert self.bank.shape[1]<=256,self.bank.shape
        # 3+3+4+4+4+4+3 floats shared by both passes.
        arrays=[];solid=[];blend=[];start=0
        charts=[];self.texcoords=None
        self.lights=[];self.regions=[]
        for i,skin,material,attr,tri in clip.primitives():
            name=clip.nodes[i]['name']
            mat=clip.materials[material]
            pbr=mat['pbrMetallicRoughness']
            col=np.array(pbr.get('baseColorFactor',[1.,1.,1.,1.]),'f')
            rough=pbr.get('roughnessFactor',1.)
            metal=pbr.get('metallicFactor',1.)
            ev=mat.get('extensions',{}).get('KHR_materials_emissive_strength',{}).get('emissiveStrength',1.)
            emission=np.array(mat.get('emissiveFactor',[0,0,0]),'f')*ev
            fade=clip.code=='V004' and skin and mat['name'].split(' ')[-1] not in ('light','glow','heart')
            pts=attr['POSITION'];count=len(pts)
            ar=np.zeros((count,25),np.float32)
            ar[:,:3]=pts;ar[:,3:6]=attr['NORMAL'];ar[:,6:10]=col
            if 'COLOR_0' in attr:ar[:,6:10]*=attr['COLOR_0']
            ar[:,10:13]=emission;ar[:,13]=metal
            if 'baseColorTexture' in pbr:
                texture=pbr['baseColorTexture']
                image=clip.doc['textures'][texture['index']]['source']
                uv=attr['TEXCOORD_%d'%texture.get('texCoord',0)]
                assert uv.shape==(count,2) and np.isfinite(uv).all()
                assert 0<=image<len(clip.doc['images'])<=8
                charts.append((start,uv,image))
            if skin:
                ar[:,14:18]=attr['WEIGHTS_0'];ar[:,18:22]=attr['JOINTS_0']
            else:
                ar[:,14]=1.;ar[:,18]=i+n
                if emission.max()>1.75 and col[3]>.12:
                    self.lights.append((i+n,pts.mean(0),emission))
            ar[:,22:25]=[rough,float(fade),1.]
            arrays.append(ar)
            if col[3]<.994:blend.append(tri.astype(np.uint32)+start)
            else:solid.append(tri.astype(np.uint32)+start)
            start+=count
        self.vertices=np.concatenate(arrays)
        if charts:
            self.texcoords=np.zeros((len(self.vertices),3),np.float32)
            for offset,uv,idx in charts:
                arr=self.texcoords[offset:offset+len(uv)]
                arr[:,:2]=uv
                arr[:,2]=idx+1
        self.opaque=np.concatenate(solid)
        self.alpha=np.concatenate(blend) if blend else None
        self.light_sources=self.lighting()
    def lighting(self):
        output=[]
        # Paired props carry separate one-frame muzzle anchors. Their visible
        # trails can overlap on the intervening frame. Neither the centre of
        # the trails nor the glow of the other hand is a shot marker.
        muzzles={i+self.skin_count for i,node in enumerate(self.clip.nodes)
                 if node.get('name','').endswith(('光效 · 碎光 · 左','光效 · 碎光 · 右'))}
        if muzzles:assert len(muzzles)==2,(self.clip.code,muzzles)
        for k,p,c in self.lights:
            if muzzles:
                if k not in muzzles:continue
                p=np.zeros(3,dtype='f')
            tf=self.bank[:,k];mag=np.linalg.norm(tf[:,:3,0],axis=1)
            if mag.min()>.03:continue
            strength=np.minimum(1.,mag)
            output.append((strength,tf[:,:3,:3]@p+tf[:,:3,3],c))
        if not output:return np.zeros((self.clip.length,7),'f')
        weights=np.stack([x[0] for x in output])
        centers=np.stack([x[1] for x in output])
        shades=np.stack([unit(x[2]) for x in output])
        values=weights/np.maximum(weights.sum(0,keepdims=True),.0001)
        return np.concatenate([(values[:,:,None]*centers).sum(0),weights.max(0)[:,None]*1.32,values.T@shades],axis=1)
    def shape(self,i,selection=None,fx=True):
        ar=self.vertices if selection is None else self.vertices[selection]
        if not fx:
            ar=ar[ar[:,18]<self.skin_count]
        n=len(ar)
        pts=np.zeros((n,3),'f')
        mats=self.bank[i]
        active=np.linalg.norm(mats[:,:3,0],axis=1)>.00002
        valid=active[ar[:,18].astype(np.int32)]
        for j in range(4):
            mask=ar[:,14+j]>0.
            if not mask.any():continue
            tf=mats[ar[mask,18+j].astype(np.int32)]
            out=np.einsum('vij,vj->vi',tf[:,:3,:3],ar[mask,:3])+tf[:,:3,3]
            pts[mask]+=out*ar[mask,14+j,None]
        return pts[valid]
    def floor(self):
        ar=np.zeros((4,25),np.float32)
        ar[:,:3]=[[-100,-.004,-100],[-100,-.004,100],[100,-.004,100],[100,-.004,-100]]
        ar[:,4]=1.;ar[:,9]=1.;ar[:,24]=-1
        return ar,np.array([0,1,2,2,3,0],np.uint32)

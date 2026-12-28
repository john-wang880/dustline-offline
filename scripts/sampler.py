"""Read the packed full-rate GLBs in this project.

This is a small verifier and skin-matrix source for the offline previews.
Geometry, joint palettes and material channels are read directly from the
exports, without relying on the original Blender construction scripts.
It intentionally supports only this project's unsparsed, interleaved-free
buffers and linear, synchronised 24 fps tracks.
"""
from pathlib import Path
import numpy as np
import json,struct,math
TYPES={5120:'i1',5121:'u1',5122:'<i2',5123:'<u2',5125:'<u4',5126:'<f4'}
FIELDS={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
IDENTITY=np.eye(4,dtype=np.float32)
def trs(t,r,s):
    # glTF is column-vector TRS, quaternions are XYZW.
    x,y,z,w=np.moveaxis(r,-1,0)
    n=2./np.maximum(x*x+y*y+z*z+w*w,1.e-10)
    mat=np.broadcast_to(IDENTITY,(*t.shape[:-1],4,4)).copy()
    mat[...,0,0]=1-n*(y*y+z*z)
    mat[...,0,1]=n*(x*y-w*z)
    mat[...,0,2]=n*(x*z+w*y)
    mat[...,1,0]=n*(x*y+w*z)
    mat[...,1,1]=1-n*(x*x+z*z)
    mat[...,1,2]=n*(y*z-w*x)
    mat[...,2,0]=n*(x*z-w*y)
    mat[...,2,1]=n*(y*z+w*x)
    mat[...,2,2]=1-n*(x*x+y*y)
    mat[...,:3,:3]*=s[...,None,:]
    mat[...,:3,3]=t
    return mat
def tree(nodes):
    parents=[-1]*len(nodes)
    for i,n in enumerate(nodes):
        for c in n.get('children',[]):
            if parents[c]!=-1:raise ValueError('Multiple parents')
            parents[c]=i
    order=[i for i,p in enumerate(parents) if p<0]
    for i in order:order.extend(nodes[i].get('children',[]))
    assert len(order)==len(nodes)
    return parents,order

class Clip:
    def __init__(self,source):
        self.path=Path(source)
        with self.path.open('rb') as f:
            magic,version,n,size,k=struct.unpack('<4sIII4s',f.read(20))
            assert magic==b'glTF' and version==2 and k==b'JSON'
            self.doc=json.loads(f.read(size))
            data,k=struct.unpack('<I4s',f.read(8));self.blob=f.read()
            assert len(self.blob)==data==n-size-28 and k==b'BIN\0'
        d=self.doc;info=d['asset']['extras']
        self.code=info['id'];self.fps=info['fps'];self.takes=info['takes']
        self.span={t['key']:(t['start']-1,t['end']) for t in self.takes}
        self.length=self.takes[-1]['end'];self.span['Preview']=(0,self.length)
        self.nodes=d['nodes'];self.materials=d['materials'];self.meshes=d['meshes']
        self.names={n['name']:i for i,n in enumerate(d['nodes'])}
        self.parents,self.order=tree(self.nodes)
        assert self.fps==24 and len(d['skins'])==1
        self.joints=d['skins'][0]['joints']
        self.inverse=self.read(d['skins'][0]['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
        self.world=self.evaluate()
        self.joint_mats=self.world[:,self.joints]@self.inverse
        self.opacity=np.ones(self.length,dtype=np.float32)
        if (rule:=info.get('opacity')):
            a,b=self.span[rule['clip']]
            time=np.linspace(0,1,b-a)
            # The opacity transitions in Blender use clamped smoothstep easing.
            keys=rule['normalizedTime'];vals=rule['alpha']
            for i in range(1,len(keys)):
                k=(time>=keys[i-1])&(time<=keys[i])
                u=(time[k]-keys[i-1])/(keys[i]-keys[i-1])
                self.opacity[a:b][k]=vals[i-1]+(vals[i]-vals[i-1])*u*u*(3-2*u)
    def read(self,idx):
        a=self.doc['accessors'][idx]
        v=self.doc['bufferViews'][a['bufferView']]
        width=FIELDS[a['type']]
        dtype=np.dtype(TYPES[a['componentType']])
        offset=v.get('byteOffset',0)+a.get('byteOffset',0)
        stride=v.get('byteStride',width*dtype.itemsize)
        assert v['buffer']==0 and stride==width*dtype.itemsize and not a.get('sparse')
        assert a.get('byteOffset',0)+a['count']*stride<=v['byteLength']
        raw=np.frombuffer(self.blob,dtype,count=a['count']*width,offset=offset).reshape(-1,width)
        if a.get('normalized'):
            return np.maximum(-1.,raw.astype(np.float32)/np.float32(np.iinfo(dtype).max))
        return raw
    def evaluate(self):
        extra=[]
        values={}
        for name,default in [('translation',[0,0,0]),('rotation',[0,0,0,1]),('scale',[1,1,1])]:
            initial=np.array([n.get(name,default) for n in self.nodes],dtype=np.float32)
            values[name]=np.broadcast_to(initial,(self.length,*initial.shape)).copy()
        anim=self.doc['animations'][0]
        assert anim['name']=='Preview'
        verified=set()
        for ch in anim['channels']:
            sampler=anim['samplers'][ch['sampler']]
            assert sampler.get('interpolation','LINEAR')=='LINEAR'
            node=ch['target']['node'];key=ch['target']['path']
            index=sampler['input']
            if index not in verified:
                stamps=self.read(index)[:,0]
                assert len(stamps)==self.length and np.allclose(stamps,np.arange(self.length)/24,atol=1e-5)
                verified.add(index)
            values[key][:,node]=self.read(sampler['output'])
        world=trs(values['translation'],values['rotation'],values['scale'])
        for i in self.order:
            if 'matrix' in self.nodes[i]:
                world[:,i]=np.array(self.nodes[i]['matrix']).reshape(4,4).T
            p=self.parents[i]
            if p>=0:world[:,i]=world[:,p]@world[:,i]
        assert np.isfinite(world).all()
        return world
    def position(self,name):
        return self.world[:,self.names[name],:3,3]
    def sample(self,key,t=.5):
        a,b=self.span[key]
        return a+round((b-a-1)*t)
    def matrix_bank(self):
        return np.concatenate([self.joint_mats,self.world],axis=1)
    def primitives(self):
        for i,node in enumerate(self.nodes):
            if 'mesh' not in node:continue
            for p in self.meshes[node['mesh']]['primitives']:
                assert p.get('mode',4)==4
                yield i,'skin' in node,p['material'],{k:self.read(x) for k,x in p['attributes'].items()},self.read(p['indices']).ravel()
    def bounds(self,use_fx=True):
        # Bound weighted vertices by the union of per-joint transformed rest boxes.
        # Skin weights are positive and normalised, so their blend is enclosed.
        n=len(self.joints)
        lo=np.full((len(self.nodes)+n,3),np.inf,np.float32);hi=-lo
        for i,skin,_,a,_ in self.primitives():
            if not use_fx and ' FX ' in self.nodes[i]['name']:continue
            pts=a['POSITION']
            if not skin:
                lo[n+i]=np.minimum(lo[n+i],pts.min(axis=0))
                hi[n+i]=np.maximum(hi[n+i],pts.max(axis=0))
            else:
                for j in range(4):
                    valid=a['WEIGHTS_0'][:,j]>0
                    joints=a['JOINTS_0'][valid,j]
                    pos=pts[valid]
                    np.minimum.at(lo,joints,pos);np.maximum.at(hi,joints,pos)
        active=lo[:,0]<=hi[:,0]
        mats=self.matrix_bank()[:,active]
        mid=(lo[active]+hi[active])/2
        rad=(hi[active]-lo[active])/2
        placed=(mats[:,:,:3,:3]@mid[:,:,None])[...,0]+mats[:,:,:3,3]
        radius=(np.abs(mats[:,:,:3,:3])@rad[:,:,None])[...,0]
        active=np.max(np.abs(mats[:,:,:3,:3]),axis=(2,3))>.00002
        return (np.where(active[:,:,None],placed-radius,np.inf).min(axis=1),
                np.where(active[:,:,None],placed+radius,-np.inf).max(axis=1))
if __name__=='__main__':
    import sys
    for path in sys.argv[1:]:
        c=Clip(path);lo,hi=c.bounds()
        print(c.code,c.length,len(c.nodes),len(c.joints),np.round(lo.min(0),3),np.round(hi.max(0),3),round(float(c.opacity.min()),3))


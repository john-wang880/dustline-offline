"""Read rigid 24 fps object animations and fit a single continuous product shot."""
from pathlib import Path
import json, struct, math
import numpy as np
from sampler import Clip,tree
from .take import View,basis,vec
from .direct import outline

class PropClip(Clip):
    def __init__(self,source):
        self.path=Path(source)
        with self.path.open('rb') as f:
            magic,version,n,size,tag=struct.unpack('<4sIII4s',f.read(20))
            assert (magic,version,tag)==(b'glTF',2,b'JSON')
            self.doc=doc=json.loads(f.read(size))
            length,chunk=struct.unpack('<I4s',f.read(8))
            self.blob=f.read()
            assert length==len(self.blob)==n-size-28 and chunk==b'BIN\0'
        meta=doc['asset']['extras']
        assert meta['series']=='Archive16' and meta['edition']==2
        self.code=meta['id'];self.fps=meta['fps'];self.length=meta['frames']
        assert self.path.stem==self.code and (self.length,self.fps)==(48,24)
        self.span={'Preview':(0,self.length)}
        self.nodes=doc['nodes'];self.materials=doc['materials'];self.meshes=doc['meshes']
        self.names={v['name']:n for n,v in enumerate(self.nodes)}
        self.parents,self.order=tree(self.nodes)
        assert not doc.get('skins')
        self.joints=[]
        self.world=self.evaluate()
        self.opacity=np.ones(self.length,'f')
    def matrix_bank(self):
        return self.world
    def position(self,name):
        # The renderer shares a uniform layout with full-body takes. Floor
        # and contact shadows are disabled in a suspended product shot.
        return np.zeros((self.length,3),dtype=np.float32)

def prop_plan(draw,ratio):
    vertices,shown,_=outline(draw)
    length=draw.clip.length
    x=np.arange(length,dtype=np.float64)/(length-1)
    narrow=draw.clip.code.startswith(('C','D'))
    # Soft, periodic azimuth and elevation. Frame 1 and 48 match exactly.
    yaw=(.14 if narrow else .09)+(.47 if narrow else .32)*np.cos(2*np.pi*x-.26)
    pitch=.154+.073*np.sin(2*np.pi*x)
    directions=np.column_stack([np.sin(yaw),np.tan(pitch),np.cos(yaw)]).astype('f')
    directions[-1]=directions[0]
    axes=np.stack([basis(v) for v in directions])
    projected=vertices@axes.transpose(0,2,1)
    lo=projected[shown].min(0)
    hi=projected[shown].max(0)
    center=(lo+hi)*.5
    height=max((hi[0]-lo[0])/ratio,hi[1]-lo[1])*(1.122 if narrow else 1.095)
    assert .02<height<6.,(draw.clip.code,height)
    frames=[View(vec(direction),vec(ax.T@center),float(height)) for direction,ax in zip(directions,axes)]
    # Use all active vertices to guard against missing a narrow blade,
    # tracer, spark or folding sight canted between outline samples.
    peak=0.
    for i,cam in enumerate(frames):
        points=draw.shape(i)
        assert len(points)>0
        view=cam.matrix(ratio)
        xy=points@view[:2,:3].T+view[:2,3]
        peak=max(float(np.abs(xy).max()),peak)
    if peak>.948:
        frames=[View(frame.d,frame.center,frame.height*peak/.945) for frame in frames]
    assert frames[0]==frames[-1]
    return frames

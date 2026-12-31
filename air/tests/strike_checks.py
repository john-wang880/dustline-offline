"""Check view-space sockets and the projection of the overhead weapon takes."""
import argparse
import json
import struct
import sys
import zlib
from pathlib import Path
import numpy as np

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
from strike import OVERHEAD
from pose_pages import restore


def project(q, angle):
    z = -q[:, 2]
    keep = z > .022
    assert keep.any()
    scale = 360 / np.tan(np.deg2rad(angle/2))
    screen = q[keep,:2] * [scale,-scale] / z[keep,None] + [640,360]
    visible = (screen[:,0] >= 0) & (screen[:,0] <= 1280) & (screen[:,1] >= 0) & (screen[:,1] <= 720)
    return visible.sum()/len(q), screen[visible]


def inspect(folder, book, key):
    item=book["weapons"][key]
    def take(ref):
        bank,start,size=ref
        with (folder/book["banks"][bank]).open("rb") as src:
            src.seek(start)
            return zlib.decompress(src.read(size))
    pages=[take(code) for code in book.get("poses", [])]
    blob=restore(item, take(item["block"]), pages)
    columns=8+12*(39+len(item["sections"]))
    frames=item["frames"]
    samples=np.frombuffer(blob, "<f4", frames*columns).reshape(frames,columns)
    assert np.isfinite(samples).all()
    matrices=samples[:,8:].reshape(frames,-1,3,4)
    pos=samples.nbytes
    nv,ni=struct.unpack_from("<II",blob,pos)
    assert nv>0 and ni%3==0
    blade=np.frombuffer(blob,"<f4",nv*8,pos+8).reshape(nv,8)
    edge=np.column_stack([blade[:,:3],np.ones(nv)])
    first,last=item["clips"]["power"]
    contact=round(first+item["cut"][1]*(last-first))
    grip=matrices[first:last+1,39,:,:3]
    # No non-uniform scaling or mirroring at the force peak.
    gram=grip @ grip.transpose(0,2,1)
    assert np.max(abs(gram-gram[0])) < .0003,(key,'non-rigid grip')
    path=matrices[first:last+1,39,:,3]
    jumps=np.linalg.norm(np.diff(path,axis=0),axis=1)
    minimum=1.
    for frame in range(first,last+1):
        world=edge @ matrices[frame,39].T
        ratio,screen=project(world,samples[frame,0])
        minimum=min(minimum,ratio)
        if frame==contact:
            assert ratio>.80,(key,'obscured edge at contact',ratio)
            width=np.linalg.norm(np.ptp(screen,axis=0))
    return round(minimum*100,1),round(width),round(float(max(jumps)),3)


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("data",type=Path)
    a=p.parse_args()
    book=json.loads((a.data/"kit.json").read_text())
    for code in sorted(OVERHEAD):
        print(code,*inspect(a.data,book,code))
    print("Overhead takes verified",len(OVERHEAD))

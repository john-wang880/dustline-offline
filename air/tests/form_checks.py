"""Run on the completed kit. Check mesh addresses and the coupled grip
after pose de-duplication and the final 32-bit float conversion."""
import argparse
import json
from pathlib import Path
import struct
import sys
import zlib

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
from pose_pages import restore


def load(root, thrown=False):
    book=json.loads((root/"kit.json").read_bytes())
    banks=[(root/f).read_bytes() for f in book["banks"]]

    def unpack(ref):
        i,start,n=ref
        return zlib.decompress(banks[i][start:start+n])

    pages=[unpack(code) for code in book["poses"]]
    assert set(book["forms"])=={f"H{i:03}" for i in range(1,28)}
    entries=book["forms"] if not thrown else {k:v for k,v in book["weapons"].items() if k.startswith("D")}
    for code,item in sorted(entries.items()):
        base={} if thrown else book["weapons"][item["base"]]
        rec={**base,**item}
        data=restore(rec,unpack(item["block"]),pages)
        count=39+len(item["sections"])
        stride=8+12*count
        n=rec["frames"]
        rows=np.frombuffer(data,"<f4",n*stride).reshape(n,-1)
        assert np.isfinite(rows).all()
        view=np.tile(np.eye(4),(n,count,1,1))
        view[:,:,:3,:]=rows[:,8:].reshape(n,count,3,4)
        offset=rows.nbytes
        parts=[]
        for _ in rec["sections"]:
            size,length=struct.unpack_from("<II",data,offset)
            assert 0<size<65536 and length>0 and not length%3,code
            geom=np.frombuffer(data,"<f4",size*8,offset+8).reshape(-1,8)
            offset+=8+32*size
            assert np.isfinite(geom[:,:6]).all() and np.abs(geom[:,:3]).max()<8,code
            indices=np.frombuffer(data,"<u2",length,offset)
            offset+=2*length
            assert indices.max()<size,code
            parts.append(geom[:,:3])
        assert offset==len(data),code
        yield code,rec,rows,view,parts


def measure(root):
    frames=0
    for code,rec,rows,view,parts in load(root):
        frames+=len(rows)
        if code not in ["H001","H007","H008","H009"]:
            continue
        assert len(parts)==1 and rec["base"]=="C035"
        assert np.min(np.linalg.det(view[:,39,:3,:3]))>.99
        # After the thumbs close around the handle both wrists must stay
        # aligned with the same solid mount through every swing and return.
        grip=np.linalg.inv(view[:,39])[:,None]@view[:,[4,23]]
        hand_drift=0
        for clip,(lo,hi) in rec["clips"].items():
            if clip=="link":
                continue
            hand_drift=max(hand_drift,float(np.abs(grip[lo:hi+1]-grip[12]).max()))
            if clip in ("power","slash"):
                key=round(lo+(hi-lo)*(.515625 if clip=="power" else .3269231))
                for i in range(lo,hi+1):
                    transform=view[i,39]
                    v=parts[0]@transform[:3,:3].T+transform[:3,3]
                    assert -v[:,2].max()>.035,(code,clip,i)
                    screen=v[:,:2]/-v[:,2,None]*360/np.tan(np.deg2rad(rows[i,0])*.5)
                    inside=(np.abs(screen[:,0])<640)&(np.abs(screen[:,1])<360)
                    assert inside.mean()>.26,(code,clip,i)
                    if i==key:
                        assert np.min(np.linalg.norm(screen,axis=1))<44,(code,clip,i)
        assert hand_drift<.00004,(code,hand_drift)
        print(code,len(parts[0]),"vertices, max matrix error",round(hand_drift,7))
    print("27 appearances verified,",frames,"frames")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("data",type=Path)
    measure(p.parse_args().data)

"""Check world-space handoff against unpacked meshes and animation tracks."""
import argparse
from pathlib import Path

import numpy as np

from form_checks import load


def check(data):
    count=0
    for key,rec,rows,view,parts in load(data,thrown=True):
        count+=1
        pose=rec['shell']
        at=pose['at']
        start,end=rec['clips']['throw']
        assert at==round(start+.595*(end-start))
        pivot=np.asarray(pose['pivot'])
        assert np.isfinite(pivot).all()
        visible=[]
        for j,verts in enumerate(parts):
            released=view[at,39+j,:3]
            late=view[at+6,39+j,:3]
            flight=verts@late[:,:3].T+late[:,3]
            # After separation no moving piece can remain attached to the wrist.
            if flight[:,2].mean()<-1.1 and np.max(np.ptp(flight,axis=0))>.0001:
                assert j in pose['parts'],(key,j)
            if j not in pose['parts'] or np.max(np.abs(released[0,:3]))<.0001:
                continue
            points=verts@released[:,:3].T+released[:,3]
            visible.append((points-pivot)*pose['scale'])
        mesh=np.concatenate(visible)
        assert np.isfinite(mesh).all()
        assert np.abs(mesh.min(axis=0)+mesh.max(axis=0)).max()<.0001,key
        assert abs(np.linalg.norm(mesh,axis=1).max()-.089)<.00008,key
        assert np.min(np.ptp(mesh,axis=0))>.027,key
    assert count==19
    print(count,"released shells aligned with their collision radius")


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("data",type=Path)
    check(p.parse_args().data)

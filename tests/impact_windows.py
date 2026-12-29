"""Compute portable animation windows from the raw glTF accessors."""
from pathlib import Path
import sys,json
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from sampler import Clip

folder=Path(sys.argv[1]).resolve()
out={}
for i in range(1,9):
    uid=f'V{i:03d}'
    c=Clip(folder/(uid+'.glb'))
    assert c.code==uid and c.fps==24 and len(c.joints)>50,uid
    idx=[i for i,n in enumerate(c.nodes) if ' FX ' in n['name']]
    order=[int(c.nodes[k]['name'].split(' FX ')[1].split()[0]) for k in idx]
    assert sorted(order)==list(range(1,len(order)+1)) and 1<len(order)<52,(uid,order)
    scale=np.linalg.norm(c.world[:,idx,:3,:3],axis=2)
    active=scale.min(axis=2)>.00002
    assert active.any(axis=0).all(),uid
    masks=active.astype(np.int64)@(1 << (np.asarray(order,np.int64)-1))
    for j,k in enumerate(idx):
        modes=c.nodes[k]['extras']['动作'].split()
        allowed=np.zeros(c.length,dtype=bool)
        for key in modes:
            a,b=c.span[key]
            assert active[a:b,j].any(),(uid,order[j],key)
            allowed[a:b]=True
        assert not active[~allowed,j].any(),(uid,order[j],'out of take')
    clips={k:dict(num=b-a,masks=masks[a:b].tolist()) for k,(a,b) in c.span.items()}
    assert set(clips)=={x['name'] for x in c.doc['animations']}
    out[uid]=dict(clips=clips,fx=len(idx),bones=len(c.joints),frames=c.length)
    print('FX_WINDOWS',uid,len(idx),'nodes',c.length,'frames',len(clips),'clips',flush=True)
Path(sys.argv[2]).write_text(json.dumps(out,separators=(',',':')))

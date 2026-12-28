"""Verify the JS implementation of all joint and scene-node matrices against NumPy."""
import sys,json,argparse,csv,subprocess
from pathlib import Path
import numpy as np
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from sampler import Clip
from ledger import ROOT,table

def run():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--out',type=Path)
    p.add_argument('--only',default='')
    a=p.parse_args()
    rows=[r for r in table('performances.csv') if not a.only or any(r['id'].startswith(k) for k in a.only.split(','))]
    assert rows
    cmd=['node',str(ROOT/'tests/rig.cjs'),*[r['id'] for r in rows]]
    data=subprocess.Popen(cmd,stdout=subprocess.PIPE)
    logs=[]
    def read(n,kind='<f4'):
        raw=data.stdout.read(n*4)
        assert len(raw)==n*4,(len(raw),n)
        return np.frombuffer(raw,kind)
    try:
        for r in rows:
            uid=r['id']
            src=Clip(ROOT/r['glb'])
            count,matrices,nv,nt=map(int,read(4,'<u4'))
            assert count==src.length and matrices==len(src.nodes)+len(src.joints)
            vertices=tri=0
            for i,skin,m,attrs,index in src.primitives():
                vertices+=len(attrs['POSITION']);tri+=len(index)//3
            assert (nv,nt)==(vertices,tri)
            pack=read(count*(matrices*16+1)).reshape(count,-1)
            mat=pack[:,:-1].reshape(count,matrices,4,4).swapaxes(-1,-2)
            delta=np.abs(src.matrix_bank()-mat)
            e=float(np.max(delta));op=float(np.max(np.abs(src.opacity-pack[:,-1])))
            assert e<.00012 and op<.00001,(uid,e,op)
            logs.append(dict(id=uid,frames=count,matrices=matrices,samples=count*matrices,
                      vertices=nv,triangles=nt,max_abs_error=format(e,'.9g'),max_alpha_error=format(op,'.9g')))
            if len(logs)%25==0:print('WEB_RIG',uid,len(logs),flush=True)
            del mat,pack,delta,src
        assert not data.stdout.read(1) and data.wait()==0
    finally:
        data.stdout.close()
        if data.poll() is None:data.wait()
    if a.out:
        with a.out.open('w',encoding='utf-8-sig') as f:
            writer=csv.DictWriter(f,list(logs[0]),lineterminator='\n')
            writer.writeheader();writer.writerows(logs)
    print('WEB_RIG_OK',len(logs),'frames',sum(r['frames'] for r in logs),'samples',sum(r['samples'] for r in logs),
           'matrix peak',max(float(r['max_abs_error']) for r in logs),flush=True)
if __name__=='__main__':run()

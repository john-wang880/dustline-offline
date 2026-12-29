"""Check all joint matrices on clip boundaries and loops, independent of the mesh.

Run with Blender in background mode and --python-exit-code 1, or with bpy.
An optional --report path writes a compact CSV for the edition.
"""
from pathlib import Path
import sys,math,csv,argparse
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'scripts'))
from cast.strain import STRAINS,stature
from cast.rig import Skeleton
from cast.locomotion import Solo
from cast.movement import Movement


def distance(a,b,sk):
    def matrix_delta(k):
        m=a.frame(k);q=b.frame(k)
        v=(m.translation-q.translation).length
        r=m.to_quaternion().rotation_difference(q.to_quaternion()).angle
        return v,math.degrees(abs(min(r,2*math.pi-r)))
    checks=[matrix_delta(k) for k in sk.j]
    return tuple(max(item[i] for item in checks) for i in (0,1))


def validate(uid,full):
    role=STRAINS[uid]
    sk=Skeleton(stature(role))
    old=Solo(sk,role);book=Movement(sk,role)
    fields=lambda s:[(q.key,q.start,q.end) for q in s.takes]
    assert fields(book)==fields(old),uid
    ends=[]
    for a,b in zip(book.takes,book.takes[1:]):
        ends.append((*distance(book.at(a.end).pose,book.at(b.start).pose,sk),a.key+'-'+b.key))
    for sub in book.takes:
        if sub.key in ('idle','run','walk','guard','low'):
            ends.append((*distance(book.at(sub.start).pose,book.at(sub.end).pose,sk),sub.key))
    first=book.at(1).pose
    ends.append((*distance(first,book.at(book.end).pose,sk),'restart'))
    position=max(ends);spin=max(ends,key=lambda d:d[1])
    angle=(0,'-',0);motion=(0,'-',0)
    if full:
        prev=first
        for f in range(2,book.end+1):
            pose=book.at(f).pose
            for key in sk.j:
                m=pose.frame(key);q=prev.frame(key)
                d=(m.translation-q.translation).length
                rad=m.to_quaternion().rotation_difference(q.to_quaternion()).angle
                turn=math.degrees(abs(min(rad,2*math.pi-rad)))
                assert all(math.isfinite(i) for i in (d,turn)),(uid,f,key)
                angle=max(angle,(turn,key,f))
                motion=max(motion,(d,key,f))
            prev=pose
    record=[uid,len(sk.j),len(book.takes),book.end,len(ends),round(position[0],6),
            round(spin[1],5),round(angle[0],1),angle[1],angle[2],round(motion[0],1),motion[1],motion[2]]
    print('POSES',*record,flush=True)
    assert position[0]<.001,(uid,position)
    assert spin[1]<.1,(uid,spin)
    if full:assert angle[0]<45.,(uid,angle)
    return record


def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('--report',type=Path)
    parser.add_argument('--quick',action='store_true')
    parser.add_argument('--ids',default=','.join(STRAINS))
    a=parser.parse_args(sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:])
    out=[validate(uid,not a.quick) for uid in a.ids.split(',')]
    if a.report:
        assert not a.quick
        a.report.parent.mkdir(exist_ok=True,parents=True)
        with a.report.open('w',encoding='utf-8-sig',newline='') as f:
            w=csv.writer(f,lineterminator='\n')
            w.writerow('编号 骨数 片段 总帧 接缝次数 接缝最大偏差厘米 接缝最大转角度 相邻帧最大转角度 旋转骨名 旋转帧 相邻帧最大位移厘米 位移骨名 位移帧'.split())
            w.writerows(out)
    print('POSES_OK',len(out),sum(r[3] for r in out),'frames',sum(r[4]*r[1] for r in out),'joint boundaries')


if __name__=='__main__':main()

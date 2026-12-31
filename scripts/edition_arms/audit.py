"""Read-only audit of the 240 numbered gameplay entries against exported takes.

Use audit_native.py first to check the two Blender files per ID. All frame
numbers in the CSV are one-based and inclusive. The GLB duration is measured
between the timestamps of the first and last key, not the number of samples.
"""
import argparse
import csv
import json
import hashlib
import base64
import struct
from pathlib import Path
import sys

import numpy as np
sys.dont_write_bytecode=True
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from ledger import ROOT
from sampler import Clip

CAT=ROOT/'catalog'

def text_rows(name):
    with (CAT/name).open(encoding='utf-8-sig') as fd:
        return list(csv.DictReader(fd))

def number(value):
    return float(value or 0)

def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def emit(out,records):
    with out.open('w',encoding='utf-8-sig',newline='') as fd:
        w=csv.DictWriter(fd,fieldnames=list(records[0]))
        w.writeheader()
        w.writerows(records)

def pulse_frames(clip):
    """First-edition Shot meshes and second-edition bright cores only."""
    if 'shoot' not in clip.span:return []
    a,b=clip.span['shoot']
    events=set()
    cores={'风眼','月白','寒芒','昼光','双核','内焰','碎光','炽红脉冲','琥珀内焰'}
    for name,i in clip.names.items():
        if not name.startswith(clip.code+' '):continue
        if not name.startswith(clip.code+' Shot'):
            if '光效 · ' not in name or name.split('光效 · ',1)[1].split(' · ')[0] not in cores:
                continue
        active=np.linalg.norm(clip.world[a:b,i,:3,0],axis=1)>.001
        events.update(map(int,a+1+np.flatnonzero(active)))
    return sorted(events)

def schedule(rule,ticks,paired):
    # Mirrors Routine.fire_pulse. This is the sample generator's rhythm.
    # A single short demonstration is deliberately paced below rapid input.
    rate=number(rule['每秒次数']) or 2.5
    if rule['左键'] in ('单发','手动单发') and not paired:
        rate=min(rate,1.13)
    offset=round(ticks*.17)
    instants=[]
    while (f:=round(offset+(24/rate)*len(instants)))<ticks*.69:
        instants.append(f)
    return sorted(set(instants))

def reload_detail(clip,load):
    if not load:return '',None
    a,b=clip.span[load['key']]
    parts=[]
    peaks=None
    for name,i in clip.names.items():
        if not name.endswith(' · Feed'):continue
        local=np.linalg.inv(clip.world[a:b,clip.parents[i]])@clip.world[a:b,i]
        active=np.max(abs(local-local[0]),axis=(1,2))>.0001
        hits=np.flatnonzero(active)
        if len(hits):
            side=name.split(' ')[1]
            parts.append(f'{side} {int(a+hits[0]+1)}–{int(a+hits[-1]+1)}')
        if load['title']=='逐发补入':
            s=np.linalg.norm(local[:,:3,0],axis=1)
            v=(s[:-1]<.5)&(s[1:]>=.5)
            peaks=int(v.sum())
    return ' / '.join(parts),peaks

def paired(clip):
    return len([n for n in clip.names if n.endswith(' · Weapon')])>1

def span(take):
    return f"{take['start']}–{take['end']}" if take else ''

def seconds(take):
    return round((take['end']-take['start'])/24,6) if take else ''

def timing(take,expect):
    if not expect and not take:return ''
    if not expect:return '仅有演示'
    if not take:return '缺段'
    if abs(take['seconds']-expect)>1e-6:return '标注差异'
    if take['end']-take['start']!=max(6,round(24*expect)):return '帧数差异'
    return '一致'

def rate_check(data,clip,rule,official,base):
    """Compare clip length, pace selection, and emitted ticks independently."""
    short=number(rule['每秒次数'])
    hands=paired(clip)
    p={t['key']:t for t in clip.takes}
    key=next((k for k in ('shoot','slash','pull','throw') if k in p),None)
    take=p[key]
    now=pulse_frames(clip)
    source='主光网格' if key=='shoot' else ''
    if key=='shoot' and base==ROOT:
        assert official['source']==digest(clip.path)
        signal=base64.b64decode(official['frames'])
        assert len(signal)==clip.length*26
        a,b=clip.span[key]
        triggered=[i+1 for i in range(a,b) if struct.unpack_from('<h',signal,i*26+18)[0]>100]
        if triggered==now:source='主光网格与跟随轨道'
        else:source='主光网格，跟随轨道需复查'
    elif key=='shoot' and base!=ROOT and clip.code in ('A097','A120'):
        # These two original designs use a continuous luminous envelope.
        # Verify every animated weapon transform before reusing the old pulses.
        old=Clip(ROOT/'playback'/(clip.code+'.glb'))
        name=clip.code+' 主手 · Weapon'
        assert np.array_equal(old.world[:,old.names[name]],clip.world[:,clip.names[name]])
        assert set(pulse_frames(old))<=set(now)
        now=pulse_frames(old)
        source='连续辉光，按同轨道原触发帧'
    predicted=[]
    mode={'shoot':'定频','slash':'挥击','pull':'拉弓','throw':'投掷'}[key]
    flags=[]
    if key=='shoot':
        length=max(.79,min(1.84,2.39/(short or 2.5)))
        if rule['左键'] in ('单发','手动单发') and not hands:
            mode='单发演示限频'
        if data['id']=='A086':mode='交替展示，实机分手'
        ticks=max(6,round(length*24))
        predicted=[take['start']+f for f in schedule(rule,ticks,hands)]
        if now!=predicted:flags.append('触发帧')
    elif key=='slash':
        length=max(.63,min(1.32,(2.34 if hands else 1.26)/(short or 2.5)))
    else:
        length=1.51 if key=='pull' else 1.54
    if abs(take['seconds']-length)>1e-6:flags.append('主段时长')
    if take['end']-take['start']!=max(6,round(24*length)):flags.append('主段帧数')
    raw=round(24*(len(now)-1)/(now[-1]-now[0]),4) if len(now)>=2 else ''
    entries={'主片段':key,'主段范围':span(take),'主段跨度秒':seconds(take),'演示类型':mode,
             '触发依据':source,'实测触发帧':' '.join(map(str,now)),'按现表预期帧':' '.join(map(str,predicted)),
             '样片首末触发折算每秒':raw,'速率对照':'、'.join(flags) if flags else '一致'}
    return entries,flags

def source_check(row,w):
    # Inventory, cadence and operation times are game state, not fields
    # inferred from the mesh or the number of shots in its preview.
    discrepancies=[]
    fields={'弹匣':w['mag'],'备弹':w['reserve'],'切换秒':w['timing']['swap'],
            '换弹秒':w['timing']['reload']}
    if w['kind']!='thrown':fields['每秒次数']=round(w['timing']['rate'],3)
    if w['kind'] not in ('melee','thrown'):fields['每次弹丸']=w['pellets']
    for field,value in fields.items():
        if abs(number(row[field])-number(value))>1e-6:discrepancies.append(field)
    return discrepancies

def runtime(w):
    t=w['timing']
    label={'none':'无弹药','pool':'连续弹池','single':'单个投掷','shell':'按缺弹数逐发补入',
           'singleCycle':'单发循环','stream':'连续补充','cylinder':'整组装填'}.get(t['load'],'整匣')
    if w['id']=='A086':label='左右手独立'
    if w['kind']=='melee':label='近战起手与恢复'
    if w['id']=='C032':label='预热与持续轻击'
    return label

def check(base,row,w,official,native=None):
    uid=row['编号']
    clip=Clip(base/'playback'/(uid+'.glb'))
    near=Clip(base/'foreglb'/(uid+'.glb'))
    assert clip.code==near.code==uid and clip.takes==near.takes
    assert np.array_equal(clip.joint_mats,near.joint_mats)
    if native is not None:assert clip.takes==native,uid
    assert pulse_frames(clip)==pulse_frames(near)
    for name,i in near.names.items():
        if name in ('07 View','08 Sight'):continue
        assert np.array_equal(clip.world[:,clip.names[name]],near.world[:,i]),(uid,name)
    takes={t['key']:t for t in clip.takes}
    for c in (clip,near):
        for anim in c.doc['animations']:
            a,b=c.span[anim['name']]
            for idx in {s['input'] for s in anim['samplers']}:
                keys=c.read(idx).ravel()
                assert np.allclose(keys,np.arange(b-a)/24,atol=1e-5)
    draw=takes['draw']
    load=takes.get('reload') or takes.get('nock')
    swap=timing(draw,number(row['切换秒']))
    refill=timing(load,number(row['换弹秒']))
    detail,peaks=reload_detail(clip,load)
    rate,flags=rate_check(w,clip,row,official,base)
    differences=source_check(row,w)
    reasons=[]
    if swap!='一致':reasons.append('切换')
    if refill not in ('一致',''):reasons.append('换弹')
    if flags:reasons.append('主段')
    if differences:reasons.append('规则')
    if peaks is not None and peaks!=int(row['弹匣']):reasons.append('逐发数')
    secondary=''
    if 'alt' in takes and takes['alt']['title']!=row['右键']:
        secondary='副动作名不符'
    elif row['右键']=='枪托' and 'alt' not in takes:secondary='缺枪托'
    elif row['右键']=='开关瞄具' and 'zoom' not in takes:secondary='缺开关瞄具'
    elif row['右键']=='三连发切换' and 'alt' not in takes:secondary='缺三连发切换'
    elif row['右键']=='架枪／收起' and not any(t['title']=='架枪／收起' for t in clip.takes):
        secondary='只有预热，未分出架枪'
    if secondary:reasons.append('副动作')
    return {'编号':uid,'名称':row['名称'],'来源':'原版' if base==ROOT else '第二版',
            '总帧':clip.length,'片段数':len(clip.takes),'原生对照':'通过' if native is not None else '未单独检查',
            '切换表秒':row['切换秒'],'切换范围':span(draw),'切换标秒':draw['seconds'],
            '切换跨度秒':seconds(draw),'切换对照':swap,
            '换弹表秒':row['换弹秒'],'换弹范围':span(load),'换弹标秒':load['seconds'] if load else '',
            '换弹跨度秒':seconds(load),'换弹对照':refill,'弹匣活动段':detail,
            '每秒次数':row['每秒次数'],**rate,'换弹方式':row['换弹方式'],'运行时':runtime(w),
            '弹匣':row['弹匣'],'备弹':row['备弹'],'每次弹丸':row['每次弹丸'],'逐发峰数':peaks,
            '规则差异':'、'.join(differences),'副动作标注':takes.get('alt',{}).get('title',''),
            '右键':row['右键'],'副动作差异':secondary,'待核':'、'.join(reasons)}

def run(args):
    rows=text_rows('gameplay.csv')
    sim=json.loads((CAT/'simulation.json').read_text())['weapons']
    assert len(rows)==len(sim)==240
    follow=json.loads((CAT/'follow.json').read_text())
    ids=[r['编号'] for r in rows]
    assert set(ids)==set(sim)
    sources={}
    for root in args.edition:
        for uid in ids:
            report=root/'reports'/(uid+'.json')
            if not report.exists():continue
            doc=json.loads(report.read_text())
            if doc.get('id')!=uid or doc.get('edition')!=2:continue
            if not all(k in doc['files'] and (root/doc['files'][k]['path']).is_file()
                       for k in ('playback','foreglb')):continue
            for key in ('playback','foreglb'):
                item=doc['files'][key]
                assert digest(root/item['path'])==item['sha256'],uid
            sources[uid]=root
    native={}
    if args.native:
        native={d['id']:d['takes'] for d in map(json.loads,args.native.read_text().splitlines())}
        assert set(native)==set(ids)
    result=[]
    overlay=[]
    for row in rows:
        uid=row['编号']
        base=check(ROOT,row,sim[uid],follow[uid],native.get(uid))
        result.append(base)
        newer=check(sources[uid],row,sim[uid],follow[uid]) if uid in sources else base
        overlay.append(newer)
        if base['待核'] or newer['待核']:print(uid,base['待核'],'→',newer['待核'],flush=True)
    output=args.out
    output.mkdir(parents=True,exist_ok=True)
    emit(output/'original.csv',result)
    emit(output/'effective.csv',overlay)
    changed=[{**before,'覆盖后':after['待核'] or '一致'} for before,after in zip(result,overlay)
             if before['待核'] or after['待核']]
    if changed:emit(output/'differences.csv',changed)
    checks={'items':len(result),'blender_sources':len(native)*2,'paired_glb':2*(len(result)+len(sources)),
            'frames':sum(r['总帧'] for r in result),'overlay':sorted(sources),
            'gameplay_sha256':digest(CAT/'gameplay.csv'),'simulation_sha256':digest(CAT/'simulation.json')}
    for name,table in [('original',result),('effective',overlay)]:
        checks[name]={key:[r['编号'] for r in table if key in r['待核']]
                      for key in ('切换','换弹','主段','规则','逐发数','副动作')}
    (output/'checked.json').write_text(json.dumps(checks,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps(checks,ensure_ascii=False))

if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--out',type=Path,required=True)
    parser.add_argument('--edition',type=Path,action='append',default=[])
    parser.add_argument('--native',type=Path)
    run(parser.parse_args())

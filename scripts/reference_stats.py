"""Per-feature evidence shared by the interactive book and Godot profiles."""
from collections import defaultdict
from functools import lru_cache
from urllib.parse import urlparse
from ledger import table

@lru_cache(None)
def flag_updates():
    result=defaultdict(dict)
    for row in table('mode_flags.csv'):
        if row['采用']!='是':continue
        mode={'变异':'bio','挑战':'challenge'}[row['模式']]
        assert row['把握度'] in ('高','中高')
        result[row['编号']][mode]=row['资料编号']
    return result

def cite(r):
    seen=set()
    for tag in ('','交叉'):
        href=r.get(tag+'出处')
        if href and href not in seen:
            assert urlparse(href).scheme=='https'
            yield dict(key=r[tag+'资料编号'],date=r[tag+'日期'],url=href)
            seen.add(href)

@lru_cache(None)
def rewards():
    keys=['使用者经验增幅百分数','使用者GP增幅百分数','同房间其他玩家经验增幅百分数','同房间其他玩家GP增幅百分数']
    return {r['编号']:{key:int(r[k]) for key,k in zip(['xp','gp','roomXP','roomGP'],keys) if r[k]} for r in table('rewards.csv')}

@lru_cache(None)
def potential():
    data={}
    for r in table('potential.csv'):
        measured=r['同期累计击杀门槛']
        stages=[int(x) for x in (measured or '200 600 2000').split()]
        assert stages==sorted(set(stages)) and len(stages)==3
        data[r['编号']]=dict(stages=stages,recorded=bool(measured))
    return data

def extend(w):
    uid=w['id']
    if uid in flag_updates():
        flags=flag_updates()[uid]
        w['features']['modeRefs']=flags
        for k in flags:w['modes'][k]=True
    if uid in rewards():w['features']['rewards']=rewards()[uid]
    if uid in potential():w['features']['potential']=potential()[uid]
    if uid in ('A028','A030','A056'):w['features']['equalHip']=True
    if uid in ('C003','C009','C011','C018'):w['features']['healBack']=100
    if uid in ('A031','A029','C003'):
        tm=w['timing']
        w['features']['originalTiming']=dict(tm)
        # Only the direction is known. Use the same model as other unmeasured fast weapons.
        if 'swap' not in w['origin']:tm['swap']=round(tm['swap']*.79,3)
        if uid!='C003' and 'reload' not in w['origin']:tm['reload']=round(tm['reload']*.76,3)
    if uid=='A031':
        w['features']['brace']=True
        w['timing']['spin']=0
        w.update(primary='按住连发',altName='架枪／收起')
        w['description']+=' 增强档不需预热，架枪后精准与稳定提高，并锁定移动。旧档保留预热。'
    if uid=='A049':w['features']['keepSpin']=True
    if uid=='A023':w['features']['motorLatch']=True
    if uid=='A110':w['features']['aimWhileMoving']=True
    if uid=='A086':w['features']['independentReload']=True
    if w['secondary'] in ('blade','bladeFX','butt','viper'):
        w['features']['meleeDuringLoad']=True
        if uid!='A035':w['description']+=' 换弹期间可使用近战攻击。'
    if uid=='A113':w['features']['publicInterval']=90

def add_sources(db):
    def record(r,label,text):
        for uid in r['编号'].split():
            db[uid].append(dict(label=label,text=text,sources=list(cite(r))))
    for r in table('mode_flags.csv'):
        label=r['模式']+'加成 · '+('有记录' if r['采用']=='是' else '仅供对照')
        record(r,label,r['伤害范围']+' · '+r['边界'])
    for r in table('weapon_later.csv'):record(r,'增强档 · '+r['日期'][:4],r['后续机制']+' '+r['证据边界'])
    for r in table('potential.csv'):
        text='永久版解锁。'+('累计 '+r['同期累计击杀门槛'].replace(' ','、')+' 次击杀' if r['同期累计击杀门槛'] else '具体门槛未核，暂借用 200、600、2000。')
        record(r,'潜能等级',text)
    for r in table('rewards.csv'):
        data=rewards()[r['编号']]
        text=' · '.join(title+' +'+str(data[key])+'%' for key,title in [('xp','经验'),('gp','GP'),('roomXP','同房其他玩家经验'),('roomGP','同房其他玩家 GP')] if key in data)
        record(r,'结算加成',text)
    for r in table('ability_sources.csv'):
        if r['编号'] in ('D011','D013','D015','D019'):continue
        record(r,r['机制'],r['说明']+' · '+r['边界'])
    for r in table('handling.csv'):
        if r['编号']=='*':continue
        record(r,r['核对项'],r['资料摘要']+'。'+r['边界'])
    for r in table('conditional_hits.csv'):
        record(r,r['条件'],r['读数']+' '+r['限制'])

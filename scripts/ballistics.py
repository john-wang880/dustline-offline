"""Compatibility annotations for game-only weapon records.

Source tables retain the unconverted observations. Do not interpret rates for
one magazine as the frequency of a single bullet, or a target's ten-ring share
as the probability of hitting an arbitrary point on a different target.
"""
from ledger import table
from collections import defaultdict
from functools import lru_cache
from urllib.parse import urlparse

@lru_cache(None)
def audit():
    source={r['编号']:r for r in table('ammunition.csv')}
    assert len(source)==181
    return source

def rounds(uid,mag,reserve):
    row=audit()[uid]
    assert [mag,reserve]==[int(row['建议当前或总池']),int(row['建议备弹'])],(uid,mag,reserve)
    manual=row['依据']
    if uid=='A093':return '图鉴取高，年份未核'
    return {'仅图鉴':'图鉴，年份未核','同期双数':'同期记录','同期弹池':'同期单弹池',
            '全估值':'同类估值','推算前匣':'弹匣推算，备弹估值',
            '同期前匣':'同期弹匣，备弹取图鉴' if row['图鉴原读数（年代未核）'] else '同期弹匣，备弹估值'}[manual]

@lru_cache(None)
def sheets():
    data=defaultdict(list)
    for r in table('accuracy.csv'):
        assert urlparse(r['出处']).scheme=='https'
        data[r['编号']].append(dict(key=r['资料编号'],date=r['日期'],distance=r['距离'],
            mode=r['射击方式'],observation=r['观察项'],value=r['读数'],unit=r['单位'],note=r['说明'],url=r['出处']))
    return data

def group_window(uid):
    # Only use counts labelled as initially clustered or the first lifting
    # round. Some tests measure a particular firing method or range.
    values=[]
    for s in sheets()[uid]:
        if s['unit']!='发':continue
        observation=s['observation'];method=s['mode']
        if observation in ('起始近似重合','起始重合','近似重合','起始近靶心','起始居中','起始稳定发数'):
            n=int(s['value'].split('–')[-1])
        elif observation in ('开始上飘的发序','开始轻微偏离的发序','轻微偏离的发序'):
            n=int(s['value'])-1
        else:continue
        scoped=0 if '不开镜' in method else 1 if '开镜' in method else -1
        # 三连点 is a group, not three isolated single clicks.
        action='burst' if '三连' in method else 'tap' if '单点' in method or '点射' in method else 'auto'
        distance={'近':1,'中':2,'远':4,'中近':3,'未标':7}[s['distance']]
        values.append(dict(count=n,scope=scoped,mode=action,band=distance,key=s['key']))
    return values

@lru_cache(None)
def m4_set():
    found,=[r for r in table('mechanical_sources.csv') if r['机制']=='M4系列增强']
    ids=found['编号'].split()
    assert len(ids)==len(set(ids))==14
    return frozenset(ids)

def settings(uid):
    """Per-item conditions. Source IDs resolve in the human-readable tables."""
    features={}
    if uid in m4_set():
        features.update(helmetRange=35,helmetFloor=100,helmetSource='694173 698282')
    if uid=='A064':features.update(altReach=2.2)
    if uid=='A093':features.update(classicMag=35,classicReserve=70)
    if uid=='B022':features.update(firstEmptyFactor=.65)
    if uid=='A110':
        features.update(wallAt=.125,wallStart=.30,wallEnd=.75,chargedGap=.4,
            iceEnd=.85,iceSeconds=5,areaChance=.25,challengeBase=4,challengeMax=12)
    if uid=='C032':features.update(sawRestart=.2)
    if uid=='A097':features.update(shotgunBonusKnown=False)
    if uid in audit():
        row=audit()[uid]
        features.update(ammoRefs=row['同期资料编号'].split(),ammoClass=row['依据'])
    return features

def upgrade(r):
    uid=r['id']
    r.update(features=settings(uid),spreadNotes=sheets()[uid],cluster=group_window(uid))
    if uid not in audit():return
    r['ammoSource']=rounds(uid,r['mag'],r['reserve'])
    if uid in m4_set():
        r['description']+=' 年末增强按 35 米内直击头盔能击倒普通满血目标处理。'
    if uid=='A002':
        r['description']='普通 AK47。竞技身伤 35、有甲 28 按攻略示例估计，变异身伤按三倍换算。'
    if uid=='A110':
        # A bare shot cannot cross a crate at any body region. The runtime
        # uses the recorded 1/8 and full charge ratios when power increases.
        for key in ('wall','wa'):
            r['dmg'][key]=[0,0,0,0]
            for i in range(4):r['origin'][key+str(i)]='666303'
        r['dmg']['a']=r['dmg']['h'].copy()
        for i in range(4):r['origin']['a'+str(i)]='666303'
    if uid=='A097':
        # The source explicitly labels the additional readings armoured.
        r['dmg']['ma']=[1180,2140,1180,1280]
        for i in range(4):r['origin']['ma'+str(i)]='612242'

def annotations():
    """Attach secondary citations to the offline catalogue, never to a hit formula."""
    db=defaultdict(list)
    def cite(keys,dates,links):
        result=[]
        for uid,day,href in zip(keys.split(),dates.replace(' / ',' ').split(),links.split(),strict=True):
            assert urlparse(href).scheme=='https',href
            result.append(dict(key=uid,date=day,url=href))
        return result
    for uid,r in audit().items():
        refs=cite(r['同期资料编号'],r['同期日期'],r['同期页面（含条件旁证）'])
        note=[]
        if r['同期前匣或弹池']:
            qty='/'.join(v for v in (r['同期前匣或弹池'],r['同期备弹']) if v)
            note.append('同期读数 '+qty)
        if r['图鉴原读数（年代未核）']:note.append('图鉴 '+r['图鉴原读数（年代未核）'])
        if r['条件与未知项']:note.append(r['条件与未知项'])
        if note:db[uid].append(dict(label='弹量',text=' · '.join(note),sources=refs))
    for r in table('mechanical_sources.csv'):
        refs=cite(r['资料编号'],r['日期'],r['出处'])
        for uid in r['编号'].split():
            db[uid].append(dict(label=r['机制'],text=r['资料摘要']+'。'+r['边界'],sources=refs))
    return dict(db)

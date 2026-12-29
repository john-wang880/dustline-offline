"""Build conditional models for the two offline players from dated tests.

Observation type, distance, trigger action and sample size remain available
in the public CSV. The visual scale lives in the two players. No conversion
from a reviewer's hit percentage to a universal per-shot probability.
"""
from collections import defaultdict
from functools import lru_cache
from urllib.parse import urlparse
from ledger import table

BAND={'near':1,'mid':2,'far':4,'nearMid':3,'midFar':6,'unknown':7}
SHAPES={'T','TleftRightLeft','TrightLeft','TrightLeftRight','TleftRight',
        'TupperDense','Tsides','Twide','P','up','upLeftRight','upperLine',
        'sevenLeft','upperRight','upperSides','upperCluster','upperStable',
        'line','wavyLine','nearLine','upLate','upStrong','sways','upTight'}
TAP={'tap','tap2','tap3','scopeTap','scopeTap3','fastTap','slowTap'}
AUTO={'spray','scopeSpray','rapid','scopeRapid','hipRapid','shortBurst','strafe','hip'}

@lru_cache(None)
def observation_rows():
    rows=defaultdict(list)
    for r in table('spread.csv'):
        assert r['发布日期']<'2017-01-01' and urlparse(r['出处']).scheme=='https'
        assert r['射击距离代码'] in BAND and r['证据类型代码'] in ('N','A','Q','T')
        assert bool(r['形态代码'])==(r['观测项代码']=='pattern')
        rows[r['编号']].append(r)
    return rows

def findings(uid):
    out=[]
    for r in observation_rows()[uid]:
        value=r['读数或下界']+('–'+r['区间上界'] if r['区间上界'] else '')
        out.append(dict(key=r['资料编号'],date=r['发布日期'],distance=r['射击距离'],
                        mode=r['动作'],observation=r['观测项'],value=value,unit=r['单位'],
                        note=r['条件和局限'],url=r['出处'],sample=r['试射发数'],grade=r['证据类型代码']))
    return out

def condition(r,automatic):
    a=r['动作代码']
    if a=='burst3':mode='burst'
    elif a in TAP:mode='tap'
    elif a in AUTO:mode='auto' if automatic else 'tap'
    elif a=='unknown':mode='any'
    else:return None
    return dict(mode=mode,scope=1 if a.startswith('scope') else 0 if a.startswith('hip') else -1,
                band=BAND[r['射击距离代码']],move=1 if a=='strafe' else -1 if a=='unknown' else 0)

def measured(r):
    return r['证据类型代码'] in ('A','N') and r['单位']=='发'

def model(rule):
    uid=rule['id']
    clusters=[]
    curves={}
    if rule['pellets']!=1 or rule['explosive'] or rule['kind'] in ('melee','thrown','shotgun'):
        return [],[]
    for r in observation_rows()[uid]:
        params=condition(r,rule['automatic'])
        if not params:continue
        kind=r['观测项代码']; key=r['资料编号']
        a=r['动作代码']
        n=int(r['区间上界'] or r['读数或下界']) if measured(r) else 0
        # A058 has several isolated deviations in one sample. Do not infer
        # an unbroken cluster from any single deviation. Ditto for tap tips.
        if n:
            count=n if kind in ('cluster','steady') else n-1 if (kind=='rise' or
                (kind=='drift' and a in ('tap3','scopeTap3'))) else 0
            if count>0:clusters.append(dict(params,count=count,key=key))
        tag=(key,r['射击距离代码'],a)
        path=curves.setdefault(tag,dict(params,key=key,start=0,end=0,settle=0,shape='',turn=0))
        if kind=='pattern' and r['形态代码'] in SHAPES:
            path['shape']=r['形态代码']
        if not n:continue
        if kind=='riseCount':path.update(start=1,end=n)
        if kind=='riseSpan':path.update(start=int(r['读数或下界']),end=n)
        if kind=='rise':path['start']=n
        if kind=='settle':path['settle']=n
        if kind in ('steadyAfter','beforeSteady'):path['settle']=n+1
        if kind=='turnLeft':path['turn']=n
    valid=[x for x in curves.values() if x['shape'] or x['start'] or x['settle'] or x['turn']]
    # Exact modes, moving vs stationary and named bands take precedence.
    # Within the same condition use the longer reported cluster.
    def rank(item):
        width=item['band'].bit_count()
        return (item['mode']=='any',item['move']<0,width,item['scope']<0,
                -int(item.get('count',0)),-sum(bool(item.get(k)) for k in ('start','end','settle','turn')))
    return sorted(clusters,key=rank),sorted(valid,key=rank)

@lru_cache(None)
def cadence():
    data=defaultdict(list)
    for r in table('cadence.csv'):
        assert r['发布日期']<'2017-01-01' and urlparse(r['出处']).scheme=='https'
        data[r['编号']].append(r)
    return data

def times(uid):
    out=[]
    for r in cadence()[uid]:
        detail=r['读数或下界']+' '+r['单位']
        if r['换算每秒发数'] and r['计时口径代码']!='rate':
            detail+=' · 约 '+str(round(float(r['换算每秒发数']),3))+' 发/秒'
        if r['折算发数依据']:detail+=' · 折算弹量'+r['折算发数依据']
        if r['条件和局限']:detail+=' · '+r['条件和局限']
        out.append(dict(label=r['计时口径']+' · '+r['同类取值'],text=detail,
            sources=[dict(key=r['资料编号'],date=r['发布日期'],url=r['出处'])]))
    return out

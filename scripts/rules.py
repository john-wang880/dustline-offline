"""Compile the offline game-stat workbench. Numeric records describe game units only."""
import argparse,csv,io,json,re,math,collections
from pathlib import Path
from ledger import ROOT,table,read_rows,parents,CHAPTERS
from ballistics import upgrade,audit
CAT=ROOT/'catalog'
FIELDS='威力 穿透 射速 精准 携带 稳定 范围'.split()
SCORES='power penetrate speed accuracy mobility stability range'.split()
KINDS='rifle sniper machine smg shotgun bow sidearm melee thrown'.split()
DMG=set('h a m wall wa alt altA altM full fullM back backAlt backM backAltM'.split())
LOW=set('reload swap interval cycleSwap burstReload burstInterval burstSwap lightFirst lightNext lightEnd wind recover charge spin empty energy surge challengeEnergy lightWind lightRecover bladeCycle sawWarm sawRecharge'.split())
DURABLE=set('A069 A078 A097 A113 A120 A125'.split())
MOON=set('A124 B037 C036 D018'.split())
TIER_START={'C035':4,'A117':10,'A118':16,'B036':19,'A121':22,'C038':25}
SCOPE=set('A008 A048 A056 A063 A070 A079 A084 A104 A105 A111 A135 B030 B033'.split())
BURST=set('A011 A019 A076 A132 B001 B032 B039'.split())
SPIN=set('A023 A031 A049 A068'.split())
GRENADE=set('A051 A083'.split())
TWIN=set('A086 A101 A124'.split())
PAIRED=set('A040 A058 A061 A134 B009 B010 B013 B025 B037'.split())
BLADE=set('A003 A004 A033 A035 A038 A050 A060 A064 A096 A097 A102 A113 A116 A120 A127 B006 B036'.split())
STOCK=set('A077 A080 A100 A108 A128'.split())
COUNTER=set('C025 C026 C028 C029'.split())
ALT=set('A110 A125 B014 B020 B028'.split())
FAST=set('A064 A065 A080 A108 A113 A115 A118 A120 A121 A123 A127 A128 B006 B026 B036'.split())
FALLBACK={'A129':'A024','A130':'A066','A131':'A007','A132':'A018','A138':'A067','A139':'A009','B039':'B031','C039':'C019','C040':'C002','D019':'D001'}
ESTIMATE={'A129':(36,72),'A130':(36,72),'A131':(35,70),'A132':(35,70),'A138':(65,130),'A139':(10,20),'B039':(20,40)}
AMMO_NAMES={'rifle':'步枪弹','sniper':'狙击弹','machine':'机枪弹','smg':'冲锋枪弹','shotgun':'霰弹','bow':'弓箭','sidearm':'手枪弹','melee':'不耗弹','thrown':'单次投掷'}
EXTRA_AMMO={'A048':'爆炸弩箭','A056':'爆炸弩箭','B014':'爆破弹丸','B020':'爆破弹丸','B028':'雪球','B019':'火铳弹','B021':'霰弹','D002':'闪光弹'}
MODES={'match':'竞技','bio':'变异','challenge':'挑战','mech':'机甲','head':'大头刀战','chicken':'小鸡快跑'}
ADDITIONS={
 'A019':'三连发状态改善精度与射速。',
 'A035':'换弹中可以发动刺刀。',
 'A048':'弩箭命中后产生区域伤害。',
 'A049':'左键点按一次启动预热，也可按住右键。完成后维持至切枪或换弹。',
 'A051':'变异和挑战各带 5 发榴弹，其余模式 1 发。变异母体正面约 480，普通目标为估值。',
 'A053':'激光辅助瞄准。',
 'A056':'爆炸弩箭。换弹约 1.2 秒。',
 'A060':'常规备弹 80。演示支持步枪弹匣和变异弹匣的独立加成。',
 'A064':'快速切换与换弹。右键刺刀距离 2.2 米，出刀至再次可用共 1.4 秒。',
 'A077':'每发 6 颗，逐发装填。右键使用枪托近战。',
 'A069':'增加机枪备弹。初始 180／230 已计本枪加成，变异再加一个备用弹匣。个人经验与 GP 加 100%，同房间加 30%。',
 'A078':'背包中的狙击枪各增加 5 发备弹。击杀时补入当前弹匣，变异每次 5 发，其余每次 1 发，补至上限。瞬狙另记。',
 'A083':'榴弹爆炸半径 9 米，按胸部结算。榴弹独立计数，每次间隔 1 秒。变异 5 发，其他模式 1 发。正中无甲 102、有甲 56。变异正中表记 391，增强档取另一篇约 500，爆心衰减采用估值。',
 'A086':'左右键各控制一支，按住两键齐射。双手独立换弹，单手装填 2.3 秒，另一手仍可射击。单手每秒 11 发。变异双手合计 70／210，带冲锋枪弹匣 70／350，再加变异弹匣 70／420。',
 'A093':'右键下挂霰弹，每发 5 颗。变异、挑战各 4 发，其余 2 发。主匣同期 35／70，增强档取年份未核的图鉴 36／72。',
 'A095':'整条弹量连续使用。机枪弹匣与变异弹匣各追加 100 发，雷霆之怒额外增加 50 发。',
 'A097':'挑战和变异可积攒能量。变异觉醒打 1 次，挑战可连续打多次，挑战另加两个备用弹匣。满能时右键优先觉醒，左键射出，变异命中可击飞。其他时候右键刺刀。F 也可演示觉醒。全背包霰弹备弹增量未核，默认不计。',
 'A101':'左右手可独立开火或齐射。',
 'A106':'全景瞄具。开镜时减少散布。',
 'A108':'辅助准星、快速切换、右键枪托近战。',
 'A110':'蓄力至 1/8 后可穿箱，蓄力发射后至少间隔 0.4 秒。挑战右键切换冰霜箭，满蓄冻结约 85%，持续约 5 秒。范围伤害另按 25% 试算。',
 'A113':'本枪备弹加 10，背包所有步枪各加 5。挑战龙威持续 12 秒，移速增加 50%，射击不耗弹。范围内队友受益 6 秒。变异、机甲和小鸡快跑自身免耗弹 8 秒。V 查看战绩。',
 'A115':'机甲模式飞行时间翻倍，飞行速度提高 30%。在背包里也生效。',
 'A117':'开镜自动蓄力，满蓄提高威力与穿透。变异和挑战增加穿透。多目标命中可触发连杀记录。',
 'A118':'变异、挑战和机甲右键开启狂热，持续 2.5 秒，移速增加 40%。挑战还会恢复生命。',
 'A120':'背包所有步枪各加 5 发备弹。爆头击杀向当前弹匣补 2 发。右键能量刃。挑战、变异和机甲能量充满可释放贯穿一列目标的风暴。',
 'A121':'攻击充能，最多储存 3 发暴怒弹。右键切换后用左键发射。机甲模式撕裂首次 132，后续每秒 100，共 4 秒。',
 'A124':'左右独立开火，齐射同时消耗两发。',
 'A125':'蓄力提高伤害与穿透。挑战可切换冰霜箭，满蓄必定触发范围暴击和冻结。阵亡不掉落。',
 'A127':'刺刀，挑战可用战场急救。增强档加入 2017 年的快速切枪、快速换弹。',
 'A128':'枪托近战与快速换弹，挑战可用战场急救。',
 'A132':'支持三连发。2016 年有三连发记录，切换按键按 2017 年说明。',
 'B014':'蓄力后松开发射，弹丸有爆破范围。',
 'B016':'激光瞄具辅助。',
 'B019':'每发约 2 秒复位。最后一发同时装入下一组，不再重复等待。',
 'B022':'第一次空匣装填加速。实际加速量未知，演示按常规用时的 65% 估计。',
 'B020':'蓄力后松开发射爆破弹丸。',
 'B028':'按住蓄力，松开发射雪球。面板 6／12，按同期连续发射记录自动补入。',
 'B032':'右键在单发与三连发间切换。三连发约每 0.5 秒一组，换弹缩短至 2 秒。',
 'B034':'先按住右键，再按左键。每次按下只发射一发。',
 'B036':'左键射击，右键使用随附的近战刀。',
 'B038':'挑战模式命中有概率爆炸。各模式可能炸膛，概率与暂停时间为估值。',
 'B039':'单匣 20 发，备弹 40 发。三连发按键和组间隔采用演示设定。',
 'C032':'左键预热 0.6 秒后每秒锯击 8 次，连续 16 秒。5 秒回满，至少恢复至 20% 后再启动。右键重击击飞。',
 'C035':'按 R 组合约 3 秒，拆分约 2 秒。近战背刺有加成。仅挑战可蓄烈风，约 120 秒充满，击杀加速。充满后右键可发 3 次，每次基础 200。首领减伤并免击飞。',
 'C038':'背刺有额外伤害。挑战和大头刀战右键触发近身群攻。',
 'D002':'挑战禁带。其他模式对面向爆点的模拟目标遮蔽视野，不造成伤害。',
 'D004':'仅限变异模式使用，爆炸伤害随距离衰减。',
 'D009':'增强档附加眩晕并扩大爆炸范围、提高威力。右键快速投出，提前引爆。2016 档只用左键。非冒险模式未加落雷或碰撞引爆。',
 'D011':'第一响爆炸后向旁边弹跳，第二响在新位置独立判距。近中远首响取 96、93、86，护甲条件未明。二段伤害与弹跳距离为估计。',
 'D013':'近爆人类 118，有甲 59，变异体 360。中远距离按示例衰减。',
 'D015':'脚下人类 113。变异近爆可选 342 或约 1300，默认取高。两者都是 2016 年报道，高伤条件不详。',
 'D019':'松手后约 3.2 秒结算爆炸。物品切换和投出后的等待分别计时。',
 'D016':'挑战模式产生减速和冻结，其他模式只结算普通爆炸。',
 'D017':'对受伤目标附加短暂眩晕。'
}
def obs():
    notes=collections.defaultdict(list)
    sites={r['资料编号']:r for r in table('studies.csv')}
    with (CAT/'measurements.tsv').open(encoding='utf-8-sig') as f:
        for row in csv.DictReader(f,delimiter='\t'):
            uid=row['编号']; key=row['资料编号']
            info=sites[key]
            item={'key':key,'note':row['测量条件或说明'],'data':{}}
            for field in row['数值记录'].split():
                k,v=field.split('=')
                if k=='flag':item[k]=v
                elif k in DMG:item['data'][k]=[None if n=='-' else int(n) for n in v.split(',')]
                else:item['data'][k]=float(v) if '.' in v else int(v)
            notes[uid].append(item)
    return notes,sites

def best(notes):
    values={}; origins={}
    for row in notes:
        for k,v in row['data'].items():
            if k in DMG:
                assert 1<=len(v)<=4
                key=values.setdefault(k,[None]*4)
                for i,val in enumerate(v):
                    if val is not None and (key[i] is None or val>key[i]):
                        key[i]=val;origins[k+str(i)]=row['key']
            elif k not in values or ((v<values[k]) if k in LOW else (v>values[k])):
                values[k]=v
                origins[k]=row['key']
    return values,origins
def asnum(r):
    return {e:float(r[k]) for k,e in zip(FIELDS,SCORES) if r[k]}
def clamp(v,lo,hi):return min(hi,max(lo,v))
def uidset(items):return set(items.split())
def labels(k):return {'blade':'刺刀','butt':'枪托','bladeFX':'能量刃','viper':'近战刀','sight':'开关瞄具','zoom':'切换瞄准倍率','scopeCharge':'开镜蓄力','burst':'三连发切换','spin':'按住预热','hold':'按住待击','grenade':'下挂榴弹','underbarrel':'下挂霰弹','dual':'右手开火','tip':'切换箭头','dash':'狂热','rage':'暴怒模式','heavy':'重击','parry':'重击／一闪','lift':'重击击飞','gale':'重击／烈风','spinKick':'重击／龙卷风','quickThrow':'快速投掷','none':'无独立副动作'}[k]
def special(uid,kind):
    if uid in SPIN:return 'spin'
    if uid in GRENADE:return 'grenade'
    if uid=='A093':return 'underbarrel'
    if uid in TWIN:return 'dual'
    if uid in BURST:return 'burst'
    if uid in SCOPE:return 'sight'
    if uid in COUNTER:return 'parry'
    if uid in STOCK:return 'butt'
    if uid=='A120':return 'bladeFX'
    if uid=='B036':return 'viper'
    if uid in BLADE:return 'blade'
    if kind=='sniper':return 'scopeCharge' if uid=='A117' else 'zoom'
    if uid in ('A110','A125'):return 'tip'
    return {'A118':'dash','A121':'rage','B034':'hold','C032':'lift','C035':'gale','C038':'spinKick','D009':'quickThrow'}.get(uid,'heavy' if kind=='melee' else 'none')
def ammo(uid,kind,raw,o):
    if kind=='melee':return [0,0,'无弹药']
    if kind=='thrown':return [1,0,'单件投掷']
    if not raw:
        m,n=ESTIMATE[uid]
        return [m,n,{'A129':'同期评测','A130':'弹匣推算，备弹估值','A138':'弹匣评测，备弹估值'}.get(uid,'同类估值')]
    a,b=map(int,raw.split('/') if '/' in raw else [raw,0])
    m,n=max(a,o.get('mag',0)),max(b,o.get('reserve',0))
    return [m,n,'同期评测取高值' if m>a or n>b else '图鉴']
def guess_rate(kind,s,uid):
    if kind=='melee':return (s/43)*2.08
    if kind=='thrown':return 1.0
    if kind=='sniper':return max(.63,(s/33)**1.63*.84)
    if kind=='shotgun' or uid=='B021':return max(1.05,2.45*(s/53)**2.12)
    if kind=='bow':return 3 if uid in ALT else 1.12
    if uid in ALT:return .95
    if uid in SPIN:return 18
    if uid in uidset('B022 B031 B039'):return 8.4
    if uid in uidset('B005 B012 B015 B027 B034 B038'):return 3.2
    if kind=='sidearm':return max(2,(s/74)**2*4.85)
    if kind=='smg':return clamp(11.5+(s-87)*.65,7.5,16)
    if kind=='machine':return clamp(9.1+(s-84.5)*.48,6.8,14)
    return clamp(10+(s-84.57)*.58,5,14)
def timing(uid,kind,score,obs,mag):
    sw={'rifle':.75,'sniper':1,'machine':1.12,'smg':.62,'sidearm':.58,'melee':.44,'bow':.74,'shotgun':.78,'thrown':.55}[kind]
    re={'rifle':2.44,'sniper':3.0,'machine':4.25,'smg':2.28,'sidearm':2.22,'melee':0,'bow':1.44,'shotgun':3.0,'thrown':0}[kind]
    mode={'melee':'none','thrown':'single'}.get(kind,'mag')
    if uid in SPIN:re=7
    if uid in FAST:sw*=.79;re*=.76
    if uid=='A115':re=1.78
    if uid in uidset('A041 A054 A077 A089 A119'):
        mode='shell';re=.38+mag*.4
    if uid in uidset('B005 B012 B015 B027 B034 B038'):
        mode='cylinder';re=2.68
    if uid in ALT:mode='quiver';re=1.36
    if uid=='A095':re=0;mode='pool'
    if uid=='B019':mode='singleCycle';re=obs['singleReload']
    if uid=='B028':mode='stream';re=0
    # Prefer the fastest *like-for-like* measured rate. Cycles with a weapon
    # switch are separate from continuous shooting, as are scoped shots.
    rates=[]
    if 'rate' in obs:rates.append(obs['rate'])
    if 'rpm' in obs:rates.append(obs['rpm']/60)
    if 'interval' in obs:rates.append(1/obs['interval'])
    if 'empty' in obs:rates.append(mag/obs['empty'])
    if 'lightWind' in obs and 'lightRecover' in obs:rates.append(1/(obs['lightWind']+obs['lightRecover']))
    rate=max(rates) if rates else guess_rate(kind,score.get('speed',42.8),uid)
    result={'reload':round(obs.get('reload',re),3),'swap':round(obs.get('swap',sw),3),
        'rate':round(rate,5),'rateReported':bool(rates),'load':mode,
        'aimRate':obs.get('aimRate',obs.get('aimRpm',rate*60)/60),
        'spin':obs.get('spin',2 if uid in SPIN else 0),
        'charge':obs.get('charge',1.32 if uid=='A117' else 1.3 if uid in ('A110','A125') else .89 if uid in ALT else 0)}
    return result


def estimate_hit(uid,kind,score):
    p=score.get('power',0)
    if uid=='A002':return 35
    if kind=='thrown':return round(p*1.06) if uid!='D002' else 0
    if kind=='melee':return 45 if uid=='C039' else int(clamp(round(72+(p-86)*1.36),30,90))
    if kind=='sniper':return round(114+(p-93.97)*(16.38 if p>93.97 else 3.5))
    if kind=='bow':return 85 if uid in ALT else 145
    if kind=='shotgun' or uid=='B021':return int(clamp(round(126+(p-70)*6.7),95,155))
    if kind=='smg':return int(clamp(round(22+(p-65)*1.44),17,34))
    if kind=='sidearm':
        if uid in ALT:return 92 if uid!='B028' else 83
        return int(clamp(round(28+(p-66.79)*3.0),19,100))
    return int(clamp(round(31+(p-69.08)*3.95),23,40))
def damage(uid,kind,score,o,alt):
    # Matrix rows index target states. Columns: body, head, legs, abdomen.
    out={}
    def gen(key,values):
        readings=o.get(key,[None]*4)
        out[key]=[int(measured if measured is not None else round(max(0,v))) for v,measured in zip(values,readings)]
        return out[key]
    def scale(key,base,mul):return gen(key,[v*mul for v in base])
    def seed(key,base,flat=False):
        v=(o.get(key) or [None])[0] or base
        return gen(key,[v,v*(1 if flat else 4),v*(1 if flat else .75),v*(1 if flat else 1.25)])
    h=seed('h',estimate_hit(uid,kind,score),kind=='thrown')
    hard=kind in ('sniper','bow','melee','thrown')
    ar=1 if kind in ('melee','bow','thrown') else .965 if hard else .68 if kind=='smg' else .787
    wall=clamp(score.get('penetrate',15)/100-.15,.08,.88)
    a=scale('a',h,ar)
    if uid=='A002' and not o.get('a'):a[0]=28
    # Armour protects the torso. More specific observations win, even when
    # a pair gives an unusual leg value in only one state.
    if kind not in ('thrown','melee') and o.get('a',[None]*4)[2] is None:
        a[2]=h[2]
    m=scale('m',h,3.7 if hard else 3)
    if kind=='thrown':
        # An explosion has one radial value, not four body-region multipliers.
        for vector in (h,a,m):vector[:]=[vector[0]]*4
        if uid=='D011':
            h[:]=[o['blastNear']]*4
    scale('wall',h,wall);scale('wa',a,wall)
    if kind not in ('thrown','melee') and o.get('wa',[None]*4)[2] is None:
        out['wa'][2]=out['wall'][2]
    if alt in ('blade','bladeFX','viper','butt','heavy','lift','gale','parry','spinKick'):
        high=uid in uidset('A064 A080 A097 A108 A113 A120 B036 A060')
        raw=round(1.77*h[0]) if kind=='melee' else 135 if high else 68
        attack=seed('alt',raw)
        scale('altA',attack,1 if kind=='melee' else .8)
        scale('altM',attack,3.7)
    if kind=='melee':
        back=1.88 if uid in ('C035','C038','C018','C012') else 1.25
        for k,b in [('back','h'),('backAlt','alt'),('backM','m'),('backAltM','altM')]:
            scale(k,out[b],back)
    if uid in ALT|{'A117'}:
        mul=1.65 if uid in ('A110','A125') else 1.56 if uid=='A117' else 1.42
        scale('full',h,mul);scale('fullM',m,mul)
    return out

def main_label(uid,kind,auto):
    if kind=='melee':return '持续锯击' if uid=='C032' else '轻击'
    if kind=='thrown':return '松开投掷'
    if uid in ALT:return '蓄力后松开'
    if uid in TWIN:return '左手开火'
    if uid in PAIRED:return '双持交替'
    if uid in SPIN:return '预热连发'
    if uid in GRENADE:return '常规连发'
    if uid=='B034':return '右键保持时单发'
    return '按住连发' if auto else '单发'
def load_label(t):
    return {'none':'不换弹','mag':'整匣换弹','shell':'逐发补入','single':'投出后耗尽','cylinder':'整组补弹',
            'pool':'连续弹池','stream':'连续补入','quiver':'补充弹药','singleCycle':'逐次复位'}[t]
def build():
    report,sites=obs()
    rows=read_rows()
    panels={p['编号']:p for p in table('panel.csv')+table('panel_forms.csv')}
    refs={r['id']:r for r in rows}
    rules={};counters=collections.Counter()
    for r in rows:
        uid=r['id']
        if uid[0] not in 'ABCD':continue
        kind=KINDS[CHAPTERS.index(r['group'])]
        pn=panels[uid]
        alt=special(uid,kind)
        base=FALLBACK.get(uid,uid)
        stats=asnum(panels[base])
        o,origin=best(report[uid])
        mag,reserve,source=ammo(uid,kind,pn['弹药数'],o)
        tm=timing(uid,kind,stats,o,mag)
        hit=damage(uid,kind,stats,o,alt)
        automatic=kind in ('rifle','machine','smg','melee') or uid in uidset('A027 A072 A085 A043 A057 A061 A097 A121 A134 B022 B031 B039 B013 B025')
        if uid in ALT:automatic=False
        title=main_label(uid,kind,automatic)
        skills=[]
        if uid in ADDITIONS:skills.append(ADDITIONS[uid])
        if uid in COUNTER:
            skills.append('挑战中在怪物命中的瞬间按右键，触发一闪反击。')
        if uid in MOON:
            skills.append('暗月套装 2 件加一个备用弹匣，3 件触发灰烬，4 件提升暗月双鱼的变异伤害。')
        if uid in TIER_START:skills.append('潜能分三段，可切换查看解锁外观。')
        if uid in SPIN and uid not in ADDITIONS:skills.append('可按住右键提前预热，松开后逐渐停转。')
        if uid in BURST and uid not in ADDITIONS:skills.append('右键切换三连发。')
        if uid in BLADE|STOCK and uid not in ADDITIONS:skills.append('右键'+labels(alt)+'攻击，单独计算近身伤害。')
        if uid in PAIRED:skills.append('左右交替使用，一套武器共用面板总弹量。')
        if not skills and alt in ('zoom','sight'):skills.append('右键进入瞄准状态，减小散布。')
        if not skills:
            skills.append({'melee':'轻击与重击分开结算。','thrown':'按爆点距离衰减。'}.get(kind,'按类别基础规则试算。'))
        add=pn['加成栏提及模式'].split('/')
        auto_extra={'bio':('变异' in add or uid in uidset('A078 A117 A118 A124 A130 A132 A069 A138 A110')),
                    'challenge':('挑战' in add or uid in uidset('A078 A097 A110 A117 A118 A125'))}
        status=[]
        for key,cn in [('reload','换弹'),('swap','切换'),('rate','频率'),('h0','身伤'),('h1','头伤'),('a0','有甲'),('m0','变异'),('alt0','副击')]:
            if key in origin or (key=='rate' and tm['rateReported']):status.append(cn)
        if kind=='melee':status=[s.replace('副击','重击') for s in status]
        if kind=='thrown':
            status=[s.replace('身伤','近爆') for s in status]
            if 'blastNear' in origin:status.append('第一响近中远')
            if 'fuse' in origin:status.append('投出至命中')
        info='、'.join(status)
        if 'h0' in origin:counters['body']+=1
        if any(k in DMG for k in o):counters['someHit']+=1
        if 'reload' in origin:counters['reload']+=1
        if uid in FALLBACK:counters['fallback']+=1
        if tm['rateReported']:counters['rate']+=1
        if uid in audit() and audit()[uid]['依据'] in ('同期双数','同期弹池'):counters['datedAmmo']+=1
        if uid in audit() and audit()[uid]['依据']!='全估值':counters['ammo']+=1
        if pn['弹药数']:counters['panelAmmo']+=1
        if report[uid]:counters['reviewed']+=1
        if alt!='none':counters['alternate']+=1
        more={'A097':'觉醒','A113':'龙威','A120':'能量风暴'}.get(uid,'')
        attr={'id':uid,'name':r['name'],'group':r['group'],'kind':kind,'mag':mag,'reserve':reserve,
            'ammoSource':source,'panelAmmo':pn['弹药数'],'ammoType':EXTRA_AMMO.get(uid,AMMO_NAMES[kind]),
            'timing':tm,'dmg':hit,'score':stats,'scoreId':base,'primary':title,'secondary':alt,'altName':labels(alt),'fSkill':more,
            'automatic':automatic,'leftRight':uid in TWIN,'paired':uid in PAIRED,
            'pellets':o.get('pellets',10 if uid=='A061' else 7 if kind=='shotgun' or uid=='B021' else 1),
            'explosive':uid in uidset('A048 A056 B014 B020 B028') or kind=='thrown',
            'modes':auto_extra,'moon':uid in MOON,'potential':TIER_START.get(uid,0),'retained':uid in DURABLE,
            'description':' '.join(skills),'known':info,'values':o,'origin':origin,'refs':[n['key'] for n in report[uid]],
            'panelUrl':pn['属性出处'],'refUrl':r['source']}
        if uid in ('C035','A117'):attr['changed']=asnum(panels['H001' if uid=='C035' else 'H002'])
        upgrade(attr)
        if uid=='D011':attr['features']['nearToFar']=[o[k] for k in ('blastNear','blastMid','blastFar')]
        if attr['spreadNotes']:counters['spread']+=1
        if attr['cluster']:counters['spreadModel']+=1
        if attr['curves']:counters['traces']+=1
        rules[uid]=attr
    assert len(rules)==240 and set(report)<=rules.keys()
    data={'version':1,'modes':MODES,'intro':'同条件下优先取较强的公开数值。图鉴评分和试算伤害分开。无实测的时长、倍率、散布与技能细节使用演示估计。',
          'weapons':rules,'sources':{k:{'url':v['资料链接'],'date':v['日期'],'title':v['标题']} for k,v in sites.items()},
          'variants':{r['id']:parents(r)[-1] for r in rows if r['id'][0]=='H'},'summary':dict(counters)}
    return data
def csvtext(head,rows):
    stream=io.StringIO()
    writer=csv.writer(stream,lineterminator='\n')
    writer.writerow(head)
    writer.writerows(rows)
    return '\ufeff'+stream.getvalue()
def documents(data):
    gameplay=[];damage=[];estimates=[];skills=[]
    for uid,w in data['weapons'].items():
        tm=w['timing'];s=w['score'];kind=w['kind']
        core=[uid,w['name'],w['group']]
        dmg=w['dmg'];meta=w['origin']
        ammo=w['mag'] or ''
        rs=w['reserve'] if ammo else ''
        primary=w['primary']
        isgun=kind not in ('melee','thrown')
        p=tm['reload']
        skill=w['fSkill']
        more=w['values']
        srcs=[data['sources'][k]['url'] for k in w['refs']]
        gameplay.append([*core,w['ammoType'],ammo,rs,w['ammoSource'],load_label(tm['load']),p if p else '',
             tm['swap'],round(tm['rate'],3) if kind!='thrown' else '',w['pellets'] if isgun else '',
             s.get('accuracy',''),s.get('stability',''),s.get('penetrate',''),s.get('range',''),
             w['scoreId'] if w['scoreId']!=uid else '本款',dmg['h'][0],dmg['h'][1],dmg['a'][0],dmg['m'][0],
             dmg['alt'][0] if 'alt' in dmg else '',w['known'] or '无直接读数',primary,w['altName'],skill,
             w['description'],w['panelUrl'] or w['refUrl'],' | '.join(srcs)])
        for key,label in [('h','竞技'),('a','有甲'),('wall','穿透'),('wa','穿透有甲'),('m','变异'),('ma','有甲变异'),('alt','近战副击'),('altA','近战副击有甲'),('altM','近战副击变异'),('full','满蓄'),('fullM','满蓄变异'),('back','背后'),('backAlt','背后重击'),('backM','变异背后'),('backAltM','变异背后重击')]:
            if key not in dmg:continue
            if kind in ('melee','thrown') and key in ('wall','wa'):continue
            if kind=='thrown' and key=='a' and not meta.get('a0'):continue
            ref=[meta.get(key+str(i),'') for i in range(4)]
            flags=['外推' if not n else n for n in ref]
            if kind=='thrown':
                label+=' · '+('第一响近爆' if uid=='D011' else '中心爆炸')
                flags=[(ref[0] or '试算')]*4
                if uid=='D011' and key=='h':flags=['488707 条件外推']*4
            damage.append([*core,label,*dmg[key],*flags])
        skills.append([*core,primary,w['altName'],'切换组合' if uid=='C035' else '换弹' if p else '无',skill or '无',w['description'],' / '.join(w['refs']),w['refUrl']])
    return {
      'simulation.json':json.dumps(data,ensure_ascii=False,indent=1)+'\n',
      'gameplay.csv':csvtext('编号 名称 分类 弹种 弹匣 备弹 弹量依据 换弹方式 换弹秒 切换秒 每秒次数 每次弹丸 精准 稳定 穿透 范围 评分参照 无甲身伤 无甲头伤 有甲身伤 变异身伤 近战副击 评测已知项 左键 右键 F技能 功能与限制 资料页 评测来源'.split(),gameplay),
      'damage.csv':csvtext('编号 名称 分类 情境 身 头 腿 腹 身依据 头依据 腿依据 腹依据'.split(),damage),
      'functions.csv':csvtext('编号 名称 分类 左键 右键 R F 技能或功能 评测编号 资料页'.split(),skills)}
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--check',action='store_true')
    args=p.parse_args()
    data=build()
    for file,txt in documents(data).items():
        path=CAT/file
        if args.check:assert txt==path.read_text(),file
        else:path.write_text(txt)
    print('RULES_OK',len(data['weapons']),len(data['sources']),data['summary'])
if __name__=='__main__':main()

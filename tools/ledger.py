"""Join Archive16's checked CSVs. Preserve mutation measures separately from
estimated manoeuvre timing. Values for shotguns describe a *whole* volley."""
import argparse
import json
from pathlib import Path
from forge import ROOT, rows

SKILLS = {
    '刺刀': 'bayonet', '下挂榴弹':'launcher', '下挂霰弹':'scatter', '三连发切换':'selector',
    '架枪／收起':'brace', '按住预热':'warm', '枪托':'butt', '切换箭头':'arrowhead', '狂热':'rush',
    '能量刃':'saber', '暴怒模式':'rage', '按住待击':'cock', '近战刀':'fang',
}
HEROES = 'A069 A097 A113 A117 A118 A120 A121 A125 B036 C035 C038'.split()
BADGES = {
    'bayonet':'右键刺刀突刺', 'launcher':'右键下挂榴弹', 'selector':'右键切换三连发',
    'brace':'右键架枪或收起，架枪后固定位置、降低散布和后坐力',
    'warm':'按住右键预热，左键开火', 'butt':'右键枪托击退',
    'arrowhead':'左键蓄力松开发射，右键切冰霜箭', 'rush':'右键狂热，2.5 秒内移速提升 40%',
    'saber':'右键能量刃，F 能量风暴', 'rage':'命中蓄能，右键切换暴怒弹',
    'cock':'按住右键待击，单击左键开火', 'fang':'右键蛇牙近战刀',
}
HINT = {
    'A048':'单发，按住右键开镜，落点爆破', 'A056':'单发，按住右键开镜，落点爆破',
    'A035':'右键刺刀，装填中也能出刀，收刀后继续换弹', 'A053':'红色镭射辅助瞄准', 'A078':'右键开镜，击杀回填 5 发',
    'A083':'右键榴弹，独立 5 发，波及 9 米，直击按胸部', 'A093':'右键下挂霰弹，独立 4 发，每发 5 颗', 'A106':'单击右键开关全景狙击镜', 'A108':'辅助准星，右键枪托横击', 'A069':'变异战额外增加一个备用弹匣', 'A095':'300 发连续供弹，拾取补给回填',
    'A097':'右键刺刀，命中蓄能，F 觉醒一击', 'A113':'右键刺刀，F 龙威，8 秒内射击不耗弹',
    'A117':'单击右键开镜，自动蓄力，满蓄可贯穿', 'A120':'右键能量刃，F 风暴，爆头击杀回填两发',
    'A124':'左右键分别开火，暗月四件提升伤害', 'A127':'右键刺刀，快速换弹', 'A128':'右键枪托，快速换弹',
    'B014':'按住左键蓄力，松开发射爆破弹', 'B020':'按住左键蓄力，松开发射爆破弹',
    'B016':'红色镭射辅助瞄准', 'B032':'右键切换单发和三连发，三连发换弹 2 秒', 'B019':'每发复位 2 秒，末发同步装填', 'B022':'首次空匣装填加速 35%', 'B028':'左键蓄力后松开，雪球减速，自动补入',
    'B037':'暗月套装，左右手交替射击', 'B038':'命中有几率爆炸，也有短暂卡壳风险',
    'C032':'左键预热 0.6 秒，持续锯击 16 秒，右键重击击飞', 'C035':'R 拆分或组合，烈风充满后右键发射旋风',
    'C036':'暗月套装，双刺交替，背刺加成', 'C038':'右键旋风扫击，背击加成',
    'D002':'正面闪光致盲，背身可躲避', 'D004':'变异专用爆裂手雷', 'D009':'爆炸附带短暂眩晕',
    'D011':'第一响后横跳，0.42 秒后在新位置再炸', 'D013':'近爆伤害 360，离开爆心后衰减',
    'D015':'撞地高弹跳，近爆伤害 1300', 'D019':'松开后 3.2 秒引爆，闪光逐渐加快', 'D016':'冰晶爆裂，短暂减速', 'D017':'造成生命伤害时短暂眩晕',
    'D018':'暗月套装，爆点范围伤害',
}
GROUP = {'步枪':'步枪','机枪':'机枪','冲锋枪':'冲锋','狙击枪':'狙击','霰弹枪':'霰弹','弓弩':'弩箭'}
HOLD = {'狙击':(.012,1.24,9.4), '冲锋':(.009,.59,2.7), '步枪':(.0076,.78,3.9),
        '机枪':(.012,.78,3.4), '霰弹':(.035,1.08,8.7), '弩箭':(.004,.84,6.1),
        '手枪':(.009,.8,4.1),'双持':(.011,.69,3.3),'左轮':(.007,1.22,6.3),'特种':(.01,.83,4.8)}
CLAWS = {'axe':'hatchet','machete':'chopper','scythe':'scythe','saber':'beam','voxel':'sword',
         'spike':'point','bottle':'point','crowbar':'pry','club':'mace','antlers':'antler',
         'gauntlet':'punch','sickles':'sickle','persian':'sabre','pickaxe':'pick','nunchaku':'flail'}
GLOSS = {'gold':'gold','ice':'ice','frost':'ice','silver':'silver'}


def kind(key, source, rule):
    shape = source['shape']
    if key[0]=='A':
        return GROUP[source['group']]
    if key[0]=='B':
        if rule['左键']=='双持交替': return '双持'
        if shape in ('m500','python','revolver','peacemaker'): return '左轮'
        if shape in ('flint','snow','sling','ripper'): return '特种'
        return '手枪'
    if key[0]=='C':
        if 'pair' in source['features'] or key in ('C005','C007','C012','C018','C026','C031','C035','C036'): return '双持'
        if shape in ('knife','kukri','knuckle','kris','spike','bottle','paw'): return '短刃'
        if shape in ('machete','scythe','persian','saber','voxel'): return '长刃'
        return '工具'
    if key[0]=='D': return '战术' if key in ('D002','D009','D011','D016','D017') else '爆破'


def firearm(key,m,rule,source,family):
    shape=source['shape']
    spread, kick, shove=HOLD[family]
    stock=int(m['弹匣'])
    pellets=int(m['每次弹丸'])
    dual=rule['左键'] in ('双持交替','左手开火')
    sight='dual' if dual else 'scope' if family=='狙击' else 'optic' if rule['右键']=='开关瞄具' else 'hip' if shape=='rotary' else 'iron'
    effect=''
    if shape=='rotary': effect='spin'
    elif rule['左键']=='左手开火': effect='split'
    elif family=='弩箭': effect='arrow'
    elif family=='狙击': effect='heavy' if shape in ('barrett','q10') else 'bolt'
    elif shape=='sling': effect='stone'
    elif shape=='snow': effect='snow'
    elif shape=='lever': effect='lever'
    elif shape=='m3': effect='pump'
    elif m['换弹方式']=='连续弹池': effect='cell'
    elif 'can' in source['features'].split(): effect='quiet'
    reserve=int(m['备弹'])+(stock if key=='A069' else 0)
    return dict(damage=float(m['变异身伤'])/pellets,period=round(1/float(m['每秒次数']),7),
                stock=stock,reserve=reserve,reload=float(m['换弹秒'] or '0.0'),
                push=shove,kick=round(kick*(1.55-float(m['稳定'])*.008),3),
                jitter=round(spread*(1.5-float(m['精准'])*.008),6),
                sight=sight,pellets=pellets,effect=effect,tune='',
                single=rule['左键'] in ('单发','右键保持时单发'),shell=m['换弹方式']=='逐发补入',
                charge=rule['左键']=='蓄力后松开',pierce=float(m['穿透'] or 0))


def melee(key,m,family,d):
    reach=round(min(3.37,max(2.45,1.63+float(m['范围'] or 62)*.0215)),3)
    wind={'短刃':.246,'长刃':.313,'双持':.243,'工具':.278}[family]
    style={'短刃':'cut','长刃':'cut','双持':'pair','工具':'chop'}[family]
    if key in ('C039','C022','C008','C020','C037'): style='point'
    if key in ('C001','C011'): wind=.20
    if key in ('C002','C003','C006','C023','C040'): wind=.30
    if key in ('C015','C021','C038','C009','C010'): style='wide'
    impact='push' if key in ('C032','C021','C038','C009','C010','C027') else 'stun' if key in ('C013','C034') else ''
    return dict(damage=d['base'][0],strong=d['heavy'][0],reach=reach,wind=wind,
                style=style,effect=impact,period=round(1/float(m['每秒次数']),4))


def describe(key,s,rule,stat,alt,damage):
    if key in HINT: return HINT[key]
    if alt in BADGES:
        extra=''
        if alt in ('bayonet','butt','saber','fang'): extra='   ·   变异伤害 %d'%damage['heavy'][0]
        elif alt=='launcher': extra='   ·   5 发独立弹药'
        return BADGES[alt]+extra
    if key[0]=='C':
        if '一闪' in rule['右键']: return '右键重击，迎击时刻触发一闪'
        if stat['style']=='pair': return '双持交替，右键重击'
        return ('右键突刺' if stat['style']=='point' else '右键横扫' if stat['style']=='wide' else '右键重击')+'，背击伤害提高'
    if key[0]=='D': return '左键远投，右键近投，爆心伤害最高'
    if stat['effect']=='split': return '左右键分别开火，同时按下齐射'
    if stat['sight']=='dual': return '双持交替开火，共用弹量'
    if stat['sight']=='scope': return '右键切换开镜，开镜后可移动射击'
    if stat['sight']=='optic': return '按住右键使用光学瞄具'
    if stat['shell']: return '逐发装填，左键打断换弹并开火'
    if stat['effect']=='quiet': return '消声器，低焰射击'
    return ('左键单发' if stat['single'] else '按住左键连发')+'   ·   右键瞄准'


def supplement(stats, item, alt):
    """Keep a compact set of measured conditions next to the base damage."""
    t, v = item['timing'], item['values']
    if t['load'] in ('singleCycle', 'stream'):
        stats['feed'] = t['load']
    if 'firstEmptyFactor' in item['features']:
        stats['first_empty'] = item['features']['firstEmptyFactor']
    if item['features'].get('brace'):
        old = item['features']['originalTiming']
        stats['rotary'] = dict(warmup=old['spin'], reload=old['reload'])
    if item.get('cluster'):
        stats['cluster'] = [[s['mode'], s['count'], s['band'], s['scope']] for s in item['cluster']]
    if alt == 'scatter':
        stats['attachment'] = dict(stock=v['bioSecondary'], count=v['secondaryPellets'],
            damage=[v['shellBioNearMax'], v['shellBioMidMax'], v['shellBioMidMin']], interval=1.45)
    elif alt == 'launcher':
        stats['attachment'] = dict(stock=v.get('bioSecondary',5), damage=v.get('grenadeBio',610),
            interval=60./v['grenadeRpm'] if v.get('grenadeRpm') else 1.45)
        if 'grenadeRadius' in v:
            stats['attachment'].update(radius=float(v['grenadeRadius']), chest=True)
    if 'fuse' in v:
        stats.update(fuse=v['fuse'], from_release=True)
    if item['id']=='D011':
        # Local tuning of the two independent bursts. Only the lateral
        # hop and separate impacts are established by the archive.
        stats.update(radius=4., hop=[.9,3.6], delay=.42, second=.65)
    if 'classicBio' in v:
        stats['alternate_damage'] = v['classicBio']
    if 'sawWarm' in v:
        stats['saw'] = dict(warm=v['sawWarm'], duration=v['sawDuration'],
            recovery=v['sawRecharge'], restart=item['features']['sawRestart'])


def build(source,out):
    root=source/'catalog'
    def keyed(name):
        return {r['编号']:r for r in rows(root/(name+'.csv'))}
    simulation=json.loads((root/'simulation.json').read_text(encoding='utf-8-sig'))['weapons']
    fx=keyed('fx')
    metrics=keyed('gameplay')
    actions=keyed('functions')
    damage={key:{} for key in metrics}
    contexts={'变异':'base','变异 · 中心爆炸':'base','变异 · 第一响近爆':'base',
              '近战副击变异':'heavy','变异背后':'rear','变异背后重击':'ambush','满蓄变异':'full'}
    for line in rows(root/'damage.csv'):
        if line['情境'] in contexts:
            damage[line['编号']][contexts[line['情境']]]=[int(line[i]) for i in ('身','头','腿','腹')]
    armory={}
    extras={}
    bases={}
    for s in rows(root/'armory.csv'):
        key=s['id']
        label=s['name']
        if key not in metrics:
            extras[key]=[label,s['shape'],s['group'],s['note'].split(' ')[0] if key.startswith('H') else '']
            continue
        f=fx[key]
        a=actions[key]
        m=metrics[key]
        d=damage[key]
        family=kind(key,s,a)
        shape=s['shape']
        alt=SKILLS.get(a['右键'],'')
        if key[0] in 'AB':
            stats=firearm(key,m,a,s,family)
        elif key.startswith('C'):
            stats=melee(key,m,family,d)
        else:
            effect={'D002':'flash','D009':'daze','D011':'echo','D015':'bounce','D017':'daze'}.get(key,'blast')
            stats={'damage':d['base'][0],'radius':round(float(m['范围'])*.096,2) if m['范围'] else 11.5,'fuse':1.48,'effect':effect}
        supplement(stats,simulation[key],alt)
        base=bases.setdefault((key[0],shape,family),key)
        golden='黄金' in label
        armory[key]=dict(name=label,family=family,form=CLAWS.get(shape,shape) if key[0]=='C' else 'gat' if shape=='rotary' else shape,
            finish='gold' if golden else GLOSS.get(s['finish'],s['finish']),base=base if base!=key else '',gold=golden,hero=key in HEROES,
            alt=alt,ability=m['F技能'],action=a['右键'],fire=a['左键'],reload=m['换弹方式'],swap=float(m['切换秒']),
            fx=[f['特效编号'],f['主色'],f['辅色'],f['高光']],paint=int('ffcd65' if golden else f['辅色'],16),
            desc=describe(key,s,a,stats,alt,d),stats=stats,impact=d,shape=shape,year=s['period'])
    assert len(armory)==240 and len(extras)==94
    out.parent.mkdir(exist_ok=True)
    with out.open('w',encoding='utf-8') as file:
        file.write('extends RefCounted\n# Generated by tools/ledger.py from the Archive16 CSV tables.\n')
        for name,group in [('ENTRIES',armory),('EXTRAS',extras)]:
            file.write('const '+name+'={\n')
            for key,r in group.items():
                file.write('\t"'+key+'":'+json.dumps(r,ensure_ascii=False,separators=(',',':'))+',\n')
            file.write('}\n')
    print('compiled',len(armory),'playable items,',len(extras),'equipment and alternate forms')


if __name__=='__main__':
    p=argparse.ArgumentParser()
    p.add_argument('source',type=Path)
    p.add_argument('--out',type=Path,default=ROOT/'armory/tables.gd')
    opt=p.parse_args()
    build(opt.source,opt.out)

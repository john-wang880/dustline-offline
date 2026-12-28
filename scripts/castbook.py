"""Reconstruct catalogues directly from the distributed GLB metadata."""
import argparse,csv,hashlib,io,json,re,struct
from pathlib import Path
from collections import Counter
from cast.strain import STRAINS,SCENES
from cast.roster import ROLES,courier
from ledger import ROOT,read_rows,table
from profiles import get
CAST={**ROLES,**STRAINS}
LOADOUTS={r['id']:r for r in read_rows() if r['id'][0] in 'ABCD' or r['id'] in
          {'E002','E003','E004','E005','E007','E008','E009','E010'}}
def outfit(role):
    def pair(keys,values):return dict(zip(keys.split(),values.split(),strict=True))
    frame=pair('broad robot slim tall','宽肩 机械骨架 轻型 高挑')
    head=pair('braid cap hood mono pilot pony respirator sentinel split synth visor',
              '编发帽盔 鸭舌帽 兜帽 单眼镜组 飞行盔 束发盔 防毒面具 哨兵盔 双片视窗 合成面罩 护目镜')
    kit=pair('comms duel fortress grenadier honor hunter line machine medic patrol ranger runner scout winter',
             '通讯 决斗 重装 掷弹 礼装 猎手 步兵 机械 医疗 巡逻 游骑 轻装 侦察 冬装')
    tint=pair('acid blue brass citrus clay coral deep dune ember forest ice jade mulberry navy peach plum raisin rust sea sky slate violet',
              '荧绿 钢蓝 黄铜 柠黄 陶土 珊瑚 深海 沙色 余烬 森绿 冰蓝 翠绿 桑紫 藏蓝 桃红 梅紫 酱紫 锈红 海青 天蓝 石板灰 紫罗兰')
    return ' · '.join([frame[role.frame],head[role.head],kit[role.kit],tint[role.palette]])
def sha(p):
    with p.open('rb') as f:return hashlib.file_digest(f,'sha256').hexdigest()
def header(path):
    with path.open('rb') as f:
        magic,version,size,length,code=struct.unpack('<4sIII4s',f.read(20))
        assert magic==b'glTF' and version==2 and size==path.stat().st_size and code==b'JSON'
        doc=json.loads(f.read(length))
        rest,code=struct.unpack('<I4s',f.read(8))
        assert code==b'BIN\x00' and rest+length+28==size
        return doc
def animation(code,glb):
    d=header(glb)
    aid=d['asset']['extras']
    assert aid['id']==code and aid['fps']==24 and aid['series']=='Archive16',code
    programs=d['animations'];data=d['accessors'];takes=aid['takes']
    assert len(programs)==len(takes)+1
    assert [p['name'] for p in programs]==['Preview']+[s['key'] for s in takes]
    assert len({p['name'] for p in programs})==len(programs)
    assert len(d['skins'])==1
    joint=len(d['skins'][0]['joints']);assert joint==(65 if code[0]=='V' else 55)
    rig=next(n['name'] for n in d['nodes'] if re.fullmatch(r'[PV][0-9]{3} · Rig',n['name']))[:4]
    assert rig==(code if code in CAST else courier(code).uid),(code,rig)
    total=takes[-1]['end'];last=0;base=programs[0]
    assert all(data[r['input']]['count']==data[r['output']]['count']==total for r in base['samplers'])
    for part,anim in zip(takes,programs[1:]):
        n=part['end']-part['start']+1
        assert n>=2 and part['start']==last+1
        assert anim['channels']==base['channels'] and len(anim['samplers'])==len(base['samplers'])
        for q,b in zip(anim['samplers'],base['samplers']):
            time=data[q['input']];target=data[q['output']];full=data[b['output']]
            assert time['count']==target['count']==n and time['min']==[0.]
            assert abs(time['max'][0]-(n-1)/24)<.0001
            assert target['bufferView']==full['bufferView']
            item=d['bufferViews'][full['bufferView']]
            stride=item.get('byteStride',16 if full['type']=='VEC4' else 12)
            assert target.get('byteOffset',0)==full.get('byteOffset',0)+last*stride
        last+=n
    skinned=sum('skin' in n for n in d['nodes'])
    assert skinned>10
    effects=0
    if code[0]=='V':
        effects=sum(' FX ' in n['name'] for n in d['nodes'])
        assert effects>=4
        for node in d['nodes']:
            if 'skin' not in node:continue
            for part in d['meshes'][node['mesh']]['primitives']:
                assert 'COLOR_0' in part['attributes']
        if code=='V004':assert aid['opacity']['clip']=='fade' and min(aid['opacity']['alpha'])==.05
    return rig,takes,total,joint,skinned,effects
def make(audits=None,skip_hash=False):
    sources={r['资料编号']:r for r in table('cast_sources.csv')}
    stats=get()['strains']
    actors=[];anims=[];clips=[];files=[]
    statsSum=Counter()
    for bundle,name in [('cast','repertory'),('equipped','playback')]:
        ids=CAST if bundle=='cast' else LOADOUTS
        for folder,ext in [(bundle,'.blend'),(name,'.glb')]:
            paths={p.stem for p in (ROOT/folder).glob('*'+ext) if not p.name.startswith('.')}
            assert paths==set(ids),(folder,paths^set(ids))
        for code in sorted(ids):
            blend=ROOT/bundle/(code+'.blend');glb=ROOT/name/(code+'.glb')
            rig,takes,total,joints,skins,effects=animation(code,glb)
            role=CAST[rig];term=role.ref
            src=sources[role.source]
            assert term in src['文中对应词'] and src['日期']<'2017'
            s=(role.name if bundle=='cast' else LOADOUTS[code]['name'])
            group='变异体' if code[0]=='V' else '角色' if code[0]=='P' else '持械'
            if group=='持械':
                group_label=LOADOUTS[code]['group']
                assert {'draw','aim'}<={p['key'] for p in takes}
                anims.append([code,s,group_label,rig,role.name,term,
                           ' / '.join(p['title'] for p in takes),total,round(total/24,3),len(takes),
                           blend.relative_to(ROOT),glb.relative_to(ROOT)])
            else:
                body=group=='变异体'
                ability=stats.get(code,{})
                prop='' if body else role.prop
                assert body or courier(prop)==role
                desc=role.motifs if body else outfit(role)
                if code=='P032':desc='匿名全罩头盔，不对应真人相貌'
                actors.append([code,term,role.name,'终极变异 · '+role.cast if body else group,
                     desc,prop,LOADOUTS[prop]['name'] if prop else '',ability.get('caption',''),
                     joints,skins,effects,len(takes),total,round(total/24,3),
                     blend.relative_to(ROOT),glb.relative_to(ROOT),src['日期'],src['网址']])
            for take in takes:
                k=take['key'];start=take['start'];end=take['end']
                clips.append([code,s,group,k,take['title'],start,end,end-start+1,
                     round((end-start)/24,4),'是' if k in ('guard','idle','walk','run','low') else '否'])
            h='' if skip_hash else sha(blend);gh='' if skip_hash else sha(glb)
            files.append([code,group,rig,joints,skins,len(takes),total,blend.relative_to(ROOT),
                     blend.stat().st_size,h,glb.relative_to(ROOT),glb.stat().st_size,gh])
            if audits:
                r=json.loads((audits/(bundle+'Audit')/(code+'.json')).read_text())
                assert r['id']==code and r['segments']==takes and r['frames']==total
                assert r['armature']==r['skin_bones']==joints and r['meshes']==skins
                assert r['clips']==len(takes)+1 and r.get('fx_parts',0)==effects
                assert r['sha256']==h and r['sha256_glb']==gh
            for field,v in [('文件对',1),('帧',total),('动作',len(takes)),('技能部件',effects)]:
                statsSum[group+' / '+field]+=v
    def doc(head,items):
        s=io.StringIO()
        w=csv.writer(s,lineterminator='\n')
        fields=head.split()
        assert all(len(r)==len(fields) for r in items)
        w.writerow(fields);w.writerows(items)
        return '\ufeff'+s.getvalue()
    print(json.dumps(statsSum,ensure_ascii=False),flush=True)
    return {'actors.csv':doc('编号 游戏资料词 本版代号 归类 造型方案 配套编号 配套武器 主要技能 骨骼数 蒙皮网格 技能部件 片段数 总帧数 预览秒 Blender工程 动画GLB 资料日期 资料网址',actors),
            'equipped.csv':doc('道具编号 名称 类别 角色编号 本版代号 角色资料词 动作顺序 总帧数 预览秒 片段数 Blender工程 动画GLB',anims),
            'segments.csv':doc('编号 名称 类型 GLB动作名 动作名称 起始帧 结束帧 帧数 关键帧跨度秒 可循环',clips),
            'performances.csv':doc('id group rig bones skins segments frames blend blend_bytes sha256_blend glb glb_bytes sha256_glb',files)}
def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--check',action='store_true')
    ap.add_argument('--audits',type=Path)
    a=ap.parse_args()
    for k,v in make(a.audits).items():
        path=ROOT/'catalog'/k
        if a.check:assert path.read_text(encoding='utf-8')==v,k
        else:path.write_text(v,encoding='utf-8')
    print('CAST_CATALOG_OK',len(CAST),len(LOADOUTS))
if __name__=='__main__':main()


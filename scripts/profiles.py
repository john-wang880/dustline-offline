"""Generate the 2016 Ultimate Mutation comparison sheet and simulation inputs.

The eight roles are the complete allowlist for this pack. Numeric mechanics
are for an independent offline comparison, with a citation or an explicit
uncertainty note for each row. Model codes never denote original game assets.
"""
import argparse,csv,io,json
from ledger import ROOT,table
from cast.strain import STRAINS,SCENES
MODE='终极变异'
CAT=ROOT/'catalog'
# Prefer the stronger directly comparable observation, not the sum of buffs.
RECORDS=[
  (3000,1000,1500,6,12,'F','爆发加速，生命越低跑得越快。',
   '无道具 3000，携带变异血清 4000，和带道具跑速样本一致。',
   '满血加速及濒危速度按同路线计时折算，冷却为估值。','650682 707222 625203 826857'),
  (4000,1000,1500,6,12,'F','以自身为中心，半径 8 米内的目标减速。命中记 2 分。',
   '采用 12 月普通体记录。','减速比例和冷却为估值。','650682 707222'),
  (3000,1000,1500,6,12,'F','向前发射缠绕弹。命中普通目标时封锁主副武器并记 3 分，对英雄扣 1000。',
   '采用 12 月普通体记录。','弹速、遮挡处理与冷却为估值。','650682 707222'),
  (3500,1000,1500,6,16,'F','短暂隐身，材质不透明度降到 5%。',
   '采用 12 月普通体记录。','透明度对应历史描述。冷却为估值。','650682 707222 381569'),
  (4500,1000,1500,None,0,'F 开合','按能量开启正面盾。开盾时减速，侧面、背面及上下方仍会受击。',
   '基础 4500 已含体型增加的 1500，带变异血清的实测生命为 5500。',
   '站立时腿部外露，蹲下可保护腿部。霰弹样本 1652 降至 287，狙击实测吸收 64.6%。无单项记录的枪弹共用霰弹样本估算。',
   '650682 707222 625203 619179 622034 626445 645525 668849 707583'),
  (3500,1000,1500,None,12,'F 选队友','锁定存活队友，传送到身旁。短时间加速并取消人物碰撞，两人各恢复至多 300。',
   '12 月作者在 3000 与 3500 之间存疑，试算取高值。',
   '治疗量取当年攻略。准备时间、相位时间、移速和冷却为估值。','685764 687271 707222 686353'),
  (11000,1500,3000,None,16,'F 护盾 · E 进化','吸收伤害并加速。最后 45 秒可以进化成终极母体。',
   '8 月资料明确区分普通模式的 7000 与终极变异的 11000，选用后者。',
   '护盾减伤按对比测试折算。持续时间、移速和冷却为估值。','827425 707222 625203 492350 545701 487061'),
  (40000,3000,4500,None,None,'2 射线 · 3 近战','双束死亡射线受墙体阻挡。命中普通人可感染，对英雄造成伤害。',
   '采用 2 月终极母体实战记录。','射线命中英雄按 500、20 发、每秒补 1 的旧转载线索试算，置信度低。射击间隔为估值。',
   '492350 599505 650682 7924953')
]
def get():
    refs={r['资料编号']:r for r in table('cast_sources.csv')}
    refset=set()
    assert len(STRAINS)==len(RECORDS)==8
    strains={}
    for index,(uid,r) in enumerate(STRAINS.items()):
        hp,light,heavy,duration,cd,key,how,basis,guess,sources=RECORDS[index]
        tag='beam' if uid=='V008' else r.moves[0]
        assert uid==f'V{index+1:03}' and tag in r.moves
        src=sources.split()
        gear=1000 if index<6 else 0
        if gear:
            src.append('313921')
            if uid not in ('V001','V005'):
                basis+=f'道具版按加成推算为 {hp+gear}，未经单角色实测。'
        refset.update(src)
        strains[uid]=dict(id=uid,term=r.ref,alias=r.name,group=r.cast,design=r.motifs,
              health=hp+gear,baseHealth=hp,gearBonus=gear,gearSample=uid in ('V001','V005'),light=light,heavy=heavy,ability=tag,caption=SCENES[tag],
              input=key,seconds=duration,cooldown=cd,summary=how,hpNote=basis,
              estimate=guess,refs=src)
    refset.update('311314 314013 152397 488493 646731 617009 483924 493436 487061 490134 656255 650682 626445'.split())
    return dict(scope=MODE,cutoff='2016-12-31',strains=strains,
        refs={i:{'title':refs[i]['标题'],'date':refs[i]['日期'],'url':refs[i]['网址']} for i in sorted(refset)},
        rules=dict(ultimateAt=45,shellWait=12,shellLinger=2.5,serum=15,antidoteTime=2,respawnHidden=5,restDelay=3,
                   howlRadius=8,howlScore=2,snareScore=3,snareHero=1000,ghostOpacity=.05,heal=300,
                   windFull=round(12.2/6.55,4),windLow=round(12.2/10.1,4),
                   windLowActive=round(12.2/5.23,4),shieldRatio=round(287/1652,6),
                   shieldHeroBomb=.5,wardRatio=.1,shieldSniper=.354,shieldFlame=round(453/1294,8),
                   shieldBoltHead=round(600/1740,8),shieldBoltBody=round(465/1097,8),
                   shieldFrostHead=round(696/1676,8),shieldFrostChest=round(417/999,8)),
        estimates=dict(windLowFraction=.05,shieldDrain=17.5,shieldRefill=10,shieldSpeed=.5,
             humanGrace=2,humanFade=2,humanBoost=2,humanSpeed=1.25,restFraction=.1,
             shieldKnife=.2,howlSpeed=.53,gateWindup=.41,gateDuration=3,gateSpeed=1.35,
             wardSeconds=6,wardSpeed=1.36,beamHero=500,beamCapacity=20,beamRefill=1,beamWait=.32,lightWait=.52,heavyWait=1.06,
             lateWalk=1.15,lateJump=1.16,lateAttack=1.18,lateHealth=1.22,clawReach=2.4),
        notes=[
          '只列 2016 年终极变异六种常规体和两种母体状态。游戏名称用于查表，造型和光效独立设计。',
          '轻重击为对英雄的伤害试算。普通人类通过感染判定。录像与动作的长度不代表状态持续时间。',
          '末段 45 秒、解药 15 秒及外壳 12 秒与 2.5 秒见 492350。重生 5 秒隐身见 646731 关于终极变异的旁注。',
          '617009 与 619179 的冷却改动明确限于普通变异战。本表的 12 秒与 16 秒仅作演示假设，未当成终极变异实测。',
          '变异血清为开局道具，六种常规体默认携带。加成按 313921 的说明和 2016 年实测核对，母体未加。道具页可能有后续修订。',
          '感染后的限时解药与开局道具分开。开始使用需在 15 秒内，读条 2 秒，倒下会中断。恢复后 2 秒无敌按玩家文 490134 估计，隐身与加速时长、加速比例均为演示取值。',
          '进入终极时刻清除解药、取消使用并停止发放。旧文只明确了已有解药会失效，后两项按同一限制推定。',
          '被近战击倒不能重生取自早期变异模式说明，2016 终极变异沿用此规则是模拟选择。',
          '静止且未挨打 3 秒后可以回血。开启静止恢复时，每秒 10% 是借用早期普通变异的模拟值，终极变异当年未见确切每次恢复量。',
          '射线弹量、恢复与对英雄伤害都只有一篇 2016 转载线索。射线射速按每次 0.32 秒试算，换回近战也可以补充。',
          '除标出的测量值外，盾的适用弹种、技能触发手感、攻击范围及末段强化倍率均为演示选择。'
        ])
def documents(data):
    out=io.StringIO()
    w=csv.writer(out,lineterminator='\n')
    w.writerow('编号 游戏名称 本版代号 类型 生命 轻击 重击 主技能 操作 持续秒 冷却试算秒 技能说明 外观要点 生命依据 估计与限制 资料编号 资料网址 基础生命 道具增量 增强依据'.split())
    for r in data['strains'].values():
        w.writerow([r[k] for k in 'id term alias group health light heavy caption input seconds cooldown summary design hpNote estimate'.split()]+[
                    ' / '.join(r['refs']),' | '.join(data['refs'][k]['url'] for k in r['refs']),
                    r['baseHealth'],r['gearBonus'],'携带实测' if r['gearSample'] else '道具推算' if r['gearBonus'] else '未叠加'])
    return {'mutants.csv':'\ufeff'+out.getvalue(),
            'mutation.json':json.dumps(data,indent=2,ensure_ascii=False)+'\n'}
if __name__=='__main__':
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--check',action='store_true');args=ap.parse_args()
    data=get()
    for name,body in documents(data).items():
        path=CAT/name
        if args.check:assert path.read_text(encoding='utf-8')==body,path
        else:path.write_text(body,encoding='utf-8')
    print('MUTATION_OK',data['scope'],len(data['strains']),'roles',len(data['refs']),'sources')


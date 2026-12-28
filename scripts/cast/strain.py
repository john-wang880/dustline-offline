"""The six base archetypes and two mother states documented by December 2016.

Role names denote historical references. Clothing, facial features, anatomy,
identifiers, silhouettes, colours and all effects were designed for this set.
"""
from dataclasses import dataclass
@dataclass(frozen=True)
class Strain:
    uid:str
    ref:str
    source:str
    name:str
    kind:str
    cast:str
    motifs:str
    moves:tuple
    colors:tuple
    proportions:tuple

SCENES={
    'whirl':'暴走','howl':'范围咆哮','snare':'缠绕弹','fade':'隐身','block':'铁甲盾',
    'gate':'相位传送','ward':'母体护盾','beam':'死亡射线','evolve':'终极时刻',
    'shell':'能量外壳','switch':'射线切换','serum':'血清'
}
def build():
    data=[
      ('V001','疾风体','650682','脱缚','wind','常规','细瘦前倾，长爪、破损工装裤与松脱的约束带',
       'whirl','918875 594444 333533 654338 b99e72 eb3220 ffea86',
       (78.4,48.7,18.6,9.7,20.8,33.73,34.14,1.007,6.51,1.064,1.18,.866,.88,10.69,9.43,7.71)),
      ('V002','咆哮体','650682','沉喉','choir','常规','厚颈重肩，张开的下颌、颈圈和两侧垂链',
       'howl','917f7b 643737 3d4044 685951 937448 e84023 ffec9e',
       (86.1,58.65,28.21,14.5,18.1,39.2,35.82,1.17,8.4,1.345,1.47,1.39,1.27,8.4,15.24,9.91)),
      ('V003','缠绕体','650682','洇毒','vine','常规','宽大头部，防护衣破口延伸出触手，单独的口部抛射动作',
       'snare','8d9170 53553e 4f5040 997128 ddc96d 99d345 f5fdc1',
       (84.2,49.4,21.17,11.07,20.5,35.4,32.54,1.052,8.36,1.416,1.17,1.04,1.065,8.45,11.44,9.44)),
      ('V004','魅影','381569','失踪者','silk','常规','小体型，暗红眼睛、侧分短发和旧式束带短褂',
       'fade','c0b6ac 865d5e 272332 463142 84675c e81a17 ff9e7c',
       (86.7,45.23,16.37,9.16,7.41,28.4,26.74,.92,9.46,.94,.991,.804,.861,5.6,6.81,2.64)),
      ('V005','铁甲体','619179','重载','iron','常规','焊接钢板、厚重工靴与腕部可展开的正面屏障',
       'block','807875 53463f 292d2b 4e5148 c59047 e12318 ffd4b2',
       (95,61,29.66,14.25,14.12,40.21,36.6,1.21,8.11,1.17,1.43,1.376,1.321,7.89,15.71,7.11)),
      ('V006','妖姬','687271','倒影','orchid','常规','长发、立领长衣与不对称袖口，传送前出现相位环',
       'gate','cbb4b4 804253 241b2c 61283e b9977c a655fe ffe7ff',
       (92.6,47.8,17.13,9.66,4.75,30.9,28.79,.95,10.3,.974,1.044,.842,.935,4.8,7.07,2.6)),
      ('V007','母体','707222','收割者','matron','母体','宽肩弓背，一对弧形镰刃，锁扣、垂布及旧皮肩带',
       'ward','876959 572d29 272b2c 583531 b08359 f02f17 ffe093',
       (102.41,60.33,27.99,13.51,17.84,42.29,40.84,1.181,8.37,1.224,1.36,1.31,1.295,7.9,14.7,7.9)),
      ('V008','终极母体','599505','断层','eclipse','母体','高大重型轮廓，突变巨爪与收拢式射线发射器共用前臂',
       'evolve switch beam shell','796d64 602b27 1d2326 474039 936f56 ea341e ffa742',
       (121.2,71.65,35.41,16.4,21.87,48.87,46.93,1.398,10.5,1.445,1.62,1.676,1.562,9.36,18.4,9.34))
    ]
    return {keys[0]:Strain(*keys,tuple(moves.split()),tuple(colors.split()),body)
            for *keys,moves,colors,body in data}
STRAINS=build()
def stature(r):
    from .rig import Stature
    hip,t,arm,hips,hunch,e,w,feet,n,skull,hands,bulk,lw,lean,spread,chin=r.proportions
    return Stature(hip,t,arm,hips,hunch,e,w,feet,n,skull,hands,bulk,lw,1,0,lean,spread,chin,True)

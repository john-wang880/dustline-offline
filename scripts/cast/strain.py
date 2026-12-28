"""Playable archetype references and original silhouettes for the creature rigs."""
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
    'gate':'传送与恢复','ward':'母体护盾','beam':'死亡射线','evolve':'进化',
    'shell':'能量外壳','switch':'射线切换','serum':'血清'
}
def build():
    data=[
      ('V001','疾风体','707222','掠岚','wind','常规','前掠头冠与分叉风翅',
       'whirl','142a3d 27758b a1d7c5 50edf0 dcfff2',
       (98,48,20.5,10.4,16,31.6,35,1.12,8,1.03,1.13,.98,1.05,9.2,8.2,7.7)),
      ('V002','咆哮体','707222','鸣崖','choir','常规','共鸣喉囊与旋角',
       'howl','402635 a35b38 efbe7d ff6522 fff397',
       (93,60,29.6,13.7,17,42,41,1.16,8,1.39,1.57,1.42,1.29,8.9,14.7,10)),
      ('V003','缠绕体','707222','荚藤','vine','常规','孢囊与六条鞭藤',
       'snare','2b1933 57508b b4a3dc 9ce442 e0ff78',
       (89,55,21.7,10.8,18,35,37,1.07,10,1.12,1.28,1.01,1.01,8,9.4,9)),
      ('V004','魅影','381569','夜绢','silk','常规','蝶形面甲与四片折翼',
       'fade','211536 51407d c6a8ef b171ff 8afaff',
       (99,49,18.6,10.21,7,30.4,28.8,.94,11,.99,1.08,.87,.98,4.6,9.1,3.2)),
      ('V005','铁甲体','619179','砧背','iron','常规','多层甲壳与臂盾',
       'block','1f2736 4c6275 bbc1bd fd9f39 6cf5ff',
       (92,62,31.6,14.71,17,44.1,39.4,1.22,8,1.16,1.61,1.51,1.43,7.7,16.33,8.43)),
      ('V006','妖姬','687271','绯门','orchid','常规','灯笼花冠与环形背饰',
       'gate','391832 922f57 f8ac92 fc4879 ffe4af',
       (101,51,18.91,10.76,5.71,32.71,29.61,.97,11,.99,1.11,.89,1.02,4.44,8.77,3.91)),
      ('V007','母体','707222','日冕','matron','母体','放射骨冠与胸前双层核心',
       'ward','381a29 913935 e4c38c ff4a22 ffe181',
       (109.4,67,32,14.44,16,45.1,43.9,1.27,10,1.31,1.66,1.51,1.44,8,16.76,9)),
      ('V008','终极母体','599505','蚀星','eclipse','母体','裂月光轮与胸腔射线棱镜',
       'evolve switch beam shell','171632 423673 e3c59f f13068 81faff',
       (139.6,83.1,43.11,18.15,21.36,57.76,56.61,1.57,10.6,1.68,2.13,1.985,1.87,10.8,21.64,12.36)),
    ]
    return {keys[0]:Strain(*keys,tuple(moves.split()),tuple(colors.split()),body)
            for *keys,moves,colors,body in data}
STRAINS=build()
def stature(r):
    from .rig import Stature
    hip,t,arm,hips,hunch,e,w,feet,n,skull,hands,bulk,lw,lean,spread,chin=r.proportions
    return Stature(hip,t,arm,hips,hunch,e,w,feet,n,skull,hands,bulk,lw,1,0,lean,spread,chin,True)

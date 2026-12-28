"""Historical lookup terms and independent studio designs.

Lookup names only appear in catalog metadata. Every face, outfit, ornament,
colourway and codename in these rigs is an independent construction.
"""
from dataclasses import dataclass
@dataclass(frozen=True)
class Role:
    uid:str
    ref:str
    source:str
    name:str
    frame:str
    head:str
    kit:str
    palette:str
    prop:str

OPERATORS="""\
P001 比伯 311391 砾岩 tall sentinel line dune A002
P002 盖兹 311392 沉潮 broad respirator grenadier deep A012
P003 哈珀 311393 银杉 tall cap ranger forest A043
P004 莱利 311394 砂轮 broad pilot comms rust A069
P005 劳伦 311395 岬角 tall visor patrol blue A001
P006 泰勒 311396 高隼 tall hood scout clay A009
P007 爱丽丝 313935 潮汐 slim braid runner sea A075
P008 安琪儿 313937 弧光 slim visor medic coral B002
P009 西娅 349985 南十字 slim cap patrol citrus A008
P010 辛蒂 349986 枫影 slim pony scout ember A066
P011 赤魔 381566 赤原 broad split fortress ember A097
P012 鬼雾 381568 弥雾 tall hood ranger ice C012
P013 贝拉 399550 铜羽 slim hood hunter violet A125
P014 唐娜 399552 北港 slim pilot comms slate A016
P015 杰森 399553 渡鸦 tall mono grenadier clay A060
P016 飞虎 399554 震山 broad sentinel patrol forest A099
P017 洛瑛 423270 拂晓 slim pony duel jade C002
P018 秦月 423271 藤花 slim split duel mulberry C035
P019 瑞秋 456619 泊湾 slim visor winter sky A117
P020 尤娜 456620 弦音 slim braid comms raisin B036
P021 艾莎 483437 寒汀 slim hood winter ice A034
P022 彤云 483462 火绒 slim cap winter peach B019
P023 朱丽叶 519174 云帆 slim pilot runner navy A114
P024 紫萱 519178 青藤 slim braid medic violet A124
P025 恶灵 576785 静音 tall respirator hunter raisin C036
P026 毒眼 600472 斑鬣 broad mono fortress acid A111
P027 弥赛娅 605632 照夜 slim pony line deep A110
P028 珍妮 600492 燕尾 slim cap runner coral D010
P029 龙隼 632155 鹫爪 tall split duel jade C031
P030 月永 646729 漫游 slim visor ranger citrus A108
P031 云力 646735 长夏 tall cap comms sea A093
P032 晓明 669520 北纬 tall mono patrol rust B038
P033 白狼 700567 风切 broad hood fortress slate A142
P034 矩阵 714073 准星 robot synth machine sky A121
P035 人类英雄 444575 折光 broad visor honor brass E003
P036 人类英雄 650682 凤羽 slim split honor plum E004
P037 机甲 656535 崎岖 robot synth fortress clay E009
P038 烈焰 678250 熔炉 robot mono machine ember E010
P039 团队英雄 576969 陨星 tall sentinel honor blue E007
"""
ROLES={r.uid:r for r in (Role(*line.split()) for line in OPERATORS.strip().splitlines())}
# Base weave, lacquer, linework, emitter, visor and hair
PALETTES={r[0]:r[1:] for r in (line.split() for line in """\
dune 51463d b59b75 f58b38 5ce5ee 255668 44291d
deep 212a3b 405777 e9b96b 6de4ff 253453 59444e
forest 363c36 798562 e0b059 ffa83e 553a28 453733
rust 393033 974a38 eaaa65 8df3e4 242d32 513836
blue 29394e 47769c dfdbcf 50e7ff 153e5c 251f2d
clay 524837 938267 82bcc0 65ffba 23635e 291d1d
sea 183d4a 258689 f2764f 95fff7 304960 a55130
coral 393347 ce7772 f2e8d7 51f5f9 393754 61362b
citrus 434a4d c5bc90 e99420 70faff 163c53 392934
ember 411f2f ad3935 fbab47 ffc451 482528 212033
violet 302746 664881 ebaf66 f49efe 452445 b38079
slate 29333a 8895a0 f37936 75dffc 304152 713b28
ice 374d62 bfd1d2 4a97b2 61f6fd 235473 eee0c6
jade 213234 478078 dfba7b 95ffdb 183837 19242e
mulberry 332038 8f3b61 f69c53 ff7dad 603750 312239
sky 2e3d57 6296c0 d8e6ee 60efff 20315e c97939
raisin 2b2639 534356 b9ae91 d1ff71 2c3741 998269
peach 543038 b84e4f eab371 ffff88 5b3635 332021
navy 19243b 3e4e7c f4e5c7 f0697f 25234b 614a32
acid 2d3931 5d7550 c3dc5e b6ff41 23402e 4f3322
brass 292837 b18a4a eecea2 5eeaff 203e51 523a24
plum 30283c 624263 d8b47a f57dd7 432a47 71383a
""".strip().splitlines())}

def stature(role):
    from .rig import Stature
    return Stature(**{
        'slim':dict(hip=94.5,torso=49,shoulders=18.1,hips=10.45,elbow=31.6,forearm=26.2,
                    arms=7.45,bulk=.89,legs_width=.955,legs=.96,skull=.965,hands=.953,neck=10.35),
        'broad':dict(hip=95,torso=53,shoulders=22.2,hips=11.4,elbow=33.5,forearm=27.4,
                    arms=9.3,bulk=1.105,legs_width=1.095,legs=1.07,skull=1.038,hands=1.065),
        'tall':dict(),
        'robot':dict(hip=98,torso=54,shoulders=22.95,hips=11.1,elbow=34.2,forearm=28,
                     arms=10.9,bulk=1.136,legs_width=1.08,legs=1.09,skull=1.015,hands=1.125)
    }[role.frame])

def courier(uid):
    """Pick a specific default actor. The authoring CLI may override this."""
    for role in ROLES.values():
        if role.prop==uid:return role
    fixed={'E002':'P035','E005':'P036','E008':'P037','D016':'P021','D014':'P030','C025':'P017',
           'A023':'P002','A041':'P003','B013':'P025','A086':'P010','C032':'P026','A095':'P034'}
    if uid in fixed:return ROLES[fixed[uid]]
    return ROLES[f"P{1+((int(uid[1:])+ord(uid[0])*7)*13)%33:03}"]

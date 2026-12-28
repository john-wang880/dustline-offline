"""A library of independently authored surface finishes for static props."""
import bpy
from functools import lru_cache

# main shell, second shell, furniture, bright metal, enamel, luminous inlay
PAINT = """
graphite 424c56 2c343d 242930 81919a cab089 c8eaf2
carbon   333d48 515d68 222731 8997a2 a5b3bb 88e9ff
charcoal 353c43 252c33 242728 717c80 e5ae4f ffdf75
iron     56616d 3b434b 30353b 9aabb4 cda56c ffe4a7
nickel   a5acb0 596977 303139 d9ded9 9c773c 9fd2f8
olive    454b40 687059 3c433b 8e997f d3bd80 d5ed94
sand     b4976e 826a4c 5a5144 d6bd92 343e46 ffd178
wood     404951 626c72 97441f b3bcc0 e6a75d ffa455
walnut   384047 737c81 653521 b6bebe d4aa68 ffee85
silver   cdd9df 8194a0 414e60 f5faf9 4d98c2 c4f2ff
gold     e7a93b 986020 442c25 ffde79 873638 ffee9c
marine   586779 384962 273442 92a6b3 b7cdcf 72b5ff
forest   536045 768566 273a29 98a579 272e24 e6e784
spirit   653233 293340 431e23 d4ac6e e3352d ff6327
ember    932b24 4f1b28 2f2230 dd9430 ff6327 ffbe42
ice      bfddeb 4084ad 234164 e9fafa 25bcff 6af4ff
trophy   213359 375c8f 26243c eab657 f0f0c7 67d5ff
cobalt   2b53a0 1b2a50 273049 a4bece 329bff 69dbff
star     543680 232953 20263b f2be6b cf71e8 eba3ff
flame    9a3028 552e20 432422 ffad3f f44124 ffdb46
cinder   423738 251f24 382127 e79a49 d94622 ff700d
phantom  324964 1d223a 222639 809bb9 b53e82 ff628e
floral   ac3964 f39eaf 562d51 f6e5c4 fce4eb ffa5d1
beam     233e64 365c94 1a2942 abc3dc 2e97ff 62f3ff
banner   963130 532833 54262a dab056 f5cf66 ffe455
falcon   62604a 3a403f 2f3435 eab656 ff9427 ffc847
glory    782933 283957 332836 f2c470 ede9dc f9b940
festive  ba2828 236953 612533 e1b069 ffefd5 fff2a7
storm    344265 231f38 2b2e42 d4a04b 6b96ff 6be7ff
hound    a04231 39252b 2c2930 b3ac91 87332a ff6331
wonder   f7d4e8 8856ae 543966 f5e6bb ef4484 8af6ff
blaze    b3451f 5d3934 322b26 ffca62 e94b23 ff9928
hell     50282e 22252d 322730 e29c43 c53a2c ff671e
lilac    d4a2ef 805ca1 463564 e8cf8a fd89c1 ffd7fb
python   56733a 374932 383e2b bfc16f 869e3f bdd657
tide     256782 163a4b 2c3943 ccced2 31d6ca 6fffff
candy    fabacd 64bdd8 933666 fdefbd f45775 70fffc
pluto    5f357e 202442 342b3a c69bce 8549c1 c777ff
tyrant   74563c 343845 222333 e3a74e f4d273 ffb92d
gate     384552 1c2833 1f2734 d89e52 d0553e ffa443
worn     6a6a60 414143 82482c cbac84 923a30 edb877
plasma   5b477f 272d4c 292139 c6c5e5 9b4ae1 eb66ff
resolve  21526e 233548 22313b c3d4d9 18b6b5 59ffd7
pupil    553b64 302940 261d39 a68ac0 d63780 ff448b
sirius   3152a6 1d2b4b 1f263f ebe6d5 6dceff 82f5ff
shark    2c6896 1d344b 26364a d6dfe0 ff6e5e 47e9ff
jade     208269 123e40 18313e f1cc79 38ed9e 67ffc0
aqua     168cb0 234e97 202e4e dfebf2 86df44 6bfeff
drake    3a3262 182b43 302145 d0a056 586cff 44c9ff
road     626260 343d43 272e39 dca444 ff8b22 ffd651
gale     e1e5ed 2a7286 233145 a2d5db 13e2ba 55fff5
moon     cbd9ed 535c98 24415b f5d489 95cafd 7ce7ff
halo     e7e6d7 b59556 41374b fcdc72 47a1c9 6ae7ff
eclipse  453566 25223c 2c2435 dfb876 8059f1 c991ff
lunar    e4edf7 6db9d9 244870 f5d999 28cdee acffff
nova     322747 581e59 231e32 ad98c4 e149c8 f671ff
prism    5588cb a44382 32376b dbeff2 ec9cef 73ffdf
ivory    f0eada 727e8c 282934 dca86d 28262a fbe99d
raptor   7a9a3e 3d5938 303727 e9bc65 f57631 deff5a
wildfire d74823 552d26 34242b ffc456 ed853b ffad2b
ocean    2861a2 173954 262641 8ecdf0 42cbea 7af7ff
infernal 78332d 28232a 331e22 d4a65e f75730 ffbd27
orbit    983b25 552b2a 452329 eeb771 f17845 ff8e35
venom    32624d 1d3736 262a34 caf07d 88c832 bbff36
rust     70483c 664336 473127 b08a61 d46132 f99536
cinnabar bb3535 6f2625 302c34 e6b073 efe6da ffb558
reaper   732439 242d37 291d2f bdc2d7 c83b61 ff2759
brass    b98a50 754e28 463728 f3c978 985d2f ff953c
diamond  24b6b1 168481 5e4033 91f9eb 408b95 9cfff7
hazard   e0a32e 333643 282b31 bdbcc4 ff7225 ffc529
terra    b24f3a 753d33 784735 e2a075 94432f ffb642
acid     638f37 3e5127 252935 bcec56 8adc37 c8ff67
harvest  e87822 a8411e 304827 eabd40 f44a1f ffc543
brazil   e6c92c 398256 183e79 e8ede5 328db9 91ffa4
sun      ac3020 941d30 57242a f7c854 fdda6c fff28d
"""
PALETTES={p[0]:tuple(p[1:]) for p in (s.split() for s in PAINT.strip().splitlines())}
COMMON={
'pastry':('dc9341',.09,.5),'crust':('a65723',.05,.54),
'jadeglass':('1a7451',.25,.15),'clay':('ae4f39',.01,.84),
'well':('0c121b',.20,.48),'black':('1f242c',.40,.39),'metal':('434b54',.78,.32),
'steel':('818f9b',.84,.29),'edge':('c9d1d4',.89,.24),'chrome':('edf5f9',.92,.15),
'rubber':('1c2026',.03,.64),'grip':('30343a',.09,.59),'wood':('8c4227',.06,.44),
'brass':('c89650',.82,.30),'gold':('f8c55c',.80,.22),'copper':('c17545',.76,.31),
'red':('ce3839',.20,.36),'orange':('ff8d27',.22,.38),'white':('dfddd8',.11,.34),
'teal':('1a8093',.40,.35),'cloth':('5a6355',.04,.75),'lens':('11576b',.57,.14),
'line':('79f4fc',.19,.21),'pink':('ff72b0',.24,.30),'green':('487f42',.12,.51),
'blue':('356cd6',.22,.32),'purple':('9045aa',.28,.35),'yellow':('ebc54e',.25,.37),
'ivory':('ebdcbc',.12,.37),'blackwood':('522d21',.06,.48),'dim':('344351',.68,.39)
}
COMMON.update({'glow_mint':('31ff8b',.04,.22),'glow_cyan':('53f5ff',.04,.22),
               'glow_azure':('329dff',.04,.22),'glow_sun':('ffd758',.04,.22)})
for pigment in ('red','orange','yellow','green','teal','blue','purple'):
    COMMON['glow_'+pigment]=(COMMON[pigment][0],.04,.23)
@lru_cache(None)
def palette_for(name):
    c=PALETTES[name]
    assert len(c)==6
    p=COMMON.copy()
    bright=name in {'gold','silver','nickel','moon','brass','iron','trophy','lunar'}
    p.update({key:(color,mt,rough) for key,color,mt,rough in zip(
        ['body','plate','furn','trim','accent','light'],c,
        [.79 if bright else .51,.69 if bright else .49,.22,.84,.29,.21],
        [.26 if bright else .33,.35,.46,.24,.31,.21])})
    if name in ('wood','walnut','worn'):p['furn']=(c[2],.04,.39)
    if name in ('terra','candy','brazil','cinnabar','harvest'):
        p['body']=(c[0],.10,.49)
    p['shade']=p['plate']
    return p

def srgb(h):
    def channel(b):
        q=int(b,16)/255
        return q/12.92 if q<=.04045 else ((q+.055)/1.055)**2.4
    return tuple(channel(h[i:i+2]) for i in (0,2,4))+(1.0,)

_registry={}
def material(role,palette):
    hexcol,metal,rough=palette[role]
    wood=role in ('wood','blackwood') or role=='furn' and metal<.05
    emission=1.7 if role in ('light','line') else (2.3 if role.startswith('glow_') else 0)
    key=(role,hexcol,metal,rough,wood,emission)
    if key in _registry:return _registry[key]
    m=bpy.data.materials.new(f'{role} · {hexcol}')
    _registry[key]=m
    m.use_nodes=True
    color=srgb(hexcol)
    m.diffuse_color=color
    m.metallic=metal
    m.roughness=rough
    tree=m.node_tree
    N=tree.nodes
    link=tree.links.new
    b=N.get('Principled BSDF')
    b.inputs["Base Color"].default_value=color
    b.inputs["Metallic"].default_value=metal
    b.inputs["Roughness"].default_value=rough
    if emission:
        b.inputs["Emission Color"].default_value=color
        b.inputs["Emission Strength"].default_value=emission
    if role=='jadeglass':
        b.inputs['Transmission Weight'].default_value=.19
        b.inputs['Coat Weight'].default_value=.39
    if wood or role in ('grip','rubber','cloth','clay'):
        coord=N.new('ShaderNodeTexCoord');coord.location=(-1090,95)
        mapping=N.new('ShaderNodeVectorMath');mapping.operation='MULTIPLY';mapping.location=(-875,95)
        mapping.inputs[1].default_value=(2,24,26) if wood else (42,42,42)
        link(coord.outputs['Object'],mapping.inputs[0])
        grain=N.new('ShaderNodeTexNoise');grain.location=(-660,95)
        grain.inputs['Scale'].default_value=9 if wood else 12
        grain.inputs['Detail'].default_value=3.5
        grain.inputs['Roughness'].default_value=.6
        grain.inputs['Distortion'].default_value=.8 if wood else .06
        link(mapping.outputs[0],grain.inputs['Vector'])
        height=N.new('ShaderNodeBump');height.location=(-235,-230)
        height.inputs['Strength'].default_value=.23 if wood else .30
        height.inputs['Distance'].default_value=.0002 if wood else .00056 if role=='clay' else .00013
        link(grain.outputs[0],height.inputs['Height']);link(height.outputs['Normal'],b.inputs['Normal'])
        if wood:
            ramp=N.new('ShaderNodeValToRGB');ramp.location=(-390,175)
            cr=ramp.color_ramp
            for i,t in enumerate((.29,.7)):
                cr.elements[i].position=t
                cr.elements[i].color=tuple(min(1,q*(.37 if i==0 else 1.65)) for q in color[:3])+(1,)
            link(grain.outputs[0],ramp.inputs[0]);link(ramp.outputs[0],b.inputs['Base Color'])
    if role in {'lens','trim','light','body'}:b.inputs["Coat Weight"].default_value=.22
    if role in {'edge','chrome','steel','trim'} and 'Anisotropic' in b.inputs:
        b.inputs["Anisotropic"].default_value=.2 if 'Anisotropic' in b.inputs else 0
    return m


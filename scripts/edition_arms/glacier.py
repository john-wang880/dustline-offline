"""A040. Cobalt enamel pair with independently opening crystal fins."""
from .loom import *
from .fieldwork import materials,stud

TITLE='钴蓝 · 裂晶'

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈')
    p.colors(cobalt=('204da7',.64,.28),navy=('142346',.71,.33),azure=('3687dd',.72,.241),
             silver=('b9cbde',.82,.257),frost=('8be5ef',.41,.26),
             quartz=('affdfa',.34,.27),clay=('d47b45',.73,.269),orchid=('829ffd',.37,.24),
             glow_a=('286efa',.04,.22),glow_b=('41cdea',.04,.217),glow_c=('d4fffe',.02,.18),
             glow_d=('6b65ea',.06,.221),glow_e=('8fbdff',.08,.24))
    p.patterns.update(cobalt='blue',navy='weave',azure='blue',silver='blue',clay='blue')
    for m in p.mounts:
        s=m.side
        g.hand(m.label)
        with moved(-s*9.75,s*2.75,s*11.5,ry=-s*3,sy=s):
            crest(p,m)
    g.hand('')

def crest(p,m):
    side=m.side
    tag=' · '+m.label
    ice='orchid' if side==1 else 'frost'
    primary='glow_d' if side==1 else 'glow_a'
    accent='glow_e' if side==1 else 'glow_b'
    axis=g.state.transforms[-1].to_3x3().copy()
    local=g.state.transforms[-1].inverted()@m.matrix.inverted()
    end,_,z=local@m.tip
    origin=tuple(g.at((end,0,z)))
    def cue(b):
        return pulse(b.t-side,-2.,0.,1.,4.9) if b.display else b.hit if b.mode=='shoot' else 0.
    def aura(b):
        return pulse(b.t-side,-3.7,0.,2.4,8.1) if b.display else b.glow if b.mode=='shoot' else 0.
    p.layer('钴釉腰壳'+tag)
    slab([(-9.99,1.411),(-9.561,6.174),(-8.06,7.531),(10.5,7.531),
          (14.343,6.849),(16.261,4.031),(15.716,.769),(9.158,-.121),(7.119,.131),
          (2.891,-.146),(-6.213,-.031)],4.298,'navy',b=.381,rim='azure')
    box(3.391,7.66,22.997,1.074,3.618,'black',b=.183,cut=.414)
    for i in range(11):
        box(-4.715+i*1.664,8.02,1.062,.599,3.349,'plate',b=.103,cut=.163)
    for x in (-7.183,13.17):
        for s in BOTH:
            box(x,8.921,2.873,2.194,.578,'navy',s*1.537,.119,.756)
            cy(x,8.993,1.711*s,1.963*s,.431,'silver',12,.069)
            box(x,9.217,1.077,.97,.681,ice,s*.382,.158,.221)
    box(-7.16,8.267,2.843,.787,3.591,'cobalt',b=.17,cut=.337)
    p.layer('端缘齿带'+tag)
    cx(12.85,end-.941,z,1.799,'black',n=12,be=.169,sm=False)
    cx(end-2.187,end-.751,z,1.897,'plate',n=24,be=.129)
    for k in range(12):
        with moved(0,0,z,rx=k*30):
            box(end-1.45,1.912,1.314,.236,.44,'silver',b=.071,cut=.107)
    cx(end-.918,end-.681,z,1.786,ice)
    cx(end-.794,end-.073,z,1.641,'navy',n=16,be=.091)
    cx(end-.119,end,z,1.201,'ink',n=20,be=.031)
    ring((end-.11,0,z),X,1.23,.118,'azure',20,6)
    p.layer('纵向冰脊'+tag)
    for s in BOTH:
        with moved(sy=s):
            slab([(-9.913,2.051),(-8.258,5.91),(-6.803,6.907),(9.17,6.891),
                  (12.193,6.396),(15.143,2.169),(15.053,.818),(8.539,.221),(4.61,2.187),
                  (.296,.401),(-6.979,.473)],.697,'cobalt',2.267,.208,'azure')
            for i in range(5):
                box(-7.888+1.313*i,4.848,.717,2.476,.206,'navy',2.613,.067,.263,26)
            for i in range(4):
                x=9.814+i*1.182
                box(x,2.061,.77,2.547,.517,'black',2.676,.11,.224,18.75)
                box(x+.042,2.087,.387,2.218,.209,'plate',2.906,.067,.164,18.75)
            slab([(-9.639,2.419),(-2.144,2.913),(1.701,4.597),(2.341,3.419),
                  (.815,2.443),(-1.991,1.239),(-8.129,1.124)],.269,'black',2.64,.068)
            slab([(-7.71,2.10),(-1.967,2.44),(1.539,3.879),(-2.353,1.786)],.131,ice,2.809,.037)
            for x in (-8.673,-3.116,6.381):
                stud(x,2.771,1.983,.336,'silver',True)
            cy(4.14,4.387,2.507,2.911,2.27,'navy',12,.163,sm=False)
            ring((4.14,2.981,4.387),Y,1.986,.12,'silver',12,5)
            gem(4.14,3.023,4.387,1.456,ice,6,.477)
            for i in range(3):
                dial(4.14,3.041,4.387,1.62,1.828,7+i*120,65+i*120,.13,'clay',9)
            leaf([(-8.943,2.17,6.382,.78,.41),(-11.391,2.286,5.051,.64,.33),
                  (-12.73,2.669,3.75,.071,.052)],'navy','azure')
    def open_fin(b):
        t=max(cue(b),.61*aura(b))
        if b.mode=='reload':
            t=.76*pulse(b.phase,.274+.144*side,.376+.144*side,.46+.144*side,.624+.144*side)
        return motion(ry=11.3*t)
    p.layer('张合晶羽'+tag,tuple(g.at((5.42,0,5.33))),open_fin)
    for s in BOTH:
        with moved(sy=s):
            for i in range(3):
                x,z0=5.107+1.73*i,5.735-.423*i
                leaf([(x,2.591,z0,.263,.187),(x+.636,2.758,z0+.381,.789,.536),
                      (x+2.411,2.962,z0+1.269,.693,.414),
                      (x+4.331,2.608,z0+4.379-i*.491,.039,.063)],
                     'azure' if i!=1 else 'cobalt',ice,'navy')
    def exchange(b):
        if not b.display:return motion()
        t=pulse(b.phase,.51+.038*side,.64+.038*side,.733+.038*side,.933+.038*side)
        return motion(tuple(axis@V((0,0,-5.419*t))))
    p.layer('霜纹匣底'+tag,tuple(m.matrix.inverted()@m.center),exchange,'Feed')
    box(-.323,-11.947,3.594,8.147,2.747,'navy',b=.187,cut=.347)
    box(-.323,-15.09,4.071,1.619,3.197,'cobalt',b=.246,cut=.389,rim='azure')
    for s in BOTH:
        with moved(sy=s):
            for i in range(3):
                box(-1.394+1.037*i,-11.143,.486,5.597,.192,'plate',1.369,.061,.178)
            box(-.241,-15.094,2.641,.338,.161,ice,1.602,.061,.153)
    if not p.fx:return
    p.flash('碎光'+tag,lambda b:motion(scale=cue(b)),origin)
    with moved(end,0,z):
        shard((.039,0,0),(10.257,0,0),1.024,'glow_c',accent,'glow_c',6)
        for k in range(6):
            with moved(rx=k*60):
                shard((.321,0,.079),(5.603,.167,1.979),.473,accent,'glow_c',primary)
    for i in range(2):
        def flare(b,i=i):
            t=sat((b.t-(side if b.display else 0))/8)
            return motion(tuple(axis@V((t*(5.1+i*4.2),0,0))),rx=side*24*t,scale=aura(b)**.79)
        p.flash('冰光 '+str(i+1)+tag,flare,origin)
        with moved(end,0,z):
            for k in range(6):
                with moved(rx=k*60+i*16):
                    shard((1.13,0,1.116),(4.17+i*.31,.364,3.51+i*.315),.317,primary,accent,'glow_c')
                    shard((5.091,0,3.977),(6.371,.179,5.013),.121,accent,'glow_c',primary)

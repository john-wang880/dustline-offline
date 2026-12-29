"""A086. Enamel koi pair with separate fin pivots and side-specific event keys."""
from .loom import *
from .fieldwork import materials,stud

TITLE='潮汐 · 双鲤'

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈')
    p.colors(blue=('226288',.527,.267),lagoon=('3599ad',.687,.239),
             red=('a13532',.517,.281),vermillion=('d8683b',.571,.313),
             copper=('d3a256',.79,.293),edge=('e6c27f',.84,.241),
             pearl=('d8e3de',.767,.297),silk=('30324a',.559,.327),
             ink=('1c2332',.639,.397),carbon=('2c303b',.217,.439),
             water=('63defb',.107,.234),fire=('ffad5b',.131,.247),
             glow_a=('ff7147',.034,.231),glow_b=('ffd166',.04,.197),glow_c=('fffdeb',.03,.179),
             glow_d=('5abdf1',.029,.191),glow_e=('77fff6',.029,.204))
    p.patterns.update(blue='blue',red='blue',ink='blue',copper='blue',
                      silk='folded',pearl='blue',carbon='weave')
    for m in p.mounts:
        s=m.side
        g.hand(m.label)
        with moved(-s*12.25,s*3.2,s*12,ry=-s,rz=1.6*s,sy=s):
            fish(p,m)
    g.hand('')

def fish(p,m):
    tag=' · '+m.label
    s=m.side
    base,shine,fire,fine=('blue','lagoon','water','pearl') if s==1 else ('red','vermillion','fire','copper')
    colors=('glow_d','glow_e','glow_c') if s==1 else ('glow_a','glow_b','glow_c')
    x0,y,z=V(g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.tip))
    axis=g.state.transforms[-1].to_3x3().copy()
    def hit(b):
        if b.display:return pulse(b.t-s,-2,0,1,5)
        return b.hit if b.mode=='shoot' or (b.mode=='alt' and s==-1) else 0.
    def fade(b):
        if b.display:return pulse(b.t-s,-4,0,4,11)
        return b.glow if b.mode=='shoot' or (b.mode=='alt' and s==-1) else 0.
    def layer(key,pivot=None,pose=None,socket='Weapon'):
        p.layer(key+tag,tuple(g.at(pivot)) if pivot else None,pose,socket)
    def flash(key,pose):
        p.flash(key+tag,pose,tuple(g.at((x0,0,z))))
    layer('锦纹外壳')
    slab([(-15.21,3.16),(-13.317,5.713),(-5.419,7.721),(8.613,7.547),
          (17.316,6.113),(19.167,5.081),(19.21,1.041),(16.371,.263),(8.817,-.411),
          (5.661,.116),(-.667,-.291),(-3.213,-1.517),(-7.894,-1.411),(-13.841,1.219)],
          5.019,'ink',b=.696,rim=base)
    box(-1.479,7.377,17.413,.926,4.041,'silk',b=.217,cut=.284)
    for side in BOTH:
        with moved(sy=side):
            slab([(-13.713,3.123),(-8.841,5.697),(.434,6.597),(8.137,6.386),
                  (10.579,4.13),(8.571,1.793),(-4.649,.314),(-11.887,2.409)],
                 .959,base,2.469,.249,fine)
            for j in range(3):
                for k in range(6-j%2):
                    x=-7.447+2.641*k+j%2*1.239
                    q=2.174+1.497*j+.037*x+.147*sin(.419*x+j)
                    r=1.154+.184*sin(k+j)
                    leaf([(x-1.679,2.913,q,.057,.071),(x-.47,3.069,q+.103,.61*r,.219),
                          (x+.239,3.096,q+.041,.851*r,.281),(x+1.31,2.971,q,.457*r,.127),
                          (x+1.593,2.913,q-.039,.171,.037)],shine if (k+j)%3 else base,fine,'silk')
            # Layered gill plates sweep back under the eye.
            for j in range(3):
                leaf([(9.38+j*1.387,2.696,6.261,.071,.083),
                      (8.097+j*1.477,3.047,4.494,1.057,.363),
                      (8.409+j*1.587,3.107,2.627,.839,.379),
                      (6.637+j*1.597,2.971,1.073,.119,.19)],
                     shine if j==1 else base,fine)
            slab([(11.891,5.9),(15.037,6.193),(19.731,4.947),(21.063,3.89),
                  (16.231,3.16),(20.127,2.294),(16.827,.773),(12.919,1.183),
                  (11.427,2.936)],.87,base,2.664,.213,fine)
            cy(14.678,4.666,2.881,3.349,1.237,'ink',20,.141)
            cy(14.678,4.666,3.237,3.387,1.057,fine,21,.071)
            gem(14.678,3.427,4.666,.917,fire,9,.374)
            gem(14.961,3.719,4.673,.433,'ink',7,.361)
            gem(14.934,3.887,4.914,.161,'pearl',6,.211)
            curve([(17.116,3.119,2.776),(18.071,3.416,1.543),(16.291,3.841,.513),
                   (13.631,4.097,.514),(12.361,3.91,.926)],.116,fine)
            stud(-10.854,3.161,3.543,.34,fine,True)
    layer('潮纹提梁')
    slab([(-7.613,6.721),(-9.389,9.073),(-8.917,10.431),(-5.747,11.041),
          (8.981,10.661),(13.439,8.344),(12.739,6.397),(10.274,6.063),
          (8.671,8.941),(-5.817,9.137),(-5.593,7.031)],2.696,'silk',b=.36,rim=fine)
    box(-7.937,10.81,2.717,1.014,3.491,base,b=.28,cut=.397)
    box(10.867,10.227,1.133,1.519,.73,fine,b=.219,cut=.169)
    cx(10.221,10.71,10.716,.211,fire,n=13,be=.057)
    for side in BOTH:
        with moved(sy=side):
            box(-8.29,11.44,1.787,1.207,.713,'ink',1.241,.243,.176)
            cx(-9.239,-9.017,11.62,.173,fire,1.29,11,.051)
            g.mark([(-5.817,10.493),(7.61,10.121),(10.049,8.986)],.239,1.423,shine,.144)
    layer('水纹前缘')
    cx(15.117,x0-1.367,z,1.471,'silk',n=14,be=.264)
    cx(x0-4.09,x0-.919,z,1.641,base,n=12,be=.349,sm=False)
    for x in (x0-3.29,x0-2.41,x0-1.67):
        ring((x,0,z),X,1.631,.13,fine,14,7)
    cx(x0-1.217,x0-.319,z,1.294,fine,n=18,be=.136)
    cx(x0-.547,x0,z,.939,'ink',n=16,be=.091)
    def dip(b):
        a=pulse(b.phase-.046*s,.517,.614,.694,.881) if b.display else 0.
        return motion(tuple(axis@V((-.74*a,0,-3.713*a))))
    layer('嵌纹匣底',(-2.791,0,-12.44),dip,'Feed')
    box(-2.739,-11.979,3.947,7.516,2.726,'carbon',b=.321,cut=.271,angle=-6.21)
    box(-3.117,-15.401,4.391,1.337,3.034,base,b=.241,cut=.46,angle=-6.21)
    for side in BOTH:
        with moved(sy=side):
            box(-2.817,-12.371,1.416,4.371,.197,'ink',1.367,.079,.517,angle=-6.21)
            for i in range(3):
                box(-2.711-i*.116,-11.117-i,1.153,.314,.184,fine,1.497,.054,.129,-23)
    for k in BOTH:
        def steer(b,k=k):
            return motion(ry=k*(19*hit(b)+7.83*fade(b)))
        layer('流尾上鳍' if k>0 else '流尾下鳍',(-12.513,0,3.37),steer)
        with moved(-12.513,0,3.37,sz=k):
            leaf([(.734,0,-.371,.719,1.927),(-1.937,0,.571,1.441,1.761),
                  (-4.47,0,2.191,1.864,1.513),(-6.407,0,4.287,1.118,1.24),
                  (-7.441,0,6.717,.137,.127)],base,fine,shine)
            for side in BOTH:
                with moved(sy=side):
                    streak([(-1.541,1.711,.347),(-3.741,1.667,1.737),
                            (-5.517,1.57,3.391),(-6.877,.88,5.431)],.239,fire)
    if not p.fx:return
    a,c,h=colors
    flash('碎光',lambda b:motion(scale=hit(b)))
    with moved(x0,0,z):
        shard((0,0,0),(13.881,0,0),1.429,c,a,h)
        for i in range(6):
            with moved(rx=i*60+17):
                shard((.314,0,.419),(6.331,0,2.483),.51,a,h,c)
    for k in BOTH:
        flash('潮花 '+str(k),lambda b:motion(scale=fade(b)**.86))
        with moved(x0,0,z,sz=k):
            for j in range(6):
                with moved(rx=j*31):
                    x=8.979+2.717*cos(1.63*j)
                    streak([(1.81,0,.097),(x*.41,-.59,1.661),(x*.78,-.42,2.47),
                            (x+.119,.31,2.593-.16*j)],.111,c if j%2 else a)
                    gem(x+.627,.34,2.593-.16*j,.284,c,5,.779)

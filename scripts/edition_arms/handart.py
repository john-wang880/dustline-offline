"""Paired accessory alignment, etched grip, and sidearm-specific cue layers."""
from .loom import *
from .fieldwork import stud

def medallion(x,y,z,color='brass',gemstone='ink',r=1,angle=0):
    with moved(x,y,z,s=r,ry=angle):
        cy(0,0,-.21,.01,1.13,'black',24,.049)
        cy(0,0,-.021,.095,1.04,color,24,.056)
        cy(0,0,.076,.154,.93,gemstone,24,.022)
        for i in range(3):
            with moved(ry=i*120):
                slab([(-.27,.31),(-.14,.61),(.15,.86),(.079,.43),
                      (.26,.07),(.037,.18)],.09,color,.17,.024)
        gem(0,.21,0,.179,color,6,.27)

def grip(p,m,skin,base,tone,inset,wide=False):
    # The slide and feed remain separate shell meshes. Their pivots still
    # come from the legacy actor, including the paired, tilted display pose.
    label=' · '+m.label if m.label else ''
    p.layer('手工嵌面'+label)
    dx,dy,dz=V(g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.center))
    with moved(sx=1.053 if wide else .98,sy=1.067 if wide else .996):
        shell=[(-4.19,1.27),(2.97,1.49),(2.84,-1.19),(2.39,-2.44),(2.81,-3.27),
               (2.77,-3.74),(1.93,-5.41),(1.98,-5.82),(.98,-7.44),(1.09,-7.94),
               (.11,-9.66),(.21,-10.29),(.42,dz+1.54),(-5.78,dz+.97),
               (-6.4,dz+1.45),(-5.57,dz+3.46),(-3.47,-2.79),(-3.71,-1.09),(-4.49,-.36)]
        slab(shell,3.57,base,b=.41,rim=tone)
        for s in BOTH:
            with moved(sy=s):
                panel=[(-2.63,-1.23),(1.77,-1.54),(2.17,-2.83),(.99,-5.49),
                       (-.86,dz+2.06),(-4.97,dz+1.79),(-5.27,dz+2.44),(-2.89,-2.17)]
                slab(panel,.59,skin,1.71,.219,'metal')
                for i in range(13):
                    t=i/12
                    zz=-2.61+(dz+5.38)*t
                    xx=-.36-2.71*t
                    for j in range(8):
                        x=xx+(j-3.5)*.401+.09*(-1)**i
                        if (x+1.57)**2+(zz+5.73)**2<1.69:continue
                        slab(regular(x,zz,.187,4,0,.241),.129,inset,2.001,.047)
                stud(-.61,2.07,-2.18,.293,tone,True)
                stud(-2.84,2.07,dz+2.497,.293,tone,True)
                medallion(-1.57,2.097,-5.73,tone,skin,.93,16)
                box(-2.84,dz+1.293,4.63,.18,.111,tone,1.789,.042,.089,5.4)
    def drift(b):
        # A short release in the tabletop preview only. Held models already
        # have the original Feed parenting with its full removal and return.
        if not b.display:return motion()
        a=pulse(b.phase,.48,.64,.76,.92)
        v=g.transform(ry=14).to_3x3()@V((0,0,-4.73*a))
        return motion(tuple(frame@v))
    frame=g.state.transforms[-1].to_3x3().copy()
    p.layer('匣底饰盖'+label,tuple(g.at((dx,dy,dz))),drift,'Feed')
    with moved(dx,dy,dz,ry=14):
        box(0,4.24,4.13,9.18,2.71,'metal',b=.34,cut=.37)
        box(0,.43,5.89,1.441,3.98,'black',b=.29,cut=.41,angle=19.4)
        box(.019,-.32,4.97,.46,3.61,base,b=.11,cut=.173,angle=19.4)
        for s in BOTH:
            with moved(sy=s):
                box(.011,.46,4.18,.31,.097,tone,1.991,.027,.091,19.4)
                box(-.64,4.27,1.06,6.81,.18,'ink',1.338,.057,.41)
                for j in range(5):
                    cy(-.64,2.04+1.14*j,1.402,1.487,.183,tone,10,.027)
                box(.58,4.81,.34,5.24,.119,'steel',1.376,.039,.148)

def flare(p,m,colors,offset=0,pair=False):
    if not p.fx:return
    label=' · '+m.label if m.label else ''
    x,y,z=V(g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.tip))
    axis=g.state.transforms[-1].to_3x3().copy()
    origin=tuple(g.at((x,y,z)))
    def spike(b):
        if b.display:return pulse(b.t-offset,-2,0,1,5)
        return b.hit if b.mode=='shoot' else 0.
    def fade(b):
        if b.display:return pulse(b.t-offset,-3,0,3,10)
        return b.glow if b.mode=='shoot' else 0.
    p.flash('碎光'+label,lambda b:motion(scale=spike(b)),origin)
    bright,tint,outer=colors
    with moved(x,y,z):
        orb(.79,0,0,2.24,.96,.96,bright,10,5)
        shard((.1,0,0),(9.84 if pair else 14.23,0,0),1.18,tint,bright,outer)
        for i in range(7):
            with moved(rx=i*360/7+13):
                shard((.17,0,.31),(5.47+(i%3)*.81,0,1.78+.61*(i%2)),.47,outer,tint,bright)
    for j in range(2):
        def drift(b,j=j):
            t=sat(((b.t-offset) if b.display else b.t)/9)
            return motion(tuple(axis@V((.39+t*4.67,0,0))),scale=fade(b)**.72)
        p.flash('流火 '+str(j+1)+label,drift,origin)
        rng=Random(3271+j+offset)
        with moved(x,y,z):
            for i in range(8):
                with moved(rx=i*45+j*22.5+rng.uniform(-11,11)):
                    a=rng.uniform(5.1,12.73)
                    b=rng.uniform(1.69,4.91)
                    streak([(.23*a,0,.19*b),(.68*a,0,.73*b),(a,0,b)],.0617,tint if i%3 else outer,5)
                    shard((a+.19,0,b),(a+1.119,0,b+.27),.128,outer,bright,tint,5)
            if pair:
                with moved(2.04,0,0,rz=90):
                    for i in range(4):
                        dial(0,0,0,1.89,2.158,90*i+2,90*i+68,.18,outer,8)

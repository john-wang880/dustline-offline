"""B010. Nickel and walnut pair with two relief landscapes and an articulated crest."""
from .loom import *
from .fieldwork import materials,stud
from .handart import grip,flare

TITLE='雾银 · 峡湾'

def draw(p):
    materials(p)
    p.keep('扳机护圈')
    p.colors(silver=('b4b7b6',.84,.257),chrome=('d4dbe0',.91,.21),
             iron=('414453',.81,.27),brass=('cf9553',.83,.266),
             fir=('386969',.63,.26),dusk=('8b4931',.63,.27),
             walnut=('6c3623',.18,.41),rose=('965233',.17,.37),
             warm=('ffc378',.15,.25),cool=('93faf2',.14,.25),
             glow_a=('f6752c',.07,.22),glow_b=('ffb54c',.03,.23),glow_c=('fff7d3',.02,.18),
             glow_d=('3bb8d0',.08,.21),glow_e=('80f2e1',.04,.19))
    p.patterns.update(silver='blue',iron='blue',brass='blue',walnut='walnut',rose='walnut')
    for m in p.mounts:
        s=m.side
        g.hand(m.label)
        with moved(-s*7.58,s*2.49,s*8.175,ry=-s*2.2,rz=s,sy=s):
            arm(p,m)
    g.hand('')

def arm(p,m):
    label=' · '+m.label
    s=m.side
    water,horizon,wood=('fir','cool','walnut') if s>0 else ('dusk','warm','rose')
    glares=('glow_d','glow_e','glow_c') if s>0 else ('glow_a','glow_b','glow_c')
    mat=g.state.transforms[-1].to_3x3().copy()
    end,_,z=V(g.state.transforms[-1].inverted()@(m.matrix.inverted()@m.tip))
    grip(p,m,wood,'iron','brass','black',True)
    p.layer('厚肩弧架'+label)
    slab([(-5.33,2.19),(-4.35,1.27),(-4.01,.25),(1.68,-.69),(2.57,.31),(7.36,.29),
          (8.41,-.41),(18.42,-.42),(20.46,.47),(20.72,2.42),(-5.39,2.67)],4.16,'iron',b=.38,rim='silver')
    box(8.33,2.28,25.664,.47,4.413,'black',b=.107,cut=.15)
    box(14.71,.117,10.33,.81,2.991,'black',b=.159,cut=.207)
    slab([(2.41,-.31),(3.19,.37),(4.44,.33),(4.041,-.66),(4.81,-1.87),(4.28,-2.14),
          (3.18,-1.64)],.975,'silver',b=.15)
    for f in BOTH:
        with moved(sy=f):
            box(3.97,1.628,9.811,.573,.27,'black',2.117,.06,.159)
            box(3.443,1.622,7.17,.253,.221,'chrome',2.221,.044,.067)
            for j in (0,1):
                stud(1.093+j*5.48,2.314,1.628,.367,'steel',True)
            for j in range(6):
                box(10.22+j*1.54,.87,.734,.911,.19,'black',2.08,.058,.231,21)
            for j in range(6):
                box(11.126+j*1.268,-.24,.731,.53,.269,'iron',1.493,.073,.127)
    p.layer('六棱端圈'+label)
    cx(14.319,end-.271,z,1.011,'black',n=24)
    cx(20.99,end-.327,z,1.305,'silver',n=8,be=.136,sm=False)
    cx(end-.491,end-.106,z,1.162,'brass',n=24,be=.058)
    cx(end-.187,end,z,.91,'ink',n=20,be=.044)
    ring((end-.027,0,z),X,.743,.083,'steel',24,6)
    p.layer('山脊披银'+label)
    slab([(10.27,2.71),(23.51,2.607),(23.569,5.81),(22.634,6.446),(15.72,6.631),
          (14.672,5.71),(10.29,4.959)],3.48,'iron',b=.338,rim='silver')
    for f in BOTH:
        with moved(sy=f):
            box(19.448,4.559,7.761,2.943,.413,'silver',1.799,.131,.374)
            for k in range(4):
                box(17.53+k*1.243,4.301,.563,1.781,.205,'iron',2.017,.061,.173,-17)
            stud(22.076,2.029,4.384,.341,'pin')
    box(21.73,6.686,1.347,.723,.821,'black',b=.113,cut=.173)
    cx(20.991,21.071,6.75,.197,horizon,n=12,be=.02)
    def beat(b):
        if b.display:return pulse(b.t-s,-1.8,0,1,4.61)
        if b.mode=='shoot':return max(b.hit,.71*pulse(b.t,-1.1,0,.24,4.8))
        if b.mode=='reload':return .617*pulse(b.phase,.616+.107*s,.678+.107*s,.703+.107*s,.779+.107*s)
        return 0.
    def corridor(b):
        return motion(tuple(mat@V((-2.41*beat(b),0,0))))
    p.layer('峡湾刻景'+label,tuple(g.at((3.819,0,3.81))),corridor)
    slab([(-5.18,2.681),(-4.99,5.48),(-3.93,6.446),(14.219,6.47),(15.21,5.58),
          (15.21,2.739),(14.79,2.451),(-4.916,2.451)],4.147,'silver',b=.321,rim='chrome')
    box(4.63,6.452,17.119,.517,2.41,'iron',b=.104,cut=.122)
    for f in BOTH:
        with moved(sy=f):
            box(-3.5,6.682,1.632,.961,1.011,'black',1.238,.164,.173)
            cx(-4.441,-4.301,6.797,.159,horizon,1.238,10,.031)
            for j in range(7):
                box(-4.264+j*.664,4.337,.327,2.398,.247,'iron',2.054,.067,.101,17.)
            box(7.672,4.363,13.492,2.827,.179,'brass',2.113,.056,.407)
            box(7.722,4.377,13.065,2.561,.191,'ink',2.171,.057,.33)
            cy(10.81,4.683,2.245,2.317,.792,horizon,22,.042)
            for j,(base,mounts,tone) in enumerate((
                (3.411,[(1.43,4.399),(2.71,4.683),(4.58,4.091),(7.361,5.42),
                         (8.483,4.312),(10.876,4.507),(12.217,5.086),(14.031,4.073)],'steel'),
                (3.286,[(1.569,4.638),(3.651,5.34),(7.695,3.804),(9.986,4.518),
                         (11.783,3.717),(14.039,4.694)],water))):
                slab([(1.657,base),*mounts,(13.984,base)],.103,tone,2.323+j*.057,.027)
            for j in range(4):
                box(3.017+j*2.77,3.412+.166*(j%2),1.778,.082,.081,'chrome',2.461,.017,.039)
    p.layer('尾羽'+label,tuple(g.at((-4.817,0,2.788))),lambda b:motion(ry=29*beat(b)))
    with moved(-5.11,0,3.27):
        box(0,0,1.51,2.69,1.227,'black',angle=21,cut=.257)
        ring((-.67,0,1.721),Y,.947,.294,'silver',22,7)
        cy(-.24,-.197,-.747,.747,.342,'brass',14)
    flare(p,m,glares,s,True)

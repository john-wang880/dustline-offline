"""Shared finish studies for the wooden, graphite and olive props."""
from .loom import *

def materials(p):
    p.patterns={'furn':'rubber','grip':'rubber','rubber':'rubber','body':'blue',
                'metal':'blue','plate':'blue','black':'blue','steel':'blue','welt':'weave'}
    p.colors(body=('30363d',.73,.31),plate=('444f59',.68,.34),metal=('40434a',.83,.31),
             oxidised=('495054',.72,.39),steel=('818688',.82,.31),trim=('979b96',.84,.24),
             furn=('232833',.19,.43),black=('141b21',.47,.33),accent=('d6cab2',.11,.58),
             rubber=('242423',.13,.65),grip=('2e3031',.14,.53),welt=('595646',.15,.67),
             pin=('5e676d',.71,.24),enamel=('bd6938',.18,.37),coal=('752712',.19,.31))

def profile(stations,material,n=24,power=.78,accents=None):
    """Softly rounded, slightly asymmetric cross-sections for moulded surfaces."""
    verts=[]
    for x,z,ry,rz in stations:
        def bend(a):return (1 if a>=0 else -1)*abs(a)**power
        for j in range(n):
            t=tau*j/n
            verts.append((x,ry*bend(cos(t))*(1-.045*sin(t)),z+rz*bend(sin(t))))
    faces=[tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]
    mats=[material,material]
    for i in range(len(stations)-1):
        for j in range(n):
            a=i*n+j
            b=i*n+(j+1)%n
            faces.append((a,b,b+n,a+n))
            mats.append((accents or {}).get(i,material))
    g.send(verts,faces,mats,[False]*2+[True]*(len(faces)-2))

def stud(x,y,z,r,tone='pin',slotted=False):
    cy(x,z,y-r*.29,y+r*.09,r*1.19,'shadow',12,r*.11)
    cy(x,z,y,y+r*.42,r,tone,12,r*.19)
    if slotted:
        box(x,z,r*1.43,r*.23,r*.094,'ink',y+r*.451,b=.012,cut=r*.037,angle=32)
    else:cy(x,z,y+r*.33,y+r*.45,.46*r,'ink',6,.012,sm=False)

def sling(x,y,z,r=1.):
    with moved(x,y,z,s=r):
        cy(0,0,-.46,.21,.58,'metal',14)
        cy(0,0,.21,.39,.46,'steel',14)
        sweep([(0,.29,.04),(.86,.32,-.14),(1.13,.31,-.44),(1.07,.39,-1.41),
               (.88,.44,-1.68),(-.86,.44,-1.68),(-1.12,.39,-1.45),(-1.13,.31,-.47),
               (-.84,.32,-.19),(-.06,.29,.04)],.137,'oxidised',7)
        box(0,-.31,1.16,.54,.59,'metal',.29,.095,.17)

def knurl(x,y,z,w,h,count,angle=0,tone='plate',step=.68):
    with moved(x,y,z,ry=angle):
        for j in range(count):
            for i in range(2):
                a=(j+.5)/count
                xx=(a-.5)*w
                for k in range(round(h/step)):
                    zz=(k+.5)*step-h*.5
                    box(xx+.25*i*w/count,zz+i*step*.45,w*.23/count,step*.36,.12,
                        tone,b=.017,angle=21,cut=.029)

def flare(p,style,axis=None):
    """Four different bursts share the same cue discipline, independently of the pose."""
    rays,reach,fan,seed={'oak':(5,22.71,5.43,230),'graphite':(6,18.84,4.21,914),
                         'moor':(7,36.41,8.07,311),'sunset':(5,26.33,5.54,618)}[style]
    tip=p.tip if axis is None else axis
    def flash(b):
        return b.hit if b.mode in ('show','shoot') else 0.
    def sparks(b):
        if b.mode not in ('show','shoot'):return 0.
        if b.display:return pulse(b.t,-2.73,-.05,2.08,10.34)
        return b.glow*pulse(b.t,-.99,0,1.81,6.11)
    p.flash('内焰',lambda b:motion(rx=61*b.phase,scale=flash(b)),tip)
    with moved(*tip):
        sweep([(-.23,0,0),(1.7,0,.09),(3.61,0,0),(.47*reach,0,.03),(.83*reach,0,.41)],
              [.43,1.26,1.81,1.26,.04],'glow_c',10,('glow_c','glow_b','glow_c'))
        rng=Random(seed)
        for j in range(rays):
            with moved(rx=j*360/rays+7.31):
                r=fan*rng.uniform(.71,1.38)
                w=reach*rng.uniform(.66,1.19)
                q=[(0,0,.52),(1.6,.01,.86),(4.23,-.11,1.07),(.46*w,-.31,r*.52),
                   (.61*w,.44,r*.76),(w,.11,r)]
                sweep(q,[.16,.51,.79,.91,.54,.024],'glow_a',7,
                      ('glow_a','glow_b','glow_c','glow_b','glow_a','coal','glow_b'))
                streak([(2.16,0,.63),(3.66,.03,1.93),(.34*w,.26,.81*r),(.63*w,.38,r*1.57)],.26,'glow_b',5)
    for layer in range(2):
        p.flash('余星 '+str(layer+1),lambda b,i=layer:motion(
            (max(0,b.t)*(1.37+i*.59),0,-.024*max(0,b.t)**2),rx=b.t*(.7-1.4*i),
            scale=sparks(b)),tip)
        with moved(*tip):
            rng=Random(seed+layer+1)
            for j in range(13):
                with moved(rx=360*(j+rng.uniform(-.33,.33))/13+layer*18.1):
                    x=reach*rng.uniform(.16,1.04)
                    h=fan*rng.uniform(.77,1.63)
                    for k in range(1+j%2):
                        d=x+k*(2.63+.93*rng.random())
                        a=h+k*.86
                        length=rng.uniform(1.46,4.21) if not layer else rng.uniform(.33,1.49)
                        tone='glow_b' if j%3==1 else 'glow_a'
                        streak([(d,0,a),(d+.41*length,0,a+.19*length),(d+length,0,a+.31*length)],
                               .079+.057*rng.random(),tone,5)
    if style=='moor':
        p.flash('散焰',lambda b:motion((max(0,b.t)*.16,0,0),rx=b.phase*48,scale=sparks(b)),tip)
        with moved(*tip):
            for i in range(7):
                with moved(rx=i*360/7):
                    streak(smooth([(2.,0,1.16),(6.,.53,3.86),(8.,1.43,6.18),(11.,1.52,7.49),
                                   (19.,2.,8.41+i*.38)]),.34,'glow_a',6)

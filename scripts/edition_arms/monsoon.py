"""C002. Curved silver relief, kingwood grip and a freely swinging woven cord."""
from .loom import *
from .fieldwork import materials,stud
from .handart import medallion

TITLE='季风 · 木纹银月'

def silhouette(stations,ridge,face,bevel,edge,accent):
    """Closed art blade with cambered panels and a continuous sculpted fuller."""
    verts=[]
    rows=((0.,1.),(-.67,.978),(-1.,.921),(-1.,.839),(-.87,.784),(-.88,.694),
          (-1.,.627),(-.82,.284),(-.16,.037),(0.,0.),(.16,.037),(.82,.284),
          (1.,.627),(.88,.694),(.87,.784),(1.,.839),(1.,.921),(.67,.978))
    n=len(rows)
    bands=[ridge,bevel,face,accent,ridge,bevel,face,bevel,edge]
    for x,top,bottom,w in stations:
        for y,q in rows:verts.append((x,y*w,bottom+(top-bottom)*q))
    fs=[tuple(reversed(range(n))),tuple(range(len(verts)-n,len(verts)))]
    tones=[ridge,edge]
    for j in range(len(stations)-1):
        for k,m in enumerate(bands+bands[::-1]):
            a=n*j+k
            b=n*j+(k+1)%n
            fs.append((a,b,b+n,a+n))
            tones.append(m)
    g.send(verts,fs,tones,[False]*2+[True]*(len(fs)-2))

def draw(p):
    materials(p)
    p.keep()
    p.colors(walnut=('7b4730',.135,.424),cache=('2e3b39',.63,.307),
             brass=('c79857',.769,.279),edge=('f3f0df',.89,.202),
             satin=('c0c4c2',.83,.258),fold=('838d96',.813,.299),
             patina=('53686b',.596,.401),cord=('207168',.12,.579),
             light=('54ddbc',.129,.231),glow_a=('4ccab1',.03,.23),
             glow_b=('fff289',.02,.237),glow_c=('dcfff9',.02,.189))
    p.patterns.update(walnut='walnut',cord='weave',fold='folded',satin='blue',
                      patina='folded',cache='blue',brass='blue')
    p.layer('木柄与绞丝')
    g.lathe(ZERO,X,[(-16.39,2.51),(-15.43,2.739),(-14.68,2.551),(-13.409,2.317),
                    (-12.046,2.117),(-10.617,2.031),(-8.467,2.169),(-7.637,2.431),
                    (-6.81,2.187),(-5.726,2.176),(-3.109,2.281),(-1.671,2.539),
                    (-.81,2.316)],'walnut',24,True,scale=(.919,1.03))
    for x,r in ((-15.881,2.71),(-14.124,2.317),(-8.26,2.243),(-7.72,2.493),
                (-7.173,2.313),(-3.293,2.317),(-2.119,2.512)):
        ring((x,0,0),X,r,.167 if x!=-7.72 else .296,'brass',28,7,scale=(.921,1.03))
    for j in range(11):
        z=-13.881+j*.489
        d=2.049+.24*((j-5)/5)**2
        ring((z,0,0),X,d,.098,'cache',28,6,scale=(.919,1.027))
    p.layer('卷尾与弧形手挡')
    cx(-17.393,-15.793,0,2.838,'cache',n=22,be=.361)
    cx(-17.593,-17.249,0,2.419,'brass',n=22,be=.099)
    cx(-17.754,-17.431,0,1.711,'steel',n=22,be=.107)
    slab([(-2.173,1.637),(-1.76,2.979),(-.239,3.511),(1.71,3.243),
          (2.433,2.631),(.911,1.681),(.838,-1.297),(2.44,-3.738),
          (1.859,-4.429),(.348,-4.097),(-1.973,-2.158)],4.036,'cache',b=.354,rim='brass')
    for s in BOTH:
        with moved(sy=s):
            medallion(-.381,2.117,.063,'brass','cache',1.257,23)
            for j in range(4):
                gem(-16.804,2.707,-.943+j*.627,.193,'brass',5)
            stud(.74,2.107,-2.564,.237,'brass',True)
            stud(.42,2.097,2.361,.241,'brass',True)
    p.layer('内弧叠纹')
    stations=[(-.36,1.979,-1.637,.814),(2.447,2.04,-1.773,.843),
              (4.143,2.129,-1.713,.874),(5.771,2.243,-1.516,.913),
              (8.083,2.397,-1.638,.957),(12.741,2.569,-2.489,.984),
              (15.613,2.496,-3.291,1.011),(17.193,2.316,-3.953,1.057),
              (20.447,1.511,-5.516,1.061),(24.631,.372,-7.418,1.019),
              (27.391,-.534,-8.354,.991),(29.713,-1.168,-8.743,.913),
              (32.171,-2.031,-8.674,.831),(34.413,-2.807,-8.169,.706),
              (36.301,-3.519,-7.454,.529),(37.774,-4.228,-6.663,.327),
              (39.43,-5.297,-5.491,.068)]
    silhouette(stations,'patina','fold','satin','edge','brass')
    for s in BOTH:
        with moved(sy=s):
            slab([(1.138,1.834),(3.601,1.803),(5.123,.19),(3.414,-1.557),
                  (1.481,-1.584)],.27,'cache',.856,.083,'brass')
            medallion(2.918,1.057,.149,'brass','cache',.89,-28)
            for j in range(4):
                xx=8.356+j*1.427
                zz=.127-j*.163
                leaf([(xx,.883,zz,.013,.024),(xx+.597,1.011,zz+.391,.137,.067),
                      (xx+1.109,.976,zz+.193,.027,.019)],'brass','edge')
    p.layer('玉翠尾绳',(-16.873,0,-2.169),lambda b:motion(
            ry=21.7*b.charge-53.4*attack(b)+17*b.glow,rx=17.3*attack(b)))
    ring((-17.079,0,-3.137),Y,1.086,.227,'brass',23,7)
    curve([(-16.791,0,-3.979),(-17.381,.13,-4.951),(-19.814,.39,-5.317),
           (-20.643,-.129,-6.986),(-19.619,-.247,-8.41)],.269,'cord',9)
    with moved(-19.603,-.239,-8.194,ry=-28):
        cz(0,-1.529,.431,.627,'brass',n=12,be=.123)
        cz(0,-1.169,-.031,.743,'cord',n=12,be=.127)
        for j in range(12):
            a=tau*j/12
            sweep([(cos(a)*.247,sin(a)*.247,-1.311),(cos(a)*.336,sin(a)*.347,-2.16),
                   (.59*cos(a)-.27,.54*sin(a),-3.51),(.91*cos(a)-.263,.819*sin(a),-4.13+.367*cos(3*a))],
                  [.127,.164,.147,.083],'cord' if j%3 else 'brass',7)
    if p.fx:cast(p)

def attack(b):
    if b.display:return b.glow
    if b.mode=='slash':return pulse(b.phase,.239,.423,.592,.814)
    if b.mode=='power':return pulse(b.phase,.251,.442,.637,.843)
    return 0.

def cast(p):
    # A silver crescent tracks the edge, broadening only at the heavy stroke.
    for i in range(2):
        def swipe(b,i=i):
            amount=attack(b)
            power=1. if b.display or b.mode=='power' else .619
            return motion(ry=(-8.+3*i)*(b.phase-.38),scale=amount*power**i)
        p.flash('月痕 '+str(i+1),swipe,(27,0,-6.49))
        rows=[]
        for j in range(18):
            t=j/17
            x=38.397-22.149*t-i*2.641
            y=.13+.991*sin(t*pi)+i*.91
            z=-6.891-4.21*sin(t*pi)+2.21*t-i*1.899
            w=.034+(.841-.431*i)*sin(t*pi)**1.47
            rows.append((x,y,z,w,.083))
        leaf(rows,'glow_a' if i==0 else 'glow_b','glow_c')
        streak([(x,y+.13,z-.794) for x,y,z,_,_ in rows],.097,'glow_a',5)
    p.flash('溅玉',lambda b:motion(ry=-16*(b.phase-.32),scale=attack(b)),(31.,0.,-9.))
    rng=Random(62)
    for i in range(22):
        with moved(31.,0,-9.,rx=rng.uniform(-27,27),ry=rng.uniform(1,171)):
            t=rng.uniform(2.971,9.17)
            shard((t*.64,0,-.491),(t,0,0),.181,'glow_b','glow_c','glow_a')
            gem(t+.54,0,.21,.161,'glow_c',4,.67)

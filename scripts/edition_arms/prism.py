"""C025. An eight-flute light sculpture with an articulated porcelain guard."""
from .loom import *
from .fieldwork import materials,stud

TITLE='棱镜 · 八重虹'
SPECTRUM=('fa375e','f57a27','f4bf31','84e748','22d7cb','4a9bef','7141f0','d23fc8')
BAND=['glow_arc_%d'%j for j in range(8)]

def action(b):
    if b.display:return b.glow
    if b.mode=='slash':return pulse(b.phase,.171,.398,.613,.873)
    if b.mode=='power':return pulse(b.phase,.169,.381,.69,.891)
    return 0.

def shine(b):
    if b.display:return b.hit
    return pulse(b.phase,.273,.481,.557,.771) if b.mode=='power' else 0.

def spin(b):
    if b.display:return 720*ramp(b.phase,.091,.861)
    if b.mode=='slash':return 360*ramp(b.phase,.133,.813)
    if b.mode=='power':return 720*ramp(b.phase,.061,.883)
    return 0.

def length(b):
    # The resting display is fully lit. The hilt briefly banks its energy
    # on draw, before the light flutes blossom into a fan.
    x=1.
    if b.mode=='draw':x=.061+.939*ramp(b.phase,.176,.734)
    elif b.mode=='rest':x=1.-.939*ramp(b.phase,.229,.874)
    elif b.mode in ('slash','power'):x=1.-.173*pulse(b.phase,.039,.193,.24,.437)
    elif b.display:x=1.-.589*pulse(b.phase,.03,.134,.157,.319)
    return x

def draw(p):
    materials(p)
    p.keep()
    p.colors(pearl=('e1e4df',.519,.261),midnight=('202940',.649,.327),
             gold=('ca9a56',.741,.217),edge=('e1deca',.77,.21),
             weave=('213451',.119,.551),silk=('524c6c',.551,.31),
             ocean=('447fb6',.619,.263),light=('59daf9',.107,.246),
             line=('fceeb4',.131,.21),glow_a=('665fff',.03,.24),
             glow_b=('79f2ff',.03,.2),glow_c=('fffde8',.021,.181))
    p.colors(**{BAND[j]:(color,.023,.224) for j,color in enumerate(SPECTRUM)})
    p.patterns.update(pearl='blue',gold='blue',midnight='blue',silk='folded',weave='weave')
    p.layer('白瓷光柄')
    g.lathe(ZERO,X,[(-19.313,2.317),(-18.227,2.871),(-16.247,2.693),
                     (-14.261,2.027),(-6.179,2.011),(-3.777,2.513),(-2.617,2.477),
                     (.417,3.397),(3.177,2.944)],'midnight',16,True)
    cx(-15.913,-4.031,0,2.219,'weave',n=22,be=.219)
    for i in range(10):
        with moved(-15.527+i*1.219,0,0,ry=(-1)**i*6):
            ring(ZERO,X,2.237,.164,'silk' if i%3 else 'gold',22,7)
    for x,r in ((-18.614,2.893),(-16.713,2.917),(-4.119,2.649),(-1.04,3.357)):
        cx(x-.413,x+.461,0,r,'pearl',n=12,be=.149,sm=False)
        ring((x,0,0),X,r,.126,'gold',12,6)
    cx(-19.877,-18.717,0,2.017,'gold',n=12,be=.177)
    cx(-20.071,-19.637,0,1.364,'ocean',n=12,be=.146)
    for k in BOTH:
        with moved(sy=k):
            box(-9.614,0,10.017,1.239,.467,'midnight',2.34,.153,.463)
            for j in range(8):
                box(-13.371+1.047*j,.011,.691,.644,.224,BAND[j],2.619,.067,.094,17)
            stud(-3.517,2.499,0,.446,'gold',True)
    p.layer('八分转盘',ZERO,lambda b:motion(rx=-spin(b)))
    cx(-1.214,4.74,0,3.351,'midnight',n=18,be=.357)
    for x,r,c in ((.269,3.741,'gold'),(1.147,3.954,'pearl'),
                  (3.197,3.631,'gold'),(4.115,3.419,'light')):
        ring((x,0,0),X,r,.361,c,32,7)
    for j in range(8):
        with moved(rx=j*45.):
            box(2.177,3.836,1.617,.59,1.316,'ocean',b=.137,cut=.179)
            gem(2.133,4.023,.013,.636,BAND[j],6,.473)
    for i in range(4):
        r=i*90
        q=g.transform(rx=r).to_3x3()
        def iris(b,q=q):
            amount=.61*action(b)+.39*shine(b)
            rot=q@g.transform(ry=-17.19*amount).to_3x3()@q.inverted()
            return Matrix.Translation(q@V((1.176*amount,0,.47*amount)))@rot.to_4x4(),1.
        p.layer('分光叶 '+str(i+1),tuple(q@V((2.363,0,3.391))),iris)
        with moved(rx=r):
            leaf([(1.137,0,3.691,.171,.413),(3.181,0,3.991,1.067,1.417),
                  (6.617,0,3.569,.937,1.309),(10.443,0,2.677,.109,.267)],'pearl','gold','midnight')
            for s in BOTH:
                with moved(sy=s):
                    streak([(2.511,1.071,4.214),(5.34,1.509,3.861),
                            (9.251,.79,2.943)],.167,BAND[i*2],6)
    p.layer('聚光内芯')
    cx(4.297,7.779,0,2.033,'ocean',n=14,be=.417)
    ring((7.149,0,0),X,2.063,.179,'pearl',24,7)
    p.layer('光脊',(7.3,0,0),lambda b:motion(scale=(length(b),1.,1.)))
    g.lathe((7.3,0,0),X,[(0,1.083),(7.316,1.331),(48.031,1.044),(61.613,.627),(66.42,.033)],
            'line',12,True)
    for j in range(8):
        def bank(b,j=j):
            return motion(rx=spin(b),scale=(length(b),1.+.314*action(b),1.+.314*action(b)))
        p.layer('棱彩 '+str(j+1),(7.3,0,0),bank)
        pts=[];width=[]
        for i in range(39):
            t=i/38
            a=tau*(j/8+.639*t+.016*sin(3*tau*t))
            r=(1.591+.391*sin(pi*t))*(1.-.991*ramp(t,.793,1))
            pts.append((7.391+t*65.991,r*cos(a),r*sin(a)))
            width.append(.053+.496*(1.-ramp(t,.796,1.)))
        sweep(pts,width,BAND[j],7,ratio=1.067)
    if p.fx:fan(p)

def fan(p):
    for i in range(8):
        def drift(b,i=i):
            phase=tau*(b.phase-.341)+.17*i
            return motion((0,.417*sin(phase),-.879*i*shine(b)),ry=3.7*cos(phase),
                          scale=action(b)**.661)
        p.flash('折射 '+str(i+1),drift,(59.,0,0))
        pts=[];width=[]
        for k in range(19):
            t=k/18
            x=76.41-43.63*t-11.21*t*t
            y=2.07*sin(t*pi)+.134*i
            z=6.496-8.311*t-(9.947+1.417*i)*sin(t*pi)
            pts.append((x,y,z))
            width.append(.031+.231*sin(t*pi)**.769)
        sweep(pts,width,BAND[i],6,ratio=1.049)
        gem(pts[-1][0],pts[-1][1],pts[-1][2]-.43,.431,BAND[i],5)
    p.flash('一闪',lambda b:motion(rx=b.phase*263,scale=shine(b)),(68.,0.,0.))
    for j in range(16):
        with moved(68.,0,0,rx=27*sin(j*4.17),ry=j*22.5):
            t=6.31+1.987*sin(3.16*j)+11.411*(j%4==0)
            shard((.321,0,.19),(t,0,.091),.617,'glow_b','glow_c',BAND[j%8])
            gem(t+1.737,0,.073,.53,BAND[j%8],4,.47)

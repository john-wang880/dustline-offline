"""D010. Sculpted autumn lantern, curling vine, stamped pendant and orbiting petals."""
from .loom import *
from .fieldwork import materials
from .orbit import energy

TITLE='金秋 · 星灯'
BANDS=10
N=BANDS*14
M=32

def shell(a,b,pad=0.):
    # Dimpled crown and base, with a small asymmetry in each of the ribs.
    h=sin(b)
    groove=(.5+.5*cos(BANDS*a+.19*sin(3*b)))**2.4
    r=7.64*cos(b)*(1-.128*groove+.018*cos(3*a+h)+.013*sin(a-1.7*h))+pad
    return (r*sin(a),-r*cos(a),-.384+6.34*h-1.01*h**13+.11*sin(a*2)*cos(b))

def pumpkin():
    vertices=[shell(0,-pi*.5)]
    faces=[]
    tones=[]
    for j in range(1,M):
        b=-pi*.5+pi*j/M
        for i in range(N):vertices.append(shell(tau*i/N,b))
    vertices.append(shell(0,pi*.5))
    for i in range(N):
        a=1+i
        b=1+(i+1)%N
        faces.append((0,b,a))
        tones.append('russet')
        for j in range(M-2):
            faces.append((a,b,b+N,a+N))
            u=i%14
            tones.append('russet' if u in (0,13) else 'amber' if u in (1,2,11,12) else
                         'honey' if ((i//14+1)%3==0) else 'citrus')
            a+=N;b+=N
        faces.append((a,b,len(vertices)-1))
        tones.append('russet')
    g.send(vertices,faces,tones,True)

def face():
    for s in BOTH:
        with moved(rz=s*19.2):
            if s<0:
                # Five-pointed star, nested in a gold bevel.
                for i,(tone,r,y) in enumerate([('russet',1.571,-7.074),
                                                ('chestnut',1.416,-7.289),('line',1.057,-7.496)]):
                    points=[]
                    for j in range(10):
                        a=1.69+j*tau/10
                        k=r if j%2==0 else .494*r
                        points.append((k*cos(a),1.497+k*sin(a)))
                    slab(points,.446-.109*i,tone,y,.079-i*.017,'amber' if i==0 else None)
            else:
                for i,(tone,y,scale) in enumerate([('russet',-7.093,1.),('chestnut',-7.253,.91),
                                                   ('line',-7.457,.74)]):
                    with moved(0,y,1.351,ry=-26,s=scale):
                        dial(0,0,0,.626,1.522,-12,203,.44,tone,26)
                gem(.183,-7.696,1.58,.193,'glow_c',6)
        with moved(rz=s*45.7):
            orb(0,-7.109,-.941,1.014,.22,.626,'peach',18,9)
            for j in range(3):
                box(-.43+.419*j,-.947,.119,.603,.169,'rose',-7.284,.026,.053,19.)
    # The mouth follows the sculpted ribs. Each level is a closed ribbon.
    for layer,(tone,offset,depth,span,width) in enumerate([
            ('russet',.083,.31,38.,1.),('chestnut',.173,.22,36.,.86),('line',.274,.19,31.,.589)]):
        verts=[]
        faces=[(0,3,2,1)]
        for i in range(37):
            t=(i-18)/18
            a=radians(span*t)
            mid=-.431+.367*t*t
            h=.024+.167*(1-t*t)*width
            for pad,b in ((offset,mid-h),(offset,mid+h),(offset-depth,mid+h),(offset-depth,mid-h)):
                verts.append(shell(a,b,pad))
            if i:
                for j in range(4):
                    k=(i-1)*4+j
                    l=(i-1)*4+(j+1)%4
                    faces.append((k,l,l+4,k+4))
        faces.append((144,145,146,147))
        g.send(verts,[tuple(reversed(f)) for f in faces],tone,True)
    with moved(rz=-2.6):
        slab([(-.47,-.961),(.56,-.96),(.04,-.237)],.717,'chestnut',-6.792,.119)
        slab([(-.29,-.893),(.347,-.892),(.029,-.479)],.113,'line',-7.144,.039)
    rng=Random(8372)
    for i in range(28):
        x,y,z=shell(rng.uniform(-.49,.536),rng.uniform(.557,.844),.046)
        r=rng.uniform(.032,.138)
        orb(x,y,z,r,r*.56,r,'glaze' if i%4 else 'honey',9,5)

def crown(p):
    p.layer('绞纹藤蒂')
    stem=smooth([(0,0,4.249),(-.347,.13,5.221),(-.78,.37,6.311),(-.59,.26,7.664),
                 (.027,-.17,8.664),(1.271,-.513,9.213),(2.316,-.339,9.174)],4)
    radii=[.791+1.173*max(0,1-i/9.)**2+.16*(i/24)**7 for i in range(25)]
    sweep(stem,radii,'forest',14,('forest','olive','pear','forest','olive','pear','forest'))
    orb(2.317,-.348,9.17,.219,.79,.791,'pear',12,8)
    for j in range(7):
        with moved(rz=j*360/7):
            leaf([(.41,0,5.976,.19,.1),(1.241,0,5.496,.67,.411),
                  (2.144,.107,5.439,.513,.289),(3.158,.291,5.071,.064,.11)],
                 'olive','pear','forest')
    for s in BOTH:
        p.layer('摇叶 '+str(s),(0,0,6.0),lambda b,s=s:motion(ry=s*8.37*energy(b)))
        with moved(sx=s,ry=8*s):
            curve([(.12,.19,6.63),(1.66,.43,6.321),(2.59,.17,5.977),
                   (3.781,-.34,6.283),(4.23,-.574,6.892)],.167,'forest',7)
            with moved(2.037,.023,5.984,rx=-29):
                leaf([(0,0,0,.091,.103),(1.219,.31,.447,.981,.397),
                      (2.097,.63,.613,1.249,.41),(3.317,.49,.317,.819,.271),
                      (4.577,.273,.096,.06,.053)],'olive','pear','forest')
                curve([(.03,-.04,.02),(1.21,-.136,.444),(2.013,.183,.56),
                       (3.317,.19,.313),(4.31,.24,.11)],.067,'pear')
            tentacle=[]
            for j in range(31):
                a=-pi*.441+tau*1.513*j/30
                r=(1.041-.846*j/30)
                tentacle.append((3.427+r*cos(a),.31+.959*sin(a),6.94+r*sin(a)))
            sweep(tentacle,[.131-.079*j/30 for j in range(31)],'pear',7)
    p.layer('挂环与铜叶',(-1.31,-.091,6.69),lambda b:motion(ry=17*b.charge),'Pin')
    ring((-1.824,-1.071,7.726),Y,1.49,.137,'copper',32,8)
    gem(-2.726,-1.329,6.531,.547,'copper',6,.46)
    gem(-2.726,-1.597,6.531,.343,'line',6,.29)

def draw(p):
    materials(p)
    p.keep()
    p.colors(citrus=('f27b19',.047,.378),honey=('ef8725',.079,.36),amber=('ce5622',.061,.397),
             russet=('9b3417',.161,.41),chestnut=('451c19',.031,.31),glaze=('ffa83a',.081,.29),
             rose=('ab3229',.057,.443),peach=('f66447',.096,.399),line=('ffdc68',.019,.246),
             forest=('3f542e',.095,.583),olive=('728631',.087,.487),pear=('b2ba4f',.064,.397),
             copper=('bb7534',.739,.32),glow_a=('ff6347',.038,.21),glow_b=('ffc545',.037,.193),
             glow_c=('fff6dc',.036,.19))
    p.patterns.update(citrus='squash',amber='squash',honey='squash',russet='squash',
                      forest='rubber',pear='rubber',olive='rubber',copper='blue')
    p.layer('十瓣灯身')
    pumpkin()
    p.layer('星眼与笑弧')
    with moved(rz=36):face()
    crown(p)
    if p.fx:autumn(p)

def autumn(p):
    for i in range(2):
        s=(-1)**i
        def fly(b,s=s):
            angle=b.phase-.34 if b.display else b.phase-.75
            return motion(ry=s*angle*287,scale=energy(b)**.41)
        p.flash('秋叶 '+str(i+1),fly,ZERO)
        for j in range(7):
            with moved(ry=i*27+j*360/7):
                with moved(9.39+i*1.21,3*cos(j+i),0,rx=19*sin(j*7.1),ry=18):
                    leaf([(0,0,-.714,.057,.029),(.12,.16,-.219,.436,.149),
                          (.09,.164,.123,.417,.131),(-.171,.07,.847,.047,.023)],
                         'glow_a' if j%3 else 'glaze','glow_b')
                    streak([(-.03,.09,-.271),(.03,.01,.219),(-.11,.13,.743)],.059,'glow_b',5)
                for k in range(4):
                    a=radians(k*4+11)
                    gem((9.217+i)*cos(a),-1.913,(9.317+i)*sin(a),.147-k*.021,
                        'glow_b' if k%2 else 'glow_c',6,.63)
                with moved(ry=16.019):
                    gem(10.616+i*.72,1.937,.06,.617,'glow_b',4,.196)
                    gem(10.616+i*.72,1.778,.06,.337,'glow_c',4,.171)
    p.flash('萤火',lambda b:motion(ry=49*b.phase,scale=energy(b)**.59),ZERO)
    rng=Random(208)
    for j in range(39):
        a=tau*j/39
        r=rng.uniform(7.79,12.19)
        s=rng.uniform(.057,.217)
        orb(r*cos(a),rng.uniform(-2.4,1.9),r*sin(a),s,s,s,'glow_a' if j%3 else 'glow_b',8,4)

"""C021. A short weighted chain, solved in world space and baked as rigid links."""
from .loom import *
from .fieldwork import materials
from .handart import medallion

TITLE='落星 · 琥珀钟'
START=V((-5.71,0,0))
LINKS=8
PITCH=3.393
BOB=8.473

def axis_angle(a):
    return V((cos(a),0,-sin(a)))

def home():
    return [axis_angle(radians(14.7-3.31*j)) for j in range(LINKS+1)]

def nodes(dirs):
    out=[START]
    for i,d in enumerate(dirs):
        out.append(out[-1]+d*(PITCH if i<LINKS else BOB))
    return out

def idx(b):
    return b.mode,round(b.phase*1000000)

def limited(ray,axis,minimum):
    v=ray.normalized()
    a=v.dot(axis)
    if a>=minimum:return v
    t=v-axis*a
    if t.length<.00001:t=axis.orthogonal()
    return axis*minimum+t.normalized()*sqrt(1.-minimum*minimum)

def swing(book,samples):
    """Verlet steps with prescribed anchor, joint limits, load and damping."""
    m=book.main
    count=LINKS+1
    lengths=[PITCH]*LINKS+[BOB]
    weights=[0.]+[1.]*LINKS+[.19]
    gravity=V((0.,0.,-981.))
    sub=6
    dt=1./(24*sub)
    data={}
    eye=m.matrix@START
    for take in book.takes:
        previous=None
        for i in range(take.ticks+1):
            matrix=samples[take.start-1+i].get(m,'Weapon')
            anchor=matrix@eye
            q=matrix.to_quaternion()
            if previous is None:
                previous=anchor
                prior=q
                neutral=limited(gravity,q@V(X),.137)
                pts=[anchor]
                for h in lengths:pts.append(pts[-1]+h*neutral)
                old=[p.copy() for p in pts]
            for k in range(sub):
                t=(k+1)/sub
                axis=prior.slerp(q,t)@V(X)
                current=previous.lerp(anchor,t)
                free=[current]
                for j in range(1,count+1):
                    velocity=(pts[j]-old[j])*.954
                    free.append(pts[j]+velocity+gravity*dt**2)
                old=pts
                pts=free
                for _ in range(14):
                    for j in range(1,count+1):
                        ray=pts[j]-pts[j-1]
                        correction=ray.normalized()*(ray.length-lengths[j-1])/(weights[j-1]+weights[j])
                        pts[j-1]+=correction*weights[j-1]
                        pts[j]-=correction*weights[j]
                # One exact forward pass keeps the enamel loops linked. The
                # collar stops the pendulum from folding into the hand grip.
                last=axis
                for j,h in enumerate(lengths,1):
                    ray=limited(pts[j]-pts[j-1],axis,.076 if j==1 else -.123)
                    ray=limited(ray,last,.561 if j>1 else .076)
                    pts[j]=pts[j-1]+ray*h
                    last=ray
            previous=anchor
            prior=q
            inverse=q.inverted()
            # Reconcile independent actions on the same gravity pose. This
            # keeps both the Preview seams and interrupted replay free of pops.
            settled=inverse@limited(gravity,q@V(X),.137)
            u=i/take.ticks
            amount=pulse(u,0.,.171,.613,1.)
            if take.key=='aim':amount*=.067
            directions=[]
            for a,b in zip(pts,pts[1:]):
                ray=inverse@(b-a).normalized()
                directions.append(settled.slerp(ray,amount).normalized())
            data[take.key,round(u*1000000)]=directions
    return data

class Chain:
    def __init__(self):
        self.neutral=home()
        self.rest=nodes(self.neutral)
        self.frames={}
    def attach(self,book,samples):
        self.frames=swing(book,samples)
    def layout(self,b):
        if not b.display:return self.frames[idx(b)]
        # The product display hangs from a hidden second support. Return to
        # identical rest transforms for a seamless two-second loop.
        result=[]
        for j,start in enumerate(self.neutral):
            u=b.phase-.023*j
            energy=.71*pulse(u,.031,.173,.197,.371)-.71*pulse(u,.22,.346,.387,.603)
            energy+=.389*pulse(u,.491,.613,.687,.83)
            a=energy*pulse(b.phase,0,.13,.794,1)
            result.append(g.transform(ry=a*44,rz=9*a).to_3x3()@start)
        return result
    def delta(self,b,index,tail=False):
        dirs=self.layout(b)
        path=nodes(dirs)
        moved=(path[-1]-self.rest[-1]) if tail else (
            path[index]+path[index+1]-self.rest[index]-self.rest[index+1])*.5
        q=self.neutral[index].rotation_difference(dirs[index])
        return Matrix.Translation(moved)@q.to_matrix().to_4x4()
    def motion(self,index,tail=False):
        return lambda b:(self.delta(b,index,tail),1.)

def draw(p):
    materials(p)
    p.keep()
    p.colors(lacquer=('16404a',.674,.301),cyan=('508688',.609,.294),
             oxide=('5e503c',.657,.397),brass=('b18b50',.789,.31),
             edge=('dcc28e',.843,.248),iron=('242d36',.763,.309),
             belt=('563d31',.189,.527),light=('f5a441',.146,.197),
             line=('ffdb72',.137,.189),glow_a=('ee5826',.04,.31),
             glow_b=('ffbc36',.03,.217),glow_c=('fff1b7',.017,.173))
    p.patterns.update(brass='blue',lacquer='folded',belt='weave',iron='blue',cyan='blue')
    p.layer('皮革编杆')
    cx(-40.963,-6.373,0,1.839,'iron',n=18,be=.377)
    cx(-38.731,-21.336,0,2.061,'belt',n=24,be=.411)
    for j in range(12):
        with moved(-38.117+j*1.397,0,0,ry=(-1)**j*7):
            ring(ZERO,X,2.117,.189,'brass' if j%4==0 else 'rubber',24,8)
    for x,r in ((-40.061,2.531),(-21.347,2.419),(-14.47,2.237),(-7.313,2.763)):
        cx(x-1.037,x+1.076,0,r,'lacquer',n=12,be=.317,sm=False)
        ring((x,0,0),X,r,.216,'brass',12,8)
        for i in range(6):
            with moved(x,0,0,rx=i*60+15):
                gem(0,r+.194,0,.519,'edge',6,.427)
    for i in range(6):
        with moved(rx=i*60):
            leaf([(-21.171,1.913,0,.071,.173),(-17.747,2.277,0,.791,.41),
                  (-14.031,2.143,0,.317,.247),(-11.737,2.131,0,.679,.461),
                  (-7.447,2.061,0,.071,.067)],'cyan','edge','lacquer')
    ring((-5.92,0,0),Z,1.734,.536,'brass',22,9)
    chain=Chain()
    p.attach_tracks=chain.attach
    for i in range(LINKS):
        c=(chain.rest[i]+chain.rest[i+1])*.5
        q=chain.neutral[i]
        p.layer('活节 %02d'%(i+1),tuple(c),chain.motion(i))
        with moved(*c,ry=atan2(-q.z,q.x)*180/pi,rx=i%2*90):
            ring(ZERO,Y,1.36,.419,'steel' if i%2 else 'iron',24,9,scale=(1.549,1.))
            for k in BOTH:
                cx(-.541,.541,k*1.361,.481,'brass',n=10,be=.127)
    pos=chain.rest[-1]
    p.layer('星钟',tuple(pos),chain.motion(LINKS,True))
    with moved(*pos,ry=atan2(-chain.neutral[-1].z,chain.neutral[-1].x)*180/pi):
        ring((-BOB,0,0),Y,1.714,.517,'brass',22,9)
        cx(-8.104,-4.937,0,2.614,'iron',n=14,be=.573)
        orb(0,0,0,7.364,7.281,7.371,'lacquer',32,20)
        for i in range(7):
            with moved(ry=i*360/7+4):
                ring((0,0,0),X,7.211,.14,'brass',32,7)
                cx(6.373,7.611,0,2.283,'iron',n=9,be=.289,sm=False)
                cx(7.147,8.229,0,1.883,'edge',n=9,be=.217,sm=False)
                g.lathe((7.331,0,0),X,[(0.,1.181),(.847,1.597),(2.418,.937),(4.996,.179)],
                        'brass',7,False,bands=['edge','brass','cyan'])
        for s in BOTH:
            with moved(sy=s):
                cy(0,0,5.271,6.637,4.93,'iron',n=24,be=.347)
                ring((0,6.647,0),Y,4.879,.279,'brass',28,7)
                ring((0,7.317,0),Y,3.627,.193,'line',24,8)
                for i in range(12):
                    tick(0,6.997,0,4.297,.634,.267,i*30,'edge',.437)
                gem(0,7.663,0,3.116,'brass',7,.331)
                gem(0,8.611,0,2.343,'light',7,.491)
                for i in range(7):
                    with moved(ry=i*360/7+23):
                        shard((3.14,4.83,0),(8.724,7.541,0),1.217,'brass','edge','cyan')
    if p.fx:corona(p,chain,pos)

def corona(p,chain,center):
    def active(b):
        if b.display:return b.glow
        if b.mode in ('slash','power'):return pulse(b.phase,.229,.391,.603,.834)
        return 0.
    for j in range(2):
        def spin(b,j=j):
            turn=chain.delta(b,LINKS,True)@g.transform(ry=b.phase*219*(-1)**j,rx=32*(-1)**j)
            return turn,active(b)**.329
        p.flash('灼环 '+str(j+1),spin,tuple(center))
        with moved(*center):
            for i in range(5):
                with moved(ry=72*i):
                    dial(0,0,0,12.173,12.474,4,41,.226,'glow_a' if j else 'glow_b',13)
                    gem(12.271,0,0,.414,'glow_c',6,.497)
    def sparks(b):
        double=b.display or b.mode=='power'
        return chain.delta(b,LINKS,True),active(b)*(.99 if double else .697)
    p.flash('碰撞火屑',sparks,tuple(center))
    rng=Random(32)
    for i in range(26):
        with moved(*center,ry=i*360/26,rx=rng.uniform(-36,36)):
            x=rng.uniform(13.5,21.3)
            shard((8.29,0,.03),(x,0,.97),rng.uniform(.119,.356),'glow_a','glow_b','glow_c')
            gem(x+.719,0,1.13,.281,'glow_b',4,.587)

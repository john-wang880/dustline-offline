"""A125. Silver knots, constellation wheels and a two-point exchange."""
from .loom import *
from .fieldwork import materials,stud
from cast.binding import string_bases

TITLE='望舒 · 霜羽'
NOCK=V((-39.61,-2.33,3.4))

def tension(b):
    if b.display:return pulse(b.phase,.031,.273,.348,.434)
    return pulse(b.phase,.046,.48,.625,.701) if b.mode=='pull' else 0.

def release(b):
    if b.display:return pulse(b.phase,.192,.328,.389,.659)
    return pulse(b.phase,.419,.603,.69,.901) if b.mode=='pull' else 0.

def draw(p):
    materials(p)
    p.keep('弓把','平衡杆与准星','备用箭夹')
    p.colors(furn=('1b2848',.427,.39),grip=('24344e',.191,.499),
             body=('283766',.647,.33),trim=('d3a451',.823,.236),
             plate=('675294',.582,.283),silk=('443269',.53,.283),
             gilt=('ecc47d',.79,.271),pearl=('f0ece8',.64,.274),
             ice=('7ed3e8',.397,.201),iris=('3e88b7',.497,.269),
             light=('6edffe',.161,.211),line=('f3de8e',.201,.214),
             glow_a=('7383f6',.061,.236),glow_b=('4feaff',.03,.227),glow_c=('fffbee',.021,.19))
    p.patterns.update(silk='folded',pearl='blue',gilt='blue',iris='folded',
                      body='blue',furn='weave',grip='weave')
    for s in BOTH:
        limb(p,s)
    p.layer('纵横星弦')
    for s in BOTH:
        rod((-34.11,.219*s,-38.78),(-29.21,.219*s,37.07),.083,'steel',8)
        rod((-34.18,.219*s,37.07),(-29.23,.219*s,-38.78),.093,'trim',8)
    if not p.attached:strings(p)
    def retrieve(b):
        if not b.display:return motion()
        # Release, return below, then settle the point back on the string.
        shot=pulse(b.phase,.347,.474,.64,.91)
        catch=pulse(b.phase,.487,.586,.664,.874)
        return motion((-14.51*tension(b)+17.91*shot,-4.8*catch,-7.49*catch),ry=-7.7*catch)
    p.layer('主箭 · 冰霜箭头',(-6.17,-2.86,3.38),retrieve,'Feed')
    with moved(19.61,-2.86,3.38):arrow(59.24,True)
    p.layer('备用箭 · 穿透箭头',socket='Spare')
    with moved(16.41,5.23,-7.13,ry=-12,s=.97):arrow(54.16,False)
    if p.fx:starlit(p,retrieve)

def strings(p):
    # The held scene already has StringA and StringB driven by the hand rig.
    # In the two-second display, stretch each half along its length and apply
    # the exact shortest rotation to keep both endpoints coincident.
    m=p.mount
    for key,k in string_bases(m):
        start=m.matrix.inverted()@k
        delta=NOCK-start
        def anchor(b,delta=delta):
            dest=delta-V((14.51*tension(b),0,0))
            z=sqrt(max(0.,dest.length_squared-delta.x**2-delta.y**2))/abs(delta.z)
            rotated=V((delta.x,delta.y,delta.z*z)).rotation_difference(dest)
            return rotated.to_matrix().to_4x4(),(1.,1.,z)
        p.layer('弓弦 · '+key,tuple(start),anchor)
        rod(start,NOCK,.113,'trim',9)
        rod(start.lerp(NOCK,.917),NOCK,.26,'line',9)

def limb(p,s):
    tag='上' if s==1 else '下'
    h=37.07 if s==1 else -38.78
    p.layer(tag+'弓臂 · 金线')
    with moved(z=-.87,sz=s):
        slab([(1.173,4.471),(-2.231,6.379),(-1.611,11.297),(-2.033,16.741),
              (-5.041,21.371),(-13.667,27.331),(-16.431,31.723),(-14.241,33.127),
              (-8.779,30.571),(-.231,24.739),(5.341,18.114),(8.023,11.383),
              (7.847,6.917),(5.461,4.253)],4.277,'body',b=.627,rim='trim')
        for k in BOTH:
            with moved(sy=k):
                leaf([(4.713,2.07,5.626,.133,.179),(3.179,2.297,11.14,2.439,.816),
                      (.514,2.16,17.493,2.314,.853),(-4.09,2.117,23.763,1.591,.61),
                      (-12.59,2.166,29.617,.39,.483)],'silk','gilt','plate')
                streak([(4.093,2.597,6.311),(3.169,3.143,11.091),(.514,3.109,17.496),
                        (-4.096,2.89,23.767),(-12.414,2.661,29.711)],.193,'light')
                cy(1.713,14.817,2.089,3.611,2.566,'trim',18,.197)
                cy(1.713,14.817,3.497,3.729,2.307,'body',24,.119)
                gem(1.713,3.819,14.817,1.916,'ice',7,.416)
                for j in range(8):tick(1.713,3.967,14.817,2.143,.46,.183,45*j,'pearl',.19)
                for j in range(4):
                    with moved(-3.01*j,0,19.166+2.53*j,ry=4.-7.4*j,s=1-.087*j):
                        leaf([(-1.627,2.314,-.41,.17,.263),(1.136,2.791,3.49,1.161,.397),
                              (3.653,2.581,7.187,1.027,.657),(4.016,2.216,11.273,.077,.068)],
                             'pearl' if j%2==0 else 'iris','gilt','ice')
                        streak([(.13,3.109,1.819),(1.837,3.366,4.467),(3.541,3.167,7.141),
                                (3.961,2.86,9.114)],.139,'light')
                leaf([(-9.783,1.719,28.633,.616,.383),(-17.437,1.676,33.189,2.019,.887),
                      (-25.897,1.66,36.413,1.927,1.147),(-34.086,1.741,37.913,1.271,.847)],
                     'silk','pearl','body')
                streak([(-11.599,2.136,29.941),(-18.371,2.69,33.967),
                        (-25.197,2.877,36.313),(-32.417,2.773,37.467)],.284,'trim')
                stud(-13.199,2.738,30.39,.931,'gilt')
                stud(4.937,2.56,8.193,.731,'gilt',True)
    def wheel(b):
        if b.mode=='tip':return motion(ry=s*47*pulse(b.phase,.159,.359,.709,.901))
        return motion(ry=s*147.6*tension(b))
    p.layer(tag+'月轮',(-34.16,0,h),wheel)
    with moved(-34.16,0,h,sz=s):
        cy(0,0,-2.69,2.69,2.091,'plate',18,.297)
        ring(ZERO,Y,5.391,.516,'trim',44,9)
        ring(ZERO,Y,4.691,.249,'light',38,7)
        for k in BOTH:
            with moved(sy=k):
                gem(0,2.707,0,1.77,'iris',6,.36)
                gem(0,3.314,0,1.073,'gilt',6,.39)
                for j in range(7):
                    with moved(ry=j*360/7):
                        leaf([(1.041,.877,.167,.21,.281),(2.243,.961,.171,.71,.47),
                              (3.673,.783,-.493,.719,.51),(5.397,.327,-.863,.257,.297)],
                             'pearl','gilt','silk')
        for j in range(3):
            with moved(ry=12+j*34):
                leaf([(-.61,.121,5.167,.193,.179),(-.213,.071,6.271,.693,.481),
                      (.834,.019,8.294,.547,.319),(1.867,0,10.013,.079,.071)],'ice','gilt','pearl')

def arrow(length,frost):
    cx(-length,0,0,.31,'body',n=11,be=.113)
    for x in (-.391,-1.813,-length+.991,-length+7.73):
        cx(x-.319,x+.329,0,.623,'trim',n=11,be=.136)
    for j in range(3):
        with moved(rx=j*120):
            slab([(-length+1.04,.161),(-length+.931,1.417),(-length+3.476,1.963),
                  (-length+9.43,.297)],.294,'pearl' if frost else 'gilt',b=.107,rim='trim')
    t='ice' if frost else 'gilt'
    shard((-.731,0,0),(7.811,0,0),1.251,t,'pearl' if frost else 'trim','iris' if frost else 'silk',6)
    for j in range(4):
        with moved(rx=j*90):
            leaf([(-1.629,0,2.097,.053,.091),(.64,0,1.247,.461,.27),
                  (2.83,0,.731,.649,.493),(6.37,0,.149,.083,.19)],t,'pearl','plate')

def starlit(p,retrieve):
    for j in range(2):
        def turn(b,j=j):
            return motion((-14.51*tension(b),0,0),rx=(-1)**j*b.phase*393,
                          scale=release(b)**.551)
        p.flash('霜轮 '+str(j+1),turn,(22.14,-2.86,3.38))
        with moved(21.141+j*4.71,-2.86,3.38,rz=90):
            r=5.031+j*1.317
            for i in range(6):
                with moved(ry=i*60):
                    dial(0,0,0,r,r+.371,7,49,.44,'glow_b' if j==1 else 'glow_a',12)
                    gem(r+.171,0,0,.561,'glow_c',4,.56)
                    for k in BOTH:
                        with moved(sz=k):
                            shard((r+.229,0,0),(r+2.116,0,1.129),.257,'glow_b','glow_a','glow_c')
    p.flash('双月交替',lambda b:motion(ry=219*b.phase,scale=(
            pulse(b.phase,.441,.579,.701,.829) if b.display else
            pulse(b.phase,.13,.336,.717,.931) if b.mode=='tip' else 0.)),(5,0,-2.73))
    for s in BOTH:
        with moved(5,0,-2.73,sz=s):
            dial(0,-4.777,0,13.031,13.48,13,153,.391,'glow_b' if s==1 else 'glow_c',32)
            for i in range(7):
                with moved(ry=-i*21-13):gem(13.217,-4.817,.073,.731,'glow_c',4,.371)
    def arrow_light(b):
        if not b.display:return motion(scale=release(b))
        matrix,_=retrieve(b)
        offset=V((29.78,0.,0.))
        matrix.translation+=matrix.to_3x3()@offset-offset
        return matrix,release(b)
    p.layer('光效 · 星芒',(23.61,-2.86,3.38),arrow_light,'Feed',True)
    rng=Random(529)
    for i in range(19):
        with moved(23.61,-2.86,3.38,rx=i*19):
            x=rng.uniform(6.24,23.71)
            z=rng.uniform(1.23,5.11)
            shard((0,0,.33),(x,0,z),.173,'glow_b','glow_a','glow_c')
            gem(x+1.76,0,z+.44,.467,'glow_c',4)

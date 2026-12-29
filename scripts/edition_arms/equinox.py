"""A117. A long dark lacquer profile with gliding vanes and a ruby aperture."""
from .loom import *
from .fieldwork import materials,stud,profile,knurl
from .handart import medallion

TITLE='暮影 · 红宝石光阑'

def focus(b):
    if b.display:return b.charge
    if b.mode=='zoom':return pulse(b.phase,.06,.699,.843,.997)
    if b.mode=='shoot':return pulse(b.phase,0,.09,.167,.281)
    return 0.

def strike(b):
    return b.hit if b.display or b.mode=='shoot' else 0.

def draw(p):
    materials(p)
    p.keep('握把','扳机护圈','侧柄','折叠支架')
    p.colors(lacquer=('262038',.619,.273),ebony=('171824',.433,.364),
             silk=('61334b',.629,.243),red=('c43341',.589,.267),
             ruby=('c92039',.389,.261),edge=('ecceaf',.81,.231),
             pearl=('cab5a7',.77,.318),copper=('bd8457',.837,.291),
             carbon=('333343',.217,.537),wine=('671c2d',.39,.343),
             light=('ff4939',.09,.21),line=('faab79',.071,.249),
             glow_a=('e22c4a',.042,.231),glow_b=('ff7457',.043,.241),
             glow_c=('ffefd8',.017,.19))
    p.patterns.update(lacquer='blue',silk='folded',copper='blue',carbon='weave',
                      ebony='blue',pearl='blue',wine='folded')
    p.layer('镂空尾托')
    slab([(-39.514,6.791),(-36.221,8.48),(-14.644,8.227),(-5.147,6.711),
          (-4.139,3.171),(-16.623,2.319),(-24.297,3.296),(-37.689,1.843)],
         4.497,'lacquer',b=.734,rim='silk')
    box(-39.374,1.371,3.153,14.627,4.834,'rubber',b=.577,cut=1.737,angle=-3.34)
    box(-37.931,1.67,1.841,12.147,4.891,'copper',b=.337,cut=.841,angle=-3.34)
    slab([(-38.681,-5.337),(-36.19,-3.243),(-27.41,-3.637),(-19.417,-2.637),
          (-8.21,3.717),(-4.271,3.23),(-10.163,-1.757),(-17.131,-4.471),
          (-27.679,-6.227)],4.19,'ebony',b=.519,rim='silk')
    for s in BOTH:
        with moved(sy=s):
            slab([(-36.037,6.931),(-35.081,8.03),(-22.047,7.817),(-13.96,6.501),
                  (-20.431,4.817),(-33.931,4.283)],.817,'carbon',2.062,.271,'ebony')
            medallion(-26.391,2.541,6.311,'copper','lacquer',1.457,37)
            g.mark([(-35.714,-4.391),(-27.117,-5.117),(-18.661,-3.941),(-8.743,1.83)],.227,2.149,'copper',.139)
            leaf([(-27.391,2.316,-.647,.031,.017),(-17.494,2.247,.143,.961,.36),
                  (-13.763,2.247,1.537,.913,.43),(-9.727,2.497,4.137,.297,.179)],'wine','pearl')
    p.layer('长脊与握护框')
    slab([(-6.273,7.117),(-3.719,8.571),(18.971,8.576),(28.831,7.16),
          (45.619,7.843),(49.271,5.623),(46.399,2.89),(31.063,1.629),
          (22.739,-.797),(18.826,-2.211),(6.719,-2.887),(5.343,.779),
          (-5.219,1.423)],5.937,'lacquer',b=.561,rim='silk')
    box(12.271,8.421,32.041,.847,4.327,'ebony',b=.193,cut=.386)
    for j in range(12):box(-2.117+j*2.381,8.831,1.59,.394,4.637,'plate',b=.096,cut=.114)
    box(27.611,1.054,14.184,1.521,6.131,'carbon',b=.417,cut=.731,angle=8.19)
    for s in BOTH:
        with moved(sy=s):
            box(11.961,4.037,20.197,5.841,.891,'ebony',2.887,.283,1.671)
            for i in range(6):
                a=3.511+i*1.927
                box(a,4.473,.987,3.614,.294,'silk',3.327,.093,.381,33)
                box(a,4.473,.431,2.937,.131,'red',3.464,.053,.174,33)
            medallion(16.493,3.447,4.313,'copper','wine',2.154,19)
            for j in range(6):
                tick(16.493,3.741,4.313,2.097,.491,.119,j*60+19,'line',.183)
            box(32.53,4.78,21.447,3.631,.813,'carbon',2.841,.29,1.34)
            g.mark([(22.931,4.031),(32.141,4.147),(36.641,5.631),(43.727,5.627)],.254,3.396,'copper',.217)
            for i in range(6):box(25.63+1.311*i,5.457,.467,1.247,.287,'wine',3.264,.067,.197,-31)
            for x,z in ((-.913,7.41),(1.477,2.743),(20.411,4.493),(24.117,2.171),(42.017,3.499)):
                stud(x,3.231,z,.337,'pearl',True)
    p.layer('嵌线弹匣',(12.59,0,-9.56),lambda b:motion((0,0,-4.171*pulse(b.phase,.51,.64,.69,.881)))
            if b.display else motion(),socket='Feed')
    box(12.431,-5.817,9.717,13.319,3.696,'ebony',b=.461,cut=.977,angle=1.619)
    box(12.79,-11.937,10.297,1.517,4.119,'silk',b=.297,cut=.614,angle=1.619)
    for s in BOTH:
        with moved(sy=s):
            for i in range(3):
                box(10.163+i*2.331,-6.647,1.231,7.413,.311,'plate',1.841,.107,.527,1.61)
            box(12.663,-10.136,6.17,.326,.227,'copper',2.01,.076,.139,1.61)
    optics(p)
    forward(p)
    if p.fx:crimson(p)

def optics(p):
    p.layer('双联镜座')
    for x in (.031,15.88):
        box(x,10.1,3.973,2.847,5.221,'ebony',b=.44,cut=.671)
        cx(x-1.081,x+1.081,13.783,3.193,'silk',n=16,be=.217,sm=False)
        for s in BOTH:
            with moved(sy=s):stud(x,2.701,10.316,.417,'copper')
    p.layer('黑曜镜筒')
    g.lathe((0,0,13.783),X,[(-8.987,2.83),(-8.717,3.391),(-6.41,3.478),(-3.817,3.17),
             (-2.49,2.517),(15.947,2.517),(18.693,2.669),(21.426,3.871),(25.863,4.1),
             (27.19,3.954)],'lacquer',26,True)
    for x,r in ((-7.91,3.577),(-3.387,3.131),(2.193,2.639),(14.311,2.639),(21.863,4.037),(25.947,4.119)):
        ring((x,0,13.783),X,r,.167,'copper' if x in (-7.91,25.947) else 'metal',28,8)
    for x,s,r in ((-8.98,-1,2.787),(27.194,1,3.571)):
        with moved(x,0,13.783,sx=s):
            cx(-.33,.097,0,r,'ebony',n=26,be=.13)
            orb(.057,0,0,.203,r*.874,r*.874,'wine',24,12)
            ring((.13,0,0),X,r*.803,.091,'red',30,7)
            orb(.271,r*.39,r*.33,.067,r*.217,r*.094,'pearl',10,6)
    cz(8.711,15.931,18.384,1.727,'ebony',n=17,be=.217)
    p.layer('计时冠',(8.711,0,16.031),lambda b:motion(rz=97*focus(b)))
    cz(8.711,17.337,18.127,2.09,'copper',n=16,be=.183,sm=False)
    for j in range(16):
        with moved(8.711,0,17.711,rz=j*22.5):
            box(2.019,0,.419,.886,.39,'ruby' if not j else 'ebony',b=.079,cut=.169)
    p.layer('刻度焦环',(8.711,0,13.783),lambda b:motion(ry=237*focus(b)))
    for s in BOTH:
        with moved(sy=s):
            cy(8.711,13.783,2.343,4.061,2.184,'metal',n=18,be=.219)
            cy(8.711,13.783,3.977,4.163,1.911,'ebony',n=20,be=.084)
            for j in range(12):
                tick(8.711,4.276,13.783,1.513,.41,.097,j*30,'line' if j%3==0 else 'pearl')
            gem(8.711,4.223,13.783,1.084,'ruby',7,.179)
            box(9.107,13.783,.789,.161,.111,'line',4.441,.027,.079)

def forward(p):
    t,y,z=p.tip
    p.layer('碳纤维长罩')
    cx(34.631,t-5.291,z,1.964,'carbon',n=22,be=.437)
    for x in (48.939,52.41,59.237,67.163,73.241):
        cx(x,x+1.451,z,2.413,'ebony',n=16,be=.217,sm=False)
        ring((x+.337,0,z),X,2.421,.097,'copper',16,6)
    cx(76.171,t-.493,z,3.244,'lacquer',n=12,be=.493,sm=False)
    cx(t-.994,t-.147,z,2.537,'pearl',n=18,be=.161)
    cx(t-.272,t,z,1.737,'ink',n=18,be=.067)
    for j in range(8):
        with moved(79.917,0,z,rx=45*j):
            box(0,3.121,5.913,.537,.971,'silk',b=.143,cut=.227)
            box(.166,3.427,4.337,.219,.416,'red',b=.069,cut=.079)
    for s in BOTH:
        for j in range(2):
            def lift(b,s=s,j=j):
                a=focus(b)
                return motion((a*(2.347-j*4.631)-strike(b)*1.917,s*.319*a,0),ry=(-12 if j==0 else 8)*a)
            p.layer('翼刺 %d %d'%(s,j),(42.971,s*3.131,5.613),lift)
            with moved(39.291,0,5.61,sy=s,sz=1 if j==0 else -1):
                leaf([(-5.447,3.197,-.173,.13,.171),(3.017,3.436,.317,1.161,.467),
                      (11.041,2.981,1.837,1.329,.516),(17.917,2.611,2.196,.621,.314),
                      (24.747,2.041,2.013,.057,.042)],'wine','pearl','silk')
                streak([(1.041,3.991,.241),(10.431,3.597,1.919),(17.141,2.971,2.183),
                        (23.041,2.243,2.041)],.157,'light',7)

def crimson(p):
    t,y,z=p.tip
    for j in range(2):
        def iris(b,j=j):
            u=focus(b)
            return motion((-(1-u)*13.631+j*2.716,0,0),rx=306*u*(-1)**j,scale=u**.59)
        p.flash('聚焦弧 '+str(j+1),iris)
        with moved(t,0,z,rz=90):
            r=4.34+j*2.761
            for i in range(5):
                with moved(ry=i*72):
                    dial(0,0,0,r,r+.527,7,61,.491,'glow_a' if j==1 else 'glow_b',12)
                    gem(r+.279,0,0,.491,'glow_c',4,.491)
    p.flash('炽红脉冲',lambda b:motion(scale=strike(b)))
    shard((t,0,z),(t+35.721,0,z),1.841,'glow_b','glow_c','glow_a')
    p.flash('碎焰',lambda b:motion(rx=b.t*21,scale=b.glow if b.display or b.mode=='shoot' else 0.))
    for j in range(14):
        with moved(t,0,z,rx=j*360/14):
            q=17.67+6.319*sin(j*4.77)
            shard((1.171,0,.14),(q,0,4.371+2.117*cos(j*3.716)),.364,'glow_a','glow_b','glow_c')
            gem(q+2.447,0,5.031,.439,'glow_b',5)

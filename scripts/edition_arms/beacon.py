"""D002. Painted beacon sculpture with one soft, non-strobing radial bloom."""
from .loom import *
from .fieldwork import materials,stud
from .orbit import energy

TITLE='晨星 · 雾白珐琅'

def draw(p):
    materials(p)
    p.keep()
    p.colors(cream=('e0dfd4',.36,.286),teal=('25858b',.499,.313),
             dusk=('182c36',.699,.309),jet=('39434a',.739,.39),
             brass=('bb8955',.731,.298),gold=('ffaf36',.347,.376),
             edge=('bbc4bd',.741,.247),belt=('334d59',.249,.539),
             line=('ffc358',.127,.246),light=('f5fceb',.086,.223),
             glow_a=('eebf61',.039,.23),glow_b=('b7ecff',.031,.219),
             glow_c=('fff5d2',.013,.164))
    p.patterns.update(cream='blue',teal='blue',dusk='blue',jet='blue',
                      brass='blue',gold='rubber',belt='weave')
    p.layer('雾面外筒')
    g.lathe(ZERO,Z,[(-7.581,3.071),(-7.079,3.637),(-5.784,3.621),(-5.414,3.347),
                      (-1.031,3.37),(-.774,3.151),(2.179,3.149),(2.489,3.437),
                      (6.044,3.419),(6.317,3.713),(7.11,3.609),(7.881,2.714)],
            'dusk',32,True,bands=['jet','dusk','teal','belt','dusk','line','jet',
                                   'dusk','cream','teal','dusk'])
    for j in range(8):
        with moved(rz=45*j):
            box(0,-3.309,2.29,4.19,.537,'cream' if j%2==0 else 'teal',-3.27,.183,.329)
            for i in range(3):
                box(0,-4.36+.967*i,1.537,.486,.149,'dusk',-3.526,.039,.156)
                box(0,-4.36+.967*i,1.129,.169,.09,'jet',-3.611,.039,.074)
            box(0,4.257,2.276,3.371,.543,'cream',-3.293,.156,.316)
            if j%2==0:
                cy(0,4.337,-3.774,-3.476,.959,'dusk',n=18,be=.097)
                with moved(0,-3.789,4.336,sy=-1):
                    for i in range(8):
                        tick(0,0,0,.667,.387,.149,45*i,'gold')
                    gem(0,.217,0,.493,'gold',8,.367)
            else:
                for i in range(3):
                    box(0,3.524+.781*i,1.367,.474,.21,'teal',-3.534,.071,.186,21.)
            box(0,-6.468,1.163,.593,.247,'jet',-3.631,.079,.133)
            cy(0,-6.487,-3.814,-3.66,.201,'edge',n=9,be=.044)
    for z,r,tone in ((-7.197,3.497,'edge'),(-5.667,3.557,'gold'),(-.99,3.531,'jet'),
                     (2.287,3.627,'jet'),(6.103,3.54,'brass'),(7.083,3.537,'edge')):
        ring((0,0,z),Z,r,.147,tone,32,7)
    p.layer('转刻指环',ZERO,lambda b:motion(rz=117*energy(b)))
    for j in range(12):
        with moved(rz=30*j):
            box(0,.656,.893,3.079,.61,'dusk',-3.369,.146,.269)
            box(0,.647,.339,1.847,.231,'gold' if j%3==0 else 'jet',-3.69,.097,.137)
    for z in (-.621,1.931):ring((0,0,z),Z,3.497,.237,'dusk',32,8)
    p.layer('折角肩饰')
    cz(0,7.443,8.581,2.204,'jet',n=16,be=.231)
    cz(0,8.119,9.271,1.681,'teal',n=16,be=.217)
    box(.61,9.416,4.823,1.267,2.429,'dusk',b=.296,cut=.319)
    slab([(1.799,9.918),(2.897,9.697),(4.433,7.816),(4.963,3.081),
          (4.281,2.906),(3.547,7.249),(1.617,8.876)],1.839,'jet',b=.187,rim='edge')
    for k in BOTH:
        with moved(sy=k):
            stud(-.931,1.271,9.433,.383,'edge')
            box(4.211,5.689,.239,3.637,.161,'gold',.959,.071,.089,7.)
    p.layer('黄铜饰环',(-.923,-1.339,9.419),lambda b:motion(ry=12.717*b.charge),'Pin')
    ring((-2.269,-1.491,8.976),Y,1.527,.174,'brass',32,8)
    cy(-.931,9.417,-1.839,-1.346,.233,'gold',n=10,be=.044)
    if p.fx:star(p)

def star(p):
    for j in range(3):
        def orbit(b,j=j):
            return motion(ry=(b.phase-.34)*(37+j*27),rx=(-1)**j*(j*11),
                          scale=energy(b)**(.419+.37*j))
        p.flash('光圈 '+str(j+1),orbit,ZERO)
        r=7.527+j*2.441
        for i in range(6):
            with moved(ry=i*60+15*j):
                dial(0,0,0,r,r+.239,1.7,51-.73*j,.187,'glow_b' if j%2 else 'glow_a',14)
                gem(r+.107,0,0,.313,'glow_c',4,.513)
    p.flash('星状散射',lambda b:motion(ry=3.69*sin(b.phase*pi),scale=energy(b)),ZERO)
    for i in range(16):
        with moved(ry=i*22.5+7):
            x=18.37 if i%4==0 else 12.83 if i%2==0 else 9.417
            shard((3.17,0,0),(x,0,0),.431 if i%2 else .739,'glow_b','glow_c','glow_a')
            streak([(x-.327,0,0),(x+.373,0,0),(x+1.287,0,0)],.097,'glow_c')
            for j in range(3):gem(x-.437*j,-.56*j,1.314+j*.73,.217-j*.051,'glow_a',4,.467)

"""Individually profiled hand props. Decorative surface work with solid capped meshes."""
from archery import *

def handle(size=1,style='check',slope=2.88,skin='furn',frame='plate',base='rubber',broad=1):
    part('握柄与底盖')
    with moved(s=size,sx=broad):
        p=[(-3.96,1.31),(2.91,1.51),(2.76,-.67),(2.49,-2.16),(2.77,-3.23),
           (2.49-slope,-10.09),(2.89-slope,-10.61),(2.54-slope,-11.08),(-2.63-slope,-11.64),
           (-3.14-slope,-10.76),(-2.47-slope,-8.78),(-2.87,-3.32),(-2.74,-1.77),(-4.23,-.11)]
        slab(p,3.38,frame,b=.39)
        plate=[(-2.32,-.85),(1.97,-.96),(2.04,-2.79),(1.86-slope,-9.77),
              (-2.33-slope,-10.51),(-2.48-slope,-9.21),(-2.53,-2.61)]
        panel(plate,.53,1.63,skin,.19)
        box(-slope,-11.21,5.96,1.17,3.67,base,b=.21,cut=.29,angle=5)
        if style in ('check','wrap','rib','dark'):
            for j in range(10):
                t=j/9
                x=-.36-(slope-.22)*t
                z=-2.41-.71*j
                if style=='check':
                    for i in range(5):
                        xx=x-.97+i*.54
                        panel(diamond(xx,z,.294,.25),.096,1.909,'grip' if skin!='wood' else 'blackwood',.031)
                elif style=='wrap':
                    panels(x,z,3.04,.57,.17,1.87,'rubber',.064,.21,24*(-1)**j)
                else:
                    panels(x,z,2.95,.24,.121,1.938,'rubber' if style=='dark' else 'metal',.041,.1,9)
        if style in ('leaf','shield'):
            panel([(-1.63,-1.71),(1.15,-1.69),(1.9-slope,-9.13),(-2.01-slope,-9.41)],.17,1.91,'body',.057,'trim')
            mark([(-1.03,-2.44),(-1.54-slope,-8.73),(.87-slope,-8.39)],.19,2.05,'trim')
            gem(-slope*.5-.11,-5.45,2.08,1.17,'light' if style=='leaf' else 'accent')
        screws([(-.56,-1.97),(-slope-.06,-9.44)],1.99,.29)
        cy(2.07,-1.28,-1.83,1.83,.44,'steel',16,.09)

def blade_sight(front,z,rear=-2.96,marking='white'):
    part('准星与照门')
    box(front,z+.28,1.03,.83,.72,'black',b=.11,cut=.23)
    box(front+.17,z+.66,.54,.27,.29,marking,b=.057,cut=.08)
    box(rear,z+.19,2.22,.72,2.83,'black',b=.15,cut=.17)
    for s in (-1,1):
        box(rear-.18,z+.49,1.56,.67,.64,'metal',s*.99,.12,.19)
        cx(rear-1.01,rear-.91,z+.53,.139,marking,y=s*.99,n=10,be=.019)

def exposed(x=-3.71,z=2.65,old=False):
    part('外部击锤饰件')
    if old:
        slab([(x+1,z-.68),(x-1.88,z+1.73),(x-3.33,z+1.99),(x-3.31,z+2.83),(x-1.57,z+2.59),(x+.98,z+.67)],1.02,'metal',b=.17)
        return
    slab([(x+.71,z-1.18),(x-1.88,z+1.02),(x-1.08,z+1.44),(x+1.09,z+.47)],1.32,'metal',b=.13)
    ring((x-1.39,0,z+1.49),Y,.59,.29,'steel',16,6,scale=(1,.89))

def sidearm():
    sh=shape()
    if sh in ('m500','python','peacemaker','revolver'):return wheelgun()
    if sh=='flint':return flint()
    if sh=='sling':return sling()
    if sh=='mauser':return mauser()
    if sh=='ripper':return ripper()
    if sh=='snow':return snow()
    if sh=='viper':
        hand('手枪')
        with moved(0,2.84,5.14,ry=-7):auto()
        hand('配刃')
        with moved(9.73,-2.67,-7.48,ry=-10,s=.89):companion()
        hand('')
    elif flag('pair'):
        twins(eagle if sh=='deagle' else auto,15.16,16.35,2.49,-2.2,1)
    else:
        if sh=='deagle':eagle()
        else:auto()

def eagle():
    f=finish()
    high=f in ('glory','infernal','eclipse','beam','trophy')
    handle(1.1,'leaf' if high else 'check',3.11,'furn' if high else 'rubber','plate',base='body' if high else 'black',broad=1.09)
    guard(.48,.04,.91,1.11,True)
    part('宽肩机匣')
    slab([(-5.08,1.36),(-4.89,2.81),(16.92,2.64),(20.71,.91),(20.26,.11),(11.63,-.36),(10.74,-1.06),(8.31,-1.08),(7.51,-.14),(2.06,-.16),(.46,.35),(-2.62,.07)],3.64,'plate',b=.28,rim='trim' if high else None)
    panel([(-2.03,.51),(3.72,.43),(5.63,1.37),(13.43,1.59),(14.56,2.33),(-2.01,2.36)],.19,1.85,'body',.067)
    screws([(-3.75,1.81),(2.11,1.19),(7.05,1.51),(15.83,1.21)],1.935,.29)
    cy(.11,1.42,-2.26,2.26,.61,'metal')
    panels(-1.15,1.19,2.77,.68,.29,2.19,'metal',.09,.29,11)
    panel([(8.18,-.13),(8.99,-.39),(10.89,-.38),(11.73,.36),(8.19,.51)],.12,1.72,'black',.033)
    part('阶梯套筒')
    slab([(-4.86,2.32),(-4.86,5.51),(-4.03,6.11),(6.18,6.11),(7.47,5.38),(7.81,2.34)],3.87,'body',b=.44)
    slab([(7.31,2.31),(7.21,5.31),(8.06,6.21),(21.78,6.21),(23.71,5.28),(23.71,2.41),(22.42,1.31),(18.41,1.46),(15.31,2.39)],3.67,'body',b=.39,rim='trim' if f in ('infernal','eclipse') else None)
    box(14.74,6.11,14.03,.73,2.81,'plate',b=.13,cut=.25)
    for i in range(4):
        box(10.11+i*2.03,6.43,1.32,.25,2.84,'metal',b=.064,cut=.062)
    panels(10.51,4.44,4.19,1.64,.16,1.856,'metal',.041,.28)
    panels(10.63,4.51,3.46,1.09,.13,1.944,'steel',.042,.36)
    for j in range(8):
        panels(-3.77+j*.65,4.27,.29,2.53,.149,1.94,'plate' if high else 'metal',.049,.09,-16)
    motif(17.63,4.1,9.38,2.92,1.88)
    seal(4.09,4.02,2.01,.79)
    for x,r,m in [(22.99,1.28,'metal'),(23.6,1.09,'edge'),(23.87,.84,'well')]:
        cx(x,x+.37,3.81,r,m,n=20,be=.042)
    cx(23.31,23.69,2,.36,'black')
    blade_sight(21.61,6.17,-3.27,'light' if high else 'white')
    exposed(-4.41,3.31)
    if flag('laser'):
        part('光点模组')
        box(16.27,-1.05,9.68,2.39,3.48,'metal',b=.29,cut=.48)
        cx(14.89,22.15,-1.53,1.11,'plate')
        cx(21.13,22.33,-1.53,1.23,'black')
        cx(22.29,22.46,-1.53,.72,'light')
        panels(16.51,-1.26,6.1,.48,.16,1.75,'light',.058,.19)
        mark([(9.35,3.36),(17.46,3.11),(19.69,4.76),(22.17,4.63)],.23,2.041,'light')
    if f in ('glory','trophy'):
        part('奖章与饰线')
        mark([(1.03,2.38),(12.32,2.41),(19.19,1.74),(23.01,2.29)],.19,1.976,'trim',.11)
        insignia(4.73,1.28,1.98,.76,'star')
        for j in range(3):gem(11.11+j*2.17,.56,1.89,.45,'accent',sides=5)
    if f in ('infernal','eclipse'):
        part('棘翼与光饰')
        fins(11.66,4.17,9.87,3.09,2.17,3)
        gem(4.27,1.51,2.06,1.17,'light')
        mark([(10.61,.11),(17.37,.26),(20.04,.94),(22.92,.87)],.31,1.92,'light',.15)
        panel([(10.49,-.53),(18.97,-2.06),(22.46,-3.76),(21.64,-1.49),(24.23,-1.59),(22.51,2.36),(16.71,2.07),(14.18,.71)],.71,1.43,'plate',.16,'trim')
        if flag('dot'):
            scope(3.96,6.18,.64,'dot')
            muzzle(23.72,3.66,4.71,1.67,'slot','plate')


def auto():
    sh=shape()
    f=finish()
    inox=sh=='infinity' and f=='ivory'
    white=inox and geo.state.hand=='左'
    op=sh in ('beretta','m93')
    colt=sh in ('colt','svi','infinity')
    compact=sh in ('glock','usp','px4')
    cat=sh=='viper'
    sport=sh in ('svi','infinity','cz75','m93')
    ornate=f in ('ocean','orbit','venom','aqua','raptor','gold')
    L={'colt':16.77,'svi':19.31,'infinity':18.93,'glock':15.31,'usp':16.14,'beretta':17.11,'m93':19.63,'px4':14.58,'q92':15.86,'cz75':17.63,'viper':19.34}[sh]
    m=('ivory' if white else 'black') if inox else 'body'
    p=('metal' if white else 'ivory') if inox else 'plate'
    if white:skin='metal'
    elif inox:skin='ivory'
    elif sh=='colt' and f=='walnut':skin='wood'
    elif compact and not ornate:skin='grip'
    else:skin='furn'
    style='rib' if sh=='glock' else 'check' if sh in ('colt','q92','beretta') else 'shield' if sport or ornate else 'dark'
    handle(1 if not compact else .936,style,3.05 if colt else 2.3 if op else 2.46,skin,m,base=p if sport else 'rubber',broad=.92 if colt else 1)
    guard(.21,.16,.817,1.19 if sport or compact else 1.03,compact or sport or cat)
    part('握体上缘')
    if colt:
        outline=[(-5.31,1.44),(-5.56,2.89),(-3.11,1.91),(L-.83,1.91),(L-1.17,.11),(8.19,.01),(6.25,-.19),(2.62,-.29),(1.77,.44),(-1.89,.07),(-3.91,.87)]
    elif op:
        outline=[(-4.83,1.11),(-5.01,2.5),(2.61,2.21),(4.19,2.72),(L-2.11,2.72),(L-2.33,.41),(7.31,.41),(6.92,-.86),(5.71,-.21),(2.37,-.07),(-1.92,.18)]
    else:
        outline=[(-4.91,.53),(-4.46,2.32),(L-.51,2.33),(L-.53,.68),(L-1.19,.07),(7.41,.06),(6.69,-.46),(2.81,-.39),(.88,.21),(-2.14,.06)]
    slab(outline,3.36,p if colt or ornate else 'furn',b=.23)
    if compact or sport or cat:
        panels(10.97,.91,6.41,.79,.21,1.696,'metal',.061,.25)
        for i in range(3):box(9.31+i*1.72,.16,.71,.54,3.51,'black',b=.106,cut=.13)
    if sh=='glock':
        panels(1.03,1.16,2.64,.57,.21,1.71,'metal',.079,.19)
        screws([(4.58,1.29),(-2.86,.93)],1.71,.22)
    else:
        cy(-.56,1.14,-1.98,1.98,.59,'metal')
        panels(-1.47,.92,2.26,.51,.25,2.01,'steel' if colt else 'black',.079,.19,12)
        cy(4.83,1.41,-1.97,1.97,.48,'metal')
        panels(3.52,1.19,2.81,.57,.19,1.98,'metal',.061,.17,6)
        screws([(-3.11,1.32),(6.07,1.25)],1.74,.234)
    part('套筒外观')
    if op:
        slab([(-4.14,1.96),(-4.13,4.89),(-3.51,5.56),(3.19,5.56),(4.42,3.57),(L-2.41,3.56),(L-1.47,5.23),(L,5.06),(L,2.16)],3.37,m,b=.31)
        cx(3.43,L+.61,4.32,1.13,'steel',n=20)
        cx(L-.51,L+.23,4.29,1.41,m)
        panels(10.19,3.16,9.89,.83,.23,1.67,p,.069,.27)
    elif colt:
        box((L-4.26)/2,2.99,L+4.26,2.83,3.35,m,b=.19,cut=.37)
        lathe((-4.18,0,4.13),X,[(0,1.01),(.36,1.46),(L+3.96,1.46),(L+4.21,1.24)],m,20,True,scale=(1.12,.93))
        box((L+8.13)/2,2.11,L-8.13,1.31,3.27,m,b=.26,cut=.21)
        panels(5.73,4.45,4.77,1.46,.26,1.63,'metal',.078,.43)
        panels(6.17,4.47,3.62,.97,.21,1.81,'steel',.059,.31)
    else:
        cut=.23 if sh=='glock' else .61
        slab([(-4.44,2.11),(-4.46,4.89),(-4.21,5.49),(L-cut*1.99,5.49),(L,5.49-cut*1.31),(L,2.93),(L-.73,2.01)],3.39,m,b=cut*.58,rim='trim' if cat else None)
        if sh in ('usp','px4','viper'):
            panels((L-3.86)*.51,4.9,L+2.71,.68,.23,1.611,p,.08,.27)
            panels(L-2.8,2.44,4.02,.51,.17,1.69,'metal',.048,.13)
        panels(5.2,4.58,5.47,1.71,.16,1.7,'metal',.057,.44)
        panels(5.7,4.63,4.16,1.11,.15,1.801,'steel',.06,.19)
    z=4.29 if op else 4.07
    cx(L-.99,L+.25,z,1.12,'metal')
    cx(L+.21,L+.36,z,.91,'edge')
    cx(L+.334,L+.398,z,.73,'well',be=.018)
    cx(L-.55,L+.13,2.54,.48,'steel')
    n=9 if colt else 6
    for i in range(n):
        panels(-3.46+i*(3.37/n),3.5,.21 if n==9 else .29,2.21,.121,1.71,'metal' if m!='black' else 'dim',.039,.091,0 if sh=='glock' else -17)
    if not op:seal(2.99,3.02,1.82,.53)
    if ornate or sport:
        if op:motif(10.52,3.15,9.51,1.03,1.81)
        else:motif((L+8.44)*.5,3.48,L-8.23,2.16,1.73)
        if sport:
            for i in range(4):
                box(L-1.37-i*1.47,5.47,.81,.093,2.09,'well',b=.032,cut=.044)
    elif not op:
        mark([(9.26,3.77),(11.04,3.77),(11.44,3.46),(13.41,3.46)],.11,1.73,'trim')
        for j in range(3):panels(10.14+j*.52,3.16,.19,.54,.07,1.723,'metal',.022,angle=-17)
    if sh!='glock':exposed(-3.88,3.01)
    blade_sight(L-1.39,5.36,marking='light' if ornate else 'white')
    if flag('can'):
        muzzle(L+.39,z,11.47 if sh=='usp' else 10.99,1.32,'can',m if ornate else 'black')
        if ornate:
            for a in (L+2.91,L+7.18,L+9.81):cx(a,a+.37,z,2.06,'trim')
            for j in range(4):
                mark([(L+2.98+j*1.31,z+.89),(L+4.36+j*1.31,z-.84)],.29,2.04,'light')
    if sport:
        part('竞赛底座')
        box(-2.84,-11.88,6.47,1.71,4.22,p,b=.23,cut=.44,angle=4)
        panels(-2.87,-12.18,4.21,.36,.13,2.13,'accent',.042,.14,4)
        if sh=='svi':
            box(1.21,5.69,9.11,.87,3.84,'metal',b=.18,cut=.26)
            scope(1.47,6.04,.67,'dot')
            muzzle(L-.07,4.11,3.22,1.31,'slot')
        if sh=='infinity':
            panels(12.59,1.21,7.31,.61,.15,1.82,'trim',.057,.19)
            box(L+.44,3.51,2.71,3.84,3.57,p,b=.39,cut=.46)
            cx(L+.71,L+1.93,4.07,.96,'metal')
            cx(L+1.89,L+2.01,4.07,.67,'well')
        if sh in ('m93','cz75'):
            part('折起前把')
            slab([(8.91,1.12),(12.68,.97),(18.05,-3.51),(17.14,-5.41),(14.17,-5.16),(9.34,-1.73)],2.97,p,b=.36)
            panels(13.54,-2.52,7.55,1.34,.27,1.54,'grip',.093,.44,-33)
            screws([(10.81,-.61),(16.44,-4.31)],1.69,.31)
            boxmag(-2.91,-11.66,3.59,5.51,2.54,0,11,'metal',2)
            muzzle(L+.43,z,3.83,1.36,'slot',m)
    if cat:
        part('鳞片饰板')
        fins(9.43,4.16,8.06,2.61,1.89,3)
        gem(1.86,2.99,2.01,1.26)
        muzzle(L-.37,z,5.46,1.52,'slot',m)
        phase_viper()
    if f=='orbit':
        part('星轨')
        ring((-1.91,-2.13,-5.43),Y,1.41,.14,'trim',24,6)
        gem(-1.91,-5.43,2.08,1.16,'light')
        for a in range(3):panels(9.19+2.37*a,2.08,1.91,.25,.1,1.8,'accent',.037,angle=-14)
    if sh=='px4':
        part('弧顶与前侧凹槽')
        cx(-4.19,L-.84,4.64,1.18,'plate')
        for i in range(5):panels(L-5.39+i*.81,3.61,.39,1.57,.19,1.73,'black',.072,.14,-23)
        panel([(-3.61,-.19),(-1.82,-.01),(-4.11,-8.76),(-5.12,-9.01)],.51,1.67,'metal',.12)
        cy(.37,4.23,-2.06,2.06,.54,'metal')
        panels(-.61,4.06,2.43,.67,.15,2.07,'dim',.049,.23,15)
    if sh=='q92':
        part('握片徽记')
        cy(-1.73,-5.43,-2.01,2.01,1.11,'plate')
        ring((-1.73,-2.02,-5.43),Y,.96,.12,'steel',20,6)
        insignia(-1.73,-5.43,2.04,.61,'star')
        panels(10.43,1.76,7.81,.48,.16,1.79,'metal',.06,.21)


def wheelgun():
    sh=shape()
    mag=sh=='m500';short=sh=='revolver';peac=sh=='peacemaker'
    fire=finish()=='wildfire'
    m='body'
    front={'m500':35.71,'python':28.41,'peacemaker':25.97,'revolver':18.71}[sh]
    part('弧形握把')
    if mag:
        slab([(-3.29,.87),(2.73,.77),(3.21,-1.74),(1.43,-4.03),(.41,-7.34),(-.13,-11.36),(-1.11,-12.11),(-5.71,-11.94),(-6.51,-10.46),(-6.19,-7.11),(-4.83,-4.79),(-4.67,-2.23)],4.12,'grip',b=.68)
        panel([(-3.36,-1.33),(1.17,-1.99),(-1.51,-10.99),(-5.04,-10.19)],.48,2.03,'plate' if fire else 'rubber',.19)
        for i in range(3):
            orb(1.66-.96*i,0,-3.36-2.34*i,1.17,1.77,1.37,'rubber')
        vents(-4.69,-9.32,3,1.07,.51,2.29,2.27,'grip',-14)
        screws([(-2.19,-3.86),(-3.91,-9.41)],2.29,.36)
        if fire:gem(-2.71,-5.76,2.41,1.51)
    else:
        slab([(-3.45,.87),(2.87,.76),(2.64,-2.41),(1.01,-3.34),(-.68,-6.03),(-1.48,-9.96),(-.11,-11.71),(-6.37,-11.78),(-7.12,-11.19),(-5.33,-8.72),(-4.49,-6.27),(-4.22,-3.59)],3.58,m,b=.52)
        panel([(-3.23,-.36),(1.87,-1.61),(-1.26,-5.57),(-2.34,-9.13),(-1.49,-11.07),(-6.02,-11.13),(-4.02,-7.38)],.61,1.77,'wood' if not short else 'blackwood',.245)
        screws([(-2.41,-5.16)],2.09,.44)
        if short:
            for i in range(3):box(-3.57-.39*i,-6.57-i*1.03,4.21,.94,4.34,'cloth',b=.21,cut=.39,angle=12-4*i)
        elif not peac:
            gem(-1.09,-2.21,2.16,.87,'brass' if finish()!='gold' else 'light')
            for k in range(5):
                panels(-3.09-.34*k,-6.11-k*.81,2.04,.28,.16,2.16,'blackwood',.044,.12,14)
    part('转轮架')
    # Broad flange and shallow bridge leave the cylinder in clear relief.
    slab([(-4.21,1.19),(-3.14,5.29),(.37,6.39),(12.46,6.68),(14.07,5.34),(13.96,.13),(9.68,-1.16),(3.11,-1.16),(1.04,.29),(-2.89,-.04)],3.19,m,b=.39)
    box(6.59,6.59,13.63,1.32,3.36,m,b=.21,cut=.33)
    panel([(-2.77,1.12),(-2.47,4.69),(.54,5.64),(2.72,5.72),(2.87,.41)],.23,1.61,'plate',.078)
    screws([(-1.81,1.94),(.29,4.52),(2.24,1.31),(11.99,.41)],1.78,.315)
    if not peac:
        panels(-.43,3.42,2.43,1.31,.47,1.78,'metal',.14,.38,16)
        vents(-1.06,3.37,3,.59,.19,.95,2.03,'steel',-16)
    guard(.49,-.57,.96 if mag else .826,1.04)
    exposed(-2.57,4.41,peac)
    part('转轮外壳')
    radius=3.79 if mag else 3.42
    for a,b,r,m1 in [(2.11,2.87,radius*.94,'metal'),(2.73,10.33,radius,'plate'),(10.11,10.96,radius*.91,m)]:
        cx(a,b,2.96,r,m1,n=30,be=.19)
    for j in range(6):
        with moved(z=2.96,rx=j*60):
            box(7.06,0,5.88,1.71,.19,'metal',radius-.01,b=.075,cut=.71)
            box(7.43,0,4.81,1.13,.16,'body' if not short else 'well',radius+.11,b=.067,cut=.49)
            box(3.63,1.41,1.22,.43,.125,'well',radius-.21,b=.054,cut=.16)
    cx(5.01,5.26,2.96,radius+.063,'trim',n=30,be=.042)
    cx(9.69,10.14,2.96,radius+.07,'trim' if fire else 'metal',n=30)
    part('管罩')
    z=5.36
    if peac:
        cx(12.61,front,z,1.51,m,n=24)
        cx(13.17,front-.14,z-2.37,.81,'metal',y=-.83)
        cx(13.44,14.81,z-2.37,1.11,m,y=-.83)
        slab([(front-3.43,6.66),(front-2.41,7.93),(front-1.61,8.36),(front-.51,8.21),(front-.36,6.77)],.71,'metal',b=.11)
    elif short:
        cx(12.11,front,z,1.73,'metal',n=8,sm=False)
        for xx in (13.73,16.73):cx(xx,xx+1.33,z,2.27,'body',n=8,sm=False)
        cx(12.13,front-.39,z-2.65,1.12,'plate')
        sight(15.54,6.84,.57,1.09,hood=False)
    else:
        slab([(12.83,1.51),(13.03,6.33),(front-.88,6.51),(front,5.41),(front,2.11),(front-1.32,1.21),(17.34,1.16)],3.64,m,b=.53)
        cx(12.26,front+.02,z,1.74,m)
        box((front+11.79)/2,7.05,front-11.79,.76,2.69,'plate',b=.15,cut=.21)
        vents(14.21,6.84,5 if mag else 4,(front-16.66)/(4 if mag else 3),2.53 if mag else 2.09,.87,1.4,'well',0,.16)
        panels((front+13.37)*.5,2.14,front-15,.89,.26,1.77,'metal',.09,.32)
        motif((front+13.36)*.5,4.44,front-15.61,2.89,1.91)
        blade_sight(front-1.74,7.29,1.51,'red')
        if mag:
            box(front-1.17,4.32,4.51,5.97,4.44,'plate',b=.49,cut=.71)
            vents(front-2.57,4.61,3,1.26,.54,3.19,2.29,'well',-12)
            for a in range(3):cx(15.34+a*1.23,15.63+a*1.23,1.71,.91,'metal')
            if fire:
                part('野火嵌片')
                fins(18.81,5.42,13.18,3.47,2.09,3)
                mark([(13.23,1.87),(19.42,1.87),(21.41,2.48),(30.41,2.53)],.23,2.04,'light')
    start=front+.93 if mag else front-.15
    cx(start-.71,start+.39,z,1.42,'metal')
    cx(start+.33,start+.54,z,1.09,'edge')
    cx(start+.49,start+.59,z,.87,'well',be=.025)

def mauser():
    fancy=finish()=='spirit'
    part('木柄与吊环')
    slab([(-4.13,1.61),(2.59,1.46),(1.71,-1.43),(-.11,-3.16),(-1.61,-8.61),(-.16,-10.87),(-1.19,-12.23),(-6.43,-12.09),(-7.48,-10.71),(-6.28,-9.61),(-4.01,-2.76)],3.46,'body',b=.39)
    panel([(-3.31,-1.36),(.94,-1.68),(-2.26,-8.43),(-1.29,-11.03),(-5.84,-11.39),(-6.42,-10.78),(-4.31,-6.14)],.77,1.67,'furn',.33)
    for j in range(10):panels(-1.98-.21*j,-2.77-j*.783,2.87,.19,.12,2.052,'blackwood' if not fancy else 'metal',.044,.08)
    screws([(-3.03,-6.47)],2.17,.41)
    ring((-4.14,0,-12.87),Y,.99,.24,'steel',18,6)
    guard(.04,.36,.84,1.04)
    part('机匣侧板')
    slab([(-4.89,.53),(-5.27,4.33),(-3.34,6.58),(13.66,6.14),(15.07,4.67),(14.44,-2.56),(7.01,-2.56),(6.51,.54)],3.57,'body',b=.29)
    panels(1.93,3.46,10.58,4.33,.23,1.78,'plate',.083,.88)
    motif(1.83,3.77,8.73,3.47,1.92)
    panels(10.62,1.39,6.34,6.71,.23,1.79,'plate',.081,.59)
    panels(10.61,1.11,5.51,5.79,.14,1.91,'body',.05,.43)
    seal(10.61,1.54,2.01,.85)
    screws([(-3.36,2.24),(5.56,2.04),(8.92,3.51),(12.34,.06)],2.02,.29)
    if fancy:boxmag(10.54,-2.26,5.73,7.29,2.76,.6,-1,'plate',3,'mod')
    else:box(10.61,-2.45,7.79,.91,3.91,'metal',b=.17,cut=.31)
    part('长管与照门')
    cx(-5.43,16.22,6.16,1.57,'body')
    cx(-6.37,-4.41,6.18,1.43,'metal')
    box(-6.11,6.23,1.31,3.21,4.69,'metal',b=.21,cut=.44)
    vents(-6.43,6.11,3,.34,.17,2.61,2.38,'steel',0,.07)
    cx(14.16,18.96,6.18,1.67,'plate',r2=1.16)
    cx(18.71,28.81,6.18,1.17,'body',r2=.86)
    cx(28.36,30.33,6.18,1.04,'metal')
    cx(30.31,30.41,6.18,.73,'well',be=.021)
    box(4.56,7.96,9.86,.88,2.05,'metal',b=.116,cut=.24,angle=-4)
    box(2.17,8.28,1.66,1.11,2.76,'plate',b=.17,cut=.27)
    blade_sight(29.27,7.13,.49)
    exposed(-4.26,2.51,True)
    if fancy:
        for xx in (17.68,21.84,26.07):cx(xx,xx+.46,6.19,1.31,'trim')
        insignia(10.61,-5.51,1.49,.91,'star')


def flint():
    part('弧柄与包边')
    slab([(-14.71,-10.26),(-13.32,-7.07),(-10.43,-2.03),(-7.23,1.56),(-2.19,4.89),(19.86,4.16),(19.57,1.74),(16.92,.34),(6.73,.17),(-1.13,-.34),(-6.48,-4.42),(-8.19,-8.01),(-8.63,-10.21),(-11.22,-11.77)],4.61,'body',b=.62,rim='trim')
    orb(-11.91,0,-9.39,3.61,2.83,2.51,'wood')
    orb(-12.13,0,-10.71,3.43,2.89,1.83,'gold')
    gem(-11.91,-10.39,2.76,1.37,'red','trim',8)
    panel([(-12.76,-7.69),(-9.59,-2.55),(-4.19,2.33),(.18,2.93),(-.74,.41),(-7.88,-4.31),(-9.51,-8.31)],.41,2.28,'wood',.13,'trim')
    mark([(-11.83,-6.76),(-8.52,-2.23),(-2.26,1.51)],.34,2.53,'gold')
    for i in range(3):gem(-10.36+2.23*i,-5.77+i*1.91,2.61,.91,'red','trim',8)
    part('古典环饰')
    ring((1.04,0,-2.11),Y,2.96,.46,'gold',28,7,scale=(.89,1.31))
    rod((4.09,0,-2.21),(6.83,0,.29),.46,'gold')
    cable([(.14,0,.18),(-.29,0,-.99),(.01,0,-2.23),(1.26,0,-2.74)],.36,'trim')
    part('八角喇叭外筒')
    lathe((0,0,4.69),X,[(-5.37,1.31),(-3.81,2.67),(5.34,2.69),(13.74,2.19),(18.41,2.31),(21.73,2.93),(25.51,4.36),(26.41,4.31)],'plate',12,False)
    for a,r,m in [(-3.24,2.91,'gold'),(3.54,2.94,'gold'),(13.44,2.47,'trim'),(17.94,2.71,'gold'),(20.69,3.13,'gold'),(25.33,4.57,'trim')]:
        cx(a,a+.79,4.69,r,m,n=12,sm=False)
    cx(26.25,26.48,4.69,4.16,'black',n=24)
    cx(26.46,26.59,4.69,3.64,'well')
    ring((26.61,0,4.69),X,4.12,.17,'gold')
    for k in range(6):
        with moved(z=4.69,rx=k*60):
            slab([(19.11,2.44),(22.71,3.46),(25.47,4.11),(23.17,5.23),(21.34,4.16)],.77,'body',b=.14,rim='trim')
    cx(9.11,21.19,.33,.57,'wood')
    for x in (11,16,20):cx(x,x+1.14,.33,.89,'trim')
    part('云纹与侧饰')
    panel([(-6.16,1.91),(-2.41,4.59),(7.07,4.29),(10.81,2.53),(7.41,1.09),(-1.39,.94)],.48,2.47,'plate',.15,'trim')
    insignia(3.67,2.51,2.81,1.65,'rose')
    for x in (-1.43,8.37):
        gem(x,2.69,2.79,.67,'gold')
    with moved(-1.79,-3.01,4.41):
        slab([(-.42,-1.19),(1.11,-.86),(-1.92,3.13),(-1.79,4.63),(.91,5.43),(-2.31,6.22),(-4.22,4.23),(-4.19,2.48)],1.27,'trim',b=.24)
        box(.03,4.38,3.31,1.24,1.83,'metal',b=.19,cut=.36,angle=-16)
        cy(1.89,2.81,-.38,3.61,.81,'plate')
        box(2.34,3.41,1.03,4.48,2.44,'gold',b=.23,cut=.25,angle=-17)
        cy(-.54,-.48,-1.06,.67,1.21,'gold')
        cy(-.54,-.48,-1.29,-1.01,.52,'red')
    sun_charm(-11.81,-10.71,2.66)

def ripper():
    handle(1.12,'wrap',3.52,'black','plate',broad=1.13)
    guard(.18,.12,1.13,1.09,True)
    part('霰弹短机匣')
    slab([(-4.83,1.09),(-5.67,4.06),(-2.81,8.74),(14.07,8.67),(16.32,5.27),(14.77,1.17),(10.11,-1.28),(6.71,-.19),(-1.07,.11)],5.62,'body',b=.51,rim='trim')
    panel([(-4.31,3.39),(-1.79,7.51),(10.83,7.51),(9.14,2.27),(-.41,1.39)],.57,2.81,'plate',.16,'trim')
    motif(3.54,4.69,11.31,4.47,3.16)
    cy(11.94,3.81,-3.4,3.41,1.31,'metal',16,.19)
    gem(11.94,3.81,3.46,.86)
    seal(1.24,1.19,3.01,.61)
    part('上下并列管罩')
    for z in (2.73,7.39):
        cx(13.7,28.33,z,2.34,'metal')
        for k in range(3):cx(15.12+2.26*k,16.01+2.26*k,z,2.46,'trim')
        cx(26.32,29.41,z,2.41,'plate',n=12,sm=False)
        cx(29.26,29.63,z,1.99,'steel')
        cx(29.57,29.72,z,1.64,'well')
    box(23.43,5.08,7.66,10.72,6.13,'body',b=.39,cut=.93,rim='trim')
    for i in range(3):
        panels(21.76+1.91*i,5.02,1.13,7.81,.16,3.09,'well',.067,.49,-14)
        panels(21.72+1.91*i,4.96,.59,6.74,.14,3.17,'light',.057,.27,-14)
    rail(-2,15.1,8.63,step=1.28)
    box(-1.14,9.71,2.94,1.51,2.44,'plate',b=.19,cut=.31)
    blade_sight(25.26,10.36,-1.14)
    part('上方翼饰')
    fins(3.67,7.64,11.16,4.79,2.91,3)

def snow():
    part('圆头握把')
    grip(.03,.31,1.11,'rib','red',3.21)
    guard(.17,.17,1.14,1.06)
    part('雪花筒身')
    lathe((0,0,6.87),X,[(-10.83,1.96),(-9.63,4.73),(-5.43,6.21),(-2.11,6.21),(-.74,7.79),(10.16,7.89),(14.72,6.89),(19.26,5.36),(27.22,5.79),(31.09,7.65)],'body',28)
    for a,r,ma in ((-7.09,5.97,'white'),(-3.23,6.65,'green'),(-.51,8.08,'trim'),(10.11,7.99,'white'),(15.01,7.36,'green'),(23.43,6.04,'white'),(30.41,8.12,'white')):
        cx(a,a+1.57,6.86,r,ma,be=.31,n=28)
    for k in range(10):
        with moved(0,0,6.87,rx=36*k):
            box(20.01,5.54,6.13,1.04,1.89,'plate',b=.29,cut=.41)
            box(20.11,6.17,3.84,.29,.49,'gold',b=.11,cut=.14)
    cx(31.67,32.09,6.87,6.97,'black')
    orb(32.28,0,6.88,4.11,6.31,6.31,'white',n=28,k=18)
    for j in range(12):
        with moved(0,0,6.87,rx=j*30):
            orb(31.47,0,7.34,1.36,2.26,1.38,'white',n=14,k=9)
    part('装饰与储雪球瓶')
    cy(5.42,6.89,-8.21,8.21,4.83,'gold',n=24)
    cy(5.42,6.89,-8.57,8.57,4.29,'green',n=24)
    for i in range(6):
        with moved(5.41,0,6.91,ry=i*60):
            for a,b in [((0,0),(0,3.71)),((0,2.16),(-.93,2.94)),((0,2.16),(.93,2.94))]:mark([a,b],.44,8.64,'white',.29)
    gem(5.41,6.94,8.81,1.03,'red')
    cz(5.51,13.38,16.59,4.09,'green')
    cz(5.51,15.36,17.26,4.46,'gold')
    orb(5.61,0,20.49,6.14,6.14,5.66,'white',n=28,k=16)
    cz(5.61,23.44,24.84,6.53,'black')
    cz(5.61,24.36,29.59,4.91,'metal',r2=5.44)
    cz(5.61,24.81,26.64,5.17,'red')
    for a in (-1,1):
        orb(5.61+a*2,-5.71,21.57,.66,.64,.77,'well')
    cy(5.61,20.51,-5.53,-10.11,1.14,'orange',n=14,be=.16,r2=.17)
    for j in range(5):
        orb(5.61+(j-2)*.99,-5.69,18.46+.16*(j-2)**2,.31,.43,.31,'black',n=10,k=7)
    for a in (14.79,22.04):
        orb(a,-.16,-1.29,1.93,1.93,1.99,'gold')
        ring((a,-.16,-1.84),Z,1.86,.17,'trim')
        cz(a,-.39,2.53,.34,'red')


def sling():
    rich=finish()=='gold'
    part('叉形外框')
    slab([(-2.97,-9.67),(-2.49,-3.44),(-3.73,-1.61),(-6.91,.52),(-9.46,4.79),(-10.15,9.48),(-6.87,10.46),(-6.12,5.76),(-4.53,3.24),(-1.78,1.77),(1.78,1.77),(4.53,3.24),(6.12,5.76),(6.87,10.46),(10.15,9.48),(9.46,4.79),(6.91,.52),(3.73,-1.61),(2.49,-3.44),(2.97,-9.67)],3.23,'body',b=.52,rim='trim')
    for s in (-1,1):
        with moved(sx=s):
            mark([(1.92,-1.06),(5.41,1.67),(7.43,4.86),(8.24,9.01)],.51,1.67,'trim',.21)
            panel([(6.23,5.57),(8.44,3.69),(10.37,4.26),(11.17,9.71),(9.82,11.63),(6.47,11.66),(5.74,10.13)],.81,1.56,'plate',.21,'trim')
            gem(8.79,8.16,2.01,1.36,'light' if not rich else 'accent')
            cz(8.61,9.76,12.28,1.96,'metal')
            ring((8.61,0,11.71),Z,1.98,.25,'trim')
            box(8.56,11.84,4.54,1.14,3.28,'plate',b=.23,cut=.22)
            if not rich:
                slab([(8.76,5.41),(11.56,5.59),(13.21,8.21),(14.46,12.49),(11.29,10.34),(10.74,13.87),(8.27,10.31)],1.38,'plate',b=.21,rim='trim')
                mark([(10.06,6.59),(12.07,8.67),(13.8,11.33)],.46,.78,'light')
    part('弧形系带')
    for s in (-1,1):
        for k in (-1,1):
            cable([(s*8.56,-.22,11.44+k*.53),(s*6.99,-3.81,9.91+k*.47),(s*2.11,-6.97,6.39+k*.59)],.304,'rubber' if not rich else 'plate')
    box(0,6.39,5.78,2.86,1.24,'furn',-6.79,.39,.85)
    gem(0,6.4,7.44,1.09,'accent',paired=False)
    part('防滑握柄与尾环')
    box(0,-9,5.76,13.92,3.82,'grip',b=.63,cut=1.16)
    for j in range(7):box(0,-4.68-j*1.46,5.92,.82,4.14,'plate',b=.28,cut=.31,angle=7)
    box(0,-15.53,6.51,2.24,4.43,'body',b=.37,cut=.73,rim='trim')
    ring((0,0,-17.07),Y,1.68,.47,'trim')
    gem(0,-1.46,2.06,2.11,'light')
    part('独立装饰球')
    orb(7.36,-1.39,-11.06,3.19,3.19,3.19,'gold' if rich else 'body',n=24,k=14)
    for a in (0,60,120):
        with moved(7.36,-1.39,-11.06,ry=a):ring((0,0,0),Z,3.16,.21,'trim' if rich else 'light',26,6)

def forged(profile,metal='steel',back='metal',edge='edge',flat=None):
    """Closed faceted ridge with tapered, off-centre bevels along a blade."""
    v=[];f=[];mat=[]
    n=8
    for x,hi,mid,lo,d in profile:
        assert hi>mid>lo and d>0
        ring_points=[(0,hi),(-d*.59,.79*hi+.21*mid),(-d,mid),(-d*.81,mid*.66+lo*.34),
                     (0,lo),(d*.81,mid*.66+lo*.34),(d,mid),(d*.59,.79*hi+.21*mid)]
        v.extend((x,y,z) for y,z in ring_points)
    f.append(tuple(reversed(range(n))));mat.append(back)
    for i in range(len(profile)-1):
        for j,role in enumerate((back,flat or metal,metal,edge,edge,metal,flat or metal,back)):
            a=i*n+j;b=i*n+(j+1)%n
            f.append((a,b,b+n,a+n));mat.append(role)
    f.append(tuple(range(len(v)-n,len(v))));mat.append(edge)
    send(v,f,mat,False)

def companion():
    part('配刃握柄')
    cx(-13.54,-.41,0,1.68,'grip')
    for i in range(7):
        xx=-12.74+i*1.59
        cx(xx,xx+.83,0,1.81,'body')
    ring((-14.97,0,.36),Y,2.79,.67,'plate')
    ring((-14.97,-.39,.36),Y,2.61,.16,'light')
    box(-.76,.11,2.23,7.91,3.54,'plate',b=.47,cut=.91,angle=18,rim='trim')
    gem(-.76,.22,1.93,1.49)
    part('蛇牙弯刃')
    forged([(-.31,2.11,.27,-2,.71),(3.11,2.34,.11,-2.76,.71),(7.44,2.17,-.41,-3.84,.65),
            (10.46,.21,-1.78,-4.96,.51),(12.92,-2.17,-3.41,-6.31,.37),(14.48,-6.83,-7.01,-7.39,.08)],'plate','trim','edge','body')
    mark([(.31,.18),(4.14,-.09),(7.31,-.57),(10.23,-1.96),(12.71,-3.79)],.32,.64,'light',.28)
    for k in range(4):
        slab([(1.21+k*1.54,1.74),(2.11+k*1.54,3.08),(3.41+k*1.54,1.68)],.71,'trim',b=.141)
    phase_viper(knife=True)


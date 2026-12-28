"""Additional sealed pickup and energy props for the mode appendix."""
from inlay import *


def protection_token():
    part('八角补给筒')
    lathe((0,0,0),Z,[(-9.1,4.4),(-8.1,5.4),(-6.8,5.6),(-4.8,5.21),
                       (5.1,5.21),(7,4.42),(7.85,4.26),(8.71,3.47)],'jadeglass',16,False,pi/16)
    for side in (-1,1):
        with moved(sz=side):
            cz(0,6.71,7.46,5.15,'trim',n=16,sm=False)
            cz(0,7.32,8.91,5.42,'metal',n=12,sm=False,be=.21)
            cz(0,8.5,9.54,5.02,'body',n=12,sm=False,be=.28)
            cz(0,9.38,9.91,4.22,'well',n=16)
            cz(0,9.82,10.22,3.21,'light',n=16)
            ring((0,0,9.88),Z,3.48,.19,'trim',24,7)
    part('分段护框')
    for j in range(8):
        with moved(rz=j*45):
            box(0,0,.47,15.22,.77,'metal',5.11,.16,.11)
            box(0,0,.23,13.19,.46,'light',5.49,.084,.054)
            for e in (-1,1):
                box(0,e*6.32,1.29,2.86,1.21,'body',5.14,.24,.42)
                box(0,e*6.26,.61,1.34,.43,'trim',5.74,.11,.13)
    part('悬浮护盾纹')
    back=[(-4.36,2.71),(0,4.79),(4.36,2.71),(4.11,-.31),(3.27,-2.82),(0,-5.62),(-3.27,-2.82),(-4.11,-.31)]
    panel(back,2.36,4.79,'plate',.39,'trim')
    with moved(sx=.88,sz=.87):
        panel(back,.32,6.04,'light',.087)
    with moved(sx=.78,sz=.76):
        panel(back,.24,6.27,'body',.052)
    panel([(-2.19,1.39),(0,2.71),(2.19,1.39),(1.86,.77),(0,1.74),(-1.86,.77)],.16,6.44,'trim',.04)
    gem(0,-.65,6.49,1.7,'light','plate',6)


def reinforced_drop():
    part('叠层箱体')
    box(0,0,37.5,22,20.12,'body',b=.79,cut=2.36)
    for j in range(3):
        panels(0,-5.83+5.06*j,34.76,4.83,.73,10.22,'plate',.22,.49)
        panels(0,-5.83+5.06*j,32.16,3.94,.57,10.65,'body',.13,.61)
    for j in range(4):
        with moved(y=-7.68+j*5.16):
            box(0,10.71,34.71,1.21,4.9,'plate',b=.26,cut=.31)
    part('吊环与角铁')
    for q in (-1,1):box(0,q*9.28,32,3.73,21.79,'grip',b=.28,cut=.63)
    for side in (-1,1):
        with moved(sx=side):
            box(17.48,0,3.41,22.91,21.2,'furn',b=.45,cut=1.41)
            for e in (-1,1):
                with moved(sz=e):
                    box(16.81,9.41,5.48,4.11,22.9,'metal',b=.34,cut=.96)
                    panels(16.81,9.46,4.04,2.47,.51,11.53,'trim',.12,.43)
                    screws([(15.72,9.5),(17.95,9.5)],11.82,.42)
            cy(18.22,6.58,-3.83,3.83,1.69,'steel')
            ring((19.42,0,5.36),X,2.81,.63,'metal',24,8,scale=(1.51,.92))
    part('捆带与搭扣')
    for side in (-1,1):
        with moved(sx=side):
            box(10.71,.11,3.51,23.88,22.77,'rubber',b=.31,cut=.77)
            panels(10.71,-.02,2.61,23.26,.31,11.39,'furn',.107,.41)
            for j in range(11):
                panels(10.71,j*1.96-9.81,2.39,.31,.17,11.59,'plate',.061,.095,11)
            panels(10.71,3.89,4.27,5.71,.74,11.72,'steel',.23,.68)
            panels(10.71,3.96,3.12,3.81,.46,12.09,'plate',.14,.34)
            panels(10.71,4.42,2.28,1.85,.39,12.41,'accent',.11,.26)
            screws([(10.7,2.81)],12.43,.46)
    part('补给标章')
    panels(0,.2,16.21,12.42,1.63,11.22,'metal',.48,1.36)
    panels(0,.27,15.23,11.39,.39,12.11,'plate',.14,1.28)
    insignia(0,1.73,12.4,2.75,'wing')
    gem(0,1.73,12.84,1.15,'light','metal',6)
    for j in range(5):panels(-4.24+2.12*j,-3.71,1.17,1.36,.25,12.42,'accent',.09,.19,-22)
    seal(.05,-8.81,11.04,1.56)


def melee_cache():
    part('拱顶套箱')
    box(0,-3.04,35.2,10.21,14.9,'body',b=.73,cut=1.16)
    # Curved lid sits along the X axis.
    lathe((0,0,2.06),X,[(-17.7,7.21),(-17.07,7.7),(17.07,7.7),(17.7,7.21)],'plate',24,True,scale=(1,.82))
    for z in (-6.86,1.61):box(0,z,36.7,1.48,16.01,'metal',b=.32,cut=.46)
    for side in (-1,1):
        with moved(sx=side):
            box(17.24,-2.67,2.19,10.82,16.13,'furn',b=.49,cut=.91)
            box(15.69,-7.42,5.9,3.63,16.39,'trim',b=.51,cut=.74)
    part('环箍与斜纹')
    for side in (-1,1):
        with moved(sx=side):
            for x in (11.2,16.51):
                lathe((0,0,2.07),X,[(x-1.24,7.72),(x-1,8.34),(x+1,8.34),(x+1.24,7.72)],'trim',24,True,scale=(1,.82))
                box(x,-2.79,2.13,10.28,16.48,'trim',b=.27,cut=.47)
                panels(x,-2.74,1.53,9.89,.36,8.29,'plate',.12,.24)
                screws([(x,-5.36),(x,.45)],8.46,.39,'trim')
                screws([(x,3.41)],8.16,.39,'trim')
            for j in range(3):
                panels(6.21+j*1.17,-3.13,.63,3.91,.36,7.52,'accent',.11,.146,-12)
            cy(13.94,.07,-9.28,9.28,.76,'metal',n=12,sm=False)
            for a in (-1,1):
                ring((13.94,a*8.92,-1.64),Y,1.74,.33,'trim',24,7)
    part('交刃浮雕')
    for a in (-1,1):
        cy(0,0,a*6.04,a*8.56,5.43,'metal',12,.19,sm=False)
        cy(0,0,a*8.47,a*8.83,4.94,'body',24,.11)
        ring((0,a*8.76,0),Y,4.69,.22,'trim',28,7)
    for side in (-1,1):
        with moved(ry=side*45):
            y=8.99+.067*side
            panel([(-.46,-1.81),(.46,-1.81),(.46,2.86),(0,4.29),(-.46,2.86)],.19,y,'edge',.051)
            panels(0,-1.71,2.64,.48,.23,y+.072,'trim',.072,.21)
            panels(0,-2.79,.69,1.83,.19,y,'plate',.075,.12)
            gem(0,-3.73,y,.56,'accent','trim',6)
    gem(0,0,9.23,.93,'light','trim',8)


def field_tin():
    part('翻盖箱身')
    box(0,-.94,27.11,16.12,12.33,'body',b=.53,cut=1.45)
    box(0,-8.31,27.58,1.11,12.61,'plate',b=.23,cut=.376)
    box(0,6.93,28.16,3.18,13.23,'plate',b=.31,cut=.55)
    box(0,5.61,28.34,.73,13.38,'grip',b=.16,cut=.24)
    for side in (-1,1):
        with moved(sx=side):
            panels(10.74,-1.19,2.31,11.87,.34,6.24,'plate',.12,.53)
            panels(10.74,-1.19,1.49,11.11,.22,6.42,'body',.071,.46)
            box(13.77,4.81,1.43,4.83,8.31,'metal',b=.22,cut=.49)
            cy(14.03,5.76,-4.69,4.69,.71,'steel',n=16)
            box(14.23,2.59,1.21,3.71,5.92,'plate',b=.29,cut=.42)
            cy(14.16,1.39,-3.62,3.62,.56,'grip',n=16)
    part('框式提梁')
    for side in (-1,1):
        with moved(sx=side):
            cy(6.89,8.54,-1.69,1.69,1.11,'furn')
            rod((6.89,0,8.52),(5.86,0,11.71),.489,'metal')
    cx(-6.28,6.28,11.71,.52,'metal')
    cx(-4.31,4.31,11.71,.87,'grip')
    for x in range(-3,4):cx(x-.13,x+.13,11.71,.91,'rubber')
    part('箱面标识')
    panels(0,-1.22,16.28,10.61,.38,6.17,'plate',.11,.92)
    panels(0,-1.22,15.41,9.87,.17,6.41,'furn',.064,.46)
    for i in range(3):
        z=.96-i*2.16
        panel([(-3.71,z-.77),(2.45,z-.77),(4.55,z),(2.45,z+.77),(-3.71,z+.77)],.19,6.57,'accent',.063)
        panels(-4.44,z,.78,1.64,.17,6.56,'trim',.066,.15)
    for i in (-1,1):
        screws([(6.74*i,2.64),(6.74*i,-5.06)],6.49,.31)
    seal(-8.61,7,6.71,1.24)


def power_frame():
    dual=flag('twin')
    span=7.8 if dual else 6.31
    part('动力芯体')
    for x in ([-3.51,3.51] if dual else [0]):
        radius=3.11 if dual else 4.44
        with moved(x=x):
            lathe((0,0,0),Z,[(-11.73,radius*.71),(-9.61,radius),(.33,radius),
                               (10.04,radius),(11.38,radius*.77)],'plate',16,False,pi/16)
            for j in range(8):
                z=-7.62+j*2.16
                cz(0,z,z+1.84,radius+.19,'light' if j<7 else 'metal',n=16,be=.21)
                cz(0,z-.19,z+.11,radius+.41,'steel',n=16)
            for i in range(4):
                with moved(rz=45+i*90):
                    box(0,.01,.47,21.49,.57,'plate',radius+.29,.12,.15)
    part('侧舷护板')
    for side in (-1,1):
        with moved(sx=side):
            box(span,.01,2.59,23.81,7.52,'metal',b=.38,cut=1.04)
            panels(span,.01,1.71,20.48,.49,3.81,'body',.17,.69)
            for z in (-6.93,-5.37,5.37,6.93):
                panels(span,z,1.49,.64,.21,4.16,'trim',.08,.18,17)
            screws([(span,-8.67),(span,8.67)],4.05,.51)
            box(span+.36,-.02,2.32,8.91,6.6,'body',b=.39,cut=1.32)
    part('上下护盖')
    for e in (-1,1):
        with moved(sz=e):
            box(0,10.88,span*2+2.77,4.16,10.67,'body',b=.58,cut=1.57)
            box(0,12.89,span*2-.13,1.51,9.31,'metal',b=.29,cut=.46)
            panels(0,10.91,span*2-.28,2.34,.66,5.24,'furn',.28,.726)
            for i in range(5):
                panels(i*1.72-3.44,10.91,.97,1.56,.34,5.72,'light' if i<4 else 'trim',.13,.26,-14)
            for x in (-4.31,4.31):
                cz(x,13,14.21,1.77,'trim',n=12,sm=False)
                cz(x,14.08,14.58,1.36,'well',n=12,sm=False)
    part('能源徽记')
    panels(0,-.03,span*2+1,4.73,2.31,4.26,'body',.31,1)
    for e in (-1,1):
        cy(0,-.21,4.73*e,5.99*e,4.56,'metal',8,.23,sm=False)
        cy(0,-.21,5.81*e,6.24*e,4.14,'plate',24,.13)
        ring((0,6.27*e,-.21),Y,3.63,.24,'light',28,8)
        if dual:
            for x in (-.73,.73):
                box(x,-.21,.83,4.17,.34,'trim',6.34*e,.12,.21)
        else:
            with moved(sy=e):
                seal(0,7.47,4.67,1.22)
    if not dual:insignia(0,-.21,6.27,2.36,'bolt')


def pickup():
    builders={'fielddrop':reinforced_drop,'meleecrate':melee_cache,'recharge':power_frame,
              'fieldtin':field_tin,'ward':protection_token,'nova_lens':ray_sculpture,
              'aegis':energy_carapace,'station':energy_station}
    builders[shape()]()


def ray_sculpture():
    """A floating amethyst focus, articulated shell petals and a static filament."""
    part('棱镜尾锥')
    lathe((0,0,0),X,[(-25,.62),(-23.7,1.78),(-16.8,4.14),(-15.7,4.98),
          (-13.1,5.22),(-11.67,4.25),(-9.18,2.67)],'body',10,False,pi/10,
          bands=['trim','body','plate','trim','furn','metal'])
    for i in range(5):
        with moved(rx=i*72):
            slab([(-26.5,2.17),(-18.71,5.31),(-14.8,5.56),
                  (-16.51,3.61),(-22.79,1.45)],1.27,'body',b=.22,rim='trim')
            slab([(-23.6,2.84),(-18.8,4.75),(-17.41,4.77),(-19.39,4.1)],1.39,'light',b=.093)
    part('悬浮晶核')
    orb(-6.88,0,0,6.5,5.82,5.82,'purple',12,8,False)
    for t in range(3):
        with moved(-6.88,0,0,ry=-19+t*19,rz=14-t*14):
            ring((0,0,0),X,6.13,.28 if t==1 else .20,'trim' if t==1 else 'light',36,7)
    for side in (-1,1):
        with moved(sy=side):
            cy(-6.88,0,-6.01,-5,2.81,'plate',12,.12,sm=False)
            ring((-6.88,-6.19,0),Y,2.55,.24,'trim',24,8)
            orb(-6.88,-6.22,0,2.31,.84,2.31,'light',14,8,False)
            orb(-6.88,-7.04,0,.41,.28,1.87,'well',10,8,False)
    part('四瓣弧翼')
    for j in range(4):
        with moved(rx=45+j*90):
            top=10.46 if j%2 else 9.25
            slab([(-16.54,3.42),(-13.73,6.61),(-5.17,top),(1.49,top-.53),(9.06,5.64),
                  (11.93,2.91),(4.06,6.32),(-4.2,6.58),(-10.32,4.79),(-13.71,2.41)],
                  2.54,'body',b=.35,rim='trim')
            panel([(-13.42,5.27),(-5.43,top-.83),(1.44,top-1.26),
                   (6.81,6.34),(1.01,top-2.08),(-5.31,top-1.56)],.25,1.31,'accent',.07,'light')
            gem(-9,top-3.27,1.36,.82,'light','trim')
            slab([(-15.7,5.64),(-16.18,7.73),(-12.56,7.32),(-8.73,8.43),(-12.18,5.83)],
                 1.7,'plate',b=.18,rim='trim')
            mark([(-13.77,3.88),(-10.88,6.01),(-5.84,7.67)],.2,1.47,'light',.14)
    part('星环')
    for x,r in [(1.7,4.65),(4.35,3.24),(6.53,2.43)]:
        ring((x,0,0),X,r,.34,'trim',32,8)
        ring((x+.29,0,0),X,r-.16,.14,'glow_purple',32,6)
        for j in range(6):
            with moved(rx=j*60+8*x):
                box(x,r,.96,1.09,.76,'plate',b=.135,cut=.24)
    part('射线 · 静态光带')
    lathe((0,0,0),X,[(-2.7,1.97),(2.1,2.48),(6.26,.84),(19.72,.51),(28,.12)],'light',10,False)
    for j in range(3):
        with moved(rx=j*120):
            pts=[]
            for i in range(25):
                x=-1.2+i
                radius=3.42-.115*i
                a=i*.33
                pts.append((x,radius*cos(a),radius*sin(a)))
            for i,(p,q) in enumerate(zip(pts,pts[1:])):
                rod(p,q,.28-.006*i,'glow_purple' if j<2 else 'light',7,0,.275-.006*i)
    part('漂浮碎晶')
    for j in range(13):
        with moved(rx=137*j):
            x=11.8+j*1.07
            z=4.63-.14*j+.94*sin(j*7.42)
            slab([(x-1.42,z),(x-.27,z+.54),(x+1.5,z-.14),(x,z-.53)],
                 .43,'accent' if j%2 else 'light',b=.125,rim='trim')


def energy_carapace():
    """A freestanding dodecahedral lattice with twelve armoured rosettes."""
    import itertools
    golden=(1+sqrt(5))/2
    pts=[A(a) for i in (-1,1) for j in (-golden,golden) for a in [(0,i,j),(i,j,0),(j,0,i)]]
    edges=[(a,b) for a,b in itertools.combinations(range(12),2) if (pts[a]-pts[b]).length<2.05]
    assert len(edges)==30
    def tip(i,j):
        return (pts[i]*.71+pts[j]*.29).normalized()*14.2
    part('壳片连接棱')
    with moved(ry=-12,rz=8):
        for i,j in edges:
            a=tip(i,j);b=tip(j,i)
            rod(a,b,.42,'trim',8,.074)
            rod(.77*a+.23*b,.23*a+.77*b,.55,'light',8,.072)
        for i,u in enumerate(pts):
            v=[tip(i,k) for k in range(12) if (i,k) in edges or (k,i) in edges]
            axis=u.normalized()
            _,p,q=basis(axis)
            v.sort(key=lambda point:atan2(point.dot(p),point.dot(q)))
            center=axis*13.25
            part('壳片连接棱')
            for j,a in enumerate(v):
                b=v[(j+1)%5]
                rod(a,b,.43,'plate',9,.08)
                orb(*a,.62,.62,.62,'trim',10,6,False)
                rod(a.lerp(center,.16),center,.34,'accent',7,.06)
            part('五角晶甲')
            lathe(center,axis,[(-1.31,1.89),(-.41,3.42),(.37,3.34),(.97,2.14),(1.32,.94)],
                  'body',5,False,pi/5,bands=['furn','plate','trim','body'])
            ring(center+axis*1.08,axis,1.61,.14,'light',15,6)
            rod(center+axis*1.27,center+axis*1.82,1.08,'light',5,.08,.43,False)
    part('脉冲球')
    orb(0,0,0,6.82,6.82,6.82,'purple',10,8,False)
    for j in range(3):
        with moved(ry=j*60,rz=9*j):
            ring((0,0,0),Z,7.22+.44*j,.26,'glow_purple',32,7)
            for k in range(5):
                with moved(rz=72*k+18*j):
                    slab([(6.16,0),(8.06,1.28),(9.84,.05),(8.21,-1.21)],
                         .72,'light',b=.16,rim='edge')
    part('漂浮光圈')
    with moved(rx=-18,ry=16):
        ring((0,0,0),Z,16.57,.14,'light',56,7)
        for i in range(10):
            with moved(rz=i*36):
                slab([(15.31,.09),(16.58,1.84),(17.72,.04),(16.52,-1.87)],
                     .92,'plate',b=.23,rim='trim')
                gem(16.56,0,.5,.85,'glow_purple','edge')


def energy_station():
    part('四角底座')
    lathe((0,0,0),Z,[(-17.8,13),(-16.6,15.3),(-14.68,15.3),(-13.72,13.26),
         (-11.94,12.17),(-10.41,10.33)],'plate',12,False,pi/12,bands=['rubber','body','trim','plate','metal'])
    for i in range(4):
        with moved(rz=90*i+45):
            box(0,-14.63,6.31,6.52,5.44,'metal',13.1,.61,1.23)
            box(0,-14.9,5.61,5.73,5.21,'body',13.83,.44,.83)
            box(0,-16.86,5.71,2.32,5.48,'furn',13.67,.32,.43)
            for j in (-1,0,1):
                box(1.3*j,-14.14,.78,1.96,.48,'light',16.42,.17,.21,16)
    part('独立能源柱')
    for q in (-1,1):
        with moved(sz=q):
            cz(0,8.04,10.14,7.41,'metal',n=16,be=.34,sm=False)
            cz(0,9.41,11.19,9.21,'trim',n=12,be=.31,sm=False)
            cz(0,10.84,12.04,9.77,'furn',n=16,be=.19,sm=False)
            ring((0,0,8.41),Z,7.58,.24,'light',24,7)
    lathe((0,0,0),Z,[(-8.71,6.31),(-6.59,5.84),(-1.16,4.96),
         (1.16,4.96),(6.59,5.84),(8.71,6.31)],'lens',18,True)
    for j in range(10):
        with moved(rz=36*j):
            cz(5.29,-8.86,8.86,.63,'light',n=9)
            cz(6.41,-8.24,8.24,.24,'chrome',n=8)
    for j in (-1,0,1):ring((0,0,4.57*j),Z,6.76,.21,'line',32,6)
    part('侧翼支架')
    for j in range(4):
        with moved(rz=90*j+45):
            slab([(7.51,-12.61),(13.48,-12.61),(13.81,-6.46),(12.39,-3.21),
                  (12.39,5.77),(11.26,8.58),(11.16,13.84),(8.54,15.37),
                  (7.73,12.04),(8.29,7.61),(9.64,5.01),(9.64,-6.27),(7.71,-8.31)],
                  3.24,'body',b=.43,rim='plate')
            mark([(11.67,-10.4),(10.62,-6.61),(10.64,5.32),(9.33,9.24)],.36,1.67,'teal',.21)
            box(12.4,.43,.73,7.68,2.03,'plate',b=.15,cut=.34)
            box(12.78,.44,.26,6.83,.74,'light',b=.082,cut=.11)
            gem(10.16,-10.16,1.74,1.34,'trim','metal',8)
    part('任务指示器')
    cz(0,11.67,13.91,9.84,'body',n=16,be=.34,sm=False)
    cz(0,13.68,14.54,8.3,'plate',n=16,be=.18,sm=False)
    cz(0,14.26,14.59,6.31,'well',n=16,be=.12)
    ring((0,0,14.59),Z,5.37,.24,'line',32,7)
    cz(0,14.49,14.76,3.82,'light',n=20)
    for j in range(12):
        with moved(rz=j*30):box(6.99,14.56,1.14,.34,.81,'trim',b=.083,cut=.113)
    for j in (0,1):
        with moved(z=17.63+j*2.9):
            panel([(-4.27,1.46),(0,-1.24),(4.27,1.46),(4.27,-.12),(0,-2.88),(-4.27,-.12)],
                  .39,.22,'light' if j else 'teal',.097,'trim')
    part('下缘铭牌')
    seal(0,-14.76,14.91,1.48)


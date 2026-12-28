"""Mode-only equipment, supplies, wearable gear and personal accessories.
The cases are sealed props. Readouts and buttons are purely decorative."""
from throwables import *
from mode_items import pickup

def plus(x,z,y,r,ma='white'):
    with moved(x,-y,z,sx=r,sz=r):
        box(0,0,2,.64,.21,ma,b=.073,cut=.088)
        box(0,0,.64,2,.23,ma,b=.079,cut=.088)

def readout(x,z,y,s=1,m='line',text='16'):
    segments={'0':'abcdef','1':'bc','2':'abged','3':'abcdg','4':'fgbc','5':'afgcd','6':'afedcg','7':'abc','8':'abcdefg','9':'abfgdc','-':'g'}
    lines={'a':((0,1),(.58,1)),'b':((.6,.98),(.6,.52)),'c':((.6,.49),(.6,0)),'d':((0,0),(.58,0)),'e':((0,.48),(0,.02)),'f':((0,.98),(0,.51)),'g':((0,.5),(.58,.5))}
    with moved(x,-y,z,sx=s,sz=s):
        for j,c in enumerate(text):
            with moved(j*.86-.43*len(text)+.14,0,-.5):
                for k in segments[c]:blade_line(*lines[k],.094,.09,m,edge=.023)

def equipment():
    s=shape()
    if s in ('fielddrop','meleecrate','recharge','fieldtin','ward','nova_lens','aegis','station'):return pickup()
    if s in ('case','kit'):return supplies()
    if s in ('launcher','pod','cannon'):return heavy()
    if s in ('scanner','bonus','cell'):return instruments()
    if s=='pliers':return snips()
    if s=='rim':return magazines()
    if s=='pouch':return bag()
    if s=='helmet':return helmet()
    if s=='vest':return vest()
    if s=='wings':return wings()
    if s=='flag':return standard()
    if s=='charm':return trinket()
    if s=='egg':return nest()
    if s=='chick':return hatchling()
    if s=='shield':return shield()
    raise KeyError(s)

def case_body(w,h,d,handhold=True):
    part('箱体与金属包角')
    box(0,0,w,h,d,'body',b=.67,cut=1.73)
    panels(0,0,w-1.41,h-1.33,.71,d/2,'plate',.24,1.33)
    panels(0,0,w-3.11,h-3.06,.39,d/2+.41,'body',.14,.87)
    for side in (-1,1):
        with moved(sx=side):
            box(w/2-.43,0,1.53,h-3.21,d+.57,'furn',b=.27,cut=.46)
            for t in (-1,1):
                with moved(sz=t):
                    box(w/2-2.11,h/2-1.83,4.57,4.09,d+1.17,'metal',b=.51,cut=1.17)
                    panels(w/2-2.11,h/2-1.91,3.19,2.76,.23,d/2+.61,'grip',.084,.61)
                    screws([(w/2-2.23,h/2-1.93)],d/2+.77,.51)
            box(w*.29,h/2-.29,3.11,2.81,d+.91,'black',b=.39,cut=.66)
            panels(w*.29,h/2-.71,2.34,3.41,.47,d/2+.59,'metal',.13,.21)
            panels(w*.29,h/2-.34,1.61,1.11,.29,d/2+.91,'trim',.086,.19)
            cx(.24*w,.36*w,h/2+.93,.73,'steel')
    if handhold:
        part('提手')
        with moved(z=h/2):
            slab([(-7.41,-1.03),(-7.41,3.69),(-6.07,4.83),(6.07,4.83),(7.41,3.69),(7.41,-1.03),(5.36,-.91),(5.36,2.69),(-5.36,2.69),(-5.36,-.91)],3.81,'metal',b=.41)
            box(0,3.87,9.04,2.74,4.11,'grip',b=.57,cut=.74)
            for k in range(6):box(-3.51+1.43*k,3.86,.67,2.91,4.19,'rubber',b=.27,cut=.63)

def supplies():
    if shape()=='case':
        case_body(30.13,21.67,8.07,False)
        part('任务道具面板')
        box(.13,-.03,18.51,14.17,1.99,'metal',-5.26,.43,1.14)
        box(.11,.02,17.31,12.91,.71,'black',-6.26,.21,.73)
        for x in (-10.57,10.57):
            box(x,0,3.41,20.89,10.71,'cloth',b=.38,cut=1.07)
            box(x,-.29,3.91,6.21,1.46,'grip',-5.64,.26,.53)
            for k in (-1,1):
                box(x,k*1.97,3.67,.64,.43,'steel',-6.51,.14,.23)
            cy(x,0,-6.57,-6.31,.63,'trim')
        # Fictional objective indicator. No wiring, timer or interior.
        box(-.01,3.29,14.13,4.19,.53,'well',-6.68,.19,.53)
        for i in range(10):
            box(-5.61+i*1.26,3.36,.76,1.96,.19,'light' if i<6 else 'dim',-7.01,.073,.31,angle=-11)
        slab([(-4.16,-4.87),(0,1.01),(4.16,-4.87)],.51,'yellow',-6.71,.091)
        box(0,-2.07,.57,2.37,.16,'black',-7.03,.049,.17)
        cy(0,-4.11,-7.14,-6.99,.37,'black')
        for x in (-6.33,6.33):
            for z in (-.57,-2.47,-4.41):
                cy(x,z,-7.31,-6.41,.67,'metal',n=12)
                cy(x,z,-7.41,-7.29,.38,'light' if z< -3 else 'accent',n=12,be=.031)
        seal(0,-8.76,4.64,1.24)
        return
    med=flag('medic')
    case_body(29.64 if med else 36,19.79,12.39 if med else 16.34,med)
    if med:
        part('医疗标识')
        cy(0,0,-7.36,7.36,6.77,'ivory',n=32,be=.17)
        for side in (-1,1):
            with moved(sy=side):plus(0,0,7.44,4.61,'red')
        for k in (-1,1):
            x=9.99*k
            box(x,-1.36,2.19,15.61,14.61,'white',b=.29,cut=.47)
            for j in range(3):panels(x,-4.81+j*1.49,2.04,.77,.21,7.38,'red',.084,.31)
    else:
        part('补给标识')
        box(0,9.21,36.83,3.11,17.61,'plate',b=.39,cut=.54)
        for k in (-1,1):
            with moved(sx=k):
                box(11.31,.21,2.29,20.89,18.04,'metal',b=.31,cut=.59)
                panels(11.31,-.84,2.91,5.11,.81,9.14,'plate',.26,.61)
                panels(11.31,-.18,1.61,2.37,.31,9.66,'grip',.11,.37)
                ring((18.37,0,3.07),X,3.44,.59,'metal',24,6,scale=(1.56,.89))
        for i in range(3):
            with moved(-4.53+i*4.47,-8.91,-.06,s=.83):
                slab([(-1.36,-4.71),(-1.36,2.34),(0,5.69),(1.36,2.34),(1.36,-4.71)],.73,'brass',b=.27)
                box(0,-5.31,3.31,.91,.83,'gold',b=.17,cut=.21)
        for z in (-6.61,6.21):panels(0,z,15.78,.41,.29,8.84,'trim',.09,.17)
        seal(0,-7.77,8.84,.86)

def heavy():
    sh=shape()
    if sh=='launcher':
        butt(-7.47,5.67,'frame',24.46,'furn',1.09)
        grip(-1.84,.54,1.09,'board')
        guard(-1.39,.31,1.01,1.13)
        part('回转罩体')
        box(.31,4.54,17.07,9.74,6.61,'body',b=.57,cut=1.7)
        box(16.61,12.09,40.81,4.79,5.61,'plate',b=.33,cut=.93)
        motif(-1.66,4.08,11.33,6.78,3.36)
        rail(2.44,30.71,14.34,step=1.63)
        scope(8.41,15.21,1.27,'dot')
        part('轮形组件')
        cx(6.77,26.67,1.67,10.06,'body',n=24)
        for j in range(6):
            with moved(z=1.67,rx=j*60):
                cx(7.87,25.43,7.81,3.67,'plate',n=14)
                box(15.89,11.47,12.07,.57,2.51,'metal',b=.23,cut=.26)
                box(16.04,11.81,8.23,.23,.97,'light',b=.09,cut=.11)
                cx(24.43,26.81,7.81,3.16,'metal')
                cx(26.71,27.01,7.81,2.31,'well')
        for a in (6.31,23.93):cx(a,a+1.37,1.67,11.51,'metal',n=24)
        part('前端管套')
        cx(20.07,48.41,8.11,3.73,'metal',n=24)
        box(32.97,7.67,9.11,12.31,9.81,'body',b=.81,cut=1.96)
        vents(30.27,7.46,3,2.61,1.34,6.51,4.96,'well',-17)
        muzzle(44.61,8.11,7.63,4.17,'slot','plate')
        grip(34.71,1.67,.91,'cut',slope=.61)
        seal(20.61,12.68,2.91,1.11)
    elif sh=='cannon':
        part('高能炮外壳')
        cx(-27.11,12.51,0,10.64,'plate',n=12,sm=False)
        box(-12.44,0,24.71,22.77,22.77,'body',b=1.73,cut=4.77)
        panels(-12.43,0,21.19,15.74,2.21,11.41,'plate',.81,2.91)
        reactor(-12.07,.11,12.63,7.17)
        vents(-3.63,.34,3,1.97,.87,10.81,12.71,'light',-17)
        part('晶体与环架')
        cx(8.11,44.01,0,4.89,'light',n=24)
        for j in range(6):
            a=9.16+j*5.13
            cx(a,a+2.63,0,8.66,'metal',n=12,sm=False)
            cx(a+.67,a+2.09,0,8.91,'body',n=12,sm=False)
        for j in range(4):
            with moved(rx=j*90):
                box(22.41,9.04,45.63,2.71,4.73,'plate',b=.57,cut=1.17)
                box(23.77,10.44,30.81,.69,1.77,'trim',b=.27,cut=.33)
                slab([(31.17,7.11),(46.81,6.71),(58.47,9.63),(47.01,13),(41.37,11.17)],4.14,'body',b=.49,rim='trim')
        cx(37.56,47.23,0,8.81,'body',n=16,sm=False)
        cx(47.14,47.61,0,6.31,'well')
        cx(47.49,47.91,0,3.69,'light')
        ring((48,0,0),X,4.89,.36,'trim')
        box(-16.91,-13.37,14.71,5.87,15.87,'metal',b=.67,cut=1.07)
    else:
        boss=flag('tyrant')
        part('安装臂与外甲')
        box(-16.17,-12.13,25.11,9.67,18.67,'metal',b=1,cut=1.8)
        cy(-17,-12.31,-10.31,10.31,4.51,'plate',n=12,sm=False)
        gem(-17,-12.31,10.49,2.71)
        box(-5.16,0,43.41,25.36,26.37,'body',b=1.91,cut=4.54,rim='trim')
        panels(-5.27,0,39.77,21.83,1.76,13.37,'plate',.72,3.44)
        vents(-19.41,.11,5,3.51,2.07,13.64,14.37,'well',-18)
        motif(6.24,1.84,12.33,9.76,14.33)
        for x in (-21.11,10.41):
            box(x,11.47,4.77,6.14,27.34,'metal',b=.71,cut=1.73)
        seal(6.37,-6.87,14.29,1.53)
        part('并列前端')
        for i in range(2 if boss else 4):
            y=(-1)**i*6.33
            z=0 if boss else 6.31*(-1 if i>1 else 1)
            with moved(13.11,y,z):
                if boss:box(8.31,0,19.77,17.71,12.36,'plate',b=.96,cut=2.71)
                cx(-1.36,14.23,0,5.81,'metal',n=16,sm=False)
                cx(7.41,13.16,0,6.07,'body',n=16,sm=False)
                cx(13.41,14.86,0,5.31,'trim')
                cx(14.84,15.11,0,4.77,'well')
                if boss:
                    orb(15.06,0,0,4.51,4.13,4.13,'light',n=16,k=10)
                    ring((15.31,0,0),X,4.23,.47,'black')
                else:
                    cx(15.03,15.31,0,3.06,'plate',n=10)
                    cx(15.27,15.56,0,1.67,'accent',n=10)
        if boss:
            fins(-17.41,8.97,35.67,10.43,14.41,4)
            reactor(-9.71,-1.04,14.51,6.39)


def instruments():
    if shape()=='cell':
        if flag('serum'):
            part('透明外瓶与护盖')
            lathe((0,0,0),Z,[(-8.43,2.61),(-7.83,3.03),(-6.11,3.11),(3.46,3.11),(5.17,2.31),(5.61,1.77),(8.01,1.77)],'jadeglass',24)
            cz(0,-7.76,2.57,2.99,'light')
            for k in range(6):
                with moved(rz=k*60):
                    box(0,-1.33,.51,11.03,.47,'steel',3.11,.19,.23)
            cz(0,-8.67,-6.39,3.49,'metal',n=14,sm=False)
            cz(0,3.34,5.19,3.49,'metal',n=14,sm=False)
            cz(0,5.21,8.97,2.23,'white',n=16)
            for z in (5.41,7.73):cz(0,z,z+.69,2.37,'body')
            cz(0,8.91,9.44,1.63,'rubber')
            part('标签')
            cz(0,-3.61,1.76,3.34,'ivory')
            cy(0,-1.11,-3.56,-2.94,2.47,'body')
            plus(0,-1.19,3.59,1.79)
            ring((0,-3.57,-1.11),Y,2.21,.13,'trim')
        else:
            part('探测仪电池外观')
            box(0,-.39,12.43,16.11,5.34,'body',b=.47,cut=1.19)
            for a in (-1,1):
                with moved(sx=a):
                    box(5.99,-.61,1.43,14.46,5.63,'rubber',b=.33,cut=.54)
                    cz(3.44,7.91,10.04,1.43,'metal',n=14)
                    cz(3.44,9.41,10.13,1.61,'brass',n=14)
            box(0,7.21,12.77,2.31,5.83,'plate',b=.36,cut=.46)
            panels(0,-.46,9.87,11.74,.41,2.71,'metal',.17,.84)
            panels(0,-.46,8.51,10.44,.34,2.99,'well',.13,.71)
            insignia(0,.81,3.19,3.21,'bolt')
            for k in range(4):panels(-2.79+1.83*k,-3.81,1.21,1.21,.31,3.31,'light' if k<3 else 'plate',.09,.17)
            seal(0,-7.11,2.77,1.09)
        return
    if shape()=='bonus':
        fast=flag('sprint')
        part('模式奖励板')
        slab(regular(0,0,9.21,6,phase=pi/6),4.13,'plate',b=.57,rim='trim')
        panel(regular(0,0,8.29,6,phase=pi/6),.67,2.17,'body',.28)
        cy(0,0,-2.77,2.77,6.49,'well',n=28)
        for j in (-1,1):
            with moved(sy=j):
                ring((0,-2.83,0),Y,6.11,.26,'accent')
                if fast:
                    for i in range(2):
                        with moved(-3.61+i*3.97,-2.93,0):
                            slab([(-1.01,4.16),(1.34,4.16),(4.09,.31),(1.21,-4.04),(-1.21,-4.04),(1.77,.29)],.57,'light',b=.21)
                else:
                    orb(0,-3.03,.86,3.39,1.73,3.58,'light',n=18,k=14)
                    box(0,-2.41,3.87,2.33,1.31,'light',-3.09,.41,.67)
                    for a in (-1,1):
                        orb(a*1.49,-4.56,.93,.81,.53,1.04,'well')
                        mark([(a*2.71,3.13),(a*4.39,4.81),(a*3.31,4.81)],.49,3.01,'trim',.41)
        return
    heat=flag('heat')
    part('手持仪器外壳')
    box(0,0,16.31,21.11,5.13,'furn',b=.74,cut=1.61)
    box(0,2.11,15.41,16.16,5.76,'body',b=.54,cut=1.13)
    for j in (-1,1):
        with moved(sx=j):
            box(7.31,.51,2.17,18.51,6.19,'metal',b=.49,cut=1.06)
            for i in range(7):
                box(7.69,-7.34+i*2.41,2.29,1.23,6.47,'grip',b=.39,cut=.44)
            if j==1 or heat:
                cz(5.39,9.71,13.31,1.43,'metal')
                cz(5.39,11.76,14.31,1.09,'trim')
                cz(5.39,13.91,21.49 if heat else 24.31,.71,'rubber')
                cz(5.39,19.77 if heat else 22.59,21.61 if heat else 24.51,.81,'plate')
    part('刻度与屏显')
    box(0,2.36,13.19,14.16,1.04,'metal',-3.19,.31,.77)
    box(0,2.27,12.27,12.41,.84,'well',-3.73,.29,.47)
    if heat:
        for j in range(8):
            x=-4.81+j*1.37
            h=2.07+sin(j*3.41)**2*5.17
            box(x,h/2-2.43,.87,h,.17,'light' if j%3 else 'accent',-4.26,.061,.13)
        for i in range(3):
            box(-3.07+3.21*i,6.47,2.41,.47,.31,'accent',-4.22,.047,.19)
        seal(0,-5.57,3.01,.81)
    else:
        for j in range(4):
            ring((0,-4.19,2.41),Y,1.31+j*1.28,.057,'teal',36,6)
        for a in range(12):
            with moved(z=2.41,ry=a*30):
                box(0,5.01,.11,.57,.12,'accent',-4.31,.037)
        for a in range(4):
            with moved(z=2.41,ry=a*45):
                box(0,0,.087,10.44,.11,'teal',-4.27,.027)
        blade_line((0,2.41),(3.73,5.74),.23,.16,'light',-4.39)
        for x,z in ((2.77,4.87),(-2.64,1.63),(1.07,1.21)):
            cy(x,z,-4.61,-4.34,.34,'light',n=12)
            ring((x,-4.46,z),Y,.66,.054,'accent',18,6)
    part('旋钮与指示窗')
    for x in (-4.74,4.74):
        cy(x,-7.33,-3.61,-2.39,1.63,'metal',n=16,sm=False)
        cy(x,-7.33,-3.96,-3.53,1.26,'rubber')
        box(x,-6.94,.26,1.16,.18,'white',-3.96,.067,.11,angle=-33)
    box(0,-7.53,5.57,3.43,1.13,'well',-2.73,.33,.37)
    readout(0,-7.51,3.31,1.91,'light')
    ring((-4.31,0,-10.91),Y,1.47,.31,'steel',18,6)
    if heat:grip(1.89,-10.27,.89,'cut','grip',2.49)

def snips():
    part('钳身')
    for s in (-1,1):
        with moved(sx=s,y=s*.66):
            slab([(-1.16,9.71),(-3.24,9.93),(-3.34,5.61),(-4.37,2.59),(-3.37,1.36),(-4.11,-.36),(-2.76,-2.07),(2.11,-5.71),(3.41,-14.47),(5.67,-14.21),(5.11,-5.31),(1.73,-1.37),(1.63,1.63),(-1.36,2.74),(-1.91,5.54)],2.01,'metal',b=.24,rim='steel')
            for j in range(6):
                box(-1.53,6.21+j*.57,1.44,.31,2.21,'edge',b=.093,cut=.117,angle=-8)
            slab([(1.46,-4.31),(4.49,-3.71),(6.13,-7.19),(7.87,-15.71),(7.17,-20.33),(4.83,-20.91),(4.19,-14.49),(3.16,-8.71)],3.87,'body',b=.54)
            slab([(3.01,-5.31),(5.11,-6.19),(7.16,-15.31),(6.73,-18.11),(5.61,-18.71),(4.61,-11.81)],4.03,'grip',b=.49)
            for j in range(5):
                panels(5.13+.29*j,-9.43-j*1.47,2.07,.48,.37,2.04,'rubber',.13,.23,12)
            box(3.21,-4.97,5.41,1.84,4.21,'plate',b=.41,cut=.47,angle=12)
    part('转轴外观')
    cy(0,0,-2.13,2.13,2.61,'steel')
    cy(0,0,-2.51,2.51,1.33,'black',n=8,sm=False)
    gem(0,0,2.54,.86,'accent')

def magazines():
    if flag('smg'):
        boxmag(0,8.31,4.83,20.41,2.97,5.01,-1,'body',3,'classic')
    elif flag('rifle'):
        boxmag(0,7.07,7.17,16.66,3.09,3.77,0,'body',3,'mod')
    elif flag('sniper'):
        boxmag(0,5.43,10.19,12.27,4.53,.06,-3,'body',4,'mod')
    elif flag('pistol'):
        boxmag(0,6.31,4.23,13.31,2.41,.21,9,'body',2)
        for j in range(6):cy(.23-.19*j,5.11-j*1.53,-1.31,-1.14,.26,'well',n=12)
    elif flag('box'):bandolier(0,0,10.21,11,True)
    elif flag('shot'):
        part('携行架')
        box(0,0,15.56,6.23,2.73,'grip',b=.39,cut=.73)
        for j in range(6):
            with moved((j-2.51)*2.56,-1.43,0):
                cz(0,-4.87,4.11,1.21,'red',n=16)
                cz(0,3.51,5.31,1.29,'brass')
                cz(0,5.07,5.56,1.37,'gold')
                cz(0,-1.67,2.17,1.34,'cloth')
                box(0,-.11,1.41,2.31,.21,'grip',-1.31,.069,.21)
    else:
        drum(0,0,8.34,6.51,'body')
        box(0,8.77,6.13,7.13,4.78,'plate',b=.58,cut=1)
        vents(-1.61,10.14,3,1.61,.69,3.57,2.41)
        gem(0,0,4.07,2.37)


def bag():
    part('帆布腰包')
    box(0,.27,22.61,14.31,6.63,'cloth',b=1.24,cut=1.51)
    for z in (-4.91,-1.61,1.69,4.99):
        box(0,z,23.27,1.91,7.03,'furn',b=.37,cut=.61)
    for j in (-1,1):
        with moved(sx=j):
            box(5.47,.77,2.91,17.11,1.54,'cloth',3.79,.41,.71)
            box(5.47,5.46,3.91,3.86,2.01,'metal',3.91,.41,.66)
    part('翻盖小袋与搭扣')
    for i in range(3):
        with moved(x=7.51*(i-1)):
            box(0,-.56,7.11,12.71,5.47,'body',-5.38,.81,1.04)
            box(0,2.76,7.27,7.61,5.81,'cloth',-5.83,.69,1.41)
            box(0,.11,2.67,13.09,1.13,'furn',-8.72,.31,.67)
            box(0,-1.71,3.57,4.76,1.96,'grip',-9.13,.39,.71)
            box(0,-1.73,2.61,3.69,.77,'metal',-10.03,.19,.43)
            box(0,-1.81,1.61,1.73,.51,'well',-10.31,.17,.43)
            for j in range(4):box(0,1.53+j*1.14,2.31,.37,.27,'cloth',-9.34,.09,.11)
            cy(0,-5.37,-9.41,-9.01,.54,'steel')
            for x in (-2.63,2.63):
                for j in range(5):box(x,1.11+j*.91,.17,.51,.13,'furn',-8.74,.043)
    ring((11.74,0,-3.91),X,2.61,.38,'steel',24,6,scale=(1.44,1.11))

def helmet():
    part('头盔曲面')
    n=44
    stations=[(.02,11.1),(.23,10.91),(.43,10.24),(.66,8.71),(.83,6.61),(.96,3.81),(1,1.31),(1.019,0)]
    def edge(a):
        # Short front brim, extended neck and ear covers.
        return .77+1.17*cos(a)-3.86*abs(sin(a))**5-1.56*max(0,-cos(a))
    def p(a,r,h):
        return (11.29*r*sin(a),-13.43*r*cos(a)-r*max(cos(a),0)**5*.94,h+edge(a)*r**2.07)
    verts=[];faces=[];mat=[];smooth=[]
    for side in (0,1):
        for r,h in (stations if not side else list(reversed(stations))):
            for j in range(n):
                a=tau*j/n
                verts.append(p(a,r*(1-.083*side),h*(1-side*.092)))
    for k in range(15):
        for i in range(n):
            a=k*n+i;b=k*n+(i+1)%n
            faces.append((a,a+n,b+n,b));mat.append('body' if k<7 else 'grip')
            smooth.append(k!=7)
    faces.extend([tuple(range(n)),tuple(reversed(range(len(verts)-n,len(verts))))])
    mat+=['body','grip'];smooth+=[False,False]
    send(verts,faces,mat,smooth)
    part('包边和绑带')
    for z,r,t,role in [(0,1.021,.54,'rubber'),(.75,1.018,.17,'furn'),(3.77,.97,.31,'furn')]:
        cable([p(tau*j/n,r,z) for j in range(n+1)],t,role,8,False)
    for s in (-1,1):
        with moved(sx=s):
            for a in (1.06,2.31):
                x,y,z=p(a,.97,2.44)
                with moved(x,y,z,rz=a*180/pi):
                    cy(0,0,-.97,.87,1.36,'metal',n=12)
                    cy(0,0,-1.11,-.67,.81,'black',n=8,sm=False)
                    box(0,0,.99,.17,.14,'steel',-1.16,.041,angle=17)
            cable([(9.33,3.26,-.71),(9.91,3.11,-6.89),(8.63,-3.81,-10.31),(6.81,-8.47,-10.33),(3.11,-10.73,-8.91)],.77,'cloth',10)
            cable([(9.41,-3.97,-.77),(9.46,-5.61,-5.99),(8.57,-4.06,-10.23)],.63,'furn')
            box(9.43,-5.77,2.11,3.81,3.91,'metal',-5.33,.42,.77,angle=-11)
            box(9.57,-5.93,1.67,2.31,1.41,'cloth',-7.21,.39,.37,angle=-11)
    box(0,-9.27,8.81,2.69,3.91,'grip',-10.41,.74,.91)
    box(0,-9.27,4.61,3.04,4.07,'metal',-10.53,.42,.57)
    box(0,-9.27,2.73,1.56,.71,'well',-12.46,.19,.24)
    part('前徽')
    with moved(0,-13.51,5.41,rx=-16):
        box(0,0,6.19,4.51,1.21,'plate',b=.31,cut=.84)
        insignia(.07,.09,.66,1.57,'star')

def vest():
    part('内衬与护领')
    outline=[(-16.84,-20.89),(-19.46,-16.36),(-19.11,2.41),(-15.07,7.71),(-14.01,17.63),(-8.43,20.11),(-5.91,14.61),(-3.67,12.76),(0,12.04),(3.67,12.76),(5.91,14.61),(8.43,20.11),(14.01,17.63),(15.07,7.71),(19.11,2.41),(19.46,-16.36),(16.84,-20.89)]
    # Separate back and front panels, connected by shoulder and side pads.
    slab(outline,4.31,'cloth',-5.77,.83)
    slab(outline,4.31,'cloth',5.77,.83)
    for j in (-1,1):
        with moved(sx=j):
            box(17.57,-8.43,4.11,20.39,13.31,'furn',b=.91,cut=1.74)
            for k in range(4):box(18.31,-15.67+k*4.43,4.67,2.87,14.56,'plate',b=.54,cut=.91)
            box(11.17,17.96,7.49,5.19,16.97,'body',b=1.04,cut=1.71,angle=-7)
            panels(11.69,11.14,6.21,16.21,2.14,8.56,'furn',.57,.94,7)
            for k in range(3):panels(11.77,7.21+k*3.79,7.37,2.21,1.93,9.31,'body',.51,.53,6)
            panels(11.44,8.03,5.91,5.83,1.74,10.69,'grip',.44,.61,6)
            panels(11.36,8.02,3.97,3.49,.96,11.57,'plate',.26,.39,6)
            panels(11.19,8.21,4.14,.81,.47,12.21,'metal',.17,.27,6)
    part('前后附板')
    panel([(-15.63,-17.44),(-16.01,.37),(-9.93,8.16),(9.93,8.16),(16.01,.37),(15.63,-17.44)],3.51,8.61,'body',.71)
    for i in range(6):
        z=3.17-3.53*i
        panels(0,z,22.41 if i<1 else 28.43,2.31,.83,10.47,'furn',.26,.41)
        for j in range(-3,4):
            if i==0 and abs(j)>2:continue
            panels(j*4.01,z,3.43,2.36,.77,10.91,'plate',.19,.36)
    panels(0,5.57,15.31,5.34,2.46,11.11,'grip',.44,.73)
    insignia(0,5.41,12.37,2.37,'wing')
    part('腰部收纳')
    for j in (-1,0,1):
        x=j*10.81
        box(x,-10.31,10.01,14.83,4.91,'plate',-12.39,.89,1.49)
        box(x,-6.16,10.21,8.41,4.36,'body',-13.89,.77,1.44)
        box(x,-10.11,3.31,14.67,1.07,'cloth',-16.04,.31,.74)
        box(x,-11.84,4.07,5.64,1.51,'grip',-16.64,.41,.73)
        box(x,-11.74,2.93,3.31,.81,'plate',-17.41,.24,.39)
        for a in (-1,1):
            for k in range(4):box(x+a*3.77,-3.64-k*1.47,.19,.73,.29,'furn',-16.09,.094)
    seal(-10.81,-15.83,14.92,1.09)

def wings():
    part('背部基座与月轮')
    box(0,0,10.61,21.17,6.11,'plate',b=.71,cut=2.39)
    for z in (-6.61,6.56):
        box(0,z,19.91,4.64,5.31,'body',b=.49,cut=1.26)
        for x in (-7.11,7.11):ring((x,2.51,z),X,3.17,.61,'trim')
    ring((0,.48,14.83),Y,10.61,1.11,'gold',40,9)
    ring((0,.48,14.83),Y,8.67,.41,'line',40,7)
    for i in range(7):
        with moved(0,0,14.83,ry=(i-3)*22.5):
            slab([(-1.09,10.11),(0,16.07),(1.07,10.11),(0,9.39)],1.01,'trim',b=.23)
    cy(0,0,-3.57,3.57,6.11,'body',n=8)
    gem(0,0,3.59,6.83,'light','trim',8)
    for j in (-1,1):
        hand('左' if j<0 else '右')
        with moved(sx=j):
            part('主翼')
            slab([(2.41,-7.71),(3.61,8.61),(12.71,16.31),(24.29,18.39),(33.17,23.44),(52.77,32.74),(43.11,16.67),(30.81,10.73),(24.91,1.81),(10.41,-7.63)],5.41,'body',b=.74,rim='trim')
            mark([(5.16,2.71),(13.31,13.61),(24.11,15.69),(45.81,26.81)],1.24,2.83,'trim',.71)
            part('分层飞羽')
            for i in range(7):
                with moved(14.71-i*.81,2.31-i*.69,12.81-i*2.71,ry=-15+i*10.19,sx=1.16-i*.077):
                    slab([(-3.51,2.11),(21.41,2.76),(38.73,6.31),(32.37,.27),(19.13,-3.96),(6.04,-5.83),(-2.87,-3.01)],2.71,'ivory' if i%2==0 else 'body',b=.57,rim='trim')
                    panel([(3.71,-2.67),(20.16,-1.61),(31.61,3.31),(17.41,.89),(7.11,.31)],.37,1.39,'plate',.14)
                    mark([(6.41,-1.64),(18.43,-.43),(29.11,2.51)],.54,1.63,'line',.28)
            part('肩羽装饰')
            for i in range(3):
                with moved(7.51+i*3.41,-4.14+i*.41,1.61+i*2.97,ry=16-7*i):
                    slab([(-3.19,-1.17),(4.87,4.11),(18.71,5.49),(7.36,-1.19),(2.71,-2.91)],1.91,'plate',b=.46,rim='trim')
            cy(7.51,2.73,-5.39,-1.71,3.33,'plate',n=8,sm=False)
            gem(7.51,2.73,5.41,3.46,'light',paired=False)
    hand('')


def standard():
    part('旗杆和饰结')
    cz(-11.23,-23.34,21.61,.73,'trim',n=14)
    cz(-11.23,-24.91,-19.34,1.07,'plate',n=12)
    for z in (-17.41,1.91,17.89,20.71):
        cz(-11.23,z,z+1.16,1.11,'plate')
    orb(-11.23,0,23.24,1.94,1.97,2.21,'body',16,10)
    for a in (-.81,.17,.97):
        ring((-11.23,0,23.24+a),Z,1.93-.19*abs(a),.16,'white',20,7)
    bowknot(-11.23,-1.13,19.51,.63)
    part('波纹旗面')
    def pt(u,v,h):
        wave=sin(u*pi*2.41-v*.97)
        return (-10.74+u*29-4.81*(u**4)*(1-abs(v*2-1)),u*1.13+2.67*wave*(u**.71)+h,
                2.17+v*16.37+u*1.39*sin(u*8.41-v*.51)-.67*u)
    w=34;k=12
    vs=[pt(i/w,j/k,h) for h in (-.144,.144) for i in range(w+1) for j in range(k+1)]
    half=(w+1)*(k+1)
    fs=[];ms=[]
    for i in range(w):
        for j in range(k):
            p=i*(k+1)+j
            f=(p,p+k+1,p+k+2,p+1)
            fs.extend([f,tuple(index+half for index in reversed(f))])
            m='trim' if j in (0,k-1) or i==w-1 else ('body','white','plate','pink')[((i+j)//4)%4]
            ms.extend([m,m])
    for i in range(w):
        for j in (0,k):
            p=i*(k+1)+j
            f=(p,p+half,p+half+k+1,p+k+1)
            fs.append(f if j==0 else tuple(reversed(f)));ms.append('trim')
    for j in range(k):
        for i in (0,w):
            p=i*(k+1)+j
            f=(p,p+1,p+1+half,p+half)
            fs.append(f if i==0 else tuple(reversed(f)));ms.append('trim')
    send(vs,fs,ms,True)
    part('糖果徽章')
    with moved(*pt(.39,.54,-.47),rz=-16):
        cy(0,0,-1.37,1.37,5.09,'plate',n=28)
        cy(0,0,-1.73,1.74,4.56,'white',n=28)
        cy(0,0,-1.89,1.89,4.23,'body',n=28)
        insignia(0,0,1.96,2.31,'rose')
        for j in (-1,1):
            with moved(sx=j):
                slab([(4.21,.73),(8.16,3.21),(7.19,.71),(8.37,-2.14),(6.39,-1.63),(4.21,-.64)],2.44,'plate',b=.29,rim='trim')

def trinket():
    panda=flag('panda'); bird=flag('turkey'); lamb=flag('sheep')
    part('挂件躯干')
    if panda:
        orb(0,0,-1.73,4.23,3.61,4.43,'ivory',n=24,k=16)
        orb(0,0,.67,4.61,3.81,2.16,'grip',n=24,k=14)
        orb(0,0,5.11,5.54,4.73,4.73,'ivory',n=28,k=18)
        part('耳朵与眼斑')
        for j in (-1,1):
            with moved(sx=j):
                orb(4.07,.17,8.31,2.21,1.71,2.11,'black')
                orb(4.17,-1.09,8.51,1.09,.56,1.04,'grip')
                with moved(2.36,-4.11,5.23,ry=-29,rz=23):
                    orb(0,0,0,1.39,.64,1.91,'black',n=18,k=12)
                    orb(-.14,-.59,.07,.69,.43,.77,'well')
                    orb(-.33,-.89,.34,.27,.24,.29,'white')
                orb(3.01,-3.46,3.57,.74,.37,.43,'pink')
        part('笑脸与爪子')
        orb(0,-4.19,3.63,1.73,.79,1.21,'white')
        orb(0,-4.98,4.16,.77,.44,.46,'well')
        cable([(-.73,-4.91,3.52),(-.29,-5.01,3.41),(0,-5.01,3.66),(.41,-5.01,3.44),(.73,-4.91,3.57)],.11,'black',8)
        for j in (-1,1):
            with moved(sx=j):
                with moved(4.17,-1.31,-.73,ry=29):orb(0,0,0,1.69,2.04,2.83,'black')
                orb(3.03,-1.44,-4.96,2.28,2.83,2.14,'black')
                orb(3.16,-4.11,-5.27,.99,.44,.84,'grip')
                for i in (-1,0,1):orb(3.17+i*.7,-4.04,-4.07-.21*abs(i),.33,.27,.39,'grip',10,7)
        part('手捧竹枝')
        with moved(0,-3.31,-1.48,ry=16):
            cx(-6.31,6.71,0,.71,'green')
            for x in (-5.61,-1.91,1.36,5.01):cx(x,x+.31,0,.84,'accent')
            for i in (0,1):slab([(5.77,0),(6.71,1.17+i),(9.01,1.67+i*1.41),(7.41,.16+.74*i)],.31,'green',b=.09)
    elif lamb:
        orb(0,0,-.61,5.11,4.51,5.91,'ivory',n=24,k=14)
        part('卷毛')
        for row in range(3):
            for i in range(9):
                with moved(z=2.46*row-3.06,rz=i*40+row*19):
                    orb(4.24 if row>0 else 3.61,0,0,1.78,1.91,1.77,'white',14,8)
        orb(0,-1.67,5.31,4.63,3.87,4.13,'ivory')
        for i in range(10):
            with moved(z=7.76,rz=i*36):
                orb(3.61,0,0,1.99,1.81,2.17,'white',14,10)
        orb(0,0,8.21,4.51,3.74,2.61,'white')
        part('羊角与耳朵')
        for side in (-1,1):
            with moved(sx=side):
                with moved(4.77,-1.61,5.48,ry=36):
                    orb(0,0,0,3.37,1.39,1.66,'ivory')
                    orb(.29,-1.19,.03,2.07,.46,.89,'pink')
                for k in range(5):
                    with moved(4.38,-.44,8.51,ry=29*k-31):
                        orb(0,0,1.41,1.36,1.21,1.47-.17*k,'brass',14,9)
                orb(1.69,-5.11,5.13,.57,.39,.77,'well')
                orb(1.61,-5.46,5.34,.17,.18,.19,'white',10,6)
                orb(2.31,-4.83,4.39,.56,.33,.23,'pink')
                orb(2.71,-.03,-5.91,1.61,1.89,2.01,'blackwood')
        orb(.01,-5.31,3.97,.57,.36,.37,'pink')
        cable([(-.81,-5.09,3.54),(-.27,-5.19,3.27),(.38,-5.19,3.29),(.89,-5.09,3.57)],.13,'blackwood',8)
        part('颈饰')
        bowknot(0,-5.11,.93,.66)
    else:
        # Two birds have different tail fans, wing poses, crowns and accessories.
        orb(0,0,-1.56,5.31,4.81,5.39,'crust' if bird else 'white',n=22,k=16)
        if bird:
            part('扇尾')
            for i in range(9):
                with moved(0,3.31,-2.77,ry=(i-4)*22):
                    orb(0,0,6.41,2.19,1.56,6.31,'crust' if i%2 else 'orange',16,10)
                    orb(0,-.41,10.41,1.99,1.36,1.96,'red' if i%2 else 'gold',14,8)
                    orb(.06,-1.11,9.81,1.17,.81,1.31,'ivory',14,8)
        else:
            part('小火箭背包')
            for side in (-1,1):
                with moved(side*4.79,2.16,-.13,ry=side*13):
                    cz(0,-6.21,6.13,2.03,'red')
                    cz(0,-4.97,4.11,2.11,'white')
                    cz(0,6.01,9.76,2.09,'red',r2=.16)
                    cz(0,-7.41,-5.67,2.39,'metal',r2=1.56)
                    cz(0,-11.47,-7.16,.11,'orange',n=8,r2=1.53,sm=False)
                    gem(0,1.01,2.14,1.11,'light')
        part('鸟头与小冠')
        orb(0,-2.71,4.01,3.81 if bird else 4.51,3.67,4.06,'crust' if bird else 'white',n=24,k=14)
        for i in (-1,0,1):
            orb(.22,-2.81+i*1.44,7.86+.51*(1-abs(i)),1.21,1.09,1.96,'red')
        for j in (-1,1):
            with moved(sx=j):
                orb(1.76,-5.81,4.94,.86,.71,.99,'well')
                orb(1.61,-6.41,5.19,.31,.19,.34,'white',14,8)
                with moved(4.37,-1.23,-1.28,ry=-23 if bird else 53):
                    orb(0,0,0,1.84,2.71,3.69,'pastry' if bird else 'ivory')
                    for i in range(3):orb(.61*i,-1.61,-2.23+i*.67,.84,1.04,1.76,'orange' if bird else 'white',14,9)
                orb(2.34,-1.41,-6.49,2.11,2.33,1.24,'orange')
        cy(0,3.59,-5.77,-8.96,1.53,'orange',n=8,r2=.23,sm=False)
        orb(0,-6.16,2.01,1.13,.87,1.46,'red')
        if bird:orb(-.81,-7.21,3.49,.61,.76,1.63,'red')
        else:
            part('风镜与星章')
            for j in (-1,1):
                ring((j*1.86,-6.11,5.16),Y,1.56,.34,'brass')
            insignia(0,-2.33,4.81,1.91,'star')
    part('挂件连接环')
    z=10.91 if lamb else 10.01 if panda else 10.19
    y=-2.71 if not panda and not lamb else 0
    cz(0,z-.71,z+.67,.89,'gold',y)
    for j in range(3):
        ring((0,y,z+1.16+j*1.71),Y if j%2==0 else X,1.11,.31,'steel',16,7)
    ring((0,y,z+7.51),Y,2.89,.37,'trim',28,7)


def nest():
    part('彩蛋外壳')
    profile=[(-6.7,.42),(-6.53,1.65),(-6.11,2.88),(-5.47,3.75),(-4.53,4.38),(-3.44,4.86),
             (-2.13,5.08),(-.48,5.09),(1.41,4.75),(3.13,4.12),(4.55,3.31),(5.65,2.48),(6.41,1.51),(6.79,.53),(6.84,.12)]
    lathe((0,0,0),Z,profile,'ivory',40,True)
    part('彩带与花纹')
    lathe((0,0,0),Z,[(-2,4.84),(-1.98,5.16),(-1.81,5.24),(-1.58,5.22),(-.04,5.15),(.21,5.09),(.31,5.02),(.43,4.64)],
          'trim',40,bands=['trim','trim','light','body','light','trim','trim'])
    for i in range(12):
        with moved(rz=i*30):
            with moved(y=-5.21,z=-.84):
                slab(diamond(0,0,.69,.73),.22,'trim',b=.06)
                slab(diamond(0,0,.44,.48),.081,'accent' if i%2 else 'light',-.14,.032)
            with moved(0,-4.23,2.81,rx=-21):
                orb(0,0,0,.31+.21*(i%2),.14,.42+.26*(i%2),'teal' if i%2 else 'gold',14,6)
            with moved(0,-4.64,-3.94,rx=23):
                orb(0,0,0,.27+.15*(i%2),.15,.36+.21*(i%2),'accent' if i%2 else 'gold',12,6)
    part('托环')
    ring((0,0,-6.24),Z,2.69,.41,'trim',36,10)
    cz(0,-6.84,-6.27,3.13,'plate',n=36,be=.18)
    cz(0,-7.07,-6.81,3.37,'trim',n=36,be=.09)

def hatchling():
    part('小鸡 · 身体')
    orb(0,1,1.91,5.08,5.19,4.71,'yellow',32,18)
    orb(0,-1.89,1.71,4.13,2.92,3.96,'ivory',28,16)
    orb(0,-.63,7.23,5.61,5.13,4.96,'yellow',36,18)
    for i in range(3):
        with moved((i-1)*1.06,5.18,3.73,rx=-42,ry=(i-1)*28):
            orb(0,0,0,1.14,1.54,3.01-i%2,'orange' if i%2 else 'yellow',20,12)
    part('小鸡 · 眼睛与头冠')
    for j in range(3):
        with moved((j-1)*1.23,-.11,11.95,ry=(j-1)*28):
            orb(0,0,0,.89,1.03,1.91-(j%2)*.52,'orange',20,12)
    for k in (-1,1):
        with moved(sx=k):
            with moved(2.24,-5.20,7.74,rz=19):
                orb(0,0,0,.82,.43,1.108,'blackwood',24,12)
                orb(-.19,-.37,.39,.241,.13,.27,'white',14,8)
                orb(.21,-.41,-.17,.102,.071,.097,'ivory',12,6)
            with moved(3.26,-4.24,6.43,rz=36):
                orb(0,0,0,.91,.27,.48,'pink',18,8)
    part('小鸡 · 鸟喙')
    lathe((0,-5,6.63),(0,-1,0),[(.0,1.29),(.84,1.17),(1.6,.86),(2.19,.19)],'orange',16,True,scale=(1,.47))
    orb(0,-5.53,6.17,.88,1.03,.39,'pastry',18,10)
    part('小鸡 · 围巾')
    ring((0,0,4.55),Z,4.61,.67,'teal',36,10)
    ring((0,-.08,4.42),Z,5.01,.21,'gold',36,8)
    cy(0,4.39,-5.81,-4.81,1.09,'gold',n=6,be=.18,sm=False)
    cy(0,4.39,-5.94,-5.71,.73,'light',n=6,be=.09,sm=False)
    for sign in (-1,1):
        with moved(sx=sign):
            part('小鸡 · 翅尖')
            with moved(4.78,1.37,2.01,rx=29,ry=-19):
                orb(0,0,0,1.12,3.06,2.19,'yellow',20,12)
                for j in range(3):
                    orb(.58,1.17+j*.59,-1.24+.81*j,.48,1.83,.71,'ivory' if j==0 else 'yellow',18,8)
            part('小鸡 · 足')
            cz(2,-3.57,-1.47,.67,'pastry',.42,16)
            orb(2,-.31,-3.76,1.39,1.56,.58,'orange',18,8)
            for j in range(3):
                with moved(2+.87*(j-1),-1.86,-3.82,rz=(j-1)*23):
                    orb(0,0,0,.56,1.38,.41,'orange',16,8)

def shield():
    # The 2016 update names an energy shield. Form and hexagon pattern
    # are an independent static interpretation for the mode appendix.
    part('护盾外框')
    plate=[(-17.41,19.37),(0,26.72),(17.41,19.37),(19.87,13.78),(18.12,-7.19),(13.23,-16.12),(0,-25.76),
           (-13.23,-16.12),(-18.12,-7.19),(-19.87,13.78)]
    slab(plate,3.21,'metal',b=.84,rim='trim')
    with moved(sx=.94,sz=.94):slab(plate,3.94,'body',b=.54,rim='light')
    with moved(sx=.88,sz=.88):slab(plate,4.21,'plate',b=.57,rim='trim')
    part('护盾晶格')
    for row,n in enumerate((1,3,4,5,6,5,6,5,4,3)):
        for col in range(n):
            x=(col-(n-1)/2)*4.89
            z=-16.48+row*3.99
            cy(x,z,-2.42,-1.94,2.64,'dim',6,.09,sm=False)
            cy(x,z,-2.48,-2.39,2.31,'teal' if (row+col)%4 else 'lens',6,.03,sm=False)
    part('能量纹章')
    cy(0,2.17,-3.39,-2.32,8.61,'metal',8,.31,sm=False)
    cy(0,2.17,-3.58,-3.31,7.76,'light',8,.11,sm=False)
    cy(0,2.17,-3.91,-3.54,7.23,'body',8,.15,sm=False)
    for sign in (-1,1):
        with moved(sx=sign):
            slab([(0.23,-3.25),(4.79,1.41),(4.83,4.33),(.23,.34)],.45,'trim',-4.01,.15)
            slab([(.25,1.77),(4.14,5.26),(1.87,6.37),(.24,5.48)],.49,'light',-4.04,.14)
            slab([(7.41,-13.17),(15.71,-6.34),(16.94,13.36),(19.01,16.33),(20.87,12.34),(19.71,-5.64),(13.74,-16.42),(4.38,-22.74)],
                 4.28,'body',b=.49,rim='trim')
            mark([(18.52,9.83),(17.38,-4.89),(12.28,-13.37),(8.51,-16.84)],.89,2.27,'light',.34)
            slab([(4.59,22.83),(12.71,20.82),(18.34,18.34),(15.93,14.82),(11.89,17.74)],4.84,'trim',b=.43)
            for x,z in [(18.06,11.97),(16.83,-7.34),(12.51,-13.68)]:
                cy(x,z,-2.47,2.47,.93,'metal',n=8,be=.073,sm=False)
                screws([(x,z)],2.49,.61)
    part('护盾背架')
    for z in (-5.73,6.31):
        box(.05,z,14.41,3.31,3.36,'metal',2.98,.43,.84)
        for x in (-5.12,5.12):
            cy(x,z,3.79,8.61,1.31,'trim',12,.23)
    for x in (-5.12,5.12):
        cz(x,-5.96,6.37,1.29,'grip',7.97,16,.24)
        for i in range(7):cz(x,-4.18+i*1.4,-3.85+i*1.4,1.39,'metal',7.97,16,.089)


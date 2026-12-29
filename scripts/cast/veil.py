"""Coats, faces and coiffures for the two mobile forms.

The nose, philtrum, malar plane, brow and the rest of the foundation are a
single closed surface. All smaller features use the same sampled profile as
the foundation, so the two wearers can have different facial proportions.
"""
from .tissue import *
from functools import lru_cache
import numpy as np
import random

# Height, cheek span, mid-face depth, back of skull. The submental fold
# turns into the chin at z=1.7 and recedes into the jaw behind the lips.
PROFILE=[
  (.08,1.13,-6.84,-3.87),(.43,2.07,-7.86,-2.17),(1.11,3.08,-8.54,.46),
  (1.81,3.78,-8.81,2.67),(2.61,4.46,-8.76,4.81),(3.51,5.01,-8.67,6.51),
  (4.6,5.57,-8.97,8.03),(5.61,5.94,-9.27,8.97),(6.66,6.48,-9.08,9.46),
  (8.,6.94,-8.74,10.06),(9.39,7.37,-8.46,10.77),(10.41,7.63,-8.49,11.17),
  (11.9,7.64,-8.46,11.46),(13.46,7.74,-8.73,11.9),(15.2,7.97,-8.86,12.08),
  (16.6,8.03,-8.77,11.96),(18.,7.96,-8.31,11.76),(19.61,7.54,-7.4,11.19),
  (21.04,6.87,-6.02,10.4),(22.41,5.34,-4.07,8.87),(23.44,3.43,-1.79,6.66),
  (24.07,1.54,.47,4.21),(24.2,.71,1.67,3.17)]
TAU=2*pi


@lru_cache(maxsize=1024)
def profile(z,long):
    q=PROFILE
    i=next((k for k in range(len(q)-1) if z<=q[k+1][0]),len(q)-2)
    a,b,c,d=q[max(0,i-1)],q[i],q[i+1],q[min(len(q)-1,i+2)]
    dz=c[0]-b[0];t=clamp((z-b[0])/dz)
    def hermite(j):
        u=(c[j]-a[j])/(c[0]-a[0])
        v=(d[j]-b[j])/(d[0]-b[0])
        return (b[j]*(1+2*t)+u*dz*t)*(1-t)**2+(c[j]*(3-2*t)-v*dz*(1-t))*t*t
    w,f,back=map(hermite,[1,2,3])
    w*=1.+(.071 if long else -.051)*exp(-((z-7.91)/4.31)**2)
    w*=1.-(.124 if long else .04)*exp(-((z-3.13)/2.96)**2)
    f+=.41*exp(-((z-1.9)/2.46)**2)*(1. if long else -.41)
    return w,f,back


def depth(x,z,long=False):
    """Front half of the skull. Y increases towards the nape."""
    w,f,back=profile(z,long)
    x=abs(x)
    def g(u,v,s,t):
        return exp(-((x-u)/s)**2-((z-v)/t)**2)
    fall=max(.0,1-(x/w)**2.25)**.47
    y=(f+back)*.5-(back-f)*.5*fall
    if not (z<18.5 and z>.29):return y
    y+=fall*(
       .83*g(3.31,11.94,1.8,1.13)
      -.47*g(3.84,13.74,2.71,.92)
      -.58*g(4.83,9.93,2.04,1.37)
      +.33*g(5.61,7.61,1.76,1.74)
      -.43*g(2.77,8.93,2.04,1.34)
      -.77*g(.04,11.76,.86,2.61)
      -1.41*g(.03,9.42,.78,1.84)
      -(1.83 if long else 1.91)*g(.01,8.35,.93,.76)
      -.94*g(1.08,8.14,.58,.61)
      -.36*g(.03,7.61,.41,.57)
      +.27*g(.9,7.69,.33,.21)
      +.13*g(1.64,8.11,.26,.54)
      +.096*g(0.,6.69,.36,.74)
      -.18*g(.44,6.67,.34,.77)
      -.33*g(.04,5.34,2.64,.94)
      +.13*g(2.64,5.17,.41,.56)
      +.2*g(.1,3.96,2.06,.67)
      -.37*g(.13,2.19,2.23,.96))
    return y


def sculpt(p,long):
    rows=[];weights=[]
    heights=[.08+i*3.12/16 for i in range(16)]+[3.2+i*11.4/94 for i in range(94)]
    heights+=[14.6+i*9.6/29 for i in range(30)]
    for z in heights:
        w,f,back=profile(z,long)
        row=[]
        # Most edges are on the front half where the eyelids and nostrils lie.
        for j in range(97):
            s=(j-48)/48
            x=w*(.94*s+.35*s**3-.29*s**5)
            x=clamp(x,-w,w)
            row.append((x,depth(x,z,long),z))
        for j in range(1,36):
            t=pi*j/36
            row.append((w*cos(t),(f+back)*.5+(back-f)*.5*sin(t),z))
        rows.append(row)
        weights.append(blend('Head','Jaw',1-ease((z-3.77)/3.49)))
    p.grid(rows,'skin',True,weights=weights)
    for s,k in SIDES:
        with p.local(S(s,1,1)):
            # Air opening and the curved sill of the nostril.
            strip(p,[(.55,-9.96,7.83),(.71,-10.23,8.01),(.97,-10.17,8.13),
               (1.33,-9.81,7.94),(1.19,-9.48,7.79)],(.128,.154),'nostril',Z,n=10,steps=12)
            with p.local(at((7.17,.09,9.81),(6,16,37))):
                p.orb((.06,0,.17),(1.41,1.01,2.79),'skin',20,13,power=.86)
                p.orb((.13,-.66,.31),(1.08,.55,1.91),'auricle',16,9)
                strip(p,[(-.21,-.73,-2.07),(1.37,-1.31,-.73),(1.71,-1.37,2.53),
                       (-.53,-1.01,3.09),(-1.06,-.77,1.36)],.31,'skin')
                strip(p,[(.03,-1.12,-1.86),(.33,-1.44,.44),(-.4,-1.41,1.91)],.23,'skin')
                if long:
                    stud(p,-.16,-.83,-1.97,.49,'golden')
                    ring(p,(.04,-.83,-2.76),.69,wire=.13,mat='golden')
                    strip(p,[(.18,-1.01,-3.21),(.21,-1.31,-3.74),(.24,-1.48,-6.33)],
                         (.61,.52),'garnet',X,root=.11,tip=.19,n=9,sm=False)
                    ring(p,(.22,-1.24,-4.93),.53,wire=.061,mat='golden')


def eyes(p,long):
    for s,k in SIDES:
        with p.local(S(s,1,1)):
            def eye(u,v):
                x=3.29+(2.07 if long else 1.91)*u
                z=11.92+u*(.22 if long else .441)+(1-u**2)**.72*((.91 if long else .711) if v>=0 else (.641 if long else .478))*v
                y=depth(x,z,long)
                return V((x,y,z))
            def cell(u,v):
                q=eye(u,v)
                q.y-=.11+1.36*(1.-u**2)**.74*(1-.29*v**2)
                return q
            rings=[]
            for j in range(37):
                u=(j-18)/18.03
                row=[cell(u,i/8-1) for i in range(17)]
                rings.append(row+[a+Y*1.49 for a in reversed(row)])
            # Increasing u is +X. The positive side of the eye faces -Y.
            p.grid(rings[::-1],'sclera',True)
            for up in (1,-1):
                line=[cell((j-16)/16.02,up) for j in range(33)]
                inner=[v+V((0,.13,up*.093)) for v in line]
                widths=[(.23 if up>0 else .141)*(.18+.82*sin(pi*j/32)**.55) for j in range(33)]
                p.path(inner,widths,'brow' if up<0 else 'auricle',10,hint=Z)
                p.path([v-Y*.086 for v in line],[r*(.87 if up>0 else .54) for r in widths],
                        'kohl',9,hint=Z)
                if up>0:
                    outer=line[-1]
                    strip(p,[line[-6]-Y*.04,outer+V((.17,-.11,-.04)),
                        outer+V((.63,-.17,.36)),outer+V((.86,.12,.81))],.144,'kohl',Z,root=.8)
                    for j in range(5):
                        start=line[23+2*j]
                        strip(p,[start,start+V((.23,-.21,.04)),
                          start+V((.36,.02,.19+.043*j))],.088,'kohl',X,root=.86,n=6,steps=6)
                    fold=[]
                    for j in range(5,30):
                        q=eye((j-16)/16.02,1)
                        q.z+=.47
                        q.y=depth(q.x,q.z,long)-.033
                        fold.append(q)
                    p.path(fold,[.024+.055*sin(pi*j/24) for j in range(25)],'umber',7,hint=Z)
            # Glazed irises use a dark limbal ring and a narrow cat-like pupil.
            core=cell(-.076,.13)
            with p.local(T(core)@R('Z',6)):
                p.orb((0,.023,0),(.783,.29,.786),'kohl',26,14)
                p.orb((0,-.174,0),(.668,.223,.711),'garnet' if long else 'rediris',24,13)
                p.orb((0,-.383,0),(.519,.089,.572),'warm',24,12)
                ring(p,(0,-.443,0),.386,wire=.058,mat='glow',n=24)
                p.orb((0,-.457,0),(.201,.086,.476),'pupil',18,9)
                p.orb((-.183*s,-.508,.24),(.129,.049,.113),'light',12,7)
                p.orb((.284*s,-.49,-.205),(.063,.036,.051),'heart',10,6)
            # Brows are fitted to the forehead with a curled taper at the tail.
            brow=[]
            for i in range(24):
                t=i/23
                x=1.11+5.41*t
                z=(13.84 if long else 13.18)+(.78 if long else 1.16)*sin(2.47*t)-.81*ease((t-.61)/.4)
                brow.append(V((x,depth(x,z,long)-.084,z)))
            p.path(brow,[(.221*(.68+.32*sin(pi*i/23)**.64)*(1-.92*(i/23)**2),.141*(1-.92*(i/23)**2))
                         for i in range(24)],'browhair',9,hint=Z)
            for j in range(6):
                v=brow[j*2]
                strip(p,[v-Z*.19,v-Y*.16,v+V((.34,-.09,.31))],.042,'silk',Y,n=5,steps=4)
            if long and s>0:
                for i in range(3):
                    x=4.21+.427*i;z=10.71-.38*i
                    p.orb((x,depth(x,z,long),z),(.134,.161,.213),'garnet',10,7,angles=(0,-33,0))
            if not long and s<0:
                for i in range(2):
                    path=[]
                    for j in range(12):
                        t=j/11;x=4.37+t*1.74+.41*i
                        z=10.53+1.77*t**2-.63*i
                        path.append((x,depth(x,z,long)-.033,z))
                    p.path(path,[.036+.087*sin(j*pi/11) for j in range(12)],'kohl',7)


def lips(p,long):
    def edge(x,t):
        if long:return 5.04+.34*t**2-.11*exp(-((t-.41)/.24)**2)+.087*max(x,0)
        return 5.54-.174*t**2+.038*max(x,0)
    for top in (1,-1):
        rows=[]
        for j in range(39):
            x=(j-19)*(.148 if long else .134)
            t=abs(x)/(2.86 if long else 2.61)
            line=edge(x,t)
            rise=(1.21 if long else .91)*(1-t)**.61*((.47+.213*exp(-((t-.26)/.18)**2)) if top>0 else .61+.17*t)
            row=[]
            for k in range(9):
                v=k/8;z=line+top*(.017+rise*v)
                y=depth(x,z,long)-(.286+.14*sin(v*pi))*(1-.94*v**3)*(1-t)**.49
                row.append(V((x,y,z)))
            if top<0:row=list(reversed(row))
            rows.append(row+[v+Y*.531 for v in reversed(row)])
        p.grid(rows[::-1],'rouge' if top>0 else 'lip',True)
    track=[]
    for j in range(31):
        x=(j-15)*(.188 if long else .17);t=abs(x)/(2.86 if long else 2.61)
        z=edge(x,t)
        track.append((x,depth(x,z,long)-.253*(1-t)**.49,z))
    p.path(track,[.031+.047*sin(i*pi/30)**.63 for i in range(31)],'throat',8)


def complexion(c):
    long=c.k=='orchid'
    c.p.pal.update({'slate':('687389',.55,.29),
        'auricle':('c2918c' if long else 'b59ea6',.014,.56),
        'nostril':('614546',.012,.69),'rediris':('b0243e',.19,.3),
        'kohl':('251c2a',.03,.44),'pupil':('150e19',.05,.16),
        'browhair':('372433' if long else '2d2938',.024,.62),
        'garnet':('99304e',.328,.254),'rouge':('782037' if long else '5e394c',.02,.49),
        'lip':('af455b' if long else '916176',.018,.41),'sclera':('e8d6cd',.048,.17),
        'umber':('7e5356' if long else '8a6567',.037,.49),
        'hair':('201822' if long else '171b29',.134,.339),
        'strand':('342032' if long else '262a3e',.09,.39),
        'silk':('533141' if long else '393f54',.091,.318)})


def face(c):
    long=c.k=='orchid'
    complexion(c)
    p=c.p;b=c.b
    p.section('10 · 面部','Head')
    with p.local(T(c.sk.pos('Head'))@S(b.skull*1.033,b.skull,b.skull*(.967 if long else .951))):
        sculpt(p,long)
        eyes(p,long)
        p.section('11 · 下颌','Jaw')
        lips(p,long)
        p.section('12 · 发束','Crown')
        if long:long_fall(c)
        else:short(c)


def pigment(models,role):
    """Paint a soft orbital wash and blush in rest space on skin only.

    The tint is baked in Weather for parity with glTF and Godot. In particular
    neither the masks nor the points of light receive the skin adjustment.
    """
    from .strain import stature
    from .rig import Skeleton
    sk=Skeleton(stature(role));b=sk.b
    long=role.kind=='orchid'
    h=sk.pos('Head')
    for ob in models:
        if not any(v in ob.name for v in ('10 ·','11 ·')):continue
        mesh=ob.data
        n=len(mesh.vertices)
        role_id=[i for i,m in enumerate(mesh.materials) if m.name.endswith(' skin')]
        if not role_id:continue
        idx=np.unique(np.fromiter((i for poly in mesh.polygons if poly.material_index in role_id
                         for i in poly.vertices),dtype=np.int32))
        base=mesh.color_attributes['Weather']
        pos=np.empty((n,3),dtype=np.float32)
        mesh.vertices.foreach_get('co',pos.ravel())
        col=np.empty((n,4),dtype=np.float32)
        base.data.foreach_get('color',col.ravel())
        points=(pos[idx]*100-np.asarray(h))/b.skull
        x,y,z=(points/np.array([1.033,1,.967 if long else .951])).T
        def g(cx,cz,rx,rz):
            return np.exp(-((np.abs(x)-cx)/rx)**2-((z-cz)/rz)**2)*np.clip((2-y)*.133,0,1)
        shade=.42*g(3.44,12.31,2.66,1.04)+.348*g(4.37,11.41,2.17,1.39)
        shade+=.31*g(.94,7.86,.86,.32)+.18*g(4.81,6.94,1.,1.41)+.21*g(0,4.04,1.21,.31)
        cheek=g(4.33,9.11,2.87,1.54)+g(.31,8.01,1.43,1.03)*.53
        # Keep the mottling at the temples, let the lower face catch light.
        light=np.clip(.53+.46*col[idx,:3]-.18*(x[:,None]/8.)**4,.37,1.)
        stain=np.array([.092,.316,.288] if long else [.14,.171,.066])
        shadow=np.array([.566,.888,.763] if long else [.881,.851,.731])
        col[idx,:3]=np.clip(light*(1.-cheek[:,None]*stain-shade[:,None]*shadow),.09,1.)
        base.data.foreach_set('color',col.ravel())


def lock(p,points,width,thick,normal,mat='hair',accent='strand',peak=.73,tip=.031,res=18):
    """A tapered lock with a chamfered central ridge and two lighter fibres."""
    path=spline(points,res);guide=V(normal).normalized()
    rings=[];weights=[]
    for i,c in enumerate(path):
        t=i/res
        d=(path[min(res,i+1)]-path[max(0,i-1)]).normalized()
        # Transport the broad side along the arc without flipping the normal.
        u=guide.cross(d)
        if u.length<.04:u=X.cross(d) if abs(d.x)<.97 else Z.cross(d)
        u.normalize();guide=d.cross(u).normalized()
        scale=mix(peak,tip,t)*(1-.68*sin(t*pi)**.84)+.685*sin(pi*t)**.84
        points=[(-1,.01),(-.77,-.59),(-.39,-.84),(0,-1),(.73,-.67),(1,.03),
                (.74,.64),(.53,.78),(.31,.86),(.14,1.),(-.18,.89),(-.46,.86),(-.74,.57)]
        rings.append([c+u*(x*width*scale)+guide*(y*thick*scale) for x,y in points])
    p.grid(rings,mat,True)
    if accent:
        for ix,a in ((7,.048),(11,.094)):
            pts=[r[ix] for r in rings[1:-1]]
            p.path(pts,[a*(.18+.82*sin(pi*j/(res-2))**.76) for j in range(res-1)],
                   accent,5,hint=Y)


def cap(p,long):
    """Hairline cut to the brow, the temples and the nape."""
    rows=[]
    for j in range(24):
        v=j/23
        row=[]
        for i in range(76):
            t=TAU*i/76
            # The part is combed to the side; the forehead is an open curve.
            hem=7.63+10.17*max(0,cos(t))**1.41-1.37*exp(-((sin(t)+.22)/.24)**2)
            root=24.54+(.4 if long else .11)
            z=mix(hem,root,v)
            r=max(.067,1-max(0,(z-15.71)/(root-15.71))**2)**.5
            x=8.93*r*sin(t)
            y=2.07-11.82*r*cos(t)+.19*cos(13*t+3.7*v)
            row.append(V((x,y,z)))
        rows.append(row)
    p.grid(rows,'hair',True)
    p.orb((-.56,2.34,23.56),(4.41,5.43,1.39),'hair',19,9)


def short(c):
    p=c.p;rng=random.Random(61236)
    cap(p,False)
    # The left curtain sweeps forward; behind the opposite ear the cut is
    # cropped to expose an induction receiver with two narrow red indicators.
    for j in range(17):
        t=.87+j*.279
        x=sin(t);y=-cos(t);fall=2.7+1.89*cos(t)+4.91*(x<-.1)
        offset=rng.uniform(-1.61,1.41)
        path=[(-3.16,2.61,24.44),(-1.44+8.71*x,2.43+11.61*y,24.97),
              (10.91*x,2.64+12.21*y,17.04),(10.77*x,3.61+12.61*y,9.74),
              (9.91*x+offset,5.61+14.01*y,fall+offset)]
        lock(p,path,2.61,1.41,(x,y,.87),'hair' if j%3 else 'strand',
             'silk' if not j%4 else 'strand',.54)
    for i in range(7):
        d=i/6
        path=[(-3.7,.44+i*1.04,24.71-.27*i),(-6.37,-5.37+2*d,23.94),
           (-10.76,-9.04+d*6,17.83),(-9.91,-4.11+d*5,14.27),
           (-8.01-.27*i,-2.81+i*.63,10.44+1.33*sin(i))]
        lock(p,path,2.21-i*.11,1.09,(-.37,-1,.64),'hair','strand' if i%2 else 'silk')
    for j in range(8):
        d=j/7
        path=[(-4.97,1.74+4.73*d,24.74-.77*d),
             (-1.76,-9.47+1.71*d,24.33+2.73*d),(3.44+6.63*d,-12.66+1.43*d,17.91+5.91*d),
             (7.64+2.41*d,-8.76+5.19*d,14.31+.73*d),
             (9.37+.64*d,-5.31+4.41*d,7.07+4.41*d),
             (6.21+6.63*d,-8.04+6.91*d,1.43+4.74*d-3.14*sin(5.71*d))]
        lock(p,path,2.41-1.11*d,1.07,(-.3,-1,.8),'strand' if j in (1,6) else 'hair','silk' if j%2 else 'strand',res=23)
    for i in range(3):
        t=i/2
        path=[(-3.61,-2.71,24.16),(-2.61+t*3.11,-10.07,20.47+t*2.91),
              (2.31+t*3.74,-10.36,17.01+t*2.8),(1.73+t*4.31,-9.11,13.36+t*1.61)]
        lock(p,path,.84-.17*i,.41,(-.31,-1,.37),'hair','strand')
    for i in range(2):
        with p.local(at((-8.77,-5.31+i*.67,15.61+i*1.13),(5.,-22.,-33.))):
            p.box((0,0,0),(3.87,1.11,.68),'steel',.21,rim='edge')
            p.box((0,-.57,0),(2.67,.19,.28),'warm',.073)
    ear=(9.01,-.31,9.47)
    with p.local(at((-ear[0],ear[1],ear[2]),(0,7,-78))):
        p.tube((0,2.17,0),(0,-.72,0),2.86,'onyx',16,be=.47,rim='iron')
        p.tube((0,-.52,0),(0,-1.14,0),2.18,'lacquer',12,be=.25,rim='edge')
        ring(p,(0,-1.14,0),1.68,mat='warm',wire=.1)
        for j in range(2):
            p.box((-.31+j*.61,-1.26,.07),(.36,.26,1.26),'pearl',.04,(0,-28,0))
        p.path([(1.21,-.11,-1.33),(-.41,-1.13,-3.14),(-2.91,-.37,-4.61),
                (-5.27,1.81,-6.41),(-6.11,3.81,-8.77)],.27,'coal',9)
    with p.local(at((8.41,-7.13,12.44),(-3,39,29))):
        p.box((0,.36,0),(1.87,.91,5.46),'onyx',.31,rim='pearl')
        for j in range(3):
            p.box((0,-.141,1.33-j*1.26),(1.31,.17,.41),'warm' if not j else 'slate',.11,
                   (0,34,0))


def floret(p,center,angles,scale=1.,metal='golden'):
    """Double whorl of forged petals, each cupped around its own midrib."""
    with p.local(at(center,angles)@S(scale)):
        for j in range(10):
            with p.local(R('Y',j*36)@R('X',11 if j%2 else 37)@S(1. if j%2 else .69)):
                path=spline([(0,0,.27),(.17,-.77,1.17),(.31,.17,2.71),(.11,.31,3.66)])
                p.path(path,[(.093+.91*sin(i*pi/10)**.81,.33) for i in range(11)],
                       'rose' if j%2 else 'garnet',9,hint=X)
                strip(p,[(0,-.47,.33),(.13,-.76,1.54),(.17,-.34,2.51),(.11,.04,3.64)],
                     .116,metal,Z,steps=6,n=6)
        ring(p,(0,-.76,0),.91,mat=metal,wire=.23,n=18)
        p.orb((0,-1.01,0),(.78,.74,.78),'warm',16,10)
        p.orb((0,-1.67,0),(.317,.173,.32),'light',12,7)


def long_fall(c):
    p=c.p
    cap(p,True)
    # Long hair is gathered and tied behind the occipital bone. The tail
    # rides on Crown, preserving a separate channel for follow-through.
    for j in range(18):
        t=1.04+j*.252
        x=sin(t);y=-cos(t)
        path=[(-.46,1.37,24.47),(-.71+9.91*x,2.74+10.31*y,25.77),
              (12.91*x,5.21+10.73*y,16.91),(9.87*x,12.91+6.11*y,11.21),
              (1.93*x,14.46,12.77+.54*x)]
        lock(p,path,2.24,1.11,(x,y,.81),'strand' if j%4==1 else 'hair','silk' if j%3==0 else 'strand',tip=.51)
    with p.local(at((.07,14.91,13.21),(-73,0,5))):
        p.tube((0,0,-2.11),(0,0,3.31),3.91,'brocade',18,be=.71,rim='golden')
        for j in (-1,1):ring(p,(0,0,.47+j*1.45),3.93,Z,'golden',.17)
    for j in range(11):
        t=j*TAU/11;x=sin(t);y=cos(t)
        path=[(x*2.07,15.64+y*1.41,13.61),(7.77*x,24.37+y*3.4,17.11),
              (-7.54+8.84*x,25.37+5.61*y,1.76),(-11.71+9.61*x,24.01+6.31*y,-14.47),
              (-19.31+6.71*x,17.74+6.61*y,-26.47),(-29.17+7.46*x,22.63+6.11*y,-39.04-6.83*y)]
        lock(p,path,3.61,1.94,(x,y,.73),'strand' if j%4==2 else 'hair','silk' if j%2 else 'strand',peak=.46,res=24)
    # Temple locks turn out past the high collar.
    for s in (-1,1):
        with p.local(S(s,1,1)):
            for i in range(6):
                t=i/5
                path=[(.11-.87*s,1.67+i*.43,24.54-.06*i),(-.71,-8.71,24.98),
                  (7.76+3.46*t,-10.64+t*1.31,21.04),(8.26+2.91*t,-6.81+3.91*t,11.04),
                  (6.94+3.91*t,-8.97+3.74*t,4.11),(9.14+4.76*t,-11.04+5.31*t,-7.34),
                  (13.13+1.41*t,-12.71+5.94*t,-10.66-i*1.47+3.74*s)]
                lock(p,path,2.06-i*.134,1.09,(.47,-1,.77),'hair','silk' if i%2 else 'strand',res=24)
            lock(p,[(-.91*s,-.11,24.71),(-2.16,-9.03,22.69),(5.86,-11.13,18.71),
                 (5.61,-9.16,11.48)],1.61,.67,(0,-1,.54),'strand','silk')
            for j in range(3):
                strip(p,[(1.*s,-6.91,20.01),(4.37,-9.91,17.66-j*.36),
                     (6.87,-8.13,13.71-j*.61),(7.31,-8.61,7.71-j*.84),
                     (7.84-j,-8.77,4.37-2.73*j)],.086,'hair',X,n=6,steps=19)
    with p.local(at((8.87,-5.19,17.33),(-8,0,38))):
        p.tube((1.31,1.39,-4.81),(-.74,.86,8.41),.21,'golden',10)
        for j in range(3):
            with p.local(R('Y',j*33-22)):
                strip(p,[(0,.61,1.61),(-.61,.73,4.),(-1.19,.66,7.03),
                   (-.41,.34,8.01-.31*j)],(.94,.27),'golden',X)
        floret(p,(0,-.71,-.61),(0,0,0),1.23)
        floret(p,(1.37,-.61,4.41),(0,31,18),.71)
        for j in range(2):
            path=[(1.61+j*1.31,-.74,-1.14),(1.94+j,-1.36,-2.86),
                  (1.11+j,-1.27,-5.41-j*1.77),(1.33+j,-1.76,-9.13-j*1.41)]
            p.path(path,.089,'golden',7)
            for i,v in enumerate(spline(path,4)):
                p.orb(v,.31 if i!=4 else .46,'golden' if i!=4 else 'garnet',9,6)
            strip(p,[path[-1],V(path[-1])-Z*.71,V(path[-1])-Z*2.74],
                (.51,.43),'garnet',X,n=8,steps=7,sm=False)

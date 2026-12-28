"""Anatomical surfaces, seams and mechanical fittings for the infected cohort."""
from .rig import *
from .tailor import blend,stud,band
from math import floor
def cubic(nodes,t):
    pts=list(map(V,nodes))
    while len(pts)>1:pts=[a.lerp(b,t) for a,b in zip(pts,pts[1:])]
    return pts[0]
def spline(nodes,n=10):
    return [cubic(nodes,i/n) for i in range(n+1)]
def strip(p,nodes,r,m='flesh',hint=Y,tip=.08,root=.2,n=9,steps=9,sm=True):
    a,b=r if type(r)==tuple else (r,r)
    curve=spline(nodes,steps)
    def weight(t):return mix(root,tip,t)+(1-mix(root,tip,t))*sin(t*pi)**.57
    p.path(curve,[(a*weight(i/steps),b*weight(i/steps)) for i in range(steps+1)],
           m,n,sm,hint)
def tendon(p,nodes,r,m='skin',v=X,lines=True):
    a,b=r if type(r)==tuple else (r,r*.62)
    path=spline(nodes)
    def w(t):return .09+.91*sin(t*pi)**.64*(1.11-.27*t)
    p.path(path,[(a*w(i/10),b*w(i/10)) for i in range(11)],m,14,hint=v,flute=.046 if lines else 0,facets=7)
def arc(p,nodes,r,m='claw',n=11,flute=.036,end=.016):
    pts=spline(nodes)
    rr=[.74,1,.99,.92,.83,.74,.62,.44,.31,.157,end]
    p.path(pts,[r*x for x in rr],m,n,flute=flute,facets=4)
def ring(p,c,r,axis=Y,mat='steel',wire=.38,n=20):
    p.hoop(c,axis,r,wire,mat,n,7)
def strap(p,points,w=2,t=.31,m='belt',edge='wax',hint=X):
    v=list(map(V,points));d=V(hint)
    rings=[];top=[]
    for i,a in enumerate(v):
        f=upward(v[min(len(v)-1,i+1)]-v[max(i-1,0)],d,a)
        d=f.to_3x3()@X
        rings.append([f@V((x*w,y*t,0)) for x,y in [(-1,.52),(-1,-.57),(-.92,-1),
                 (.92,-1),(1,-.57),(1,.52),(.89,1),(-.89,1)]])
    p.grid(rings,m,False)
    if edge:
        for j in (2,3,6,7):
            p.path([v[j] for v in rings],t*.4,edge,5)
def stitch(p,nodes,m='wrap',r=.086):
    v=list(map(V,nodes))
    for a,b in zip(v,v[1:]):
        count=max(1,round((a-b).length/(r*12)))
        for i in range(count):
            p.tube(a.lerp(b,(i+.1)/count),a.lerp(b,(i+.77)/count),r,m,5,be=0)
def link(p,c,normal,r=1.,m='iron',stretch=1.61):
    p.hoop(c,normal,r,.372*r,m,18,7,ratio=stretch)
def chain(p,path,r=.91,n=7):
    axis=X.copy()
    v=spline(path,n)
    for i,a in enumerate(v):
        d=v[min(i+1,n)]-v[max(i-1,0)]
        mat=forward(d,axis,a)
        axis=mat.to_3x3()@X
        with p.local(mat@R('Y',79*(i%2))):
            link(p,O,Z,r,'case' if i%3==0 else 'iron')
def tube_joint(p,c,d,r,length=1.,m='case'):
    with p.local(upward(V(d),Y,c)):
        p.tube(-Z*length,Z*length,r,m,14,be=.12)
        for s in (-1,1):
            p.tube(Z*(length-.26)*s,Z*(length+.08)*s,r*1.12,'iron',14,be=.081)
def valve(p,c,d,r=1,open=False,color='steel'):
    with p.local(forward(-V(d),X,c)@S(r)):
        p.tube((0,1.12,0),(0,-.73,0),1.04,'case',24,be=.09,rim='steel')
        for j in range(3):
            p.tube((0,-.69-.184*j,0),(0,-.8-.184*j,0),1.09-.053*j,
                  color if j%2==0 else 'ink',20,be=.02)
        p.tube((0,-1.19,0),(0,-1.33,0),.87,'void',24,be=.04)
        ring(p,(0,-1.34,0),.891,wire=.074,n=24)
        if open:
            ring(p,(0,-1.37,0),.57,mat='glow',wire=.052)
            p.orb((0,-1.39,0),(.45,.08,.46),'heart',12,7)
        else:
            for i in range(-3,4):
                p.box((0,-1.37,.213*i),(1.61-.042*i*i,.11,.082),color,.016)
def handle(p,c,w,h,metal='iron',angle=0):
    with p.local(at(c,(0,angle,0))):
        for j in (-1,1):
            p.box((j*w/2,0,0),(.48,.71,h+.27),metal,.16)
            p.box((0,0,j*h/2),(w+.27,.76,.61),metal,.16)
        p.tube((-.19*w,0,-.4*h),(.28*w,-.31,.5*h),.172,'blade',8)
def chevron(p,c,width=1,color='stripe',angle=0):
    with p.local(at(c,(0,angle,0))@S(width)):
        p.prism([(-1,.02),(-1,.38),(0,.1),(1,.38),(1,.02),(0,-.36)],0,.083,color,.03)
def fray(p,c,w,l,color='coat',angle=0,bone=None):
    """Folded split hem, with a jagged tip."""
    with p.local(at(c,(0,angle,0)),bone):
        edges=[]
        for x,y,z,d in [(0,0,1.46,1.),(.13,-.49,0,1.04),(-.17,-.67,-.37*l,.72),
                     (.27,-.54,-.68*l,.84),(-.06,-.34,-l,.11)]:
            edges.append([(x+q*w*d,y+off,z+u*d) for q,off,u in
               [(-1,0,.55),(-.23,-.29,-.19),(.54,.048,.14),(1,-.12,.51),
                (1,.24,.51),(.54,.37,.14),(-.23,.07,-.19),(-1,.36,.55)]])
        p.grid(list(reversed(edges)),color,True)
def wrinkle(v,j,a,z,amount=.23):
    d=(.3*sin(z*1.03+2.28*sin(3*a))+.54*cos(8*a+z*.214)+.21*cos(4*a-z*.48))
    v.x+=cos(a)*d*amount;v.y+=sin(a)*d*amount
    return v
def eroded(amount):
    def f(v,j,a):
        return wrinkle(v,j,a,v.z,amount)
    return f
def scar(p,start,end,width=.28,m='scar',sutures=False):
    a,b=V(start),V(end)
    d=(b-a).normalized()
    up=d.cross(Y).normalized()
    pts=[a.lerp(b,t)+up*sin(t*7.14)*width*.61 for t in (0,.166,.31,.5,.67,.832,1)]
    p.path(pts,[v*width for v in (.08,.67,.81,1,.71,.43,.07)],m,7)
    if sutures:
        for n in pts[1:-1]:
            p.path([n-up*width*2.64,n-Y*.28,n+up*width*2.04+d*.34],.081,'case',6)
def studline(p,a,b,n=3,r=.34):
    for i in range(n):
        x,y,z=V(a).lerp(V(b),i/max(1,n-1))
        stud(p,x,y,z,r)
def cuff(p,z,rx,ry,h,m='case',line='iron',pins=True):
    p.loft([(z-h/2,rx-.35,ry-.31),(z-h/2+.34,rx,ry),(z-h/2+.78,rx,ry),
      (z-h/2+.84,rx-.21,ry-.17),(z+h/2-.84,rx-.21,ry-.17),(z+h/2-.78,rx,ry),
      (z+h/2-.32,rx,ry),(z+h/2,rx-.33,ry-.37)],m,22,.85,bands=[line,line,m,m,m,line,line])
    if pins:
        for j in range(-2,3):
            with p.local(R('Z',j*26)):
                stud(p,0,-mix(ry,rx,.56*abs(sin(j*.4))),z,r=.37,surface='iron')

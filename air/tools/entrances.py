"""Check the approach geometry of the polar map using generous jump limits.

This complements PilotChecks/RallyChecks, which actually play the route
through the motor. Here we remove each designated approach, and try to
reach the same roof through *any* other platform. We include foot overhang,
edge grace, full starting speed and ignore every obstruction. A path found
in this conservative graph is a reason to check the layout by hand.
"""
from pathlib import Path
from math import cos, sin, hypot, sqrt
import argparse

from fixtures import level


def surfaces(arena):
    tops = [(x,y+h/2,z,w,d) for x,y,z,w,h,d,_ in arena['boxes']]
    ramps = set()
    for x,z,w,d,h,yaw,base,_ in arena['stairs']:
        nx, nz = sin(yaw), cos(yaw)
        for i in range(21):
            # Cover each strip, including its higher edge.
            t = i/20
            ramps.add(len(tops))
            tops.append((x+nx*d*(.5-t), base+h*t, z+nz*d*(.5-t),
                         abs(nz)*w+abs(nx)*d/10, abs(nx)*w+abs(nz)*d/10))
    return tops, ramps


def possible(src, dst, lift, speed):
    x,y,z,w,d = src
    X,Y,Z,W,D = dst
    delta = lift*lift-44*(Y-y)
    if delta < 0:
        return False
    gap = hypot(max(0.,abs(x-X)-(w+W)/2),max(0.,abs(z-Z)-(d+D)/2))
    return gap <= .69 + speed*(.085+(lift+sqrt(delta))/22)


def visit(graph, blocked):
    parent = {0:None}
    queue = [0]
    for i in queue:
        for j in graph[i]:
            if j not in parent and j not in blocked:
                queue.append(j)
                parent[j] = i
    return parent


def verify(arena, lift, speed):
    tops, ramps = surfaces(arena)
    def base(x,y,z):
        return next(i for i,(cx,h,cz,w,d) in enumerate(tops)
                    if abs(y-h)<.01 and abs(x-cx)<=w/2 and abs(z-cz)<=d/2)
    graph = {i:{j for j,b in enumerate(tops) if i!=j and possible(a,b,lift,speed)}
             for i,a in enumerate(tops)}
    posts = [base(*p) for p in arena['posts']]
    tower = posts[2]
    assert len(arena['ladders'])==1
    x,y,z,a,b,c,t = arena['ladders'][0]
    assert base(x-.5*a,t,z-.5*c)==tower
    # The tower must be unreachable when its ladder is removed.
    assert tower not in visit(graph,set()), 'alternate ladder bypass'
    graph[0].add(tower)
    cases = [('north stairs',ramps,[6,7,8])]
    for drill,ids in zip(arena['drills'],([1],[5],[3,4])):
        boxes = {base(drill['start'][0],height,z)
                 for height,z in zip(drill['heights'][:2],drill['centers'])}
        cases.append((drill['title'],boxes,ids))
    all_open = visit(graph,set())
    for label,blocked,indices in cases:
        reached = visit(graph,blocked)
        for idx in indices:
            goal = posts[idx]
            assert goal in all_open, (label,'unreachable',idx)
            if goal in reached:
                path = [goal]
                while path[-1]: path.append(reached[path[-1]])
                raise ValueError(f'{label} may be bypassed from {path[::-1]}')
    return 1 + sum(len(ids) for _,_,ids in cases)


if __name__=='__main__':
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('data',type=Path,help='Windows game data directory')
    args = cli.parse_args()
    m = level(args.data,'aurora')
    checks = 0
    for lift,speed in [(10.45,5.69),(10.45,8.62),(11.59,8.62),(11.95,5.79)]:
        checks += verify(m,lift,speed)
    print(f"Approach bounds verified for {checks} mutant and roof combinations")

"""Read the dimensional part of the original Dustline arenas without an engine.

Map units are metres, Y is up. The rendered Blender scenery and physical
solids came from the same generator. Decorative trim has no collision.
"""
import ast
from math import atan2, ceil, cos, hypot, pi, sin
from pathlib import Path
import re

ROOT = Path(__file__).resolve().parents[2]
TARGET = ROOT / 'air/assets/levels'
SPECS = {'harbor': 'harbor', 'pass': 'passage', 'quarry': 'quarry'}
LEGACY = {'city': ('astral', '星井古城', [26.9, 24.38]),
          'depot': ('depot', '沙港货场', [29., 26.]),
          'fort': ('main', '日灼要塞', [23., 23.])}


def read_tables(path, keys):
    # This subset is literal data, never run an arbitrary project script.
    constants = dict(re.findall(r'^const (\w+)\s*=\s*(.*?)(?=^const |^func |^var |^#|\Z)',
                                path.read_text(encoding='utf8'), re.M | re.S))
    result = {}
    for key in keys.split():
        raw = re.sub(r'Vector[23]\(([^()]*)\)', r'[\1]', constants[key].strip())
        raw = re.sub(r'START\[(\d+)\]', lambda m: repr(result['start'][int(m[1])]), raw)
        result[key.lower()] = ast.literal_eval(raw)
    return result


def free_spawn(pos, info):
    """Reject starts under a lintel, inside a handrail, or on a ramp."""
    x, y, z = pos
    for cx, cy, cz, w, h, d, _ in info['boxes']:
        if y < cy + h / 2 - .001 and y + 1.86 > cy - h / 2:
            if hypot(max(0., abs(x-cx)-w/2), max(0., abs(z-cz)-d/2)) < .38:
                return False
    for cx, cz, w, d, h, yaw, base, _ in info['stairs']:
        across = (x-cx)*cos(yaw) - (z-cz)*sin(yaw)
        along = (x-cx)*sin(yaw) + (z-cz)*cos(yaw)
        if abs(across) < w/2+.38 and abs(along) < d/2+.38 and base < y+1.87 and y < base+h:
            return False
    return True


def metadata(name):
    arena = read_tables(ROOT / (SPECS[name] + '.gd'),
                        'ID TITLE EXTENTS START POSTS RESERVES AMMO CACHE DRILLS LABELS GAPS GALLERY')
    shape = read_tables(ROOT / 'arenas' / (name + '_shape.gd'), 'SOLIDS STAIRS LADDERS')
    assert arena['id'] == name
    arena['boxes'] = [center+size+[surface] for center, size, surface in shape['solids']]
    arena['stairs'] = shape['stairs']
    arena['ladders'] = [foot+normal+[top] for foot, normal, top in shape['ladders']]
    return spawn_points(arena)


def spawn_points(arena):
    # The first runner faces a climbing route immediately at spawn.
    name = arena['id']
    sx, _, sz = arena['drills'][0]['start']
    safe = []
    for x, y, z in [[sx, 0., sz]] + arena['start'] + arena['reserves']:
        if free_spawn((x, y, z), arena) and all(hypot(x-p['x'], z-p['z']) >= 2. for p in safe):
            safe.append(dict(x=x, y=y, z=z, yaw=round(atan2(x, z), 6) if safe else 0.))
    assert len(safe) >= 16 and safe[0]['x'] == sx and safe[0]['z'] == sz, (name, safe)
    arena['spawns'] = safe
    return arena


def deck_sections(a, b, width, thickness, surface):
    """Keep the air below an inclined plank bridge open.

    Slice the actual tilted rectangle in horizontal strips. Adjacent tops
    differ by at most 5 cm, below the character controller's step height.
    """
    dx, dy, dz = [end-start for start, end in zip(a, b)]
    length = hypot(dx, dz)
    ux, uz = dz/length*width*.5, -dx/length*width*.5
    corners = [(a[0]-ux, a[2]-uz), (a[0]+ux, a[2]+uz),
               (b[0]+ux, b[2]+uz), (b[0]-ux, b[2]-uz)]
    lo = min(z for x, z in corners)
    hi = max(z for x, z in corners)
    steps = ceil(max((hi-lo)/.18, abs(dy)/.044))
    depth = (hi-lo)/steps
    for i in range(steps):
        z = lo+(i+.5)*depth
        edges = []
        for (x1, z1), (x2, z2) in zip(corners, corners[1:]+corners[:1]):
            if min(z1, z2) <= z < max(z1, z2):
                edges.append(x1+(x2-x1)*(z-z1)/(z2-z1))
        assert len(edges) == 2
        x = sum(edges)*.5
        t = ((x-a[0])*dx + (z-a[2])*dz)/(length*length)
        yield [x, a[1]+dy*t-thickness*.5, z, abs(edges[1]-edges[0]),
               thickness, depth+.0002, surface]


def procedural_data(name, shape):
    stem, title, limits = LEGACY[name]
    key = list(LEGACY).index(name)
    keys = 'START POSTS RESERVES' if name == 'fort' else 'START POSTS RESERVES AMMO DRILLS'
    info = read_tables(ROOT / (stem+'.gd'), keys)
    info.update(id=name, title=title, extents=limits)
    info['labels'] = read_tables(ROOT / 'field_map.gd', 'LABELS')['labels'][key]
    info['cache'] = read_tables(ROOT / 'weapon_cache.gd', 'SPAWNS')['spawns'][key]
    info['gallery'] = [info['start'][0], info['start'][1], info['posts'][3]]
    if name == 'fort':
        # This compact arena predates the practice lanes. These are two
        # real stepping crates at the original entrance to the arch.
        info['drills'] = [
            dict(title='南广场双箱', start=[-3., .04, 12.9], heights=[1.1, 1.8],
                 centers=[8.5, 7.], hint='先踩小箱，再跳到前方大木箱'),
            dict(title='南墙跳箱', start=[6.7, .04, 22.3], heights=[1.4],
                 centers=[18.1], hint='跳上木箱后向右转移'),
            dict(title='东街高箱', start=[7.9, .04, 10.45], heights=[1.75],
                 centers=[5.8], hint='起跳后收腿上蓝箱')]
        info['ammo'] = [[1.,0.,7.], [-9.45,3.25,6.3], [2.15,4.65,-3.12], [-2.,2.35,-16.],
                        [-17.,0.,-2.], [18.7,0.,3.3]]
    for table in ('boxes', 'stairs', 'ladders', 'gaps'):
        info[table] = shape[table]
    # Overlapping nested footprints keep each tank round while sharing
    # the existing projectile and foot collision code.
    for x, y, z, r, h in shape['cylinders']:
        for i in range(1, 12):
            angle = i*pi/24
            info['boxes'].append([x, y, z, 2*r*sin(angle), h, 2*r*cos(angle), 'rung'])
    for span in shape['bridges']:
        info['boxes'].extend(deck_sections(*span))

    def clean(value):
        if isinstance(value, list):
            return [clean(v) for v in value]
        return round(value, 6) if isinstance(value, float) else value

    for k in ('boxes', 'stairs', 'ladders', 'gaps'):
        info[k] = clean(info[k])
    return spawn_points(info)

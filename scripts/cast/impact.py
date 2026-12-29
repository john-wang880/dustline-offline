"""Mesh animation for the second set of original Archive 16 performances.

The public entry point matches cast.field.syndrome. All distances below are
centimetres in stage space. Every visible component has ordinary mesh data
and an independent, baked TRS track. Field owns the take windows, keys and
camera bounds. The opacity envelope on the fourth actor still has the exact
breakpoints recorded by cast.interchange and sampler.Clip.
"""
from math import cos, sin, pi, tau, radians, sqrt
from random import Random

from .field import Field, blink, arcstroke
from .bake import keyframe
from .form import (X, Y, Z, O, V, M, R, S, T, at, axis, clamp, ease, mix,
                   upward)
from .perform import lift, strike
from .rig import SIDES


# Main hue, edge and shadow use separate intensities. Keeping the mid-tones
# coloured makes the trails legible in both the filmic and the GL previews.
LIGHTS = {
    'wind':    ('28d7f4', 'b8ffff', '0e63ba'),
    'choir':   ('ff6d24', 'ffdc8b', 'cb351c'),
    'vine':    ('84df21', 'e8ff9f', '36a84a'),
    'silk':    ('7ea2ed', 'dadaff', '6a48b9'),
    'iron':    ('ff6520', 'ffcd61', 'e62716'),
    'orchid':  ('ef337d', 'ffc477', 'ac2673'),
    'matron':  ('34d3b2', 'bfffea', '0d857e'),
    'eclipse': ('ff4910', 'ffbf57', 'ba2514'),
}


def rows(n):
    return [i / n for i in range(n + 1)]


def polar(deg, radius, z=0):
    a = radians(deg)
    return V((radius*cos(a), radius*sin(a), z))


def strand(p, pts, width, ink, hint=Z, oval=1., n=6, bias=0.):
    """A tapered strand or flattened, closed ribbon on a transported frame."""
    sizes = []
    for u in rows(len(pts)-1):
        r = width * (.029 + sin(pi*u)**.72 * (1 + bias*(1-2*u)))
        sizes.append((r, r*oval))
    p.path(pts, sizes, ink, n, hint=hint)


def facet(p, center, size, ink, tip=None, angles=(0, 0, 0)):
    """Cut glass with four broad faces and a short gilded cap."""
    w, d, h = size
    with p.local(at(center, angles)):
        p.emit([(0, 0, -h), (w, 0, 0), (0, d, 0), (-w, 0, 0),
                (0, -d, 0), (0, 0, h)],
               [(0, 1+(j+1)%4, 1+j) for j in range(4)] +
               [(5, 1+j, 1+(j+1)%4) for j in range(4)],
               [ink]*4 + [tip or ink]*4)


def cross(p, size):
    """A bevelled healing mark with a smaller luminous face."""
    edge = [(-.15, .5), (.15, .5), (.15, .15), (.5, .15), (.5, -.15),
            (.15, -.15), (.15, -.5), (-.15, -.5), (-.15, -.15),
            (-.5, -.15), (-.5, .15), (-.15, .15)]
    with p.local(S(size)):
        p.prism(edge, 0, .13, 'aid', .032, 'lime')
        p.prism([(x*.74, z*.74) for x, z in edge], -.065, .015, 'remedy', .004)


def seam(p, r, start, end, z, width, ink, n=28):
    """Low crest with a thin radial cross-section for horizontal wavefronts."""
    coords = [polar(mix(start, end, u), r, z) for u in rows(n)]
    strand(p, coords, width, ink, Z, .34)


def tube_between(p, a, b, radius, ink):
    p.tube(a, b, radius, ink, 7, be=0)


class HighField(Field):
    def __init__(self, book, samples):
        super().__init__(book, samples)
        hue, edge, deep = LIGHTS[book.kind]
        self.art.pal.update({
            'heat': (hue, .04, .28, 2.46),
            'core': (edge, .02, .23, 3.95),
            'deep': (deep, .07, .32, 1.38),
            'wash': (hue, .04, .29, 1.39),
            'edge': (edge, .04, .33, 1.16),
            'tint': (deep, .02, .34, 1.32),
            'dust': (edge, .05, .27, 1.77),
            'gold': ('ffac40', .11, .32, 2.42),
            'brass': ('bf7336', .66, .34, .19),
            'casefx': ('25364b', .61, .35),
            'burn': ('fc4412', .09, .27, 2.96),
            'aid': ('2ce6a7', .03, .32, 2.21),
            'lime': ('52ffa7', .01, .24, 3.46),
            'green': ('1ce197', .01, .22, 1.31),
            'mint': ('46ffae', .01, .29, 1.85),
            'aura': ('45dab0', .03, .31, .77),
            'pane': (deep, .03, .31, .99),
            'mist': (hue, .02, .35, .68),
            'hush': ('8ca8ff', .02, .38, .88),
            'iris': ('f3173c', .03, .21, 3.22),
            'glint': ('ff8669', .01, .21, 4.35),
            'coil': ('04df68', .03, .22, 4.1),
            'spark': ('a0ffd5', .03, .22, 5.93),
        })

    def build(self, group):
        objects, cloud = super().build(group)
        for name, alpha in {
            'wash': .152, 'edge': .337, 'tint': .321, 'dust': .448,
            'green': .261, 'mint': .53, 'aura': .033, 'pane': .049,
            'mist': .019, 'hush': .234,
        }.items():
            mat = self.art.mats.get(name)
            if mat is None:
                continue
            mat.diffuse_color[3] = alpha
            shader = mat.node_tree.nodes.get('Principled BSDF')
            shader.inputs['Alpha'].default_value = alpha
            mat.use_backface_culling = True
        return objects, cloud

    def tip(self, q, side, suffix):
        """Track the real distal joint, tendril or blade instead of the palm."""
        pose = q.pose
        w = self.b.hands
        if self.book.kind == 'matron':
            blade = pose.frame('Hand'+suffix) @ S(w, w, side*w)
            return blade @ at((0, 6.31, 1.31), (-8, 0, 0)) @ V((0, 38.47, -23.34))
        if self.book.kind == 'vine':
            tip = (-2.06*1.43, 34.37*(1 if side < 0 else .8), -6.43)
            return pose.frame('Index3'+suffix) @ S(w, w, side*w) @ V(tip)
        key = 'Middle3'+suffix
        reach = {'wind': 1.78, 'choir': 1.04, 'iron': .87, 'silk': 1.13,
                 'orchid': 1.41, 'eclipse': 2.29}[self.book.kind]
        return pose.frame(key) @ V((0, self.sk.j[key].size + 6.77*reach*w,
                                     -side*3.41*reach*w))

    def sweep(self):
        # Fit two quadratic strokes to the last five tip positions. Each
        # stroke has its own chord (local Z) and curvature (local X), so a
        # turn in a fast cut is visible even with ordinary glTF transforms.
        for side, suffix in SIDES:
            for lag in range(2):
                def cut(i, q, t, s=side, k=suffix, j=lag):
                    n = max(2, i-2*j)
                    a = self.tip(self.frames[n], s, k)
                    mid = self.tip(self.frames[n-1], s, k)
                    b = self.tip(self.frames[n-2], s, k)
                    chord = b-a
                    length = chord.length
                    if length < .015:
                        return M.Identity(4), 0.
                    normal = mid-a-chord*((mid-a).dot(chord)/chord.length_squared)
                    phase = self.frames[n].phase
                    strength = (lift(phase, .21, .366, .519, .677) if s < 0
                                else lift(phase, .463, .577, .723, .824))
                    thickness = strength*ease(length/13)
                    # Collapse a cusp before a slow direction reversal.
                    bend = max(.057, normal.length*.5*ease(length/9))
                    hint = normal if normal.length > .013 else Z
                    return axis(a, b, hint), (bend, thickness, length/100)

                name = ('镰锋' if self.book.kind == 'matron' else '爪锋') + suffix
                p = self.body(name + (' · 回光' if lag else ' · 斩线'),
                              'heavy light' if side < 0 else 'heavy', cut)
                d = 1.02 if self.book.kind == 'matron' else .81
                steps = rows(13)
                center = [V((8*u*(1-u), 0, u*100)) for u in steps]
                profile = [.061 + sin(pi*(u+lag)/2)**.79 for u in steps]
                p.path(center, [(d*v, .71*d*v) for v in profile],
                       'dust' if lag else 'core', 7, hint=Y)
                p.path(center, [(2.47*d*v, .19*d*v) for v in profile],
                       'wash', 6, hint=Y)
                for s in (-1, 1):
                    pts = [v+Y*(s*(.37+2.83*sin(pi*u))) for u, v in zip(steps, center)]
                    strand(p, pts, .34*d, 'edge' if lag else 'heat', Y, .8)

    def barrier(self, key='shell'):
        if key == 'ward':
            return self.ward()
        # The shared protective shell has six overlapping, translucent scales.
        # Unlike the mother's personal ward it is symmetrical around the feet.
        radius = max(self.h, .88)
        center = V((0, -8.41, 95*radius))

        def envelope(i, q, t):
            g = radius*q.event
            u = ease((t-.246)/.194)
            return T(center), (g*(.66+.34*u), g*(.66+.34*u), g)

        p = self.body('能量外壳 · 罩面', 'shell', envelope)
        p.orb(O, (94, 94, 94), 'aura', 42, 22)
        # Low rear bands describe depth without washing colour over the face.
        for j in range(4):
            with p.local(R('Z', 43.2*j+4.7)):
                for k in range(4):
                    latitude = -52.5+35*k
                    line = [polar(39*u, 94*cos(radians(latitude)), 94*sin(radians(latitude)))
                            for u in rows(13)]
                    strand(p, line, .34, 'green', Z)
                    facet(p, line[0], (.54, .58, .91), 'mint', 'aid')
                pts = [polar(0, 94*cos(a), 94*sin(a)) for a in
                       [radians(-56+112*u) for u in rows(22)]]
                strand(p, pts, .26, 'green', Y)

        def scales(i, q, t):
            m, scale = envelope(i, q, t)
            return m @ R('Z', 16*sin(4*pi*t)), scale

        p = self.body('能量外壳 · 六瓣', 'shell', scales)
        for j in range(6):
            a = 60*j
            for side in (-1, 1):
                # The ribs end near the poles and bend away from the centre.
                pts = []
                front = side > 0 and j in (4, 5)
                for u in rows(15):
                    lat = radians(side*(14+(23 if front else 58)*u))
                    pts.append(polar(a+17*u, 94.4*cos(lat), 94.4*sin(lat)))
                strand(p, pts, .37, 'green' if front else 'mint', X)
                strand(p, pts, 1.44 if front else 2.07,
                       'aura' if front else 'green', polar(a+90, 1), .122)
                p.orb(pts[-1], (.54, .54, .61), 'aid', 7, 4)
                with p.local(T((0, 0, side*88.46))):
                    arcstroke(p, 31.37, a, a+49, 'mint', .349, 0, 13)
                # Small, open hexagons below the waist indicate the overlap.
                with p.local(R('Z', a) @ T((0, -81.21, -48.17)) @ R('X', 31)):
                    if side < 0:
                        for l in range(6):
                            p.path([polar(60*l+30+60*u, 7, 0).xzy for u in (0, 1)],
                                   .31, 'aid', 5)
                        facet(p, O, (.94, .68, 1.51), 'mint', 'aid')

        def stamp(i, q, t):
            return at((0, -6, 1.14), (0, 0, 88*t)), radius*q.event

        p = self.body('能量外壳 · 下缘', 'shell', stamp)
        p.hoop(O, Z, 62, .41, 'aid', 72, 6)
        for j in range(6):
            a = j*60
            arcstroke(p, 65, a-18, a+24, 'lime', .61, .19, 17)
            arcstroke(p, 68.7, a-28, a+7, 'green', .47, .24, 13)
            for d in (-1, 1):
                with p.local(R('Z', a+32+3*d)):
                    p.box((62, 0, .31), (5.17, .83, .43), 'aid', .089, (0, 0, 17*d))

    def serum(self):
        """A travelling antidote sweep. Keep the historic English take key."""
        size = self.h

        def scan(i, q, t):
            u = ease((t-.264)/.581)
            k = lift(t, .22, .373, .696, .864)
            return at((0, -9, size*(8.36+143*u)), (0, 0, 199*t)), k

        p = self.body('解药 · 扫掠', 'serum', scan)
        p.hoop(O, Z, 49.3, .53, 'aid', 64, 6, ratio=.88)
        p.hoop((0, 0, 3.86), Z, 49.3, .28, 'remedy', 64, 5, ratio=.88)
        for j in range(4):
            a = j*90
            arcstroke(p, 52, a-35, a+28, 'mint', 1.11, 1.72, 19)
            for k in range(3):
                v = polar(a+41+5*k, 52, 1.42)
                p.orb(v, (.52, .47, .84), 'remedy', 6, 4)

        for s in (-1, 1):
            def marks(i, q, t, s=s):
                u = ease((t-.281)/.559)
                f = lift(t, .304, .423, .654, .837)
                a = 158 if s < 0 else 24
                return T(polar(a, 53, 37+size*(92*u+6*s)) - Y*39), f

            p = self.body('解药 · 恢复'+('.R' if s < 0 else '.L'), 'serum', marks)
            cross(p, 10.11)
            for j in range(2):
                with p.local(T(((-1)**j*9.57, 1.71, -11.7-19.1*j))):
                    cross(p, 6.16-1.18*j)
            for j in range(5):
                pts = [(3.54*j-8, j*.37, z-1.71*j) for z in (-9, -17, -27)]
                strand(p, pts, .31 if j%2 else .21, 'mint', X)

        def dual(i, q, t):
            u = ease((t-.232)/.623)
            f = lift(t, .231, .403, .668, .841)
            return at((0, -7, 2.16+71*u), (0, 0, 147*u)), (f, f, f*size)

        p = self.body('解药 · 螺旋', 'serum', dual)
        for j in range(2):
            a = 180*j
            pts = [polar(a+171*u, 47+6*cos(2.1*pi*u), 72*u) for u in rows(33)]
            strand(p, pts, 1.49, 'green', Z, .22)
            strand(p, pts, .41, 'aid', Z)
            for k in range(9):
                v = polar(a+17*k+8*cos(1.71*k), 46+7*sin(k), k*8.15+7.4)
                facet(p, v, (.63, .53, 1.71), 'mint', 'lime')

    def whirl(self):
        """Two shoulder wakes, a delayed slipstream and alternating heel sprays."""
        for side, suffix in SIDES:
            # Sample the previous shoulder line to let the tip lag a torso
            # turn. The emitter itself stays fixed on the moving scapula.
            def root(q, s=side, k=suffix):
                key = 'Mantle'+k
                return q.pose.move(key) @ (self.sk.pos(key) + V((-s*2.6, 4.5, 1.6)))

            for j in range(2):
                def stream(i, q, t, anchor=root, s=side, j=j):
                    a = anchor(q)
                    past = anchor(self.frames[max(0, i - 4 - j)])
                    b = a.lerp(past, .71)
                    angle = -s*(9 + j*4) - .46*(b.x-a.x)
                    roll = 1.6*cos(t*tau*3+s*.81) + .3*(b.z-a.z)
                    delay = .037*j + .019*(s+1)
                    f = lift(t-delay, .23, .385, .695, .872)
                    length = f*(.95 + .06*cos(t*tau*2 + s*1.44 + j*.62))
                    m = T(a) @ R('Z', angle) @ R('X', roll)
                    return m, (f, length, f*(.94 + .13*sin(t*tau*3 + s)))

                p = self.body(('肩胛风切' if not j else '背风涡')+suffix, 'whirl', stream)
                span = (148 if side < 0 else 129) * (1 - .21*j)

                def flow(u):
                    x = side*(6.4*sin(u*pi*.83) - 5.6*sin(2.1*pi*u)*u)
                    z = (12.4*sin(u*pi*1.3) + 21*u**2
                         if not j else -23.7*sin(u*pi*.68) - 7.3*sin(u*2*pi))
                    return V((x, span*u, z))

                line = [flow(u) for u in rows(26)]
                if not j:
                    strand(p, line, 3.61, 'wash', Z, .12, 8, .28)
                    edge = [flow(u) + Z*3.17*sin(u*pi)**.72*(1+.23*(1-2*u))
                            for u in rows(26)]
                    strand(p, edge, .87, 'heat', Z, .71, 7, .15)
                    strand(p, [flow(u*.63) + Z*(1.62*sin(pi*u)) for u in rows(19)],
                           .67, 'core', Z, .51, 6, .27)
                    strand(p, [flow(.34+.65*u) - Z*(2.13+6.7*sin(pi*u))
                               for u in rows(19)], .64, 'deep', Z)
                else:
                    strand(p, line, 1.05, 'heat', Z, .35, 6, .43)
                    strand(p, [v + V((side*2.76, 2.14, 1.7)) for v in line],
                           2.02, 'wash', Z, .25, 6, .15)
                    strand(p, [flow(u*.81) - Z*(.58+2.6*sin(pi*u)) for u in rows(18)],
                           .39, 'edge', Z)
                for k in range(5):
                    u = .12 + .149*k
                    start = flow(u) + V((side*(3.3+4*cos(2*k)), 3, (-1)**k*(6+2*k)))
                    end = start + V((side*1.6, 7.7+4.6*k, 1.6*sin(k*8)))
                    strand(p, [start, start.lerp(end, .28), end],
                           .52-.038*k, 'core' if k == 1 else 'edge', Z, .62)

            # Staggered, low white spray follows each push against the floor.
            def push(i, q, t, s=side, k=suffix):
                a = q.pose.start('Foot'+k)
                pulse = .5 + .5*s*cos(4*pi*t-.119)
                f = lift(t, .26, .39, .73, .9)
                return at((a.x+s*4, a.y+3, 1.6), (0, 0, -s*9)), (
                    f, f*(.52+.58*pulse), f*(.57+.54*pulse))

            p = self.body('蹬地尾流'+suffix, 'whirl', push)
            for k in range(3):
                pts = [(side*(2+3*k+u*12), (76+k*8)*u,
                        1.21+1.2*k+(13+6.48*k)*u**2.2) for u in rows(16)]
                strand(p, pts, .91 if not k else .78,
                       ('core', 'heat', 'wash')[k], Z, .66, bias=.35)
            for k in range(9):
                a = V((side*(3.3+6*sin(4*k)), 7+6*k, 1.7+k*1.8))
                facet(p, a, (.51, .39, 1.4+sin(k)), 'edge' if k%3 else 'heat',
                      angles=(-73+k*2, 3.4*k, 4*k))

    def howl(self):
        # One acoustic pulse has two cues. The small disturbed air volume
        # follows the mouth. The much broader wave expands about both feet.
        for j in range(3):
            start = .284 + .126*j

            def rumble(i, q, t, start=start, j=j):
                u = clamp((t-start)/.421)
                r = (.17+.88*(1-(1-u)**1.42))
                fade = lift(u, 0., .249, .58, 1.)
                return at((0, -1.8, 1.19), (0, 0, 36*j+17*u)), (r, r, fade)

            p = self.body('环向声压 '+str(j+1), 'howl', rumble)
            for k in range(6):
                a = 60*k
                seam(p, 108, a-1, a+61, .4, .97, 'heat' if j == 0 else 'dust')
                seam(p, 102, a+3, a+54, 1.3, .79, 'edge')
                seam(p, 111, a+12, a+52, .1, .63, 'wash')
                # Breaking crests are translucent so they cannot read as a wall.
                points = [polar(a+60*u, 104+1.9*sin(4*pi*u),
                                2.8+1.8*cos(pi*2*u)+4.2*sin(pi*u)**3)
                          for u in rows(22)]
                strand(p, points, 2.52, 'wash', Z, .083, 6)
                for l in range(5):
                    b = a+3+10.88*l
                    h = 3.5+8*sin(1.71*k+2.21*l)**6
                    strand(p, [polar(b, 106, .4), polar(b+.4, 108, h*.32),
                               polar(b, 110, h)], .47, 'dust', Z, .67)

            def voice(i, q, t, start=start):
                u = clamp((t-start+.017)/.33)
                k = lift(u, 0, .227, .61, 1)
                d = V((0, -1, .159))
                center = self.mouth(q) + d*(5+71*u)
                f = .16 + .84*u
                return upward(d, X, center), (f, f, k)

            p = self.body('喉音波腹 '+str(j+1), 'howl', voice)
            for k in range(4):
                a = 90*k + 17*j
                seam(p, 36, a-3, a+94, .9, 1.37, 'heat')
                seam(p, 35, a+8, a+73, -.96, .84, 'core')
                # A short, rounded compression ridge and a fine rippling rim.
                coords = [polar(a+90*u, 38+1.9*sin(4*pi*u), -2.5*sin(pi*u))
                          for u in rows(18)]
                strand(p, coords, 2.78, 'wash', Z, .54)
                for v in range(5):
                    b = a+7+7.7*v
                    r = 41 + 4*sin(v*2.71+k)**2
                    strand(p, [polar(b, 36, -1), polar(b, 39, -.1),
                               polar(b, r, 2.9)], .71, 'edge', Z)

        def throat(i, q, t):
            f = lift(t, .23, .351, .698, .851)
            k = f*(.93 + .17*cos((t-.31)*tau/.126))
            return upward((0, -1, .157), X, self.mouth(q)), (k, k, f)

        p = self.body('起声', 'howl', throat)
        p.orb((0, 0, 2.2), (5.6, 4.1, 5.4), 'wash', 14, 7)
        for j in range(8):
            a = 45*j
            pts = [polar(a+6*sin(pi*u), 1.42 + u*(11 + 2*cos(j*2)),
                         1.4 + (21 + 7*sin(j*3.5))*u) for u in rows(12)]
            strand(p, pts, .62 if j%2 else .38, 'core' if j%2 else 'heat', X)

    def snare(self):
        """A cast bolus, short broken silk and a separate catching canopy."""
        # One sampled release point, independent of all subsequent head motion.
        n = self.book.location('snare', .386)
        release = self.frames[n-1]
        origin = self.mouth(release, True)
        birth = release.phase

        def flight(q, t):
            u = clamp((t-birth)/.462)
            a = origin if t >= birth else self.mouth(q, True)
            c = a + V((3*u, -184*u, 23*u-46*u*u))
            tangent = V((3, -184, 23-92*u))
            return upward(tangent, X, c), u

        def seed(i, q, t):
            m, u = flight(q, t)
            f = lift(t, .235, .403, .74, .906)
            k = f*(.69+.34*strike(t, .259, .481, .682))
            return m @ R('Z', 223*u), (k, k, k*(1+.54*sin(pi*u)))

        p = self.body('缠丝种核', 'snare', seed)
        p.orb(O, (6.5, 6.5, 7.9), 'deep', 18, 10)
        p.orb(O, (7.1, 7.1, 8.55), 'wash', 16, 8)
        for k in range(6):
            with p.local(R('Z', k*60)):
                pts = [polar(70*u, 7.24*sin(pi*u)**.69, -7.92+15.84*u)
                       for u in rows(14)]
                strand(p, pts, 1.35, 'core' if k%3 == 1 else 'heat', X, .67)
                p.orb((6.17, 4.1, .23), (.84, .96, .93), 'core', 8, 5)

        def jet(i, q, t):
            m, u = flight(q, t)
            a, b = self.mouth(q, True), m.translation
            # Pinch off the wake before the first spoke can emerge.
            k = lift(t, birth, birth+.038, .442, .476)
            d = (b-a).length
            if d < .1:
                return M.Identity(4), 0.
            start = a.lerp(b, .17+.83*ease((t-.393)/.091))
            return axis(start, b), (k, k, (b-start).length/40)

        p = self.body('弹尾收丝', 'snare', jet)
        for k in range(4):
            strand(p, [polar(90*k+43*u, 3.66+1.12*sin(pi*u), 40*u)
                       for u in rows(10)], .63, 'edge' if k%2 else 'heat', X, .5)

        def unfold(i, q, t):
            m, u = flight(q, t)
            f = lift(t, .502, .69, .783, .941)
            spring = 1+.057*strike(t, .615, .694, .788)
            z = lift(t, .502, .584, .85, .936)
            # The canopy catches air and turns outward as the ribs fill.
            catch = m @ R('Y', 11*f) @ R('X', -8*f)
            return catch @ R('Z', 14+192*u-77*u*u), (f*spring, f*spring, z)

        p = self.body('伞状捕网', 'snare', unfold)

        def spoke(k, u):
            # Spines curl forward while each hanging web ties two real ribs.
            theta = (360/7)*k + 13*u*u - 5*sin(pi*u)
            r = 3 + (43 + 3.12*cos(4.01*(k%7)))*u
            z = 1.6-6*sin(pi*u)+12*u**3
            return polar(theta, r, z)

        for k in range(7):
            tip = spoke(k, 1)
            pts = [spoke(k, u) for u in rows(19)]
            pts.extend([tip+polar(360*k/7+85, 4, 4), tip+polar(360*k/7+126, 7, 7)])
            strand(p, pts, 1.31, 'heat', Z, .74, bias=.31)
            strand(p, [spoke(k, u) + Z*1.12 for u in rows(14)],
                   .53, 'core', Z, .63, bias=.19)
            for j, u in enumerate((.331, .584, .837)):
                a, b = spoke(k, u), spoke(k+1, u)
                sag = V((0, 0, -1.4 + .17*j))
                mid = a.lerp(b, .5)*(.83+.024*j) + sag
                pts = [a.lerp(mid, t).lerp(mid.lerp(b, t), t) for t in rows(9)]
                p.path(pts, [.55-.21*sin(pi*t) for t in rows(9)],
                       ('edge', 'heat', 'dust')[j], 5)
                if j == 2:
                    p.orb(a, (1.31, 1.31, 1.44), 'core', 8, 5)
                    arc = [v + Z*(.51+.99*sin(t*pi)) for v, t in zip(pts, rows(9))]
                    strand(p, arc, .29, 'heat')
            p.orb(tip, (.94, .94, 1.29), 'heat', 8, 5)

        def droplets(i, q, t):
            m, u = flight(q, t)
            k = lift(t, .368, .46, .679, .891)
            return m @ R('Z', -58*u), (k*(.3+.95*u), k*(.3+.95*u), k)

        p = self.body('离散液滴', 'snare', droplets)
        rng = Random(3117)
        for j in range(17):
            d = 9+30*rng.random()
            x, y, z = polar(137.5*j, 4+d*.61, -d)
            f = rng.uniform(.42, 1.09)
            p.orb((x, y, z), (f, f, f*rng.uniform(1.6, 3.1)),
                  'dust' if j%3 else 'heat', 7, 4)
            if j%3:
                strand(p, [(x, y, z), (x*.93, y*.92, z-3), (x*.8, y*.81, z-7)],
                       .32, 'edge', X)

    def silhouettes(self):
        """Sample narrow rim strokes from the actual rest meshes.

        Each strip is rigidly carried by its dominant joint. Use only a few
        sectors of each contour. Full loops would defeat the disappearance.
        """
        plan = {
            'Crown': (28, 78),
            'UpperArm.R': (89, 191), 'LowerArm.R': (130, 203),
            'Hand.R': (167, 227), 'UpperArm.L': (-16, 56),
            'LowerArm.L': (-41, 15), 'Hand.L': (-72, 36),
            'Hips': (166, 201), 'UpperLeg.L': (-18, 47),
            'LowerLeg.L': (-28, 17), 'LowerLeg.R': (159, 213),
            'Foot.L': (-143, -26), 'Toes.L': (117, 294),
        }
        sample = self.frames[self.book.location('fade', .465)-1]
        points = {name: [] for name in plan}
        for obj in self.models:
            ids = {g.index: g.name for g in obj.vertex_groups if g.name in plan}
            if not ids:
                continue
            for v in obj.data.vertices:
                g = max(v.groups, key=lambda q: q.weight, default=None)
                if g and g.weight >= .54 and g.group in ids:
                    points[ids[g.group]].append(v.co*100.)

        eye = V((.42, -1., .17)).normalized()
        right = Z.cross(eye).normalized()
        up = eye.cross(right)
        for n, (name, (lo, hi)) in enumerate(plan.items()):
            if not points[name]:
                continue
            inverse = sample.pose.move(name).to_3x3().transposed()
            path = []
            for u in rows(22):
                a = radians(mix(lo, hi, u))
                ray = inverse @ (right*cos(a) + up*sin(a))
                v = max(points[name], key=ray.dot) + ray*.37
                if not path or (path[-1]-v).length > .29:
                    path.append(v)
            if name.startswith('LowerLeg'):
                # A boot often has only two extreme points along its straight
                # outer edge. Slice the shaft first to follow the actual calf.
                base = self.sk.pos(name)
                bone = self.sk.tail(name)-base
                depth = [(v, (v-base).dot(bone)/bone.length_squared) for v in points[name]]
                normal = inverse @ (right*(1 if name.endswith('.L') else -1)+eye*.32)
                path = []
                for u in rows(9):
                    ring = [v for v, height in depth if abs(height-(.08+.82*u)) < .054]
                    if ring:
                        v = max(ring, key=normal.dot)+normal*.36
                        if not path or (v-path[-1]).length > .42:
                            path.append(v)
            if len(path) < 3:
                continue
            pivot = sum(path, O.copy()) / len(path)
            foot = name in ('Toes.L', 'Foot.L')
            head = name in ('Head', 'Crown')

            def follow(i, q, t, name=name, point=pivot, n=n, foot=foot):
                lead = .274 + n*.0047
                exit = .759 - .043*sin(1.4*n)
                k = lift(t, lead, lead+.096, exit, exit+.116)
                m = q.pose.move(name) @ T(point)
                return (T((0, 0, 1.17)) @ m if foot else m), k

            p = self.body('冷边 · '+name, 'fade', follow)
            coords = [v-pivot for v in path]
            strand(p, coords, .36 if foot else .145 if head else .245,
                   'edge' if foot else 'hush', Z, .76)
            if (n%4 == 1 and not head) or foot:
                pts = [v-pivot+V((-.3, .11, .71)) for v in path]
                strand(p, pts, .128, 'hush', Z)
            p.orb(coords[-1], (.24, .24, .24), 'hush', 6, 4)

    def fade(self):
        for curve in blink(self.models):
            keyframe(curve, range(1, self.count+1),
                     [1-.95*q.event if q.mode == 'fade' else 1. for q in self.frames])
        self.silhouettes()

        # The two head designs do not share eye depth. Measure the centre
        # of each emissive iris once in rest space, then rotate it with Head.
        # Give each iris its own pivot so a fade cannot move the eyes apart.
        origin = self.sk.pos('Head')
        eyes = {s: [] for s, _ in SIDES}
        for obj in self.models:
            if not obj.vertex_groups.get('Head'):
                continue
            mesh = obj.data
            slots = {i for i, m in enumerate(mesh.materials)
                     if m.name.split(' ')[-1] == 'glow'}
            verts = {v for f in mesh.polygons if f.material_index in slots for v in f.vertices}
            for v in sorted(verts):
                pos = mesh.vertices[v].co*100.
                local = (pos-origin)/self.b.skull
                if 1 < abs(local.x) < 5 and 9 < local.z < 14 and local.y < -6:
                    eyes[1 if local.x > 0 else -1].append(pos)
        for s, suffix in SIDES:
            center = origin + V((3.27*s, -9.97, 12.14))*self.b.skull
            if eyes[s]:
                center = sum(eyes[s], O.copy())/len(eyes[s])

            def iris(i, q, t, center=center):
                state = q.pose.move('Head') @ T(center)
                return state, self.b.skull*lift(t, .244, .367, .779, .909)

            p = self.body('绛色瞳光'+suffix, 'fade', iris)
            with p.local(S(s, 1, 1)):
                p.orb((0, -.12, 0), (1.13, .28, .51), 'iris', 16, 8,
                      angles=(0, -9, 11))
                p.orb((.04, -.41, .09), (.34, .18, .26), 'glint', 12, 7)
                strand(p, [(-1.87, -.21, -.2), (.34, -.27, .08),
                           (1.91, .26, .41), (4.04, 1.77, .8),
                           (5.87, 4.53, .67)], .293, 'iris', Z, .72)
                strand(p, [(-.66, -.31, .03), (2.44, .34, .03),
                           (7.2, 4.69, .22)], .103, 'glint', Z, .68)

        # Small refractions descend and split outward as the body vanishes.
        # The return lifts a second set of cooler flecks from ankle height.
        for j in range(2):
            def scatter(i, q, t, j=j):
                u = ease((t-(.603 if j else .242))/.315)
                k = sin(pi*u)**.81
                c = q.pose.start('Hips')
                a = V((c.x, c.y-8, 9 + 78*(u if j else 1-u)))
                return T(a) @ R('Z', -18+56*u), (k, k, k)

            p = self.body(('折光沉降', '轮廓复现')[j], 'fade', scatter)
            rng = Random(441+j)
            for k in range(43):
                a = 137.5*k
                r = rng.uniform(22, 43)
                z = rng.uniform(1, 31)
                d = rng.uniform(.23, .86)
                point = polar(a, r, z)
                facet(p, point, (d, d*.58, d*2.63), 'hush',
                      'edge' if k%5 == 0 else 'hush', (6, 23, a))
                if k%4 == 0:
                    pts = [polar(a+26*u, r-4.1*sin(pi*u), z+13*u) for u in rows(10)]
                    strand(p, pts, .127, 'hush')

    def block(self):
        """A forward-only projection. The right forearm leads both stances."""
        def open_plane(i, q, t):
            hand = q.pose.start('Hand.R')
            hip = q.pose.start('Hips')
            duck = lift(t, .54, .68, .768, .945)
            kick = strike(t, .476, .526, .597)
            width = lift(t, .272, .394, .775, .907)
            height = lift(t, .241, .356, .802, .936)
            # The illuminated rail is one cm thick. Its lower edge stands
            # about 29 cm high, then follows the squat down to about 4 cm.
            center = V((mix(hip.x, hand.x, .071), hand.y-34.6+1.15*kick,
                        69+29.98-25*duck))
            loc = (hand-Y*9).lerp(center, height)
            return T(loc) @ R('Z', 3.7), (.951*width, width, height)

        def surface(x, z, offset=0):
            return V((x, .00344*x*x+offset, z))

        p = self.body('前盾 · 弧面', 'block', open_plane)
        # Angled shoulders leave sight lines through the upper half. A deep
        # rim and tiny orange edge markings carry the darker lower panel.
        ridge = [(0, 67), (8, 67), (11, 69), (27, 69), (36, 69),
                 (42, 64), (50, 56), (55, 51)]
        for s in (-1, 1):
            with p.local(S(s, 1, 1)):
                for (x, h), (y, g) in zip(ridge, ridge[1:]):
                    p.emit([surface(x, -h), surface(y, -g),
                            surface(y, g), surface(x, h)], [(0, 1, 2, 3)], 'pane')
                    for d in (-1, 1):
                        tube_between(p, surface(x, h*d), surface(y, g*d), 1.04, 'heat')
                for j, (a, b) in enumerate([(-51, -35), (-35, -28), (-28, 28),
                                            (28, 35), (35, 51)]):
                    tube_between(p, surface(55, a), surface(55, b),
                                 (1.12, .43, .94, .43, 1.12)[j], 'heat')
                for z in (-41, -23, 3, 48):
                    x0 = 17 if z in (3, -23) else 0
                    pts = [surface(mix(x0, 48, u), z) for u in rows(9)]
                    strand(p, pts, .16, 'tint', Z)
                for x in (19, 36):
                    pts = [surface(x, z) for z in (-63, -26, 41, 62)]
                    strand(p, pts, .138, 'tint', X)
                for d in (-1, 1):
                    with p.local(S(1, 1, d)):
                        # Split rim, stop tabs, three dark hazard notches.
                        pts = [surface(x, z, -.41) for x, z in (
                            (7, 63), (33, 63), (49.3, 46.7), (49.3, 22))]
                        p.path(pts, [.3, .73, .73, .23], 'core', 7)
                        p.path([surface(x, z, -.35) for x, z in (
                            (2, 59), (30, 59), (44, 45), (44, 32))],
                            [.06, .41, .41, .06], 'dust', 5)
                        p.prism([(32.7, 65), (35, 65), (51, 49),
                                 (51, 46.3), (46, 51)], 5.11, .82, 'gold', .22, 'core')
                        for j in range(4):
                            x = 13+4.37*j
                            p.prism([(x, 65), (x+1.4, 65), (x+3.4, 67.6),
                                     (x+2, 67.6)], surface(x, 65).y, .9,
                                    'gold' if j%2 else 'core', .15)
                        for j in range(3):
                            z = 17+6.37*j
                            p.prism([(51, z), (53, z+2), (53, z+5), (51, z+3)],
                                    9.25, .68, 'core' if j == 1 else 'gold', .1)
                p.prism([(50, -12), (54, -15), (54, 15), (50, 12)], 9.19,
                        .86, 'deep', .2, 'gold')
                for z in (-7, 0, 7):
                    p.orb((52, 8.68, z), (.86, .49, .86), 'core', 8, 5)
                # Lower crest with a clear centre above it for the sight line.
                p.path([surface(x, z, -.56) for x, z in (
                    (0, -41), (14, -31), (14, -15), (0, -10))],
                    [.88, .73, .65, .48], 'heat', 7)
                p.path([surface(x, z, -.36) for x, z in (
                    (0, -45), (17.4, -32.8), (17.4, -15))],
                    [.27, .24, .12], 'dust', 6)
                for z in (-17.1, -24.1):
                    p.prism([(0, z), (9.4, z-4), (9.4, z-6.2), (0, z-2.72)],
                            -.14, .54, 'core', .14)
        facet(p, (0, -.47, -32), (1.12, .71, 2.14), 'gold', 'core')

        # Offset of the right lens in the rigid bracer from Fitting.emitter.
        mount = axis(self.sk.pos('Hand.R'), self.sk.pos('LowerArm.R'))
        mount = mount @ S(-self.b.hands, self.b.hands, self.sk.j['LowerArm.R'].size/30)
        lens = mount @ R('Z', 93) @ V((0, -13.61-.913*3.14, 5.11))

        def link(i, q, t):
            m, size = open_plane(i, q, t)
            start = q.pose.move('LowerArm.R') @ lens
            stop = m @ surface(-28*size[0], 26*size[2], .5)
            k = lift(t, .283, .404, .782, .871)
            return axis(start, stop), (k, k, (stop-start).length/36)

        p = self.body('前盾 · 腕部投影', 'block', link)
        for j in range(4):
            pts = [polar(j*90+22*u, 1.03+u*u*5.11, 36*u) for u in rows(9)]
            strand(p, pts, .343, 'edge', X)
        p.hoop((0, 0, 35), Z, 6.08, .237, 'dust', 26, 6)

        def impact(i, q, t):
            m, _ = open_plane(i, q, t)
            contact = m @ T(surface(19, 17, -2.4)) @ R('Z', 7.5)
            return contact, strike(t, .467, .537, .674)

        p = self.body('前盾 · 受击火花', 'block', impact)
        p.orb((0, -.54, 0), (2.99, 1.47, 2.99), 'core', 13, 7)
        p.orb(O, (6.67, 1.98, 6.67), 'wash', 14, 7)
        rng = Random(524)
        for j in range(21):
            with p.local(R('Y', 137.51*j)):
                length = rng.uniform(7.6, 24.6)
                d = rng.uniform(1.3, 17.1)
                pts = [(.8, -.4, 0), (length*.32, -d*.43, .07),
                       (length*.72, -d*.81, .39), (length, -d, .62)]
                strand(p, pts, rng.uniform(.26, .748), ('core', 'heat', 'edge')[j%3],
                       Z, .69, bias=.58)
                if j%3:
                    facet(p, (length+2, -d-1.17, .84), (.33, .52, 1.29),
                          'gold', 'core', (0, 80, -11))
        for j in range(2):
            def ripple(i, q, t, j=j):
                m, _ = impact(i, q, t)
                u = clamp((t-.463-.061*j)/.22)
                k = sin(pi*u)**.72
                return m @ R('X', 90) @ R('Z', 42*u+28*j), (u, u, k)

            p = self.body('前盾 · 衍波 '+str(j+1), 'block', ripple)
            for a in (0, 120, 240):
                seam(p, 33, a, a+103, .4, 1.22, 'edge')
                seam(p, 37, a+7, a+81, .1, .78, 'heat')

    def gate(self):
        """Two fixed healing positions and an arched wake behind the costume."""
        travel = 82*self.h
        for j in range(2):
            side = 2*j-1
            label = '出发' if not j else '抵达'
            off = V((travel*j, 0, 1.74))

            def circle(i, q, t, s=side, off=off, j=j):
                dt = t-.091*j
                f = lift(dt, .117, .302, .626, .84)
                return T(off) @ R('Z', s*(113*t+51*ease((t-.29)/.25))), f

            p = self.body('绯环 · '+label, 'gate', circle)
            p.hoop(O, Z, 34.6, .573, 'heat', 68, 7)
            p.hoop((0, 0, .38), Z, 32.7, .258, 'core', 57, 5)
            for k in range(6):
                a = k*60
                arcstroke(p, 38, a-24, a+24, 'gold', .49, .21, 16)
                arcstroke(p, 39.6, a-19, a+18, 'heat', .74, .67, 12)
                for s in (-1, 1):
                    coords = [polar(a + 23*s*sin(pi*u), 8.1+23.7*u, .09)
                              for u in rows(12)]
                    strand(p, coords, .37, 'heat', Z, .85)
                facet(p, polar(a+30, 37, 1.27), (.85, .91, 1.63), 'gold', 'core')
                for l in (0, 1):
                    pos = polar(a+30, 36+3*l, .02)
                    p.orb(pos, (.43, .43, .43), 'core', 6, 4)

            def petals(i, q, t, s=side, off=off, j=j):
                u = clamp((t-.19-.11*j)/.587)
                fade = lift(u, .041, .27, .583, .98)
                r = fade*(.793+.286*u)
                return T(off+Z*(3.52*u)) @ R('Z', 24*s*u), (r, r, fade)

            p = self.body('绯瓣 · '+label, 'gate', petals)
            # Translucent, open flame shapes stay behind the forward leg.
            for k in range(6):
                a = 39*k-14
                height = 21.5+18*sin(1.61*k+2.44)**2
                points = [polar(a+23*side*u, 29+6*u+3*sin(pi*u), height*u)
                          for u in rows(14)]
                strand(p, points, 3.7, 'wash', polar(a+90, 1), .12)
                strand(p, points, .47, 'heat', X, .59)
                facet(p, points[-1]+Z*1.67, (.54, .84, 1.67), 'gold', 'core',
                      (4.1, side*11, a))
                for l in (0, 1, 2):
                    v = polar(a+14+l*7.83, 31+3.62*cos(6.72*k+l),
                              17.38+(k+3*l)**1.62)
                    p.orb(v, (.49, .49, .73), 'dust' if l else 'heat', 6, 4)

            def heal(i, q, t, s=side, off=off):
                u = ease((t-.302)/.467)
                f = lift(t, .329, .481, .659, .864)
                # Leave room for the landing boot at the second position.
                side = 49.7 if s > 0 else 31.8
                c = off + V((s*(side+2.71*sin(pi*u)), -44, 12.4+69*u))
                return T(c) @ R('Z', -s*8), f*(1+.068*sin(6*tau*t))

            p = self.body('治疗点 · '+label, 'gate', heal)
            cross(p, 11.7)
            with p.local(R('X', 90)):
                for a in (0, 180):
                    arcstroke(p, 8.97, a+31, a+153, 'aid', .38, 0, 19)
                    arcstroke(p, 10.4, a+21, a+62, 'mint', .27, 0, 11)
            for k in (-1, 1):
                pts = [(k*(5+3.8*u)-side*6.41*u, 1.93+7*u, -23*u-6.3) for u in rows(8)]
                strand(p, pts, .41, 'mint', X, .53)
                facet(p, (k*9.41, 2.14, -14), (.66, .66, 1.28), 'lime', 'aid')
            facet(p, (0, .1, -11.1), (.51, .51, .88), 'aid', 'lime')

        def bridge(i, q, t):
            u = ease((t-.268)/.203)
            f = lift(t, .273, .424, .521, .734)
            return T((0, 5.71, 2.86)), (u, f, f)

        p = self.body('引渡双绦', 'gate', bridge)
        for j in (-1, 1):
            def ribbon(u):
                x = travel*ease(u) + j*5*sin(tau*u)
                y = 8 + j*9.12*sin(tau*u)
                z = (89+j*7.71)*sin(pi*u)**.877 + j*12*sin(2*pi*u)
                return V((x, y, z))

            path = [ribbon(u) for u in rows(33)]
            strand(p, path, 3.38, 'wash', X, .12)
            strand(p, path, .88, 'heat', X, .61)
            strand(p, [v + X*1.8 + Z*1.73 for v in path], .294, 'core', X)
            for k in range(13):
                u = .041+.072*k
                v = ribbon(u) + X*(2.6*j*cos(5.31*k))+Z*(5.4+3.31*sin(4*k))
                facet(p, v, (.69, .51, 1.68), 'dust', 'core', (0, 72*sin(pi*u), 0))

        def signal(i, q, t):
            f = lift(t, .189, .288, .344, .499)
            a = q.pose.frame('Hand.L') @ V((0, self.b.hands*11, 0))
            b = V((travel, 1.7, 4.28))
            return axis(a, b), (f, f, f*(a-b).length/100)

        p = self.body('掌心指引', 'gate', signal)
        p.orb(O, (2.14, 2.14, 2.14), 'wash', 12, 7)
        for j in range(2):
            strand(p, [polar(180*j+127*u, 2+6*sin(pi*u), u*100)
                       for u in rows(23)], .53 if j else .36, 'heat' if j else 'core', X)

    def ward(self):
        """The bright half is behind the mask. Two moving crescent ribs
        frame the extended hooks around a nearly clear central volume.
        """
        def shield(i, q, t):
            a = q.pose.start('Hips')
            front = min(q.pose.start('Hand.R').y, q.pose.start('Hand.L').y)
            y = min(-14., .45*a.y+.284*front)
            f = lift(t, .246, .409, .728, .917)
            return T((a.x-3.5, y, 96)), f*(1+.011*sin(5*tau*t))

        def sphere(theta, lat, r=1):
            t = radians(theta)
            a = radians(lat)
            return V((108*cos(t)*cos(a), 111*sin(t)*cos(a), 92*sin(a)))*r

        p = self.body('母体护盾 · 透光层', 'ward', shield)
        p.orb(O, (108, 111, 92), 'mist', 44, 24)
        # A low-contrast diamond lattice sits entirely behind the wearer.
        # Its edges meet at common spherical coordinates, even near a pole.
        for j in range(5):
            lat = -65+26*j
            for k in range(j%2, 11, 2):
                for s in (-1, 1):
                    if not 0 <= k+s <= 10:
                        continue
                    pts = [sphere(18*(k+s*u), lat+26*u, 1.002) for u in rows(9)]
                    p.path(pts, .247, 'aura', 5)
                if j in (1, 3):
                    pos = sphere(18*k, lat, 1.003)
                    p.orb(pos, (.54, .54, .69), 'wash', 7, 4)
        for s in (-1, 1):
            with p.local(S(s, 1, 1)):
                for j in range(2):
                    pts = [sphere(4-16*j + 29*sin(1.21*pi*(u-.19)),
                                  -73+144*u, 1.007+j*.013) for u in rows(39)]
                    strand(p, pts, 2.31 if not j else 1.6,
                           'wash' if not j else 'tint', Y, .23)
                    strand(p, pts, .63 if not j else .35,
                           'heat' if not j else 'edge', Y, .74)
                for n in range(9):
                    v = sphere(2, -27+n*5.2, 1.038)
                    facet(p, v, (.71, .64, .87+1.13*sin(n*pi/8)**2),
                          'gold' if n == 4 else 'edge', 'core' if n == 4 else 'edge',
                          (0, -27+n*5.2, 0))

        def tide(i, q, t):
            m, k = shield(i, q, t)
            return m @ R('Y', 14*sin(2.7*pi*t)), k

        p = self.body('母体护盾 · 双弧', 'ward', tide)
        for s in (-1, 1):
            with p.local(S(s, 1, 1)):
                def point(u, offset=0, factor=1.):
                    back = 42*ease((u-.557)/.233) if s < 0 else 0
                    return sphere(18+offset+back+27*cos((u-.24)*pi), -78+157*u, factor)

                # The raised gold points stop at the sides. No high energy
                # stripe runs over the eyes or through the forward grip.
                strand(p, [point(u, -19, 1.028) for u in rows(35)],
                       .85, 'heat', X, .58)
                strand(p, [point(.11+u*.53, -21.5, 1.031) for u in rows(22)],
                       .51, 'core', X, .64)
                for s0 in (.148, .847):
                    vs = [point(s0+.089*u, -19, 1.028+sin(pi*u)*.037) for u in rows(12)]
                    strand(p, vs, 1.67, 'gold', X, .37, bias=-.43)
                    strand(p, vs, .57, 'core', X, .77)
                for j in range(7):
                    a = .48+.049*j
                    v = point(a, -24-3.7*sin(3*j), 1.045)
                    facet(p, v, (.55, .48, .95), 'edge', 'heat', (0, 31*j, 0))

        def seal(i, q, t):
            k = lift(t, .213, .377, .712, .934)
            return at((0, -13, 1.67), (0, 0, -113*t)), k

        p = self.body('母体护盾 · 锁环', 'ward', seal)
        p.hoop(O, Z, 68, .37, 'heat', 74, 6)
        for a in (0, 120, 240):
            arcstroke(p, 71, a-53, a+48, 'heat', .86, .12, 31)
            arcstroke(p, 73, a-38, a+52, 'edge', .52, 1.8)
            arcstroke(p, 61, a-17, a+49, 'gold', .41, .49)
            for t in (-1, 1):
                with p.local(R('Z', a+58) @ S(1, t, 1)):
                    p.path([(62, 4.3, .5), (69, .21, .5), (66, 6.31, .5)],
                           [.16, .71, .11], 'core', 6)
            facet(p, polar(a+58, 71, .8), (1.43, 1.43, 1.7), 'gold', 'core')

    def evolve(self):
        """Unlock from below, throw off hot plates and lift two fire fronts."""
        def fissures(i, q, t):
            k = lift(t, .164, .376, .638, .857)
            return at((0, -5, .86), (0, 0, -7)), k

        p = self.body('激变 · 地裂', 'evolve', fissures)
        rng = Random(803)
        for j in range(15):
            a = j*24
            r = rng.uniform(78, 113)
            path = [polar(a+b, r*u, .31) for b, u in [
                (0, .22), (-2.1, .47), (3.8, .56), (.47, .76),
                (2.51, .82), (1.66, 1)]]
            p.path(path, [.04, .65, .73, .88, .31, .06], 'burn', 6)
            p.path([path[2], polar(a+8, r*.64), polar(a+11, r*.73)],
                   [.13, .54, .04], 'gold', 6)
            arcstroke(p, 59, a+1, a+22, 'core', .81, .94, 12)
            arcstroke(p, 64, a-4, a+21, 'burn', 1.34, .34, 12)

        for j in range(2):
            def blaze(i, q, t, j=j):
                u = clamp((t-.206-.118*j)/.591)
                k = lift(u, .06, .323, .61, 1.)
                r = k*(.77+.288*u)
                h = k*(.613+.609*u)
                m = at((0, -5, 2.4+61*u*u), (0, 0, (2*j-1)*(26*u-13)))
                return m, (r, r, h)

            p = self.body('激变 · 熔流 '+str(j+1), 'evolve', blaze)
            for k in range(9):
                a = 40*k-12*j
                r = 64+16*sin(6.91*k+j)
                # The front stays below the knee. The large arcs unfold
                # behind the shoulder armour as the performer stands up.
                high = .36+.64*ease((sin(radians(a+35))+.41)/.86)
                h = (137+38*sin(4.39*k+.51*j))*high
                path = [polar(a+24*u, r+23*u+11*sin(pi*u), h*u) for u in rows(18)]
                strand(p, path, 5.36 if not j else 3.47, 'wash', polar(a+90, 1), .24,
                       bias=.41)
                strand(p, path, 1.49 if not j else 1.04, 'burn', X, .64, bias=.57)
                edge = [v+polar(a+90, 4.6*sin(pi*u)) for v, u in zip(path, rows(18))]
                strand(p, edge, .78, 'core' if k%3 == 0 else 'gold', X, .67)
                for n in range(4):
                    u = .34+.18*n
                    pos = polar(a+27*u+6.7*cos(5.14*k+n), r+24*u, h*u+11)
                    facet(p, pos, (1.11, .91, 2.41), 'burn', 'gold', (0, 27, a))
            for a in (12, 132, 252):
                seam(p, 91, a, a+95, 12, 1.27, 'gold')
                seam(p, 87, a+7, a+87, 8, .93, 'burn')

        # In the second suit each radiator is skinned to a separate Drape
        # joint. The brief spray leaves the top louvre behind the shoulder.
        for s, suffix in SIDES:
            bone = 'Drape'+suffix
            bulk = self.b.bulk
            mount = T(self.sk.pos(bone)) @ S(s*bulk, bulk, bulk)
            slot = mount @ at((.11, 8.73, 5.91), (-12, 6, 5)) @ V((0, 12.54, 14.92))

            def exhaust(i, q, t, side=s, bone=bone, slot=slot):
                a = q.pose.move(bone) @ slot
                if q.mode == 'beam':
                    f = .53*lift(t, .653, .755, .804, .891)
                else:
                    f = lift(t-side*.017, .249, .361, .422, .514)
                spread = .91+.12*cos(9*pi*t+side)
                return T(a), (f, f, f*spread)

            p = self.body('散热片 · 泄压'+suffix, 'evolve beam', exhaust)
            for j in range(6):
                length = 29+23*sin(7.11*j+1.31)**2
                d = 16.4+6.91*j
                path = [(s*(2.1*j+u*d), u*(26.1+3.31*j), length*u-8*u*u)
                        for u in rows(10)]
                strand(p, path, .43 if j%2 else .78,
                       'burn' if j%3 else 'dust', X, .72, bias=.62)
                for k in range(3):
                    u = .67+.21*k
                    v = (s*(2.1*j+u*d+2.41*sin(k*1.68)), u*(28+3.31*j),
                         length*u-3.11+1.07*j)
                    facet(p, v, (.71, .43, 1.16), 'gold', 'core', (0, 34*s, 0))

        seconds = next(t.seconds for t in self.book.takes if t.key == 'evolve')
        for j in range(9):
            angle = (16+40*j) % 360
            # Give the closest pieces a lower apex to preserve the torso.
            near = sin(radians(angle+32)) < -.35
            speed = rng.uniform(244, 312) if near else rng.uniform(344, 407)
            ground = rng.uniform(14, 27) if near else rng.uniform(39, 76)
            launch = .307 + .139*rng.random()
            life = (speed + sqrt(speed*speed+2*981*(ground-7)))/981
            roll = rng.uniform(-138, 141)
            radius = 63+rng.uniform(-14, 18)

            def tumble(i, q, t, a=angle, h=ground, speed=speed, birth=launch,
                       duration=life, roll=roll, radius=radius):
                dt = clamp((t-birth)*seconds, 0, duration)
                u = dt/duration
                z = h + speed*dt - 490.5*dt*dt
                point = polar(a+9*u, radius+56*dt, z)
                rot = (32+roll*u, -19+192*u, a+77*u)
                return at(point, rot), lift(u, 0., .133, .697, 1.)

            p = self.body('激变 · 脱壳 '+str(j+1), 'evolve', tumble)
            with p.local(S(rng.uniform(.88, 1.38))):
                p.prism([(-3.43, -1.21), (-1.76, -6.61), (.69, -5.34), (3.17, 1.07),
                         (1.21, 9.56), (-2.21, 6.73)], 0, 2.76, 'casefx', .52, 'burn')
                p.path([(-2.26, -1.45, 5.16), (.51, -1.45, .47),
                        (-.39, -1.45, -.29), (.61, -1.45, -3.19)],
                       [.11, .39, .27, .06], 'gold', 6)
                for k in range(3):
                    facet(p, (2.3*(-1)**k, 3.31+k*2.41, 3.85-4.11*k),
                          (.33, .57, 1.71), 'gold', 'core', (12*k, 17, 2))

    def bore(self, q, j=0):
        """An orthonormal muzzle frame, fixed to the two existing apertures."""
        forward = q.pose.start('Hand.R') - q.pose.start('LowerArm.R')
        across = self.socket(q, 1) - self.socket(q, -1)
        return upward(forward, across, self.socket(q, j))

    def switch(self):
        """A hinged pair of fins opens, then the two capacitors reach green."""
        for s in (-1, 1):
            def hinge(i, q, t, s=s):
                firing = q.mode == 'beam'
                k = lift(t, .134, .273, .807, .952)
                f = (lift(t, .191, .357, .759, .901) if firing
                     else lift(t, .236, .481, .673, .875))
                m = self.bore(q) @ R('Z', 180 if s < 0 else 0)
                return m @ T((10.93+.69*f, 0, -6.19+3.46*f)) @ R('Y', -9+31*f), k

            label = '甲' if s < 0 else '乙'
            p = self.body('导流片 · '+label, 'switch beam', hinge)
            p.prism([(-1.31, -6.8), (-1.94, 3.66), (-1.21, 12.4), (1.11, 15.7),
                     (3.72, 11.5), (4.31, 2.1), (2.1, -5.7)],
                    0, 4.3, 'casefx', .33, 'brass')
            for side in (-1, 1):
                with p.local(S(1, side, 1)):
                    p.prism([(-.63, 3.31), (-.24, 10.73), (1.03, 13.48),
                             (2.46, 10.82), (3, 4.07)], -2.13, .68, 'brass', .13)
                    p.prism([(.34, 4.59), (.59, 10.63), (1.27, 11.98),
                             (1.93, 10.49), (2.1, 5.41)], -2.46, .31, 'burn', .07, 'gold')
                    for k in range(3):
                        p.box((1.11, -2.71, 5.31+1.57*k), (2.37, .32, .39),
                              'casefx', .076, (0, -14, 0))
                    p.tube((0, -2, 0), (0, -2.75, 0), 1.95, 'brass', 16, be=.17)
                    p.tube((0, -2.61, 0), (0, -2.94, 0), 1.43, 'casefx', 12)
                    p.hoop((0, -3., 0), Y, 1.04, .19, 'gold', 16, 5)
            p.tube((1, 0, 14.73), (1, 0, 15.63), .73, 'gold', 8, end=.37)

            def capacitor(i, q, t, side=s):
                dt = 0. if q.mode == 'beam' else .065
                f = lift(t-dt, .214, .353, .729, .861)
                return self.bore(q, side) @ R('Z', side*209*t), f

            p = self.body('蓄能筒 · '+label, 'switch beam', capacitor)
            p.hoop((0, 0, .64), Z, 3.26, .31, 'coil', 30, 6)
            p.orb((0, 0, 1.02), (2.43, 2.43, 1.29), 'aid', 14, 7)
            p.orb((0, 0, 1.56), (1.31, 1.31, 1.47), 'spark', 14, 7)
            for a in (0, 120, 240):
                arcstroke(p, 4.53, a, a+91, 'mint', .53, .73, 10)
                arcstroke(p, 5.11, a+22, a+51, 'spark', .31, .73, 8)

        # Two independent travelling charges run over the outer half of
        # each sleeve before the emitter opens. Nothing spans the bore gap.
        for j in range(2):
            def load(i, q, t, j=j):
                dt = t-.063*j
                end = .424 if q.mode == 'beam' else .58
                u = ease((dt-.17)/(end-.17))
                f = lift(dt, .161, .223, end-.065, end)
                return self.bore(q) @ T((0, 0, -41 + 39*u)), f

            p = self.body('筒身蓄能 '+str(j+1), 'switch beam', load)
            for s in (-1, 1):
                with p.local(T((s*self.b.hands*1.13*3.11, 0, 0))
                             @ R('Z', 180 if s < 0 else 0)):
                    arcstroke(p, 5.92, -92, 91, 'gold' if j else 'coil', .69, 0, 18)
                    arcstroke(p, 6.09, -78, 83, 'core' if j else 'mint', .44, 1.41, 15)
                    for a in (-73, -47, 0, 47, 73):
                        strand(p, [polar(a, 6.08, z) for z in (.1, -1.4, -4.7)],
                               .34, 'dust' if j else 'mint', X)

        def aperture(i, q, t):
            gate = (lift(t, .23, .355, .41, .613) if q.mode == 'beam'
                    else lift(t, .245, .446, .722, .893))
            load = ease((t-.243)/.239)
            return self.bore(q) @ T((0, 0, 2.71+9.14*load)) @ R('Z', 37*load), gate

        p = self.body('对孔校准', 'switch beam', aperture)
        for j in range(4):
            a = j*90
            arcstroke(p, 17.94, a-31, a+31, 'coil', .68, 0, 17)
            arcstroke(p, 16.31, a-26, a+18, 'mint', .44, -.51, 13)
            arcstroke(p, 21.24, a-12, a+23, 'gold', .43, -.62, 12)
            with p.local(R('Z', a+45)):
                p.path([(19.31, -3, 0), (16.24, 0, 0), (19.31, 3, 0)],
                       [.22, .86, .22], 'spark', 6)
            for k in range(5):
                with p.local(R('Z', a-16+7*k)):
                    p.box((19.61, 0, .1), (1.91 if k == 2 else 1.18, .53, .41),
                          'core' if k == 2 else 'mint', .076)

        def gather(i, q, t):
            k = lift(t, .21, .338, .567 if q.mode == 'switch' else .366, .764)
            pull = ease((t-.219)/(.426 if q.mode == 'switch' else .211))
            return self.bore(q) @ R('Z', -128*pull), (k, k, k*(1.16-.91*pull))

        p = self.body('收束', 'switch beam', gather)
        for a in range(0, 360, 45):
            pts = [polar(a+61*u, 6+11*u, .74+12*u) for u in rows(12)]
            strand(p, pts, .42, 'mint', X, .64)

    def beam(self):
        # Parallel shafts conserve the physical aperture separation throughout.
        # The charge builds while the firing arm comes to rest. The shafts
        # retract before the wrist rolls back toward the recovery position.
        for side in (-1, 1):
            label = '甲' if side < 0 else '乙'

            def shoot(i, q, t, s=side):
                k = lift(t, .351, .414, .717, .792)
                flicker = .973+.027*cos(tau*8.2*t+s*.63)
                return self.bore(q, s) @ R('Z', 204*t*s), (k*flicker, k*flicker, k)

            p = self.body('平行射线 · '+label, 'beam', shoot)
            p.orb((0, 0, 2.39), (3.11, 3.11, 4.37), 'coil', 15, 8)
            p.tube((0, 0, 2.31), (0, 0, 307.1), 1.13, 'spark', 13, end=.78)
            p.tube((0, 0, 2.), (0, 0, 307.1), 2.26, 'green', 13, end=1.32)
            for j in range(2):
                pts = [polar(180*j+468*u, 2.48+.23*sin(11.65*u),
                             3+303.2*u) for u in rows(61)]
                strand(p, pts, .411, 'coil', X, .77)
                for k in range(5):
                    z = 11+57.3*k+18*j
                    a = 180*j+24*k
                    pts = [polar(a+22*u, 3.41+.24*sin(3*u), z+u*(18+6*sin(k)))
                           for u in rows(6)]
                    strand(p, pts, .22, 'mint', X)
            p.orb((0, 0, 306.8), (.93, .93, 1.48), 'coil', 8, 5)

        def muzzle(i, q, t):
            k = lift(t, .319, .377, .702, .836)
            f = .91+.14*cos(t*tau*7)
            return self.bore(q) @ R('Z', 112*t), (k*f, k*f, k)

        p = self.body('膛口光压', 'beam', muzzle)
        for j in range(8):
            a = j*45
            pts = [polar(a+16*u, 6.51+u*u*(11+5*cos(2.7*j)),
                         1.27+u*(19+6.1*cos(j*4.14))) for u in rows(10)]
            strand(p, pts, .621, 'coil' if j%2 else 'mint', X, .61, bias=.41)
            facet(p, pts[-1], (.44, .45, 1.76), 'mint', 'coil', (12, 18, a))

        for j in range(3):
            def front(i, q, t, j=j):
                u = clamp((t-.394-j*.094)/.153)
                f = lift(u, .0, .269, .724, 1.)
                return self.bore(q) @ T((0, 0, 9+267*u)), (f, f, f)

            p = self.body('脉冲环 '+str(j+1), 'beam', front)
            for s in (-1, 1):
                with p.local(T((s*self.b.hands*1.13*3.11, 0, 0))):
                    for a in (0, 180):
                        arcstroke(p, 4.61, a+12, a+154, 'coil', .391, 0, 12)
                        arcstroke(p, 3.81, a+27, a+137, 'spark', .241, 1.6, 10)
                        pts = [polar(a+106*u, 3.62+.84*u, -24*u) for u in rows(8)]
                        strand(p, pts, .42, 'mint', X, .71)


def syndrome(book, samples, group, models):
    """Build the FX collection and the stage-space bounds for camera 06."""
    field = HighField(book, samples)
    field.create(models)
    return field.build(group)

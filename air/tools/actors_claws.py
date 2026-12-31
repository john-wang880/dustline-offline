"""Original first-person creature hand, with paired open/flexed surfaces.

The wrist is at the origin. Rest forearm extends along +Z, dorsal plates
face +Y and the thumb is on the -X side of the right palm. Mirroring and
the live elbow/wrist transforms are handled by Claws.as.
"""
from __future__ import annotations

import struct
import numpy as np


HIDE = (0x883A34, .11, .00)
SINEW = (0xB35649, .08, .00)
TENDON = (0xCD9174, .13, .00)
SCAR = (0x6D2C2A, .06, .00)
ONYX = (0x34272D, .58, .00)
PLATE = (0x51383B, .64, .00)
RIDGE = (0x80514B, .33, .00)
COAL = (0x221C23, .27, .00)
HOT = (0xFF6922, .11, .77)
LAVA = (0xFA3A11, .05, .49)
BRASS = (0xA07144, .77, .00)
BONE = (0xF6D19B, .52, .00)


def unit(v):
    return v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1.e-8)


def rgb(n):
    return np.array([n >> 16, (n >> 8) & 255, n & 255], float)/255.


class Hand:
    def __init__(self, flex):
        self.flex = flex
        self.vertices = []
        self.indices = []
        self.count = 0
        self.forearm = 0.
        self.tips = []

    def sweep(self, rings, material, sides=10, axis=(1, 0, 0), ridge=0., palette=None):
        """Sweep an elliptical profile with stable side orientation."""
        points = np.array([r[:3] for r in rings])
        radius = np.array([[r[3], r[4] if len(r)>4 else r[3]] for r in rings])
        n = len(rings)
        tangent = unit(np.gradient(points, axis=0))
        across = unit(np.array(axis) - tangent * (tangent @ axis)[:, None])
        vertical = unit(np.cross(across, tangent))
        phase = np.arange(sides) * 2*np.pi/sides
        profile = (1 + ridge*np.cos(phase*4))[None, :, None]
        offset = (across[:, None]*radius[:, None, 0, None]*np.cos(phase)[None, :, None]
                  + vertical[:, None]*radius[:, None, 1, None]*np.sin(phase)[None, :, None])
        geom = points[:, None]+offset*profile
        tangent = np.gradient(geom, axis=0)
        edge = np.roll(geom, -1, 1)-np.roll(geom, 1, 1)
        normals = unit(np.cross(tangent, edge))
        # Ridges and pitted keratin are in bind space. No texture swimming
        # when a finger curls quickly or a forearm rolls under the hand.
        row, col = np.meshgrid(np.arange(n), phase, indexing="ij")
        mottling = 1+.081*np.sin(row*5.9+col*3)+.042*np.cos(row*8.2-col*11)
        mottling += ridge*np.cos(col*4)
        shades = np.array([rgb(v) for v in (palette or [material[0]]*n)])
        tint = np.clip(shades[:, None]*mottling[:, :, None], 0., 1.)
        data = np.empty((n, sides, 14), float)
        data[:, :, :3] = geom
        data[:, :, 3:6] = normals
        data[:, :, 6:9] = tint
        data[:, :, 9] = material[2]
        data[:, :, 10] = self.forearm
        data[:, :, 11] = material[1]
        data[:, :, 12] = float(material == BONE)
        data[:, :, 13] = float(material in (HIDE, SCAR, SINEW))
        self.vertices.append(data.reshape(-1, 14))
        for j in range(n-1):
            for k in range(sides):
                a = self.count+j*sides+k
                b = self.count+j*sides+(k+1)%sides
                self.indices.extend((a, a+sides, b, b, a+sides, b+sides))
        for k in range(1, sides-1):
            a = self.count
            b = a+(n-1)*sides
            self.indices.extend((a, a+k, a+k+1, b, b+k+1, b+k))
        self.count += n*sides

    def arm(self):
        self.forearm = 1.
        self.sweep([(0,0,.327,.071,.067),(.006,-.004,.261,.089,.079),
                    (.004,-.003,.205,.085,.079),(0,0,.139,.066,.064),
                    (-.002,0,.087,.055,.051),(0,0,.043,.048,.043),
                    (0,0,.015,.042,.038),(0,0,-.021,.042,.037)], HIDE, 18)
        for i in range(-3, 4):
            self.sweep([(i*.018,.054-abs(i)*.006,.256,.013,.018),
                        (i*.017,.071-abs(i)*.006,.209,.019,.015),
                        (i*.013,.064-abs(i)*.005,.151,.014,.013),
                        (i*.012,.048-abs(i)*.004,.087,.009,.011),
                        (i*.009,.035-abs(i)*.003,.027,.005,.006)],
                       SCAR if i%2 else SINEW, 9)
            self.sweep([(i*.017,.079-abs(i)*.006,.214,.0024),
                        (i*.013,.074-abs(i)*.005,.153,.0031),
                        (i*.012,.057-abs(i)*.004,.092,.0017),
                        (i*.009,.038-abs(i)*.003,.036,.001)],
                       LAVA if i in (-2, 1) else TENDON, 6)
        for i in range(3):
            z = .083+i*.047
            self.sweep([(.031,.028,z,.024,.021),(.057,.047,z+.013,.021,.019),
                        (.081,.072,z+.033,.014,.013),(.118,.101,z+.074,.0004)],
                       PLATE, 9, axis=(0,0,1), ridge=.14)
        # The wrist seam is hidden by two overlapping broken cuffs.
        for z, width, depth, material in [
                (.059,.055,.019,COAL),(.05,.058,.004,BRASS),(.035,.053,.015,ONYX),
                (.032,.0535,.002,HOT),(.021,.05,.005,RIDGE)]:
            self.sweep([(0,0,z+depth,width*.94,width*.84),
                        (0,0,z+depth*.78,width,width*.88),
                        (0,0,z+depth*.14,width,width*.88),
                        (0,0,z,width*.94,width*.84)], material, 18)
        self.forearm = 0.

    def palm(self):
        self.sweep([(0,0,.033,.037,.034),(0,0,.006,.045,.037),
                    (-.001,.002,-.027,.053,.039),(-.003,.004,-.063,.067,.036),
                    (-.002,.008,-.091,.068,.031),(0,.009,-.116,.065,.024),
                    (0,.006,-.126,.047,.014)], HIDE, 20)
        # Exposed dorsal tendons pass between the dark carapace plates.
        for i in range(4):
            x = (i-1.5)*.032
            tip = -.143+.008*abs(i-1)
            crest = .031-.002*abs(i-1)
            self.sweep([(x*.53,.025,.012,.007), (x*.71,.034,-.034,.012),
                        (x*.90,.036,-.079,.014), (x,crest,-.107,.016),
                        (x,.022,tip,.008)], SINEW, 10)
            self.sweep([(x*.53,.032,.004,.0016),(x*.71,.045,-.036,.003),
                        (x*.90,.048,-.071,.0034),(x,crest+.015,-.105,.0025),
                        (x,.029,tip,.0007)], TENDON, 6)
        for i in (-1,0,1):
            x = i*.031
            y = .006*abs(i)
            self.sweep([(x*.69,.025,.014,.012,.015),
                        (x*.77,.038-y,-.012,.021,.013),
                        (x,.043-y,-.056,.019,.011),
                        (x*1.07,.047-y,-.083,.014,.009),
                        (x*1.22,.046-y,-.107,.0008,.0012)],
                       ONYX if i else PLATE, 12, ridge=.13)
            self.sweep([(x*.72,.045-y,-.005,.001),
                        (x*.84,.054-y,-.027,.0036),
                        (x,.056-y,-.054,.002),
                        (x*1.08,.058-y,-.079,.0006)], HOT, 7)
        for s in (-1, 1):
            self.sweep([(s*.031,.014,-.005,.009),(s*.056,.015,-.059,.016),
                        (s*.063,.012,-.093,.013),(s*.065,.008,-.123,.002)],
                       SCAR, 9)

    def finger(self, i):
        t = self.flex
        s = i-1.5
        rank = (0, -.006, .004, .018)[i]
        x = s*.032
        spread = (.039-.019*t)*s
        a = np.array([x,.013-.002*abs(s),-.101+rank*.25])
        b = a+[spread*.46,.043-.019*t,-.051+rank*.51]
        c = b+[spread*.39,.018-.034*t,-.045+rank*.31+.004*t]
        d = c+[spread*.22,-.012-.019*t,-.024+.01*t]
        width = 1.-.067*abs(s)
        def ring(p,r):
            return (*p,r*width)
        self.sweep([ring(a,.019),ring(a*.65+b*.35,.021),
                    ring(a*.22+b*.78,.015),ring(b,.017),
                    ring(b*.62+c*.38,.014),ring(b*.21+c*.79,.0118),
                    ring(c,.014),ring(d,.009)], HIDE, 12, ridge=.038)
        self.sweep([ring(a+[0,.015,.002],.012),ring(b+[0,.012,0],.011),
                    ring(c+[0,.009,0],.008),ring(d+[0,.004,0],.004)], ONYX, 9)
        self.sweep([ring(a+[0,.019,-.009],.0016),ring(b+[0,.022,0],.0026),
                    ring(c+[0,.016,0],.0011),ring(d+[0,.006,0],.0004)], LAVA, 6)
        self.sweep([ring(c*.4+b*.6,.0127),ring(c*.76+b*.24,.0142),
                    ring(c,.0164),ring(c*.6+d*.4,.015)], SCAR, 11)
        self.sweep([ring(c,.0159),ring(c*.8+d*.2,.0161),
                    ring(c*.65+d*.35,.015)], HOT, 11)
        # Fluted, tapered horn. The point curls in the same plane as the
        # last phalanx and recedes toward the palm in the clenched shape.
        length = (1.,1.08,.98,.81)[i]
        claw = [c*.36+d*.64, d+[0,.004,-.009],
                d+[-.003,-.008,-.029+.009*t], d+[-.011,-.032,-.041+.023*t],
                d+[-.019,-.066*length,-.043+.041*t],
                d+[-.027,-.101*length,-.031+.052*t]]
        self.sweep([ring(p,r) for p,r in zip(claw,(.0128,.0135,.011,.008,.0046,.0003))],
                   BONE, 11, ridge=.21,
                   palette=[0x4D3130,0x865344,0xCC8D5E,0xF3C081,0xFBE0B0,0xF9F0C9])
        self.tips.append(claw[-1])

    def thumb(self):
        t = self.flex
        a = (-.031,-.007,-.039)
        b = (-.074+.004*t,-.031,-.058)
        c = (-.11+.021*t,-.061-.008*t,-.087)
        d = (-.125+.023*t,-.058-.013*t,-.117)
        self.sweep([(*a,.031),(-.056,-.017,-.049,.03),
                    (*b,.022),(*c,.018),(*d,.014)], HIDE, 13, axis=(0,1,0))
        self.sweep([(*c,.019),(*d,.017)], SCAR, 11)
        self.sweep([(*d,.018),(-.126+.023*t,-.056-.013*t,-.121,.017)], LAVA, 11)
        self.sweep([(*d,.015),(-.127+.023*t,-.054-.013*t,-.129,.015),
                    (-.125+.025*t,-.038-.018*t,-.153,.01),
                    (-.115+.029*t,-.024-.021*t,-.166,.004),
                    (-.10+.033*t,-.017-.022*t,-.173,.00025)], BONE, 10, ridge=.18,
                   palette=[0x543539,0x9E6444,0xD09562,0xF1D29C,0xFFF2CA])

    def build(self):
        self.arm()
        self.palm()
        for i in range(4):
            self.finger(i)
        self.thumb()
        return np.vstack(self.vertices), np.array(self.indices, dtype="<u2")


def grain_map():
    """Periodic skin, dark pits and mottled keratin in bind space."""
    rng = np.random.default_rng(1946)
    def field(size):
        plane = rng.normal(size=(size,size))
        u = np.arange(128)*size/128
        a = u.astype(int)
        b = (a+1)%size
        f = u-a
        f = f*f*(3.-2.*f)
        x = (1.-f)*plane[:,a]+f*plane[:,b]
        return x[a,:]*(1.-f[:,None])+x[b,:]*f[:,None]
    cloudy = .47*field(5)+.34*field(12)+.21*field(32)
    spots = field(74)
    speck = field(128)
    pits = np.maximum(-.41-spots,0.)**2
    vein = np.exp(-np.abs(cloudy-.11)*23.)
    base = .657+.129*cloudy+.08*spots+.051*speck-.117*pits
    surface = np.stack([base-.122*vein,base-.108*vein,base+.057*vein,np.ones_like(base)],2)
    return np.rint(np.clip(surface,0.,1.)*255.).astype(np.uint8)


def write_claws(file):
    opened, closed = Hand(0.), Hand(1.)
    neutral, index = opened.build()
    flexed, second = closed.build()
    assert np.array_equal(index, second)
    assert np.isfinite(neutral).all() and np.isfinite(flexed).all()
    assert np.min(np.linalg.norm(neutral[:, 3:6], axis=1)) > .99
    assert np.min(np.linalg.norm(flexed[:, 3:6], axis=1)) > .99
    assert len(neutral) < 65535 and index.max() < len(neutral)
    vectors = np.column_stack((neutral[:, :6],flexed[:, :6]-neutral[:, :6])).astype("<f4")
    rgba = np.rint(np.clip(neutral[:, 6:], 0., 1.)*255.).astype(np.uint8)
    raw = np.column_stack((vectors.view(np.uint8), rgba))
    assert raw.shape == (len(neutral), 56)
    file.write(struct.pack("<4sII", b"CLW9", len(neutral), len(index)))
    file.write(index.tobytes())
    file.write(raw.tobytes())
    file.write(b"SFC9")
    file.write(grain_map().tobytes())
    tips = np.asarray(opened.tips)
    file.write(np.column_stack((tips,closed.tips-tips)).astype("<f4").tobytes())
    print("First-person claws", len(neutral), "vertices", len(index)//3, "triangles per hand")

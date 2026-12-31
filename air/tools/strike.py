"""Offline two-bone solve for first-person overhead swings.

All measurements are in view-space metres. Keep the fingers, grip, edge
and decorative parts rigidly attached. Reach is taken up by the shoulder
rather than scaling the forearm. This adds no per-frame work to Stage3D.
"""
import numpy as np

# These takes share an overhead action. Independent rigs (paired blades,
# axes and the reverse-grip knife) have their own paths.
OVERHEAD = frozenset("""
C003 C004 C006 C008 C014 C016 C022 C023
C024 C028 C029 C037 C039 C040 E007 E008
""".split())


def unit(v):
    return v / max(np.linalg.norm(v), 1.e-9)


def turn(a, b):
    """Shortest proper rotation between non-opposite bone directions."""
    a, b = unit(a), unit(b)
    x, y, z = np.cross(a, b)
    skew = np.array([[0., -z, y], [z, 0., -x], [-y, x, 0.]])
    return np.eye(3) + skew + skew @ skew / (1. + a @ b)


def about(origin, dest, rotation):
    transform = np.eye(4)
    transform[:3, :3] = rotation
    transform[:3, 3] = dest - rotation @ origin
    return transform


def swing_yxz(y, x, z):
    cy, cx, cz = np.cos([y, x, z])
    sy, sx, sz = np.sin([y, x, z])
    return (np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @
            np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]]) @
            np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]))


def rise(a, b, t):
    u = min(1., max(0., (t-a)/(b-a)))
    return u*u*(3.-2.*u)


def solve_arm(m, rest, tick, motion, lead, side=1.):
    # Clavicle, humerus, ulna, wrist, then fingers in the arm palette.
    s = (m[2][tick] @ rest[1])[:3, 3]
    e = (m[3][tick] @ rest[2])[:3, 3]
    w = (m[3][tick] @ rest[3])[:3, 3]
    wrist = (motion @ m[4][tick] @ rest[3])[:3, 3]
    upper, lower = np.linalg.norm(e-s), np.linalg.norm(w-e)
    shoulder = s + lead*(np.array([.304*side, -.226, .029])-s)
    axis = unit(wrist-shoulder)
    reach = np.linalg.norm(wrist-shoulder)
    # A little flex even on a straight thrust avoids an elbow flip.
    span = min(upper+lower-.002, max(abs(upper-lower)+.002, reach))
    shoulder = wrist - span*axis
    along = (span*span + upper*upper - lower*lower)/(2.*span)
    radius = np.sqrt(max(0., upper*upper-along*along))
    pole = (1.-lead)*(e-s) + lead*np.array([.09*side, -.325, -.07])
    elbow = shoulder + axis*along + unit(pole-axis*(pole @ axis))*radius
    m[1][tick, :3, 3] += shoulder-s
    m[2][tick] = about(s, shoulder, turn(e-s, elbow-shoulder)) @ m[2][tick]
    m[3][tick] = about(e, elbow, turn(w-e, wrist-elbow)) @ m[3][tick]
    # Sanity-check the two joints in the final, packed pose.
    assert np.linalg.norm((m[2][tick]-m[3][tick]) @ rest[2, :, 3]) < .0001
    assert np.linalg.norm(m[3][tick] @ rest[3, :, 3] - np.r_[wrist, 1]) < .0001


def overhead(key, record, mats, bind):
    if key not in OVERHEAD:
        return
    start, end = record['clips']['power']
    rest = np.linalg.inv(bind)
    pieces = [39+i for i, part in enumerate(record['sections']) if part[1] != 2]
    grip = list(range(4, 20)) + pieces
    for i in range(1, 20):
        mats[i] = mats[i].copy()
    for i in pieces:
        mats[i] = mats[i].copy()
    # The edge of a curved knife must cross the sight line. A point-first
    # attack remains close to the original forward stabbing direction.
    point = record['stats'].get('style') == 'point'
    long_edge = key in ('C014', 'E007', 'E008')
    yaw = .21 if point else .55 if long_edge else .81
    for k in range(start+1, end):
        u = (k-start)/(end-start)
        wind = rise(.01, .218, u)*(1-rise(.28, .454, u))
        strike = rise(.34, .478, u)*(1-rise(.52, .725, u))
        trail = rise(.5, .657, u)*(1-rise(.69, .975, u))
        lead = rise(.24, .455, u)*(1-rise(.73, .965, u))
        rot = swing_yxz(yaw*strike, -.59*wind + .075*strike,
                        .33*wind - .176*strike - .12*trail)
        delta = (wind*np.array([-.060, -.105, -.192]) +
                 strike*np.array([.070 if not point else .036, .013, .059]) +
                 trail*np.array([.092, .055, .021]))
        pivot = mats[39][k, :3, 3]
        motion = about(pivot, pivot+delta, rot)
        solve_arm(mats, rest, k, motion, lead)
        for i in grip:
            mats[i][k] = motion @ mats[i][k]

"""Two-handed long scythe takes from the authored hinge and actual grip rig."""
import numpy as np
from strike import about, rise, solve_arm, swing_yxz


def hinge(connected, original):
    # Match triangle corners on the upper hooked edge. Rank ornaments sit
    # outside this primitive and never change its bind coordinates.
    def corners(data):
        return data[0][data[-1][:3456]].astype(float)
    src, dst = corners(connected), corners(original)
    a, b = src.mean(0), dst.mean(0)
    u, _, vt = np.linalg.svd((src-a).T @ (dst-b))
    transform = about(a, b, (u @ vt).T)
    assert np.linalg.det(transform) > .99999
    assert np.abs((src-a) @ (u @ vt)+b-dst).max() < .00005
    return transform


def path(clip, u):
    """World rotation, hand centre shift and shoulder lead per phase."""
    p = t = back = 0.
    if clip in ('slash', 'power'):
        hard = clip == 'power'
        # Handle turns first. The outside hook leads through contact, then
        # carries the second hand across. Both arms share the same grip.
        s = u / (.515625 if hard else .3269231)
        p = rise(.0,.55,s)*(1-rise(.57,.97,s))
        t = rise(.53,1.,s)*(1-rise(1.07,1.48,s))
        back = rise(1.,1.46,s)*(1-rise(.80,1.,u))
        weight = 1. if hard else .68
        r = np.array([-.31*p+1.02*t+1.51*back, -.225*p+.07*t-.36*back,
                      .64*p+.12*t-.61*back])*weight
        d = np.array([.16*p-.088*t-.17*back,.052*p+.103*t-.001*back,
                      .075*p-.12*t-.032*back])*weight
        return swing_yxz(*r),d,.76*(p+t+back)
    if clip == 'draw':
        drop = 1.-rise(0.,.86,u)
        return swing_yxz(-.25*drop,.1*drop,-.4*drop),np.array([.06,-.32,.06])*drop,0.
    return np.eye(3),np.array([0.,0.,0.]),0.


def joined(mats, bind, record, model, base):
    # The link take closes at frame 69 (zero based). Carry the actual
    # clasped hands through that frame, and settle into frame 86 at rest.
    start, end = record['clips']['link']
    close, rest = start+14, start+31
    assert start==55 and end==108
    n = len(mats[0])
    alignment = hinge(model,base)
    arm = [m.copy() for m in mats[:39]]
    weapon = np.zeros((n,4,4))
    rest_bones = np.linalg.inv(bind)
    left = [None]+arm[20:39]
    for name,(lo,hi) in record['clips'].items():
        for i in range(lo,hi+1):
            u=(i-lo)/max(1,hi-lo)
            k=rest
            if name=='link':
                # Native close transition into a persistent two-hand hold.
                k = min(rest,max(close,i))
            mount = mats[39][k] @ alignment
            origin = mount[:3,3]
            rot,delta,lead = path(name,u)
            movement = about(origin,origin+delta,rot)
            weapon[i] = movement @ mount
            for j in range(1,39):
                arm[j][i] = mats[j][k]
            if not np.array_equal(movement,np.eye(4)):
                solve_arm(arm,rest_bones,i,movement,lead)
                solve_arm(left,rest_bones[19:],i,movement,lead,side=-1.)
                for j in (*range(4,20), *range(23,39)):
                    arm[j][i] = movement @ arm[j][i]
    assert np.min(np.linalg.det(weapon[:,:3,:3]))>.99
    return arm+[weapon]

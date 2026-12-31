"""Small non-colliding details for the loading lanes and warehouse signs."""
import math
import numpy as np


def details(info, plaques):
    points, colors = [], []

    def panel(p, u, v, color):
        p, u, v = map(np.asarray, [p, u, v])
        points.extend([p, p+u, p+u+v, p+v])
        colors.extend([color]*4)

    # Numbered depot signs used to rely on 3D text nodes. Seven inlaid
    # bars per digit are enough at the typical viewing distance.
    digits = ['abcdef', 'bc', 'abged', 'abgcd']
    bars = dict(a=(0., .58, .72, .115), b=(.303, .29, .115, .55),
                c=(.303, -.29, .115, .55), d=(0., -.58, .72, .115),
                e=(-.303, -.29, .115, .55), f=(-.303, .29, .115, .55),
                g=(0., 0., .68, .115))
    for text, center, yaw in plaques:
        right = np.array([math.cos(yaw), 0., -math.sin(yaw)])
        up = np.array([0., 1., 0.])
        for i, symbol in enumerate(text):
            for item in digits[int(symbol)]:
                x, y, w, h = bars[item]
                pos = center+right*(x-w*.5+(i-.5)*1.03)+up*(y-h*.5)
                panel(pos, right*w, up*h, [.887, .815, .65])

    # Two enamel witness stripes wrap from the front face onto each
    # landing. Narrow and crouch-only lanes carry distinct colours.
    if info['id'] != 'city':  # city already has its own woven stripes
        for lane, run in enumerate(info['drills']):
            x = run['start'][0]
            paint = ([1., .775, .275], [.54, .855, .693], [1., .53, .178])[lane]
            for z, top in list(zip(run['centers'], run['heights']))[:2]:
                # Narrow approaches aim at a safe part of the top. This
                # point may be slightly offset from the box centre.
                matches = [box for box in info['boxes'] if abs(box[0]-x) < .34
                           and abs(box[2]-z) < .34 and abs(box[1]+.5*box[4]-top) < .04]
                if not matches:
                    continue
                cx, _, cz, w, _, d, _ = matches[0]
                front = cz+d*.5+.004
                for sign in [-1, 1]:
                    corner = cx + sign*(w*.5-min(.36, w*.244))
                    for band in range(2 if lane == 2 else 1):
                        size = .108 if band == 0 else .04
                        left = corner-size*.5-sign*.123*band
                        # A folded plate, bright chamfer and two dark pins.
                        # It changes neither the collision nor the height.
                        panel([left, top-.116, front], [size, 0., 0.], [0., .112, 0.], paint)
                        panel([left, top-.004, front], [size, 0., 0.], [0., .009, -.008],
                              np.minimum(1., np.array(paint)*1.24+.08))
                        panel([left, top+.005, front-.008], [size, 0., 0.], [0., 0., -.123], paint)
                        if band == 0:
                            for pin in (.014, .077):
                                panel([left+pin, top-.093, front+.002],
                                      [.017, 0., 0.], [0., .017, 0.], [.23, .228, .203])
    if not points:
        return None
    index = np.arange(len(points)).reshape(-1, 4)
    tri = index[:, [0, 1, 2, 2, 3, 0]].reshape(-1, 3)
    return np.asarray(points), np.asarray(colors), tri

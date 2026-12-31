"""Offline directional lighting for the static meshes in Dustline's AIR maps.

Rasterize the actual Blender geometry toward the sun, then sample that map
at mesh corners and along sharp shadow boundaries on the playing field.
Stage3D only has to interpolate the finished vertex colours.
"""
from math import ceil
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import Delaunay


class Sun:
    SCALE = 32  # projected pixels per metre

    @staticmethod
    def direction(name):
        return np.array({'city': (.576, 1., .511),
                               'fort': (-.488, 1., .596),
                               'astrolabe': (-.762, 1., .635),
                               'aurora': (.844, 1., -.742),
                               'depot': (.671, 1., .623),
                               'harbor': (-.63, 1., .48),
                               'pass': (.72, 1., .43),
                               'quarry': (-.74, 1., .63)}[name], np.float32)

    def __init__(self, info, chunks):
        self.name = info['id']
        self.boxes = info['boxes']
        self.light = self.direction(self.name)
        self.unit = self.light / np.linalg.norm(self.light)
        self.center = np.ceil(np.array(info['extents'])+10).astype(int)*self.SCALE
        self.depth = np.zeros(tuple(2*self.center[::-1]), np.float32)
        for part in chunks:
            if part.label in ('Ground', 'Ocean', 'Orrery', 'Fan') or part.mat == 14:
                continue
            self.raster(part.pos, part.tri)

    def project(self, p):
        return (p[:, (0, 2)] - p[:, 1:2]*self.light[[0, 2]])*self.SCALE + self.center

    def raster(self, p, tri):
        # An oblique projection onto the ground retains the vertex Y value
        # as depth. Tiling work by the number of covered pixels bounds RAM.
        projected = self.project(p).astype(np.float32)[tri]
        ymin, xmin = 0, 0
        ymax, xmax = np.subtract(self.depth.shape, 1)
        lo = np.maximum(np.ceil(projected.min(axis=1)).astype(np.int32), [xmin, ymin])
        hi = np.minimum(np.floor(projected.max(axis=1)).astype(np.int32), [xmax, ymax])
        size = hi-lo+1
        indices = np.nonzero((size > 0).all(axis=1) & (p[:, 1][tri].max(axis=1) > .045))[0]
        counts = size[indices].prod(axis=1)
        ends = np.cumsum(counts)
        base = 0
        while base < len(indices):
            end = np.searchsorted(ends, ends[base]+240000, 'right')
            ids = indices[base:end]
            n = counts[base:end]
            a, b, c = projected[ids].transpose(1, 0, 2)
            ab, ac = b-a, c-a
            det = ab[:, 0]*ac[:, 1] - ab[:, 1]*ac[:, 0]
            inv = np.divide(1., det, out=np.zeros_like(det), where=np.abs(det) > 1e-6)
            j = np.repeat(np.arange(len(ids)), n)
            pixel = np.arange(len(j)) - np.repeat(np.cumsum(n)-n, n)
            y, x = np.divmod(pixel, size[ids[j], 0])
            x += lo[ids[j], 0]
            y += lo[ids[j], 1]
            dx, dy = x-a[j, 0], y-a[j, 1]
            u = (dx*ac[j, 1] - dy*ac[j, 0])*inv[j]
            v = (dy*ab[j, 0] - dx*ab[j, 1])*inv[j]
            good = (u >= -1e-6) & (v >= -1e-6) & (u+v <= 1.000001) & (inv[j] != 0)
            ij = j[good]
            heights = p[:, 1][tri[ids]]
            h = (heights[ij, 0]*(1-u[good]-v[good]) +
                 heights[ij, 1]*u[good] + heights[ij, 2]*v[good])
            np.maximum.at(self.depth, (y[good], x[good]), h)
            base = end

    def visibility(self, pos, normal, dot):
        pts = self.project(pos + normal*.023)
        x, y = np.rint(pts).astype(np.int32).T
        on_map = (x > 1) & (y > 1) & (x < self.depth.shape[1]-2) & (y < self.depth.shape[0]-2)
        x = np.clip(x, 1, self.depth.shape[1]-2)
        y = np.clip(y, 1, self.depth.shape[0]-2)
        bias = .034 + .034/np.maximum(dot, .19)
        exposure = np.zeros(len(pos), np.float32)
        for di, dj, weight in ((0, 0, .4), (1, 0, .15), (-1, 0, .15), (0, 1, .15), (0, -1, .15)):
            exposure += (self.depth[y+dj, x+di] <= pos[:, 1]+bias)*weight
        exposure[~on_map] = 1.
        return exposure

    def colour(self, part, visible=None):
        pos, normal, mat = part.pos, part.normal, part.mat
        # The source contains linear tint, baked local occlusion and warm /
        # cool lamp weights. Textures and Stage3D's target are in sRGB.
        tint = np.where(part.tint < .0031308, part.tint*12.92,
                        1.055*np.maximum(part.tint, 0.)**(1./2.4)-.055)
        if mat == 14:
            return np.minimum(1., tint*1.14+.08)
        dot = np.maximum(0., np.sum(normal*self.unit, axis=1))
        if visible is None:
            visible = self.visibility(pos, normal, dot)
        ambience = np.array((.649, .725, .828))
        beam = np.array((.794, .702, .561))
        if self.name in ('pass', 'city', 'fort', 'astrolabe'):
            ambience += np.array((.045, .01, -.019))
        if self.name == 'quarry':
            beam += np.array((.012, .03, .055))
            if mat == 7:
                # The granite and the red sandstone share a source texture.
                # Shift only the mine's distant cliffs toward blue slate.
                tint *= np.array((.844, 1.23, 1.86))
        if self.name == 'aurora':
            ambience = np.array((.498, .627, .801))
            beam = np.array((.675, .809, .948))
            if mat == 7:
                tint *= np.array((.711, 1.03, 1.59))
        light = ambience*(.965+.077*normal[:, 1:2]) + beam*(dot*visible)[:, None]
        lamps = np.array(((1., .52, .18), (.18, .57, 1.)))
        if self.name == 'aurora':
            lamps = np.array(((1., .43, .108), (.13, .88, 1.)))
        light += (part.lux @ lamps)*{'quarry': .52, 'aurora': .85}.get(self.name, .22)
        if mat == 0:
            # Painted type, beams and hand rails keep their authored hue.
            light = light*.79 + .21
        gain = {1: 1.02, 4: 1.47, 5: 1.41, 6: 1.09, 7: 1.16, 8: 1.56,
                9: 1.49 if self.name == 'quarry' else 1.27, 11: 1.16, 13: 1.11}
        if self.name == 'astrolabe':
            gain.update({2: 1.083, 11: 1.45, 13: 1.13})
        if self.name == 'aurora':
            gain.update({6: 1.13, 8: 1.59, 9: 1.53, 11: 1.39})
        return np.maximum(.04, (tint*.955+.045)*light*gain.get(mat, 1.))

    def floor_samples(self, light, lo):
        """Straddle the actual sun boundary with two rows of vertices.

        Uniform decimation blurred thin shadows and made the lower corners
        of crates appear to float. Pairing samples along the normal keeps
        the penumbra narrow even where it runs diagonally across the floor.
        """
        h, w = np.subtract(light.shape, 1)
        bright = light > .5
        crossing = ((bright[:-1, :-1] != bright[1:, :-1]) |
                    (bright[:-1, :-1] != bright[:-1, 1:]))
        y, x = np.nonzero(crossing)
        step = 10
        while True:
            cells = (y//step)*(1+w//step)+x//step
            _, indices = np.unique(cells, return_index=True)
            if len(indices) <= 3300:
                break
            step += 1
        x, y = x[indices], y[indices]
        dx = light[y, x+1]-light[y, x]
        dy = light[y+1, x]-light[y, x]
        length = np.maximum(.0001, np.hypot(dx, dy))
        delta = np.rint(np.column_stack((dx, dy))*(3.5/length)[:, None]).astype(int)
        edge = np.column_stack((x, y))
        v, u = np.mgrid[0:h:56, 0:w:56]
        grid = np.column_stack((u.ravel(), v.ravel()))
        samples = [grid, edge+delta, edge-delta, [[0, h], [w, 0], [w, h]]]
        # Independent of the sun direction, preserve local contact at the
        # inside and outside of the actual foreground cover footprints.
        ring = np.array([[-1,-1], [0,-1], [1,-1], [1,0], [1,1], [0,1], [-1,1], [-1,0]])
        for cx, cy, cz, width, high, depth, _ in self.boxes:
            if cy-high*.5 > .14 or cy+high*.5 < .3 or max(width, depth) > 15.:
                continue
            for pad in (.035, .53):
                pts = ring*(np.array([width, depth])*.5+pad)+[cx, cz]
                samples.append(np.rint((pts-lo)*self.SCALE).astype(int))
        result = np.clip(np.vstack(samples), 0, [w, h])
        return np.unique(result, axis=0)

    def finish_ground(self, part):
        """Retriangulate the floor at real shadow edges, avoiding a lightmap sampler."""
        lo = part.pos.min(axis=0)[[0, 2]]
        hi = part.pos.max(axis=0)[[0, 2]]
        ext = hi-lo
        a, b = np.rint((lo*self.SCALE+self.center)).astype(int)
        w, h = np.rint(ext*self.SCALE).astype(int)
        height = self.depth[b:b+h+1, a:a+w+1]
        cast = (height>.081).astype(np.float32)
        light = 1.-gaussian_filter(cast, 1.5)*.68-gaussian_filter(cast, 4.7)*.32
        samples = self.floor_samples(light, lo)
        x, y = samples.T
        points = samples/self.SCALE+lo
        pos = np.column_stack((points[:, 0], np.zeros(len(x)), points[:, 1]))
        uv = np.column_stack((pos[:, 0], pos[:, 2], np.ones(len(x))))
        base = part.pos
        source = np.column_stack((base[:, 0], base[:, 2], np.ones(len(base))))
        part.uv = uv @ np.linalg.lstsq(source, part.uv, rcond=None)[0]
        # Bilinear lookup into the original regular floor lattice retains
        # Blender's baked contact darkening under crates and overhangs.
        cols, rows = [ceil(float(n)/.63) for n in ext]
        if self.name in ('city', 'depot', 'fort'):
            cols, rows = [len(np.unique(base[:, axis]))-1 for axis in (0, 2)]
        ix, iz = np.rint((base[:, (0, 2)]-lo)/ext * [cols, rows]).astype(np.int32).T
        field = np.zeros((rows+1, cols+1, 5), np.float32)
        field[iz, ix] = np.column_stack((part.tint, part.lux))
        coords = [y*rows/h, x*cols/w]
        flat = np.column_stack([map_coordinates(f, coords, order=1) for f in field.transpose(2, 0, 1)])
        part.tint, part.lux = flat[:, :3], flat[:, 3:]
        if self.name in ('city', 'fort'):
            shade = np.ones(len(pos), np.float32)
            for cx, cy, cz, width, high, depth, _ in self.boxes:
                if cy-high*.5 > .2 or cy+high*.5 < .3:
                    continue
                dx = np.maximum(0., np.abs(pos[:, 0]-cx)-width*.5)
                dz = np.maximum(0., np.abs(pos[:, 2]-cz)-depth*.5)
                np.minimum(shade, 1.-.49*np.maximum(0., 1.-np.hypot(dx, dz)*.96)**2, out=shade)
            part.tint *= shade[:, None]
        part.pos = pos
        part.tri = Delaunay(points).simplices[:, [0, 2, 1]]
        part.normal = np.broadcast_to([0., 1., 0.], pos.shape)
        return self.colour(part, light[y, x])

"""Sample the approved absolute keys in Blender. Run pack_drowned_tide.gd next."""
from pathlib import Path
import struct
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / ".godot" / "living_tide"
OUT.mkdir(exist_ok=True)
scene = bpy.context.scene
objects = bpy.data.objects
colony = objects["01  /  One living tide"]
seed = objects["Choir seed | 1"]
# Keep the fast strike at source cadence. Spend fewer samples on slow drift.
TIDE = (list(range(31, 53, 3)) + list(range(58, 123, 8)) +
        list(range(126, 163, 4)) + [168, 188, 211, 235] +
        list(range(286, 351, 4)) + [354, 364, 376, 384, 396] +
        list(range(400, 446, 5)) + [449, 452, 454] + list(range(455, 464)) +
        [465, 468, 471, 475, 480, 487, 497, 508, 518])
BROOD = [570, 578, 583, 588, 592, 596, 601, 607, 614] + list(range(622, 642, 2)) + [
    651, 667, 673, 682, 693, 697, 700, 704, 708, 711, 714, 716, 719, 724, 730, 742, 750, 760]
JADE, REED, GOLD = (.026,.14,.055), (.024,.064,.050), (.76,.69,.25)


def points(mesh, name="co"):
    v = np.empty(len(mesh.vertices) * 3, "f")
    mesh.vertices.foreach_get(name, v)
    return v.reshape(-1, 3)


def pigment(o, name):
    v = np.empty(len(o.data.vertices) * 4, "f")
    o.data.color_attributes[name].data.foreach_get("color", v)
    return v.reshape(-1, 4)[:, :3]


def rgba8(data):
    return np.clip(data * 255 + .5, 0, 255).astype("u1")


def grid(rows, cols):
    i = np.arange(rows*cols).reshape(rows, cols)[:-1,:-1].ravel()
    return np.vstack((np.c_[i, i+cols, i+1], np.c_[i+1, i+cols, i+cols+1]))


def unit(v):
    lengths = np.linalg.norm(v, axis=-1, keepdims=True)
    return np.where(lengths < .00001, [0,0,1], v / np.maximum(lengths, .00001))


class Bake:
    def __init__(self, obj, nx, ny, rows, cols):
        self.body = obj
        self.dims = nx, ny
        self.parts = []
        self.count = 0
        assert len(obj.data.vertices) == nx * ny
        ii, jj = np.meshgrid(np.linspace(0,nx-1,rows).round().astype(int),
                             np.linspace(0,ny-1,cols).round().astype(int), indexing="ij")
        self.add(obj, (ii*ny+jj).ravel(), grid(rows, cols), (0,0,0), 0)
        self.uv = np.c_[((jj+.5)/ny).ravel(), ((ii+.5)/nx).ravel()]
        self.paint = rgba8(np.c_[np.sqrt(np.maximum(0, pigment(obj, "Imprint"))),
                                 pigment(obj, "Lantern")[:,1]*1.75])

    def add(self, obj, selection, faces, color, kind=1):
        ids = np.asarray(selection, dtype=int).ravel()
        rgb = np.broadcast_to(color, (len(ids),3))
        self.parts.append((obj, ids, self.count + np.asarray(faces).reshape(-1,3),
                           rgba8(np.c_[rgb, np.full(len(ids),kind)])))
        self.count += len(ids)

    def lily(self, obj, pads, bloom):
        # Retain actual pad contours and the petal curls on animated raft sockets.
        for i in range(pads):
            ring = i*216 + np.arange(108,135,2)
            chain = np.arange(1,len(ring))
            self.add(obj, np.r_[i*216+12,ring], np.c_[chain*0,chain+1,chain], JADE)
        if bloom:
            for j in range(15):
                offset = pads*216 + j*45
                ids = [2,15,17,19,30,32,34,42]
                faces = [[0,1,2],[0,2,3],[1,4,5],[1,5,2],[2,5,6],[2,6,3],[4,7,5],[5,7,6]]
                self.add(obj, offset+np.array(ids), faces,
                         (.76,.87,.65) if j<8 else (1,.91,.68), .65)

    def append_brood(self):
        self.lily(objects["Lily | sepals"], 2, True)
        calyx = objects["Floating calyx"]
        start = 0
        for i in range(10):
            ids = start + np.arange(55).reshape(11,5)[::2,::2]
            self.add(calyx, ids, grid(6,3), JADE if i%3 else REED)
            start += 110 + (79 if i%2==0 else 0)
        assert start == len(calyx.data.vertices)
        limbs = objects["Tripod gait | six forking runner roots"]
        mesh = limbs.data
        cols = np.zeros((len(mesh.vertices),3))
        for p in mesh.polygons:
            cols[list(p.vertices)] = [REED,(.184,.32,.14),GOLD,(.73,.96,.43)][p.material_index]
        self.add(limbs, np.arange(len(cols)), [tuple(t.vertices) for t in mesh.loop_triangles], cols)

    def append_tide(self):
        for i in range(11):
            bloom = i in (0,1,3,5,6)
            self.lily(objects["Raft %02d" % i], 2 if bloom else 1, bloom)
        # Draw a few hanging threads and ballistic droplets from the original study.
        drops = objects["Viscous filaments | release"]
        for i in range(0,18,2):
            ids = i*152 + np.arange(96).reshape(12,8)[[0,3,8,11]][:,[0,2,4,6,0]]
            self.add(drops, ids, grid(4,5), (.55,.77,.32), .65)
        splash = objects["Landfall | main spray"]
        for i in range(0,244,4):
            ids = i*30 + np.array([0,12,13,15,16,24])
            self.add(splash,ids,[[0,1,2],[0,2,3],[0,3,4],[0,4,1],[5,2,1],[5,3,2],[5,4,3],[5,1,4]],
                     (.6,.88,.85),.65)

    def sample(self, f):
        scene.frame_set(f)
        deps = bpy.context.evaluated_depsgraph_get()
        cache = {}
        coords, normals = [], []
        for obj, ids, _, _ in self.parts:
            if obj not in cache:
                # Collapse offstage ribbons/droplets to a point under the water.
                if obj.hide_viewport:
                    coords.append(np.zeros((len(ids),3)) - [0,0,1])
                    normals.append(np.tile([0,0,1],(len(ids),1)))
                    continue
                evaluated = obj.evaluated_get(deps)
                mat = np.asarray(evaluated.matrix_world)
                p = points(evaluated.data)
                if obj == self.body:
                    q = p.reshape(*self.dims,3)
                    normal = np.cross(np.gradient(q,axis=0), np.gradient(q,axis=1)).reshape(-1,3)
                else:
                    normal = points(evaluated.data, "normal")
                cache[obj] = (p @ mat[:3,:3].T + mat[:3,3], normal @ np.linalg.inv(mat[:3,:3]))
            v, n = cache[obj]
            coords.append(v[ids])
            normals.append(n[ids])
        p, n = np.vstack(coords), unit(np.vstack(normals))
        if self.body == seed:
            # The encounter owns planar movement. Keep just the local gait and recoil.
            p[:,:2] -= np.array(seed.location)[:2]
            yaw = .28
        elif f < 286:
            p[:,:2] -= [3.7,-2.2]
            yaw = .725
        else:
            yaw = 0
        c, s = np.cos(yaw), np.sin(yaw)
        for attr in (p,n):
            attr[:,:2] = attr[:,:2] @ [[c,s],[-s,c]]
        # Blender +X forward / Z up -> +Z forward / Y up.
        return p[:,[1,2,0]], n[:,[1,2,0]]

    def write(self, name, frames):
        indices = np.vstack([part[2] for part in self.parts])[:,::-1].copy()
        color = np.vstack([part[3] for part in self.parts])
        uv = np.zeros((self.count,2),"f")
        uv[:len(self.uv)] = self.uv
        width = 512
        stride = (self.count+width-1)//width
        size = (len(frames), stride*width, 4)
        positions, normals = np.zeros(size,"<f2"), np.zeros(size,"u1")
        for row,f in enumerate(frames):
            p,n = self.sample(f)
            assert np.isfinite(p).all() and np.isfinite(n).all() and np.max(abs(p)) < 20, f
            positions[row,:self.count,:3] = p
            normals[row,:self.count,:3] = rgba8(.5+.5*n)
        if self.body == colony:
            # Limit the bounds to visible spray. Keep the trailing key collapsed
            # at the same shore contact to avoid streaks from the origin.
            spray = positions[:, self.count-61*6:self.count, :3]
            spray[frames.index(459)-1] = spray[frames.index(459)].reshape(61,6,3).mean(1).repeat(6,0)
            spray[:, :, 1] = np.maximum(spray[:, :, 1], -.5)
            # Collapse a whole droplet only after it has fallen under the bank.
            for part in spray:
                groups = part.reshape(61,6,3)
                groups[groups[:,:,1].max(axis=1) <= -.49] = [0,-.5,6.75]
            # Preserve the leading underside sample and check contact against
            # the actual slam point, one frame either side of the drop.
            lip = positions[:, 84*84+42, :3]
            assert lip[frames.index(458),1] > .35
            assert abs(lip[frames.index(459),1]) < .08
            assert np.linalg.norm(lip[frames.index(459),:3] - [0,0,6.75]) < .36
            peak = positions[frames.index(449),:96*84,:3]
            assert peak[:,1].max() > 6 and peak[:,2].max() > 8.5
        assert indices.min() >= 0 and indices.max() < self.count
        with (OUT/(name+".bin")).open("wb") as out:
            out.write(struct.pack("<7I",self.count,indices.size,len(frames),width,stride,*self.dims))
            for part in (np.array(frames,"<i4"),indices.astype("<i4"),uv,color,self.paint,positions,normals):
                out.write(part.tobytes())
        print(name,self.count,"vertices",len(indices),"triangles",len(frames),"poses",flush=True)


if __name__ == "__main__":
    tide = Bake(colony,292,252,96,84)
    tide.append_tide()
    tide.write("congregation",TIDE)
    bud = Bake(seed,110,84,34,24)
    bud.append_brood()
    bud.write("shore_brood",BROOD)

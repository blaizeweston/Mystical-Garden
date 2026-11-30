"""Bake six buttress joins and a continuous basal bark strip per imported Heart.
Run after the Heart GLBs exist: python prepare_heart_roots.py assets/heart
"""
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter


# The saved socket numbers define routing sectors. Find the actual buttress in
# each sector independently for every sculpt, keeping existing saves usable.
SECTORS = np.arctan2([.98, 1.28, -.35, -.4, -1.89, -1.89],
                     [-1.69, 1.37, 1.83, -1.84, -1.04, .36])
ANGLES = np.arange(1024) * (2 * np.pi / 1024)
RAYS = np.stack([np.cos(ANGLES), np.sin(ANGLES)], axis=1)
ROWS = 192


def cross(a, b):
    return a[..., 0] * b[..., 1] - a[..., 1] * b[..., 0]


def read_trunk(path):
    raw = path.read_bytes()
    length = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + length])
    buf = raw[28 + length:]
    surface = doc["meshes"][0]["primitives"][0]

    def read(i, columns):
        acc = doc["accessors"][i]
        off = doc["bufferViews"][acc["bufferView"]].get("byteOffset", 0)
        return np.frombuffer(buf, {5125: "<u4", 5126: "<f4"}[acc["componentType"]],
                             acc["count"] * columns, off).reshape(-1, columns)

    tri = read(surface["indices"], 1).reshape(-1, 3)
    pos = read(surface["attributes"]["POSITION"], 3)[tri]
    uv = read(surface["attributes"]["TEXCOORD_0"], 2)[tri]
    return pos, uv


def section(y, pos, uvs):
    """Intersect a level ring of rays with actual triangles; interpolate source UVs."""
    mask = (pos[:, :, 1].min(axis=1) < y) & (pos[:, :, 1].max(axis=1) >= y)
    p, uv = pos[mask], uvs[mask]
    q, uv_q = np.roll(p, -1, axis=1), np.roll(uv, -1, axis=1)
    edges = (p[:, :, 1] < y) != (q[:, :, 1] < y)
    f = ((y-p[:, :, 1])[edges] / (q[:, :, 1]-p[:, :, 1])[edges])[:, None]
    pts = (p[edges]+f*(q-p)[edges]).reshape(-1, 2, 3)[:, :, [0, 2]]
    st = (uv[edges]+f*(uv_q-uv)[edges]).reshape(-1, 2, 2)
    a, b = pts[:, 0], pts[:, 1]
    edge = b-a
    denom = cross(RAYS[:, None], edge)
    with np.errstate(divide="ignore", invalid="ignore"):
        r = cross(a, edge) / denom
        t = cross(a, RAYS[:, None]) / denom
    r = np.where((t >= 0) & (t <= 1) & (r > 0), r, -np.inf)
    face = r.argmax(axis=1)
    radius = r[np.arange(len(RAYS)), face]
    frac = t[np.arange(len(RAYS)), face, None]
    tex = st[face, 0] + frac*(st[face, 1]-st[face, 0])
    return radius, tex, np.flatnonzero(mask)[face]


def sample(image, uv):
    # glTF UV (0,0) is the upper left of the source image.
    h, w = image.shape[:2]
    xy = (uv % 1) * [w, h] - .5
    ix, iy = np.floor(xy).astype(int).T
    fx, fy = (xy - np.floor(xy)).T[:, :, None]
    a = (1-fx)*image[iy % h, ix % w] + fx*image[iy % h, (ix+1) % w]
    b = (1-fx)*image[(iy+1) % h, ix % w] + fx*image[(iy+1) % h, (ix+1) % w]
    return np.rint((1-fy)*a+fy*b).astype(np.uint8)


def unit(v):
    return v / np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)


def bake(dest, names):
    atlas = []
    normals = []
    sockets = []
    delta = np.abs(np.angle(np.exp(1j * (ANGLES[:, None]-SECTORS))))
    sectors = delta.argmin(axis=1)
    for name in names:
        pos, uv = read_trunk(dest / (name + ".glb"))
        # Express the artist's tangent-space detail in the unwrapped bark frame.
        e1, e2 = pos[:,1]-pos[:,0], pos[:,2]-pos[:,0]
        uv1, uv2 = uv[:,1]-uv[:,0], uv[:,2]-uv[:,0]
        handed = np.sign(cross(uv1, uv2))[:,None]
        tangent = unit((e1*uv2[:,1:]-e2*uv1[:,1:])*handed)
        normal = unit(np.cross(e1,e2))
        bitangent = np.cross(normal,tangent)*handed
        angular = np.stack([-RAYS[:,1],np.zeros(len(RAYS)),RAYS[:,0]],axis=1)
        height = pos[:, :, 1].max()
        # Use a horizontal section through solid basal wood, above the uneven sole.
        y = float(np.clip(height * .13, .13, .38))
        outer, _, _ = section(y, pos, uv)
        upper_y = y + float(np.clip(height*.13, .16, .38))
        inner, _, _ = section(upper_y, pos, uv)
        crest = np.mean([np.roll(outer, n) for n in range(-8, 9)], axis=0)
        joins = []
        for s in range(6):
            i = np.argmax(np.where((sectors == s) & np.isfinite(crest),
                                   crest * (1 - .09*delta[:, s]), -np.inf))
            if not np.isfinite(crest[i]):
                raise ValueError(f"{name} has no basal contact in sector {s}")
            # Follow the same ridge back up the trunk, allowing bent buttresses.
            window = (i + np.arange(-24, 25)) % len(RAYS)
            j = window[np.argmax(inner[window] * (1-.0015*np.abs(np.arange(-24,25))))]
            toe = RAYS[i]*outer[i]
            shoulder = RAYS[j]*inner[j]
            forward = toe-shoulder
            forward += RAYS[i]*max(.12, .30-float(forward @ RAYS[i]))
            forward /= np.linalg.norm(forward)
            inset = float(np.clip(outer[i]*.18, .17, .35))
            # Start inside the measured cross-section, then emerge along its slope.
            start = toe - RAYS[i]*inset
            axis = np.array([forward[0], -min(.42,(upper_y-y)/max(.22,np.linalg.norm(toe-shoulder))),forward[1]])
            axis /= np.linalg.norm(axis)
            joins.append({"start":np.round([start[0], y, start[1]],4).tolist(),
                          "axis":np.round(axis,4).tolist(), "bark_u": round(i/len(RAYS),5)})
        sockets.append(joins)
        pigment = np.asarray(Image.open(dest / (name+"_0.jpg")).convert("RGB"))
        rough = np.asarray(Image.open(dest / (name+"_1.jpg")).convert("RGB"))
        source_normals = np.asarray(Image.open(dest / (name+"_2.png")).convert("RGB"))
        band, normal_band = [], []
        for h in np.linspace(y, min(height*.53, y+1.12), ROWS):
            radii, coords, face = section(h,pos,uv)
            valid = np.isfinite(radii)
            if not valid.all():
                # A split trunk can leave a few empty rays. Fill those texels from
                # the nearest real bark samples on either side of the angular seam.
                if not valid.any():raise ValueError(f"{name}: empty bark ring")
                good = np.flatnonzero(valid)
                missing = np.flatnonzero(~valid)
                dist = abs(missing[:,None]-good)
                neighbour = good[np.minimum(dist,len(RAYS)-dist).argmin(axis=1)]
                coords[missing] = coords[neighbour]
                face[missing] = face[neighbour]
            n = normal[face]
            across = unit(angular-(angular*n).sum(1)[:,None]*n)
            up = np.cross(across,n)
            up *= np.where(up[:,1:2]<0,-1.,1.)
            detail = sample(source_normals,coords)/127.5-1.
            slope = tangent[face]*detail[:,:1] + bitangent[face]*detail[:,1:2]
            mapped = unit(np.column_stack([(slope*across).sum(1),(slope*up).sum(1),detail[:,2]]))
            normal_band.append(np.clip((mapped+1)*127.5,0,255).astype(np.uint8))
            band.append(np.column_stack([sample(pigment,coords),sample(rough,coords)[:,1]]))
        # Guards isolate adjacent stages during mip filtering.
        band = np.array(band)
        # Soften the broad recess shadows baked onto the original trunk. The
        # narrower moving limb receives its own dynamic light; keep the fine grain.
        low = np.asarray(Image.fromarray(band[:,:,:3]).filter(ImageFilter.GaussianBlur(11)))
        tone = np.median(low, axis=(0,1))
        band[:,:,:3] = np.clip(band[:,:,:3] + .38*(tone-low),0,255).astype(np.uint8)
        for rows, output in [(band,atlas),(np.array(normal_band),normals)]:
            output.append(np.concatenate([rows[:1].repeat(4,axis=0),rows,rows[-1:].repeat(4,axis=0)]))
    Image.fromarray(np.concatenate(atlas)).save(dest/"root_bark.png")
    Image.fromarray(np.concatenate(normals)).save(dest/"root_bark_normal.png")
    (dest/"root_sockets.json").write_text(json.dumps(sockets,indent=2)+"\n",encoding="utf8")


if __name__ == "__main__":
    from prepare_heart_stages import NAMES
    bake(Path(sys.argv[1]),NAMES)

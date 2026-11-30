"""Derive runtime Heart models from the artist's eight untouched GLBs.
Usage: python prepare_heart_stages.py SOURCE_FOLDER OUTPUT_FOLDER
Requires NumPy and Pillow. glTF +Y is up and +Z faces the Garden camera.
"""
import io
import json
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image

NAMES = ("dormant", "awakening", "rejuvenation", "verdant", "lifegiver", "great_canopy", "cathedral", "worldheart")
SCALES = (1.68, 1.85, 2.10, 2.65, 3.55, 5.0, 6.8, 12.3)


def derive(source, dest, stage):
    raw = source.read_bytes()
    size = struct.unpack_from("<I", raw, 12)[0]
    doc = json.loads(raw[20:20 + size])
    binary = raw[28 + size:]
    views = doc["bufferViews"]
    original = doc["meshes"][0]["primitives"][0]

    def read(idx):
        a = doc["accessors"][idx]
        view = views[a["bufferView"]]
        dtype = {5123: "<u2", 5125: "<u4", 5126: "<f4"}[a["componentType"]]
        shape = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        return np.frombuffer(binary, dtype, a["count"] * shape, view.get("byteOffset", 0) + a.get("byteOffset", 0)).reshape(-1, shape)

    p = read(original["attributes"]["POSITION"]).copy()
    tri = read(original["indices"]).reshape(-1, 3)
    p[:, 1] -= p[:, 1].min()
    height = p[:, 1].max()
    foot = p[p[:, 1] < height * .12]
    center = (foot.min(0) + foot.max(0)) / 2
    p[:, [0, 2]] -= center[[0, 2]]
    p *= SCALES[stage]
    height *= SCALES[stage]
    # External images keep the runtime mesh compact and the textures individually importable.
    for i, image in enumerate(doc["images"]):
        view = views[image["bufferView"]]
        offset = view.get("byteOffset", 0)
        tex = Image.open(io.BytesIO(binary[offset:offset + view["byteLength"]])).convert("RGB")
        tex.thumbnail((1536, 1536) if stage > 4 else (1024, 1024), Image.Resampling.LANCZOS)
        name = f"{NAMES[stage]}_{i}.{'png' if i == 2 else 'jpg'}"
        tex.save(dest / name, **({} if i == 2 else {"quality": 92}))
        doc["images"][i] = {"uri": name}
    buf = bytearray()
    accessors = []
    new_views = []

    def add(array, component, kind):
        while len(buf) % 4:
            buf.append(0)
        encoded = array.tobytes()
        new_views.append({"buffer": 0, "byteOffset": len(buf), "byteLength": len(encoded)})
        buf.extend(encoded)
        entry = {"bufferView": len(new_views)-1, "componentType": component, "count": len(array), "type": kind}
        if kind == "VEC3":
            entry.update(min=array.min(0).tolist(), max=array.max(0).tolist())
        accessors.append(entry)
        return len(accessors)-1

    attrs = {key: add((p if key == "POSITION" else read(idx)).astype("<f4"), 5126, doc["accessors"][idx]["type"]) for key, idx in original["attributes"].items()}
    meshes, nodes = [], []

    def mesh(name, attributes, indices, material):
        primitive = {"attributes": attributes, "indices": add(indices.flatten().astype("<u4"), 5125, "SCALAR"), "material": material}
        nodes.append({"name": name, "mesh": len(meshes)})
        meshes.append({"name": name, "primitives": [primitive]})

    if stage == 7:
        # A curved crown boundary keeps the heavy central fork with the trunk.
        c = p[tri].mean(1)
        radius = np.hypot(c[:, 0], c[:, 2]) / SCALES[stage]
        crown = c[:, 1] / height > np.clip(.79 - .92 * radius, .37, .79)
        mesh("Trunk", attrs, tri[~crown], 0)
        mesh("Canopy", attrs, tri[crown], 0)
    else:
        mesh("Trunk", attrs, tri, 0)

    # Fit the narrow seam to the actual forward bark surface at each height.
    faces = p[tri]
    a, b, c = faces.transpose(1, 0, 2)
    v, w = b-a, c-a
    det = v[:, 0]*w[:, 1] - v[:, 1]*w[:, 0]
    det = np.where(abs(det) > 1e-9, det, np.nan)
    def front(x, y):
        u = ((x-a[:, 0])*w[:, 1] - (y-a[:, 1])*w[:, 0]) / det
        t = (v[:, 0]*(y-a[:, 1]) - v[:, 1]*(x-a[:, 0])) / det
        ok = (u >= 0) & (t >= 0) & (u+t <= 1)
        return float(np.max((a[:, 2] + u*v[:, 2] + t*w[:, 2])[ok])) if ok.any() else None

    seam, strips = [], []
    for j, t in enumerate(np.linspace(0, 1, 32)):
        y = height * (.105 + t * (.31 if stage < 5 else .25))
        x = (.025*np.sin(5*t) - .019*t) * SCALES[stage]
        width = (.001 + .018*np.sin(np.pi*t)**.72) * SCALES[stage]
        for dx in (-width, 0., width):
            z = front(x+dx, y)
            if z is None:
                raise ValueError(f"{source.name}: fissure misses bark at {x+dx},{y}")
            seam.append((x+dx, y, z + .008 + (.004 if dx == 0 else 0)))
        if j:
            n = 3*j
            strips.extend([n-3,n-2,n,n,n-2,n+1,n-2,n-1,n+1,n+1,n-1,n+2])
    doc["materials"].append({"name":"HeartSeam","doubleSided":True})
    mesh("Fissure", {"POSITION":add(np.array(seam, dtype="<f4"),5126,"VEC3")}, np.array(strips), 1)
    doc.update(nodes=nodes, meshes=meshes, scenes=[{"nodes":list(range(len(nodes)))}], scene=0, bufferViews=new_views, accessors=accessors)
    while len(buf)%4:
        buf.append(0)
    doc["buffers"]=[{"byteLength":len(buf)}]
    js=json.dumps(doc,separators=(",",":")).encode()
    js+=b" "*(-len(js)%4)
    out=struct.pack("<4sIIII",b"glTF",2,28+len(js)+len(buf),len(js),0x4e4f534a)+js+struct.pack("<II",len(buf),0x004e4942)+buf
    (dest / (NAMES[stage]+".glb")).write_bytes(out)
    # Sample the low buttress in each of the six saved logical socket directions.
    ground = p[(p[:, 1] >= .025) & (p[:, 1] <= .34)]
    anchors = []
    for dx, dz in [(-1.69,.98),(1.37,1.28),(1.83,-.35),(-1.84,-.4),(-1.04,-1.89),(.36,-1.89)]:
        direction=np.array([dx,dz])/np.hypot(dx,dz)
        xz=ground[:,[0,2]]
        radii=np.linalg.norm(xz,axis=1)
        near=(xz @ direction) > .95*radii
        reach=float(np.percentile(radii[near],80))*.83 if near.any() else .65
        anchors.append([round(float(direction[0]*reach),3),.08,round(float(direction[1]*reach),3)])
    print(NAMES[stage], "metres", np.round(np.ptp(p, axis=0),2), "triangles", len(tri))
    return anchors


if __name__ == "__main__":
    root, dest = map(Path, sys.argv[1:])
    dest.mkdir(parents=True, exist_ok=True)
    sockets=[]
    for i in range(8):
        source, = root.glob(f"Stage {i+1}*/*.glb")
        sockets.append(derive(source, dest, i))
    (dest / "root_sockets.json").write_text(json.dumps(sockets,indent=2)+"\n",encoding="utf-8")

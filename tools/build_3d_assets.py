import json
import math
import os
import random
import struct
from PIL import Image, ImageDraw

BASE_DIR = "/home/antigravity/neon-dash/assets"
TEX_DIR = os.path.join(BASE_DIR, "textures")
MOD_DIR = os.path.join(BASE_DIR, "models")
os.makedirs(TEX_DIR, exist_ok=True)
os.makedirs(MOD_DIR, exist_ok=True)

# ==============================================================================
# 1. HIGH-RES 512x512 PAINTED CARTOON TEXTURES
# ==============================================================================
def make_ballast():
    img = Image.new("RGB", (512, 512), (78, 74, 72))
    draw = ImageDraw.Draw(img)
    rng = random.Random(42)
    for _ in range(3200):
        x = rng.randint(0, 511)
        y = rng.randint(0, 511)
        r = rng.randint(3, 8)
        v = rng.randint(-22, 24)
        c = (max(30, min(140, 82 + v)), max(30, min(140, 78 + v)), max(30, min(140, 76 + v)))
        draw.ellipse([x - r, y - r, x + r, y + r], fill=c)
    img.save(os.path.join(TEX_DIR, "ballast.png"))

def make_sidewalk():
    img = Image.new("RGB", (512, 512), (195, 200, 210))
    draw = ImageDraw.Draw(img)
    for y in range(0, 512, 128):
        for x in range(0, 512, 128):
            shade = 205 if ((x // 128 + y // 128) % 2 == 0) else 192
            draw.rectangle([x + 3, y + 3, x + 125, y + 125], fill=(shade, shade + 4, shade + 10), outline=(140, 146, 156), width=4)
    img.save(os.path.join(TEX_DIR, "sidewalk.png"))

def make_hazard(col_a, col_b, name):
    img = Image.new("RGB", (512, 256), col_b)
    draw = ImageDraw.Draw(img)
    for x in range(-256, 768, 96):
        pts = [(x, 256), (x + 48, 256), (x + 200, 0), (x + 152, 0)]
        draw.polygon(pts, fill=col_a)
    draw.rectangle([0, 0, 511, 255], outline=(40, 44, 54), width=12)
    img.save(os.path.join(TEX_DIR, name))

def make_train_tex(main_col, stripe_col, graffiti_col, name):
    img = Image.new("RGB", (512, 512), main_col)
    draw = ImageDraw.Draw(img)
    # Corrugated metal ribs on lower half
    dark = tuple(max(0, c - 26) for c in main_col)
    light = tuple(min(255, c + 24) for c in main_col)
    for y in range(280, 500, 16):
        draw.line([(0, y), (512, y)], fill=dark, width=4)
        draw.line([(0, y + 4), (512, y + 4)], fill=light, width=2)
    # Bold Subway racing stripes
    draw.rectangle([0, 210, 512, 260], fill=stripe_col)
    draw.rectangle([0, 260, 512, 276], fill=(250, 250, 252))
    draw.rectangle([0, 196, 512, 210], fill=(250, 250, 252))
    # Playful painted cartoon graffiti splash!
    draw.ellipse([70, 300, 210, 430], fill=graffiti_col)
    draw.ellipse([95, 325, 185, 405], fill=stripe_col)
    draw.polygon([(310, 420), (360, 300), (410, 420), (295, 345), (425, 345)], fill=graffiti_col)
    img.save(os.path.join(TEX_DIR, name))

def make_building_tex(wall_col, trim_col, name):
    img = Image.new("RGB", (512, 512), wall_col)
    draw = ImageDraw.Draw(img)
    mortar = tuple(max(0, c - 24) for c in wall_col)
    # Brick courses
    for row, y in enumerate(range(0, 512, 32)):
        draw.line([(0, y), (512, y)], fill=mortar, width=3)
        off = 32 if row % 2 else 0
        for x in range(off, 512, 64):
            draw.line([(x, y), (x, y + 32)], fill=mortar, width=3)
    # Cartoon windows with frames & awnings
    for wy in [48, 200, 352]:
        for wx in [48, 196, 344]:
            draw.rectangle([wx - 6, wy - 6, wx + 114, wy + 106], fill=trim_col)
            draw.rectangle([wx, wy, wx + 108, wy + 100], fill=(145, 215, 245))
            draw.line([(wx + 54, wy), (wx + 54, wy + 100)], fill=trim_col, width=5)
            draw.line([(wx, wy + 46), (wx + 108, wy + 46)], fill=trim_col, width=5)
            # Awning
            draw.polygon([(wx - 10, wy - 4), (wx + 118, wy - 4), (wx + 124, wy + 20), (wx - 16, wy + 20)], fill=(235, 72, 64))
    img.save(os.path.join(TEX_DIR, name))

# ==============================================================================
# 2. SCULPTED .GLB (glTF 2.0) MESH BUILDER
# ==============================================================================
def write_glb(filepath, positions, normals, uvs, indices):
    pos_bytes = b"".join(struct.pack("<3f", *p) for p in positions)
    nrm_bytes = b"".join(struct.pack("<3f", *n) for n in normals)
    uv_bytes = b"".join(struct.pack("<2f", *u) for u in uvs)
    idx_bytes = b"".join(struct.pack("<I", i) for i in indices)

    def pad4(b):
        return b + b"\x00" * ((4 - len(b) % 4) % 4)

    pos_off = 0
    nrm_off = len(pos_bytes)
    uv_off = nrm_off + len(nrm_bytes)
    idx_off = uv_off + len(uv_bytes)
    bin_blob = pad4(pos_bytes + nrm_bytes + uv_bytes + idx_bytes)

    min_p = [min(p[i] for p in positions) for i in range(3)]
    max_p = [max(p[i] for p in positions) for i in range(3)]

    gltf = {
        "asset": {"version": "2.0", "generator": "NeonDashBuilder"},
        "scene": 0,
        "scenes": [{"nodes": [0]}],
        "nodes": [{"mesh": 0}],
        "meshes": [{
            "primitives": [{
                "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
                "indices": 3
            }]
        }],
        "buffers": [{"byteLength": len(bin_blob)}],
        "bufferViews": [
            {"buffer": 0, "byteOffset": pos_off, "byteLength": len(pos_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": nrm_off, "byteLength": len(nrm_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": uv_off, "byteLength": len(uv_bytes), "target": 34962},
            {"buffer": 0, "byteOffset": idx_off, "byteLength": len(idx_bytes), "target": 34963},
        ],
        "accessors": [
            {"bufferView": 0, "componentType": 5126, "count": len(positions), "type": "VEC3", "min": min_p, "max": max_p},
            {"bufferView": 1, "componentType": 5126, "count": len(normals), "type": "VEC3"},
            {"bufferView": 2, "componentType": 5126, "count": len(uvs), "type": "VEC2"},
            {"bufferView": 3, "componentType": 5125, "count": len(indices), "type": "SCALAR"},
        ],
    }
    json_bytes = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    json_bytes += b" " * ((4 - len(json_bytes) % 4) % 4)

    total_len = 12 + 8 + len(json_bytes) + 8 + len(bin_blob)
    header = struct.pack("<3I", 0x46546C67, 2, total_len)
    json_chunk = struct.pack("<2I", len(json_bytes), 0x4E4F534A) + json_bytes
    bin_chunk = struct.pack("<2I", len(bin_blob), 0x004E4942) + bin_blob

    with open(filepath, "wb") as f:
        f.write(header + json_chunk + bin_chunk)

def build_loft_mesh(rings, segs=20, closed_caps=True):
    """rings: list of (y, rx, rz, z_offset) -> builds smooth organic mesh with averaged normals."""
    positions, uvs, indices = [], [], []
    n_rings = len(rings)
    for r_i, (y, rx, rz, z_off) in enumerate(rings):
        v = r_i / max(1, n_rings - 1)
        for s_i in range(segs + 1):
            u = s_i / segs
            ang = u * math.tau
            x = math.cos(ang) * rx
            z = math.sin(ang) * rz + z_off
            positions.append([x, y, z])
            uvs.append([u, v])

    stride = segs + 1
    for r_i in range(n_rings - 1):
        for s_i in range(segs):
            a = r_i * stride + s_i
            b = a + 1
            c = a + stride
            d = c + 1
            indices.extend([a, b, c, b, d, c])

    # Compute smooth normals
    normals = [[0.0, 0.0, 0.0] for _ in positions]
    for i in range(0, len(indices), 3):
        ia, ib, ic = indices[i], indices[i + 1], indices[i + 2]
        pa, pb, pc = positions[ia], positions[ib], positions[ic]
        ux, uy, uz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
        vx, vy, vz = pc[0] - pa[0], pc[1] - pa[1], pc[2] - pa[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        for idx in (ia, ib, ic):
            normals[idx][0] += nx
            normals[idx][1] += ny
            normals[idx][2] += nz

    for n in normals:
        l = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1.0
        n[0] /= l; n[1] /= l; n[2] /= l

    return positions, normals, uvs, indices

def build_all_models():
    # 1. Sculpted Hoodie Torso (humanoid shoulders, waist, rounded hips)
    torso_rings = [
        (-0.45, 0.02, 0.02, 0.0),
        (-0.40, 0.28, 0.20, 0.0),
        (-0.15, 0.30, 0.22, 0.0),
        (0.10, 0.27, 0.20, 0.0),
        (0.32, 0.35, 0.23, 0.0),
        (0.44, 0.20, 0.17, 0.0),
        (0.48, 0.02, 0.02, 0.0),
    ]
    write_glb(os.path.join(MOD_DIR, "torso_hoodie.glb"), *build_loft_mesh(torso_rings, 22))

    # 2. Sculpted Tapered Limb (smooth shoulder/hip to cuff)
    limb_rings = [
        (0.0, 0.02, 0.02, 0.0),
        (-0.04, 0.125, 0.125, 0.0),
        (-0.25, 0.115, 0.115, 0.0),
        (-0.48, 0.10, 0.10, 0.0),
        (-0.54, 0.02, 0.02, 0.0),
    ]
    write_glb(os.path.join(MOD_DIR, "limb_tapered.glb"), *build_loft_mesh(limb_rings, 16))

    # 3. Sculpted Cartoon Sneaker (rounded toe-box, arched heel)
    shoe_rings = [
        (-0.08, 0.02, 0.02, -0.05),
        (-0.06, 0.14, 0.23, -0.05),
        (0.02, 0.145, 0.24, -0.06),
        (0.09, 0.12, 0.18, -0.02),
        (0.14, 0.10, 0.13, 0.04),
        (0.16, 0.02, 0.02, 0.04),
    ]
    write_glb(os.path.join(MOD_DIR, "sneaker.glb"), *build_loft_mesh(shoe_rings, 18))

    # 4. Sculpted Smooth Animal Head (integrated cheeks + snout bulge on -Z)
    segs = 24
    rings_cnt = 16
    positions, uvs, indices = [], [], []
    for r_i in range(rings_cnt + 1):
        v = r_i / rings_cnt
        phi = v * math.pi  # 0 (top) to pi (bottom)
        sin_p = math.sin(phi)
        cos_p = math.cos(phi)
        for s_i in range(segs + 1):
            u = s_i / segs
            theta = u * math.tau
            x = sin_p * math.cos(theta) * 0.36
            y = cos_p * 0.35
            z = sin_p * math.sin(theta) * 0.35
            # Smooth snout protrusion on front (-Z, lower face)
            front_factor = max(0.0, -math.sin(theta)) * max(0.0, sin_p)
            lower_factor = max(0.0, math.sin((v - 0.38) * math.pi)) if v > 0.38 else 0.0
            z -= (front_factor ** 1.6) * (lower_factor ** 1.2) * 0.16
            positions.append([x, y, z])
            uvs.append([u, v])

    stride = segs + 1
    for r_i in range(rings_cnt):
        for s_i in range(segs):
            a = r_i * stride + s_i
            b = a + 1
            c = a + stride
            d = c + 1
            indices.extend([a, c, b, b, c, d])

    normals = [[0.0, 0.0, 0.0] for _ in positions]
    for i in range(0, len(indices), 3):
        ia, ib, ic = indices[i], indices[i + 1], indices[i + 2]
        pa, pb, pc = positions[ia], positions[ib], positions[ic]
        ux, uy, uz = pb[0] - pa[0], pb[1] - pa[1], pb[2] - pa[2]
        vx, vy, vz = pc[0] - pa[0], pc[1] - pa[1], pc[2] - pa[2]
        nx, ny, nz = uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx
        for idx in (ia, ib, ic):
            normals[idx][0] += nx; normals[idx][1] += ny; normals[idx][2] += nz
    for n in normals:
        l = math.sqrt(n[0] ** 2 + n[1] ** 2 + n[2] ** 2) or 1.0
        n[0] /= l; n[1] /= l; n[2] /= l
    write_glb(os.path.join(MOD_DIR, "animal_head.glb"), positions, normals, uvs, indices)

    # 5. Sculpted Organic Lion Mane (wavy continuous ring around face)
    mane_pos, mane_nrm, mane_uv, mane_idx = [], [], [], []
    m_segs = 32
    t_segs = 12
    for i in range(m_segs + 1):
        u = i / m_segs
        ang = u * math.tau
        wave = 1.0 + 0.16 * math.sin(ang * 9.0)
        cx = math.cos(ang) * 0.36 * wave
        cy = math.sin(ang) * 0.36 * wave
        for j in range(t_segs + 1):
            v = j / t_segs
            tang = v * math.tau
            r_tube = 0.16 * (0.9 + 0.15 * math.sin(ang * 9.0))
            x = cx + math.cos(ang) * math.cos(tang) * r_tube
            y = cy + math.sin(ang) * math.cos(tang) * r_tube
            z = 0.06 + math.sin(tang) * r_tube * 0.85
            mane_pos.append([x, y, z])
            mane_nrm.append([math.cos(ang) * math.cos(tang), math.sin(ang) * math.cos(tang), math.sin(tang)])
            mane_uv.append([u, v])
    stride = t_segs + 1
    for i in range(m_segs):
        for j in range(t_segs):
            a = i * stride + j
            b = a + 1
            c = a + stride
            d = c + 1
            mane_idx.extend([a, c, b, b, c, d])
    write_glb(os.path.join(MOD_DIR, "lion_mane.glb"), mane_pos, mane_nrm, mane_uv, mane_idx)

if __name__ == "__main__":
    make_ballast()
    make_sidewalk()
    make_hazard((242, 42, 48), (250, 250, 252), "barrier_low.png")
    make_hazard((255, 206, 28), (32, 36, 44), "barrier_high.png")
    make_hazard((255, 190, 24), (230, 105, 18), "ramp_stripe.png")
    make_train_tex((34, 115, 224), (255, 208, 32), (255, 70, 95), "train_blue.png")
    make_train_tex((218, 52, 58), (248, 244, 232), (40, 205, 220), "train_red.png")
    make_train_tex((32, 165, 122), (255, 165, 32), (255, 225, 45), "train_green.png")
    make_train_tex((232, 134, 34), (42, 76, 165), (255, 235, 80), "train_orange.png")
    make_building_tex((216, 108, 82), (245, 236, 220), "building_1.png")
    make_building_tex((88, 162, 222), (245, 245, 250), "building_2.png")
    make_building_tex((232, 182, 78), (92, 66, 52), "building_3.png")
    build_all_models()
    print("ASSETS_GENERATED_OK")

#!/usr/bin/env python3
"""
Bake crisp 512x512 opaque RGB anatomical gauntlet detail masks directly from the exported
left.glb and right.glb geometry, UVs, and exact 25-bone joint positions.
Using opaque RGB eliminates mipmap/compression alpha-zeroing on gold cuff pixels!
Channels:
  R = lava_fissure  (thin glowing cracks at knuckle bends + MCP valleys + forearm V-chevrons)
  G = gold_cuff     (3D beveled gold wrist cuff mask with dark recessed lip edges)
  B = plate_ao_seam (crisp dark obsidian armor plate ink lines & crevice AO)
"""
import json
import math
import os
import struct
from PIL import Image

REPO = "/home/antigravity/kadim-muhurler-godot"
TEX_SIZE = 512


def clamp01(x: float) -> float:
    return 0.0 if x < 0.0 else (1.0 if x > 1.0 else x)


def smoothstep(e0: float, e1: float, x: float) -> float:
    t = clamp01((x - e0) / (e1 - e0 + 1e-9))
    return t * t * (3.0 - 2.0 * t)


def load_glb(path: str):
    with open(path, "rb") as f:
        f.read(12)
        clen, _ = struct.unpack("<I4s", f.read(8))
        j = json.loads(f.read(clen).decode("utf-8"))
        blen, _ = struct.unpack("<I4s", f.read(8))
        blob = f.read(blen)

    accs = j["accessors"]
    bvs = j["bufferViews"]

    def read_acc(idx):
        a = accs[idx]
        bv = bvs[a["bufferView"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        cnt = a["count"]
        nc = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}[a["type"]]
        fmt = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}[a["componentType"]]
        sz = struct.calcsize(fmt) * nc
        stride = bv.get("byteStride", sz)
        out = []
        for i in range(cnt):
            vals = struct.unpack_from("<" + fmt * nc, blob, off + i * stride)
            out.append(vals if nc > 1 else vals[0])
        return out

    prim = j["meshes"][0]["primitives"][0]
    pos = read_acc(prim["attributes"]["POSITION"])
    nrm = read_acc(prim["attributes"]["NORMAL"])
    uv = read_acc(prim["attributes"]["TEXCOORD_0"])
    indices = read_acc(prim["indices"])

    skin = j["skins"][0]
    nodes = j["nodes"]
    parent_map = {}
    for ni, n in enumerate(nodes):
        for ch in n.get("children", []):
            parent_map[ch] = ni

    def world_pos(ni):
        if ni in parent_map:
            px, py, pz = world_pos(parent_map[ni])
        else:
            px, py, pz = 0.0, 0.0, 0.0
        t = nodes[ni].get("translation", (0.0, 0.0, 0.0))
        return (px + t[0], py + t[1], pz + t[2])

    joints = {}
    for node_idx in skin["joints"]:
        nm = nodes[node_idx]["name"]
        joints[nm] = world_pos(node_idx)

    return pos, nrm, uv, indices, joints


def dilate_rgb(img: Image.Image, mask_img: Image.Image, passes: int = 6) -> Image.Image:
    w, h = img.size
    px = img.load()
    mk = mask_img.load()
    for _ in range(passes):
        updates = []
        for y in range(h):
            for x in range(w):
                if mk[x, y] > 0:
                    continue
                sr = sg = sb = cnt = 0
                for oy in (-1, 0, 1):
                    ny = y + oy
                    if 0 <= ny < h:
                        for ox in (-1, 0, 1):
                            nx = x + ox
                            if 0 <= nx < w and mk[nx, ny] > 0:
                                r, g, b = px[nx, ny]
                                sr += r
                                sg += g
                                sb += b
                                cnt += 1
                if cnt > 0:
                    updates.append((x, y, (sr // cnt, sg // cnt, sb // cnt)))
        if not updates:
            break
        for x, y, col in updates:
            px[x, y] = col
            mk[x, y] = 255
    return img


def bake_hand(side: str) -> None:
    glb_path = os.path.join(REPO, f"models/hands/{side}.glb")
    out_path = os.path.join(REPO, f"models/hands/gauntlet_{side}_mask.png")
    pos, nrm, uv, indices, joints = load_glb(glb_path)

    knuckle_pts = [
        joints[nm] for nm in joints
        if nm.endswith("phalanx-proximal") or nm.endswith("phalanx-intermediate") or nm.endswith("phalanx-distal")
    ]
    mcp_pts = [
        joints[nm] for nm in joints
        if nm.endswith("phalanx-proximal") and not nm.startswith("thumb")
    ]

    cuff_verts = [p for p in pos if 0.050 <= p[1] <= 0.072]
    cx = sum(p[0] for p in cuff_verts) / max(1, len(cuff_verts))
    cz = sum(p[2] for p in cuff_verts) / max(1, len(cuff_verts))

    img = Image.new("RGB", (TEX_SIZE, TEX_SIZE), (0, 0, 32))
    occ = Image.new("L", (TEX_SIZE, TEX_SIZE), 0)
    px = img.load()
    om = occ.load()

    def eval_surface(p, n, u, v_gltf):
        x, y, z = p
        # Region 1: Armored Forearm Bracer (glTF v in [0.73, 0.99])
        if v_gltf >= 0.73:
            ang = math.atan2(z - cz, x - cx)
            tn = clamp01((y - 0.070) / 0.125)
            # 3 crisp spaced geometric molten channels running cleanly from cuff to elbow
            ch = abs(math.sin((ang + 0.35) * 1.5))
            # Sharp V-chevron bend halfway down forearm bracer
            chevron_off = 0.16 * max(0.0, 0.55 - abs(tn - 0.52))
            ch_d = abs(ch - chevron_off)
            fissure_main = 1.0 - smoothstep(0.018, 0.058, ch_d)
            end_fade = smoothstep(0.06, 0.15, tn) * (1.0 - smoothstep(0.84, 0.95, tn))
            fissure = fissure_main * end_fade

            # Crisp dark obsidian armor plate outlines flanking the molten channels + cross segments
            flank_seam = (1.0 - smoothstep(0.045, 0.095, ch_d)) * (1.0 - fissure_main * 0.85)
            cross_seam = max(
                1.0 - smoothstep(0.012, 0.032, abs(tn - 0.32)),
                1.0 - smoothstep(0.012, 0.032, abs(tn - 0.68)),
                1.0 - smoothstep(0.0, 0.07, tn),
            )
            plate_seam = clamp01(max(flank_seam * 0.70, cross_seam * 0.82))
            return (int(fissure * 255), 0, int(plate_seam * 255))

        # Region 2: 3D Beveled Gold Wrist Cuff Collar (glTF v in [0.57, 0.73])
        if 0.57 <= v_gltf < 0.73:
            cv = clamp01((v_gltf - 0.58) / 0.14)
            edge_keep = smoothstep(0.05, 0.14, cv) * (1.0 - smoothstep(0.86, 0.95, cv))
            grain = 0.92 + 0.08 * math.sin(u * math.tau * 22.0 + cv * 14.0)
            g_val = clamp01(edge_keep * grain)
            bevel_dark = clamp01(
                (1.0 - edge_keep) * 0.95
                + (1.0 - smoothstep(0.015, 0.040, abs(cv - 0.20))) * 0.35
                + (1.0 - smoothstep(0.015, 0.040, abs(cv - 0.80))) * 0.35
            )
            return (0, int(g_val * 255), int(bevel_dark * 255))

        # Region 3: Obsidian Armored Hand & Fingers (glTF v in [0.00, 0.57])
        # Razor-thin transverse lava crack strictly along each anatomical finger joint plane!
        best_joint_crack = 0.0
        best_joint_seam = 0.0
        for kp in knuckle_pts:
            dy = abs(y - kp[1])
            if dy < 0.0065:
                dxz = math.hypot(x - kp[0], z - kp[2])
                if dxz < 0.018:
                    c = 1.0 - smoothstep(0.0012, 0.0036, dy)
                    s = 1.0 - smoothstep(0.0030, 0.0058, dy)
                    if c > best_joint_crack:
                        best_joint_crack = c
                    if s > best_joint_seam:
                        best_joint_seam = s

        # Focused fiery fissure burst strictly at MCP knuckle valleys (base of 4 fingers)
        mcp_glow = 0.0
        for mp in mcp_pts:
            d = math.sqrt((x - mp[0]) ** 2 + (y - mp[1]) ** 2 + (z - mp[2]) ** 2)
            if d < 0.014:
                g = (1.0 - smoothstep(0.004, 0.013, d)) * 0.92
                if g > mcp_glow:
                    mcp_glow = g

        # Thin razor-sharp longitudinal dorsal/palm obsidian plate veins converging to cuff
        hy = clamp01((0.044 - y) / 0.14)
        palm_band = smoothstep(0.02, 0.16, hy) * (1.0 - smoothstep(0.50, 0.62, hy))
        ang_w = math.sin((z - cz) * 165.0 + math.sin(y * 65.0) * 0.45)
        vein = (1.0 - smoothstep(0.02, 0.12, abs(ang_w))) * palm_band
        vein_seam = (1.0 - smoothstep(0.10, 0.24, abs(ang_w))) * palm_band

        wrist_fade = smoothstep(0.044, 0.032, y)
        fissure = max(best_joint_crack * 0.85, mcp_glow, vein * 0.78) * wrist_fade
        if y > 0.042:
            fissure = 0.0

        cuff_ao = 1.0 - smoothstep(0.028, 0.046, y)
        plate_seam = clamp01(max(best_joint_seam * 0.62, vein_seam * 0.58, cuff_ao * 0.85))
        return (int(clamp01(fissure) * 255), 0, int(plate_seam * 255))

    for ti in range(0, len(indices), 3):
        i0, i1, i2 = indices[ti], indices[ti + 1], indices[ti + 2]
        u0, v0 = uv[i0]
        u1, v1 = uv[i1]
        u2, v2 = uv[i2]
        x0, y0 = u0 * (TEX_SIZE - 1), v0 * (TEX_SIZE - 1)
        x1, y1 = u1 * (TEX_SIZE - 1), v1 * (TEX_SIZE - 1)
        x2, y2 = u2 * (TEX_SIZE - 1), v2 * (TEX_SIZE - 1)

        min_x = max(0, int(math.floor(min(x0, x1, x2))))
        max_x = min(TEX_SIZE - 1, int(math.ceil(max(x0, x1, x2))))
        min_y = max(0, int(math.floor(min(y0, y1, y2))))
        max_y = min(TEX_SIZE - 1, int(math.ceil(max(y0, y1, y2))))

        denom = (y1 - y2) * (x0 - x2) + (x2 - x1) * (y0 - y2)
        if abs(denom) < 1e-6:
            continue
        inv_d = 1.0 / denom
        p0, p1, p2 = pos[i0], pos[i1], pos[i2]
        n0, n1, n2 = nrm[i0], nrm[i1], nrm[i2]

        for py in range(min_y, max_y + 1):
            for px_i in range(min_x, max_x + 1):
                w0 = ((y1 - y2) * (px_i - x2) + (x2 - x1) * (py - y2)) * inv_d
                w1 = ((y2 - y0) * (px_i - x2) + (x0 - x2) * (py - y2)) * inv_d
                w2 = 1.0 - w0 - w1
                if w0 >= -0.02 and w1 >= -0.02 and w2 >= -0.02:
                    ip = (
                        w0 * p0[0] + w1 * p1[0] + w2 * p2[0],
                        w0 * p0[1] + w1 * p1[1] + w2 * p2[1],
                        w0 * p0[2] + w1 * p1[2] + w2 * p2[2],
                    )
                    inrm = (
                        w0 * n0[0] + w1 * n1[0] + w2 * n2[0],
                        w0 * n0[1] + w1 * n1[1] + w2 * n2[1],
                        w0 * n0[2] + w1 * n1[2] + w2 * n2[2],
                    )
                    iu = w0 * u0 + w1 * u1 + w2 * u2
                    iv = w0 * v0 + w1 * v1 + w2 * v2
                    px[px_i, py] = eval_surface(ip, inrm, iu, iv)
                    om[px_i, py] = 255

    img = dilate_rgb(img, occ, passes=6)
    img.save(out_path, "PNG", optimize=True)
    print(f"BAKED {out_path} ({TEX_SIZE}x{TEX_SIZE} RGB)")


if __name__ == "__main__":
    bake_hand("left")
    bake_hand("right")

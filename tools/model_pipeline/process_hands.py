#!/usr/bin/env python3
"""
Blender 4.0 headless pipeline for Hero FPS Gauntlet Hands (left.glb, right.glb).
Preserves the exact 25 WebXR bones, rest poses, and finger skin weights while:
  - Remapping original hand UVs cleanly to v in [0.02, 0.56]
  - Lightly optimizing palm/back-of-hand density to keep total tris <= 2400
  - Adding a sculpted beveled 3D gold wrist cuff collar (UV v in [0.58, 0.72], wrist weight 1.0)
  - Extruding a tapered faceted armored obsidian forearm bracer to glTF y=0.195 (UV v in [0.74, 0.98], wrist weight 1.0)
"""
import math
import os
import bpy
import bmesh
from mathutils import Vector

SRC_DIR = "/tmp/km_model_sources/hands"
OUT_DIR = "/home/antigravity/kadim-muhurler-godot/models/hands"


def find_ring_profile(verts_coords, z_min, z_max, cx, cy, n_seg=18):
    """Sample radial distance around (cx, cy) for each angular bucket from existing hand verts."""
    radii = [0.0] * n_seg
    counts = [0] * n_seg
    for co in verts_coords:
        if z_min <= co.z <= z_max:
            dx = co.x - cx
            dy = co.y - cy
            ang = math.atan2(dy, dx)
            b = int(((ang + math.pi) / (2.0 * math.pi)) * n_seg) % n_seg
            r = math.hypot(dx, dy)
            radii[b] += r
            counts[b] += 1
    avg = sum(radii) / max(1, sum(counts))
    for i in range(n_seg):
        if counts[i] > 0:
            radii[i] /= counts[i]
        else:
            radii[i] = avg
    # Smooth slightly across neighbors for clean cuff silhouette
    smoothed = []
    for i in range(n_seg):
        smoothed.append(
            0.25 * radii[(i - 1) % n_seg]
            + 0.50 * radii[i]
            + 0.25 * radii[(i + 1) % n_seg]
        )
    return smoothed


def add_tube_section(bm, uv_layer, deform_layer, wrist_vg_idx, rings_xyz, v_coords, cap_end=False):
    """
    Create a quad strip tube with split UV seam (n_seg + 1 columns, non-overlapping UVs)
    and weight every vertex 1.0 to wrist_vg_idx.
    rings_xyz: list of rings, each ring is a list of n_seg Vector positions.
    """
    n_rings = len(rings_xyz)
    n_seg = len(rings_xyz[0])
    bm_rings = []
    for ri in range(n_rings):
        row = []
        for si in range(n_seg):
            v = bm.verts.new(rings_xyz[ri][si])
            v[deform_layer][wrist_vg_idx] = 1.0
            row.append(v)
        bm_rings.append(row)

    for ri in range(n_rings - 1):
        v0_uv = v_coords[ri]
        v1_uv = v_coords[ri + 1]
        for si in range(n_seg):
            si_next = (si + 1) % n_seg
            u0 = 0.02 + 0.96 * (si / float(n_seg))
            u1 = 0.02 + 0.96 * ((si + 1) / float(n_seg))
            verts = [
                bm_rings[ri][si],
                bm_rings[ri][si_next],
                bm_rings[ri + 1][si_next],
                bm_rings[ri + 1][si],
            ]
            try:
                f = bm.faces.new(verts)
                f.smooth = True
                uvs = [(u0, v0_uv), (u1, v0_uv), (u1, v1_uv), (u0, v1_uv)]
                for loop, uv in zip(f.loops, uvs):
                    loop[uv_layer].uv = uv
            except ValueError:
                pass

    if cap_end:
        top_ring = bm_rings[-1]
        center = sum((v.co for v in top_ring), Vector()) / float(len(top_ring))
        vc = bm.verts.new(center)
        vc[deform_layer][wrist_vg_idx] = 1.0
        v_top = v_coords[-1]
        for si in range(n_seg):
            si_next = (si + 1) % n_seg
            u0 = 0.02 + 0.96 * (si / float(n_seg))
            u1 = 0.02 + 0.96 * ((si + 1) / float(n_seg))
            try:
                f = bm.faces.new([top_ring[si], top_ring[si_next], vc])
                f.smooth = False
                for loop, uv in zip(f.loops, [(u0, v_top), (u1, v_top), (0.5, min(0.995, v_top + 0.01))]):
                    loop[uv_layer].uv = uv
            except ValueError:
                pass


def process_hand(side: str) -> None:
    src_path = os.path.join(SRC_DIR, f"{side}.glb")
    out_path = os.path.join(OUT_DIR, f"{side}.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src_path)

    # Remove bone shape Icosphere gizmo created by glTF importer
    for obj in list(bpy.data.objects):
        if obj.type == "MESH" and obj.name.startswith("Icosphere"):
            bpy.data.objects.remove(obj, do_unlink=True)

    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    hand = next(o for o in bpy.data.objects if o.type == "MESH")
    assert len(arm.data.bones) == 25, f"{side}: expected 25 bones, got {len(arm.data.bones)}"

    # Ensure single active mesh object and clean UV/bounds inspection
    bpy.ops.object.select_all(action="DESELECT")
    hand.select_set(True)
    bpy.context.view_layer.objects.active = hand

    # Measure original wrist cross-section before decimation
    orig_coords = [v.co.copy() for v in hand.data.vertices]
    wrist_pts = [p for p in orig_coords if 0.048 <= p.z <= 0.0785]
    cx = sum(p.x for p in wrist_pts) / len(wrist_pts)
    cy = sum(p.y for p in wrist_pts) / len(wrist_pts)
    # Match slight forearm slant from wrist bone toward metacarpals
    wrist_bone = arm.data.bones["wrist"].head_local
    print(f"[{side}] wrist_center=({cx:.4f}, {cy:.4f}) wrist_bone={tuple(round(x,4) for x in wrist_bone)} orig_polys={len(hand.data.polygons)}")

    # Sample wrist rim profile (18 segments for sleek faceted armor look)
    N_SEG = 18
    r_cuff_base = find_ring_profile(orig_coords, 0.050, 0.078, cx, cy, N_SEG)
    r_forearm_start = find_ring_profile(orig_coords, 0.068, 0.079, cx, cy, N_SEG)
    # Slightly ovalize radii gently so forearm bracer matches ss.png / concept proportions
    base_avg = sum(r_cuff_base) / N_SEG
    rx_scale = [max(base_avg * 0.85, r) for r in r_cuff_base]
    rf_scale = [max(base_avg * 0.82, r) for r in r_forearm_start]

    # Mildly decimate original hand mesh so added 3D cuff + forearm stays <= 2400 tris total
    dec = hand.modifiers.new("HandDec", "DECIMATE")
    dec.decimate_type = "COLLAPSE"
    dec.ratio = 0.74
    dec.delimit = {"UV"}
    bpy.ops.object.modifier_apply(modifier=dec.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")

    # Find wrist vertex group index
    wrist_vg = hand.vertex_groups.get("wrist")
    assert wrist_vg is not None, f"{side}: missing wrist vertex group"
    wrist_vg_idx = wrist_vg.index

    # Switch to BMesh: remap hand UVs to v in [0.02, 0.56] (flip glTF Y=top cleanly in bake step)
    me = hand.data
    bm = bmesh.new()
    bm.from_mesh(me)
    uv_layer = bm.loops.layers.uv.verify()
    deform_layer = bm.verts.layers.deform.verify()

    # Clamp and remap existing hand UVs into lower band v in [0.02, 0.56]
    # Note: Blender UV v=0 is bottom, exported glTF v_gltf = 1.0 - v_blender!
    # So we store Blender UV v in [0.44, 0.98] -> glTF v in [0.02, 0.56]!
    # Cuff: Blender v in [0.28, 0.42] -> glTF v in [0.58, 0.72]!
    # Forearm bracer: Blender v in [0.02, 0.26] -> glTF v in [0.74, 0.98]!
    us = [l[uv_layer].uv.x for f in bm.faces for l in f.loops]
    vs = [l[uv_layer].uv.y for f in bm.faces for l in f.loops]
    umin, umax = min(us), max(us)
    vmin, vmax = min(vs), max(vs)
    du = max(1e-5, umax - umin)
    dv = max(1e-5, vmax - vmin)
    for f in bm.faces:
        for l in f.loops:
            nu = (l[uv_layer].uv.x - umin) / du
            nv = (l[uv_layer].uv.y - vmin) / dv
            l[uv_layer].uv.x = 0.02 + nu * 0.96
            l[uv_layer].uv.y = 0.44 + nv * 0.54

    # Build chunky beveled 3D GOLD WRIST CUFF COLLAR around z = 0.044..0.072 (Blender Z-up = glTF Y-up)
    # Profile: inner tuck -> sharp outer bevel -> wide chunky brushed gold band -> outer bevel -> inner tuck
    cuff_specs = [
        (0.043, -0.0010, 0.420),
        (0.045,  0.0046, 0.402),
        (0.049,  0.0066, 0.378),
        (0.067,  0.0066, 0.322),
        (0.071,  0.0046, 0.298),
        (0.073, -0.0008, 0.280),
    ]
    cuff_rings = []
    cuff_vs = []
    for z_val, r_off, v_bl in cuff_specs:
        ring = []
        for si in range(N_SEG):
            ang = -math.pi + (2.0 * math.pi * si) / N_SEG
            rad = rx_scale[si] + r_off
            ring.append(Vector((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, z_val)))
        cuff_rings.append(ring)
        cuff_vs.append(v_bl)
    add_tube_section(bm, uv_layer, deform_layer, wrist_vg_idx, cuff_rings, cuff_vs, cap_end=False)

    # Build armored faceted OBSIDIAN FOREARM BRACER extending from z = 0.068 to z = 0.195
    # Slight elbow taper-flare with subtle angular octagonal armor ridge modulation
    forearm_specs = [
        (0.068, 0.0005, 1.00, 0.260),
        (0.088, 0.0038, 1.07, 0.220),
        (0.118, 0.0052, 1.15, 0.165),
        (0.152, 0.0064, 1.24, 0.105),
        (0.184, 0.0058, 1.30, 0.048),
        (0.195, 0.0020, 1.24, 0.024),
    ]
    fa_rings = []
    fa_vs = []
    for z_val, r_off, sc, v_bl in forearm_specs:
        ring = []
        for si in range(N_SEG):
            ang = -math.pi + (2.0 * math.pi * si) / N_SEG
            # Subtle 6-facet armor bevel silhouette on the bracer (looks crisp with ink outline!)
            facet = 1.0 + 0.055 * math.cos(ang * 6.0)
            rad = (rf_scale[si] * sc + r_off) * facet
            ring.append(Vector((cx + math.cos(ang) * rad, cy + math.sin(ang) * rad, z_val)))
        fa_rings.append(ring)
        fa_vs.append(v_bl)
    add_tube_section(bm, uv_layer, deform_layer, wrist_vg_idx, fa_rings, fa_vs, cap_end=True)

    # Triangulate added quads cleanly so triangle counts match glTF exactly
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 3])
    bm.normal_update()
    bm.to_mesh(me)
    bm.free()

    # Keep sharp cuff bevels looking crisp via weighted smooth normals
    me.update()
    for poly in me.polygons:
        poly.use_smooth = True

    # Verify Armature modifier points to Armature
    has_arm = any(m.type == "ARMATURE" for m in hand.modifiers)
    if not has_arm:
        am = hand.modifiers.new("Armature", "ARMATURE")
        am.object = arm

    # Ensure glTF export material is clean
    if len(hand.data.materials) == 0:
        mat = bpy.data.materials.new(name="GauntletMat")
        mat.use_nodes = True
        hand.data.materials.append(mat)

    # Select only Armature and hand mesh for export
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    hand.select_set(True)
    bpy.context.view_layer.objects.active = arm

    os.makedirs(OUT_DIR, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_apply=False,
        export_texcoords=True,
        export_normals=True,
        export_skins=True,
        export_materials="EXPORT",
        export_image_format="NONE",
    )
    print(f"[{side}] EXPORTED {out_path}: verts={len(me.vertices)} tris={len(me.polygons)}")


if __name__ == "__main__":
    process_hand("left")
    process_hand("right")

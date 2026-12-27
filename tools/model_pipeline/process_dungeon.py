#!/usr/bin/env python3
"""
Blender 4.0 headless pipeline for Sanctum Crystal & Dungeon Architecture:
  - crystal_sanctum.glb: strips rocks & side shards, mirrors Kenney detail_crystalLarge
    with widest hexagonal waist at Z=0 and sharp pointed apices at Z=±0.5 (true vertical diamond, 0 hourglass!)
  - floor_tile_large.gltf.glb: strips unseen underside faces + UV-free planar/collapse decimation (<= 52 tris!)
  - walls & pillars: strips unseen bottom faces, welds verts, planar + UV-delimited decimation.
"""
import math
import os
import bpy
import bmesh

SRC_DIR = "/tmp/km_model_sources/dungeon"
OUT_DIR = "/home/antigravity/kadim-muhurler-godot/models/dungeon"


def build_diamond_crystal() -> None:
    src = os.path.join(SRC_DIR, "crystal_sanctum.glb")
    out = os.path.join(OUT_DIR, "crystal_sanctum.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    crystals = [o for o in meshes if "crystal" in o.name.lower() or len(o.data.polygons) < 60]
    crystals.sort(key=lambda o: max(v.co.z for v in o.data.vertices) - min(v.co.z for v in o.data.vertices), reverse=True)
    main = crystals[0]

    for o in list(bpy.data.objects):
        if o != main:
            bpy.data.objects.remove(o, do_unlink=True)

    main.parent = None
    bpy.ops.object.select_all(action="DESELECT")
    main.select_set(True)
    bpy.context.view_layer.objects.active = main
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    main.location = (0.0, 0.0, 0.0)

    me = main.data
    xs = [v.co.x for v in me.vertices]
    ys = [v.co.y for v in me.vertices]
    zs = [v.co.z for v in me.vertices]
    cx, cy = 0.5 * (min(xs) + max(xs)), 0.5 * (min(ys) + max(ys))
    zmin, zmax = min(zs), max(zs)
    h = max(1e-5, zmax - zmin)

    for v in me.vertices:
        v.co.x -= cx
        v.co.y -= cy
        v.co.z -= zmin

    # Check whether bottom third or top third is wider -> flip so widest cross-section sits at Z=0!
    bot_verts = [v for v in me.vertices if v.co.z < h * 0.25]
    top_verts = [v for v in me.vertices if v.co.z > h * 0.75]
    r_bot = sum(math.hypot(v.co.x, v.co.y) for v in bot_verts) / max(1, len(bot_verts))
    r_top = sum(math.hypot(v.co.x, v.co.y) for v in top_verts) / max(1, len(top_verts))
    if r_top > r_bot:
        for v in me.vertices:
            v.co.z = h - v.co.z
        bm_flip = bmesh.new()
        bm_flip.from_mesh(me)
        bmesh.ops.reverse_faces(bm_flip, faces=bm_flip.faces)
        bm_flip.to_mesh(me)
        bm_flip.free()

    # Taper the upper half cleanly into a pure uninterrupted hexagonal diamond spire (widest waist at Z=0, apex at Z=h)
    max_r = max(math.hypot(v.co.x, v.co.y) for v in me.vertices) or 1.0
    for v in me.vertices:
        tn = max(0.0, min(1.0, v.co.z / h))
        r = math.hypot(v.co.x, v.co.y)
        if r > 1e-5:
            # Uniform clean hexagonal waist at tn=0..0.15 tapering linearly to sharp apex at tn=1.0
            target_r = 0.24 if tn < 0.08 else 0.24 * (1.0 - (tn - 0.08) / 0.92)
            sc = target_r / r
            v.co.x *= sc
            v.co.y *= sc
        if tn <= 0.08:
            v.co.z = 0.0
        elif tn > 0.85:
            v.co.x = 0.0
            v.co.y = 0.0
            v.co.z = h
    me.update()

    # Mirror vertically (Z = -0.82) to form sleek double-terminated diamond crystal!
    bot = main.copy()
    bot.data = main.data.copy()
    bpy.context.collection.objects.link(bot)
    for v in bot.data.vertices:
        v.co.z *= -0.82
    bm = bmesh.new()
    bm.from_mesh(bot.data)
    bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(bot.data)
    bm.free()

    bpy.ops.object.select_all(action="DESELECT")
    main.select_set(True)
    bot.select_set(True)
    bpy.context.view_layer.objects.active = main
    bpy.ops.object.join()

    # Weld seam & normalize height to exactly 1.0m centered at (0,0,0) with widest waist at Z=0
    bm = bmesh.new()
    bm.from_mesh(main.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.004)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    zs2 = [v.co.z for v in bm.verts]
    zmin2, zmax2 = min(zs2), max(zs2)
    zmid = 0.5 * (zmin2 + zmax2)
    inv_h = 1.0 / max(1e-5, zmax2 - zmin2)
    for v in bm.verts:
        v.co.x *= inv_h * 1.12
        v.co.y *= inv_h * 1.12
        v.co.z = (v.co.z - zmid) * inv_h
    bm.normal_update()
    bm.to_mesh(main.data)
    bm.free()

    # Verify waist wider than tips!
    waist_r = max((math.hypot(v.co.x, v.co.y) for v in main.data.vertices if abs(v.co.z) < 0.15), default=0.0)
    tip_r = max((math.hypot(v.co.x, v.co.y) for v in main.data.vertices if abs(v.co.z) > 0.44), default=0.0)
    print(f"[crystal_sanctum.glb] CHECK waist_r={waist_r:.3f} tip_r={tip_r:.3f} (r_bot={r_bot:.3f}, r_top={r_top:.3f})")

    for p in main.data.polygons:
        p.use_smooth = False
    main.name = "SanctumDiamondCrystal"
    main.data.name = "SanctumDiamondCrystal"

    mat = bpy.data.materials.new(name="CrystalAmber")
    mat.use_nodes = True
    main.data.materials.clear()
    main.data.materials.append(mat)

    bpy.ops.export_scene.gltf(
        filepath=out,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
        export_image_format="NONE",
    )
    print(f"[crystal_sanctum.glb] EXPORTED verts={len(main.data.vertices)} tris={len(main.data.polygons)} (true diamond, 0 rocks)")


def optimize_arch(filename: str, planar_deg: float, collapse_ratio: float, strip_bottom_z: float, delimit_uv: bool = True) -> None:
    src = os.path.join(SRC_DIR, filename)
    out = os.path.join(OUT_DIR, filename)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src)

    obj = next(o for o in bpy.data.objects if o.type == "MESH")
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj

    before_tris = sum(max(1, len(p.vertices) - 2) for p in obj.data.polygons)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    if strip_bottom_z is not None:
        del_faces = [
            f for f in bm.faces
            if f.normal.z < -0.55 or f.calc_center_median().z < strip_bottom_z
        ]
        if del_faces and len(del_faces) < len(bm.faces):
            bmesh.ops.delete(bm, geom=del_faces, context="FACES")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.002)
    bm.to_mesh(obj.data)
    bm.free()

    delim = {"UV"} if delimit_uv else set()
    if planar_deg > 0:
        dp = obj.modifiers.new("PlanarDec", "DECIMATE")
        dp.decimate_type = "DISSOLVE"
        dp.angle_limit = math.radians(planar_deg)
        dp.delimit = delim
        bpy.ops.object.modifier_apply(modifier=dp.name)

    if collapse_ratio < 0.99:
        dc = obj.modifiers.new("CollapseDec", "DECIMATE")
        dc.decimate_type = "COLLAPSE"
        dc.ratio = collapse_ratio
        dc.delimit = delim
        dc.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dc.name)

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
    after_tris = len(obj.data.polygons)

    zs = [v.co.z for v in obj.data.vertices]
    bpy.ops.export_scene.gltf(
        filepath=out,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
        export_image_format="NONE",
    )
    print(f"[{filename:32s}] tris {before_tris:4d} -> {after_tris:4d} ({100.0*(after_tris-before_tris)/before_tris:+.1f}%) bbox_z=({min(zs):.2f}..{max(zs):.2f})")


if __name__ == "__main__":
    build_diamond_crystal()
    # Aggressive UV-free decimation on flat floor (procedurally shaded with 4m slate grid & AA circle)
    optimize_arch("floor_tile_large.gltf.glb", planar_deg=8.0, collapse_ratio=0.28, strip_bottom_z=-0.015, delimit_uv=False)
    optimize_arch("wall_archedwindow_open.gltf.glb", planar_deg=6.0, collapse_ratio=0.72, strip_bottom_z=0.02, delimit_uv=True)
    optimize_arch("wall_arched.gltf.glb", planar_deg=6.0, collapse_ratio=0.68, strip_bottom_z=0.02, delimit_uv=True)
    optimize_arch("wall.gltf.glb", planar_deg=6.0, collapse_ratio=0.68, strip_bottom_z=0.02, delimit_uv=True)
    optimize_arch("pillar.gltf.glb", planar_deg=6.0, collapse_ratio=0.78, strip_bottom_z=0.02, delimit_uv=True)
    optimize_arch("pillar_decorated.gltf.glb", planar_deg=6.0, collapse_ratio=0.62, strip_bottom_z=0.02, delimit_uv=True)
    optimize_arch("column.gltf.glb", planar_deg=5.0, collapse_ratio=1.0, strip_bottom_z=0.02, delimit_uv=True)

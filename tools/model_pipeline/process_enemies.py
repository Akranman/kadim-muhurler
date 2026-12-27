#!/usr/bin/env python3
"""
Blender 4.0 headless pipeline for KayKit Skeleton Enemies:
  - Filters NLA tracks & actions down to ONLY the used ~10 clips (95 -> ~10, cutting ~3.8 MB/GLB!)
  - Imports & skins official KayKit CC0 weapons directly onto handslot.r / handslot.l bones
  - Skins bone-parented helmets, hoods, capes, hats into the Armature cleanly
  - Merges ALL meshes into ONE single skinned mesh per enemy with 2 material slots:
      slot 0 = ObsidianArmor
      slot 1 = GlowingEyes
  - Cleanly decimates armor/body/weapon geometry (leaving GlowingEyes crisp!) to target tris:
      Minion ~2050, Rogue ~2250, Warrior ~2450, Mage ~2100
"""
import os
import bpy
from mathutils import Euler, Matrix

SRC_DIR = "/tmp/km_model_sources/enemies"
WPN_DIR = "/tmp/km_model_sources/weapons"
OUT_DIR = "/home/antigravity/kadim-muhurler-godot/models/enemies"

KEEP_CLIPS = {
    "Spawn_Ground_Skeletons",
    "Spawn_Ground",
    "Idle",
    "Idle_Combat",
    "Running_A",
    "Running_B",
    "Walking_A",
    "Walking_D_Skeletons",
    "Unarmed_Melee_Attack_Punch_A",
    "1H_Melee_Attack_Chop",
    "1H_Melee_Attack_Slice_Horizontal",
    "Dualwield_Melee_Attack_Slice",
    "2H_Melee_Attack_Chop",
    "Spellcast_Shoot",
    "Spellcasting",
    "Death_C_Skeletons",
    "Death_A",
}

COMMON_CLIPS = {"Spawn_Ground_Skeletons", "Idle_Combat", "Death_C_Skeletons"}

CONFIGS = {
    "Skeleton_Minion": {
        "target_body_tris": 1950,
        "clips": COMMON_CLIPS | {"Running_A", "Walking_D_Skeletons", "Unarmed_Melee_Attack_Punch_A"},
        "weapons": [],
    },
    "Skeleton_Rogue": {
        "target_body_tris": 2150,
        "clips": COMMON_CLIPS | {"Running_B", "Running_A", "1H_Melee_Attack_Slice_Horizontal"},
        "weapons": [
            ("Skeleton_Blade.gltf", "handslot.r", (0.0, 0.0, 0.0), (0.0, 0.0, 0.0), 0.92),
            ("Skeleton_Blade.gltf", "handslot.l", (0.0, 0.0, 0.0), (0.0, 0.0, 0.0), 0.92),
        ],
    },
    "Skeleton_Warrior": {
        "target_body_tris": 2350,
        "clips": COMMON_CLIPS | {"Walking_A", "Running_A", "2H_Melee_Attack_Chop", "1H_Melee_Attack_Chop"},
        "weapons": [
            # handslot.r POSE colX points down (-Z), so Y=-90deg maps weapon +Z shaft straight UP!
            ("Skeleton_Axe.gltf", "handslot.r", (0.0, 0.0, 0.0), (0.0, -90.0, 0.0), 0.96),
            # handslot.l POSE colX points straight UP (+Z), so Y=+90deg aligns shield height vertically!
            ("Skeleton_Shield_Large_A.gltf", "handslot.l", (0.0, -0.05, 0.05), (0.0, 90.0, 0.0), 0.88),
        ],
    },
    "Skeleton_Mage": {
        "target_body_tris": 2000,
        "clips": COMMON_CLIPS | {"Walking_A", "Walking_D_Skeletons", "Spellcast_Shoot", "Spellcasting"},
        "weapons": [
            # handslot.r POSE colX points down (-Z), so Y=-90deg stands the Mage staff tall & upright!
            ("Skeleton_Staff.gltf", "handslot.r", (0.0, 0.0, 0.0), (0.0, -90.0, 0.0), 0.95),
        ],
    },
}


def bake_bone_parented_to_skin(obj, arm):
    """Bake bone-parented mesh transform into mesh data in armature space and skin 100% to that bone."""
    bone_name = obj.parent_bone
    if not bone_name:
        return
    mw_before = obj.matrix_world.copy()
    arm_inv = arm.matrix_world.inverted()
    rel = arm_inv @ mw_before
    obj.parent = arm
    obj.parent_type = "OBJECT"
    obj.parent_bone = ""
    obj.matrix_parent_inverse = Matrix.Identity(4)
    obj.matrix_basis = Matrix.Identity(4)
    obj.data.transform(rel)
    obj.data.update()
    # Assign 1.0 weight to original parent bone
    obj.vertex_groups.clear()
    vg = obj.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in obj.data.vertices], 1.0, "REPLACE")
    am = obj.modifiers.new("Armature", "ARMATURE")
    am.object = arm


def import_and_attach_weapon(gltf_file, bone_name, offset, rot_deg, scale_val, arm, obsidian_mat):
    path = os.path.join(WPN_DIR, gltf_file)
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    new_objs = [o for o in bpy.data.objects if o not in before]
    meshes = [o for o in new_objs if o.type == "MESH"]
    # Remove any non-mesh empties/gizmos created during import
    for o in new_objs:
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    assert len(meshes) >= 1, f"No mesh in weapon {gltf_file}"
    wpn = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.select_all(action="DESELECT")
        for m in meshes:
            m.select_set(True)
        bpy.context.view_layer.objects.active = wpn
        bpy.ops.object.join()

    # Transform weapon mesh into Armature local space matching handslot bone
    bone = arm.data.bones[bone_name]
    extra = Matrix.Translation(offset) @ Euler([r * 0.0174532925 for r in rot_deg]).to_matrix().to_4x4() @ Matrix.Scale(scale_val, 4)
    xform = bone.matrix_local @ extra
    # Clear any import transforms first
    wpn.parent = None
    wpn.data.transform(xform @ wpn.matrix_world)
    wpn.matrix_world = arm.matrix_world.copy()
    wpn.parent = arm
    wpn.parent_type = "OBJECT"
    wpn.matrix_parent_inverse = Matrix.Identity(4)
    wpn.matrix_basis = Matrix.Identity(4)
    wpn.data.update()

    # Skin 1.0 to socket bone
    wpn.vertex_groups.clear()
    vg = wpn.vertex_groups.new(name=bone_name)
    vg.add([v.index for v in wpn.data.vertices], 1.0, "REPLACE")
    am = wpn.modifiers.new("Armature", "ARMATURE")
    am.object = arm

    wpn.data.materials.clear()
    wpn.data.materials.append(obsidian_mat)
    return wpn


def process_enemy(cls_name: str, cfg: dict) -> None:
    src_path = os.path.join(SRC_DIR, f"{cls_name}.glb")
    out_path = os.path.join(OUT_DIR, f"{cls_name}.glb")
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=src_path)

    # Remove Icosphere bone gizmos
    for obj in list(bpy.data.objects):
        if obj.type == "MESH" and obj.name.startswith("Icosphere"):
            bpy.data.objects.remove(obj, do_unlink=True)

    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")

    # Filter NLA tracks strictly to KEEP_CLIPS
    kept_actions = set()
    kept_names = []
    if arm.animation_data:
        arm.animation_data.action = None
        for track in list(arm.animation_data.nla_tracks):
            if track.name in cfg["clips"]:
                kept_names.append(track.name)
                for strip in track.strips:
                    if strip.action:
                        kept_actions.add(strip.action)
            else:
                arm.animation_data.nla_tracks.remove(track)
    # Remove all unused actions
    for act in list(bpy.data.actions):
        if act not in kept_actions:
            bpy.data.actions.remove(act, do_unlink=True)

    # Standardize 2 clean materials
    obsidian_mat = bpy.data.materials.new(name="ObsidianArmor")
    obsidian_mat.use_nodes = True
    eye_mat = bpy.data.materials.new(name="GlowingEyes")
    eye_mat.use_nodes = True

    body_meshes = []
    eye_meshes = []
    for obj in list(bpy.data.objects):
        if obj.type != "MESH":
            continue
        if obj.parent_bone:
            bake_bone_parented_to_skin(obj, arm)
        if obj.name.endswith("_Eyes"):
            obj.data.materials.clear()
            obj.data.materials.append(eye_mat)
            eye_meshes.append(obj)
        else:
            obj.data.materials.clear()
            obj.data.materials.append(obsidian_mat)
            body_meshes.append(obj)

    # Attach real KayKit CC0 weapons skinned onto handslot bones & log Idle_Combat bbox span
    for gltf_file, bname, off, rot_deg, sc in cfg["weapons"]:
        wpn = import_and_attach_weapon(gltf_file, bname, off, rot_deg, sc, arm, obsidian_mat)
        # Verify vertical alignment under Idle_Combat pose frame 5
        idle_track = next((t for t in arm.animation_data.nla_tracks if t.name == "Idle_Combat"), None)
        if idle_track and idle_track.strips:
            arm.animation_data.action = idle_track.strips[0].action
            bpy.context.scene.frame_set(5)
            bpy.context.view_layer.update()
            pb = arm.pose.bones[bname]
            b_rest_inv = arm.data.bones[bname].matrix_local.inverted()
            delta_m = arm.matrix_world @ pb.matrix @ b_rest_inv
            pts = [delta_m @ v.co for v in wpn.data.vertices]
            dx = max(p.x for p in pts) - min(p.x for p in pts)
            dy = max(p.y for p in pts) - min(p.y for p in pts)
            dz = max(p.z for p in pts) - min(p.z for p in pts)
            print(f"[{cls_name}] WEAPON_POSE {gltf_file}@{bname}: dx={dx:.2f} dy={dy:.2f} dz={dz:.2f}")
            arm.animation_data.action = None
            bpy.context.scene.frame_set(1)
        body_meshes.append(wpn)

    # Triangulate & join all body+armor+headgear+weapon parts into ONE object BEFORE decimation
    bpy.ops.object.select_all(action="DESELECT")
    for o in body_meshes:
        o.select_set(True)
    body_obj = body_meshes[0]
    bpy.context.view_layer.objects.active = body_obj
    bpy.ops.object.join()

    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.quads_convert_to_tris()
    bpy.ops.object.mode_set(mode="OBJECT")
    orig_body_tris = len(body_obj.data.polygons)

    target = cfg["target_body_tris"]
    if orig_body_tris > target:
        ratio = max(0.28, target / float(orig_body_tris))
        dec = body_obj.modifiers.new("BodyDec", "DECIMATE")
        dec.decimate_type = "COLLAPSE"
        dec.ratio = ratio
        dec.delimit = {"UV"}
        dec.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=dec.name)
    post_body_tris = len(body_obj.data.polygons)

    # Now join crisp untouched GlowingEyes into the SINGLE unified skinned mesh (slot 0=ObsidianArmor, slot 1=GlowingEyes)
    bpy.ops.object.select_all(action="DESELECT")
    body_obj.select_set(True)
    for eo in eye_meshes:
        eo.select_set(True)
    bpy.context.view_layer.objects.active = body_obj
    bpy.ops.object.join()
    body_obj.name = f"{cls_name}_Mesh"
    body_obj.data.name = f"{cls_name}_Mesh"

    # Reorder/verify materials: 0=ObsidianArmor, 1=GlowingEyes
    mats = [m.name for m in body_obj.data.materials]
    assert mats == ["ObsidianArmor", "GlowingEyes"], f"{cls_name}: unexpected mats {mats}"

    # Export strictly Armature + single unified mesh
    bpy.ops.object.select_all(action="DESELECT")
    arm.select_set(True)
    body_obj.select_set(True)
    bpy.context.view_layer.objects.active = arm

    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        use_selection=True,
        export_yup=True,
        export_skins=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_nla_strips=True,
        export_optimize_animation_size=True,
    )
    sz_kb = os.path.getsize(out_path) / 1024.0
    print(f"[{cls_name}] EXPORTED {sz_kb:.1f}KB | body_tris {orig_body_tris}->{post_body_tris} total_tris={len(body_obj.data.polygons)} | clips({len(kept_names)})={sorted(kept_names)}")


if __name__ == "__main__":
    for cls, cfg in CONFIGS.items():
        process_enemy(cls, cfg)

#!/usr/bin/env python3
"""
tools/gen_character.py
Executar via Blender Headless:
  blender -b -P tools/gen_character.py -- --preset all --out assets/models/characters
"""
import argparse
import math
import os
import sys
import bpy
import bmesh
from mathutils import Euler, Vector


PRESETS = {
    "clara_youtuber":    {"color": (0.75, 0.20, 0.25, 1.0), "scale": 0.96, "coat": False, "backpack": True},
    "sebastiao_cacador": {"color": (0.24, 0.30, 0.18, 1.0), "scale": 1.05, "coat": True,  "backpack": True},
    "arnaldo_folclore":  {"color": (0.38, 0.32, 0.24, 1.0), "scale": 0.98, "coat": True,  "backpack": False},
    "leo_espectro":      {"color": (0.18, 0.22, 0.34, 1.0), "scale": 1.00, "coat": False, "backpack": True},
    "bruno_punk":        {"color": (0.15, 0.15, 0.17, 1.0), "scale": 1.01, "coat": False, "backpack": False},
    "helena_eng":        {"color": (0.78, 0.45, 0.12, 1.0), "scale": 0.97, "coat": False, "backpack": True},
    "joaquim_ferrovia":  {"color": (0.20, 0.28, 0.38, 1.0), "scale": 1.02, "coat": True,  "backpack": False},
    "camila_biologa":    {"color": (0.68, 0.72, 0.70, 1.0), "scale": 0.96, "coat": True,  "backpack": True},
    "mateus_arquivista": {"color": (0.28, 0.24, 0.22, 1.0), "scale": 0.99, "coat": True,  "backpack": False},
    "npc_vigia":         {"color": (0.12, 0.16, 0.28, 1.0), "scale": 1.03, "coat": False, "backpack": False},
    "ent_lobisomem":     {"color": (0.16, 0.13, 0.12, 1.0), "scale": 1.28, "coat": False, "backpack": False},
    "ent_chupacabra":    {"color": (0.22, 0.25, 0.18, 1.0), "scale": 0.85, "coat": False, "backpack": False},
    "ent_fantasma":      {"color": (0.55, 0.68, 0.72, 1.0), "scale": 1.04, "coat": True,  "backpack": False},
}


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--preset", type=str, default="all")
    parser.add_argument("--out", type=str, default="assets/models/characters")
    return parser.parse_args(argv)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_armature(scale: float) -> bpy.types.Object:
    arm_data = bpy.data.armatures.new("HumanoidRig")
    arm_obj = bpy.data.objects.new("Armature", arm_data)
    bpy.context.collection.objects.link(arm_obj)
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="EDIT")

    eb = arm_data.edit_bones
    bones_def = {
        "Hips":       (None, (0, 0, 0.90), (0, 0, 1.05)),
        "Spine":      ("Hips", (0, 0, 1.05), (0, 0, 1.45)),
        "Head":       ("Spine", (0, 0, 1.48), (0, 0, 1.74)),
        "UpperArm_L": ("Spine", (-0.22, 0, 1.40), (-0.24, 0, 1.12)),
        "LowerArm_L": ("UpperArm_L", (-0.24, 0, 1.12), (-0.24, 0, 0.85)),
        "UpperArm_R": ("Spine", (0.22, 0, 1.40), (0.24, 0, 1.12)),
        "LowerArm_R": ("UpperArm_R", (0.24, 0, 1.12), (0.24, 0, 0.85)),
        "Thigh_L":    ("Hips", (-0.11, 0, 0.90), (-0.11, 0, 0.48)),
        "Shin_L":     ("Thigh_L", (-0.11, 0, 0.48), (-0.11, 0, 0.05)),
        "Thigh_R":    ("Hips", (0.11, 0, 0.90), (0.11, 0, 0.48)),
        "Shin_R":     ("Thigh_R", (0.11, 0, 0.48), (0.11, 0, 0.05)),
    }

    created = {}
    for bname, (parent_name, head, tail) in bones_def.items():
        bone = eb.new(bname)
        bone.head = Vector(head) * scale
        bone.tail = Vector(tail) * scale
        if parent_name:
            bone.parent = created[parent_name]
        created[bname] = bone

    bpy.ops.object.mode_set(mode="OBJECT")
    return arm_obj


def add_segment(bm: bmesh.types.BMesh, center: tuple[float, float, float], size: tuple[float, float, float], scale: float, bone_name: str, group_map: dict[str, list[int]]) -> None:
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    bm.verts.ensure_lookup_table()
    indices = []
    for v in verts:
        v.co.x = (v.co.x * size[0] + center[0]) * scale
        v.co.y = (v.co.y * size[1] + center[1]) * scale
        v.co.z = (v.co.z * size[2] + center[2]) * scale
    # Subdivide softly for silhouette without blowing polycount
    bmesh.ops.bevel(bm, geom=list(set(e for v in verts for e in v.link_edges)), offset=0.015 * scale, segments=1, affect="EDGES")
    # Collect all verts near segment bounding box
    for v in bm.verts:
        # fallback handled by deterministic assignment below
        pass


def create_character_mesh(name: str, cfg: dict, arm_obj: bpy.types.Object) -> bpy.types.Object:
    s = cfg["scale"]
    mesh = bpy.data.meshes.new(f"{name}_Mesh")
    obj = bpy.data.objects.new(f"{name}_Body", mesh)
    bpy.context.collection.objects.link(obj)

    mat = bpy.data.materials.new(f"M_{name}")
    if not mat.use_nodes:
        mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = cfg["color"]
    bsdf.inputs["Roughness"].default_value = 0.75
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.3
    obj.data.materials.append(mat)

    parts = [
        ("Hips",       (0.0, 0.0, 0.94),   (0.30, 0.20, 0.18)),
        ("Spine",      (0.0, 0.0, 1.25),   (0.34, 0.22, 0.42)),
        ("Head",       (0.0, 0.0, 1.61),   (0.20, 0.22, 0.24)),
        ("UpperArm_L", (-0.23, 0.0, 1.26), (0.11, 0.11, 0.28)),
        ("LowerArm_L", (-0.24, 0.0, 0.98), (0.09, 0.09, 0.26)),
        ("UpperArm_R", (0.23, 0.0, 1.26),  (0.11, 0.11, 0.28)),
        ("LowerArm_R", (0.24, 0.0, 0.98),  (0.09, 0.09, 0.26)),
        ("Thigh_L",    (-0.11, 0.0, 0.69), (0.13, 0.14, 0.40)),
        ("Shin_L",     (-0.11, 0.0, 0.26), (0.11, 0.13, 0.42)),
        ("Thigh_R",    (0.11, 0.0, 0.69),  (0.13, 0.14, 0.40)),
        ("Shin_R",     (0.11, 0.0, 0.26),  (0.11, 0.13, 0.42)),
    ]
    if cfg.get("backpack"):
        parts.append(("Spine", (0.0, -0.17, 1.25), (0.26, 0.14, 0.34)))
    if cfg.get("coat"):
        parts.append(("Hips", (0.0, 0.0, 0.78), (0.36, 0.24, 0.32)))

    bm = bmesh.new()
    vert_to_bone: list[tuple[int, str]] = []
    for bone_name, center, size in parts:
        before = len(bm.verts)
        ret = bmesh.ops.create_cube(bm, size=1.0)
        for v in ret["verts"]:
            v.co.x = (v.co.x * size[0] + center[0]) * s
            v.co.y = (v.co.y * size[1] + center[1]) * s
            v.co.z = (v.co.z * size[2] + center[2]) * s
        bm.verts.ensure_lookup_table()
        for idx in range(before, len(bm.verts)):
            vert_to_bone.append((idx, bone_name))

    bm.to_mesh(mesh)
    bm.free()

    # Pesos determinísticos 100% sem falha de Bone Heat
    for bone in arm_obj.data.bones:
        obj.vertex_groups.new(name=bone.name)
    for v_idx, bname in vert_to_bone:
        obj.vertex_groups[bname].add([v_idx], 1.0, "REPLACE")

    obj.parent = arm_obj
    mod = obj.modifiers.new(name="Armature", type="ARMATURE")
    mod.object = arm_obj
    return obj


def bake_procedural_actions(arm_obj: bpy.types.Object) -> None:
    bpy.context.view_layer.objects.active = arm_obj
    bpy.ops.object.mode_set(mode="POSE")
    for pb in arm_obj.pose.bones:
        pb.rotation_mode = "XYZ"

    def set_pose_key(frame: int, bone_rot: dict[str, tuple[float, float, float]], hips_z: float = 0.0) -> None:
        for pb in arm_obj.pose.bones:
            pb.rotation_euler = Euler((0.0, 0.0, 0.0), "XYZ")
            if pb.name == "Hips":
                pb.location = (0.0, 0.0, hips_z)
                pb.keyframe_insert(data_path="location", frame=frame)
            if pb.name in bone_rot:
                rx, ry, rz = bone_rot[pb.name]
                pb.rotation_euler = Euler((math.radians(rx), math.radians(ry), math.radians(rz)), "XYZ")
            pb.keyframe_insert(data_path="rotation_euler", frame=frame)

    def make_action(act_name: str, frames_fn, length: int) -> None:
        act = bpy.data.actions.new(act_name)
        arm_obj.animation_data_create()
        arm_obj.animation_data.action = act
        for f in range(1, length + 2):
            t = (f - 1) / float(length)
            rot_map, hz = frames_fn(t)
            set_pose_key(f, rot_map, hz)
        track = arm_obj.animation_data.nla_tracks.new()
        track.name = act_name
        track.strips.new(act_name, 1, act)
        arm_obj.animation_data.action = None

    make_action("Idle", lambda t: ({"Spine": (math.sin(t * 2 * math.pi) * 2.0, 0, 0)}, 0.0), 24)
    make_action("Walk", lambda t: ({
        "Thigh_L": (math.sin(t * 2 * math.pi) * 28.0, 0, 0),
        "Thigh_R": (-math.sin(t * 2 * math.pi) * 28.0, 0, 0),
        "Shin_L": (max(0.0, -math.cos(t * 2 * math.pi)) * 25.0, 0, 0),
        "Shin_R": (max(0.0, math.cos(t * 2 * math.pi)) * 25.0, 0, 0),
        "UpperArm_L": (-math.sin(t * 2 * math.pi) * 18.0, 0, 0),
        "UpperArm_R": (math.sin(t * 2 * math.pi) * 18.0, 0, 0),
    }, abs(math.sin(t * 2 * math.pi)) * 0.03), 24)
    make_action("Run", lambda t: ({
        "Spine": (14.0, 0, 0),
        "Thigh_L": (math.sin(t * 2 * math.pi) * 48.0, 0, 0),
        "Thigh_R": (-math.sin(t * 2 * math.pi) * 48.0, 0, 0),
        "Shin_L": (max(0.0, -math.cos(t * 2 * math.pi)) * 45.0, 0, 0),
        "Shin_R": (max(0.0, math.cos(t * 2 * math.pi)) * 45.0, 0, 0),
        "UpperArm_L": (-math.sin(t * 2 * math.pi) * 35.0, 0, 0),
        "UpperArm_R": (math.sin(t * 2 * math.pi) * 35.0, 0, 0),
    }, abs(math.sin(t * 2 * math.pi)) * 0.06), 16)
    make_action("Crouch", lambda t: ({
        "Spine": (22.0, 0, 0),
        "Thigh_L": (-55.0, 0, 0), "Shin_L": (65.0, 0, 0),
        "Thigh_R": (-55.0, 0, 0), "Shin_R": (65.0, 0, 0),
    }, -0.28), 12)
    make_action("Aim_Flashlight", lambda t: ({
        "UpperArm_R": (-75.0, 0, 0),
        "LowerArm_R": (-15.0, 0, 0),
    }, 0.0), 12)
    make_action("Injured_Limp", lambda t: ({
        "Spine": (8.0, 0, math.sin(t * 2 * math.pi) * 7.0),
        "Thigh_L": (math.sin(t * 2 * math.pi) * 14.0, 0, 0),
        "Thigh_R": (-math.sin(t * 2 * math.pi) * 24.0, 0, 0),
    }, -0.05 + math.sin(t * 2 * math.pi) * 0.04), 24)

    bpy.ops.object.mode_set(mode="OBJECT")


def build_and_export(preset_name: str, out_dir: str) -> None:
    clear_scene()
    cfg = PRESETS[preset_name]
    arm_obj = create_armature(cfg["scale"])
    create_character_mesh(preset_name, cfg, arm_obj)
    bake_procedural_actions(arm_obj)

    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.abspath(os.path.join(out_dir, f"{preset_name}.glb"))
    bpy.ops.export_scene.gltf(
        filepath=out_path,
        export_format="GLB",
        export_animations=True,
        export_nla_strips=True,
    )
    print(f"[CHARACTER GLB OK] {out_path}")


def main() -> None:
    args = parse_args()
    targets = PRESETS.keys() if args.preset == "all" else [args.preset]
    for name in targets:
        build_and_export(name, args.out)


if __name__ == "__main__":
    main()


#!/usr/bin/env python3
"""
tools/gen_modules.py
Executar via Blender Headless:
  blender -b -P tools/gen_modules.py -- --kit all --out assets/models/kits --tex assets/textures
"""
import argparse
import math
import os
import sys
import bpy
import bmesh


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    parser = argparse.ArgumentParser()
    parser.add_argument("--kit", type=str, default="all", choices=["all", "ferrovia", "galeria", "mata", "lab_catacumba"])
    parser.add_argument("--out", type=str, default="assets/models/kits")
    parser.add_argument("--tex", type=str, default="assets/textures")
    return parser.parse_args(argv)


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_material(name: str, color: tuple[float, float, float, float], roughness: float, metallic: float, tex_dir: str, tex_prefix: str = ""):
    def _create() -> bpy.types.Material:
        mat = bpy.data.materials.new(name=name)
        if not mat.use_nodes:
            mat.use_nodes = True
        nt = mat.node_tree
        bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Base Color"].default_value = color
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.35

        if tex_prefix and tex_dir:
            albedo_p = os.path.abspath(os.path.join(tex_dir, f"{tex_prefix}_albedo.png"))
            normal_p = os.path.abspath(os.path.join(tex_dir, f"{tex_prefix}_normal.png"))
            rough_p = os.path.abspath(os.path.join(tex_dir, f"{tex_prefix}_roughness.png"))

            if os.path.exists(albedo_p):
                tex_a = nt.nodes.new("ShaderNodeTexImage")
                tex_a.image = bpy.data.images.load(albedo_p)
                nt.links.new(tex_a.outputs["Color"], bsdf.inputs["Base Color"])
            if os.path.exists(rough_p):
                tex_r = nt.nodes.new("ShaderNodeTexImage")
                tex_r.image = bpy.data.images.load(rough_p)
                tex_r.image.colorspace_settings.name = "Non-Color"
                nt.links.new(tex_r.outputs["Color"], bsdf.inputs["Roughness"])
            if os.path.exists(normal_p):
                tex_n = nt.nodes.new("ShaderNodeTexImage")
                tex_n.image = bpy.data.images.load(normal_p)
                tex_n.image.colorspace_settings.name = "Non-Color"
                norm_node = nt.nodes.new("ShaderNodeNormalMap")
                norm_node.inputs["Strength"].default_value = 0.8
                nt.links.new(tex_n.outputs["Color"], norm_node.inputs["Color"])
                nt.links.new(norm_node.outputs["Normal"], bsdf.inputs["Normal"])
        return mat
    return _create


def finalize_and_export(obj: bpy.types.Object, filepath: str) -> None:
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    # Smart UV automático para texturas tileáveis
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66.0), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")

    os.makedirs(os.path.dirname(os.path.abspath(filepath)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=os.path.abspath(filepath),
        export_format="GLB",
        use_selection=True,
        export_apply=True,
    )
    print(f"[GLB OK] {filepath}")


def add_box(bm: bmesh.types.BMesh, center: tuple[float, float, float], size: tuple[float, float, float]) -> None:
    ret = bmesh.ops.create_cube(bm, size=1.0)
    verts = ret["verts"]
    for v in verts:
        v.co.x = v.co.x * size[0] + center[0]
        v.co.y = v.co.y * size[1] + center[1]
        v.co.z = v.co.z * size[2] + center[2]


def build_mesh_obj(name: str, mat_or_factory, builder_fn) -> bpy.types.Object:
    reset_scene()
    mat = mat_or_factory() if callable(mat_or_factory) else mat_or_factory
    mesh = bpy.data.meshes.new(name)
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    bm = bmesh.new()
    builder_fn(bm)
    bm.to_mesh(mesh)
    bm.free()
    return obj


def build_ferrovia(out_dir: str, tex_dir: str) -> None:
    mat_brick = make_pbr_material("M_Brick", (0.4, 0.2, 0.16, 1.0), 0.85, 0.0, tex_dir, "brick_railway")
    mat_iron = make_pbr_material("M_Iron", (0.25, 0.16, 0.12, 1.0), 0.65, 0.7, tex_dir, "rusted_iron")
    mat_wood = make_pbr_material("M_Wood", (0.25, 0.18, 0.12, 1.0), 0.85, 0.0, tex_dir, "wood_rotten")

    # 1. Piso 4x4
    obj = build_mesh_obj("floor_rail_4x4", mat_wood, lambda bm: add_box(bm, (0, 0, -0.1), (4.0, 4.0, 0.2)))
    finalize_and_export(obj, os.path.join(out_dir, "ferrovia", "floor_rail_4x4.glb"))

    # 2. Parede sólida 4x3.5
    obj = build_mesh_obj("wall_brick_4x4", mat_brick, lambda bm: add_box(bm, (0, 1.9, 1.75), (4.0, 0.25, 3.5)))
    finalize_and_export(obj, os.path.join(out_dir, "ferrovia", "wall_brick_4x4.glb"))

    # 3. Parede com vão de porta (1.4m largura x 2.3m altura)
    def door_wall(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (-1.35, 1.9, 1.75), (1.3, 0.25, 3.5))
        add_box(bm, (1.35, 1.9, 1.75), (1.3, 0.25, 3.5))
        add_box(bm, (0.0, 1.9, 2.9), (1.4, 0.25, 1.2))
    obj = build_mesh_obj("wall_doorway_4x4", mat_brick, door_wall)
    finalize_and_export(obj, os.path.join(out_dir, "ferrovia", "wall_doorway_4x4.glb"))

    # 4. Trilho modular 4m
    def rail_seg(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (-0.72, 0.0, 0.08), (0.12, 4.0, 0.14))
        add_box(bm, (0.72, 0.0, 0.08), (0.12, 4.0, 0.14))
        for y in (-1.5, -0.75, 0.0, 0.75, 1.5):
            add_box(bm, (0.0, y, 0.03), (2.2, 0.22, 0.08))
    obj = build_mesh_obj("rail_track_4m", mat_iron, rail_seg)
    finalize_and_export(obj, os.path.join(out_dir, "ferrovia", "rail_track_4m.glb"))

    # 5. Vagão de Carga Lacrado (8m x 2.8m x 3.2m)
    def wagon(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 0, 1.8), (2.8, 7.6, 2.6))
        add_box(bm, (0, 0, 0.45), (2.9, 7.8, 0.2))
        for wy in (-2.8, -1.6, 1.6, 2.8):
            add_box(bm, (-0.8, wy, 0.22), (0.2, 0.65, 0.45))
            add_box(bm, (0.8, wy, 0.22), (0.2, 0.65, 0.45))
    obj = build_mesh_obj("cargo_wagon_sealed", mat_iron, wagon)
    finalize_and_export(obj, os.path.join(out_dir, "ferrovia", "cargo_wagon_sealed.glb"))


def build_galeria(out_dir: str, tex_dir: str) -> None:
    mat_conc = make_pbr_material("M_Concrete", (0.34, 0.36, 0.35, 1.0), 0.88, 0.0, tex_dir, "concrete_mold")
    mat_iron = make_pbr_material("M_Iron", (0.25, 0.16, 0.12, 1.0), 0.6, 0.7, tex_dir, "rusted_iron")

    def tunnel_seg(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 0, -0.15), (4.0, 4.0, 0.3))
        add_box(bm, (-1.9, 0, 1.75), (0.25, 4.0, 3.5))
        add_box(bm, (1.9, 0, 1.75), (0.25, 4.0, 3.5))
        add_box(bm, (0, 0, 3.55), (4.0, 4.0, 0.3))
    obj = build_mesh_obj("tunnel_straight_4x4", mat_conc, tunnel_seg)
    finalize_and_export(obj, os.path.join(out_dir, "galeria", "tunnel_straight_4x4.glb"))

    def channel_seg(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (-1.4, 0, 0.2), (1.2, 4.0, 0.5))
        add_box(bm, (1.4, 0, 0.2), (1.2, 4.0, 0.5))
        add_box(bm, (0, 0, -0.35), (4.0, 4.0, 0.2))
    obj = build_mesh_obj("fluvial_channel_4x4", mat_conc, channel_seg)
    finalize_and_export(obj, os.path.join(out_dir, "galeria", "fluvial_channel_4x4.glb"))

    def valve(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 0, 0.6), (0.25, 0.25, 1.2))
        bmesh.ops.create_cone(bm, cap_ends=True, segments=12, radius1=0.32, radius2=0.32, depth=0.08)
    obj = build_mesh_obj("valve_pillar", mat_iron, valve)
    finalize_and_export(obj, os.path.join(out_dir, "galeria", "valve_pillar.glb"))


def build_mata(out_dir: str, tex_dir: str) -> None:
    mat_mud = make_pbr_material("M_Mud", (0.2, 0.17, 0.11, 1.0), 0.9, 0.0, tex_dir, "forest_mud")
    mat_conc = make_pbr_material("M_Conc", (0.3, 0.32, 0.28, 1.0), 0.9, 0.0, tex_dir, "concrete_mold")

    obj = build_mesh_obj("forest_ground_4x4", mat_mud, lambda bm: add_box(bm, (0, 0, -0.1), (4.0, 4.0, 0.2)))
    finalize_and_export(obj, os.path.join(out_dir, "mata", "forest_ground_4x4.glb"))

    def tree(bm: bmesh.types.BMesh) -> None:
        ret = bmesh.ops.create_cone(bm, cap_ends=True, segments=7, radius1=0.35, radius2=0.18, depth=6.5)
        for v in ret["verts"]:
            v.co.z += 3.25
        for z_off, rad in ((4.2, 1.8), (5.6, 1.3)):
            canopy = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=rad)
            for v in canopy["verts"]:
                v.co.z += z_off
    obj = build_mesh_obj("tree_atlantic", mat_mud, tree)
    finalize_and_export(obj, os.path.join(out_dir, "mata", "tree_atlantic.glb"))

    def bunker(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (-1.4, 0, 1.4), (1.2, 3.8, 2.8))
        add_box(bm, (1.4, 0, 1.4), (1.2, 3.8, 2.8))
        add_box(bm, (0, 0, 2.5), (4.0, 4.0, 0.7))
    obj = build_mesh_obj("bunker_entrance_4x4", mat_conc, bunker)
    finalize_and_export(obj, os.path.join(out_dir, "mata", "bunker_entrance_4x4.glb"))


def build_lab_catacumba(out_dir: str, tex_dir: str) -> None:
    mat_lab = make_pbr_material("M_Lab", (0.6, 0.65, 0.62, 1.0), 0.45, 0.0, tex_dir, "lab_tile")
    mat_iron = make_pbr_material("M_Iron", (0.22, 0.16, 0.13, 1.0), 0.55, 0.8, tex_dir, "rusted_iron")
    mat_conc = make_pbr_material("M_Conc", (0.3, 0.31, 0.3, 1.0), 0.9, 0.0, tex_dir, "concrete_mold")

    # Nichos das Catacumbas Secretas
    def catacomb(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 1.85, 1.75), (4.0, 0.3, 3.5))
        for x in (-1.3, 0.0, 1.3):
            for z in (0.6, 1.5, 2.4):
                add_box(bm, (x, 1.65, z), (0.95, 0.18, 0.12))
    obj = build_mesh_obj("catacomb_niche_wall_4x4", mat_conc, catacomb)
    finalize_and_export(obj, os.path.join(out_dir, "lab_catacumba", "catacomb_niche_wall_4x4.glb"))

    # Corredor Bio-Lab
    def lab_corr(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 0, -0.1), (4.0, 4.0, 0.2))
        add_box(bm, (-1.9, 0, 1.75), (0.2, 4.0, 3.5))
        add_box(bm, (1.9, 0, 1.75), (0.2, 4.0, 3.5))
        add_box(bm, (0, 0, 3.5), (4.0, 4.0, 0.2))
    obj = build_mesh_obj("lab_corridor_4x4", mat_lab, lab_corr)
    finalize_and_export(obj, os.path.join(out_dir, "lab_catacumba", "lab_corridor_4x4.glb"))

    # Jaula Biológica Rompida
    def cage(bm: bmesh.types.BMesh) -> None:
        add_box(bm, (0, 0, 0.05), (2.2, 2.2, 0.1))
        add_box(bm, (0, 0, 2.25), (2.2, 2.2, 0.1))
        for x in (-1.0, -0.5, 0.0, 0.5, 1.0):
            add_box(bm, (x, -1.0, 1.15), (0.06, 0.06, 2.1))
            add_box(bm, (x, 1.0, 1.15), (0.06, 0.06, 2.1))
        for y in (-0.5, 0.0, 0.5):
            add_box(bm, (-1.0, y, 1.15), (0.06, 0.06, 2.1))
    obj = build_mesh_obj("bio_cage_broken", mat_iron, cage)
    finalize_and_export(obj, os.path.join(out_dir, "lab_catacumba", "bio_cage_broken.glb"))

    # Turbina da "Hidrelétrica"
    def turbine(bm: bmesh.types.BMesh) -> None:
        ret = bmesh.ops.create_cone(bm, cap_ends=True, segments=16, radius1=1.3, radius2=1.3, depth=2.6)
        for v in ret["verts"]:
            v.co.z += 1.3
        add_box(bm, (0, 0, 0.25), (3.2, 3.2, 0.5))
    obj = build_mesh_obj("hydro_turbine_prop", mat_iron, turbine)
    finalize_and_export(obj, os.path.join(out_dir, "lab_catacumba", "hydro_turbine_prop.glb"))


def main() -> None:
    args = parse_args()
    builders = {
        "ferrovia": build_ferrovia,
        "galeria": build_galeria,
        "mata": build_mata,
        "lab_catacumba": build_lab_catacumba,
    }
    targets = builders.keys() if args.kit == "all" else [args.kit]
    for k in targets:
        builders[k](args.out, args.tex)


if __name__ == "__main__":
    main()


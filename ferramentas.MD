# FERRAMENTAS.MD — Oficina de Produção Procedural FLOSS (UUC: As Ruínas de Tapera)

> **INSTRUÇÃO PARA O ANTIGRAVITY:**
> Sempre que precisar criar texturas, módulos 3D, personagens, criaturas, animações ou áudios, **crie/execute os scripts abaixo na pasta `tools/`** do projeto.
> **NUNCA** improvise malhas complexas escrevendo vértices aleatórios soltos no chat quando já existe um gerador parametrizado aqui.
> Para economizar SSD no notebook alvo (*Hogwarts*), **não mantenha arquivos `.blend` ou `.wav` pesados no repositório** após exportar `.glb`, `.png` e `.ogg` para `res://assets/`.

---

## 1. PREPARAÇÃO DO AMBIENTE PYTHON & FERRAMENTAS LIVRES

### 1.1. Softwares Externos Necessários (100% FLOSS)
1. **Blender 4.x** (ou 3.6 LTS) acessível via CLI (`blender --version`).
2. **Python 3.10+** do sistema com bibliotecas científicas para áudio e imagem.
3. **FFmpeg** no `PATH` (para comprimir `.wav` em `.ogg` Vorbis leve para a Godot 4).
4. **Audacity** (opcional, para pós-processamento manual ou em lote usando os scripts Nyquist da Seção 6).

### 1.2. Instalação das Dependências Python (Fora do Git)
Execute uma única vez na Sprint 00 (em ambiente virtual fora do repositório ou `--user`):
```bash
pip install numpy pillow scipy
```

### 1.3. Estrutura da Pasta `tools/` (Não incluir pesados no Git se houver `.venv`)
```text
tools/
├── gen_textures.py      # Gera mapas Albedo, Normal e Roughness 512x512 (PNG)
├── gen_modules.py       # Gera Kits Arquitetônicos 4x4m + Props no Blender (.glb)
├── gen_character.py     # Gera Personagens/Criaturas + Rig + 6 Animações (.glb)
├── gen_audio.py         # Sintetiza Músicas/Drones e SFX matemáticos (.wav/.ogg)
└── run_pipeline.py      # Orquestrador CLI para gerar lotes completos
```

---

## 2. `tools/gen_textures.py` — GERADOR PROCEDURAL DE TEXTURAS PBR (512x512)

Gera texturas *tileáveis* (sem emenda) de **Albedo**, **Normal Map** (derivado por filtro de Sobel do mapa de altura) e **Roughness** usando ruído FBM multi-oitava em NumPy puro.

```python
#!/usr/bin/env python3
"""
tools/gen_textures.py
Uso:
  python tools/gen_textures.py --preset concrete_mold --out assets/textures --size 512 --seed 42
  python tools/gen_textures.py --all --out assets/textures
"""
import argparse
import os
import numpy as np
from PIL import Image


def tileable_fbm(size: int, octaves: int = 5, base_res: int = 4, seed: int = 42) -> np.ndarray:
    rng = np.random.default_rng(seed)
    acc = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    total_amp = 0.0

    for i in range(octaves):
        grid_res = min(size, base_res * (2 ** i))
        noise_small = rng.random((grid_res, grid_res), dtype=np.float32)
        # Tileable upscaling via PIL BICUBIC wrapping padded edges
        padded = np.pad(noise_small, 2, mode="wrap")
        img = Image.fromarray((padded * 255.0).astype(np.uint8), mode="L")
        scale = size / grid_res
        up_size = int(round((grid_res + 4) * scale))
        up = np.asarray(img.resize((up_size, up_size), Image.Resampling.BICUBIC), dtype=np.float32) / 255.0
        crop_offset = int(round(2 * scale))
        layer = up[crop_offset:crop_offset + size, crop_offset:crop_offset + size]
        if layer.shape != (size, size):
            layer = np.asarray(
                Image.fromarray((layer * 255.0).astype(np.uint8)).resize((size, size), Image.Resampling.BILINEAR),
                dtype=np.float32,
            ) / 255.0
        acc += layer * amp
        total_amp += amp
        amp *= 0.5

    acc /= max(total_amp, 1e-6)
    return np.clip((acc - acc.min()) / max(acc.max() - acc.min(), 1e-6), 0.0, 1.0)


def height_to_normal(height: np.ndarray, strength: float = 4.0) -> np.ndarray:
    # Sobel wrap-around para bordas perfeitamente tileáveis
    p = np.pad(height, 1, mode="wrap")
    dx = (
        (p[:-2, 2:] + 2.0 * p[1:-1, 2:] + p[2:, 2:])
        - (p[:-2, :-2] + 2.0 * p[1:-1, :-2] + p[2:, :-2])
    ) * strength
    dy = (
        (p[2:, :-2] + 2.0 * p[2:, 1:-1] + p[2:, 2:])
        - (p[:-2, :-2] + 2.0 * p[:-2, 1:-1] + p[:-2, 2:])
    ) * strength

    nx = -dx
    ny = -dy
    nz = np.ones_like(height)
    norm = np.sqrt(nx * nx + ny * ny + nz * nz) + 1e-6
    rgb = np.stack([(nx / norm) * 0.5 + 0.5, (ny / norm) * 0.5 + 0.5, (nz / norm) * 0.5 + 0.5], axis=-1)
    return np.clip(rgb * 255.0, 0, 255).astype(np.uint8)


def generate_preset(preset: str, size: int, seed: int) -> tuple[np.ndarray, np.ndarray, np.ndarray]:
    fbm1 = tileable_fbm(size, octaves=5, base_res=4, seed=seed)
    fbm2 = tileable_fbm(size, octaves=4, base_res=8, seed=seed + 101)
    y_idx, x_idx = np.mgrid[0:size, 0:size]

    if preset == "concrete_mold":
        # Concreto úmido da Serra do Mar com manchas escuras de mofo esverdeado
        height = 0.65 * fbm1 + 0.35 * fbm2
        mold_mask = np.clip((fbm2 - 0.55) * 3.0, 0.0, 1.0)
        base = np.stack([
            0.34 + 0.16 * fbm1 - 0.12 * mold_mask,
            0.36 + 0.15 * fbm1 - 0.04 * mold_mask,
            0.35 + 0.14 * fbm1 - 0.14 * mold_mask,
        ], axis=-1)
        rough = np.clip(0.85 - 0.35 * mold_mask + 0.1 * fbm2, 0.25, 0.98)

    elif preset == "brick_railway":
        # Tijolo aparente estilo Paranapiacaba com argamassa desgastada
        rows, cols = 8, 4
        bh = size // rows
        bw = size // cols
        row_id = y_idx // bh
        x_shifted = (x_idx + (row_id % 2) * (bw // 2)) % size
        mortar_y = (y_idx % bh) < 3
        mortar_x = (x_shifted % bw) < 3
        mortar = (mortar_y | mortar_x).astype(np.float32)

        height = (1.0 - mortar) * (0.65 + 0.35 * fbm1) + mortar * (0.2 + 0.15 * fbm2)
        brick_var = ((row_id * 17 + (x_shifted // bw) * 31) % 7) / 25.0
        base = np.stack([
            (1.0 - mortar) * (0.42 + brick_var + 0.12 * fbm1) + mortar * 0.30,
            (1.0 - mortar) * (0.20 + brick_var * 0.5 + 0.08 * fbm1) + mortar * 0.29,
            (1.0 - mortar) * (0.16 + 0.06 * fbm1) + mortar * 0.27,
        ], axis=-1)
        rough = np.clip(0.78 + 0.15 * mortar + 0.08 * fbm2, 0.4, 0.98)

    elif preset == "rusted_iron":
        # Ferro oxidado para vagões lacrados, comportas e jaulas
        streaks = tileable_fbm(size, octaves=5, base_res=2, seed=seed + 7)
        rust = np.clip((fbm1 * 0.6 + streaks * 0.4 - 0.35) * 2.2, 0.0, 1.0)
        height = 0.5 * fbm2 + 0.5 * rust
        base = np.stack([
            0.18 * (1.0 - rust) + 0.46 * rust,
            0.20 * (1.0 - rust) + 0.22 * rust,
            0.22 * (1.0 - rust) + 0.11 * rust,
        ], axis=-1)
        rough = np.clip(0.35 + 0.58 * rust, 0.2, 0.96)

    elif preset == "wood_rotten":
        # Madeira podre com veios longitudinais e umidade
        grain = np.sin((x_idx / size) * 48.0 * np.pi + fbm1 * 10.0) * 0.5 + 0.5
        plank = ((x_idx % (size // 4)) < 2).astype(np.float32)
        height = grain * 0.6 + fbm2 * 0.4 - plank * 0.35
        base = np.stack([
            0.28 + 0.12 * grain - 0.14 * plank,
            0.20 + 0.09 * grain - 0.10 * plank,
            0.14 + 0.06 * grain - 0.07 * plank,
        ], axis=-1)
        rough = np.clip(0.75 + 0.2 * fbm2, 0.45, 0.98)

    elif preset == "forest_mud":
        # Solo da Mata Atlântica: lama escura, húmus e folhas decompostas
        height = 0.7 * fbm1 + 0.3 * fbm2
        puddle = np.clip((0.38 - height) * 4.0, 0.0, 1.0)
        base = np.stack([
            0.20 + 0.10 * fbm2 - 0.08 * puddle,
            0.17 + 0.12 * fbm1 - 0.07 * puddle,
            0.11 + 0.06 * fbm2 - 0.05 * puddle,
        ], axis=-1)
        rough = np.clip(0.88 - 0.72 * puddle, 0.12, 0.98)

    elif preset == "lab_tile":
        # Azulejo sujo/manchado do laboratório biológico secreto
        tile = size // 8
        grout = (((x_idx % tile) < 2) | ((y_idx % tile) < 2)).astype(np.float32)
        grime = np.clip((fbm1 - 0.48) * 2.4, 0.0, 1.0)
        height = (1.0 - grout) * 0.8 + grout * 0.2 - grime * 0.15
        base = np.stack([
            (1.0 - grout) * (0.64 - 0.28 * grime) + grout * 0.22,
            (1.0 - grout) * (0.69 - 0.24 * grime) + grout * 0.24,
            (1.0 - grout) * (0.66 - 0.28 * grime) + grout * 0.22,
        ], axis=-1)
        rough = np.clip(0.22 + 0.55 * grime + 0.2 * grout, 0.15, 0.95)

    else:
        raise ValueError(f"Preset desconhecido: {preset}")

    albedo_u8 = np.clip(base * 255.0, 0, 255).astype(np.uint8)
    normal_u8 = height_to_normal(height, strength=4.5)
    rough_u8 = np.clip(rough * 255.0, 0, 255).astype(np.uint8)
    return albedo_u8, normal_u8, rough_u8


def main() -> None:
    presets = ["concrete_mold", "brick_railway", "rusted_iron", "wood_rotten", "forest_mud", "lab_tile"]
    parser = argparse.ArgumentParser()
    parser.add_argument("--preset", type=str, default="concrete_mold", choices=presets)
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--out", type=str, default="assets/textures")
    parser.add_argument("--size", type=int, default=512)
    parser.add_argument("--seed", type=int, default=42)
    args = parser.parse_args()

    os.makedirs(args.out, exist_ok=True)
    targets = presets if args.all else [args.preset]

    for idx, name in enumerate(targets):
        albedo, normal, rough = generate_preset(name, args.size, args.seed + idx * 13)
        Image.fromarray(albedo, mode="RGB").save(os.path.join(args.out, f"{name}_albedo.png"))
        Image.fromarray(normal, mode="RGB").save(os.path.join(args.out, f"{name}_normal.png"))
        Image.fromarray(rough, mode="L").save(os.path.join(args.out, f"{name}_roughness.png"))
        print(f"[OK] Texturas PBR geradas: {name} ({args.size}x{args.size})")


if __name__ == "__main__":
    main()
```

---

## 3. `tools/gen_modules.py` — FÁBRICA BLENDER HEADLESS DE KITS MODULARES 4x4m & PROPS

Gera peças arquitetônicas encaixáveis no grid `4m x 4m` (altura padrão `3.5m`) para construir todas as 8 zonas de Tapera, aplicando materiais PBR compatíveis com Blender 3.x e 4.x e exportando `.glb` limpos.

```python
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


def make_pbr_material(name: str, color: tuple[float, float, float, float], roughness: float, metallic: float, tex_dir: str, tex_prefix: str = "") -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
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


def build_mesh_obj(name: str, mat: bpy.types.Material, builder_fn) -> bpy.types.Object:
    reset_scene()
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
```

---

## 4. `tools/gen_character.py` — FÁBRICA PARAMÉTRICA DE PERSONAGENS, RIG & ANIMAÇÕES (.GLB)

Gera malha estilizada articulada, **esqueleto humanoide padronizado**, **pesos determinísticos por segmento ósseo** (100% à prova de erro em modo *headless*) e **6 animações procedurais em NLA** (`Idle`, `Walk`, `Run`, `Crouch`, `Aim_Flashlight`, `Injured_Limp`), prontos para o `AnimationPlayer` da Godot 4.

```python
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
```

---

## 5. `tools/gen_audio.py` — SINTETIZADOR MATEMÁTICO DE TRILHA SONORA & SFX

Gera áudio original sem direitos autorais usando síntese FM, subtrativa, ruído rosa/marrom filtrado e modulação por LFO em NumPy/SciPy, exportando para `.ogg` via `ffmpeg` (ou mantendo `.wav` caso o `ffmpeg` não esteja no PATH).

```python
#!/usr/bin/env python3
"""
tools/gen_audio.py
Uso:
  python tools/gen_audio.py --all --out assets/audio
"""
import argparse
import os
import shutil
import subprocess
import wave
import numpy as np
from scipy.signal import butter, lfilter


SR = 44100


def save_audio(samples: np.ndarray, out_dir: str, rel_path: str) -> None:
    os.makedirs(os.path.dirname(os.path.join(out_dir, rel_path)), exist_ok=True)
    peak = np.max(np.abs(samples))
    if peak > 0:
        samples = samples / max(peak, 1.0) * 0.88
    pcm16 = np.clip(samples * 32767.0, -32768, 32767).astype(np.int16)

    wav_path = os.path.join(out_dir, f"{rel_path}.wav")
    with wave.open(wav_path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm16.tobytes())

    if shutil.which("ffmpeg"):
        ogg_path = os.path.join(out_dir, f"{rel_path}.ogg")
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis", "-q:a", "4", ogg_path],
            check=True,
        )
        os.remove(wav_path)
        print(f"[OGG OK] {ogg_path}")
    else:
        print(f"[WAV OK - instale ffmpeg para .ogg] {wav_path}")


def lowpass(sig: np.ndarray, cutoff: float) -> np.ndarray:
    b, a = butter(3, min(cutoff / (SR * 0.5), 0.95), btype="low")
    return lfilter(b, a, sig)


def bandpass(sig: np.ndarray, low: float, high: float) -> np.ndarray:
    b, a = butter(2, [max(low / (SR * 0.5), 0.001), min(high / (SR * 0.5), 0.95)], btype="band")
    return lfilter(b, a, sig)


def gen_drone_mist(duration: float = 16.0) -> np.ndarray:
    # Drone Alan Wake / Serra do Mar: Sub D1 (36.7Hz) + Quinta + Segunda menor dissonante
    t = np.linspace(0, duration, int(SR * duration), endpoint=False)
    lfo = 0.5 + 0.5 * np.sin(2 * np.pi * 0.125 * t)
    sig = (
        0.5 * np.sin(2 * np.pi * 36.71 * t)
        + 0.3 * np.sin(2 * np.pi * 55.0 * t + 0.4 * np.sin(2 * np.pi * 0.25 * t))
        + 0.2 * np.sin(2 * np.pi * 116.54 * t) * lfo
    )
    rng = np.random.default_rng(7)
    wind = lowpass(rng.normal(0, 0.25, len(t)), 280.0 + 180.0 * lfo)
    fade = int(SR * 0.5)
    env = np.ones_like(t)
    env[:fade] = np.linspace(0, 1, fade)
    env[-fade:] = np.linspace(1, 0, fade)
    return (sig + wind) * env


def gen_tension_chase(duration: float = 8.0) -> np.ndarray:
    t = np.linspace(0, duration, int(SR * duration), endpoint=False)
    bpm = 135.0
    beat_phase = (t * (bpm / 60.0)) % 1.0
    kick_env = np.exp(-beat_phase * 14.0)
    kick = np.sin(2 * np.pi * (42.0 + 90.0 * np.exp(-beat_phase * 25.0)) * t) * kick_env
    rng = np.random.default_rng(99)
    metallic = bandpass(rng.normal(0, 0.35, len(t)), 600.0, 2200.0) * np.exp(-((t * 4.5) % 1.0) * 10.0)
    return 0.75 * kick + 0.4 * metallic


def gen_lab_hum(duration: float = 10.0) -> np.ndarray:
    t = np.linspace(0, duration, int(SR * duration), endpoint=False)
    hum = 0.4 * np.sin(2 * np.pi * 60.0 * t) + 0.25 * np.sin(2 * np.pi * 120.0 * t) + 0.15 * np.sin(2 * np.pi * 180.0 * t)
    rng = np.random.default_rng(13)
    clicks = (rng.random(len(t)) > 0.9997).astype(np.float32) * 0.6
    return lowpass(hum, 450.0) + bandpass(clicks, 1200.0, 4500.0)


def gen_footstep(surface: str) -> np.ndarray:
    dur = 0.22
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    rng = np.random.default_rng(10 if surface == "wood" else 20)
    noise = rng.normal(0, 1.0, len(t))
    env = np.exp(-t * (28.0 if surface != "water" else 14.0))
    if surface == "wood":
        return (lowpass(noise, 550.0) + 0.5 * np.sin(2 * np.pi * 110.0 * t)) * env
    if surface == "water":
        return bandpass(noise, 500.0, 3200.0) * env
    return bandpass(noise, 700.0, 2800.0) * env


def gen_cough() -> np.ndarray:
    dur = 0.55
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    rng = np.random.default_rng(33)
    burst = np.exp(-((t - 0.1) ** 2) / 0.004) + 0.8 * np.exp(-((t - 0.32) ** 2) / 0.005)
    raw = rng.normal(0, 1.0, len(t)) + 0.4 * np.sin(2 * np.pi * 135.0 * t)
    return bandpass(raw * burst, 300.0, 1800.0)


def gen_creak_floor() -> np.ndarray:
    dur = 0.75
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    freq = 160.0 + 70.0 * np.sin(2 * np.pi * 2.5 * t)
    pulses = np.sign(np.sin(2 * np.pi * 38.0 * t + 3.0 * np.sin(2 * np.pi * 6.0 * t)))
    env = np.sin(np.pi * t / dur)
    return bandpass(pulses * np.sin(2 * np.pi * freq * t), 220.0, 1600.0) * env


def gen_camera_flash() -> np.ndarray:
    dur = 0.35
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    rng = np.random.default_rng(55)
    click = rng.normal(0, 1.0, len(t)) * np.exp(-t * 95.0)
    whine = np.sin(2 * np.pi * (1800.0 + 3500.0 * t) * t) * 0.25 * np.exp(-t * 6.0)
    return click + whine


def gen_monster_growl() -> np.ndarray:
    dur = 1.4
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    mod = np.sin(2 * np.pi * 24.0 * t) * 2.8
    carrier = np.sin(2 * np.pi * 68.0 * t + mod)
    rng = np.random.default_rng(77)
    breath = lowpass(rng.normal(0, 0.5, len(t)), 900.0)
    env = np.sin(np.pi * t / dur) ** 0.6
    return lowpass(carrier + breath, 1100.0) * env


def gen_heartbeat() -> np.ndarray:
    dur = 0.85
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    lub = np.exp(-((t - 0.12) ** 2) / 0.0018) * np.sin(2 * np.pi * 52.0 * t)
    dub = 0.75 * np.exp(-((t - 0.30) ** 2) / 0.0015) * np.sin(2 * np.pi * 46.0 * t)
    return lub + dub


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--out", type=str, default="assets/audio")
    args = parser.parse_args()

    bank = {
        "music/music_serra_mist": gen_drone_mist(),
        "music/music_tension_chase": gen_tension_chase(),
        "music/music_lab_hum": gen_lab_hum(),
        "sfx/sfx_footstep_wood": gen_footstep("wood"),
        "sfx/sfx_footstep_water": gen_footstep("water"),
        "sfx/sfx_footstep_gravel": gen_footstep("gravel"),
        "sfx/sfx_cough": gen_cough(),
        "sfx/sfx_creak_floor": gen_creak_floor(),
        "sfx/sfx_camera_flash": gen_camera_flash(),
        "sfx/sfx_monster_growl": gen_monster_growl(),
        "sfx/sfx_heartbeat": gen_heartbeat(),
    }
    for rel_path, samples in bank.items():
        save_audio(samples, args.out, rel_path)


if __name__ == "__main__":
    main()
```

---

## 6. MACROS NYQUIST PARA AUDACITY (OPCIONAL — PÓS-PROCESSAMENTO DE FITA/GALERIA)

Se desejar tratar áudios ou gravações de voz dentro do **Audacity** (*Ferramentas $\rightarrow$ Prompt Nyquist*), use este filtro para simular **eco de galeria fluvial subterrânea + rádio estático da Guarda Florestal**:

```lisp
; Efeito: Rádio + Reverberação de Galeria Subterrânea de Tapera
(let* ((filtered (highpass2 (lowpass2 *track* 2400) 320))
       (distorted (clip (mult filtered 1.8) 0.75))
       (echo1 (mult (at 0.14 distorted) 0.35))
       (echo2 (mult (at 0.29 distorted) 0.18)))
  (sum distorted echo1 echo2))
```

---

## 7. `tools/run_pipeline.py` — ORQUESTRADOR CLI PARA O ANTIGRAVITY

Permite regenerar toda a base de assets do projeto em uma única chamada controlada:

```python
#!/usr/bin/env python3
"""
tools/run_pipeline.py
Uso:
  python tools/run_pipeline.py --blender blender --step all
"""
import argparse
import shutil
import subprocess
import sys


def run(cmd: list[str]) -> None:
    print(f"[EXEC] {' '.join(cmd)}")
    subprocess.run(cmd, check=True)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--blender", type=str, default="blender")
    parser.add_argument("--step", type=str, default="all", choices=["all", "textures", "kits", "characters", "audio"])
    args = parser.parse_args()

    if args.step in ("all", "textures"):
        run([sys.executable, "tools/gen_textures.py", "--all", "--out", "assets/textures"])

    if args.step in ("all", "audio"):
        run([sys.executable, "tools/gen_audio.py", "--all", "--out", "assets/audio"])

    if args.step in ("all", "kits", "characters"):
        if not shutil.which(args.blender):
            raise FileNotFoundError(f"Executável do Blender não encontrado: {args.blender}")

    if args.step in ("all", "kits"):
        run([args.blender, "-b", "-P", "tools/gen_modules.py", "--", "--kit", "all", "--out", "assets/models/kits", "--tex", "assets/textures"])

    if args.step in ("all", "characters"):
        run([args.blender, "-b", "-P", "tools/gen_character.py", "--", "--preset", "all", "--out", "assets/models/characters"])

    print("[PIPELINE COMPLETO COM SUCESSO]")


if __name__ == "__main__":
    main()
```
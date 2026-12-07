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


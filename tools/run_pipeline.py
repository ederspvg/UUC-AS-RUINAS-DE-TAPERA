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


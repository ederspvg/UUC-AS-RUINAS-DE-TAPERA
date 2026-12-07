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
    cutoff_val = float(np.mean(cutoff)) if isinstance(cutoff, np.ndarray) else float(cutoff)
    b, a = butter(3, min(cutoff_val / (SR * 0.5), 0.95), btype="low")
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
    wind_raw = rng.normal(0, 0.25, len(t))
    wind_dark = lowpass(wind_raw, 180.0)
    wind_airy = lowpass(wind_raw, 460.0)
    wind = wind_dark * (1.0 - lfo) + wind_airy * lfo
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
    if surface == "metal":
        ring = 0.45 * np.sin(2 * np.pi * 420.0 * t) + 0.30 * np.sin(2 * np.pi * 890.0 * t)
        return (bandpass(noise, 900.0, 4200.0) + ring * np.exp(-t * 18.0)) * env
    return bandpass(noise, 700.0, 2800.0) * env


def gen_radio_static() -> np.ndarray:
    dur = 0.9
    t = np.linspace(0, dur, int(SR * dur), endpoint=False)
    rng = np.random.default_rng(108)
    crackle = bandpass(rng.normal(0, 0.7, len(t)), 900.0, 3600.0)
    squelch = 0.4 * np.sin(2 * np.pi * 1050.0 * t) * np.exp(-t * 28.0)
    return crackle * (0.6 + 0.4 * np.sin(2 * np.pi * 14.0 * t)) + squelch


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
        "sfx/sfx_footstep_metal": gen_footstep("metal"),
        "sfx/sfx_cough": gen_cough(),
        "sfx/sfx_creak_floor": gen_creak_floor(),
        "sfx/sfx_camera_flash": gen_camera_flash(),
        "sfx/sfx_radio_static": gen_radio_static(),
        "sfx/sfx_monster_growl": gen_monster_growl(),
        "sfx/sfx_heartbeat": gen_heartbeat(),
    }
    for rel_path, samples in bank.items():
        save_audio(samples, args.out, rel_path)


if __name__ == "__main__":
    main()


import math
import os
import random
import struct
import sys
import wave

SAMPLE_RATE = 48000


def write_wav(path: str, samples: list[float], target_peak: float = 0.22) -> None:
    peak = max((abs(s) for s in samples), default=1e-6)
    scale = target_peak / max(peak, 1e-6)
    fade_out = min(int(0.015 * SAMPLE_RATE), len(samples))
    for i in range(fade_out):
        idx = len(samples) - 1 - i
        samples[idx] *= i / max(fade_out, 1)

    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        frames = bytearray()
        for s in samples:
            v = max(-1.0, min(1.0, s * scale))
            frames += struct.pack("<h", int(v * 32767))
        wf.writeframes(frames)


def add_tone(
    buf: list[float],
    start: float,
    dur: float,
    freq: float,
    amp: float,
    decay: float,
    attack: float = 0.005,
    harmonics: tuple[tuple[float, float, float], ...] = ((1.0, 1.0, 0.0),),
) -> None:
    s0 = int(start * SAMPLE_RATE)
    n = int(dur * SAMPLE_RATE)
    att = max(1, int(attack * SAMPLE_RATE))
    for j in range(n):
        idx = s0 + j
        if idx >= len(buf):
            break
        t = j / SAMPLE_RATE
        env = 0.5 * (1.0 - math.cos(math.pi * j / att)) if j < att else math.exp(-t * decay)
        val = 0.0
        for mult, weight, extra_decay in harmonics:
            val += weight * math.sin(2.0 * math.pi * freq * mult * t) * math.exp(-t * extra_decay)
        buf[idx] += amp * env * val


def gen_chime() -> list[float]:
    buf = [0.0] * int(0.28 * SAMPLE_RATE)
    h = ((1.0, 0.88, 0.0), (2.0, 0.12, 14.0))
    add_tone(buf, 0.000, 0.18, 783.99, 0.55, 18.0, 0.006, h)
    add_tone(buf, 0.055, 0.21, 1174.66, 0.68, 16.0, 0.006, h)
    return buf


def gen_pop() -> list[float]:
    n = int(0.11 * SAMPLE_RATE)
    buf = [0.0] * n
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 360.0 + 520.0 * (1.0 - math.exp(-t * 42.0))
        phase += 2.0 * math.pi * f / SAMPLE_RATE
        att = min(1.0, i / (0.003 * SAMPLE_RATE))
        env = att * math.exp(-t * 44.0)
        buf[i] = env * math.sin(phase)
    return buf


def gen_shutter() -> list[float]:
    n = int(0.14 * SAMPLE_RATE)
    buf = [0.0] * n
    rng = random.Random(42)
    lp = 0.0
    for click_t, gain, cut in ((0.004, 0.85, 0.22), (0.048, 0.60, 0.18)):
        s0 = int(click_t * SAMPLE_RATE)
        cn = int(0.035 * SAMPLE_RATE)
        lp = 0.0
        for j in range(cn):
            idx = s0 + j
            if idx >= n:
                break
            t = j / SAMPLE_RATE
            white = rng.uniform(-1.0, 1.0)
            lp += cut * (white - lp)
            env = math.exp(-t * 140.0)
            buf[idx] += gain * env * lp
    add_tone(buf, 0.004, 0.04, 180.0, 0.45, 95.0, 0.001)
    add_tone(buf, 0.048, 0.04, 260.0, 0.35, 110.0, 0.001)
    return buf


def gen_marimba() -> list[float]:
    buf = [0.0] * int(0.26 * SAMPLE_RATE)
    h = ((1.0, 0.82, 0.0), (4.0, 0.18, 45.0))
    add_tone(buf, 0.000, 0.16, 698.46, 0.65, 22.0, 0.002, h)
    add_tone(buf, 0.062, 0.19, 880.00, 0.75, 20.0, 0.002, h)
    return buf


def gen_bell() -> list[float]:
    buf = [0.0] * int(0.36 * SAMPLE_RATE)
    h = ((1.0, 0.72, 0.0), (2.0, 0.18, 8.0), (2.756, 0.10, 18.0))
    add_tone(buf, 0.000, 0.35, 1318.51, 0.80, 11.0, 0.004, h)
    return buf


def gen_plop() -> list[float]:
    buf = [0.0] * int(0.20 * SAMPLE_RATE)
    h = ((1.0, 0.85, 0.0), (3.0, -0.10, 20.0), (5.0, 0.03, 35.0))
    add_tone(buf, 0.000, 0.08, 587.33, 0.60, 32.0, 0.004, h)
    add_tone(buf, 0.052, 0.14, 783.99, 0.72, 24.0, 0.004, h)
    return buf


def gen_chord() -> list[float]:
    buf = [0.0] * int(0.38 * SAMPLE_RATE)
    h = ((1.0, 0.85, 0.0), (2.0, 0.15, 16.0))
    add_tone(buf, 0.000, 0.34, 523.25, 0.45, 10.5, 0.008, h)
    add_tone(buf, 0.020, 0.32, 659.25, 0.42, 11.0, 0.008, h)
    add_tone(buf, 0.040, 0.32, 783.99, 0.48, 11.5, 0.008, h)
    return buf


def gen_tick() -> list[float]:
    buf = [0.0] * int(0.11 * SAMPLE_RATE)
    add_tone(buf, 0.002, 0.022, 1600.0, 0.55, 190.0, 0.001)
    add_tone(buf, 0.045, 0.028, 2200.0, 0.70, 175.0, 0.001)
    return buf


def gen_sparkle() -> list[float]:
    buf = [0.0] * int(0.30 * SAMPLE_RATE)
    h = ((1.0, 0.82, 0.0), (2.0, 0.18, 20.0))
    add_tone(buf, 0.000, 0.14, 880.00, 0.50, 20.0, 0.004, h)
    add_tone(buf, 0.036, 0.16, 1108.73, 0.58, 19.0, 0.004, h)
    add_tone(buf, 0.072, 0.21, 1318.51, 0.68, 16.0, 0.004, h)
    return buf


def gen_thock() -> list[float]:
    buf = [0.0] * int(0.18 * SAMPLE_RATE)
    n = int(0.06 * SAMPLE_RATE)
    phase = 0.0
    for i in range(n):
        t = i / SAMPLE_RATE
        f = 135.0 + 170.0 * math.exp(-t * 85.0)
        phase += 2.0 * math.pi * f / SAMPLE_RATE
        att = min(1.0, i / (0.002 * SAMPLE_RATE))
        buf[i] += 0.85 * att * math.exp(-t * 58.0) * math.sin(phase)
    add_tone(buf, 0.028, 0.14, 987.77, 0.42, 24.0, 0.004)
    return buf


SOUNDS = {
    "chime": (gen_chime, 0.22),
    "pop": (gen_pop, 0.22),
    "shutter": (gen_shutter, 0.24),
    "marimba": (gen_marimba, 0.22),
    "bell": (gen_bell, 0.20),
    "plop": (gen_plop, 0.22),
    "chord": (gen_chord, 0.22),
    "tick": (gen_tick, 0.20),
    "sparkle": (gen_sparkle, 0.20),
    "thock": (gen_thock, 0.24),
}


def main() -> None:
    out_dir = sys.argv[1]
    os.makedirs(out_dir, exist_ok=True)
    for name, (fn, peak) in SOUNDS.items():
        write_wav(os.path.join(out_dir, f"{name}.wav"), fn(), peak)


if __name__ == "__main__":
    main()

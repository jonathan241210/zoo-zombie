"""Synthesizes the placeholder sound effects (spec 001 RF-53, RF-5C, RF-56, RF-10D).

The project has no recorded SFX yet, so these are generated procedurally (original work,
no third-party license). Re-run to regenerate:

    python3 tools/generate_sfx.py

Output: godot_zoo-zombie/zoo-zombie-godot/assets/audio/sfx/*.wav (mono, 16-bit, 44.1 kHz).
Uses only the standard library and a fixed seed, so the result is reproducible.
"""

import math
import random
import struct
import wave
from pathlib import Path

RATE = 44100
OUT_DIR = Path(__file__).resolve().parent.parent / "godot_zoo-zombie/zoo-zombie-godot/assets/audio/sfx"


def lowpass(samples, cutoff_hz):
    """One-pole low-pass filter."""
    alpha = 1.0 - math.exp(-2.0 * math.pi * cutoff_hz / RATE)
    out, state = [], 0.0
    for s in samples:
        state += alpha * (s - state)
        out.append(state)
    return out


def highpass(samples, cutoff_hz):
    low = lowpass(samples, cutoff_hz)
    return [s - l for s, l in zip(samples, low)]


def noise(rng, seconds):
    return [rng.uniform(-1.0, 1.0) for _ in range(int(RATE * seconds))]


def normalize(samples, peak=0.9):
    top = max(abs(s) for s in samples) or 1.0
    return [s / top * peak for s in samples]


def write(name, samples):
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    path = OUT_DIR / f"{name}.wav"
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(1)
        wav.setsampwidth(2)
        wav.setframerate(RATE)
        wav.writeframes(b"".join(struct.pack("<h", int(max(-1.0, min(1.0, s)) * 32767)) for s in samples))
    print(f"[sfx] {path.name}: {len(samples) / RATE:.2f} s")


def shotgun_fire(rng):
    """Sharp crack + filtered noise tail + low thump."""
    seconds = 0.9
    raw = noise(rng, seconds)
    body = lowpass(raw, 2200.0)
    crack = highpass(raw, 3000.0)
    out = []
    for i, (b, c) in enumerate(zip(body, crack)):
        t = i / RATE
        attack = min(t / 0.002, 1.0)
        thump = math.sin(2.0 * math.pi * (70.0 - 30.0 * t) * t) * math.exp(-t * 14.0)
        out.append(attack * (b * math.exp(-t * 7.0) * 1.6 + c * math.exp(-t * 40.0) * 0.8 + thump * 0.9))
    return normalize(out)


def axe_swing(rng):
    """Air whoosh: band-limited noise with a rising-falling envelope."""
    seconds = 0.35
    raw = highpass(lowpass(noise(rng, seconds), 1800.0), 300.0)
    out = []
    for i, s in enumerate(raw):
        t = i / seconds / RATE
        out.append(s * math.sin(math.pi * t) ** 2)
    return normalize(out, 0.6)


def axe_hit(rng):
    """Dull impact: short noise burst over a low decaying tone."""
    seconds = 0.3
    raw = lowpass(noise(rng, seconds), 1400.0)
    out = []
    for i, s in enumerate(raw):
        t = i / RATE
        tone = math.sin(2.0 * math.pi * 115.0 * t) * math.exp(-t * 22.0)
        out.append(s * math.exp(-t * 35.0) * 1.4 + tone)
    return normalize(out, 0.85)


def ammo_pickup(rng):
    """Two quick metallic clicks."""
    seconds = 0.28
    out = [0.0] * int(RATE * seconds)
    for start, freq in ((0.0, 1900.0), (0.09, 2600.0)):
        offset = int(start * RATE)
        for i in range(int(0.12 * RATE)):
            t = i / RATE
            ring = math.sin(2.0 * math.pi * freq * t) + 0.5 * math.sin(2.0 * math.pi * freq * 2.7 * t)
            out[offset + i] += (ring + rng.uniform(-0.3, 0.3)) * math.exp(-t * 60.0)
    return normalize(out, 0.55)


def silence(seconds):
    return [0.0] * int(RATE * seconds)


def mix_at(out, samples, start_seconds, gain=1.0):
    """Adds `samples` into `out` starting at `start_seconds` (grows `out` if needed)."""
    offset = int(start_seconds * RATE)
    if offset + len(samples) > len(out):
        out.extend([0.0] * (offset + len(samples) - len(out)))
    for i, v in enumerate(samples):
        out[offset + i] += v * gain
    return out


def click(rng, freq, seconds=0.06, decay=90.0, grit=0.4):
    out = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        ring = math.sin(2.0 * math.pi * freq * t) + 0.4 * math.sin(2.0 * math.pi * freq * 2.3 * t)
        out.append((ring + rng.uniform(-grit, grit)) * math.exp(-t * decay))
    return out


def slide(rng, seconds, low, high):
    """Metal-on-metal slide: band-passed noise with a short swell."""
    raw = highpass(lowpass(noise(rng, seconds), high), low)
    return [v * math.sin(math.pi * i / len(raw)) for i, v in enumerate(raw)]


def tone(freq, seconds, decay=3.0, harmonics=(1.0, 0.5, 0.25), vibrato=0.0):
    out = []
    for i in range(int(RATE * seconds)):
        t = i / RATE
        f = freq * (1.0 + vibrato * math.sin(2.0 * math.pi * 5.5 * t))
        v = sum(a * math.sin(2.0 * math.pi * f * (n + 1) * t) for n, a in enumerate(harmonics))
        attack = min(t / 0.015, 1.0)
        out.append(v * attack * math.exp(-t * decay))
    return out


def growl(rng, seconds, base, wobble, rough=0.6):
    """Throat-like growl: low pulse train with jitter through a vowel-ish low-pass."""
    out, phase = [], 0.0
    for i in range(int(RATE * seconds)):
        t = i / RATE
        f = base * (1.0 + wobble * math.sin(2.0 * math.pi * 3.1 * t) + rng.uniform(-0.05, 0.05))
        phase += f / RATE
        pulse = 1.0 if (phase % 1.0) < 0.18 else -0.2
        out.append(pulse + rng.uniform(-rough, rough))
    out = lowpass(lowpass(out, 900.0), 1300.0)
    n = len(out)
    return [v * math.sin(math.pi * i / n) ** 0.6 for i, v in enumerate(out)]


def shotgun_reload(rng):
    """Two shells pushed in, then the pump rack back and forward (fits the 2.5 s reload)."""
    out = silence(2.4)
    for start in (0.25, 0.85):
        mix_at(out, click(rng, 1400.0, 0.08, 70.0), start, 0.7)
        mix_at(out, slide(rng, 0.12, 900.0, 4000.0), start + 0.03, 0.4)
    mix_at(out, slide(rng, 0.16, 600.0, 3500.0), 1.6, 0.9)
    mix_at(out, click(rng, 900.0, 0.07, 60.0, 0.6), 1.76, 0.9)
    mix_at(out, slide(rng, 0.14, 600.0, 3500.0), 1.95, 0.9)
    mix_at(out, click(rng, 1100.0, 0.08, 55.0, 0.6), 2.09, 1.0)
    return normalize(out, 0.7)


def dry_fire(rng):
    return normalize(click(rng, 2200.0, 0.08, 80.0, 0.5), 0.5)


def weapon_switch(rng):
    out = slide(rng, 0.22, 400.0, 2500.0)
    mix_at(out, click(rng, 1600.0, 0.05, 90.0), 0.18, 0.8)
    return normalize(out, 0.45)


def crate_pickup(rng):
    """Hollow wooden knock."""
    out = []
    raw = lowpass(noise(rng, 0.25), 900.0)
    for i, v in enumerate(raw):
        t = i / RATE
        out.append(v * math.exp(-t * 30.0) + 0.8 * math.sin(2.0 * math.pi * 190.0 * t) * math.exp(-t * 25.0))
    return normalize(out, 0.6)


def crate_drop(rng):
    out = crate_pickup(rng)
    mix_at(out, [v * 0.6 for v in crate_pickup(rng)], 0.12)
    return normalize(out, 0.65)


def eating(rng):
    """A few soft crunches."""
    out = silence(0.9)
    for start in (0.0, 0.28, 0.55):
        burst = highpass(lowpass(noise(rng, 0.14), 3500.0), 500.0)
        mix_at(out, [v * math.exp(-i / RATE * 25.0) for i, v in enumerate(burst)], start + rng.uniform(0.0, 0.05))
    return normalize(out, 0.55)


def fence_hit(rng):
    """Metal mesh rattle and clang."""
    out = []
    raw = highpass(noise(rng, 0.5), 1500.0)
    for i, v in enumerate(raw):
        t = i / RATE
        ring = sum(math.sin(2.0 * math.pi * f * t) for f in (430.0, 1170.0, 2210.0)) / 3.0
        out.append(v * math.exp(-t * 18.0) * 0.6 + ring * math.exp(-t * 9.0))
    return normalize(out, 0.7)


def fence_break(rng):
    out = silence(1.4)
    for k in range(5):
        mix_at(out, fence_hit(rng), k * 0.12 + rng.uniform(0.0, 0.05), 0.8 - k * 0.1)
    crash = lowpass(noise(rng, 1.2), 2500.0)
    mix_at(out, [v * math.exp(-i / RATE * 3.5) for i, v in enumerate(crash)], 0.05, 0.9)
    return normalize(out, 0.85)


def zombie_attack(rng):
    return normalize(growl(rng, 0.5, 140.0, 0.4, 0.9), 0.75)


def zombie_death(rng):
    out = growl(rng, 0.9, 110.0, 0.3)
    out = [v * (1.0 - i / len(out)) for i, v in enumerate(out)]
    thud = [math.sin(2.0 * math.pi * 70.0 * i / RATE) * math.exp(-i / RATE * 18.0) for i in range(int(0.3 * RATE))]
    mix_at(out, thud, 0.75, 0.9)
    return normalize(out, 0.75)


def player_hurt(rng):
    """Body hit: low thud plus a short muffled burst."""
    out = []
    raw = lowpass(noise(rng, 0.3), 700.0)
    for i, v in enumerate(raw):
        t = i / RATE
        out.append(v * math.exp(-t * 25.0) + math.sin(2.0 * math.pi * (95.0 - 40.0 * t) * t) * math.exp(-t * 14.0))
    return normalize(out, 0.75)


def wave_horn(rng):
    """Two low brass-like blasts announcing a wave."""
    out = silence(2.2)
    horn = tone(110.0, 0.9, 1.2, (1.0, 0.8, 0.6, 0.4, 0.2), 0.01)
    mix_at(out, horn, 0.0)
    mix_at(out, tone(110.0, 1.2, 1.0, (1.0, 0.8, 0.6, 0.4, 0.2), 0.01), 0.95)
    return normalize(lowpass(out, 1800.0), 0.7)


def break_chime(rng):
    out = silence(1.2)
    for k, f in enumerate((660.0, 880.0)):
        mix_at(out, tone(f, 0.9, 4.0, (1.0, 0.3)), k * 0.18)
    return normalize(out, 0.5)


def victory(rng):
    out = silence(2.0)
    for k, f in enumerate((523.25, 659.25, 783.99, 1046.5)):
        mix_at(out, tone(f, 1.2 if k == 3 else 0.5, 2.5, (1.0, 0.4, 0.2)), k * 0.16)
    return normalize(out, 0.6)


def defeat(rng):
    out = silence(2.4)
    for k, f in enumerate((392.0, 349.23, 311.13, 261.63)):
        mix_at(out, tone(f, 1.4 if k == 3 else 0.6, 2.0, (1.0, 0.5, 0.3)), k * 0.3)
    return normalize(lowpass(out, 2500.0), 0.6)


def animal_cry(rng):
    """Trumpet-like call used when an animal escapes or dies."""
    out = []
    for i in range(int(RATE * 1.0)):
        t = i / RATE
        f = 260.0 + 180.0 * math.sin(math.pi * min(t / 0.6, 1.0))
        v = sum(a * math.sin(2.0 * math.pi * f * (n + 1) * t) for n, a in enumerate((1.0, 0.7, 0.5, 0.3)))
        out.append(v * math.sin(math.pi * t / 1.0) + rng.uniform(-0.1, 0.1))
    return normalize(lowpass(out, 2200.0), 0.6)


def main():
    rng = random.Random(1729)
    write("shotgun_fire", shotgun_fire(rng))
    write("axe_swing", axe_swing(rng))
    write("axe_hit", axe_hit(rng))
    write("ammo_pickup", ammo_pickup(rng))
    for name, func in (
        ("shotgun_reload", shotgun_reload), ("dry_fire", dry_fire), ("weapon_switch", weapon_switch),
        ("crate_pickup", crate_pickup), ("crate_drop", crate_drop), ("eating", eating),
        ("fence_hit", fence_hit), ("fence_break", fence_break), ("zombie_attack", zombie_attack),
        ("zombie_death", zombie_death), ("player_hurt", player_hurt),
        ("wave_horn", wave_horn), ("break_chime", break_chime), ("victory", victory),
        ("defeat", defeat), ("animal_cry", animal_cry),
    ):
        write(name, func(rng))


if __name__ == "__main__":
    main()

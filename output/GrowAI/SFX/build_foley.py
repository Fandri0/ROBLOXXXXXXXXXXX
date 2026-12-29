"""Build the 17 one-second Garden Foley slots from the original recordings."""
import argparse
import array
import math
from pathlib import Path
import subprocess
import sys
import wave

RATE = 48000
SOURCES = Path(__file__).resolve().parent / "Sources"
# Source and trim points in seconds.
CUTS = {
    "key": ("Hardware", 0.181, 0.43),
    "spring": ("Hardware", 1.437, 1.58),
    "latch": ("Hardware", 2.775, 3.072),
    "lock": ("Hardware", 4.337, 4.62),
    "metal": ("Hardware", 5.915, 6.32),
    "air": ("Air", 0.15, 0.45),
    "rush": ("Air", 2, 2.38),
    "swish": ("Air", 4.24, 4.69),
    "box": ("Impact", 0.12, 0.54),
    "bolt": ("Impact", 1.877, 2.24),
    "pad": ("Impact", 3.806, 4.17),
    "drop": ("Glass", 0, 0.245),
    "ting": ("Glass", 1.482, 1.727),
    "ripple": ("Glass", 3.219, 3.64),
    "spark": ("Glass", 5.29, 5.99),
}


def clip(key, speed=1, db=0, delay=0, lowpass=11500):
    name, start, end = CUTS[key]
    filters = (
        f"atrim=start={start}:end={end},asetpts=PTS-STARTPTS,"
        f"asetrate={round(RATE * speed)},aresample={RATE},"
        f"highpass=f=52,lowpass=f={lowpass}"
    )
    raw = subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", str(SOURCES / f"{name}.wav"),
        "-af", filters, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-",
    ])
    samples = array.array("f", raw)
    if sys.byteorder == "big":
        samples.byteswap()
    scale = 10 ** (db / 20) / max(map(abs, samples))
    # Short fades at both trim points avoid clicks.
    return [0] * round(delay * RATE) + [
        v * scale * min(1, i / 96, (len(samples) - i - 1) / 1650)
        for i, v in enumerate(samples)
    ]


def mix(name, *layers):
    slot = [0.0] * RATE
    # Leave 20 ms before the attack and at least 40 ms before the next slot.
    for layer in layers:
        if len(layer) + 960 > 0.96 * RATE:
            raise ValueError(f"{name} exceeds its playback region")
        for i, sample in enumerate(layer):
            slot[i + 960] += sample
    # Match the loudest 60 ms while preserving headroom for transients.
    window = 2880
    rms = max(
        math.sqrt(sum(v * v for v in slot[i:i + window]) / window)
        for i in range(0, RATE - window, 240)
    )
    gain = min(0.76 / max(map(abs, slot)), 0.148 / rms)
    pcm = array.array("h", (round(v * gain * 32767) for v in slot))
    if sys.byteorder == "big":
        pcm.byteswap()
    return name, pcm.tobytes()


def effects():
    # Keep this order in sync with the offsets in GardenSFX.luau.
    yield mix("Menu", clip('spring', 0.83, 0, 0, 6500), clip('drop', 1.18, -10, 0.014, 3600))
    yield mix("Equip", clip('metal', 1.22), clip('pad', 1.55, -4, 0.09, 2200))
    yield mix("Place", clip('pad', 1.2), clip('lock', 1.16, -3, 0.018), clip('drop', 0.89, -9, 0.08))
    yield mix("Store", clip('latch', 1.2), clip('rush', 1.38, -8, 0, 3300))
    yield mix("Purchase", clip('key', 1.12, -2), clip('ting', 0.9, 0, 0.135, 6300), clip('drop', 1.33, -4, 0.107))
    yield mix("Income", clip('pad', 1.14, -3), clip('ripple', 1, 0, 0.043, 6300))
    yield mix("Pair", clip('lock', 1.18, -3), clip('ripple', 0.83, 0, 0.039, 5700), clip('spark', 1.53, -10, 0.21, 7300))
    yield mix("Throw", clip('rush', 1.14), clip('air', 0.89, -8, 0.013, 6700))
    yield mix("Perfect", clip('rush', 0.84), clip('swish', 0.85, -6, 0.026, 7200), clip('bolt', 1.19, -10, 0.081, 1300))
    yield mix("Land", clip('bolt', 1.04), clip('lock', 1.13, -9, 0.003, 5300))
    yield mix("Heavy", clip('box', 0.86), clip('metal', 1.25, -6, 0.015), clip('bolt', 1.19, -10, 0.091, 4800))
    yield mix("Power", clip('spring', 1.06, -6), clip('drop', 1.16, 0, 0.008), clip('ting', 0.78, -5, 0.075, 4200))
    yield mix("Overclock", clip('rush', 1.34, -5), clip('ripple', 1.11, 0, 0.038, 6100), clip('latch', 1.36, -6, 0.022))
    yield mix("OnTarget", clip('ting', 0.78, 0, 0.004, 5200), clip('drop', 1.01, -3, 0.021))
    yield mix("Discovery", clip('rush', 1.12, -9), clip('ripple', 0.92, 0, 0.02, 6400), clip('spark', 1.15, -7, 0.145, 6800))
    yield mix("Rare", clip('rush', 0.7, -7), clip('ting', 0.74, -4, 0.039, 5200), clip('drop', 0.85, -1, 0.064), clip('spark', 0.94, -2, 0.12, 7600))
    yield mix("Duplicate", clip('drop', 0.89), clip('spring', 0.72, -9, 0, 3500))


def write_wav(path, frames):
    with wave.open(str(path), "wb") as file:
        file.setparams((1, 2, RATE, 0, "NONE", "NONE"))
        file.writeframes(frames)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Destination for WAV files")
    args = parser.parse_args()
    args.directory.mkdir(parents=True, exist_ok=True)
    bank = list(effects())
    for name, frames in bank:
        write_wav(args.directory / f"{name}.wav", frames)
    write_wav(args.directory / "Garden-Foley.wav", b"".join(frames for _, frames in bank))

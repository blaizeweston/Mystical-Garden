"""Project-authored procedural Hollow Matriarch scream, no external samples.

Run from any directory to regenerate the mono prototype cue next to other
combat cue assets. Deterministic synthesis, deliberately peak-limited; the
existing SFX mixer supplies final gain and range.
"""
from pathlib import Path
import math
import random
import struct
import wave

RATE = 24000
DURATION = 1.8
DESTINATION = Path(__file__).resolve().parent.parent / "cues" / "matriarch_scream.wav"

def render():
    rng = random.Random(220334)
    phase = 0.0
    low = 0.0
    body = []
    for i in range(round(RATE * DURATION)):
        t = i / RATE
        n = t / DURATION
        # A creaking rising glissando and an unstable, non-human hollow cry.
        f = 240 + 610 * math.sin(math.pi * min(1.0, n * 1.14)) ** 1.5
        f += 35 * math.sin(2 * math.pi * 6.7 * t) + 14 * math.sin(2 * math.pi * 17.0 * t)
        phase += 2 * math.pi * f / RATE
        roughness = 0.32 * math.sin(2 * math.pi * 43.0 * t + 0.2 * math.sin(phase))
        tone = (
            0.48 * math.sin(phase + roughness)
            + 0.24 * math.sin(2.0 * phase + 0.6)
            + 0.13 * math.sin(3.0 * phase + 0.45 * math.sin(phase / 3.0))
            + 0.08 * math.sin(phase * 1.49)
        )
        noise = rng.uniform(-1.0, 1.0)
        low += 0.07 * (noise - low)
        scrape = (noise - low) * (0.10 + 0.09 * math.sin(2 * math.pi * 21 * t) ** 2)
        attack = min(1.0, t / 0.16)
        decay = max(0.0, min(1.0, (DURATION - t) / 0.54))
        envelope = attack * decay * (0.52 + 0.48 * math.sin(math.pi * n) ** 0.7)
        body.append(math.tanh((tone + scrape) * 1.25) * envelope)
    peak = max(abs(value) for value in body)
    return b"".join(struct.pack("<h", round(value / peak * 0.42 * 32767)) for value in body)

if __name__ == "__main__":
    with wave.open(str(DESTINATION), "wb") as stream:
        stream.setnchannels(1)
        stream.setsampwidth(2)
        stream.setframerate(RATE)
        stream.writeframes(render())

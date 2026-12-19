"""Render four paired-string mandolin notes for the picnic table."""
from pathlib import Path
import wave

import numpy as np


def pluck(frequency, index):
    rate = 44100
    t = np.arange(rate) / rate
    rng = np.random.default_rng(1887 + index)
    dry = np.zeros_like(t)
    for detune, offset in [(0.999, 0), (1.001, 2.08 / frequency)]:
        age = np.maximum(0, t - offset)
        tone = np.zeros_like(age)
        for n in range(1, 22):
            pitch = n * frequency * detune * np.sqrt(1 + 0.000013 * n**2)
            weight = np.sin(n * np.pi * 0.23) * n**-1.19
            tone += weight * np.sin(2 * np.pi * pitch * age) * np.exp(-(4.8 + n * 0.87) * age)
        pick = rng.normal(size=t.size) * 0.06 * np.exp(-age * 165)
        dry += (tone + pick) * (1 - np.exp(-age * 1400))
    signal = dry.copy()
    for delay, gain in [(0.028, 0.13), (0.051, -0.094), (0.087, 0.063), (0.123, 0.035)]:
        frames = int(delay * rate)
        signal[frames:] += gain * dry[:-frames]
    signal *= np.clip((1 - t) * 10, 0, 1)
    signal *= 0.48 / np.max(np.abs(signal))
    with wave.open(str(Path("audio") / f"mandolin{index}.wav"), "wb") as out:
        out.setparams((1, 2, rate, 0, "NONE", ""))
        out.writeframes((signal * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for i, midi in enumerate([62, 66, 69, 71]):
        pluck(440 * 2 ** ((midi - 69) / 12), i)

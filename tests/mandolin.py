"""Render mandolin notes and fingerpicked guitar accompaniment for the picnic table."""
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


def guitar(low, high, index):
    """A thumb stroke followed by a softer treble string on the right."""
    rate = 44100
    t = np.arange(round(1.25 * rate)) / rate
    rng = np.random.default_rng(18870 + index)
    dry = np.zeros_like(t)
    for midi, offset, level in [(low, 0.009, 1.), (high, 0.058, .74)]:
        age = np.maximum(t - offset, 0.)
        freq = 440 * 2 ** ((midi - 69) / 12)
        string = np.zeros_like(t)
        for n in range(1, 16):
            pitch = freq * n * np.sqrt(1 + .000026 * n**2)
            weight = np.sin(.19 * np.pi * n) * n**-1.48
            string += weight * np.sin(2 * np.pi * pitch * age) * np.exp(-(3.3 + .66 * n) * age)
        string += rng.normal(size=t.size) * .025 * np.exp(-age * 148)
        dry += level * string * (1 - np.exp(-age * 715))
    # Short, uneven reflections keep the melody centered in front.
    stereo = np.column_stack((dry * .69, dry))
    for channel, delay, gain in [(0, .021, .16), (1, .038, .11), (0, .073, -.08)]:
        frames = int(delay * rate)
        stereo[frames:, channel] += gain * dry[:-frames]
    stereo *= np.clip((1.25 - t) * 10, 0, 1)[:, None]
    stereo *= .48 / np.max(np.abs(stereo))
    with wave.open(str(Path("audio") / f"guitar{index}.wav"), "wb") as out:
        out.setparams((2, 2, rate, 0, "NONE", ""))
        out.writeframes((stereo * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    for i, midi in enumerate([62, 66, 69, 71]):
        pluck(440 * 2 ** ((midi - 69) / 12), i)
    for i, chord in enumerate([(50, 57), (50, 54), (47, 54)]):
        guitar(*chord, i)

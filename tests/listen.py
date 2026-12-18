"""Check the stereo mix captured by Godot Movie Maker under Xvfb."""
from array import array
from math import log10
import subprocess

audio = array("h", subprocess.check_output([
    "ffmpeg", "-loglevel", "error", "-i", "build/listen.avi", "-vn",
    "-ar", "24000", "-ac", "2", "-f", "s16le", "-"
]))
assert len(audio) >= 48000*9.9


def energy(start, end):
    samples = audio[round(48000*start):round(48000*end)]
    return sum(value*value for value in samples)/len(samples)


near = energy(.25, 2.85)
far = energy(3.25, 5.85)
night = energy(8.25, 8.85)
silent = energy(9.25, 9.95)
print(f"Trestle gain {10*log10(near/far):.1f} dB, muted RMS {silent**.5:.2f}")
assert near > 1.5*far and min(far,night)>100
assert silent < 2
assert max(map(abs,audio))<32000

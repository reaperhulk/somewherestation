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

# The same joint is on the left for one crossing and the right for the next.
def balance(start):
    samples = audio[round(start*48000):round((start+2.6)*48000)]
    left, right = (sum(x*x for x in samples[i::2]) for i in (0,1))
    return 10*log10(left/right)


assert len(audio) >= 48000*18.9
left, right = balance(10.1), balance(13.1)
print(f"Bridge pan {left:+.1f} / {right:+.1f} dB")
assert left>2 and right< -2
assert energy(16.25,16.9)>100 and energy(17.35,18.9)<2

assert len(audio) >= 48000*27.9
left, right = balance(19.1), balance(22.1)
trim = 10*log10(energy(22.1,24.9)/energy(19.1,21.9))
print(f"Clock pan {left:+.1f} / {right:+.1f} dB, Quiet {trim:+.1f} dB")
assert left>2 and right< -2 and -8<trim< -6
for start in (19.25,19.85,20.45):
    assert energy(start,start+.25)>2*energy(start-.18,start-.03)
assert energy(25.27,25.43)>100 and energy(26,27.9)<2

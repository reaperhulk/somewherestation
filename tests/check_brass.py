"""Check the encoded waltzes against the animated dock chimes from the project root."""
from itertools import permutations
import subprocess
import numpy as np

for a, b, c in permutations("012"):
    path = f"audio/brass_{a}{b}{c}.ogg"
    pcm = subprocess.check_output(["ffmpeg", "-loglevel", "error", "-i", path, "-f", "f32le", "-"])
    stereo = np.frombuffer(pcm, "<f4").reshape(-1, 2)
    assert stereo.shape == (20 * 32000, 2) and abs(stereo).max() < .94
    mono = stereo.mean(axis=1)
    heard = ""
    # Measure each attack over 200 ms. The two slightly detuned tube
    # modes share a six-Hz search radius around each nominal pitch.
    for beat in [1, 2, 3, 7, 8, 9, 19, 20, 21, 31, 32, 33]:
        first = round(beat * .52 * 32000)
        clip = mono[first:first + 6400]
        spectrum = abs(np.fft.rfft(clip * np.hanning(len(clip)), 32000))
        strengths = [max(spectrum[k-6:k+7]) for k in [587, 880, 1175]]
        heard += str(np.argmax(strengths))
    print(path, round(20*np.log10(abs(stereo).max()), 1), "dB peak", heard)
    assert heard == a+b+c + b+c+a + c+b+a + a+b+c

"""Nine Little Windows. A swung bar per first journey, then the home chord."""
from pathlib import Path
import subprocess
import wave
import numpy as np
import instruments as band

band.RATE = 24000
band.SIZE = 2 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# C major to G7 on the last two beats, with a little space before
# the next downbeat. Each route can answer any of the other eight.
voices = ["guitar", "cornet", "flute", "reed", "hammer",
          "reed", "flute", "guitar", "hammer", "reed"]
bars = [
    [(0, 60), (1, 64), (2, 67), (3, 69), (4, 67), (6, 62), (7, 59)],
    [(0, 64), (2, 67), (3, 72), (5, 71), (6, 67)],
    [(0, 76), (1, 74), (2, 72), (4, 71), (5, 69), (6, 67)],
    [(0, 67), (2, 64), (3, 60), (4, 62), (6, 65), (7, 62)],
    [(0, 72), (1, 67), (2, 76), (3, 72), (4, 74), (5, 71), (6, 67)],
    [(0, 64), (1, 67), (2, 69), (4, 71), (6, 74)],
    [(0, 72), (2, 76), (3, 79), (4, 77), (5, 74), (6, 71)],
    [(0, 67), (1, 64), (2, 60), (3, 64), (4, 62), (5, 59), (6, 55)],
    [(0, 69), (1, 72), (2, 76), (3, 79), (4, 74), (6, 71), (7, 67)],
    [(0, 64), (1, 62), (2, 60)],
]


def beat(tick):
    return tick * .25 + (tick % 2) * .048


parts = []
for i, notes in enumerate(bars):
    band.mix.fill(0)
    closing = i == 9
    # Thumb on the bass, fingers crossing on the offbeats.
    for tick, key in enumerate([36, 55, 52, 60, 43, 53, 50, 59]):
        if closing and tick >= 4:
            break
        gain = [.43, .103, .16, .122][tick % 4]
        band.play(.022+beat(tick), key, .71 if not tick % 4 else .31,
                  gain, -.28, "guitar")
    for j, (tick, key) in enumerate(notes):
        end = notes[j+1][0] if j+1 < len(notes) else (7 if closing else 8)
        at = .035 + beat(tick)
        length = beat(end) - beat(tick) - (.09 if end == 8 else .045)
        voice = voices[i]
        if voice == "cornet":
            band.cornet(at, key, min(length, .205), .21, .103)
        else:
            volume = {"guitar": .43, "reed": .121, "flute": .143, "hammer": .25}[voice]
            band.play(at, key, length, volume, .2, voice)
    if closing:
        for j, key in enumerate([36, 48, 55, 60, 64, 67, 72]):
            band.play(.52+.064*j, key, .94, .23, .07, "hammer" if j>3 else "guitar")
        band.play(.54, 72, .89, .09, -.13, "flute")
    else:
        for tick, key in [(0, 79), (4, 74)]:
            band.play(.02+beat(tick), key, .45, .082, -.06, "hammer")
    for delay, volume in [(.032, .14), (.071, .11), (.128, .08), (.235, .055)]:
        n = round(band.RATE * delay)
        band.mix[n:] += band.mix[:-n, ::-1] * volume
    tail = round(band.RATE * (.44 if closing else .093))
    band.mix[-tail:] *= np.linspace(1, 0, tail)[:, None]
    band.mix *= .094 / np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    assert peak < .94, peak
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    parts.append(pcm.tobytes())
    print(i, voices[i], round(peak, 3))

with wave.open("audio/windows.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, 10*band.SIZE, "NONE", ""))
    out.writeframes(b"".join(parts))

# The nine first dates pictured in docs/route-pass.png.
order = [2, 5, 0, 1, 3, 4, 6, 7, 8]
for filename, rides in [("windows.mp3", order), ("crossings.mp3", order[::-1])]:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                    "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                    str(Path("docs")/filename)], check=True,
                   input=b"".join(parts[i] for i in rides+[9]))

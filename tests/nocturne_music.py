"""Post Office Nocturne. Run from the project root with NumPy and ffmpeg."""
import subprocess
import wave
import numpy as np
import instruments as band

# Two bars of 6/8 at dotted quarter = 80. A common G to D7 turnaround
# lets any writer hand the melody to either of the others.
band.RATE = 24000
band.SIZE = 3 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
voices = [("hammer", -.32, .25), ("flute", .29, .12), ("reed", .08, .112)]
lines = [
    [(0, 71, 2), (2, 74, 1), (3, 79, 3), (6, 78, 2), (8, 74, 1), (9, 69, 2)],
    [(0, 74, 1), (1, 76, 1), (2, 74, 1), (3, 71, 2), (5, 67, 1), (6, 69, 3), (9, 72, 2)],
    [(0, 79, 4), (4, 76, 1), (5, 74, 1), (6, 72, 2), (8, 69, 1), (9, 66, 2)],
    [(0, 67, 2), (2, 69, 1), (3, 71, 3), (6, 74, 1), (7, 76, 1), (8, 74, 1), (9, 78, 2)],
    # Three short rests for the picking hand to answer Mr. Bell.
    [(0, 59, 2), (3, 62, 2), (6, 60, 2), (9, 57, 2)],
    [(0, 67, 3), (3, 62, 1), (4, 64, 1), (5, 67, 1), (6, 66, 3), (9, 62, 2)],
    [(0, 71, 2), (2, 69, 1), (3, 67, 6)],
]
parts = []
for i, line in enumerate(lines):
    band.mix.fill(0)
    voice, pan, gain = voices[i//2 if i < 6 else 1]
    for tick, key, width in line:
        band.play(.04+tick/4, key, width/4-.079, gain, pan, voice)
        if i == 6:
            band.play(.062+tick/4, key-12, width/4-.08, .087, .06, "reed")
    for bar, chord in enumerate([(43, 50, 55, 59, 62, 67),
                                 (38, 50, 57, 60, 66, 69) if i < 6 else (43, 50, 55, 59, 62, 67)]):
        for tick, note in enumerate(chord):
            if i == 6 and bar:
                band.play(1.53+tick*.055, note+12, 1., .15, -.32, "hammer")
            else:
                band.play(.022+bar*1.5+tick/4, note, .66, .34 if not tick else .16, -.13, "guitar")
    for seconds, gain in ((.031, .14), (.066, .11), (.108, .09), (.217, .074)):
        delay = round(band.RATE*seconds)
        band.mix[delay:] += band.mix[:-delay, ::-1]*gain
    band.mix[-4800:] *= np.linspace(1, 0, 4800)[:, None]
    band.mix *= .102/np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    assert peak < .94, peak
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    print(i, voice, round(peak, 3))
    parts.append(pcm.tobytes())

with wave.open("audio/nocturne.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, band.SIZE*7, "NONE", ""))
    out.writeframes(b"".join(parts))

# Same completion order as the campaign test.
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                "docs/nocturne.mp3"], check=True,
               input=b"".join(parts[i] for i in [4, 3, 0, 5, 2, 1, 6]))

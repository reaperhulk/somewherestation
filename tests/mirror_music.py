"""Mirror Waltz. Three interchangeable two-bar calls and the crew's reply."""
from pathlib import Path
import subprocess
import wave
import numpy as np
import instruments as band

# 90 bpm in 3/4. Each call walks from D to A7, leaving the next downbeat
# open for any other maker. The fourth phrase settles back on D.
band.RATE = 24000
band.SIZE = 4 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
calls = [
    ("reed", -.28, [(0, 62, 3), (3, 66, 1), (4, 69, 2), (6, 67, 3), (9, 64, 1), (10, 61, 1)]),
    ("flute", .26, [(0, 74, 2), (2, 73, 1), (3, 71, 1), (4, 69, 2), (6, 76, 2), (8, 73, 2), (10, 69, 1)]),
    ("hammer", .08, [(0, 69, 2), (2, 66, 1), (3, 69, 1), (4, 74, 2), (6, 73, 1), (7, 76, 1), (8, 79, 1), (9, 76, 1), (10, 73, 1)]),
    ("reed", -.28, [(0, 66, 3), (3, 64, 1), (4, 62, 1), (5, 61, 1), (6, 62, 4)]),
]
parts = []
for i, (voice, pan, notes) in enumerate(calls):
    band.mix.fill(0)
    for tick, key, width in notes:
        band.play(.038 + tick/3, key, width/3-.07, .29 if voice == "hammer" else .116, pan, voice)
    # Alternating bass and a lightly rolled pair of strings on beats two and three.
    for bar, chord in enumerate([(38, 57, 62, 66), (45, 55, 61, 64) if i < 3 else (38, 54, 57, 62)]):
        band.play(.021 + bar*2, chord[0], 1.31, .37, -.08, "guitar")
        for beat in (1, 2):
            if i == 3 and bar and beat == 2:
                continue
            for j, key in enumerate(chord[1:]):
                band.play(.02 + bar*2 + beat*2/3 + j*.017, key, .44, .156 if beat == 1 else .12, .32, "guitar")
    if i == 3:
        for tick, key in enumerate([74, 69, 66, 67, 69, 73, 74]):
            band.play(.05+tick/3, key, 1.06 if tick == 6 else .26, .092, .24, "flute")
        for j, key in enumerate([50, 57, 62, 66, 69, 74]):
            band.play(2.04+j*.079, key, 1.1, .155, .01, "hammer")
    else:
        # A glassy answer in the empty space above the melody.
        for tick, key in [(0, 81), (6, 76), (9, 81)]:
            band.play(.04+tick/3, key, .69, .098, -pan, "hammer")
    for seconds, gain in ((.032, .16), (.07, .11), (.117, .09), (.214, .062)):
        delay = round(band.RATE*seconds)
        band.mix[delay:] += band.mix[:-delay, ::-1]*gain
    band.mix[-4800:] *= np.linspace(1, 0, 4800)[:, None]
    band.mix *= .103/np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    assert peak < .94, peak
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    print(i, voice, round(peak, 3))
    parts.append(pcm.tobytes())

with wave.open("audio/mirror.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, band.SIZE*4, "NONE", ""))
    out.writeframes(b"".join(parts))

# The arrangement pictured in docs/tender-stars.png.
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                str(Path("docs")/"mirror.mp3")], check=True,
               input=b"".join(parts[i] for i in [1, 0, 2, 3]))

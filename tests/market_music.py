"""Across and Back. Run from the project root with NumPy and FFmpeg."""
import subprocess
import wave
import numpy as np
import instruments as band

# Three-quarter time, 120 bpm. Each stall has its own harmony and player.
# The answer ends on the harmony of the next call. A circular route comes
# home on its starting chord before that town leads the closing cadence.
band.RATE = 24000
band.SIZE = band.RATE * 3
band.mix = np.zeros((band.SIZE, 2))
voices = [("hammer", -.39, .255), ("flute", .35, .132), ("reed", .07, .118)]
chords = [(41, 53, 57, 60), (46, 53, 58, 62), (43, 52, 58, 60)]
calls = [
    [(0, 69, 2), (2, 72, 1), (3, 77, 1), (4, 76, 1), (5, 72, 1)],
    [(0, 74, 3), (3, 72, 1), (4, 70, 2)],
    [(0, 67, 1), (1, 64, 1), (2, 60, 2), (4, 64, 2)],
]
answers = [
    [(0, 69, 1), (1, 67, 1), (2, 65, 2), (4, 72, 1)],
    [(0, 70, 2), (2, 74, 1), (3, 77, 1), (4, 74, 1)],
    [(0, 64, 2), (2, 67, 1), (3, 70, 1), (4, 67, 1)],
]


def melody(town, start, notes, gain=1.):
    voice, pan, level = voices[town]
    for tick, key, length in notes:
        band.play(start + .034 + tick/4, key, length/4-.084, level*gain, pan, voice)


def strings(start, chord, final=False):
    bass, *upper = chord
    band.play(start+.018, bass, .62, .30, -.14, "guitar")
    for beat in ([.04] if final else [.51, 1.01]):
        for j, pitch in enumerate(upper):
            band.play(start+beat+j*(.06 if final else .013), pitch,
                      .76 if final else .17, .137, -.18, "guitar")


parts = []
for rider in range(3):
    for recipient in range(3):
        band.mix.fill(0)
        strings(0, chords[rider])
        if rider == recipient:
            # The diagonal of the table holds three homecomings.
            melody(rider, 0, calls[rider])
            strings(1.5, chords[0], True)
            for i, pitch in enumerate([72, 77, 65]):
                melody(i, 1.5, [(0, pitch, 4)], .7)
        else:
            melody(rider, 0, calls[rider])
            strings(1.5, chords[recipient])
            melody(recipient, 1.5, answers[recipient])
            # A pickup under the reply, played by the third musician.
            third = 3-rider-recipient
            melody(third, 1.5, [(3, chords[recipient][1]+12, 2)], .34)
        for delay, gain in ((.027, .13), (.052, .12), (.096, .08), (.184, .065)):
            n = round(band.RATE*delay)
            band.mix[n:] += band.mix[:-n, ::-1]*gain
        band.mix[-3000:] *= np.linspace(1, 0, 3000)[:, None]
        band.mix *= .105/np.sqrt(np.mean(band.mix**2))
        peak = abs(band.mix).max()
        assert peak < .94, peak
        pcm = np.rint(band.mix*32767).astype("<i2")
        assert not pcm[0].any() and not pcm[-1].any()
        print(rider, recipient, round(peak, 3))
        parts.append(pcm.tobytes())

with wave.open("audio/across_and_back.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, band.SIZE*9, "NONE", ""))
    out.writeframes(b"".join(parts))

# Same handoffs as the ferry campaign test, with Nell leading the coda.
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                "docs/across-and-back.mp3"], check=True,
               input=b"".join(parts[i] for i in [1, 3, 2, 7, 5, 6, 0]))

"""Until the Stars Come Out. Run from the root with NumPy and FFmpeg."""
import subprocess
import wave
import numpy as np
import instruments as band

# G major, 3/4. Six calls on the same turnaround, three players each.
# None lengthens the preceding note for an eighth.
calls = [
    [71, 74, 79, None, 78, 76],
    [74, None, 71, 67, 69, None],
    [79, 78, 76, 74, 72, 69],
    [67, 71, 74, 79, 78, None],
    [74, None, 76, 79, 81, 78],
    [83, 81, 79, None, 74, 72],
    [76, 74, 72, 71, 69, 66],
    [67, None, None, None, None, None],
]
band.RATE = 24000
band.SIZE = band.RATE * 3 // 2
buffer = np.zeros((band.SIZE + band.RATE, 2))
band.mix = buffer
parts = []
for part in range(20):
    buffer.fill(0)
    band.mix = buffer
    group = part//3 if part < 18 else part-12
    bass = [43, 47, 40, 43, 47, 43, 48, 43][group]
    band.play(.016, bass, .43, .39, -.11, "guitar")
    chords = [(55, 62, 71), (54, 60, 69)]
    if group == 6:
        chords[0] = (55, 60, 64)
    if group == 7:
        chords = [(55, 59, 62, 67)]
    for beat, chord in enumerate(chords):
        for j, pitch in enumerate(chord):
            band.play(.512+.5*beat+.013*j, pitch, .48 if group == 7 else .14,
                      .128, -.36, "guitar")
    for tick, key in enumerate(calls[group]):
        if key is None:
            continue
        end = tick+1
        while end < 6 and calls[group][end] is None:
            end += 1
        length = .25*(end-tick)-(.115 if end == 6 else .046)
        at = .022+.25*tick
        for voice in (range(3) if group >= 6 else [part%3]):
            gain = .55 if group >= 6 else 1.
            if voice == 2:
                band.cornet(at, key-12, length, .13, .153*gain)
            else:
                band.play(at, key, length, [.27, .125][voice]*gain,
                          [-.44, .39][voice], ["hammer", "flute"][voice])
    band.mix = buffer[:band.SIZE]
    for delay, gain in ((.039, .17), (.077, .11), (.143, .086), (.223, .061)):
        n = round(band.RATE*delay)
        band.mix[n:] += band.mix[:-n, ::-1]*gain
    band.mix[-2160:] *= np.linspace(1, 0, 2160)[:, None]
    band.mix *= (.079 if group == 7 else .099)/np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    assert peak < .94, peak
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    parts.append(pcm.tobytes())

with wave.open("audio/pennants.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, band.SIZE*len(parts), "NONE", ""))
    out.writeframes(b"".join(parts))

# First visit to each stall as in tests/booking.gd, then the remaining
# commissions in catalogue order. Each group gets one turn on stage.
order = [1, 0, 2, 4, 3, 5, 8, 6, 7, 11, 9, 10, 12, 13, 14, 15, 16, 17, 18, 19]
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                "-ac", "2", "-i", "-", "-b:a", "160k", "-map_metadata", "-1",
                "docs/pennants.mp3"], check=True, input=b"".join(parts[i] for i in order))

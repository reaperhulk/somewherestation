"""Three Seats by Lamplight. Two 6/8 bars for each of nine passengers."""
import subprocess
import wave
import numpy as np
import instruments as band

band.RATE = 24000
band.SIZE = 4 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# D to B minor, G to A7. Each phrase can lead to any other town or
# resolve into the long D chord when the station lamps come on.
phrases = [
    [(0, 62), (2, 66), (3, 69), (5, 71), (6, 67), (9, 64), (10, 61)],
    [(0, 69), (1, 74), (3, 71), (4, 69), (6, 67), (8, 66), (9, 64)],
    [(0, 66), (1, 69), (2, 74), (3, 78), (6, 76), (7, 74), (9, 73), (11, 69)],
    [(0, 69), (2, 66), (3, 62), (6, 59), (7, 62), (8, 67), (9, 64), (11, 61)],
    [(0, 74), (1, 76), (2, 78), (4, 74), (5, 71), (6, 67), (8, 71), (9, 69)],
    [(0, 66), (2, 64), (3, 62), (5, 66), (6, 67), (7, 71), (9, 73), (10, 69)],
    [(0, 62), (1, 66), (2, 69), (3, 71), (5, 74), (6, 71), (9, 69), (10, 64)],
    [(0, 74), (3, 71), (5, 69), (6, 67), (7, 66), (8, 64), (9, 61)],
    [(0, 69), (2, 74), (4, 78), (6, 79), (8, 76), (9, 73), (10, 69)],
]
voices = ["guitar", "flute", "hammer", "reed", "hammer", "guitar", "cornet", "reed", "flute"]
# One response per lamp lighter's town, then the stationmaster's own.
voices += ["guitar", "hammer", "cornet", "flute"]
phrases += [
    [(0, 62), (1, 66), (2, 69), (3, 74), (6, 69), (7, 66), (8, 62)],
    [(0, 74), (2, 69), (3, 71), (5, 73), (6, 74), (7, 78), (8, 81)],
    [(0, 66), (2, 69), (3, 74), (5, 73), (6, 74)],
    [(0, 74), (2, 73), (3, 71), (4, 69), (6, 66), (7, 64), (8, 62)],
]

parts = []
for index, notes in enumerate(phrases):
    band.mix.fill(0)
    final = index >= 9
    chords = [(38, 57, 66), (35, 54, 62), (43, 59, 62), (45, 55, 61)]
    if final:
        chords = [chords[0], (45, 57, 64), (38, 57, 66)]
    for beat, chord in enumerate(chords):
        for j, key in enumerate(chord):
            band.play(beat + .018 + j/3, key, .89 if not j else .39,
                      [.48, .18, .13][j], -.29, "guitar")
        if beat in (0, 2):
            band.play(beat + .061, chord[1]+12, .85, .093, -.48, "hammer")
    if final:
        for k, key in enumerate([50, 57, 62, 66, 69, 74]):
            band.play(2.04 + .09*k, key, 1.02, .19, .03, "hammer" if k>3 else "guitar")
    voice = voices[index]
    for j, (tick, key) in enumerate(notes):
        end = notes[j+1][0] if j+1<len(notes) else (10 if final else 12)
        length = (end-tick)/3 - (.165 if end==12 else .083)
        at = tick/3 + .032
        if voice == "cornet":
            band.cornet(at, key, min(length, .56, 3.74-at), .24, .125)
        else:
            gain = {"guitar": .43, "hammer": .32, "flute": .165, "reed": .135}[voice]
            band.play(at, key, length, gain, .24, voice)
    for delay, gain in [(.028, .17), (.081, .106), (.134, .082), (.241, .053)]:
        n = round(delay*band.RATE)
        band.mix[n:] += band.mix[:-n, ::-1]*gain
    tail = round((.66 if final else .124)*band.RATE)
    band.mix[-tail:] *= np.linspace(1, 0, tail)[:, None]
    band.mix *= .099/np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    print(index, voice, round(peak, 3))
    assert peak < .94
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    parts.append(pcm.tobytes())

with wave.open("audio/three_seats.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, len(parts)*band.SIZE, "NONE", ""))
    out.writeframes(b"".join(parts))

for name, order in [("three-seats", [1, 4, 7, 9]), ("three-seats-reprise", [6, 5, 2, 11])]:
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                    "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                    "docs/"+name+".mp3"], check=True, input=b"".join(parts[i] for i in order))

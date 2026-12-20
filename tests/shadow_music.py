"""Come Home Early. Run python3 tests/shadow_music.py with NumPy and FFmpeg."""
import itertools
import subprocess

import numpy as np
import instruments as band

# Twelve bars in 3/4 at 120. The courier enters after the four-bar
# introduction, with a held flute line or a skipping dulcimer answer.
band.RATE = 24000
band.SIZE = 18 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
chords = [
    (38, 57, 62, 66), (43, 59, 62, 67), (45, 57, 61, 64), (38, 57, 62, 66),
    (47, 59, 62, 66), (43, 59, 62, 67), (40, 55, 59, 64), (45, 55, 61, 64),
    (38, 57, 62, 66), (43, 59, 62, 67), (45, 57, 61, 64), (38, 57, 62, 66),
]
melody = [
    (74, 78, 81), (79, 78, 74), (76, 73, 69), (74, 69, 66),
    (71, 74, 78), (79, 83, 81), (79, 76, 71), (73, 76, 81),
    (81, 78, 74), (71, 74, 79), (76, 73, 69), (74, 74, 74),
]
stems = {}


def encode(name, rms):
    # Keep relative levels in the files so the in-game sum is also the preview.
    for delay, gain in ((.031, .13), (.074, .1), (.134, .07), (.22, .045)):
        n = round(delay * band.RATE)
        band.mix[n:] += gain * band.mix[:-n, ::-1]
    band.mix[-12000:] *= np.linspace(1, 0, 12000)[:, None]
    band.mix[:] *= rms / np.sqrt(np.mean(band.mix**2))
    assert abs(band.mix).max() < .94, (name, abs(band.mix).max())
    path = "audio/shadow_" + name + ".ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(band.RATE),
                    "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3",
                    "-fflags", "+bitexact", path], input=band.mix.astype("<f4").tobytes(), check=True)
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-"])
    stems[name] = np.frombuffer(data, dtype="<f4").reshape(band.mix.shape)
    band.mix.fill(0)


for place in ("orchard", "canyon"):
    for bar, chord in enumerate(chords):
        at = bar * 1.5 + .045
        # Broken chords between the trees, low fifths with an echo at the rim.
        pattern = (0, 2, 1, 3, 2, 1) if place == "orchard" else (0, -1, 3, 2, 1, -1)
        for tick, string in enumerate(pattern):
            if string < 0 or (bar == 11 and tick > 2):
                continue
            band.play(at + tick*.25, chord[string], .78, .31 if not tick else .17, -.28, "guitar")
        if place == "canyon":
            band.play(at+.022, chord[0]+7, .9, .18, .15, "guitar")
            band.play(at+.74, chord[3], .58, .093, .63, "hammer")
        if bar < 4:
            for i, note in enumerate(melody[bar]):
                band.play(at+.5*i, note-12, .43, .22, .35, "guitar")
    encode(place, .068)

for hero in ("owl", "rabbit"):
    for bar in range(4, 12):
        at = bar * 1.5 + .055
        a, b, c = melody[bar]
        if hero == "owl":
            band.play(at, a, 1.09 if bar == 11 else .83, .15, .19, "flute")
            if bar != 11:
                band.play(at+.94, c, .44, .128, .22, "flute")
        else:
            for i, note in enumerate([a, b, c, b, a] if bar != 11 else [a-12, a-5, a]):
                band.play(at+[0, .36, .5, .98, 1.23][i], note, .42, .22 if i%2==0 else .14, .16, "hammer")
    encode(hero, .063)

# The children shake loose type in a tin, or play a notched reed.
for bar, chord in enumerate(chords[:11]):
    for hit in range(12):
        at = 1.5*bar + hit*.125 + band.rng.uniform(.016, .093)
        pitch = chord[1+hit%3] + 12
        band.play(at, pitch, .029, .025 if hit%4 else .074, band.rng.uniform(-.7, .7), "hammer")
        t = np.arange(1100)/band.RATE
        noise = band.rng.normal(size=len(t))
        click = np.diff(noise, prepend=0)*np.exp(-180*t)
        start = round(at*band.RATE)
        band.mix[start:start+len(t)] += .013*click[:, None]
encode("rain", .019)

for bar, chord in enumerate(chords[:11]):
    band.play(bar*1.5+.26, chord[1], .84, .11, -.56 if bar%2 else .56, "reed")
    band.play(bar*1.5+.77, chord[2], .61, .09, .38, "flute")
encode("wind", .023)

for trio in itertools.product(("orchard", "canyon"), ("owl", "rabbit"), ("rain", "wind")):
    audio = sum(stems[name] for name in trio)
    peak = abs(audio).max()
    rms = np.sqrt(np.mean(audio**2))
    print(trio, round(float(peak), 3), round(float(rms), 3))
    assert peak < .94 and .08 < rms < .115
    if trio == ("canyon", "rabbit", "rain"):
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(band.RATE),
                        "-ac", "2", "-i", "-", "-b:a", "128k", "-metadata", "title=Come Home Early",
                        "docs/come-home-early.mp3"], check=True, input=audio.astype("<f4").tobytes())

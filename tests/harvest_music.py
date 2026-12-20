"""Rattle of the Pods. Four synchronized parts for the Orchard Flyer."""
import subprocess
from pathlib import Path
import numpy as np
import instruments as band

rate = band.RATE
band.SIZE = round(29.5 * rate)
tracks = np.zeros((4, band.SIZE, 2))
# Answer the old rising third with a descant that moves in the opposite
# direction. The short bars die away before either possible station bell.
chords = {"G": (43, 55, 59, 62), "e": (40, 55, 59, 64),
          "C": (48, 55, 60, 64), "D": (50, 54, 57, 62), "a": (45, 57, 60, 64)}
# Each pair is (cornet, flute). A zero holds the previous note.
bars = [
    ("G", [67, 0, 69, 71, 74, 0], [0, 0, 0, 79, 78, 76]),
    ("e", [71, 0, 67, 64, 0, 0], [76, 74, 71, 79, 0, 76]),
    ("C", [64, 67, 69, 72, 71, 69], [76, 0, 0, 79, 0, 76]),
    ("D", [66], [74]), None,
    ("G", [67, 0, 0, 62, 0, 66], [71, 74, 76, 79, 0, 78]),
    ("C", [67, 0, 64, 60, 0, 64], [76, 79, 81, 79, 0, 76]),
    ("a", [69, 72, 71, 69, 0, 67], [76, 0, 0, 72, 71, 69]),
    ("D", [66, 0, 69, 74, 72, 69], [74, 76, 78, 78, 0, 76]),
    ("G", [67, 0, 71, 74, 0, 0], [79, 78, 76, 71, 74, 76]),
    ("C", [72, 0, 67, 64, 0, 0], [76, 74, 72, 67, 0, 0]),
    ("D", [66], [69]), None,
    ("G", [67, 0, 69, 71, 74, 0], [79, 0, 78, 76, 74, 0]),
    ("D", [69, 71, 72, 69, 0, 66], [78, 0, 76, 74, 72, 69]),
    ("G", [67], [71]),
]


def shake(at, weight, direction):
    # Impacts come in a loose cluster at each reversal. Dry seeds hit
    # first, then the tin wall rings at two inharmonic frequencies.
    rng = band.rng
    for _ in range(15):
        start = round((at + rng.triangular(.0, .036, .149))*rate)
        t = np.arange(round(rate*.070))/rate
        noise = np.diff(rng.normal(size=len(t)+1))*.15*np.exp(-490*t)
        f = rng.uniform(1230, 1350)
        wall = (.29*np.sin(band.TAU*f*t) + .14*np.sin(band.TAU*2.31*f*t))*np.exp(-152*t)
        impact = (noise + wall)*rng.uniform(.38, .94)*weight
        pan = direction*rng.uniform(.18, .53)
        tracks[3, start:start+len(t)] += impact[:, None]*np.sqrt([1-pan, 1+pan])


for bar, phrase in enumerate(bars):
    if not phrase:
        continue
    chord, low, high = phrase
    bass, a, b, c = chords[chord]
    for tick in range(len(low)):
        at = .13 + 1.8*bar + tick*.3
        band.mix = tracks[0]
        if tick in (0, 3):
            band.play(at, bass if not tick else bass+7, .58, .31, -.13, "guitar")
        if tick in (1, 4) or len(low) == 1:
            for j, tone in enumerate([a, b, c]):
                band.play(at+.018*j, tone, 1.52 if bar == 15 else .31, .174, -.21, "guitar")
        if len(low) > 1 or bar == 15:
            shake(at, [1, .53, .68, .96, .5, .65][tick], (-1)**tick)
        for k, line in enumerate([low, high], 1):
            if not line[tick]:
                continue
            gap = next((j-tick for j in range(tick+1, len(line)) if line[j]), len(line)-tick)
            length = .3*gap-.073 if len(line)>1 else (1.56 if bar==15 else .54)
            band.mix = tracks[k]
            if k==1:
                band.cornet(at+.022, line[tick], length, -.38, .145)
            else:
                band.play(at+.039, line[tick], length, .152, .41, "flute")

# Balance by part and check every combination after Vorbis decoding.
# Keep the playback gains fixed so adding a player never ducks the others.
decoded = []
for name, stem, rms in zip(["guitar", "cornet", "flute", "tin"], tracks, [.076, .062, .056, .018]):
    for seconds, gain in ((.047, .17), (.091, .085), (.172, .069)):
        delay = round(seconds*rate)
        stem[delay:] += stem[:-delay, ::-1]*gain
    t = np.arange(band.SIZE)/rate
    stem *= (np.minimum(1, t/1.4)*np.minimum(1, (29.5-t)/.8))[:, None]
    stem *= rms/np.sqrt(np.mean(stem**2))
    path = Path("audio") / ("harvest_"+name+".ogg")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(rate),
                    "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    "-fflags", "+bitexact", str(path)], input=stem.astype("<f4").tobytes(), check=True)
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-"])
    stream = np.frombuffer(data, "<f4").reshape(-1, 2)
    assert len(stream)==band.SIZE and abs(np.sqrt(np.mean(stream**2))-rms)<.005
    decoded.append(stream)
for mask in range(1, 16):
    mix = sum(stem for i, stem in enumerate(decoded) if mask & (1 << i))
    print(mask, "peak", abs(mix).max())
    assert abs(mix).max()<.95
    for start, end in [(7.45, 8.6), (21., 22.5)]:
        assert abs(mix[round(start*rate):round(end*rate)]).max()<.01

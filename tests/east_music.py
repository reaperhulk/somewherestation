"""The Schoolhouse Run. A guitar two-step with flute and hammered strings."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = 26 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Two eight-bar strains. Let the bridge clatter through a low answer
# in the second strain, then leave space for the school stop bell.
chords = [(43,55,59,62), (48,55,60,64), (43,55,59,62), (38,54,57,62),
          (40,52,55,59), (48,55,60,64), (38,54,57,60), (43,55,59,62)]
tune = [
    [(1,62,1),(2,67,2),(4,71,3),(7,69,1)],
    [(0,67,3),(3,64,1),(4,60,2),(6,64,2)],
    [(0,62,2),(2,59,1),(3,62,1),(4,67,3)],
    [(0,66,4),(5,62,1),(6,64,1),(7,66,1)],
    [(0,67,3),(3,71,1),(4,74,2),(6,71,2)],
    [(0,72,3),(3,71,1),(4,67,3),(7,64,1)],
    [(0,66,2),(2,69,2),(4,62,3),(7,66,1)],
    [(0,67,5)],
    [(0,71,2),(2,74,2),(4,79,3),(7,78,1)],
    [(0,76,3),(3,72,1),(4,67,4)],
    [(0,71,2),(2,69,2),(4,67,2),(6,62,2)],
    [(0,66,3),(3,64,1),(4,62,3)],
    [(2,59,2),(4,64,3)],
    [(0,67,2),(2,64,1),(3,67,1),(4,72,3)],
    [(0,69,2),(2,66,2),(4,62,2),(6,66,2)],
    [(0,67,6)]
]
for bar, phrase in enumerate(tune):
    bass, low, mid, high = chords[bar % 8]
    start = .1 + bar * 1.6
    if bar not in (11, 12):
        band.play(start, bass, .65, .33, -.22, "guitar")
        for tick, key in enumerate([low, mid, high, bass+7, high, mid, low], 1):
            if bar == 15 and tick > 3:
                break
            band.play(start+tick*.2, key, .38, .155, -.38, "guitar")
    if bar in (2, 5, 7, 13, 15):
        band.play(start+.013, mid+12, .58, .17, -.48, "hammer")
        band.play(start+.42, high+12, .7, .14, -.45, "hammer")
    for tick, key, length in phrase:
        hammer = bar in (0, 1, 8, 9, 11, 12)
        band.play(start+.2*tick+.024, key, length*.2-.061,
                  .26 if hammer else .147, .31, "hammer" if hammer else "flute")

# At the school, Ben blows across a cider jug and the class answers on
# mandolin. The jug marks the downbeat. The pick comes up between beats.
backing = band.mix.copy()
band.mix.fill(0)
answers = {2: (71, 74), 3: (69, 66), 5: (76, 72), 6: (69, 66), 7: (71, 67),
           8: (67, 71), 9: (72, 76), 10: (74, 71), 13: (72, 76), 14: (69, 66), 15: (67, 67)}
for bar, notes in answers.items():
    for beat, note in enumerate(notes):
        if bar == 15 and beat:
            break
        # Alternating pick strokes across two slightly detuned strings.
        at = .1 + bar*1.6 + beat*.8 + (.0 if bar == 15 else .4)
        strokes = 6 if bar in (7, 15) and not beat else (3 if beat else 2)
        for i in range(strokes):
            band.play(at + .095*i, note, .19, .096 if i%2 else .125, -.59, "hammer")
mandolin = band.mix.copy()
band.mix.fill(0)


def jug(at, key, duration):
    first = round(at*band.RATE)
    t = np.arange(round((duration+.26)*band.RATE))/band.RATE
    # Air across the lip settles up to pitch as the breath catches.
    hz = 440 * 2**((key-69)/12)
    p = band.TAU*hz*(t+.006*np.exp(-24*t))
    air = band.rng.normal(size=len(t))
    tone = np.sin(p)+.25*np.sin(2*p)+.09*np.sin(3*p)+.021*air*np.exp(-13*t)
    envelope = (1-np.exp(-43*t))*np.exp(-23*np.maximum(t-duration, 0))
    band.mix[first:first+len(t)] += (tone*envelope)[:, None]*[.069, .086]


for bar in range(2, 16):
    if bar in (11, 12):
        continue
    root = chords[bar%8][0]
    start = .1+bar*1.6
    jug(start, root, .84 if bar == 15 else .38)
    if bar not in (7, 15):
        jug(start+.8, root-5 if root > 40 else root+7, .25)
bass = band.mix.copy()


def render(name, parts, bed=backing):
    band.mix[:] = bed + parts
    band.save(name)
    raw = subprocess.check_output(["ffmpeg", "-v", "error", "-i", f"audio/{name}.ogg",
                                   "-f", "f32le", "-"])
    samples = np.frombuffer(raw, dtype="<f4").reshape(-1, 2)
    assert samples.shape == backing.shape and abs(samples).max() < .96
    assert .11 < np.sqrt(np.mean(samples**2)) < .125
    return samples


coach = render("school_coach", mandolin)
freight = render("school_freight", bass)
both = render("schoolhouse", mandolin+bass)
# Compare decoded recordings at matched levels. The whistle and the
# pause for the school bell should sound alike on all three trains.
for solo in (coach, freight):
    intro = 3*band.RATE
    gain = np.sum(both[:intro]*solo[:intro])/np.sum(solo[:intro]**2)
    difference = both - solo * gain
    for start, end, active in [(0, 3, False), (18.8, 20.6, False), (6, 12, True)]:
        rms = np.sqrt(np.mean(difference[round(start*band.RATE):round(end*band.RATE)]**2))
        print(start, end, rms)
        if active:
            assert rms > .019
        else:
            assert rms < .009

# The Seed Tin Reel. Keep Ben's jug and the mandolin's pick strokes in
# step with the porch animation. Two soloists trade four-bar phrases.
reel = [
    [71,74,76,74,71,67,69,71], [72,76,79,76,72,67,64,67],
    [71,69,67,62,59,62,67,71], [69,66,62,66,69,72,71,69],
    [67,71,76,79,78,76,74,71], [72,67,64,67,72,76,74,72],
    [69,74,72,69,66,62,64,66], [67,71,74,71,67,0,0,0],
    [74,71,67,71,74,79,78,74], [76,72,67,64,60,64,67,72],
    [71,74,71,67,62,59,62,67], [], [],
    [64,67,72,76,79,76,72,67], [66,69,74,78,76,74,72,69],
    [67,71,74,79]
]
band.mix.fill(0)
for bar, phrase in enumerate(reel):
    if not phrase:
        continue
    start = .1+bar*1.6
    root, low, mid, high = chords[bar%8]
    for tick, key in enumerate([root, high, low, mid, root+7, mid, low, high][:len(phrase)]):
        band.play(start+tick*.2, key, .41, .24 if tick%4==0 else .13, -.29, "guitar")
        if bar in (0, 15):
            continue
        # A handful of dry beans glances off the tin in short clusters.
        first = round((start+tick*.2-.025)*band.RATE)
        t = np.arange(round(.12*band.RATE))/band.RATE
        grains = band.rng.normal(size=len(t))
        hiss = np.diff(grains, prepend=0)*np.exp(-27*t)*np.minimum(1, t*170)
        band.mix[first:first+len(t)] += (hiss*(.024 if tick%4==2 else .009))[:, None]*[.65,1]
rhythm = band.mix.copy()+bass+mandolin
takes = []
for name, first, second in [("reel_coach","flute","reed"), ("reel_tins","reed","flute")]:
    band.mix[:] = rhythm
    for bar, phrase in enumerate(reel):
        voice = first if bar in (0,1,2,3,8,9,10) else second
        for tick, key in enumerate(phrase):
            if not key:
                continue
            length = .63 if (bar,tick) in ((7,4),(15,3)) else .157
            band.play(.114+bar*1.6+tick*.2, key, length,
                      .148 if voice=="flute" else .12, .24, voice)
    takes.append(render(name, band.mix, bed=0))
for take in takes:
    assert abs(take[round(18.6*band.RATE):round(20.8*band.RATE)]).max() < .003
assert np.sqrt(np.mean((takes[0]-takes[1])**2)) > .04

"""Creek and Spout, a 6/8 ride with a rest at the Cider Flats tank."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = round(36.6*band.RATE)
band.mix = np.zeros((band.SIZE,2))
# D mixolydian. Start each half of the ride on the same picking figure.
chords = {
    "D": (38,45,54,57,62),
    "G": (43,50,55,59,62),
    "C": (36,43,52,55,60),
    "A": (45,52,55,57,61),
    "B": (35,42,50,54,59),
}
# A negative pitch is the little hammered response from across the creek.
bars = [
    ("D", [0,0,-69,-74,0,-76]),
    ("D", [78,0,76,74,0,69]),
    ("G", [71,74,0,79,0,78]),
    ("D", [76,74,0,-69,-66,-62]),
    ("C", [72,0,74,76,0,79]),
    ("G", [83,81,79,74,0,71]),
    ("A", [76,0,73,69,-73,-76]),
    ("D", [74,0,0,0,0,0]),
    (None, []),
    ("D", [0,0,0,-62,-66,-69]),
    ("G", [71,0,74,79,0,81]),
    ("D", [78,76,74,-78,0,-76]),
    ("B", [71,0,69,66,0,71]),
    ("C", [72,76,79,0,76,72]),
    ("A", [73,0,76,81,0,0]),
    ("G", [0,0,0,-71,-74,-79]),
    ("A", [76,78,76,73,0,69]),
    ("D", [74,0,0,0,0,0]),
]
for i, (chord, notes) in enumerate(bars):
    if chord is None:
        continue
    start = 2*i + .065
    for j, degree in enumerate((0,2,4,1,3,2)):
        if i==7 and j>1 or i==9 and j<3 or i==17 and j>3:
            continue
        band.play(start+j/3, chords[chord][degree], .69 if j%3==0 else .38,
                  .30 if j%3==0 else .2, -.31, "guitar")
    for j, pitch in enumerate(notes):
        if not pitch:
            continue
        at = start+j/3
        if pitch<0:
            band.play(at,-pitch,.52,.14,.38,"hammer")
        else:
            span = next((k-j for k in range(j+1,6) if notes[k]),6-j)
            band.play(at,pitch,span*.30,.155,.1,"flute")
    if i in (1,3,5,10,12,14,17):
        band.play(start+.36,chords[chord][4],.8,.091,.42,"hammer")
band.save("flats")


def pluck(at, key, level):
    """Short gut bass with a sliding pitch attack and a woody body resonance."""
    start = round(at*band.RATE)
    t = np.arange(round(.85*band.RATE))/band.RATE
    phase = band.TAU*440*2**((key-69)/12)*(t-.00044*np.exp(-52*t))
    body = np.sin(phase) + .56*np.sin(2*phase)*np.exp(-3*t)
    body += .3*np.sin(3*phase)*np.exp(-6*t) + .21*np.sin(band.TAU*108*t)*np.exp(-23*t)
    tone = body*(1-np.exp(-145*t))*np.exp(-5*t)*np.minimum(1,(.85-t)*40)
    band.mix[start:start+len(t)] += (level*tone)[:, None]


# Barrel Stave. The harmonica anticipates the second bass stroke.
# When both cars call, the flute takes the open spaces in its phrase.
reeds = [
    (0,0,57,62,66,69), (66,0,62,0,57,62),
    (59,62,67,0,0,0), (0,0,69,66,64,62),
    (60,64,67,0,0,0), (59,0,62,67,66,64),
    (61,64,69,0,67,61), (62,0,0,0,0,0),
    (), (0,0,0,57,62,66),
    (67,0,62,59,0,0), (57,62,66,0,0,0),
    (59,0,62,66,0,69), (67,64,60,0,0,0),
    (61,0,64,69,0,0), (67,0,71,0,69,67),
    (64,0,61,57,61,64), (62,0,0,0,0,0),
]
answers = {
    1: (0,0,0,74,76,78), 2: (0,0,0,79,78,74),
    3: (76,74), 4: (0,0,0,72,76,79),
    5: (83,81,79), 6: (0,0,0,76,73,69), 7: (74,),
    10: (0,0,0,71,74,79), 11: (0,0,0,78,76,74),
    12: (71,0,74), 13: (0,0,0,72,76,79),
    14: (0,0,0,81,79,76), 15: (79,0,83,81,0,79),
    16: (76,78,76,73,0,69), 17: (74,),
}
for duet in (False, True):
    band.rng = np.random.default_rng(1901)
    for i, ((chord, _), phrase) in enumerate(zip(bars, reeds, strict=True)):
        if not chord:
            continue
        t = .06+2*i
        root, fifth, low, mid, high = chords[chord]
        for beat in (0, 1):
            if (i in (7,17) and beat) or (i==9 and not beat):
                continue
            pluck(t+beat, fifth-12 if beat else root-12, .205)
            for k, pitch in enumerate((low,mid,high)):
                band.play(t+beat+.32+.015*k, pitch, .21, .135, -.42, "guitar")
            if i not in (7,17):
                band.play(t+beat+.68, mid, .2, .12, -.42, "guitar")
        for j, pitch in enumerate(phrase):
            if pitch:
                length = .94 if i in (7,17) else (.48 if j<5 and not phrase[j+1] else .24)
                band.play(t+j/3,pitch,length,.139,.26,"harmonica")
        if duet:
            for j, pitch in enumerate(answers.get(i, ())):
                if pitch:
                    band.play(t+j/3+.016,pitch,.93 if i in (7,17) else .28,.124,-.21,"flute")
        elif i in (2,4,11,13):
            for k, pitch in enumerate((high,mid,low)):
                band.play(t+1+k/3,pitch,.36,.22,-.42,"guitar")
    band.save("flats_pair" if duet else "flats_goods")

for name in ("flats","flats_goods","flats_pair"):
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",f"audio/{name}.ogg","-f","f32le","-"])
    samples = np.frombuffer(raw,"<f4").reshape(-1,2)
    assert len(samples)==band.SIZE and abs(samples).max()<.96
    assert .105 < np.sqrt(np.mean(samples**2)) < .13
    # Let the last flute reflections die away before the spout opens.
    assert abs(samples[16*band.RATE:19*band.RATE]).max() < .015
    assert abs(samples[round(16.5*band.RATE):19*band.RATE]).max() < .0001

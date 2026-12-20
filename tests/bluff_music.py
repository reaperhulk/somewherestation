"""Five Doors West. A twelve-bar waltz for the Red Bluff train."""
import subprocess
import numpy as np
import instruments as band

beat = .72
band.SIZE = 26 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Root, inner strings, and the three beats of the top line. A rest
# after the approach leaves the dock bell in the foreground.
bars = [
    (43,50,59, (62,59,57)), (38,54,60, (57,None,62)),
    (40,52,59, (64,67,66)), (36,52,55, (64,None,60)),
    (38,54,57, (62,None,None)), (43,50,59, (59,57,55)),
    (36,52,55, (60,64,67)), (43,50,59, (71,None,67)),
    (45,52,60, (69,67,64)), (38,54,60, (66,64,62)),
    (38,54,57, (57,60,57)), (43,50,59, (55,None,None))]
for stage in range(3):
    band.rng = np.random.default_rng(1887)
    for bar, (root, middle, top, tune) in enumerate(bars):
        start = .06 + bar*3*beat
        band.play(start, root, 1.18, .32, -.3, "guitar")
        for tick, key in enumerate(tune):
            at = start + tick*beat
            if tick and bar not in (4,11):
                band.play(at, middle, .53, .15, -.34, "guitar")
                band.play(at+.023, top, .54, .13, -.34, "guitar")
            if key:
                answer = stage and bar in (2,3,6,7,8,9)
                length = 1.21 if tick==0 and not tune[1] else .59
                band.play(at+.03, key, length, .145 if answer else .42, .29,
                          "flute" if answer else "guitar")
            if stage==2 and bar in (1,5,7,9,10) and tick!=1:
                band.play(at+.34, (top if tick else middle)+12, .48, .145, -.55, "hammer")
        if stage==2 and bar in (4,11):
            band.play(start+.08, top+12, 1.45, .18, -.55, "hammer")
    band.save(f"bluff_{stage}")

# One neighbor answers on each route. The whistle has the first bar
# to itself, and every voice rests over the dock bell in bar five.
reed = [(55,59),(54,57),(59,55),(55,52),None,(55,50),
        (52,55),(62,59),(60,57),(57,54),(54,57),(59,55)]
whistle = [(71,74),(72,69),(71,79),(76,72),None,(74,71),
           (72,76),(79,74),(76,72),(74,72),(69,66),(67,74)]
brass = [(55,59),(60,57),(55,59),(60,55),None,(62,59),
         (64,60),(59,62),(60,57),(57,60),(62,54),(55,55)]

for shop in range(5):
    band.rng = np.random.default_rng(1887 + shop)
    for bar, (root, middle, top, _) in enumerate(bars):
        if bar in (0,4):
            continue
        at = .06 + 3*bar*beat
        final = bar == 11
        if shop == 0:
            # Marta traces the line back and forth on a low harmonica.
            low, high = reed[bar]
            band.play(at+.08, low, .97, .16, -.48, "reed")
            band.play(at+1.36, high, .43, .13, -.48, "reed")
        elif shop == 1:
            # Tomas walks a plucked bass up to the next chord.
            band.play(at, root-12, 1.25, .32, -.08, "guitar")
            if not final:
                band.play(at+.97, root-5, .48, .29, -.08, "guitar")
                band.play(at+1.53, bars[bar+1][0]-10, .48, .26, -.08, "guitar")
        elif shop == 2:
            # Ramon cuts short grace notes into a two-note tin whistle call.
            first, last = whistle[bar]
            band.play(at+.26, first-2, .09, .084, -.35, "flute")
            band.play(at+.38, first, .53, .15, -.35, "flute")
            band.play(at+1.1, last if not final else first, .68, .125, -.35, "flute")
        elif shop == 3:
            # Edith picks paired strings, crossing the beat like a page turn.
            for tick, note in enumerate((top, middle, top+7, top, middle+12)):
                if final and tick>=3:
                    break
                band.play(at+.1+tick*.36, note, .65, .22, .53, "hammer")
        else:
            # Elena's cornet holds the long answer until the last beat.
            first, last = brass[bar]
            band.cornet(at+.11, first, 1.42 if final else 1.13, -.24, .12)
            if not final:
                band.cornet(at+1.51, last, .46, -.24, .087)
    band.save(f"door_{shop}")

# Test every route against every backing after Vorbis compression.
def decode(name):
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", "audio/"+name+".ogg",
                                    "-f", "f32le", "-"])
    audio = np.frombuffer(data, dtype="<f4").reshape((-1, 2))
    assert audio.shape == (band.SIZE,2)
    return audio

voices = [decode(f"door_{i}") for i in range(5)]
for voice in voices:
    assert abs(voice[:2*band.RATE]).max() < .001
    assert abs(voice[9*band.RATE:10*band.RATE]).max() < .004
for stage in range(3):
    backing = decode(f"bluff_{stage}")
    for shop, voice in enumerate(voices):
        mix = backing * 10**(-1/20) + voice * 10**(-7/20)
        rms = np.mean(mix**2)**.5
        peak = abs(mix).max()
        print(stage, shop, "peak", peak, "rms", rms)
        assert peak < .97 and .09 < rms < .14

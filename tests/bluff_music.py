"""Five Doors West. A twelve-bar waltz for the Red Bluff train."""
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

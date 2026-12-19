"""Last Light. Three synchronized parts in G, sixteen bars in 2/4."""
import numpy as np
import instruments as band

band.SIZE = 32 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Bass, fifth and two treble strings. Alternate the thumb against the
# treble melody so the guitarist can play alone at the first station.
bars = [
    (43,50,59,62), (47,54,59,62), (48,55,60,64), (43,50,59,62),
    (40,47,59,64), (45,52,60,64), (38,45,60,66), (43,50,59,62),
    (48,55,64,67), (43,50,59,67), (45,52,60,64), (38,45,60,66),
    (40,47,59,64), (48,55,60,64), (38,45,60,66), (43,50,59,67)]
# Half-beat counts. The mouth organ leaves a breath between the calls.
reed = [
    [(1,59,1),(2,62,2)], [(0,66,2),(2,64,1),(3,62,1)],
    [(0,60,2),(2,59,1),(3,57,1)], [(0,55,3)],
    [(1,59,1),(2,64,2)], [(0,60,2),(2,57,1)],
    [(0,54,1),(1,57,1),(2,60,2)], [(0,59,3)],
    [(0,64,2),(2,67,2)], [(0,62,3)],
    [(1,60,1),(2,59,1),(3,57,1)], [(0,54,3)],
    [(0,55,1),(1,59,1),(2,64,2)], [(0,67,2),(2,64,1),(3,60,1)],
    [(0,62,2),(2,54,2)], [(0,55,3)]]
# Short picked replies give way to a tremolo over the last four bars.
answer = [
    (67, None, 71), (None, 69, 71), (None, 67, 64), (62, 64, 67),
    (71, None, 67), (69, 67, 64), (66, None, 69), (67, 71, 74),
    (72, None, 76), (71, 69, 67), (69, None, 72), (69, 66, 62),
    (71, 67, 64), (72, 71, 67), (69, 66, 62), (67, None, None)]


def harmonica(at, key, length):
    first = round(at*band.RATE)
    t = np.arange(round((length+.25)*band.RATE))/band.RATE
    hz = 440*2**((key-69)/12)
    # Scoop up to each reed and let the player's cupped hand soften
    # the upper partials as the note tails off.
    phase = band.TAU*hz*(t+.0017*np.exp(-19*t)+.00019*np.sin(29*t)*np.minimum(1,t*3))
    breath = (1-np.exp(-22*t))*np.exp(-22*np.maximum(0,t-length))
    cup = .6+.28*np.sin(6*t)+.12*np.sin(18*t)
    signal = np.sin(phase)
    for n, gain in enumerate([.43,.29,.13,.092,.047,.03], 2):
        signal += gain*np.sin(phase*n)*cup
    signal += .023*band.rng.normal(size=len(t))*np.exp(-3*t)
    band.mix[first:first+len(t)] += (signal*breath)[:,None]*np.array([.88,1.07])


for part in ("guitar", "harmonica", "mandolin"):
    band.rng = np.random.default_rng(1887)
    for bar, chord in enumerate(bars):
        base = .14+bar*1.94
        if part == "guitar":
            for tick, string in enumerate([0,2,1,3] if bar%2 else [0,3,1,2]):
                if bar==15 and tick>=2:
                    break
                band.play(base+tick*.485, chord[string], 1.21, .34 if tick%2 else .45, -.34, "guitar")
            band.play(base+.049, chord[3], 1.5, .24, -.16, "guitar")
        elif part == "harmonica":
            for tick, key, hold in reed[bar]:
                harmonica(base+tick*.485+.034, key, hold*.485-.07)
        else:
            for i, key in enumerate(answer[bar]):
                if key is None:
                    continue
                at = base+[0, .97, 1.455][i]+.062
                count = (12 if bar==15 else 7) if bar>=12 and i==0 else 1
                for stroke in range(count):
                    band.play(at+stroke*.111, key, .6 if count==1 else .155,
                              .29 if stroke%2 else .39, .46, "hammer")
    if part == "mandolin":
        band.mix[:] = np.tanh(3.4*band.mix)
    band.save("light_"+part)

"""Two local melodies and the duet printed inside Edith's book."""
import numpy as np
import instruments as band

# Eight bars in 2/4. Leave the departure whistle two seconds to itself.
# Both towns play over the same changes in D. The lower tune moves up
# through the sixth bar as the higher tune comes down to meet it.
band.SIZE = 14 * band.RATE
beat = .72
low = [
    [(0,54,1), (1,57,.5), (1.5,59,.5)],
    [(0,59,1.5), (1.5,57,.5)],
    [(0,54,.5), (.5,52,.5), (1,50,1)],
    [(0,52,1), (1,57,1)],
    [(0,55,.75), (.75,57,.25), (1,59,1)],
    [(0,59,.5), (.5,61,.5), (1,62,1)],
    [(0,61,1), (1,57,.5), (1.5,52,.5)],
    [(0,54,1.55)]]
high = [
    [(.5,69,.5), (1,66,1)],
    [(0,67,.5), (.5,71,.5), (1,74,1)],
    [(0,69,1), (1,66,.5), (1.5,64,.5)],
    [(0,64,1.5), (1.5,66,.5)],
    [(0,71,1), (1,67,.5), (1.5,66,.5)],
    [(0,67,1), (1,66,1)],
    [(0,64,.5), (.5,66,.5), (1,64,1)],
    [(0,62,1.55)]]
roots = [(38,45,62), (43,50,62), (38,45,57), (45,52,61),
         (40,47,59), (47,54,62), (45,52,55), (38,45,57)]
for name in ("cottonwood", "silver_bend", "ten_letters"):
    band.mix = np.zeros((band.SIZE, 2))
    band.rng = np.random.default_rng(1887)
    for bar, (bass, fifth, color) in enumerate(roots):
        base = 2.08 + bar*beat*2
        band.play(base, bass, 1.1, .34, -.17, "guitar")
        band.play(base+beat*.5, fifth, .78, .22, -.28, "guitar")
        band.play(base+beat*1.5, color, .53, .17, -.18, "guitar")
        if name != "silver_bend":
            for t, note, hold in low[bar]:
                band.play(base+t*beat+.022, note, hold*beat*.86, .143, -.38, "flute")
        if name != "cottonwood":
            for t, note, hold in high[bar]:
                band.play(base+t*beat+.047, note, hold*beat*.92, .38, .43, "hammer")
    band.save(name)

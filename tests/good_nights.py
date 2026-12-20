"""Three Good Nights. Render from the repository root with python3 tests/good_nights.py."""
from itertools import product
import subprocess

import numpy as np
import instruments as band

# Twelve bars of 6/8 in D. The guitar keeps time through three changes
# of hands. The last two bars recall Window Light's falling third.
D = (50, 57, 62, 66)
G = (43, 50, 59, 62)
A = (45, 52, 57, 61)
Bm = (47, 54, 59, 62)
Em = (40, 52, 55, 59)
chords = [D, G, D, A, Bm, G, Em, A, G, D, A, D]
beat = .29
band.SIZE = 23 * band.RATE
band.mix = np.zeros((band.SIZE, 2))


def note(bar, pulse, key, span, volume, pan, voice):
    band.play(.32 + (6*bar+pulse)*beat, key, span*beat, volume, pan, voice)


def take(quail, calico, doll):
    # Keep the players' timing identical when comparing two variants.
    band.rng = np.random.default_rng(1887)
    for bar, chord in enumerate(chords):
        for i, string in enumerate([0, 1, 2, 3, 2, 1]):
            if bar == 11 and i > 3:
                break
            note(bar, i, chord[string], 2.6, (.30,.16,.18,.22,.17,.14)[i], -.35, "guitar")

    # Rosa's flute circles the moon or gives two quick quail calls.
    for bar, tune in enumerate([(66,69,74), (71,69,67), (66,64,62), (64,61,64)]):
        a, b, c = tune
        phrase = [(0,a,1), (1.3,a,.55), (2,b,.8), (3,c,1.9)] if quail else [
            (0,a,2.7), (3,b,1.67), (5,c,.78)]
        for i, key, span in phrase:
            note(bar, i, key, span, .113, .14, "flute")

    # A long indigo thread under the melody or a red patchwork of
    # alternating high and low hammered notes.
    for bar, (low, high) in enumerate([(59,66), (55,71), (59,67), (57,64)], 4):
        if calico:
            for i, key in enumerate([low, high, low+12, high]):
                note(bar, (0,2,3,4.5)[i], key, 1.8, .19, .37, "hammer")
        else:
            note(bar, 0, low, 5.35, .085, .37, "fiddle")
            note(bar, 3, high, 2.5, .135, .28, "hammer")
        note(bar, .1, high, 2.35, .084, .1, "flute")

    # The doll takes little steps. Tea gets a slow, rising breath.
    for bar, (a, b, c) in enumerate([(67,71,74), (66,69,74), (69,66,64)], 8):
        if doll:
            for i, key in enumerate([c,b,a,b]):
                note(bar, (0,1,3,4)[i], key, 1.5, .21, .31, "hammer")
            note(bar, 0, chords[bar][2], 4.9, .062, .1, "fiddle")
        else:
            note(bar, 0, a, 1.8, .096, .15, "flute")
            note(bar, 2, b, .8, .092, .15, "flute")
            note(bar, 3, c, 2.5, .086, .15, "flute")
    note(11, 0, 62, 5.3, .09, .12, "flute")
    note(11, 1, 66, 4, .112, .4, "hammer")
    note(11, 3, 74, 4, .087, .4, "hammer")

    name = f"good_nights_{quail}{calico}{doll}"
    band.save(name)
    data = subprocess.check_output(["ffmpeg", "-v", "error", "-i", f"audio/{name}.ogg",
                                    "-f", "f32le", "-"])
    pcm = np.frombuffer(data, "<f4").reshape(-1, 2)
    assert len(pcm) == band.SIZE and abs(pcm).max() < .96
    assert abs(pcm[-band.RATE//2:]).max() < .005
    return pcm


if __name__ == "__main__":
    pieces = {key: take(*key) for key in product(range(2), repeat=3)}
    for key, pcm in pieces.items():
        for i in range(3):
            other = list(key)
            other[i] ^= 1
            start = round((.32 + i*24*beat)*band.RATE)
            passage = slice(start, start+5*band.RATE)
            assert np.sqrt(np.mean((pcm[passage]-pieces[tuple(other)][passage])**2)) > .04

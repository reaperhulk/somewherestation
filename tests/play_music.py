"""Three stage scores for the Valley Limited. Run from the project root."""
from itertools import combinations
import subprocess
import numpy as np
import instruments as band

band.SIZE = 39 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Twenty-four measures. The river rocks in six, the owl turns in three
# and the rocking horse skips in two. Leave the platforms to the bells.
chords = {
    "G": (43, 55, 59, 62), "C": (48, 55, 60, 64), "D": (38, 54, 57, 62),
    "e": (40, 52, 55, 59), "a": (45, 52, 57, 60), "B": (47, 54, 59, 63),
    "A": (45, 52, 57, 61), "b": (47, 54, 59, 62),
}
scores = [
    ("GCDGG" "GCDGaDG" "eCDG", "CGDGGCDG",
     [(67, 69, 71, 74, 0, 71), (72, 0, 67, 64, 67, 69), (66, 69, 74, 69, 0, 0)],
     [(72, 71, 69, 67, 0, 64), (62, 67, 71, 74, 0, 71), (69, 66, 62, 0, 0, 0)]),
    ("eaBee" "eaBeaBe" "CaBe", "GaBeeaBe",
     [(71, 67, 64), (69, 0, 72), (71, 63, 66)],
     [(67, 71, 74), (72, 69, 0), (66, 63, 0)]),
    ("DGADD" "DGAAGAD" "bGAD", "GDADDGAD",
     [(66, 69, 74, 66), (67, 71, 67, 62), (64, 61, 69, 0)],
     [(71, 67, 62, 67), (66, 62, 69, 74), (73, 69, 64, 0)]),
]


def prop(show, at, pan, gain):
    # Peas on tin, a breathy owl call, and two hollow halves of a gourd.
    start = round(at * band.RATE)
    t = np.arange(round(.56 * band.RATE)) / band.RATE
    noise = band.rng.normal(size=len(t))
    if show == 0:
        pitch = band.rng.uniform(1200, 2150)
        sound = (.33*noise + np.sin(band.TAU*pitch*t))*np.exp(-48*t)
    elif show == 1:
        phase = band.TAU*(392*t + 1.6*np.exp(-14*t) - 50*t*t)
        sound = (np.sin(phase) + .09*np.sin(2*phase) + .02*noise)*np.sin(np.pi*t/.56)**2
    else:
        pitch = 477 if pan < 0 else 362
        sound = (.22*noise + np.sin(band.TAU*pitch*t) +
                 .48*np.sin(band.TAU*pitch*1.86*t))*np.exp(-31*t)
    sound *= (1-np.exp(-1500*t))*gain
    band.mix[start:start+len(t)] += sound[:, None]*np.sqrt([1-pan, 1+pan])


# Four measures around the platform bell, then a shared cadence.
# Each part has its own rests. The hammer picks up the flute's last
# note across the stop, with a different rhythm for each production.
duets = [
    # Silk river in six. The melody floats above the rippling strings.
    [((74,0,71,69,71,0), (55,62,67,0,62,67)),
     ((72,0,76,74,0,72), (60,67,0,64,67,64)),
     ((69,71,69,66,0,0), (62,0,66,69,66,0)),
     ((0,76,74,72,0,67), (69,64,60,0,64,67)),
     ((66,0,69,72,71,69), (62,69,66,0,62,66))],
    # Two owls. Leave a beat for the second hoot in the fourth bar.
    [((76,71,0), (52,0,67)), ((72,0,69), (57,64,60)),
     ((71,0,0), (59,63,66)), ((0,0,72), (57,64,60)),
     ((71,69,66), (59,63,0))],
    # The wooden horse changes lead after the bell.
    [((69,0,74,73), (62,66,0,69)), ((71,74,0,71), (55,0,62,67)),
     ((73,71,69,0), (57,64,0,61)), ((0,71,74,79), (67,62,59,0)),
     ((76,73,0,69), (57,0,64,61))],
]


def together(show, bar, start, root):
    if bar == 23:
        band.play(start+.12, root+24, 1.24, .139, .4, "flute")
        for n, key in enumerate((root+12, root+19, root+24)):
            band.play(start+.19+.18*n, key, .83, .255, -.43, "hammer")
        return
    high, low = duets[show][bar-16 if bar<19 else bar-18]
    beat = 1.6 / len(high)
    for n, (a, b) in enumerate(zip(high, low)):
        t = start+n*beat
        if a:
            held = n+1<len(high) and not high[n+1]
            band.play(t+.02, a, beat*(1.5 if held else .76), .133, .4, "flute")
        if b:
            band.play(t+.047, b, beat*.87, .32, -.43, "hammer")


def measure(show, town, bar):
    opening, ending, theme, reply = scores[show]
    start = .14 + 1.6*bar
    # One cadence for each audience. The final two bars lead back to
    # the tonic via the dominant, even when the singer repeats the call.
    if town:
        ending = ("GCDGGCDG", "eaBeeaBe", "DGADDGAD")[show]
    change = (opening + ending)[bar]
    root, *strings = chords[change]
    if bar in (3, 4, 19, 20):
        return
    # The audience answers over the last eight bars. Red Bluff trades
    # phrases on hammered strings, Cottonwood sings the high part.
    final = bar >= 16
    pulse = 1.6 / len(theme[0])
    band.play(start, root, 1.05, .35, -.22, "guitar")
    if bar == 23:
        for j, key in enumerate(strings):
            band.play(start+.05+j*.035, key, 1.34, .25, -.24, "guitar")
        if town == 2:
            return together(show, bar, start, root)
        band.play(start+.17, root+24, 1.23, .15, .35, "flute" if town else "harmonica")
        return
    for j, key in enumerate(strings):
        offset = [[.26, .54, 1.06], [.52, .55, 1.07], [.38, .41, 1.19]][show][j]
        band.play(start+offset, key, .54, .19, -.38, "guitar")
    if show == 0 and bar in (6, 9, 12, 15, 21):
        for j in range(13 if town and final else 6):
            prop(show, start+.1*j, band.rng.uniform(-.7, .7), .068)
    if show == 1 and bar in (7, 11, 15, 21):
        prop(show, start+.16, -.44, .115)
        if town and final:
            prop(show, start+.89, .53, .099)
    if show == 2:
        for j, offset in enumerate([0, .26, .4, .8, 1.06, 1.2]):
            prop(show, start+offset, (-1)**j*.46, .108 if j%3==0 else .063)
    if town == 2 and final:
        return together(show, bar, start, root)
    section = bar if bar < 3 else bar-5 if bar < 8 else bar-12 if 12 <= bar < 15 else -1
    if final:
        section = bar-16 if bar < 19 else bar-20
    if section >= 0:
        line = (reply if final and not town else theme)[section]
        if bar == 21 and not town and show != 1:
            line = reply[0]
    else:
        line = [strings[2]+12, strings[1]+12, strings[0]+12]
    for tick, key in enumerate(line):
        if not key:
            continue
        length = pulse*(1.5 if tick+1 < len(line) and not line[tick+1] else .78)
        voice = ("flute" if town else "hammer") if final else ("flute", "hammer", "harmonica")[show]
        band.play(start+.024+tick*pulse, key, length, .34 if voice=="hammer" else .137, .31, voice)
        if 12 <= bar <= 15 and tick == 0:
            band.play(start+.054, key-12, .64, .093, -.53, "harmonica")


for show in range(3):
    versions = []
    for town in range(3):
        band.rng = np.random.default_rng(1887+show)
        for bar in range(24):
            measure(show, town, bar)
        name = f"play_{show}_{town}"
        # Round the coincident hammer and guitar attacks before room reflections.
        loud = abs(band.mix) > .48
        peaks = band.mix[loud]
        band.mix[loud] = np.sign(peaks)*(.48 + .22*np.tanh((abs(peaks)-.48)/.22))
        band.save(name)
        decoded = subprocess.check_output(["ffmpeg", "-loglevel", "error", "-i",
                                           f"audio/{name}.ogg", "-f", "f32le", "-"])
        audio = np.frombuffer(decoded, "<f4").reshape(-1, 2)
        assert len(audio) == band.SIZE and abs(audio).max() < .96
        for begin, end in [(5.6, 7.1), (30.95, 32.45)]:
            region = audio[int(begin*band.RATE):int(end*band.RATE)]
            assert abs(region).max() < .012
        versions.append(audio)
    def similarity(a, b):
        return np.mean(a*b)/np.sqrt(np.mean(a*a)*np.mean(b*b))
    for a, b in combinations(versions, 2):
        assert similarity(a[:25*band.RATE], b[:25*band.RATE]) > .98
        assert similarity(a[26*band.RATE:], b[26*band.RATE:]) < .8

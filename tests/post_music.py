"""A Penny a Page. Four postal calls in delivery order, then a common tag."""
from itertools import permutations
from pathlib import Path
import subprocess
import numpy as np
import instruments as band

# Two bars per arrival in 3/4. A stamped downbeat and a different
# answering rhythm identify the clerk, writer, boxes and scales.
calls = [
    ("reed",   [59,62,67,0,66,64,62,0,59,0,55,0], [0,4,6,10]),
    ("flute",  [71,0,69,67,0,64,67,0,69,71,74,0], [0,3,8]),
    ("guitar", [55,0,59,62,0,59,60,64,67,0,64,0], [0,2,6,8]),
    ("hammer", [74,71,0,67,69,0,71,67,0,64,62,0], [0,3,6,9]),
]
levels = {"reed":.127, "flute":.135, "guitar":.39, "hammer":.32}
g, c, em, d = (43,55,59,62), (48,55,60,64), (40,55,59,64), (38,54,57,62)
harmony = [(g,g),(em,g),(g,c),(g,em)]
band.SIZE = 16*band.RATE
band.mix = np.zeros((band.SIZE,2))


def stamp(at):
    # The wooden handle knocks against the counter above a duller pad.
    i = round(at*band.RATE)
    t = np.arange(round(.12*band.RATE))/band.RATE
    thump = np.sin(band.TAU*156*t)*np.exp(-46*t)
    click = np.sin(band.TAU*920*t)*np.exp(-97*t)
    felt = band.rng.standard_normal(len(t))*np.exp(-240*t)
    band.mix[i:i+len(t)] += (thump+.55*click+.4*felt)[:,None]*[.215,.132]


scores = {}
for order in sorted(set(permutations("ppff"))):
    band.rng = np.random.default_rng(1887)
    parts = [order[:i].count(car)+(2 if car=="f" else 0) for i,car in enumerate(order)]
    chords = [bar for part in parts for bar in harmony[part]]
    for bar,(bass,*strings) in enumerate(chords):
        at = .4 + bar*1.5
        band.play(at,bass,.47,.33,-.25,"guitar")
        for beat in (.5,1.):
            for j,key in enumerate(strings):
                band.play(at+beat+.015*j,key,.25,.118,-.38,"guitar")
    hits = []
    for slot,part in enumerate(parts):
        voice,notes,knocks = calls[part]
        start = .4+slot*3
        for tick,key in enumerate(notes):
            if key:
                duration = .38 if tick<11 and not notes[tick+1] else .18
                band.play(start+.25*tick,key,duration,levels[voice],.25,voice)
        hits.extend(round(start+.25*tick,2) for tick in knocks)

    # Flute and reed settle on a third as the last stamp goes down.
    for j,(high,low) in enumerate([(69,66),(72,69),(69,66),(71,67)]):
        at = 12.4+j*.5
        for key,voice,pan in [(high,"flute",.3),(low,"reed",-.18)]:
            band.play(at,key,.36 if j!=3 else 1.12,.09,pan,voice)
        band.play(at,d[0] if j!=3 else g[0],.45,.32,-.28,"guitar")
    hits.extend([12.4,12.9,13.4,13.9])
    for hit in hits:
        stamp(hit)
    name = "penny_"+"".join(order)
    band.save(name)
    raw = subprocess.check_output(["ffmpeg","-v","error","-i","audio/"+name+".ogg","-f","f32le","-"])
    audio = np.frombuffer(raw,"<f4").reshape(-1,2)
    assert len(audio)==band.SIZE and abs(audio).max()<.96
    assert all(.06<np.sqrt(np.mean(verse**2))<.19 for verse in np.split(audio[:12*band.RATE],4))
    scores["".join(order)] = hits
assert len(set(map(tuple,scores.values())))==6
Path("post_cues.gd").write_text("extends RefCounted\n\n# Generated alongside the recordings by tests/post_music.py.\nconst STAMPS := {\n"
    + "".join(f'\t"{key}": {hits},\n' for key,hits in scores.items()) + "}\n")

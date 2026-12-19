"""Echoes at Silver Bend. Eight exchanges in 6/8 at dotted quarter = 80."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = 24 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Bass, chord, call and three answers. Each beat spans three eighths.
score = [
    (48,[55,60,64], [60,64,67], [55,52,48], [64,62,60], [72,71,67]),
    (43,[55,59,62], [62,59,55], [50,55,59], [59,62,67], [67,69,71]),
    (45,[52,57,60], [64,67,69], [57,52,48], [69,67,64], [72,76,72]),
    (41,[53,57,60], [65,64,60], [53,57,60], [60,65,69], [69,72,77]),
    (48,[55,60,64], [67,72,71], [60,55,52], [67,64,60], [76,74,72]),
    (38,[53,57,62], [69,65,62], [50,53,57], [62,65,69], [74,72,69]),
    (43,[53,59,62], [59,62,65], [55,57,59], [67,65,62], [71,72,74]),
    (48,[55,60,64], [67,64,62], [48], [60], [72]),
]
for bar,(bass,chord,call,*answers) in enumerate(score):
    at = 3*bar+.09
    for beat in range(4 if bar<7 else 3):
        t = at + beat*.75
        band.play(t,bass if beat%2==0 else chord[0],.51,.36,-.33,"guitar")
        for i,key in enumerate(chord):
            band.play(t+.24+i*.019,key,.41,.135,-.24,"guitar")
    for tick,key in zip([0,.5,.75],call):
        band.cornet(at+tick,key,.17 if tick==.5 else .39,0,.175)
band.save("echo_call")

for voice,pattern in enumerate([[0,.75,1.], [0,.5,.75], [0,.25,.75]]):
    for bar, row in enumerate(score):
        for i,key in enumerate(row[3+voice]):
            length = .96 if bar==7 else (.19 if i==2 else pattern[i+1]-pattern[i]-.075)
            band.cornet(3*bar+1.59+pattern[i],key,length,(voice-1)*.49,.17)
    band.save("echo_%d"%voice)

# Leave space between the harmonica's lower pedal notes for the flute
# to pick up the last two eighths of the call. Resolve together in C.
reeds = [(55,52), (50,55), (52,57), (53,48), (52,55), (53,50), (50,55), (55,48)]
for bar,(first,last) in enumerate(reeds):
    t = bar*3+.09
    band.play(t,first,.94,.16,-.52,"harmonica")
    band.play(t+1.5,last,.94,.14,-.52,"harmonica")
    if bar<7:
        band.play(t+2.5,first,.26,.095,-.52,"harmonica")
band.save("echo_reeds")

winds = [(76,74,72), (71,69,67), (72,76,81), (77,76,72),
         (79,76,72), (74,76,77), (77,74,71), (76,74,72)]
for bar,(a,b,c) in enumerate(winds):
    t = bar*3+.09
    band.play(t+.75,a,.41,.12,.55,"flute")
    band.play(t+1.25,b,.17,.09,.55,"flute")
    band.play(t+1.5,c,.87 if bar==7 else .59,.14,.55,"flute")
band.save("echo_flute")


def decode(stem):
    cmd = ["ffmpeg", "-v", "error", "-i", "audio/echo_"+stem+".ogg", "-f", "f32le", "-"]
    stream = np.frombuffer(subprocess.check_output(cmd), dtype="<f4").reshape(-1, 2)
    assert len(stream) == band.SIZE
    return stream


# A single cornet reply is audible at any instant. Check every combination
# with the live guest gains after encoding, before the master volume trim.
call, low, middle, high, harp, flute = map(decode, ["call", "0", "1", "2", "reeds", "flute"])
for with_harp, with_flute in [(0, 0), (1, 0), (0, 1), (1, 1)]:
    mix = call + harp*with_harp*10**(-10/20) + flute*with_flute*10**(-12/20)
    peak = max(abs(mix+reply*10**(-3/20)).max() for reply in [low, middle, high])
    print("guests", with_harp, with_flute, "peak", peak)
    assert peak < 1.

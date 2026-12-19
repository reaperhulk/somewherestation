"""Echoes at Silver Bend. Eight exchanges in 6/8 at dotted quarter = 80."""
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

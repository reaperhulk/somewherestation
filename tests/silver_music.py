"""The Fountain Steps, a sixteen-bar two-step for Silver Bend."""
import numpy as np
import instruments as band

band.SIZE = 17 * band.RATE
band.mix = np.zeros((band.SIZE, 2))

def cornet(at, key, duration, pan, gain):
    start = round(at * band.RATE)
    t = np.arange(round((duration+.25)*band.RATE))/band.RATE
    freq = 440 * 2**((key-69)/12)
    phase = band.TAU * freq * (t+.00054*np.exp(-40*t)+.00013*np.sin(32*t)*np.minimum(t*3,1))
    attack = 1-np.exp(-53*t)
    breath = attack*np.exp(-25*np.maximum(0,t-duration))*(1-.21*t)
    tone = sum(np.sin(n*phase)*(breath**(.19*n))/n**1.14 for n in range(1,9))
    band.mix[start:start+len(t)] += (gain*tone*breath)[:,None]*np.sqrt([1-pan,1+pan])

# Call across the ridge, leave a gap under the stop bell, then answer
# in thirds as the coach pulls away. Quarter note = 120.
chords = [(43,55,59,62),(48,55,60,64),(43,55,59,62),(38,54,57,62)]
parts = [
    [None,59,62,67], [69,None,67,64], [62,59,55,None], [57,None,62,None],
    [59,62,67,71], [72,None,71,69], [67,None,62,59], [57,None,None,None],
    [None,None,None,None], [None,None,64,67], [71,69,67,None], [66,None,62,None],
    [67,None,71,69], [67,64,60,None], [62,59,57,62], [67,None,None,None],
]
for bar, notes in enumerate(parts):
    bass, *chord = chords[0 if bar==15 else 3 if bar==14 else bar%4]
    at = .3 + bar
    band.play(at, bass, .39, .42, -.32, "guitar")
    if bar != 8:
        for j, pitch in enumerate(chord):
            band.play(at+.47+.018*j,pitch,.30,.19,-.35,"guitar")
    for tick, key in enumerate(notes):
        if key is None:
            continue
        duration = .64 if bar==15 else .18 if tick<3 and notes[tick+1] else .36
        cornet(at+tick*.25,key,duration,.27,.15)
        if bar>=10 and tick%2==0:
            cornet(at+tick*.25+.015,key-(4 if key in [59,64,66,71] else 3),duration,-.13,.074)
band.save("fountain_steps")

"""Three Tin Cups. The same struck rims serve the lesson and the closing dance."""
import wave
import numpy as np
import instruments as band

rate = band.RATE
t = np.arange(rate) / rate
cups = []
for i, key in enumerate((74, 78, 81)):
    # The handle splits each pair of modes. Liquid damps the lower cups faster.
    f = 440 * 2**((key-69)/12)
    ring = np.zeros_like(t)
    for ratio, gain, decay in ((1,1,8-i), (2.58,.36,16), (4.68,.19,24), (7.41,.08,48)):
        p = band.TAU*f*ratio*t
        ring += gain*np.exp(-decay*t)*(.56*np.sin(p)+.44*np.sin(1.009*p))
    ring += .21*band.rng.normal(size=len(t))*np.exp(-220*t)
    ring *= (1-np.exp(-1150*t))*np.minimum(1,(1-t)*16)
    ring *= .73/abs(ring).max()
    cups.append(ring)
    with wave.open(f"audio/cup_{i}.wav","wb") as out:
        out.setparams((1,2,rate,0,"NONE","not compressed"))
        out.writeframes((ring*32767).astype("<i2").tobytes())

# Six beats per line. The child leaves the last beat to the guitar.
phrases = ["123100","332120","132310","321100"]
beat = .45
band.SIZE = round(12*rate)
band.mix = np.zeros((band.SIZE,2))
for line, chord in enumerate([(38,45,54,57),(47,54,59,62),(43,50,59,62),(38,45,54,57)]):
    for j, char in enumerate(phrases[line]):
        at = .45+(6*line+j)*beat
        if char!="0":
            index = int(char)-1
            start = round(rate*at)
            pan = (index-1)*.25
            band.mix[start:start+rate] += .34*cups[index][:,None]*np.sqrt([1-pan,1+pan])
        if line==3 and j==5:
            break
        band.play(at, chord[(0,2,3,1,2,3)[j]], .62, .29, -.21, "guitar")
        if j in (1,4):
            band.play(at+.22,chord[3]+12,.38,.135,.34,"hammer")
band.save("cup_dance")

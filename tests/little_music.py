"""The Little Limited. Two pin patterns for each four-second turn."""
import wave
import numpy as np

RATE = 24000
# Short steel teeth speak with a sharp contact, a long fundamental
# and a pair of faster-decaying inharmonic partials.
rng = np.random.default_rng(1887)
def pluck(mix, at, note, gain):
    start = round((at + rng.uniform(-.004, .004))*RATE)
    t = np.arange(len(mix)-start) / RATE
    f = 440 * 2**((note-69)/12)
    p = 2*np.pi*f*t
    tone = np.sin(p)*np.exp(-3.2*t) + .24*np.sin(p*2.006)*np.exp(-6*t)
    tone += .108*np.sin(p*4.18)*np.exp(-14*t)
    tone += .045*rng.normal(size=len(t))*np.exp(-170*t)
    pan = np.clip((note-74)/36, -.45, .45)
    mix[start:] += (tone*(1-np.exp(-680*t))*gain)[:,None]*np.sqrt([1-pan,1+pan])

# Each pair visits the same chords, so either pattern can lead on.
bars = [
    ([55,62,67,71,60,64,67,72], [79,83,86,None,84,83,79,76]),
    ([55,62,67,71,60,64,67,72], [71,None,74,79,76,79,84,None]),
    ([64,67,71,76,57,60,64,69], [83,79,76,79,81,None,84,81]),
    ([64,67,71,76,57,60,64,69], [76,78,79,83,84,81,76,None]),
    ([62,66,69,72,55,62,71,None], [78,81,86,84,83,81,79,None]),
    ([62,66,69,72,55,62,71,None], [86,None,81,78,79,74,67,None]),
]
phrases = []
for bass, melody in bars:
    mix = np.zeros((4*RATE,2))
    for i, (root, key) in enumerate(zip(bass, melody)):
        if root:
            pluck(mix, .03+i*.5, root, .43)
        if key:
            pluck(mix, .054+i*.5, key, .84)
    for delay, strength in ((.017,.17),(.044,.11),(.107,.07)):
        n = round(RATE*delay)
        mix[n:] += strength*mix[:-n,::-1]
    mix[-4800:] *= np.linspace(1,0,4800)[:,None]
    phrases.append(mix)
audio = np.concatenate(phrases)
audio *= .115 / np.sqrt(np.mean(audio**2))
print("Peak",abs(audio).max())
assert abs(audio).max()<.96
pcm = np.round(audio*32767).astype("<i2")
for part in np.split(pcm, 6):
    assert not part[0].any() and not part[-1].any()
with wave.open("audio/little_limited.wav","wb") as out:
    out.setparams((2,2,RATE,len(pcm),"NONE",""))
    out.writeframes(pcm.tobytes())

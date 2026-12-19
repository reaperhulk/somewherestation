"""Three school platform replies, pre-mixed to keep playback to one stream."""
import wave
import numpy as np

with wave.open("audio/little_limited.wav", "rb") as box:
    rate = box.getframerate()
    original = np.frombuffer(box.readframes(box.getnframes()), "<i2").reshape(6, rate*4, 2) / 32768.
assert rate == 24000
parts = np.zeros_like(original)
rng = np.random.default_rng(1879)

def play(i, beat, note, duration, gain):
    at = round((beat*.5 + .075 + rng.uniform(-.007,.007))*rate)
    length = min(len(parts[i])-at, round(duration*rate))
    t = np.arange(length)/rate
    freq = 440*2**((note-69)/12)
    p = 2*np.pi*freq*t
    if i < 2:  # short, thumbed guitar
        voice = np.sin(p)+.39*np.sin(2.002*p)*np.exp(-5*t)+.15*np.sin(3.01*p)
        voice *= np.exp(-4*t)*(1-np.exp(-440*t))
    elif i < 4:  # little wooden flute
        p += .39*(1-np.exp(-5*t))*np.sin(t*32)
        voice = (np.sin(p)+.12*np.sin(2*p)+.06*np.sin(3*p))*(1-np.exp(-24*t))
    else:  # tremolo mandolin with paired strings
        voice = (np.sin(p)+np.sin(1.003*p)+.34*np.sin(p*2.001))*.56
        voice *= (.54+.46*np.cos(2*np.pi*8*t))*(1-np.exp(-140*t))
    voice *= np.minimum(1, (length-1-np.arange(length))/(rate*.09))
    pan = [-.24,.22,-.14][i//2]
    parts[i,at:at+length] += gain*voice[:,None]*np.sqrt([1-pan,1+pan])

for i in (0,1):
    for beat, note in enumerate([43,55,50,59,48,55,52,55]):
        play(i,beat,note,.83,.27 if beat%2==0 else .17)
    play(i,3.5,62,.39,.14)
for i in (2,3):
    for beat,note,length in [(0,71,1.5),(1.5,67,.5),(2,64,1),(3,67,.9),(4,69,1.8),(6,72,.8),(7,69,.8)]:
        play(i,beat,note,length*.5,.137)
for i in (4,5):
    for beat,note,length in [(0,62,1.4),(1.5,66,.5),(2,69,1),(3,72,.9),(4,71,.9),(5,69,.8),(6,67,1.6)]:
        play(i,beat,note,length*.5,.22)
    play(i,6,55,.85,.16)
parts[:,2400:] += .16*parts[:,:-2400,::-1]
parts[:,-2400:] *= np.linspace(1,0,2400)[None,:,None]
for base, reply in zip(original,parts):
    combo = base + reply
    reply[:] = combo * (np.linalg.norm(base)/np.linalg.norm(combo))
    assert abs(reply).max() < .95 and not reply[0].any() and not reply[-1].any()
print("Peak",abs(parts).max())
with wave.open("audio/requests.wav","wb") as out:
    out.setparams((2,2,rate,0,"NONE",""))
    out.writeframes(np.round(parts*32767).astype("<i2").tobytes())

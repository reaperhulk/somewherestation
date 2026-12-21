"""Four tuned brass bells and a listening copy of the depot quartet."""
from itertools import combinations
import subprocess
import wave
import numpy as np

rate = 32000
stride = rate // 2
t = np.arange(stride) / rate
rng = np.random.default_rng(1887)
tones = []
for i, midi in enumerate([67, 71, 74, 79]):
    f = 440 * 2 ** ((midi-69)/12)
    bell = np.zeros_like(t)
    # Split modes, a soft leather hammer and a short reflection off the eaves.
    for ratio, gain, fade in [(.5,.21,7), (1,1,5.7), (1.195,.095,10), (2.008,.40,8),
                              (2.61,.18,14), (4.11,.12,21), (5.46,.08,29)]:
        phase = 2*np.pi*ratio*f*t
        bell += gain*np.exp(-fade*t)*(.6*np.sin(phase)+.4*np.sin(phase*1.003))
    bell += .08*rng.normal(size=t.size)*np.exp(-190*t)
    bell *= (1-np.exp(-900*t))*np.minimum(1,(.5-t)*20)
    stereo = bell[:,None]*np.sqrt([1.18-i*.12,.82+i*.12])
    stereo[1344:] += stereo[:-1344,::-1]*.13
    stereo *= np.minimum(1,(.5-t)*40)[:,None]
    stereo *= .6/abs(stereo).max()
    tones.append(stereo)
with wave.open("audio/return_bells.wav","wb") as out:
    out.setparams((2,2,rate,0,"NONE","not compressed"))
    out.writeframes((np.concatenate(tones)*32767).astype("<i2").tobytes())

voices = []
for i in range(3):
    raw = subprocess.check_output(["ffmpeg","-v","error","-i",f"audio/letter_{i}.ogg","-f","f32le","-"])
    voices.append(np.frombuffer(raw,"<f4").reshape(32,stride,2))
# Sound only over the three G chords. Check every possible note at each
# beat against all seven band lineups, including the end of the last bar.
demo = np.zeros_like(voices[0])
for n in range(1,4):
    for group in combinations(voices,n):
        mix = sum(group)*(.82/np.sqrt(n))
        assert abs(mix).max()<.99
        for bar in [0,4,7]:
            for beat, choice in enumerate([0,2,1,3]):
                k = bar*4+beat
                for tone in tones:
                    assert abs(mix[k]+.34*tone).max()<.99
                demo[k] = tones[choice]
audio = mix+.34*demo
print("Depot quartet", abs(audio).max(), np.sqrt(np.mean(audio**2)))
subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(rate),"-ac","2","-i","-",
                "-c:a","libmp3lame","-q:a","2","-fflags","+bitexact","docs/return-bells.mp3"],
               input=audio.astype("<f4").tobytes(),check=True)

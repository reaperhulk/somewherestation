"""Set in Type. Two bars of 6/8 for each service and a shared cadence."""
import subprocess
import wave
import numpy as np
import instruments as band

# Same order as DepotTimetable.TYPE. A dash holds the previous note.
# Each strain starts on D and leads back to D via G, Bm or A7.
parts = [
    ("hammer", [66,69,74,73,71,69, 67,71,74,71,69,67], 0),
    ("flute",  [74,-1,69,66,69,74, 76,73,69,73,-1,76], 2),
    ("reed",   [69,66,62,64,66,69, 71,-1,74,78,76,74], 1),
    ("hammer", [62,64,66,69,-1,66, 64,67,69,73,69,67], 2),
    ("reed",   [74,73,74,78,76,74, 71,74,78,74,-1,71], 1),
    ("flute",  [69,-1,66,74,-1,69, 71,69,67,62,67,71], 0),
    ("flute",  [66,69,66,64,62,66, 67,71,74,79,78,76], 0),
    ("hammer", [74,69,66,62,66,69, 71,74,71,66,-1,71], 1),
    ("reed",   [66,64,62,69,66,74, 73,76,73,69,67,64], 2),
    ("band",   [74,73,71,69,67,64, 62,-1,-1,-1,-1,-1], 3),
]
chords = [(43,50,55,59,62), (47,54,59,62,66), (45,52,55,61,64), (38,45,54,57,62)]
band.RATE = 24000
eighth = .175
length = 50400
band.SIZE = length+band.RATE
band.mix = np.zeros((band.SIZE, 2))
bank = []


def press(at, heavy):
    # Platen thump, two little metallic clicks on the return stroke.
    t = np.arange(3600)/band.RATE
    noise = band.rng.normal(size=t.size)
    sound = .13*np.sin(band.TAU*t*(119-207*t))*np.exp(-27*t) if heavy else 0
    for delay, freq in [(0, 1310), (.032, 2180)]:
        dt = np.maximum(0, t-delay)
        sound += .048*(np.sin(band.TAU*dt*freq)+noise*(dt>0))*np.exp(-87*dt)
    k = round(at*band.RATE)
    band.mix[k:k+t.size] += sound[:, None]*[.74, 1.]


for voice, notes, answer in parts:
    band.mix.fill(0.)
    for beat in range(4):
        at = .019+3*eighth*beat
        if voice=="band" and beat==3:
            break
        bass, fifth, *harmony = chords[answer if beat>=2 else (2 if voice=="band" else 3)]
        if voice=="band" and beat==2:
            for n, key in enumerate([bass, fifth, *harmony, 69, 74]):
                band.play(at+.031*n, key, .72, .26, -.2, "guitar")
            break
        press(at, beat%2==0)
        band.play(at, fifth if beat%2 else bass, .39, .48, -.07, "guitar")
        for n, key in enumerate(harmony):
            band.play(at+eighth+.012*n, key, .16, .156, -.49, "guitar")
        if beat%2==0:
            band.play(at+2*eighth, harmony[-1], .11, .17, -.29, "guitar")
    for i, pitch in enumerate(notes):
        if pitch<0:
            continue
        count = next((j-i for j in range(i+1,12) if notes[j]>=0), 12-i)
        for player, gain, pan in [("hammer",.25,-.24), ("flute",.126,.39), ("reed",.144,.07)]:
            if voice not in [player, "band"]:
                continue
            level = gain*(1.12 if i%3==0 else .92)*(.47 if voice=="band" else 1.)
            band.play(.018+i*eighth, pitch-12*(player=="reed"), eighth*count*.78, level, pan, player)
    clip = band.mix[:length]
    for delay, gain in [(.042,.168),(.078,.091),(.136,.061),(.233,.041)]:
        k = round(delay*band.RATE)
        clip[k:] += clip[:-k,::-1]*gain
    fade = 9300 if voice=="band" else 1300
    clip[-fade:] *= np.linspace(1,0,fade)[:,None]
    clip *= .108/np.sqrt(np.mean(clip**2))
    assert abs(clip).max()<.94
    pcm = np.rint(clip*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    bank.append(pcm.tobytes())

with wave.open("audio/type.wav","wb") as out:
    out.setparams((2,2,band.RATE,0,"NONE",""))
    out.writeframes(b"".join(bank))
# The dispatch sequence played in tests/booking.gd.
demo = [4,5,6,0,8,2,1,7,3,9]
subprocess.run(["ffmpeg","-v","error","-y","-f","s16le","-ar",str(band.RATE),
                "-ac","2","-i","-","-b:a","160k","-map_metadata","-1",
                "docs/set-in-type.mp3"],check=True,input=b"".join(bank[i] for i in demo))

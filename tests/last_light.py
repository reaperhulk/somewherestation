"""Last Light. Five synchronized parts in G, sixteen bars in 2/4."""
import subprocess

import numpy as np
import instruments as band

band.SIZE = 32 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
# Bass, fifth and two treble strings. Alternate the thumb against the
# treble melody so the guitarist can play alone at the first station.
bars = [
    (43,50,59,62), (47,54,59,62), (48,55,60,64), (43,50,59,62),
    (40,47,59,64), (45,52,60,64), (38,45,60,66), (43,50,59,62),
    (48,55,64,67), (43,50,59,67), (45,52,60,64), (38,45,60,66),
    (40,47,59,64), (48,55,60,64), (38,45,60,66), (43,50,59,67)]
# Half-beat counts. The mouth organ leaves a breath between the calls.
reed = [
    [(1,59,1),(2,62,2)], [(0,66,2),(2,64,1),(3,62,1)],
    [(0,60,2),(2,59,1),(3,57,1)], [(0,55,3)],
    [(1,59,1),(2,64,2)], [(0,60,2),(2,57,1)],
    [(0,54,1),(1,57,1),(2,60,2)], [(0,59,3)],
    [(0,64,2),(2,67,2)], [(0,62,3)],
    [(1,60,1),(2,59,1),(3,57,1)], [(0,54,3)],
    [(0,55,1),(1,59,1),(2,64,2)], [(0,67,2),(2,64,1),(3,60,1)],
    [(0,62,2),(2,54,2)], [(0,55,3)]]
# Short picked replies give way to a tremolo over the last four bars.
answer = [
    (67, None, 71), (None, 69, 71), (None, 67, 64), (62, 64, 67),
    (71, None, 67), (69, 67, 64), (66, None, 69), (67, 71, 74),
    (72, None, 76), (71, 69, 67), (69, None, 72), (69, 66, 62),
    (71, 67, 64), (72, 71, 67), (69, 66, 62), (67, None, None)]


def harmonica(at, key, length):
    first = round(at*band.RATE)
    t = np.arange(round((length+.25)*band.RATE))/band.RATE
    hz = 440*2**((key-69)/12)
    # Scoop up to each reed and let the player's cupped hand soften
    # the upper partials as the note tails off.
    phase = band.TAU*hz*(t+.0017*np.exp(-19*t)+.00019*np.sin(29*t)*np.minimum(1,t*3))
    breath = (1-np.exp(-22*t))*np.exp(-22*np.maximum(0,t-length))
    cup = .6+.28*np.sin(6*t)+.12*np.sin(18*t)
    signal = np.sin(phase)
    for n, gain in enumerate([.43,.29,.13,.092,.047,.03], 2):
        signal += gain*np.sin(phase*n)*cup
    signal += .023*band.rng.normal(size=len(t))*np.exp(-3*t)
    band.mix[first:first+len(t)] += (signal*breath)[:,None]*np.array([.88,1.07])


for part in ("guitar", "harmonica", "mandolin"):
    band.rng = np.random.default_rng(1887)
    for bar, chord in enumerate(bars):
        base = .14+bar*1.94
        if part == "guitar":
            for tick, string in enumerate([0,2,1,3] if bar%2 else [0,3,1,2]):
                if bar==15 and tick>=2:
                    break
                band.play(base+tick*.485, chord[string], 1.21, .34 if tick%2 else .45, -.34, "guitar")
            band.play(base+.049, chord[3], 1.5, .24, -.16, "guitar")
        elif part == "harmonica":
            for tick, key, hold in reed[bar]:
                harmonica(base+tick*.485+.034, key, hold*.485-.07)
        else:
            for i, key in enumerate(answer[bar]):
                if key is None:
                    continue
                at = base+[0, .97, 1.455][i]+.062
                count = (12 if bar==15 else 7) if bar>=12 and i==0 else 1
                for stroke in range(count):
                    band.play(at+stroke*.111, key, .6 if count==1 else .155,
                              .29 if stroke%2 else .39, .46, "hammer")
    if part == "mandolin":
        band.mix[:] = np.tanh(3.4*band.mix)
    band.save("light_"+part)


# A freight hand's walking bass. The finger comes off the string early
# on pickups. Let the last open G ring under the mandolin tremolo.
def bass(at, key, duration, strength):
    i = round(at*band.RATE)
    t = np.arange(round((duration+.32)*band.RATE))/band.RATE
    f = 440*2**((key-69)/12)
    p = band.TAU*f*(t-.00081*np.exp(-34*t))
    body = sum(gain*np.sin(n*p*(1+.000028*n*n))*np.exp(-(1.1+.55*n)*t)
               for n, gain in enumerate([1,.71,.32,.18,.08,.09,.04,.03],1))
    body += .08*band.rng.normal(size=len(t))*np.exp(-90*t)
    env = (1-np.exp(-140*t))*np.exp(-22*np.maximum(0,t-duration))
    band.mix[i:i+len(t)] += (body*env*strength)[:,None]*[1.03,.97]


band.rng = np.random.default_rng(1888)
pickups = {1:35, 3:30, 5:28, 7:35, 9:35, 11:30, 13:36, 14:33}
for bar, (root, fifth, *_) in enumerate(bars):
    at = .158+bar*1.94
    bass(at, root-12, 1.58 if bar==15 else .72, 1)
    if bar==15:
        break
    bass(at+.97, fifth-12, .56, .85)
    if bar in pickups:
        bass(at+1.475, pickups[bar], .31, .62)
band.save("light_bass")


# Julián's bowed counterline, with small gaps for the harmonica replies.
def bow(at, key, beats):
    i = round(at*band.RATE)
    length = beats*.485-.095
    t = np.arange(round((length+.24)*band.RATE))/band.RATE
    f = 440*2**((key-69)/12)
    vibrato = .0036*np.sin(band.TAU*band.rng.uniform(4.7,5.4)*t)*np.clip((t-.14)*4,0,1)
    phase = np.cumsum(1+vibrato-.015*np.exp(-45*t))*band.TAU*f/band.RATE
    tone = np.zeros_like(t)
    for n in range(1,19):
        hz = n*f
        bridge = .62+.53*np.exp(-((hz-510)/160)**2)+.32*np.exp(-((hz-2200)/680)**2)
        tone += bridge*np.sin(n*phase)/n**1.22
    tone += (.013+.044*np.exp(-42*t))*band.rng.normal(size=len(t))
    env = (1-np.exp(-29*t))*(1-.22*t/length)*np.exp(-25*np.maximum(0,t-length))
    band.mix[i:i+len(t)] += (tone*env)[:,None]*[1.08,.86]


line = [
    [(2,67,2)], [(0,71,3),(3,69,1)], [(0,67,2),(2,64,2)], [(0,62,3)],
    [(2,67,2)], [(0,69,3)], [(0,69,2),(2,66,2)], [(0,67,3)],
    [(0,72,3),(3,71,1)], [(0,71,2),(2,67,2)], [(0,64,3)], [(0,62,2),(3,66,1)],
    [(0,67,3),(3,71,1)], [(0,72,2),(2,67,2)], [(0,66,2),(2,69,2)], [(0,67,4)]]
for bar, phrase in enumerate(line):
    for tick, key, beats in phrase:
        bow(.19+bar*1.94+tick*.485,key,beats)
band.save("light_fiddle")


# Check encoded stems at the same relative gains as the in-game mixer.
parts = []
for name, db in zip(("guitar","harmonica","mandolin","bass","fiddle"), (0,-2,-4,-3,-4)):
    pcm = subprocess.check_output(["ffmpeg","-v","error","-i",f"audio/light_{name}.ogg","-f","f32le","-"])
    samples = np.frombuffer(pcm,dtype="<f4").reshape(-1,2)
    assert len(samples)==band.SIZE and abs(samples).max()<.96
    parts.append(samples*10**(db/20))
for mask in range(1,32):
    voices = [track for i,track in enumerate(parts) if mask & (1<<i)]
    mix = sum(voices)/np.sqrt(len(voices))
    assert abs(mix).max()<.96 and .045<np.sqrt(np.mean(mix**2))<.18, mask
print("Last Light passed all 31 arrangements")

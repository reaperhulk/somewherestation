"""A looping mono bed of small impacts and rising air bubbles."""
import subprocess
import numpy as np

rate = 32000
n = 12*rate
rng = np.random.default_rng(1887)
hz = np.fft.rfftfreq(n, 1/rate)


def hiss(center, width):
    band = np.exp(-.5*(np.log(np.maximum(hz, 1)/center)/width)**2)
    wave = np.fft.irfft(np.fft.rfft(rng.standard_normal(n))*band)
    return wave/wave.std()


# Integer cycles make the modulation continuous at the loop point.
phase = np.arange(n)*2*np.pi/n
water = .62*hiss(780,.65)+.38*hiss(3700,.39)*(1+.12*np.sin(7*phase)+.08*np.sin(23*phase))
t = np.arange(int(rate*.064))/rate
for start in rng.integers(n, size=2240):
    pitch = np.exp(rng.uniform(np.log(540),np.log(4700)))
    impact = np.sin(2*np.pi*pitch*t*(1+t*1.8))
    envelope = (1-np.exp(-2000*t))*np.exp(-t*rng.uniform(95,310))
    water[(start+np.arange(len(t)))%n] += rng.uniform(.35,1.85)*impact*envelope
water *= .11/water.std()
assert np.max(abs(water)) < .9
path = "audio/fountain.ogg"
subprocess.run(["ffmpeg","-v","error","-y","-f","f32le","-ar",str(rate),"-ac","1","-i","-",
                "-c:a","libvorbis","-q:a","4","-fflags","+bitexact",path],input=water.astype("<f4").tobytes(),check=True)
samples = np.frombuffer(subprocess.check_output(["ffmpeg","-v","error","-i",path,"-f","f32le","-"]),"<f4")
assert len(samples)==n and max(abs(samples))<.95
assert abs(samples[-1]-samples[0])<4*np.std(np.diff(samples))

"""Ramón's chimes. A felt strike on three lengths of brass tubing."""
from pathlib import Path
import wave
import numpy as np

rate = 32000
t = np.arange(rate * 2) / rate
for i, key in enumerate((74,81,86)):
    freq = 440 * 2 ** ((key - 69) / 12)
    sound = np.zeros_like(t)
    # Detuned pairs of bending modes. The higher partials disappear first.
    for ratio, gain, decay in [(1,1,2.6),(2.756,.29,5),(5.404,.105,10),(8.933,.045,14)]:
        phase = t*2*np.pi*freq*ratio
        sound += gain*np.exp(-decay*t)*(.57*np.sin(phase)+.43*np.sin(phase*1.0014))
    sound += .072*np.random.default_rng(1887+i).normal(size=len(t))*np.exp(-115*t)
    sound *= (1-np.exp(-900*t))*np.minimum(1,(2-t)*8)
    sound *= .65/np.max(abs(sound))
    with wave.open(str(Path("audio")/f"dock_{i}.wav"),"wb") as out:
        out.setparams((1,2,rate,0,"NONE","not compressed"))
        out.writeframes((sound*32767).astype("<i2").tobytes())

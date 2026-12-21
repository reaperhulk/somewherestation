"""Short playable C notes in the same voices as Echoes at Silver Bend."""
from pathlib import Path
import wave

import numpy as np
import instruments as band

for voice, key in (("harmonica", 60), ("flute", 72), ("cornet", 60)):
    band.mix.fill(0)
    if voice == "cornet":
        band.cornet(.008, key, .31, 0, .17)
    else:
        band.play(.01, key, .31, .16, 0, voice)
    samples = band.mix[:int(.49*band.RATE)].mean(axis=1)
    samples[-800:] *= np.linspace(1, 0, 800)
    samples *= 23000 / np.abs(samples).max()
    with wave.open(str(Path("audio") / f"guest_{voice}.wav"), "wb") as out:
        out.setparams((1, 2, band.RATE, 0, "NONE", ""))
        out.writeframes(samples.astype("<i2").tobytes())

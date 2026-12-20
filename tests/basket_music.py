"""The keeper's answer. Two bars of 6/8 after the last requested apple."""
import wave
import numpy as np
import instruments as band

with wave.open("audio/orchard.wav", "rb") as source:
    band.RATE = source.getframerate()
    band.SIZE = source.getnframes() // 7
    assert source.getnchannels() == source.getsampwidth() == 2
    assert band.SIZE * 7 == source.getnframes()
band.mix = np.zeros((band.SIZE, 2))
# A harmonica call on the dominant, a flute echo a third above it,
# then hammer and guitar landing together on the open A chord.
for tick, key in enumerate([40, 47, 52, 44, 50, 56, 45, 52, 57]):
    band.play(.022 + tick*.3, key, .91, .36 if tick%3 == 0 else .22, -.32, "guitar")
for tick, key, width in [(0, 64, 2), (2, 62, 1), (3, 59, 2), (5, 56, 1), (6, 57, 4)]:
    band.play(.04 + tick*.3, key, width*.3-.058, .116, .23, "reed")
for tick, key, width in [(3, 68, 2), (5, 71, 1), (6, 73, 2), (8, 71, 1), (9, 69, 2)]:
    band.play(.056 + tick*.3, key, width*.3-.06, .112, -.14, "flute")
for j, key in enumerate([52, 57, 61, 64, 69]):
    band.play(1.825 + j*.043, key, 1.13, .164, .12, "hammer")
for delay, gain in ((.041, .15), (.079, .1), (.14, .08), (.23, .04)):
    n = round(delay * band.RATE)
    band.mix[n:] += gain * band.mix[:-n, ::-1]
band.mix[-7200:] *= np.linspace(1, 0, 7200)[:, None]
band.mix *= .108 / np.sqrt(np.mean(band.mix**2))
peak = abs(band.mix).max()
assert peak < .92
pcm = np.round(band.mix * 32767).astype("<i2")
assert not pcm[0].any() and not pcm[-1].any()
with wave.open("audio/basket.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, len(pcm), "NONE", ""))
    out.writeframes(pcm.tobytes())
print("Basket cadence", len(pcm)/band.RATE, "seconds, peak", peak)

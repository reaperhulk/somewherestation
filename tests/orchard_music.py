"""Six Trees by the Creek. Six interchangeable two-bar phrases and a cadence."""
import wave
import numpy as np
import instruments as band

# In 6/8 the dotted quarter lasts 900 ms. Each answering bar returns
# to E major so the next player can enter in any order.
band.RATE = 24000
band.SIZE = 18 * band.RATE // 5
band.mix = np.zeros((band.SIZE, 2))
verses = [
    ("flute", [45,52,57,61], [(0,64,2),(2,66,1),(3,69,3),(6,71,1),(7,69,1),(8,66,1),(9,64,2)]),
    ("hammer", [42,49,57,61], [(0,73,1),(1,76,1),(2,73,1),(3,69,2),(5,66,1),(6,68,2),(8,71,1),(9,64,2)]),
    ("reed", [38,45,54,57], [(1,57,2),(3,62,2),(5,66,1),(6,64,3),(9,61,2)]),
    ("flute", [45,52,57,61], [(0,76,3),(3,73,2),(5,71,1),(6,69,2),(8,66,1),(9,69,2)]),
    ("hammer", [47,54,59,62], [(0,71,1),(2,74,1),(3,78,2),(5,76,1),(6,74,1),(7,73,1),(8,71,1),(9,68,2)]),
    ("reed", [40,47,56,62], [(0,59,2),(2,61,1),(3,62,2),(5,59,1),(6,64,2),(8,61,1),(9,57,2)]),
    ("flute", [38,45,54,57], [(0,66,2),(2,69,1),(3,71,2),(5,68,1),(6,69,4)]),
]
phrases = []
for i, (voice, chord, melody) in enumerate(verses):
    for bar, strings in enumerate([chord, [45,52,57,61] if i==6 else [40,52,57,64]]):
        for tick, slot in enumerate([0,2,3,1,3,2]):
            if i==6 and bar and tick>2:
                break
            band.play(.026+bar*1.8+tick*.3, strings[slot], .98 if tick==0 else .51,
                      .37 if tick==0 else .21, -.36, "guitar")
    for tick, note, length in melody:
        band.play(.044+tick*.3, note, length*.3-.06, .32 if voice=="hammer" else .14, .28, voice)
    if i==6:
        for j, note in enumerate([57,61,64,69]):
            band.play(1.85+j*.028, note, 1.3, .17, -.04, "hammer")
    for delay, amount in ((.041,.15),(.079,.1),(.14,.08),(.23,.04)):
        n = round(delay*band.RATE)
        band.mix[n:] += amount*band.mix[:-n,::-1]
    band.mix[-6000:] *= np.linspace(1,0,6000)[:,None]
    phrases.append(band.mix.copy() / np.sqrt(np.mean(band.mix**2)))
    band.mix.fill(0)
audio = np.concatenate(phrases)*.108
assert abs(audio).max()<.92
pcm = np.round(audio*32767).astype("<i2")
for piece in np.split(pcm,7):
    # All 720 orders start and end every join on silence.
    assert not piece[0].any() and not piece[-1].any()
with wave.open("audio/orchard.wav","wb") as out:
    out.setparams((2,2,band.RATE,len(pcm),"NONE",""))
    out.writeframes(pcm.tobytes())
print("Seven stereo phrases", len(pcm)/band.RATE, "seconds, peak",abs(audio).max())

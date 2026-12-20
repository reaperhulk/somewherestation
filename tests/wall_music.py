"""West Wall Polka. Run from the project root with NumPy and FFmpeg."""
import subprocess
import wave
import numpy as np
import instruments as band

# Four bars of 2/4 at quarter = 120. The school bell, water and
# ferry get different calls. The corresponding gifts answer each call.
# Every section leaves the bass on A so the next can start on D.
calls = [
    [74, 69, 74, 78, 76, 74, 71, None, 67, 71, 74, 71, 73, 76, 69, None],
    [66, 69, 74, None, 71, 69, 66, 62, 67, None, 71, 74, 76, 73, 69, None],
    [69, None, 66, 69, 74, 78, 74, None, 79, 78, 76, 74, 73, None, 69, None],
    [66, 69, 74, 69, 66, None, 62, 66, 67, 71, 74, None, 73, 69, 64, None],
    [74, None, 69, 66, 62, 66, 69, 74, 71, 67, 71, 74, 73, 76, 81, None],
    [78, 76, 74, None, 69, 74, 66, None, 67, 71, 74, 79, 76, 73, 69, None],
    [74, 78, 76, 74, 71, 69, 67, 66, 64, 67, 73, 69, 74, None, None, None],
]
voices = ["hammer", "flute", "cornet"]
band.RATE = 24000
band.SIZE = 4 * band.RATE
band.mix = np.zeros((band.SIZE, 2))
parts = []
for part in range(13):
    band.mix.fill(0)
    job, choice = divmod(part, 2)
    ending = job == 6
    town = job % 3
    guest = (town+1+choice) % 3
    lead = guest if job < 3 else 3-town-guest
    # Alternating thumb bass and short, brushed upstrokes.
    tonic, sub, dominant = (38, 50, 57, 66), (43, 55, 59, 62), (45, 55, 61, 64)
    chords = [tonic, sub, dominant, tonic] if ending else [tonic, tonic, sub, dominant]
    for bar, chord in enumerate(chords):
        bass, *strings = chord
        for beat in (0, .5):
            if ending and bar == 3 and beat:
                break
            band.play(bar+beat+.019, bass if not beat else bass+7, .24, .35, -.08, "guitar")
            for j, pitch in enumerate(strings):
                at = bar+beat+.263+j*.012
                band.play(at, pitch, .095, .144, -.34, "guitar")
    for tick, key in enumerate(calls[job]):
        if key is None:
            continue
        at = .03+tick*.25
        held = calls[job][tick+1] is None
        width = .65 if ending and tick == 12 else (.34 if held else .158)
        for player in (range(3) if ending else [lead]):
            pan = [-.43, .36, .09][player]
            amp = .58 if ending else 1.
            if player == 2:
                band.cornet(at, key-12, min(width, 3.74-at), pan, .141*amp)
            else:
                band.play(at, key, width, [.252, .126][player]*amp, pan, voices[player])
    for delay, gain in ((.031, .16), (.078, .09), (.113, .07), (.197, .059)):
        n = round(band.RATE*delay)
        band.mix[n:] += band.mix[:-n, ::-1]*gain
    band.mix[-3840:] *= np.linspace(1, 0, 3840)[:, None]
    band.mix *= .101/np.sqrt(np.mean(band.mix**2))
    peak = abs(band.mix).max()
    assert peak < .94, peak
    pcm = np.rint(band.mix*32767).astype("<i2")
    assert not pcm[0].any() and not pcm[-1].any()
    print(part, "trio" if ending else voices[lead], round(peak, 3))
    parts.append(pcm.tobytes())

with wave.open("audio/west_wall.wav", "wb") as out:
    out.setparams((2, 2, band.RATE, band.SIZE*len(parts), "NONE", ""))
    out.writeframes(b"".join(parts))

# All three first invitations, then their gifts, as in the gallery test.
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(band.RATE),
                "-ac", "2", "-i", "-", "-b:a", "128k", "-map_metadata", "-1",
                "docs/west-wall.mp3"], check=True, input=b"".join(parts[::2]))

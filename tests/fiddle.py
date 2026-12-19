"""Render Julián's three original fiddle airs in three town arrangements."""
import subprocess

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

RATE = 44100
# MIDI note and length in eighths. Four bars in three, four in two,
# then four in six-eight, with short answering phrases on the last bow.
AIRS = [
    [(55, 4), (62, 2), (59, 3), (57, 1), (55, 2),
     (62, 2), (64, 1), (62, 1), (59, 2), (57, 2), (55, 4)],
    [(62, 1), (64, 1), (66, 1), (69, 1), (71, 2), (69, 2),
     (66, 1), (64, 1), (62, 1), (59, 1), (57, 1), (61, 1), (62, 2)],
    [(69, 2), (73, 1), (76, 2), (73, 1), (71, 1), (73, 1), (71, 1), (69, 3),
     (64, 2), (66, 1), (69, 2), (73, 1), (71, 2), (68, 1), (69, 3)]
]
CHORDS = [
    [(43,50,59), (43,50,59), (48,55,64), (50,57,62), (43,50,59)],
    [(50,57,66), (43,50,59), (47,54,62), (45,52,61), (50,57,66)],
    [(45,52,61), (52,59,68), (45,52,61), (52,59,68), (45,52,61)]
]


def render(piece, town):
    rng = np.random.default_rng(1887+piece)
    tick = [0.295, 0.225, 0.185][piece] * [1.10, 1., 0.96][town]
    bar = [6, 4, 6][piece]
    signal = np.zeros(round((tick*bar*4 + 1.35)*RATE))

    def note(start, length, midi, voice, gain):
        offset = round((0.055+start*tick)*RATE)
        duration = length*tick
        t = np.arange(round((duration+0.06)*RATE))/RATE
        freq = 440 * 2**((midi-69)/12)
        phase = 2*np.pi*freq*t
        end = np.clip((duration+0.06-t)/0.09, 0, 1)**2
        if voice == "bow":
            # Bow bite, a slight scoop and delayed finger vibrato.
            vibrato = np.sin(2*np.pi*t*rng.uniform(4.7,5.6))*0.004*np.clip((t-.08)*6,0,1)
            phase = np.cumsum(1+vibrato-0.017*np.exp(-t*41))*2*np.pi*freq/RATE
            attack = 1-np.exp(-t/0.032)
            tone = np.zeros_like(t)
            for k in range(1, 23):
                hz = k*freq
                body = (0.52 + 0.86*np.exp(-((hz-475)/175)**2)
                        + 0.6*np.exp(-((hz-2350)/660)**2))
                tone += body*np.sin(k*phase+.21*k*k)/k**1.18 * np.exp(-hz/6500)
            resin = sosfilt(butter(2, [950,6400],fs=RATE,btype="bandpass",output="sos"),
                            rng.standard_normal(t.size))
            tone += resin*(.032+.12*np.exp(-t*45))
            tone *= attack*(.94+.06*np.sin(17*t))
        elif voice == "pluck":
            tone = sum(np.sin(k*phase)*np.exp(-t*(3+k*1.4))/k for k in range(1,10))
            tone *= 1-np.exp(-t*710)
        else:
            tone = np.sin(phase)+.35*np.sin(2*phase)+.16*np.sin(3*phase)
            tone *= (1-np.exp(-t*14))*(1-.24*t/duration)
        signal[offset:offset+len(t)] += tone*gain*end

    beat = 0
    for pitch, length in AIRS[piece]:
        note(beat, length, pitch, "bow", 1. if beat%bar==0 else .84)
        beat += length
    assert beat == 4*bar
    for j, chord in enumerate(CHORDS[piece]):
        start = min(j*bar, 4*bar-2)
        length = bar if j<3 else (bar-2 if j==3 else 2)
        if town == 0:
            note(start, length, CHORDS[piece][0][0], "drone", .27)
            note(start, length, chord[1], "drone", .14)
        elif town == 1:
            note(start, length, chord[0], "pluck", .61)
            for pos in range(1, length, 2):
                for k in range(2):
                    note(start+pos+.067*k, 1.12, chord[1+k], "pluck", .39)
        else:
            note(start, length*.78, chord[0], "horn", .28)
            note(start+length*.48, length*.52, chord[2], "horn", .21)

    # Early reflections followed by a quiet wooden room tail.
    stereo = []
    for side in range(2):
        wet = signal.copy()
        for delay, gain in [(0.019,.095),(.032,-.078),(.051,.059),(.092,.04),(.137,-.026)]:
            n = round(RATE*(delay+.004*side))
            wet[n:] += gain*signal[:-n]
        tail = rng.normal(size=RATE)*np.exp(-np.arange(RATE)*6/RATE)
        wet += .0015*fftconvolve(signal, tail)[:len(wet)]
        stereo.append(wet)
    audio = np.stack(stereo,axis=1)
    audio *= .51/np.max(np.abs(audio))
    assert .05 < np.mean(audio**2)**.5 < .22
    subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(RATE),"-ac","2",
                    "-i","-","-c:a","libvorbis","-q:a","4",f"audio/fiddle_{piece}_{town}.ogg"],
                   input=audio.astype("<f4").tobytes(), check=True)


if __name__ == "__main__":
    for i in range(3):
        for city in range(3):
            render(i, city)

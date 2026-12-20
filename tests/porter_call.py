"""A short rising call for the Juniper platform. Run from the project root."""
import math
import random
import struct
import wave

rate = 44100
samples = [0.] * rate
breath = random.Random(1887)
# A rising scoop into F sharp, a longer A and a little falling release.
for start, length, hz in [(.03, .205, 740.), (.283, .358, 880.)]:
    phase = air = 0.
    for i in range(int(length*rate)):
        t = i / rate
        u = t / length
        pitch = hz * (1 - .16*math.exp(-t*53) - .12*u**9 + .007*math.sin(36*t))
        phase += math.tau * pitch / rate
        gain = min(1, t/.032, (length-t)/.052)
        air = .85*air + .15*breath.uniform(-1, 1)
        tone = math.sin(phase) + .058*math.sin(phase*2) + .011*math.sin(phase*3)
        samples[int(start*rate)+i] += gain * (.64*tone*(1+.1*air)+.13*air)
# Two faint reflections from the far bank.
for delay, gain in [(int(.086*rate), .12), (int(.173*rate), .048)]:
    for i in range(rate-1, delay, -1):
        samples[i] += gain*samples[i-delay]
with wave.open("audio/porter_call.wav", "wb") as stream:
    stream.setparams((1, 2, rate, 0, "NONE", ""))
    stream.writeframes(struct.pack("<%dh" % rate, *(round(x*32767) for x in samples)))

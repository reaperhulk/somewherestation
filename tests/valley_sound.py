"""Render the valley's seamless loops with Python and FFmpeg (libvorbis)."""
import array
from math import sin, tau
from pathlib import Path
from random import Random
import subprocess

RATE = 22050
rng = Random(1887)


def save(name, *channels):
    samples = array.array('h')
    for frame in zip(*channels):
        for value in frame:
            assert abs(value) < 1
            samples.append(round(value*32767))
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 's16le',
                    '-ar', str(RATE), '-ac', str(len(channels)), '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', '3', '-fflags', '+bitexact',
                    str(Path('audio') / (name+'.ogg'))], input=samples.tobytes(), check=True)


def rush(duration, water=False, offset=0):
    # Start before the splice and overlap the tail to hide filter transients.
    size = duration*RATE
    out = [0.0]*size
    low = mid = high = 0
    for i in range(-RATE,size):
        t = i/RATE
        noise = rng.uniform(-1,1)
        low += (noise-low)*0.014
        mid += (noise-mid)*(0.41 if water else 0.088)
        high += (noise-high)*0.73
        swell = 0.68+0.19*sin(tau*t*3/duration+offset)+0.1*sin(tau*t*7/duration)
        sample = swell*(mid-low+0.075*(high-mid))
        fade = min(1,1+t,duration-t)
        out[i%size] += sample*sin(fade*tau/4)*(0.66 if water else 1.35)
    return out


def note(track, start, length, hz, end, gain, tremolo=0):
    # Integrate the frequency sweep so the pitch lands on the requested note.
    for i in range(int(length*RATE)):
        t = i/RATE
        u = t/length
        phase = tau*t*(hz+0.5*u*(end-hz))+tremolo*sin(54*t)
        sample = sin(phase)+0.12*sin(2*phase)
        track[(int(start*RATE)+i)%len(track)] += gain*sin(tau*u/2)**2*sample


def creek():
    track = rush(11, True)
    for _ in range(190):
        hz = rng.uniform(420,1450)
        note(track,rng.uniform(0,11),rng.uniform(.02,.09),hz,1.48*hz,rng.uniform(.02,.08))
    return track


def birds():
    track = [0.0]*(31*RATE)
    for start, pitch, count in [(1,1,3),(4,.8,2),(13,1.15,2),(20,.85,4),(25,1,2)]:
        for j in range(count):
            f = pitch*rng.uniform(.96,1.05)
            gain = rng.uniform(.15,.36)
            note(track,start,.12,1750*f,2760*f,gain,3)
            note(track,start+.093,.2,2780*f,1450*f,.8*gain,6)
            start += rng.uniform(.3,.52)
    return track


def crickets():
    track = [0.0]*(19*RATE)
    for pitch, spacing, gain in [(3950,.68,.16),(4380,.93,.075)]:
        start = 0
        while start<18:
            pulse = gain*rng.uniform(.35,1)
            for j in range(rng.randint(3,5)):
                note(track,start+j*.037,.031,pitch,pitch*.977,pulse)
            start += spacing*rng.uniform(.85,1.15)
            if rng.random()<.21:
                start += 1.7
    return track


save('breeze',rush(17),rush(17,offset=.9))
save('creek',creek())
save('birdsong',birds())
save('crickets',crickets())

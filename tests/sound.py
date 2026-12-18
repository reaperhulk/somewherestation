"""Generate original 22 kHz mono station effects. No external sample libraries."""
import array
from math import sin, exp, tau
from pathlib import Path
import random
import wave

RATE = 22050
rng = random.Random(1887)


def render(filename, seconds, sample):
    data = array.array('h')
    high = low = 0.0
    for i in range(round(seconds*RATE)):
        t = i / RATE
        white = rng.uniform(-1, 1)
        high += (white-high)*0.54
        low += (white-low)*0.08
        wavelet = sample(t, high-low)
        data.append(int(30000*max(-1.0,min(1.0,wavelet*min(1,t*250,(seconds-t)*50)))))
    with wave.open(str(Path('audio') / (filename+'.wav')), 'wb') as out:
        out.setparams((1,2,RATE,0,'NONE','not compressed'))
        out.writeframes(data.tobytes())


def whistle(t, noise):
    level = min(1,t*8)*exp(-max(0,t-1.1)*6)
    pitch = t-0.006*(1-exp(-14*t))+0.0004*sin(tau*4*t)-0.06*max(0,t-1.1)**2
    sound = 0.16*noise
    for f in [372, 456, 551]:
        phase = tau*f*pitch
        sound += 0.2*sin(phase)+0.05*sin(2*phase)+0.025*sin(3*phase)
    return level*sound


def bell(t, noise):
    return sum(amp*sin(tau*f*t)*exp(-t*decay) for f,amp,decay in
               [(678,0.28,2.4),(681,0.25,2.6),(1260,0.19,3),(1730,0.12,4),(2814,0.05,5)])


def exhaust(t, noise):
    return (1-exp(-135*t))*exp(-18*t)*(noise*1.1+0.21*sin(tau*(104-84*t)*t))


def clack(t, noise):
    return exp(-48*t)*(noise*0.66+0.19*sin(tau*324*t)+0.11*sin(tau*676*t))


Path('audio').mkdir(exist_ok=True)
render('whistle',2,whistle)
render('bell',2,bell)
render('exhaust',0.29,exhaust)
render('clack',0.12,clack)

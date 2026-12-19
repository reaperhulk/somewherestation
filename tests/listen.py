"""Check the stereo mix captured by Godot Movie Maker under Xvfb."""
from array import array
from math import log10, tau
from cmath import exp
import subprocess

audio = array("h", subprocess.check_output([
    "ffmpeg", "-loglevel", "error", "-i", "build/listen.avi", "-vn",
    "-ar", "24000", "-ac", "2", "-f", "s16le", "-"
]))
assert len(audio) >= 48000*9.9


def energy(start, end):
    samples = audio[round(48000*start):round(48000*end)]
    return sum(value*value for value in samples)/len(samples)


near = energy(.25, 2.85)
far = energy(3.25, 5.85)
night = energy(8.25, 8.85)
silent = energy(9.25, 9.95)
print(f"Trestle gain {10*log10(near/far):.1f} dB, muted RMS {silent**.5:.2f}")
assert near > 1.5*far and min(far,night)>100
assert silent < 2
assert max(map(abs,audio))<32000

# The same joint is on the left for one crossing and the right for the next.
def balance(start):
    samples = audio[round(start*48000):round((start+2.6)*48000)]
    left, right = (sum(x*x for x in samples[i::2]) for i in (0,1))
    return 10*log10(left/right)


assert len(audio) >= 48000*18.9
left, right = balance(10.1), balance(13.1)
print(f"Bridge pan {left:+.1f} / {right:+.1f} dB")
assert left>2 and right< -2
assert energy(16.25,16.9)>100 and energy(17.35,18.9)<2

assert len(audio) >= 48000*27.9
left, right = balance(19.1), balance(22.1)
trim = 10*log10(energy(22.1,24.9)/energy(19.1,21.9))
print(f"Clock pan {left:+.1f} / {right:+.1f} dB, Quiet {trim:+.1f} dB")
assert left>2 and right< -2 and -8<trim< -6
for start in (19.25,19.85,20.45):
    assert energy(start,start+.25)>2*energy(start-.18,start-.03)
assert energy(25.27,25.43)>100 and energy(26,27.9)<2

# Every ride is muted during its third second. Compare the resumed signal
# with the corresponding bar of the original, allowing for mixer latency.
# Use short sparse windows to keep the check independent of NumPy.
assert len(audio) >= 48000*60.4


def check_bar(name, start, delay=0):
    reference = array("h", subprocess.check_output([
        "ffmpeg", "-loglevel", "error", "-i", f"audio/{name}.ogg", "-ar", "24000",
        "-ac", "2", "-f", "s16le", "-"
    ]))
    assert len(reference)==16*48000
    lo = round((start+4.05+delay)*48000)
    excerpt = audio[lo:lo+24000:94]
    power = sum(x*x for x in excerpt)
    def similarity(offset):
        first = round(4.05*48000) + 2*offset
        pattern = reference[first:first+24000:94]
        return sum(a*b for a,b in zip(excerpt,pattern))/(power*sum(x*x for x in pattern))**.5
    corr = max(similarity(j) for j in range(-2880,2881))
    print(f"{name} resumed after {delay}s pause, correlation {corr:.3f}")
    assert corr > .80


for i, name in enumerate(("sunset", "lamplight", "dawn", "hop", "round")):
    start = 28 + i*6.5
    assert energy(start+.5,start+1.9)>100
    assert energy(start+2.2,start+2.9)<2
    resumed = energy(start+3.2,start+5.9)
    rms_db = 10*log10(resumed/32768**2)
    assert -36 < rms_db < -28
    channels = audio[round((start+3.2)*48000):round((start+5.9)*48000)]
    assert sum((l-r)**2 for l,r in zip(channels[::2],channels[1::2])) > .005*resumed*len(channels)
    assert energy(start+6.2,start+6.45)<2
    check_bar(name, start)

# Two greeting pulls from either side, one long departure, then a
# greeting cut off by master mute. The wall outlasts the direct pipe.
assert len(audio)>=48000*72.4
for take in range(2):
    start = 60.5 + 3*take
    pan = balance(start)
    assert (pan if take==0 else -pan)>2
    first = energy(start+.19,start+.31)
    gap = energy(start+.405,start+.475)
    second = energy(start+.58,start+.72)
    echo = energy(start+1.08,start+1.38)
    assert min(first,second)>max(100,4*gap)
    assert 100 < echo < .1*second
    assert energy(start+2,start+2.95)<2
    print(f"Greeting pan {pan:+.1f} dB, return {10*log10(echo/second):.1f} dB")
assert energy(66.82,67.72)>10000
assert energy(68.67,68.82)>10
assert energy(69.69,69.81)>10000
assert energy(70.1,72.4)<2

# Space holds the music, unlike mute which follows the moving train.
assert len(audio)>=48000*78.45
assert energy(73.,74.3)>100 and energy(74.7,75.4)<2 and energy(75.7,77.9)>100
check_bar("sunset", 72.5, 1)

assert len(audio)>=48000*84.95
assert energy(79.,80.3)>100 and energy(80.7,81.4)<2 and energy(82.7,84.3)>100
assert energy(84.7,84.95)<2
check_bar("day_off", 78.5, 1)

# The bell contacts its rim every half cycle, then settles quietly.
assert len(audio)>=48000*96.95
left, right = balance(85.1), balance(89.1)
print(f"Engine bell pan {left:+.1f} / {right:+.1f} dB")
assert left>2 and right< -2
for start, count in ((85.,2), (89.,4), (93.,1)):
    for hit in range(count):
        at = start+0.24+hit*0.48
        assert energy(at+.04,at+.16)>max(1000,1.5*energy(at-.16,at-.04))
assert energy(87.85,88.95)<2 and energy(92.78,92.95)<2
assert energy(93.7,96.9)<2

# Three passengers, two trucks, then mute on the coach steps.
assert len(audio)>=48000*107.45
boots, wheels = balance(97.), balance(100.5)
print(f"Boarding pan {boots:+.1f} / freight {wheels:+.1f} dB")
assert boots>2 and wheels< -2
for start in (97.,104.):
    assert energy(start,start+.5)<2
    assert energy(start+.58,start+.7)>1000 and energy(start+.75,start+.95)>1000
for guest in range(3):
    floor = 97.+guest*.63+1.19
    assert energy(floor-.04,floor+.2)>1000
assert energy(99.9,101.1)<2
for cart in range(2):
    for joint in (.73,.92,1.12,1.27):
        at = 100.5+cart*.83+joint
        assert energy(at-.05,at+.08)>1000
assert energy(103.,103.95)<2 and energy(105.2,107.4)<2

# The desk pool stays centered and gives each short sound a quiet tail.
assert len(audio)>=48000*110.45
for i, name in enumerate(("page", "punch", "letter", "page and punch", "interrupted letter")):
    # Actions run before the frame is written. Include the leading
    # frame so the short attack of the punch is inside the window.
    at = 107.5 + i*.5 - 1/24
    level = energy(at,at+.20)
    hit = audio[round(48000*at):round(48000*(at+.2))]
    assert hit[::2] == hit[1::2]
    print(f"{name} RMS {level**.5:.1f}")
    assert 1000 < level < 1000000 and energy(at+.36,at+.47)<2
assert energy(109.76,110.45)<2

# The yard shares the desk voices. Check a move, its reversal and
# pickups from all three tracks, with silent actions on either side.
assert len(audio)>=48000*113.95
assert energy(110.5,110.9)<2 and energy(113.5,113.95)<2
for i, action in enumerate(("Lift 1", "Set down", "Undo", "Lift 2", "Lift 3")):
    at = 111 + i*.5 - 1/24
    level = energy(at,at+.23)
    print(f"{action} RMS {level**.5:.1f}")
    assert 1000 < level < 1000000 and energy(at+.32,at+.46)<2
    if action.startswith("Lift"):
        # Identify the higher of the two pickup clicks in the recorded mix.
        hit = audio[round(48000*at):round(48000*(at+.22)):2]
        def strength(pitch):
            phase = -1j*tau*728*pitch/24000
            return abs(sum(value*exp(phase*j) for j,value in enumerate(hit)))
        tones = [strength(pitch) for pitch in (.88,1.10,1.32)]
        assert tones.index(max(tones))==int(action[-1])-1

# Inés plays twelve notes with a centered mandolin and a guitar to the
# right. Distinguish the three fingerings by both strings below middle C.
assert len(audio)>=48000*120.95
assert energy(114.1,114.4)<2 and energy(120.35,120.95)<2
chords = {0:(50,54), 2:(47,54), 5:(50,54), 7:(50,54), 10:(50,57), 11:(50,54)}


def amplitude(samples, midi):
    frequency = 440 * 2 ** ((midi-69)/12)
    phase = -1j*tau*frequency/24000
    return abs(sum(x*exp(phase*i) for i,x in enumerate(samples)))/len(samples)


previous = 0.
for beat, digit in enumerate("324211232421"):
    start = 114.5 + beat*.5
    end = start+(.10 if beat==11 else .25)
    hit = audio[round(48000*start):round(48000*end)]
    left, right = hit[::2], hit[1::2]
    pitches = [amplitude(left, midi) for midi in (62,66,69,71)]
    lead = pitches[int(digit)-1]
    side = [r-l for l,r in zip(left,right)]
    bass = {note: amplitude(side,note) for note in (47,50,54,57)}
    print(f"Duet beat {beat+1} lead {lead:.1f} guitar", [round(x,1) for x in bass.values()])
    assert lead==max(pitches) and lead>50
    if beat in chords:
        assert set(sorted(bass,key=bass.get)[-2:])==set(chords[beat])
        assert min(bass[note] for note in chords[beat])>40
        assert 0.05*lead < max(bass.values()) < 0.4*lead
    else:
        # Let a chord ring out. Half a second later even the low B
        # must have decayed by at least 12 dB without a new attack.
        assert max(bass.values()) < max(4., previous*.25)
    previous = max(bass.values())

# Freight card, check and loop. The loop ends with an isolated pencil tap.
assert len(audio)>=48000*124.45
assert energy(121,121.4)<2 and energy(123.72,124.45)<2
for i, action in enumerate(("Slide", "Check", "Slide", "Loop", "Slide and loop")):
    at = 121.5 + i*.5 - 1/24
    level = energy(at,at+.2)
    print(f"{action} RMS {level**.5:.1f}")
    assert 1000 < level < 1000000 and energy(at+.38,at+.46)<2
    if action in ("Check", "Loop"):
        sweep = energy(at+.14,at+.18)
        tap = energy(at+.27,at+.31)
        if action=="Check":
            assert sweep>10000 and tap<sweep*.1
        else:
            assert tap>10000 and tap>energy(at+.21,at+.24)

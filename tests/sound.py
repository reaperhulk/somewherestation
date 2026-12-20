"""Generate original 22 kHz mono station effects. No external sample libraries."""
import array
import json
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


def steam(stroke):
    # Steam expands through the nozzle then disperses. Vary the two
    # cylinders and both ends of each stroke without a repeated noise loop.
    chest = rumble = 0.
    def pulse(t, noise):
        nonlocal chest, rumble
        chest += (noise-chest)*(.39 if stroke%2 else .31)
        rumble += (chest-rumble)*.11
        jet = .36*noise + 1.22*chest + 2.3*rumble
        body = .079*sin(tau*((91+stroke*4)*t-53*t*t))
        attack = (1-exp(-66*t))**2
        return attack*exp(-t*(10.5+stroke*.85))*(jet+body)
    return pulse


def clack(t, noise):
    return exp(-48*t)*(noise*0.66+0.19*sin(tau*324*t)+0.11*sin(tau*676*t))


Path('audio').mkdir(exist_ok=True)
render('whistle',2,whistle)
render('bell',2,bell)
render('exhaust',0.29,steam(0))
render('clack',0.12,clack)


def water(t, noise):
    # The swing takes 450 ms. Open the valve over the filler neck,
    # close it before raising the arm, then catch the counterweight.
    hoist = 0.038*noise*(sin(tau*t/0.9)**2 if t<0.45 or t>1.89 else 0)
    strike = sum(clack(t-at, noise)*gain for at,gain in
                 [(0,.56),(.45,.88),(1.82,.54),(2.29,.64)] if t>=at)
    if t<.45 or t>1.88:
        return hoist+strike
    t -= .45
    flow = min(1, t*9) * min(1, (1.43-t)*6)
    surge = 0.76 + 0.18*sin(39*t) + 0.06*sin(114*t)
    ring = sin(tau*(154*t+51*t*t)+0.34*sin(65*t))
    return flow*surge*(0.77*noise+0.065*ring) + strike


def waltz(filename="fair", solo=None):
    """Score a short original 3/4 dedication for two cornets and low brass."""
    beat = 60/112
    mix = [0.0] * int(14*RATE)
    def horn(start, key, length, gain, color):
        first = round(RATE*(start*beat+rng.uniform(0,0.015)))
        duration = length*beat
        hz = 440*2**((key-69+rng.uniform(-0.045,0.045))/12)
        for i in range(round((duration+0.13)*RATE)):
            t = i/RATE
            # Attack bends up to pitch. A small vibrato enters on held notes.
            phase = tau*hz*(t+0.00085*exp(-42*t)+0.000098*min(1,4*t)*sin(31*t))
            attack = 1-exp(-52*t)
            envelope = gain*attack*exp(-19*max(0,t-duration))*(0.85+0.15*exp(-6*t))
            partials = (sin(phase)+0.66*sin(2*phase)+0.34*sin(3*phase)
                        +color*attack*(0.28*sin(4*phase)+0.12*sin(5*phase)))
            mix[first+i] += envelope*partials

    # Each bar pairs a bass root and two offbeats with the cornet line.
    bars = [
        (39,55,58,[(67,1),(70,1),(75,1)]),
        (39,55,58,[(74,0.5),(72,0.5),(70,1.8)]),
        (44,56,60,[(72,1),(75,1),(77,1)]),
        (46,53,62,[(74,2),(70,1)]),
        (39,55,58,[(67,1),(70,0.5),(72,0.5),(75,1)]),
        (44,56,60,[(80,1.4),(79,0.5),(77,1)]),
        (46,53,62,[(75,1),(74,1),(70,1)]),
        (39,55,58,[(75,2.75)])]
    for bar,(root,third,fifth,notes) in enumerate(bars):
        start = bar*3
        if solo:
            notes = [(key,1) for key in solo[start:start+3]] if bar<7 else [(solo[start],2.75)]
            # Give her the first two bars to herself.
            if bar < 2:
                for key,length in notes:
                    horn(start,key,.88,.175,1)
                    start += length
                continue
        horn(start,root,0.85 if bar<7 else 2.7,0.136,0.14)
        for offset in ([1,2] if bar<7 else [0]):
            for key in (third,fifth):
                horn(start+offset,key,0.49 if bar<7 else 2.68,0.071,0.47)
        for key,length in notes:
            horn(start,key,length*0.9,0.175,1)
            start += length
    def sample(t, noise):
        i = round(t*RATE)
        return mix[i] + (0.18*mix[i-2183] if i>=2183 else 0.0)
    render(filename, 13.7, sample)


# Preserve the original noise sequence for the score and telegraph.
for _ in range(round(1.65*RATE)):
    rng.random()
waltz()


def sounder(length):
    # A key strike pulls the armature down, then the spring lifts it back.
    def strike(t, noise):
        down = exp(-54*t)*(noise*0.63+0.29*sin(tau*670*t)+0.18*sin(tau*1594*t))
        if t<length:
            return down
        u = t-length
        return down+exp(-63*u)*(noise*0.43+0.34*sin(tau*915*u)+0.17*sin(tau*2096*u))
    return strike


render("dot",0.21,sounder(.083))
render("dash",0.38,sounder(.249))

render("water",2.36,water)

for i in range(1,4):
    render("exhaust"+str(i),.34,steam(i))


def splice(t, noise):
    # Wheel on the head of a jointed rail. A second faint tick comes
    # from the opposite rail, followed by the short ring of the steel.
    attack = exp(-115*t)*(.86*noise+.29*sin(tau*362*t))
    ring = sum(amp*exp(-t*decay)*sin(tau*freq*t) for freq,amp,decay in
               [(735,.12,46),(1287,.075,39),(2044,.061,31),(3162,.048,53)])
    return attack+ring+(noise*.34*exp(-110*(t-.011)) if t>.011 else 0)


def trestle(t, noise):
    timber = sum(amp*exp(-t*decay)*sin(tau*freq*t) for freq,amp,decay in
                 [(81,.22,19),(137,.18,29),(268,.17,24),(439,.081,32)])
    return splice(t,noise)*.63+timber+.19*noise*exp(-28*t)


render("joint",.145,splice)
render("trestle",.25,trestle)


def clock(t, noise):
    # Hammer lift and the beating of two nearly coincident gong modes.
    lift = (.17*noise+.09*sin(tau*186*t))*exp(-86*t)
    u = t-.042
    if u<0:
        return lift
    ring = sum(amp*exp(-decay*u)*sin(tau*freq*u) for freq,amp,decay in
               [(391,.31,2.9),(392.4,.22,3.1),(776,.14,4.6),
                (1037,.11,6),(1575,.083,9),(2060,.075,15)])
    return lift+min(1,450*u)*(ring+.27*noise*exp(-115*u))


render("clock",1.6,clock)


def greeting(t, noise):
    # Two short pulls. Pressure dips a little on the second.
    second = t >= .37
    u = t-.37 if second else t
    release = max(0, u-(.23 if second else .145))
    pressure = min(1,u*22)*exp(-release*21)
    pitch = (u-.0034*(1-exp(-30*u))-.21*release**2)*(.992 if second else 1.)
    pipes = sum(.2*sin(tau*f*pitch)+.046*sin(2*tau*f*pitch) for f in (372,456,551))
    return pressure*(pipes+.18*noise)


def reflection(name):
    # Filter the direct recording once. The delayed returns live in a
    # separate mono clip so Godot can pan the canyon independently.
    with wave.open(str(Path("audio")/(name+".wav")), "rb") as source:
        pcm = array.array("h", source.readframes(source.getnframes()))
    wall = array.array("h", [0])*(len(pcm)+RATE)
    for delay, gain, cutoff in ((.32,.63,.31),(.376,.34,.19),(.57,.27,.17),
                                (.645,.17,.12),(.81,.12,.09),(.933,.08,.08)):
        at = round(delay*RATE)
        filtered = 0.
        for i, x in enumerate(pcm):
            filtered += cutoff*(x-filtered)
            wall[at+i] += round(filtered*gain)
    with wave.open(str(Path("audio")/(name+"_echo.wav")), "wb") as out:
        out.setparams((1,2,RATE,0,"NONE","not compressed"))
        out.writeframes(wall.tobytes())


render("greeting",.89,greeting)
for call in ("whistle","greeting"):
    reflection(call)


def engine_bell(t, noise):
    # Bronze hum, prime, minor third and fifth. A slightly split rim
    # gives the tail a slow beating distinct from the station clock.
    partials = [(246, .078, 1.8), (491, .21, 2.1), (493.6, .16, 2.45),
                (586, .114, 3.0), (741, .071, 3.1), (985, .112, 3.2),
                (1322, .088, 4.3), (1787, .048, 5.), (2630, .036, 7.6)]
    body = sum(a*sin(tau*f*t)*exp(-d*t) for f,a,d in partials)
    return body + exp(-73*t)*(.31*noise+.11*sin(tau*158*t))


render("engine_bell", 1.86, engine_bell)


def boot(t, noise, nosing):
    # A heel compresses the board, followed by the softer sole. A tread
    # on the coach has a short brass edge that rings above the timber.
    sole = max(0., t-.029)
    hit = (.34*noise*exp(-75*t)+.23*sin(tau*(143*t-98*t*t))*exp(-31*t)
           +.13*sin(tau*319*t)*exp(-45*t)+.074*sin(tau*527*t)*exp(-59*t))
    hit += min(1,sole*390)*exp(-54*sole)*(.28*noise+.12*sin(tau*197*sole))
    if nosing:
        hit += .049*sin(tau*1069*t)*exp(-22*t)+.031*sin(tau*1721*t)*exp(-26*t)
    return hit


def caster(t, noise):
    # Paired wheel rims cross the joint just apart. The ramp flexes
    # under the load, then the loose ironwork rattles back into place.
    sound = .15*sin(tau*(116*t-53*t*t))*exp(-23*t)
    for delay, amplitude in [(0,1),(.009,.67),(.043,.23)]:
        u = t-delay
        if u>0:
            sound += amplitude*min(1,800*u)*(.47*noise*exp(-98*u)
                      +.17*sin(tau*397*u)*exp(-43*u)+.081*sin(tau*1273*u)*exp(-28*u)
                      +.047*sin(tau*1926*u)*exp(-54*u))
    return sound


render("board", .18, lambda t, noise: boot(t, noise, False))
render("tread", .22, lambda t, noise: boot(t, noise, True))
render("caster", .24, caster)


def paper(envelope):
    # A leaf flexes, slides and lands flat. A folded letter has a
    # second, shorter pull as the last crease opens.
    strokes = [(.002, .105, .67), (.086, .129, 1.)] if envelope else [(.003, .136, .89)]
    land = .209 if envelope else .129
    smooth = previous = 0.
    def sample(t, noise):
        nonlocal smooth, previous
        smooth += (noise-smooth)*.19
        fibre = noise-previous
        previous = noise
        value = 0.
        for start, duration, force in strokes:
            x = (t-start)/duration
            if 0 < x < 1:
                arc = sin(tau*.5*x)**1.4
                flutter = .83+.17*sin(tau*(3*x+4*x*x))
                value += force*arc*flutter*(1.24*smooth+.25*noise+.29*x*fibre)
        for start, level in [(land, 1.), (land+.019, .32)]:
            u = t-start
            if u>0:
                value += level*min(1,u*900)*exp(-62*u)*(.49*noise+.22*sin(tau*(218*u-430*u*u)))
        return value
    return sample


def punch(t, noise):
    # Jaws meet through card stock, followed by the return spring.
    value = 0.
    for delay, strength, tone in [(0,.56,497),(.012,1.,264),(.069,.41,831)]:
        u = t-delay
        if u>0:
            value += strength*min(1,900*u)*(.64*noise*exp(-140*u)
                     + .32*sin(tau*tone*u)*exp(-71*u)
                     + .10*sin(tau*2143*u)*exp(-48*u))
    return value


render("leaf", .20, paper(False))
render("unfold", .28, paper(True))
render("punch", .17, punch)


def boxcar(contacts):
    # A wooden wheel releases with a light click. Setting down the
    # two axles excites the lower modes of the hollow board.
    def sample(t, noise):
        result = 0.
        for start, pitch, force in contacts:
            u = t-start
            if u <= 0:
                continue
            wood = sum(gain*sin(tau*pitch*ratio*u)*exp(-decay*u)
                       for ratio, gain, decay in [(1., .33, 34), (2.71, .16, 49), (4.4, .09, 76)])
            result += force*min(1, u*1150)*(wood+.43*noise*exp(-123*u))
        return result
    return sample


render("lift", .15, boxcar([(0, 542, .48), (.025, 728, .62)]))
render("set_down", .21, boxcar([(0, 365, .78), (.037, 244, .91), (.059, 465, .21)]))
render("roll_back", .26, boxcar([(0, 470, .5), (.044, 383, .57), (.107, 294, .7)]))


def tag(t, noise):
    # Stiff card slides over wood and pulls the little brass eyelet taut.
    slide = .39*noise*sin(tau*.5*min(1,t/.156))**2*(1+.24*sin(tau*71*t))
    u = max(0,t-.122)
    ring = .13*sin(tau*1820*u)+.054*sin(tau*2990*u)
    return slide + ring*exp(-36*u) + .19*sin(tau*302*u)*exp(-54*u)


def pencil(strokes):
    def sample(t, noise):
        sound = 0.
        for start, duration, pressure in strokes:
            u = t-start
            if not 0 < u < duration:
                continue
            # Tip touches down, then catches on the grain as pressure changes.
            tap = .17*sin(tau*614*u)*exp(-115*u)
            grain = 1+.28*sin(tau*(108*u+191*u*u))+.17*sin(tau*61*u)
            sound += pressure*(tap + .48*noise*grain*sin(tau*.5*u/duration))
        return sound
    return sample


render("tag", .26, tag)
render("check_mark", .30, pencil([(0,.061,.87),(.085,.185,1.)]))
render("loop_mark", .34, pencil([(0,.20,.91),(.252,.054,1.)]))


# Keep the cornet animation and the two passenger encores on one score.
for name, line in zip(("glass", "mistake"), ("GLASS", "MISTAKE")):
    prefix = f"const {line} := "
    notes = next(json.loads(row[len(prefix):]) for row in Path("players.gd").read_text().splitlines()
                 if row.startswith(prefix))
    assert len(notes)==24 and notes[-3:]==[75]*3
    waltz(name, notes)


# A steam-driven brake compressor reverses under pressure. The return
# stroke seats a smaller valve. Leave space for the water and engine bell.
def compressor(returning):
    body = 0.
    def sample(t, noise):
        nonlocal body
        body += .16*(noise-body)
        pitch = 1.16 if returning else 1.
        knock = .33*sin(tau*pitch*(102*t+.85*(1-exp(-38*t))))*exp(-26*t)
        seat = (.15*sin(tau*537*pitch*t)+.08*sin(tau*1231*t))*exp(-55*t)
        puff = (.47*noise+1.23*body)*min(1, t*60)*exp(-17*t)
        return (knock+seat+puff)*(.82 if returning else 1.)
    return sample


render("compress", .235, compressor(False))
render("return_stroke", .235, compressor(True))

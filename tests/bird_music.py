"""A Little Air, two readings of the clinic mobile from left to right."""
import subprocess
import numpy as np
import instruments as band

band.SIZE = band.RATE * 12
band.mix = np.zeros((band.SIZE, 2))
# Two bars of 6/8 per carving. The wren trills and the finch descends.
# The jay calls in fourths. The quail answers twice on the low reed.
calls = [
    [(0, 78, 1.5), (2, 81, .55), (2.65, 83, .5), (3.3, 81, 1.4), (6, 78, 2.3), (9, 76, 1.2)],
    [(0, 81, 2.), (3, 78, 1.6), (5, 76, .7), (6, 74, 3.4)],
    [(0, 71, 1.7), (2, 76, 2.4), (6, 69, 1.8), (8, 74, 2.4)],
    [(0, 62, 1.2), (1.8, 66, .9), (3, 69, 2.), (6, 62, 1.2), (7.8, 66, .9), (9, 69, 1.8)],
]
chords = [(50, 57, 62, 66), (47, 54, 59, 62), (43, 50, 59, 62), (45, 52, 57, 61), (50, 57, 62, 66)]
for name, order in [('wren', [0, 3, 2, 1]), ('finch', [1, 2, 3, 0])]:
    for bar, chord in enumerate(chords):
        start = .10 + bar * 2.4
        for j, string in enumerate([0, 2, 3, 1, 3, 2, 0, 2, 3, 1, 3, 2]):
            if bar == 4 and j > 5:
                break
            band.play(start+j*.2, chord[string], .53 if j%3 == 0 else .29,
                      .27 if j%3 == 0 else .15, -.23, 'guitar')
        if bar == 4:
            for j, note in enumerate([69, 66, 62]):
                band.play(start+j*.31, note, .62, .14, .12, 'flute')
            band.play(start+.62, 74, .88, .13, .39, 'hammer')
            continue
        bird = order[bar]
        pan = (bar-1.5)*.32
        for beat, note, beats in calls[bird]:
            band.play(start+beat*.2, note, beats*.2, .108, pan, 'reed' if bird == 3 else 'flute')
        for j in (0, 6):
            band.play(start+j*.2, chord[2+j//6]+12, .62, .091, .28, 'hammer')
    path = 'bird_'+name
    band.save(path)
    blob = subprocess.check_output(['ffmpeg','-v','error','-i','audio/'+path+'.ogg','-f','f32le','-'])
    pcm = np.frombuffer(blob,'<f4').reshape(-1,2)
    assert len(pcm) == band.SIZE and abs(pcm).max() < .94
    assert np.min(np.sqrt(np.mean(pcm.reshape(5,-1)**2, axis=1))) > .045

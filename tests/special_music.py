"""Render five original sixteen-second scores with NumPy and FFmpeg."""
from instruments import play, save

# The long way home. A fingerpicked guitar in six, with a second player
# answering the rising fourth halfway through each measure.
sunset = [
    (38, 54, 57, 62, 66, 69), (35, 54, 59, 62, 71, 69),
    (43, 55, 59, 62, 67, 66), (45, 52, 57, 61, 64, 61),
    (38, 54, 57, 62, 66, 69), (43, 55, 59, 62, 71, 74),
    (45, 52, 57, 61, 73, 69), (38, 54, 57, 62, 74, 69)]
for i, (bass, a, b, c, high, answer) in enumerate(sunset):
    for j, key in enumerate([bass, b, a, c, a, b]):
        if i == 7 and j > 3:
            break
        play(2*i+j/3, key, 1.3 if not j else .59, .9 if not j else .47, -.32, "guitar")
    play(2*i+.33, high, .92, .92, .29, "guitar")
    play(2*i+1.32, answer, .62, .75, .29, "guitar")
save("sunset")

# An open door. Muted brass passes a descending line from one side to
# the other over long bass notes. The middle phrases lift into B flat.
lamp = [
    (39,55, [(70,.9),(67,.85)]), (44,56, [(65,.43),(67,.4),(68,.94)]),
    (46,53, [(65,.84),(62,.89)]), (39,55, [(63,1.72)]),
    (43,58, [(70,.42),(72,.44),(74,.92)]), (44,60, [(75,1.36),(72,.42)]),
    (46,53, [(70,.42),(68,.42),(65,.45),(62,.42)]), (39,55, [(63,1.36)])]
for i, (bass, alto, melody) in enumerate(lamp):
    play(i*2, bass, 1.65, .46, -.05, "horn")
    play(i*2+.18, alto, 1.34, .29, .37 if i < 4 else -.37, "horn")
    at = i*2
    for key, length in melody:
        play(at, key, length, .59, -.26 if i < 4 else .26, "horn")
        at += round(length*2)/2
save("lamplight")

# The morning round. A hammered dulcimer chases the flute in thirds.
dawn = [
    (43,59, [67,69,71,74]), (38,57, [76,74,69,0]),
    (40,55, [71,74,76,79]), (36,52, [76,72,67,0]),
    (43,59, [74,71,69,67]), (45,60, [69,72,76,74]),
    (38,54, [69,66,62,69]), (43,59, [67,0,0,0])]
for i, (bass, third, notes) in enumerate(dawn):
    play(2*i, bass, 1.48, .8, -.12, "guitar")
    for j, key in enumerate(notes):
        if key:
            play(2*i+.5*j, key, 1.27 if i==7 else .39, .49, .24, "flute")
        if i<7 or j<2:
            play(2*i+.5*j+.19, third+(12 if j%2 else 0), .57, .53, -.43, "hammer")
save("dawn")

# Homeward. The games round hops on the offbeat. The singing round
# stretches its first four notes into a flute and horn duet.
for songs in [False, True]:
    chords = [(41,57,60), (36,55,64), (38,53,57), (34,53,62),
              (41,57,60), (34,53,62), (36,55,64), (41,57,60)]
    tune = [(65,69,72,69), (67,64,60,62), (65,69,74,72), (70,65,62,60),
            (65,69,72,77), (74,70,65,62), (64,67,72,70), (69,67,65,0)]
    for i, (bass, third, fifth) in enumerate(chords):
        bar = i*2
        play(bar, bass, 1.42, .82, -.21, "guitar")
        if songs:
            play(bar+.08, third, 1.61, .29, -.42, "horn")
            play(bar, tune[i][0], .92, .43, .29, "flute")
            play(bar+1, tune[i][2], .81, .39, .29, "flute")
            play(bar+.54, fifth, .79, .44, -.13, "guitar")
        else:
            for j, note in enumerate(tune[i]):
                if note:
                    play(bar+.5*j, note, .39, .71, .35, "hammer")
                if i < 7:
                    play(bar+.5*j+.23, [third, fifth][j%2], .29, .61, -.42, "guitar")
    save("round" if songs else "hop")

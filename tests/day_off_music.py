"""Render the stationmaster's day off with NumPy and FFmpeg."""
from instruments import play, save

# Nine small knocks on the counter. The flute picks up the last one,
# then gives the tune to the brass as the train comes home.
for town, chord in enumerate([(62, 66, 69), (59, 62, 67), (61, 64, 69)]):
    for j, key in enumerate(chord):
        play(town*1.25+j*.36, key, .64, .58, (town-1)*.35, "hammer")
for bar, (bass, fifth, notes) in enumerate([
    (38, 57, [69, 74, 73]), (35, 54, [71, 66, 62]),
    (43, 62, [67, 71, 74]), (40, 59, [76, 74, 71]),
    (45, 64, [69, 73, 76]), (38, 57, [74])]):
    at = 4 + bar*2
    play(at, bass, 1.55, .77, -.16, "guitar")
    play(at+.58, fifth, .89, .51, -.35, "guitar")
    for j, key in enumerate(notes):
        play(at+[0, .75, 1.25][j], key, 1.36 if bar==5 else [.61,.37,.53][j],
             .43, .21, "flute" if bar<4 else "horn")
    if bar>=2:
        play(at+.12, notes[0]-12, 1.22, .32, -.32, "horn" if bar<4 else "flute")
save("day_off")

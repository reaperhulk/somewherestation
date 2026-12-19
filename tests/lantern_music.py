"""Six original accompaniments for the depot lantern slides."""
from instruments import play, save

# Each line pairs an eight-bar bass with a melody. A zero leaves a rest.
# In the faster tunes the second half of each beat answers the first.
pieces = [
    ("moon", "guitar", "flute", [38, 43, 38, 45, 35, 43, 45, 38],
     [[66,69,73], [74,71,69], [66,0,62], [64,66,69],
      [71,74,78], [76,74,71], [69,64,61], [62,0,0]]),
    ("trout", "hammer", "guitar", [36, 41, 38, 43, 36, 41, 43, 36],
     [[72,76,79,0,76,72], [69,0,72,77,76,72], [74,77,81,0,77,74], [71,74,79,74,71,67],
      [64,67,72,76,79,84], [81,77,72,0,69,72], [71,67,74,71,79,74], [72,67,64,60,0,0]]),
    ("riverboat", "guitar", "horn", [41, 41, 46, 41, 38, 43, 36, 41],
     [[60,0,60,65], [69,0,67,65], [62,65,70,0], [69,0,65,60],
      [62,0,65,69], [70,74,70,67], [64,67,72,70], [69,65,0,0]]),
    ("pass", "hammer", "flute", [40, 38, 36, 35, 40, 36, 38, 40],
     [[71,76,0,79], [78,0,74,69], [67,72,76,0], [75,0,71,0],
      [76,79,83,0], [84,79,76,72], [74,0,78,81], [79,76,0,0]]),
    ("hand", "guitar", "hammer", [43, 38, 40, 36, 43, 36, 38, 43],
     [[67,69,71,72,74], [78,74,69,0,0], [67,71,74,76,79], [76,72,67,0,0],
      [71,74,79,81,83], [84,83,81,79,76], [78,76,74,72,69], [67,0,0,0,0]]),
    ("last_show", "guitar", "horn", [38, 45, 43, 38, 35, 43, 45, 38],
     [[62,66,69], [73,71,69], [67,71,74], [78,74,69],
      [71,74,78], [79,78,74], [73,69,64], [62,0,0]]),
]

for name, backing, lead, bass, melody in pieces:
    for bar, (root, notes) in enumerate(zip(bass, melody)):
        at = 2*bar
        play(at, root, 1.56, .85, -.29, "guitar")
        if bar < 7:
            for beat, step in enumerate([7, 12, 19]):
                play(at+(beat+1)*.5, root+step, .71, .43, -.28, backing)
        length = 2/len(notes)
        for j, pitch in enumerate(notes):
            if not pitch:
                continue
            hold = length*.83 if bar < 7 else .78
            play(at+j*length, pitch, hold, .68, .26, lead)
            if name == "last_show":
                play(at+j*length+.07, pitch+12, hold, .22, -.09, "flute")
    save("slide_"+name)

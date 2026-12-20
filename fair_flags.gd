extends RefCounted

# One pennant for each guest group and freight destination. The first
# row of stitches comes from ordinary fair invitations. Later rides need
# an explicit commission, so unrelated paid trips leave the line alone.
const STORIES := [
	["A backward R","Edith inks the type on both sides of the cloth. From the train the R reads right. From the platform it kicks up a heel."],
	["Orchard ink","The printers rub a fallen apple over the type. Inés recognizes her tree by the little wormhole in the O."],
	["An extra verse","Edith sets the chorus in type. A loose E falls out at every crossing. By the hill the whole car is singing in vowels."],
	["The last copy","A carrier folds the last Gazette into a boat. It gets all the way to the mill before anybody reads the flood warning."],
	["The paper nest","A wren takes a strip of the orchard news. The carriers bring her the weather page to finish the roof."],
	["Morning rounds","Each porch gets a paper and a different note on a tin whistle. By the last porch the street knows the scale."],
	["A red thumb","Inés stamps six apples in the margin of the fair program. Only five fit. She carries the sixth home on her thumb."],
	["One shy tree","A picker finds a tree with one apple. They tie a bow to the stem and let it ride to the fair on the strongest pair of shoulders."],
	["The apple bell","Mr. Bell hangs an apple inside a cracked bell. It gives one soft knock. The pickers vote it the sweetest sound on the hill."],
	["A sealed verdict","The judges send their verdict to the Gazette in a pie tin. Edith has to eat her way through the crust to get at it."],
	["Three blue ribbons","One ribbon for the filling, one for the crust, one for the little fork marks. The judges ask the cook for the name of her fork."],
	["A rest for pie","The judges put a rest in the middle of the march. Precisely long enough for a bite. Mr. Bell pencils in a repeat."],
	["A brass edition","The quartet plays the headlines from a moving coach. The news is a day old by the time the bass gets to the end of the column."],
	["Windfall","A pear lands in the big horn. The bass player tips it out and plays the same low note again. He keeps the pear for luck."],
	["The fifth chair","The quartet leaves an empty chair for the echo. Halfway through the last tune a boy climbs up and sings its part."],
	["Small print","The children sing the notices in the Gazette. A lost dog hears his name in four parts and trots up to the platform."],
	["A borrowed ladder","The choir borrows a picking ladder. Each child takes a rung. The littlest climbs to the top and gives them their first note."],
	["One long breath","The children hold the final note until the engine answers. The conductor waits, watch in hand, and gives them one more minute."]
]
var dates := []
var commission := -1

func _init():
	dates.resize(18)
	dates.fill(0)

func count() -> int:
	return 18-dates.count(0)

func eligible(s, index: int) -> bool:
	if index not in range(18) or dates[index] or not s.celebrated or s.district.pledge>=0: return false
	var town := index/6
	return s.fair.opened or (s.fair.built[town] and s.fair.guests[town]==index/3%2)

# A possible invitation becomes an errand only when the guest will ride.
func aboard(s, p: int, f: int) -> int:
	if p not in range(3) or f not in range(3): return -1
	var i: int = commission if s.fair.opened else p*6+s.fair.guests[p]*3+f
	return i if eligible(s,i) and i/6==p and i%3==f else -1

func openings(s, p: int, f: int) -> Array:
	if p not in range(3) or f not in range(3): return []
	var result := []
	for i in [p*6+f,p*6+f+3]:
		if eligible(s,i): result.append(i)
	return result

func deliver(s, p: int, f: int, notes: Array):
	var i := aboard(s,p,f)
	if i<0: return
	dates[i] = s.day
	commission = -1
	notes.append("Fair bunting    •    "+STORIES[i][0]+"    /    %d of 18"%count())

func restore(s, data: Variant):
	if not data is Array or data.size()!=2 or not s.integers(data[0],18,0): return
	var seen := {}
	for i in 18:
		var d: int = data[0][i]
		if not d: continue
		if d>=s.day or seen.has(d) or s.fair.guests[i/6]<=i/3%2: return
		if s.charter.dedication and d<s.charter.dedication: return
		if not s.fair.opened and data[0].slice(i/3*3,i/3*3+3).count(0)!=2: return
		seen[d] = true
	dates = data[0].duplicate()
	if s.fair.opened and data[1] is int and data[1] in range(18) and not dates[data[1]]:
		commission = data[1]

extends RefCounted

# A town can hold one half of its current request. The next stamp starts
# a fresh request, so a through train can never carry surplus credit.
const EMPTY := 0
const PEOPLE := 1
const GOODS := 2
const COMPLETE := 3
const LOCAL := [
	["Canyon hikers","Stock hands","Valley musicians"],
	["Printer’s ink","Apple barrels","Brass instruments"]
]
const WAITING := [
	[
		"Marta has her compass out. She needs the stakes to mark the road before the shadows move.",
		"The Ortegas are eating supper on their new porch. They’ve set a bucket under the one patch of open sky.",
		"Edith is setting the first headline by hand. There’s just room for the news that her press has arrived."
	],[
		"Tomás has tied a line between two trees to show where the corral will go. The calves step right over it.",
		"Mrs. Reed’s pupils have claimed the windowsills. Every one of them wants the first desk by the door.",
		"Inés has dug six holes by the creek. The children keep checking to see if the trees have come."
	],[
		"Mr. Bell has the band tuning up on the steps. They all know the first bar. Nobody agrees on the second.",
		"The Diaz brothers have followed the spring down to Main Street. All they need now is a length of pipe.",
		"Dr. Chen has opened the shutters and boiled the kettle. There’s a clean shelf waiting for her supplies."
	]
]
const STORED := [
	[
		"A bundle of stakes lies beside the trail. Somebody has tied a red ribbon to the one meant for the summit.",
		"The tin is stacked behind the Ortega place. A little rain on it and the whole street hears a drumroll.",
		"The press is in the front window. Every passerby stops to read the blank sheet clamped inside it."
	],[
		"The fence posts are lined up at the siding. A meadowlark has already chosen a favorite.",
		"The desks stand in three tidy rows. A fresh pencil waits in the groove of each one.",
		"The depot agent has wrapped the roots in wet sacking. Inés sent word to keep them in the shade."
	],[
		"The band’s new march is here. Our porter can read music, but his whistle only reaches the third line.",
		"The pipes are stacked beside the dry fountain. The children speak into one end and listen at the other.",
		"A white crate has arrived for Dr. Chen. The clinic key hangs beside it on a loop of blue thread."
	]
]

var held := [EMPTY,EMPTY,EMPTY]

func waiting() -> int:
	return 3-held.count(EMPTY)

func after(s, town: int, p: int, f: int) -> int:
	if s.stamps[town]>=3:
		return EMPTY
	return held[town] | (PEOPLE if town==p else EMPTY) | (GOODS if town==f else EMPTY)

func awards(s, p: int, f: int) -> Array:
	var towns := []
	for town in 3:
		if after(s,town,p,f)==COMPLETE:
			towns.append(s.TOWNS[town])
	return towns

func preview(s, p: int, f: int) -> Array:
	var lines := []
	for town in 3:
		var next := after(s,town,p,f)
		if next==COMPLETE:
			lines.append("Stamp for "+s.TOWNS[town])
		elif next!=held[town]:
			lines.append(s.TOWNS[town]+" needs "+("freight" if next==PEOPLE else "passengers")+" next")
	return lines if lines.size() else ["Regular fares only"]

func story(s, town: int) -> String:
	var index: int = s.stamps[town]
	if index>=3:
		return s.LETTERS[town][2]
	if held[town]==EMPTY:
		return "Send both bookings together or split this request across trains. Either half can arrive first."
	return (WAITING if held[town]==PEOPLE else STORED)[town][index]

func deliver(s, p: int, f: int, notes: Array) -> String:
	var earned := []
	var letter := ""
	var opened := []
	for town in 3:
		var next := after(s,town,p,f)
		if next==held[town]:
			continue
		if next==COMPLETE:
			s.stamps[town] += 1
			held[town] = EMPTY
			notes.append("%s stamp    •    %d / 3"%[s.TOWNS[town],s.stamps[town]])
			earned.append(s.TOWNS[town])
			letter = s.LETTERS[town][s.stamps[town]-1]
			notes.append(letter)
		else:
			held[town] = next
			opened.append(s.TOWNS[town])
			notes.append(s.TOWNS[town]+"    •    "+story(s,town))
	if earned.size()==2:
		return "Two stamps    •    "+" and ".join(earned)
	if earned.size()==1:
		return letter
	if opened.size():
		return "Connections in "+" and ".join(opened)+"    •    See Town for waybills."
	return "Regular fares. Your waybills are unchanged."

func restore(data: Variant, stamps: Array):
	if not data is Array or data.size()!=3:
		return
	for i in 3:
		if not data[i] is int or data[i] not in [EMPTY,PEOPLE,GOODS] or (stamps[i]>=3 and data[i]!=EMPTY):
			return
	held = data.duplicate()

func needs(s, town: int) -> String:
	if s.stamps[town]>=3:
		return "All three requests filled"
	if held[town]==PEOPLE:
		return "Needs "+s.CARGO[town][s.stamps[town]].to_lower()
	if held[town]==GOODS:
		return "Waiting for "+s.PEOPLE[town][s.stamps[town]]
	return "Send both together or over two trips"

func route(s, town: int) -> int:
	if s.stamps[town]>=3:
		return -1
	if held[town]==EMPTY:
		return town*4
	var other := 0 if held[town]==PEOPLE else 1
	var best := -1
	var score := -1
	for i in 3:
		if s.manifest[other]>=0 and s.manifest[other]!=i:
			continue
		var p := i if other==0 else town
		var f := town if other==0 else i
		var value: int = s.pair_quote(p,f)
		if i!=town and s.stamps[i]<3:
			if after(s,i,p,f)==COMPLETE:
				value += 100
			elif held[i]==EMPTY:
				value += 50
		if value>score:
			score = value
			best = p*3+f
	return best

extends RefCounted

# The crew lends each host a little room aboard an ordinary service.
# Rotate through the three sets of hosts in the order on the special ticket.
const GIFTS := [
	["A trail map","A paper ridge"],
	["A blue tile","Warm tortillas"],
	["Place cards","A printed menu"],
	["An oat sack","A pony bell"],
	["A slate","Two pencils"],
	["Star apples","Apple ribbons"],
	["A cornet","A songbook"],
	["A water jug","A mule blanket"],
	["Peppermints","A biscuit tin"]
]
const MOMENTS := [
	["Marta draws a dotted line all the way to the pie.","Marta folds the menu into a mountain to keep it upright."],
	["Elena sets the hot pot on a square of blue sky.","Elena slips a warm tortilla into every jacket pocket."],
	["Edith prints a place card for the engine. It sits at the head.","Edith puts dessert first in very large type."],
	["Ben fills the pony’s nosebag before he fills his plate.","Ben muffles the bell and whispers the pony over."],
	["Mrs. Reed chalks a mouse at the wheel of the pie wagon.","Two pencils tap on the jug until the whole table joins in."],
	["Inés cuts a star into each slice of apple.","Inés ties a curl of peel around every cup."],
	["The little soloist plays to the hills. Even the cook sits down.","Mr. Bell gives you the first two bars. This time you get them right."],
	["Ramón cools the jug in the shade of a cottonwood.","Ramón spreads a blanket. The mule claims the best corner."],
	["The nurse saves a mint for the doctor’s ride home.","Dr. Chen sends the tin around. A biscuit comes back for her."]
]
const PLACES := ["The red ledge","The orchard","The river bend"]
const ENDINGS := [
	"On the ledge above Red Bluff, the crew watches the sun climb back up the far wall as the valley falls into shade.",
	"Somebody shakes a branch in Cottonwood. Three apples land on the cloth. The fourth rolls into the engineer’s hat.",
	"At Silver Bend the children float a paper boat. The crew follows it down the bank until the first stars come out."
]
var visits := [0,0,0]
var dates := []

func finished() -> bool:
	return dates.size()==3 and 0 not in dates

func number() -> int:
	return visits[0]+visits[1]+visits[2]+(0 if finished() else 1)

func host(town: int) -> int:
	return town*3+(number()-1)%3

func begin(s) -> bool:
	if s.introductions.punched!=7 or (dates.size() and not finished()):
		return false
	dates = [0,0,0]
	return true

func freight(s, town: int) -> int:
	return (town+1+s.seats.choices[host(town)])%3

func matches(s, p: int, f: int) -> bool:
	return dates.size()==3 and p in range(3) and dates[p]==0 and s.district.pledge<0 and f==freight(s,p)

func gift(s, town: int) -> String:
	var i := host(town)
	return GIFTS[i][s.seats.choices[i]]

func deliver(s, town: int) -> String:
	dates[town] = s.day
	if finished():
		visits[town] += 1
		return "Crew picnic    •    "+PLACES[town]+"    •    "+ENDINGS[town]
	return "Crew picnic    •    "+s.letters.WRITERS[host(town)]+"    •    "+gift(s,town)

func restore(s, data: Variant):
	if s.introductions.punched!=7 or not s.integers(data,6,0):
		return
	var days: Array = data.slice(0,3)
	var counts: Array = data.slice(3)
	var last: int = s.introductions.dates.max()
	for count in counts:
		if count>s.day/3: return
	var prior: int = counts[0]+counts[1]+counts[2]
	if 0 not in days:
		if not counts[days.find(days.max())]: return
		prior -= 1
	if prior>(s.day-last-1)/3: return
	for day in days:
		if day and (day<=last+prior*3 or day>=s.day or days.count(day)>1): return
	dates = days
	visits = counts

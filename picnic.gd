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
	votes.fill(-1)
	aboard = -1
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
	aboard = town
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

# Each guest casts one vote for the after-supper entertainment.
const PLANS := [
	[["Hide a trail on the map","Marta marks the pie with an X. Three false trails end at the pickle jar."],
	 ["Sing the names of the passes","Marta puts the steepest climb on the highest note. The engineer takes a very deep breath."]],
	[["Play shadow animals","Elena makes a rabbit with her hands. Her son supplies a remarkably convincing bark."],
	 ["Teach a kitchen round","Elena starts a verse about grinding corn. By the second verse everybody’s hands are turning."]],
	[["Set a newspaper riddle","Edith reads a headline one word at a time. The crew guesses the story before she gets to the verb."],
	 ["Print a chorus","Edith leaves a gap in the last line. Every time around, somebody gets to fill it in."]],
	[["Toss a rope ring","Tomás knots a loop just big enough to fall over a boot. Ben refuses to stand still."],
	 ["Sing a riding tune","Tomás starts at a walk, breaks into a trot and finishes with a snort that wakes the dog."]],
	[["Pass a secret down the line","Mrs. Reed whispers “a little red engine.” The last child reports a fiddle and a pigeon."],
	 ["Keep time with spoons","Mrs. Reed gives the children the offbeat. The grown-ups have to practice theirs twice."]],
	[["Guess the apple by its scent","Inés ties a napkin over the cook’s eyes. He names the orchard and almost gets the tree."],
	 ["Sing a picking song","Inés raises her arms on the high notes. Two children climb up beside her to reach the top branch."]],
	[["Name that sound","Mr. Bell hides behind a blanket. A very good imitation of a steam whistle turns out to be the train."],
	 ["Trade verses with the cornet","Mr. Bell gives the little soloist the last word. She plays it three times, quieter each time."]],
	[["Follow a trail of stones","Ramón lays out a winding trail. The mule moves a stone and saves everyone half a mile."],
	 ["Whistle like a canyon wren","Ramón whistles a little cascade of notes. From the far bank a bird adds the one he missed."]],
	[["Guess which hand","Dr. Chen opens two empty hands. A peppermint drops out of the engineer’s sleeve."],
	 ["Teach a lullaby","Dr. Chen sings the tune she uses on house calls. The fireman is asleep before the second verse."]]
]
const ENCORES := [
	["The ledge games end in a draw. The prize is a seat on the rim, so everyone wins.",
	 "The last note comes back across the canyon. The crew waits until the echo takes its bow."],
	["The orchard champions get first pick of the windfalls. They choose a basket for the train home.",
	 "A low branch makes a fine conductor’s baton. The breeze calls for one more verse."],
	["The ferry boy keeps score in the sand. A wave washes it clean and he declares a rematch.",
	 "Across the river a lantern swings in time. Someone on the night shift knows the song."]
]
var votes := [-1,-1,-1]
var aboard := -1

func vote(town: int, pick: int) -> bool:
	if town not in range(3) or dates.is_empty() or not dates[town]: return false
	if votes[town]!=-1 or pick not in [0,1]: return false
	votes[town] = pick
	return true

func encore() -> String:
	if not finished() or -1 in votes: return ""
	return ENCORES[dates.find(dates.max())][int(votes.count(1)>=2)]

func restore_votes(data: Variant):
	if not data is Array or data.size()!=3: return
	for town in 3:
		if data[town] is int:
			vote(town,data[town])

const HOMEWARD := 3
const RETURN_TRIP := [
	["Marta slips the treasure map into a timetable. There’s a new stop between here and the pie tin.",
	 "Marta sings the passes in reverse. The engineer can manage the downhill part."],
	["Elena’s window rabbit hops from lantern to lantern. Her boy falls asleep before it gets away.",
	 "Elena hums the kitchen round. Three tired children turn imaginary millstones in their laps."],
	["Edith offers tomorrow’s headline as a prize. The winner asks for the funny page instead.",
	 "Edith tries to write the last verse down. The passengers keep improving it."],
	["Tomás hangs the rope ring on a hook. Ben lands his hat in it from two seats away.",
	 "Tomás taps the gallop on the sill. For half a mile the wheels keep up."],
	["Mrs. Reed sends one last secret up the aisle. It reaches the cab as a request for pancakes.",
	 "Mrs. Reed puts the spoons away. The children carry on with their heels."],
	["Inés passes the last apple down the car. Each guess earns a slice until only the stem comes back.",
	 "Inés sings about the top branch. A small hand reaches up to pull the lamp chain."],
	["Mr. Bell asks for the hardest sound of all. The carriage goes perfectly quiet.",
	 "Mr. Bell lets the little soloist lead. He takes the low part for once."],
	["Ramón lines up the stones on the sill. One rolls away and the mule gets a shortcut home.",
	 "Ramón whistles into the dark. Two rows back, a child answers in perfect wren."],
	["Dr. Chen finds a second mint behind the fireman’s ear. This time he’s as surprised as the children.",
	 "Dr. Chen saves the last line for the platform. The fireman wakes up just in time to sing it."]
]
const GOODNIGHTS := [
	["A red pebble rattles out of a boot. The crew puts it on the desk to hold down the scorecard.",
	 "From the steps, the crew sends one last chord up to the ledge. The echo sees them inside."],
	["The engineer tips his hat. An apple drops out and rolls right across the finish line.",
	 "The orchard tune follows the crew indoors. A night clerk picks it up halfway through the verse."],
	["The ferry boy has sent a paper boat ahead. Inside, in very small letters, it says “I won.”",
	 "Across the water, the lantern swings once more. The stationmaster answers with his own."]
]

func homeward(s) -> Array:
	if encore()=="": return []
	var days := dates.duplicate()
	days.sort()
	var lines := []
	for day in days:
		var town := dates.find(day)
		var i := host(town)
		lines.append([s.letters.WRITERS[i]+"    /    "+PLANS[i][votes[town]][0],RETURN_TRIP[i][votes[town]]])
	var last := dates.find(days.back())
	lines.append(["Home from "+s.TOWNS[last],GOODNIGHTS[last][int(votes.count(1)>=2)]])
	return lines

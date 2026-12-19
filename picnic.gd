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

# First complete performance of each goodnight. Store the picnic number,
# boarding order and votes so a replay can use the current live layout.
var tickets := [[],[],[],[],[],[]]

# Mark one missing goodnight without committing to a booking or vote.
const TUNES := ["Skipping game","Singing round"]
var target := -1

func mark(slot: Variant) -> bool:
	if not slot is int or slot not in range(6) or not tickets[slot].is_empty() or visits.max()==0:
		return false
	target = -1 if target==slot else slot
	return true

func reachable() -> bool:
	if target<0 or dates.is_empty() or votes.count(1-target%2)>=2: return false
	var town := target/2
	return dates[town]==0 or (finished() and dates[town]==dates.max())

func advice(s) -> String:
	if target<0: return ""
	var town := target/2
	var tune := target%2
	if not reachable(): return "Next picnic    /    "+PLACES[town]+"    •    "+TUNES[tune]
	if souvenir()==target: return "Ride the Homeward special to keep this ticket."
	var need := 2-votes.count(tune)
	var ballot := "Music chosen" if tune==1 else "Games chosen"
	if finished(): ballot = "Ask the last guest"
	if need>0: ballot = "%d more vote%s for %s"%[need,"" if need==1 else "s","games" if tune==0 else "music"]
	if finished(): return PLACES[town]+"    /    "+ballot
	return "Bring %s last    •    %s"%[s.letters.WRITERS[host(town)],ballot]

func next_guest() -> int:
	if not reachable() or finished(): return -1
	for town in 3:
		if dates[town]==0 and town!=target/2: return town
	return target/2

func collected() -> int:
	return tickets.size()-tickets.count([])

func souvenir() -> int:
	if encore()=="": return -1
	return dates.find(dates.max())*2+int(votes.count(1)>=2)

func punch() -> bool:
	var slot := souvenir()
	if slot<0 or not tickets[slot].is_empty(): return false
	var order := dates.duplicate()
	order.sort()
	if target==slot: target = -1
	tickets[slot] = [number(),dates.find(order[0]),dates.find(order[1]),dates.find(order[2])]+votes
	return true

func restore_tickets(s, data: Variant):
	if not data is Array or data.size()!=6 or dates.is_empty(): return
	var seen := []
	var remaining := visits.duplicate()
	for slot in 6:
		var row = data[slot]
		if not s.integers(row,7,0): continue
		if row[0]<1 or row[0]>visits[0]+visits[1]+visits[2] or row[0] in seen: continue
		var order: Array = row.slice(1,4)
		if 0 not in order or 1 not in order or 2 not in order: continue
		var picks: Array = row.slice(4)
		if picks.max()>1 or order[2]*2+int(picks.count(1)>=2)!=slot: continue
		if not remaining[order[2]]: continue
		if row[0]==number() and (slot!=souvenir() or picks!=votes or dates[order[0]]>dates[order[1]]): continue
		remaining[order[2]] -= 1
		seen.append(row[0])
		tickets[slot] = row.duplicate()

func homeward(s, slot := -1) -> Array:
	var order := []
	var picks := votes
	var round_no := number()
	if slot==-1:
		if encore()=="": return []
		var days := dates.duplicate()
		days.sort()
		for day in days: order.append(dates.find(day))
	else:
		if slot not in range(6) or tickets[slot].is_empty(): return []
		round_no = tickets[slot][0]
		order = tickets[slot].slice(1,4)
		picks = tickets[slot].slice(4)
	var lines := []
	for town in order:
		var i: int = town*3+(round_no-1)%3
		lines.append([s.letters.WRITERS[i]+"    /    "+PLANS[i][picks[town]][0],RETURN_TRIP[i][picks[town]]])
	var last: int = order.back()
	lines.append(["Home from "+s.TOWNS[last],GOODNIGHTS[last][int(picks.count(1)>=2)]])
	return lines

# Two calls per guest. Their first window-seat decision supplies the cadence.
const CALLS := [
	["12134","12343"], ["31324","23234"], ["11231","33214"],
	["13134","13243"], ["42213","21232"], ["32421","12324"],
	["34321","32123"], ["21342","43242"], ["41423","43213"]
]
const CADENCE := ["21","31"]
var songs := 0

func lesson(town: int) -> int:
	if town not in range(3) or votes[town]<0: return -1
	return host(town)*2+votes[town]

func tune(s, slot: int) -> String:
	return CALLS[slot/2][slot%2]+CADENCE[s.seats.choices[slot/2]]

func learned() -> int:
	var count := 0
	for i in 18:
		if songs & (1<<i): count += 1
	return count

func restore_songs(mask: Variant):
	if dates.is_empty() or not mask is int or mask not in range(1<<18): return
	# Hosts repeat every third outing. The current vote can only award
	# its own tune. Each earlier visit could have taught one of the two.
	for i in 9:
		var earlier := (number()-1+2-i%3)/3
		var pair: int = mask & (3<<(2*i))
		var active := lesson(i/3)
		var remaining: int = pair
		if active>=0: remaining &= ~(1<<active)
		if remaining==0 or earlier>=2 or (earlier==1 and remaining!=(3<<(2*i))):
			songs |= pair

# The same three guests return every third picnic. Once a vote is cast
# the other tune has to wait for that guest's next visit.
func outing(slot: int) -> int:
	var town := slot/6
	var offset := posmod(slot/2-host(town),3)
	if offset==0 and votes[town]==1-slot%2: offset = 3
	return number()+offset

func can_play(slot: int) -> bool:
	return slot in range(18) and ((songs & (1<<slot))!=0 or lesson(slot/6)==slot)

# Lead with either five-note call. The other guest tune answers before
# the two-note cadence the passenger chose on their first journey.
const DUETS := [
	["Marta draws a staff across the map. Your last note lands on the pass.",
	 "Marta folds the score. A valley full of tiny black birds rises from the page."],
	["Elena’s boy makes a rabbit bow on the wall. Its long ears keep time.",
	 "Elena brings the hot pan in on the last beat. The tortillas puff up together."],
	["Edith sets a question mark on its side. “There. A note with a mind of its own.”",
	 "The apprentice prints your names in equal type. Edith buys the first copy."],
	["Ben spins the rope ring on one finger. It falls neatly over the mandolin’s neck.",
	 "The pony walks a little faster each time Tomás comes to the high part."],
	["Mrs. Reed passes the last note down the aisle. It comes back an octave higher.",
	 "A spoon slips from the boy’s hand. Mrs. Reed writes the clatter into the score."],
	["Inés can tell who picked each apple by the thunk it makes on the table.",
	 "Inés hangs the score in the orchard. A finch has picked out the first line."],
	["The little soloist answers from the baggage car. Mr. Bell guesses her in one note.",
	 "Mr. Bell turns the page for the girl. She waits until he sits down to play his part."],
	["Ramón marks the rests with white stones. The mule noses two of them together.",
	 "The canyon wren answers Ramón. For once the two of you let the bird finish."],
	["The nurse opens her hand. A little silver pick lies among the peppermints.",
	 "Dr. Chen sings so softly that the fireman takes his boots off to applaud."]
]
var duets := 0

func paired(slot: int) -> bool:
	return slot in range(18) and ((songs>>(slot/2*2))&3)==3

func medley(s, slot: int) -> String:
	if not paired(slot): return ""
	return CALLS[slot/2][slot%2]+tune(s,slot^1)

func perform(slot: int) -> bool:
	if not paired(slot) or duets & (1<<slot): return false
	duets |= 1<<slot
	return true

func restore_duets(mask: Variant):
	if not mask is int or mask not in range(1<<18): return
	for slot in 18:
		if mask & (1<<slot): perform(slot)

func performed() -> int:
	var count := 0
	for i in 18:
		if duets & (1<<i): count += 1
	return count

extends RefCounted

# In charter order. A coach ticket can predate the stamp on a split job.
const STORIES = [
	["I’ve drawn the rim three times and it still looks flat. Will you hold this paper up to the window for me?",
		["Trace the skyline","Fold the paper along the ridge"],
		["Marta inks your shaky line. “See that little dip? That’s the pass I’ve been hunting for.”",
		 "Marta opens the fold a finger’s width. For the first time her map casts a shadow."]],
	["My boy has carried this blue tile all the way from Tucson. He wants to build the house around it. Where would you put it?",
		["Beside the front step","Over the kitchen stove"],
		["Elena’s boy plants one dusty boot on the tile to see if two will fit. He saves room for the dog.",
		 "Elena wraps the tile in her apron. “I’ll have a piece of sky indoors when I’m making tortillas.”"]],
	["There’s one loose letter in my pocket. See the little lead E? My first apprentice set it backward. Shall we show her how it prints?",
		["Press it into the ticket","Try the margin of the timetable"],
		["Edith rubs a pencil over the type. A perfect E appears on your ticket, the first letter of her own name.",
		 "The apprentice prints an E beside every eastbound train. Edith asks to keep the timetable."]],
	["Ben’s first day on horseback is tomorrow. He keeps asking how to tell a horse he’s a friend. What would you tell him?",
		["Offer a palmful of oats","Speak softly before climbing up"],
		["Tomás measures a small handful into Ben’s hat. A few oats roll down the aisle at every bend.",
		 "Ben tries a greeting on Tomás. By the third attempt the whole coach is answering in a whisper."]],
	["My pupils have been counting telegraph poles. They keep losing their place when we go round the bend. Can you give them a new sum?",
		["Count the wheels on our coach","Count the beats between whistles"],
		["Mrs. Reed draws a wheel on the slate. A boy adds seven more, then draws a mouse driving the train.",
		 "Mrs. Reed taps a pencil against the glass. By the next whistle the whole class has the rhythm."]],
	["One day we’ll have enough apples to fill this coach. Until then I have one in my basket. How shall we make it last?",
		["Cut a star through the middle","Peel it in one long ribbon"],
		["Inés holds the apple up to the light. Five brown seeds sit in five little rooms, each with a pointed roof.",
		 "The peel reaches the floor in one curl. Inés loops it over a button and wears it like a watch chain."]],
	["The little cornet player is afraid of her first solo. She can play every note when she thinks nobody’s listening. Can you help?",
		["Turn your seat toward the window","Hum the first two bars"],
		["You watch the mesas go by. A small clear tune finds its way into the reflection in the glass.",
		 "Your second note is quite wrong. The girl laughs, corrects it and plays all the way to the double bar."]],
	["My brother swears he can find water with a forked stick. I say you can read the ground from this very seat. Where would you look?",
		["Follow the cottonwoods","Look for tracks in the sand"],
		["Ramón draws a green line across his map. It joins two springs his brother had marked in secret.",
		 "Ramón spots a trail of hoofprints. “My brother’s mule,” he says. “She’s the one who finds the water.”"]],
	["I carry a tin of peppermints for children who are afraid of the doctor. Our youngest nurse looks a little pale herself.",
		["Offer the nurse the first mint","Ask her to pass the tin"],
		["The nurse takes two. Dr. Chen takes three. “My first day,” she confides, “I ate the entire tin.”",
		 "By the time the tin comes back, the nurse knows every child’s name and which ones have loose teeth."]]
]

var days := [0,0,0,0,0,0,0,0,0]
var choices := [-1,-1,-1,-1,-1,-1,-1,-1,-1]
var aboard := -1
var roadside := -1

func board(s, town: int):
	roadside = -1
	aboard = -1
	if reunion(s,town,s.manifest[1]):
		aboard = town*3+s.manifest[1]
		reunited[aboard] = s.day
		return
	if s.celebrated or s.stamps[town]>=3 or s.charter.held[town]==s.charter.PEOPLE:
		return
	aboard = town*3+s.stamps[town]
	days[aboard] = s.day

func available(s, i: int) -> bool:
	if i not in range(9):
		return false
	var town := i/3
	return i%3<s.stamps[town] or (i%3==s.stamps[town] and s.charter.held[town]==s.charter.PEOPLE)

func choose(s, i: int, pick: int) -> bool:
	if not available(s,i) or choices[i]!=-1 or pick not in [0,1]:
		return false
	choices[i] = pick
	return true

func latest(town: int) -> int:
	for i in range(town*3+2,town*3-1,-1):
		if choices[i]>=0:
			return i
	return -1

func outcome(i: int) -> String:
	return STORIES[i][2][choices[i]]

func baggage(s, i: int) -> String:
	var cargo: String = s.CARGO[i/3][i%3]
	var stamp: int = s.charter.dates[i]
	if not days[i]:
		return cargo+"    •    From the archives"
	if stamp>0:
		return cargo+"    •    In the freight van"
	if stamp==-days[i]:
		return cargo+"    •    Waiting at the siding"
	return cargo+"    •    To follow by freight"

func restore(s, data: Variant):
	if not data is Array or data.size()!=18:
		return
	for i in 9:
		if not available(s,i):
			continue
		var day = data[i]
		var pick = data[i+9]
		if not day is int or day<0 or day>=s.day or not pick is int or pick not in [-1,0,1]:
			continue
		var stamp: int = s.charter.dates[i]
		if day and ((stamp>0 and day!=stamp) or (stamp<0 and day> -stamp)):
			continue
		if day and day in days:
			# A stage transfer can share a date with one paid coach.
			var first := days.find(day)
			var flags: int = s.charter.stage_guests
			var extra := i if flags & (1<<i) else first
			if days.count(day)>1 or not (flags & (1<<extra)) or s.charter.dates[extra]!=day or first/3==i/3:
				continue
		if day and i%3 and day<=absi(s.charter.dates[i-1]):
			continue
		days[i] = day
		choices[i] = pick

# After the dedication, each passenger row has one visitor for each
# freight column. Their keepsake fits in a pocket, alongside paid jobs.
const REUNIONS := [
	["The pass","Marta unrolls a new map. Your line is still there, down to the wobble where the train crossed the bridge. The stage now goes through that little dip.",
		"Marta sets a paper mountain on the sill. Each fold marks a bend in the new stage road. With one finger she walks you over the pass."],
	["Blue tile","Elena’s son brings a clay tile for the Cottonwood school. Two boot prints fit side by side. The dog has signed it too.",
		"Elena has painted a little stove tile for the schoolhouse at Cottonwood. Her boy insists the white streak in the sky is steam from No. 7."],
	["The first E","Edith’s apprentice has printed tickets for the Silver Bend concert. She shows you the first one. Under ADMIT ONE she has set, in tiny type, AND THE ENGINEER.",
		"Edith hands you the Silver Bend timetable. Her apprentice has set every eastbound train in blue. One backward E survives in the corner, her printer’s mark."],
	["Ben’s pony","Tomás brings a sketch of Ben riding to Red Bluff. The pony has her nose buried in his hat. “He keeps a few oats there for the steep parts.”",
		"Tomás unfolds a drawing for the Red Bluff paper. Ben is whispering into the pony’s ear. The caption reads, “She tells me things too.”"],
	["The class train","Mrs. Reed opens a schoolbook. The mouse at the throttle has acquired a uniform and eight wheels, each drawn by a different child.",
		"Mrs. Reed taps the old rhythm. From the next carriage comes a perfect answer. The children have written a whole piece for pencils and window glass."],
	["Orchard gifts","Inés opens a packet for the clinic at Silver Bend. Inside are dried apple slices with little stars for windows. One star is for you.",
		"Inés has packed apple rings for the nurses at Silver Bend. Around each packet she’s tied a ribbon of peel, wound as neatly as a watch spring."],
	["First solo","Mr. Bell brings a score for the players at Red Bluff. Above the quietest passage his young soloist has written, “Look out of the window here.”",
		"Mr. Bell shows you the new duet for Red Bluff. The cornet starts on your wrong note. The second horn joins in and suddenly it sounds exactly right."],
	["Water map","Ramón’s new map for the Cottonwood school has no words. A row of green trees leads to each spring. Even the youngest pupils can read it.",
		"Ramón’s map for the school has a new symbol. A small hoofprint marks every spring the mule found first. She has earned a place in the legend."],
	["The mint tin","Dr. Chen opens a fresh tin. Her youngest nurse has tucked a note beneath the lid. “For the doctor on difficult mornings. Take three.”",
		"Dr. Chen passes you a battered tin. Inside, in the nurse’s small hand, is a list of names. A tiny star marks every child who came back just to say hello."]
]

var reunited := [0,0,0,0,0,0,0,0,0]

func reunion(s, p: int, f: int) -> bool:
	if not s.celebrated or s.district.pledge>=0 or p not in range(3) or f not in range(3):
		return false
	var i := p*3+f
	return choices[i]>=0 and not reunited[i]

func restore_reunions(s, data: Variant):
	if not s.celebrated or not data is Array or data.size()!=9:
		return
	for i in 9:
		var date = data[i]
		if choices[i]<0 or not date is int or date<=days[i] or date>=s.day or date in reunited:
			continue
		if date>=s.charter.dedication and date>absi(s.charter.dates[i]):
			reunited[i] = date

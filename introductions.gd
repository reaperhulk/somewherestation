extends RefCounted

# Each writer hosts once and visits once. Two first-ride decisions give
# four different trains and four versions of each encounter.
const SCENES := [
	["A map for small hands",
	"Marta lays her map on a school slate. The children trace the little dip in the ridge with the tips of their fingers.",
	"Marta folds the map into a mountain range. The children crawl under the table to see it against the sky.",
	"Mrs. Reed cuts a mouse from the corner of a sums sheet. By supper it has driven a train clear across the pass.",
	"Mrs. Reed taps out a slow climb with her pencil. On the far side of the pass the children break into a gallop."],
	["The orchard gate",
	"Elena shows Inés the tile her son made for the front step. The dog’s print gives them an idea for the orchard gate.",
	"Elena sketches the blue tile above her stove. Inés wants a whole arch of that blue over the orchard gate.",
	"Inés cuts an apple across its middle and dips it in ink. They spend the last mile stamping a border of stars.",
	"Inés curls a ribbon of apple peel across the sketch. Elena draws around it twice, once in green and once in gold."],
	["The smallest type",
	"Edith hands Mr. Bell a proof of the new concert ticket. His eye goes straight to the tiny invitation for the engineer.",
	"Edith’s apprentice has set the concert bill in timetable blue. Mr. Bell spots the little backward E at the foot.",
	"He asks for one line in the smallest type they have. “During the solo, please admire the view.”",
	"He whistles the duet. The apprentice sets the first two notes in type, using a pair of upside-down commas."],
	["A reliable guide",
	"Tomás tells Ramón how Ben got his pony up the ridge on a hatful of oats. Ramón has a question about the way down.",
	"Tomás leans close to tell Ramón what Ben whispered to his pony on the ridge. “Do you know a short way home?”",
	"Ramón draws a line of cottonwoods on the fogged glass. “Follow those. Your pony will want a drink about halfway.”",
	"Ramón draws a hoofprint beside the trail. “If my mule is ahead of him, he’ll be home before either of us.”"],
	["The waiting room",
	"Mrs. Reed gives Dr. Chen a drawing of a mouse at the throttle. Eight wheels turn under a coach full of mice.",
	"Mrs. Reed teaches Dr. Chen the pencil tune her pupils play between whistles. Soon the whole coach knows it.",
	"Dr. Chen writes a prescription on the back of a ticket. “For a nervous nurse. One dose of this every morning, with a mint.”",
	"Dr. Chen makes a list of children who might like to help decorate the clinic. She has to borrow a second ticket."],
	["An edible atlas",
	"Inés puts five apple seeds on Marta’s map. One for each orchard that sent fruit to the clinic this fall.",
	"Inés trails a single curl of apple peel over Marta’s map. It follows the creek almost to the inch.",
	"Marta traces a road from the creek to the dip in the ridge. Inés writes the price of a pie at each stop.",
	"Marta pinches up a paper ridge. Inés props it up with a slice of apple and names the new peak after her."],
	["Music at home",
	"Mr. Bell’s soloist can play to a whole room if everyone looks out of the window. Elena offers her a place to practice.",
	"Mr. Bell tries out his duet on Elena. She laughs at the first note and finds the harmony before the second bar.",
	"They settle on the front step, where the dog can keep time on the blue tile with his tail.",
	"They settle on the kitchen. Elena says the tile above her stove throws a high note right back at you."],
	["A sign for water",
	"Ramón wants travelers to know where the springs are. He draws three cottonwoods in the margin of Edith’s paper.",
	"Ramón asks Edith to print a little hoofprint wherever his mule found water. He has brought an actual shoe for scale.",
	"Edith’s apprentice rolls ink over a fresh woodcut. On the back of your ticket the first sign for water comes out perfectly.",
	"Edith’s apprentice adds the mark in blue beside the eastbound times. Ramón asks for the first copy to take home."],
	["The house call",
	"Dr. Chen has come to ask Tomás for a gentle horse. Her youngest nurse is taking a first solo call, pockets full of mints.",
	"Dr. Chen asks Tomás for a pony that knows the road to every child on the list under the lid of her tin.",
	"Tomás tips a few oats into the empty tin. “Give it a shake in the morning. Ben’s pony will come right to the door.”",
	"Tomás whispers the pony’s name. “Say it just like that.” The doctor tries it twice, each time a little softer."]
]

var invited := -1
var dates := [0,0,0,0,0,0,0,0,0]
var aboard := -1

static func guest(i: int) -> int:
	return (i+4)%9

func names(s, i: int) -> String:
	return s.letters.WRITERS[i]+" and "+s.letters.WRITERS[guest(i)]

func route(s, i: int) -> int:
	var j := guest(i)
	var p := i if s.seats.choices[i]==0 else j
	var f := j if s.seats.choices[j]==0 else i
	return (p/3)*3+f%3

func scene(s, i: int) -> String:
	return SCENES[i][1+s.seats.choices[i]]+" "+SCENES[i][3+s.seats.choices[guest(i)]]

func invite(s, i: int) -> bool:
	if i==-1:
		invited = -1
		return true
	if i not in range(9) or dates[i] or invited>=0 or 0 in s.seats.reunited or s.district.pledge>=0:
		return false
	invited = i
	return true

func rides(s, p: int, f: int) -> bool:
	return invited>=0 and s.district.pledge<0 and p in range(3) and f in range(3) and route(s,invited)==3*p+f

func board(s, p: int, f: int):
	aboard = -1
	if rides(s,p,f):
		aboard = invited
		dates[aboard] = s.day
		invited = -1

func restore(s, data: Variant):
	if 0 in s.seats.reunited or not data is Array or data.size()!=10: return
	var last: int = s.seats.reunited.max()
	for i in 9:
		if data[i] is int and data[i]>last and data[i]<s.day and data[i] not in dates:
			dates[i] = data[i]
	if data[9] is int and data[9] in range(9) and not dates[data[9]]:
		invited = data[9]

# Each column brings one host from each town. The four combinations per
# pair continue the two travelers’ choices from their original window seats.
const RIDES := ["The long way home","An open door","The morning round"]
const AFTERWORDS := [
	["Marta chalks a pass on the slate.","Marta unfolds a paper mountain.",
	"The mouse takes the high road.","A pencil taps out the climb."],
	["Elena sets a paw print in clay.","Elena paints the gate blue.",
	"Inés adds a star on each post.","Apple peel curls along the arch."],
	["Edith saves the driver a seat.","Edith pins up a blue handbill.",
	"The soloist faces the hills.","Two commas mark the duet."],
	["Ben holds out his hat of oats.","Ben whispers the way home.",
	"Ramón waits by the cottonwoods.","The mule is there already."],
	["A mouse drives the clinic train.","Pencils keep time in the ward.",
	"The nurse hands out mints.","Dr. Chen puts every child to work."],
	["Inés counts five seeds.","Inés unrolls a ribbon of peel.",
	"Marta names a pie for each stop.","A slice of apple props up the ridge."],
	["The soloist tries one quiet note.","Mr. Bell starts the duet.",
	"A tail beats time on the step.","The kitchen sings it back."],
	["Ramón marks the spring with trees.","A hoofprint marks the spring.",
	"Edith carves the sign in pear wood.","Edith inks the sign in blue."],
	["The nurse sets out with her mints.","The doctor unfolds her list.",
	"A tin rattles. Up comes the pony.","One whisper brings the pony."]
]
const HOME := [
	"The children ask for one more mile. The engineer gives them two.",
	"Every porch has a light. At the last gate, somebody waves you in.",
	"The sun clears the roof. There’s a warm slice of pie on your desk."
]
var punched := 0

func missing(ride: int) -> int:
	for town in 3:
		var host := 3*town+ride
		if not dates[host]:
			return host
	return -1

func program(s, ride: int) -> Array:
	if ride not in range(3) or missing(ride)>=0:
		return []
	var lines := []
	for town in 3:
		var i := 3*town+ride
		var story: Array = AFTERWORDS[i]
		var caption: String = story[s.seats.choices[i]]+" "+story[2+s.seats.choices[guest(i)]]
		lines.append([names(s,i)+"    /    Day %d"%dates[i],caption])
	lines.append([RIDES[ride]+"    /    Somewhere Station",HOME[ride]])
	return lines

func restore_punches(value: Variant):
	punched = 0
	if value is int and value in range(8):
		for ride in 3:
			if missing(ride)<0:
				punched |= value & (1<<ride)

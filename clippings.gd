extends RefCounted

# In town order, then in the same order as the three outings on the sheet.
const READERS := ["Nell","Silas","Ada"]
const BYLINES := ["Nell at the print shop","Silas at the nursery","Ada in the bandstand"]
const HEADLINES := [
	"A town spelled backward","One last pear tree","A square of night",
	"A leaf out of place","Lunch among the bees","Reading by red light",
	"A march on rails","Post from the wards","One minute early"
]
const REQUESTS := [
	["A mistake in type","An orchard rescue","A song for the train"],
	["A letter from a patient","A cutting worth keeping","A tune for the picnic"],
	["A page with room for the sky","A guide to night flowers","A clock to keep time by"],
	["A printer’s error","A plant kept in a book","A march for the pupils"],
	["A recipe in print","A new kind of pear","A humming lunch guest"],
	["A new printing plate","A lamp for stargazing","A tune for midnight"],
	["A backward word","An old fruit tree","A rhythm from the rails"],
	["Something written in hospital","A new home for bees","Music for a sick friend"],
	["A map in the paper","An orchard by starlight","Time set by the sky"]
]
const OWNER := [0,1,0,1,2,1,2,0,2]
const REPLIES := [
	"I held that proof to the mirror. Somewhere! My first day setting type, I got my own name wrong. I still sign my letters lleN.",
	"My father waited for the stage under that tree. Inés sent me a slip in a damp rag. This morning it put out a leaf.",
	"I tried Edith’s trick on our handbill. We left the night in ink and picked out the stars with a pin. Hold it up to the window.",
	"I sent Mrs. Reed a packet of cottonwood seeds. By the time her pupils leave school, the walk home should be shady.",
	"The bass player tried to match a bee’s pitch at lunch. She settled on his sleeve and stayed for the whole second verse.",
	"I took a red lamp into the nursery. While I waited for the first star, a white flower opened right under my nose.",
	"My snare drum had the wheels right, but the piece needed a rest. We stop for two beats where the children get off.",
	"I was in the end bed last spring. I knew the hand on that first note. The nurse used to write my letters home for me.",
	"We played at noon by the station clock. The whistle came in on the last bar, exactly where I’d left a space for it."
]
var sent := 0

func delivered(index: int) -> bool:
	return index in range(9) and bool(sent & (1<<index))

func count() -> int:
	var total := 0
	for i in 9:
		total+=int(delivered(i))
	return total

func next_story(d, town: int) -> int:
	for offset in 9:
		var index := (town*3+offset)%9
		if d.published(index%3,index/3) and not delivered(index):
			return index
	return -1

func send(d, index: int, reader: int) -> bool:
	if index not in range(9) or delivered(index) or not d.published(index%3,index/3):
		return false
	if reader!=OWNER[index]:
		return false
	sent |= 1<<index
	return true

func restore(d, value: Variant):
	sent = 0
	if value is int and value in range(512):
		for i in 9:
			if value & (1<<i) and d.published(i%3,i/3):
				sent |= 1<<i

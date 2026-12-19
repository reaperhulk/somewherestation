extends RefCounted

# The inspecting crew brings in just one loose parcel at a time. On the
# return train its witness travels home and the item goes to the claimant.
const ITEMS := ["Tin lunch pail","Silver thimble","Pocket compass","Blue ribbon","Brass key","Wooden bird"]
const CLUES := [
	"The handle has been mended with copper wire. Under the lid someone has scratched the seven notes of a scale.",
	"A tiny glass bead rattles inside. The blue thread around the rim smells faintly of apples.",
	"There’s red dust under the glass and a nick beside east. A penciled note says “First light, third stake.”",
	"One end is singed. The other is tied around a little card that says “For the first baby born here.”",
	"The teeth are black with ink. Folded around it is a scrap of yesterday’s paper with the headline set backward.",
	"One wing opens like a book. Inside, six children have written their names in chalk."
]
const CLAIMS := [
	["Elena lost hers on a roofing job.","Tomás left one by the corral.","Mr. Bell ate between rehearsals."],
	["Edith sewed her own apron.","Inés was mending picking sacks.","Dr. Chen stitched a linen bag."],
	["Marta was marking the sunrise trail.","Ben drew a map of the creek.","Ramón was tracing the water main."],
	["Elena tied up a bundle of letters.","Inés entered a pie at the fair.","Dr. Chen opened a new ward."],
	["Edith locked up the type cases.","Mrs. Reed closed the schoolhouse.","Ramón emptied the pump shed."],
	["Marta carved a trail marker.","Mrs. Reed held a spelling bee.","Mr. Bell wanted a bird call."]
]
const OWNERS := [2,1,0,2,0,1]
const NAMES := ["Mr. Bell","Inés","Marta","Dr. Chen","Edith","Mrs. Reed"]
const HINTS := [
	"Which traveler would practice a scale over lunch?",
	"Who mends things in the orchard?",
	"Look for someone who uses stakes to mark a trail.",
	"The card is for a newborn. Who would meet the family first?",
	"Type reads backward before it touches paper.",
	"Who keeps chalk in the classroom?"
]
const STORIES := [
	"Mr. Bell taps the lid twice with his spoon. From three open windows the rest of the band comes in on cue.",
	"Inés threads the bead onto the smallest sack so her daughter can spot her own among the harvest.",
	"Marta sights east across the rails. The new trail leads to a place where the sunrise turns the whole valley pink.",
	"Dr. Chen writes a name on the card at last. The father walks the length of the platform showing it to strangers.",
	"Edith turns the key. The next morning a small notice thanks the railway, printed in the biggest type she owns.",
	"Mrs. Reed opens the wing. There’s a seventh name now, in a careful grown-up hand. It belongs to the conductor."
]
var returned := 0
var witness := -1
var matched := false

func find_item(town: int) -> String:
	if witness>=0 or returned==ITEMS.size(): return ""
	witness = town
	return ITEMS[returned]+" found. See Lost and found in Station projects."

func identify(town: int) -> bool:
	if matched or witness<0 or town!=OWNERS[returned]: return false
	matched = true
	return true

func route() -> int:
	return 3*witness+OWNERS[returned] if matched else -1

func reward() -> int:
	return 120 if returned==ITEMS.size()-1 else 48

func deliver() -> String:
	var i := returned
	returned += 1
	witness = -1
	matched = false
	return ITEMS[i]+" returned. "+STORIES[i]

func restore(data: Variant):
	if not data is Array or data.size()!=3: return
	if not data[0] is int or data[0] not in range(7): return
	if not data[1] is int or data[1] not in range(-1,3) or not data[2] is bool: return
	if (data[2] and data[1]<0) or (data[0]==6 and data[1]>=0): return
	returned = data[0]
	witness = data[1]
	matched = data[2]

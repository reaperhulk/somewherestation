extends RefCounted

const COST := 480
const COVERS := ["344885","ad4532","418159"]
const TITLES := ["Desert Stars","The Orchard","River Songs"]
const NOTES := [
	["Marta drew the Dipper on the survey map. The night crew turned the page upside down and found their way back to camp.",
	"Edith printed the pear graft on the front page. The compositor set the branch sideways to leave room for its roots.",
	"Ramón played the refrain on the key. At the second verse the cook came in with two spoons and a kettle."],
	["Mrs. Reed took the class outdoors. At roll call one small voice answered from the fork of the pear tree.",
	"Inés pressed a blossom beside the drawing of a pear. She asks that the next reader leave it there.",
	"Tomás taught the hands the round. The riders started a verse at each gate and finished together at the creek."],
	["Dr. Chen drew a map of the night sky on the ceiling above the long bed. The boy by the window corrected one star.",
	"The Diaz brothers ran a little pipe out behind the clinic. Today their first apple tree has two leaves.",
	"Mr. Bell found his mother’s song on page six. He wrote the missing verse on the flyleaf in her own Spanish."]
]
var funded := false
# One slot per town. A volume may be in only one slot or on the outgoing cart.
var held := [-1,-1,-1]
var packed := -1
var seen := 0

func count() -> int:
	var total := 0
	for i in 9:
		total += (seen>>i)&1
	return total

func pack(book: int) -> bool:
	if not funded or book not in range(-1,3) or (book>=0 and book in held):
		return false
	packed = book
	return true

func read_before(town: int, book: int) -> bool:
	return bool(seen & (1<<(town*3+book)))

func bonus(p: int) -> int:
	if p not in range(3) or held[p]<0:
		return 0
	return 12 if read_before(p,held[p]) else 30

func sends(p: int, f: int) -> bool:
	return packed>=0 and f in range(3) and (held[f]<0 or p==f)

func deliver(p: int, f: int, towns: Array) -> String:
	var result := []
	# The reading ends before freight unloads. New arrivals wait a trip.
	if held[p]>=0:
		seen |= 1<<(p*3+held[p])
		held[p] = -1
		result.append("Reading in "+towns[p])
	if sends(p,f):
		held[f] = packed
		result.append(("Library    •    " if result.is_empty() else "")+TITLES[packed]+" to "+towns[f])
		packed = -1
	return "    •    ".join(result)

func restore(data: Variant):
	if not data is Array or data.size()!=3 or not data[0] is Array or data[0].size()!=3:
		return
	if not data[2] is int or data[2] not in range(512):
		return
	var used := []
	for book in data[0]+[data[1]]:
		if not book is int or book not in range(-1,3) or book in used:
			return
		if book>=0:
			used.append(book)
	held = data[0].duplicate()
	packed = data[1]
	seen = data[2]
	funded = true

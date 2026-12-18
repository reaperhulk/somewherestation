extends RefCounted

const COST := 500
const BONUS := 24
const CALL := ["-...",".--","..."]
const GEAR := ["a brass sounder","glass insulators","a spool of copper"]
const OPERATOR := ["Ramón","Inés","Mr. Bell"]
const MESSAGE := [
	"Ramón taps out his name. Edith holds the strip beside the first line of type he ever set. Both are missing the same R.",
	"Inés sends the price of pears. A minute later her sister asks if the tree by the kitchen still blooms.",
	"Mr. Bell sends three short taps. Across the valley, a dozen school desks drum back the opening of his march."
]
enum { CLOSED, FREIGHT, KEY, PASSENGER, LIVE }
var stage := [CLOSED,CLOSED,CLOSED]
var typed := ["","",""]

func active() -> int:
	return stage.count(LIVE)

func built() -> bool:
	return stage.count(CLOSED)<3

func marked(code: String) -> String:
	return code.replace(".","·   ").replace("-","—   ").strip_edges()

func tap(town: int, mark: String) -> bool:
	if town not in range(3) or stage[town]!=KEY or mark not in [".","-"]:
		return false
	var next: String = typed[town]+mark
	if not CALL[town].begins_with(next):
		return false
	typed[town] = next
	if next==CALL[town]:
		stage[town] = PASSENGER
		typed[town] = ""
	return true

func targets(p: int, f: int) -> Array:
	var jobs := []
	if f in range(3) and stage[f]==FREIGHT:
		jobs.append(f)
	if p in range(3) and stage[p]==PASSENGER:
		jobs.append(p)
	return jobs

func deliver(p: int, f: int, towns: Array) -> String:
	# Resolve both jobs first. An operator cannot ride with their own equipment.
	var news := []
	for town in targets(p,f):
		if stage[town]==FREIGHT:
			stage[town] = KEY
			news.append("Key ready for "+towns[town])
		else:
			stage[town] = LIVE
			news.append(towns[town]+" is on the wire")
	return "    •    ".join(news)

func restore(data: Variant):
	if not data is Array or data.size()!=2:
		return
	for row in data:
		if not row is Array or row.size()!=3:
			return
	for i in 3:
		var status = data[0][i]
		var code = data[1][i]
		if not status is int or status not in range(5) or not code is String:
			return
		if code!="" and (status!=KEY or code==CALL[i] or not CALL[i].begins_with(code)):
			return
	stage = data[0]
	typed = data[1]

extends RefCounted

const SITES := ["Creek approach","North cutting","East road"]
const LETTERS := [
	"“We heard the whistle under the bridge. By the time we scrambled up, the arm was already down.”  — Ben",
	"“In the snow last winter I lost the road up here. I can see the new lamp from my kitchen.”  — Inés",
	"“I put my watch away. From the school steps the children can tell me when the train is coming.”  — Ada"
]
const COST := 120
var built := [false,false,false]
var site := -1
var first := -1
var leg := 0

func count() -> int:
	return built.count(true)

func commission(s, i: int) -> bool:
	if s.stars.count()!=3 or site>=0 or i not in range(3) or built[i] or s.funds<COST:
		return false
	s.funds -= COST
	site = i
	return true

# The freight town hands the next crew its tickets. Either starting town
# works, but every town must send and receive exactly once in a circuit.
func routes(day: int) -> Array:
	if count()==3:
		return [3*(day%3)+(day+1+day/3%2)%3]
	if site<0:
		return []
	if leg==0:
		return [3*((site+1)%3)+site,3*((site+2)%3)+site]
	var other := 3-first-site
	return [3*site+other if leg==1 else 3*other+first]

func pay(p: int, f: int, day: int) -> int:
	if p not in range(3) or f not in range(3) or 3*p+f not in routes(day):
		return 0
	return 32 if count()==3 else [18,24,110][leg]

func task() -> String:
	return "Inspect the line" if count()==3 else ["Set the mast","Fit the blade","Test the lamp"][leg]

func deliver(p: int) -> String:
	if count()==3:
		return "Signal inspection    •    All three lamps trimmed."
	var name: String = SITES[site]
	if leg==0:
		first = p
		leg = 1
		return name+"    •    Mast raised. Send the blade on the next leg."
	if leg==1:
		leg = 2
		return name+"    •    Blade fitted. Bring the lamp home."
	built[site] = true
	site = -1
	first = -1
	leg = 0
	return name+" in service! "+("The whole line is ready for inspections." if count()==3 else "Visit the signal on the line.")

func restore(data: Variant):
	if not data is Array or data.size()!=4 or not data[0] is Array or data[0].size()!=3:
		return
	for flag in data[0]:
		if not flag is bool: return
	for i in [1,2,3]:
		if not data[i] is int or data[i] not in range(-1,3): return
	if data[3]<0 or (data[1]>=0 and data[0][data[1]]): return
	if data[3]==0:
		if data[2]!=-1: return
	elif data[1]<0 or data[2]<0 or data[1]==data[2]:
		return
	built = data[0].duplicate()
	site = data[1]
	first = data[2]
	leg = data[3]

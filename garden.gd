extends RefCounted

# Each entry is a seed town followed by a different gardener's town.
# Keep the most recent planting of each variety for the pots and letters.
const COST := 620
const BONUS := 36
const SEEDS := ["Poppy","Zinnia","Flax"]
const HELPERS := ["Luz","Ada","Ben"]
const BLOOMS := ["","Apricot poppy","Ivory poppy","Carmine zinnia","","Gold zinnia","Sky blue flax","Violet flax",""]
const COLORS := ["","ff9435","fff2cd","ed3954","","ffc829","528bea","9964dd",""]
const LETTERS := [
	"","Ada kept a tally of bees on the back of her ticket. At twelve she drew a little gate and let them out.",
	"Ben says the poppies fold up at dusk because they’ve heard the last whistle. We tried an early whistle. They knew.",
	"Luz put a fallen petal beside the signal flag. The stationmaster has asked for a cutting in case his flag wears out.","",
	"Ben sent the first flower to the bandstand. Mr. Bell wore it in the bell of his horn for exactly one note.",
	"Luz brought a scrap of sky blue cloth to match the flax. By noon she’d changed her mind twice about the sky.",
	"Ada found a violet thread on the platform. Now a wren has woven it into the nest over the water spout.",""
]
var changed := false
var funded := false
var history := []
var seed := -1
var helper := -1
var resting := false

func pots() -> Array:
	var result := [-1,-1,-1]
	for key in history:
		result[key/3] = key
	return result

func accepts(f: int, p: int) -> bool:
	return f in range(3) and p in range(3) and p!=f and (history.size()==6 or not history.has(f*3+p))

func can_sow(f: int) -> bool:
	if not funded or resting or seed>=0 or f not in range(3):
		return false
	if history.size()<3 and pots()[f]>=0:
		return false
	return accepts(f,(f+1)%3) or accepts(f,(f+2)%3)

func action(p: int, f: int) -> String:
	if not funded or resting:
		return ""
	if seed<0:
		return "Sow "+SEEDS[f].to_lower() if can_sow(f) else ""
	if helper<0:
		return HELPERS[p]+" tends "+SEEDS[seed].to_lower() if accepts(seed,p) else ""
	return BLOOMS[seed*3+helper] if f==3-seed-helper else ""

func bonus(f: int) -> int:
	return BONUS if helper>=0 and f==3-seed-helper else 0

func deliver(p: int, f: int) -> String:
	var text := action(p,f)
	if text=="":
		return ""
	changed = true
	if seed<0:
		seed = f
		return SEEDS[f]+" seeds planted beside the tower."
	if helper<0:
		helper = p
		return text+" seedlings."
	var key := seed*3+helper
	var again := history.size()==6
	history.erase(key)
	history.append(key)
	seed = -1
	helper = -1
	resting = history.size()==6
	if again:
		return text+"    •    A fresh planting beside the tower."
	return text+"    •    "+("Garden letters complete!" if resting else "A letter from "+HELPERS[key%3]+".")

func pack() -> Array:
	return [history.duplicate(),seed,helper,resting]

func restore(data: Variant):
	if not data is Array or data.size()!=4 or not data[0] is Array or data[0].size()>6 or not data[3] is bool:
		return
	for i in [1,2]:
		if not data[i] is int or data[i] not in range(-1,3):
			return
	var check = get_script().new()
	check.funded = true
	for key in data[0]:
		if not key is int or key not in range(9) or not check.accepts(key/3,key%3):
			return
		if data[0].size()<6 and not check.can_sow(key/3):
			return
		check.history.append(key)
	if data[3] and (check.history.size()!=6 or data[1]!=-1):
		return
	if data[1]!=-1 and not check.can_sow(data[1]):
		return
	if data[2]!=-1 and not check.accepts(data[1],data[2]):
		return
	funded = true
	history = check.history
	seed = data[1]
	helper = data[2]
	resting = data[3]

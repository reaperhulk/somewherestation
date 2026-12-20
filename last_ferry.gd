extends RefCounted

const NAMES := ["The henhouse","The picnic basket","The hungry goat"]
const LOADS := [["Fox","Hen","Grain"],["Dog","Cat","Mouse","Cheese","Ants"],["Goat","Hat","Map","Roses","Mail","Pie"]]
const RULES := ["The fox hunts the hen. The hen eats grain.",
	"Dog chases cat, cat chases mouse, mouse eats cheese, cheese draws ants.",
	"The goat will chew anything left with her. Even the mail."]
const LETTERS := ["“All three safe. The hen laid an egg on the way.”","“We got to the picnic before the ants did. Just.”","“My hat survived the crossing. I’ve tied the little boat up for you.”"]
const PAR := [7,7,9]
var chapter := 0
var history := []
var best := []
var far := 0

func capacity() -> int: return 1 if chapter==0 else 2
func full() -> int: return (1<<LOADS[chapter].size())-1
func won() -> bool: return far==full()
func returning() -> bool: return history.size()%2==1
func available() -> int: return far if returning() else full()^far

func count(bits: int) -> int:
	var n := 0
	while bits>0:
		bits &= bits-1
		n += 1
	return n

func problem(load: int) -> String:
	return check(available(),load) if not won() else "All safely across."

func check(bank: int, load: int) -> String:
	if load<0 or load&~bank: return "Choose from this bank."
	if count(load)>capacity(): return "No room aboard."
	var alone := bank^load
	for i in range(1,LOADS[chapter].size()):
		var j := 0 if chapter==2 else i-1
		if alone&(1<<i) and alone&(1<<j):
			return "Separate %s and %s first."%[LOADS[chapter][j],LOADS[chapter][i]]
	return ""

func row(load: int) -> bool:
	if problem(load)!="": return false
	far ^= load
	history.append(load)
	if won():
		if best.size()==chapter: best.append(history.duplicate())
		elif history.size()<best[chapter].size(): best[chapter] = history.duplicate()
	return true

func undo():
	if history: far ^= history.pop_back()

func restart(index: int):
	chapter = index
	far = 0
	history = []

func pack() -> Array:
	if not best and not history: return []
	return [best,chapter,history]

func restore(data):
	if not data is Array or data.size()!=3 or not data[0] is Array or data[0].size()>3: return
	if not data[1] is int or data[1]<0 or data[1]>mini(2,data[0].size()): return
	# Replay into a separate book so a corrupt crossing cannot award a skiff.
	var trial = get_script().new()
	for i in data[0].size()+1:
		var live: bool = i==data[0].size()
		var path = data[2] if live else data[0][i]
		if not path is Array: return
		trial.restart(data[1] if live else i)
		for load in path:
			if not load is int or not trial.row(load): return
		if not live and not trial.won(): return
	if trial.best!=data[0]: return
	best = trial.best
	chapter = trial.chapter
	history = trial.history
	far = trial.far

# Breadth first from the current shore. Only run when asked for a hint.
# Remember the first move, leaving the player's cargo and record intact.
func hint() -> int:
	if won(): return -1
	var queue := [Vector3i(far,int(returning()),-1)]
	var seen := {}
	while queue:
		var state: Vector3i = queue.pop_front()
		if state.x==full(): return state.z
		var key := Vector2i(state.x,state.y)
		if seen.has(key): continue
		seen[key] = true
		var bank := state.x if state.y else full()^state.x
		for cargo in full()+1:
			if check(bank,cargo)=="": queue.append(Vector3i(state.x^cargo,1-state.y,cargo if state.z<0 else state.z))
	return -1

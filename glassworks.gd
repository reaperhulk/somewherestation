extends RefCounted

const COST := 240
const SHOPS := ["Freight office","Mercantile","Copper Hotel"]
const COLORS := ["Amber","Jade","Cobalt"]
const ROWS := ["Top","Middle","Bottom"]
const ORDERS := [
	"“I held that last quilt up to the sun. Can you make the light come through it again?”   — The freight clerk",
	"“Put the orchard colors in our door. I’d like to see them in winter too.”   — Inés",
	"“When the late train comes in, let the night crew find us by the stars.”   — Nell"
]
const LETTERS := [
	"The first train came in early. The clerk kept moving his chair until a patch of amber fell across the page of his ledger.",
	"Inés set a basket of green apples inside the mercantile. By noon the sun had painted a blue leaf on every one.",
	"Nell leaves a lamp behind the door. When the night crew walks up from the depot, nine little stars follow them across the square."
]
# The shopkeeper supplies a few pieces. The other panes are yours to design.
const FIXED := [[0,2,4],[1,3],[]]
const SEED := [0,1,2,1,2,0,2,0,1]
var windows := []
var draft := []
var replacement := -1
var latest := -1
var delivered := -1 # -1 while designing, then one bit per completed row.

func shop_index() -> int:
	return replacement if replacement>=0 else windows.size()

func pins() -> Array:
	return [] if replacement>=0 else FIXED[windows.size()]

func renew(s, shop: int) -> bool:
	if windows.size()!=3 or shop not in range(3) or not draft.is_empty() or s.funds<COST:
		return false
	s.funds -= COST
	replacement = shop
	draft = windows[shop].duplicate()
	return true

func ready() -> bool:
	return fits(draft) and (replacement<0 or windows[replacement]!=draft)

func start(s) -> bool:
	if s.quilt.given!=3 or windows.size()>=3 or not draft.is_empty() or s.funds<COST:
		return false
	s.funds -= COST
	draft.resize(9)
	draft.fill(0)
	for i in pins():
		draft[i] = SEED[i]
	return true

func change(i: int) -> bool:
	if delivered>=0 or i not in range(draft.size()) or i in pins():
		return false
	draft[i] = (draft[i]+1)%3
	return true

static func complete(a: Array, start: int, step: int) -> bool:
	return a[start]!=a[start+step] and a[start]!=a[start+2*step] and a[start+step]!=a[start+2*step]

static func fits(a: Array) -> bool:
	if a.size()!=9: return false
	for i in 3:
		if not complete(a,i*3,1) or not complete(a,i,3):
			return false
	return true

func approve() -> bool:
	if delivered>=0 or not ready(): return false
	delivered = 0
	return true

# Left pane chooses a glazier, right pane chooses the freight depot.
# Distinct columns ensure that no two rows compete for one train.
func route(row: int) -> int:
	return draft[row*3]*3+draft[row*3+2]

func pending(p: int, f: int) -> int:
	if delivered>=0 and p in range(3) and f in range(3):
		for row in 3:
			if not (delivered & (1<<row)) and route(row)==p*3+f:
				return row
	return -1

func deliver(p: int, f: int) -> String:
	var row := pending(p,f)
	if row<0: return ""
	delivered |= 1<<row
	var shop: String = SHOPS[shop_index()]
	if delivered!=7:
		return shop+"    •    "+ROWS[row]+" row of glass arrived."
	latest = shop_index()
	if replacement>=0:
		windows[replacement] = draft
		replacement = -1
	else:
		windows.append(draft)
	draft = []
	delivered = -1
	return shop+"    •    Stained glass installed. Visit the door at dusk."

# Two bits per tile fit exactly in the window shader's float uniform.
func designs() -> Vector3:
	var result := Vector3.ZERO
	for shop in windows.size():
		var packed := 0
		for i in 9:
			packed |= windows[shop][i]<<(i*2)
		result[shop] = packed
	return result

static func valid(a: Variant, shop: int) -> bool:
	if not a is Array or a.size()!=9: return false
	for i in 9:
		if not a[i] is int or a[i] not in range(3): return false
		if shop>=0 and i in FIXED[shop] and a[i]!=SEED[i]: return false
	return true

func restore(data: Variant, recent: Variant = null):
	if not data is Array or data.size()!=4 or not data[0] is Array or data[0].size()>3:
		return
	var full: bool = data[0].size()==3
	for a in data[0]:
		if not valid(a,-1 if full else windows.size()) or not fits(a): return
		windows.append(a.duplicate())
		latest = windows.size()-1
	if full and recent is int and recent in range(3): latest = recent
	if not data[3] is int or (data[3] not in range(3) if full else data[3]!=-1): return
	if not valid(data[1],-1 if full else windows.size()): return
	if not data[2] is int or data[2] not in range(-1,7): return
	if data[2]>=0 and (not fits(data[1]) or (full and windows[data[3]]==data[1])): return
	draft = data[1].duplicate()
	delivered = data[2]
	replacement = data[3]

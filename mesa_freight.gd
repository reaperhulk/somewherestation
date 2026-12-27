extends RefCounted

const TITLES := ["First delivery","Double loads","The traveling fair","Last mail"]
const STORIES := [
	"The kettle goes on as soon as the last parcel comes in.",
	"Each crew wants a spare for tomorrow. The foreman has counted everything twice.",
	"The performers want their own trunks underneath and a neighbor’s colors on top.",
	"The postmaster held the coach. Every family got a letter before supper."
]
const GOODS := ["Tin","Pears","Silk"]
var stops := []
var capacity := []
var goal := 0
var start := 0
var state := 0
var job := -1
var letters := []
var best := [0,0,0,0]
var history := []
var cost := 0
var distance := {}
var target := 0
var sponsor := -1
var pay := [0,0,0]

# Equal investment gives priority to the last stop to open.
static func post_office(sites: Array) -> int:
	var order := preload("res://mesa_line.gd").itinerary(sites)
	if order.size()==2: return 3-order[0]-order[1]
	var town: int = order.back()
	for t in order:
		if sites.count(t)<sites.count(town): town = t
	return town

func mail_open() -> bool:
	return best[0]>0 and best[1]>0 and best[2]>0

func sealed(value: int) -> bool:
	return job==3 and (value&3)==sponsor+1

# Each platform is a six-bit stack, low pair first off the car.
func stack(board: int,i: int) -> int:
	return (board>>(i*6))&63

func height(value: int) -> int:
	return 3 if value>=16 else 2 if value>=4 else 1 if value else 0

func move(board: int,a: int,b: int) -> int:
	if a==b or a<0 or b<0 or a>=capacity.size() or b>=capacity.size(): return -1
	var src := stack(board,a)
	var dst := stack(board,b)
	if not src or sealed(dst) or height(dst)>=capacity[b]: return -1
	return board+(((src>>2)-src)<<(a*6))+(((dst<<2)+(src&3)-dst)<<(b*6))

func spans(k: int) -> int:
	return absi(k/4-k%4)

# Moving the top crate is reversible. Settle the cheapest loaded distance
# from the target once, including moves back to the temporary depot.
func measure():
	distance = {goal:0}
	var buckets := [[goal]]
	var n := 0
	while n<buckets.size():
		for board in buckets[n]:
			if distance[board]!=n: continue
			for a in capacity.size():
				if not stack(board,a): continue
				for b in capacity.size():
					var after := move(board,a,b)
					if after<0: continue
					var d := n+absi(a-b)
					if distance.get(after,10000)<=d: continue
					distance[after] = d
					while buckets.size()<=d: buckets.append([])
					buckets[d].append(after)
		n += 1

func mail(c):
	sponsor = post_office(c.built)
	var office := stops.find(sponsor)+1 # An unserved town sends a coach to the depot.
	var others := stops.duplicate()
	others.erase(sponsor)
	var a: int = others[0]+1
	var b: int = others[1]+1
	var left := 6*(1+stops.find(others[0]))
	var right := 6*(1+stops.find(others[1]))
	# Two mixed loads, with the mail on top of the first. The coach
	# needs the depot for delivery on short lines, leaving less workspace.
	capacity = [2 if office else 3]
	for t in stops: capacity.append(3 if c.built.count(t)>=4 else 2)
	start = ((b*4+sponsor+1)<<left) | ((a*4+b)<<right) | (a<<(6*office))
	if not office:
		# The only platform tall enough to dispatch the sealed bag
		# above two parcels belongs to the four-work town.
		var near: bool = capacity[1]==3
		var pair := a*4+b if near else b*4+a
		var triple := pair*4+sponsor+1
		start = ((triple if near else pair)<<left) | ((pair if near else triple)<<right)
	goal = ((a*4+a)<<left) | ((b*4+b)<<right) | ((sponsor+1)<<(6*office))

func setup(c,i: int):
	job = i
	stops = preload("res://mesa_line.gd").itinerary(c.built)
	if i==3: mail(c)
	else: standard(c,i)
	measure()
	target = distance[start]
	reset()

func standard(c,i: int):
	sponsor = stops[i%stops.size()]
	var layers := 1 if i==0 else 3 if i==2 and stops.size()==2 else 2
	capacity = [maxi(2,layers)]
	goal = 0
	start = 0
	for j in stops.size():
		var town: int = stops[j]
		capacity.append(3 if c.built.count(town)>=4 or layers==3 else 2)
		var wanted := 0
		var given := 0
		for layer in layers:
			var mixed := i==2 and layer==layers-1
			var recipient: int = stops[(j+int(mixed))%stops.size()]
			var sender: int = stops[(j+1+(layer%2 if i==1 else 0)+int(mixed))%stops.size()]
			wanted = wanted*4+recipient+1
			given = given*4+sender+1
		goal |= wanted<<(6*(j+1))
		start |= given<<(6*(j+1))

func reset():
	history.clear()
	state = start
	cost = 0

func hint() -> int:
	for a in capacity.size():
		for b in capacity.size():
			var after := move(state,a,b)
			if after>=0 and distance[after]+absi(a-b)==distance[state]: return a*4+b
	return -1

func play(k: int) -> bool:
	if k not in range(16) or state==goal: return false
	var after := move(state,k/4,k%4)
	if after<0: return false
	state = after
	cost += spans(k)
	history.append(k)
	return true

func undo():
	if not history: return
	var k: int = history.pop_back()
	state = move(state,k%4,k/4)
	cost -= spans(k)

func complete():
	if state!=goal or not cost: return
	if not best[job] or cost<best[job]:
		pay[sponsor] += (1 if best[job]==0 else 0)+int(cost==target)
		best[job] = cost
	job = -1
	history.clear()
	distance.clear()

func deliver(c,p: int,f: int,notes: Array):
	if not best[3] or p not in range(3) or p in letters or f!=post_office(c.built): return
	letters.append(p)
	notes.append("High Mesa    •    Letter from "+c.NAMES[p]+"    /    %d of 3    •    O at High Mesa"%letters.size())

func pack() -> Array:
	return [best,job,history,letters]

func restore(c,data):
	if c.built.size()!=9 or not data is Array or data.size() not in [3,4]: return
	if not data[0] is Array or data[0].size() not in [3,4] or not data[1] is int or data[1] not in range(-1,4): return
	if not data[2] is Array or data[2].size()>2048: return
	if data[1]<0 and data[2]: return
	var trial = get_script().new()
	var records: Array = data[0].duplicate()
	if records.size()==3: records.append(0)
	if (records[3] or data[1]==3) and 0 in records.slice(0,3): return
	for i in 4:
		var score = records[i]
		if not score is int or score<0 or score>6144: return
		if not score: continue
		trial.setup(c,i)
		if score<trial.target or (score-trial.target)%2: return
		trial.pay[trial.sponsor] += 1+int(score==trial.target)
	if data[1]>=0:
		setup(c,data[1])
		for k in data[2]:
			if not k is int or not play(k) or state==goal:
				job = -1
				history.clear()
				return
	best = records
	pay = trial.pay
	if best[3] and data.size()==4 and data[3] is Array:
		for t in data[3]:
			if not t is int or t not in range(3) or t in letters:
				letters.clear()
				break
			letters.append(t)

extends RefCounted

const EVENTS := ["Canyon picnic","Apple blossom day","Riverside dance"]
const LETTERS := [
	"Marta lays the picnic cloth on a flat rock above the grade. Every time a train comes into view, nine little flags go up.",
	"Inés shows the visitors how to carry pollen on a feather. Each group ties a ribbon on the branch it tended.",
	"Mr. Bell teaches the dancers a new turn. The last couple through the arch takes the next train home."
]
const END := [6,6,6]
var host := -1
var sponsor := -1
var best := [[],[],[]]
var history := []
var at := [0,0,0]
var stops := []
var parties := []
var doubles := []
var costs := {}
var target := 0
var gold := [false,false,false]
var hint := -1
var boarded := []

func count() -> int:
	return 3-best.count([])

func fee(town: int) -> int:
	if town not in range(3) or best[town].is_empty(): return 0
	return (4 if town==sponsor else 2)+(2 if gold[town] else 0)

# Each round of building fills one queue. Each party visits its workplace
# and the outing. Local hosts exchange visits with the other two towns.
func prepare(c,town: int):
	host = town
	history = []
	at = [0,0,0]
	parties = []
	stops = []
	doubles = []
	hint = -1
	costs.clear()
	for i in 3:
		if c.built.count(i)>=3 or i==sponsor or (sponsor<0 and i==town): doubles.append(i)
	var ranks := [0,0,0]
	for i in 9:
		var origin: int = c.built[i]
		var rank: int = ranks[origin]
		ranks[origin] += 1
		parties.append(c.tour.GUESTS[origin][rank])
		var other := origin if origin!=town else (town+1+rank%2)%3
		stops.append_array([other,town] if (i/3+rank)%2==0 else [town,other])
	target = distance(c,at)

func begin(c,town: int):
	if not c.finished() or host>=0 or town not in range(3): return
	prepare(c,town)

func riders(c,pos: Array,line: int) -> Array:
	var seats := []
	if line not in range(6): return seats
	var available: int = c.MASK[line]
	for row in 3:
		if pos[row]==6: continue
		var bit := 1<<int(stops[row*6+pos[row]])
		if available&bit:
			seats.append(row)
			if seats.size()==2: break
			if line not in doubles: available &= ~bit
	return seats

func step(pos: Array,seats: Array) -> Array:
	var after := pos.duplicate()
	for i in seats: after[i] += 1
	return after

func distance(c,pos: Array) -> int:
	if pos==END: return 0
	var key: int = pos[0]*49+pos[1]*7+pos[2]
	if not costs.has(key):
		# A departure serves at most two groups and advances each row
		# at most once. Stop as soon as a route meets both lower bounds.
		var remaining: int = 18-pos[0]-pos[1]-pos[2]
		var limit := maxi((remaining+1)/2,6-pos.min())
		var n := 19
		var singles := 0
		for line in [3,4,5,0,1,2]:
			var seats := riders(c,pos,line)
			if seats.size()==1:
				singles |= 1<<int(seats[0])
			elif seats.size()==2:
				n = mini(n,1+distance(c,step(pos,seats)))
				if n==limit: break
		# Several trains can carry the same lone group. Check each row
		# once and only if a single could still improve on the best pair.
		var single_limit := maxi(limit,1+remaining/2)
		for row in 3:
			if n<=single_limit: break
			if singles&(1<<row): n = mini(n,1+distance(c,step(pos,[row])))
		costs[key] = n
	return costs[key]

func suggest(c) -> int:
	var left := distance(c,at)
	for line in [3,4,5,0,1,2]:
		var seats := riders(c,at,line)
		if seats and distance(c,step(at,seats))<left: return line
	return -1

func names(pos: Array,seats: Array) -> String:
	var group := []
	for i in seats: group.append(parties[3*i+pos[i]/2])
	return " + ".join(group)

# Forecast a shared timetable without boarding anyone. Freight-only
# departures do not count against the excursion's gold ticket.
func forecast(c,lines: Array,held := 0) -> Dictionary:
	if host<0: return {}
	var pos := at.duplicate()
	var trains := history.size()
	for i in lines.size():
		if held&(1<<i): continue
		var seats := riders(c,pos,lines[i])
		if not seats: continue
		pos = step(pos,seats)
		trains += 1
		if pos==END: break
	var remaining := distance(c,pos)
	var arrived: int = pos[0]/2+pos[1]/2+pos[2]/2
	return {"pos":pos,"trains":trains,"arrived":arrived,"left":remaining,"extra":trains+remaining-target}

func arrive(c,line: int,notes: Array):
	boarded = []
	if host<0: return
	var seats := riders(c,at,line)
	if not seats: return
	hint = -1
	for row in seats: boarded.append(c.built[row*3+at[row]/2])
	var guests := names(at,seats)
	notes.append(EVENTS[host]+"    /    "+guests)
	history.append(line)
	at = step(at,seats)
	if at!=END:
		c.report = guests+"    •    "+c.NAMES[line]
		return
	if sponsor<0: sponsor = host
	if not best[host] or best[host].size()>history.size(): best[host] = history.duplicate()
	gold[host] = best[host].size()==target
	c.report = EVENTS[host]+("    •    Gold" if gold[host] else "")+"    /    +$%d per passenger booking"%fee(host)
	notes.append(LETTERS[host])
	host = -1
	history = []
	costs.clear()

func pack() -> Array:
	return [sponsor,best,host,history]

# Check every departure against this railway's actual construction order.
func replay(c,town: int,runs: Variant) -> bool:
	if not runs is Array or runs.size()>18: return false
	prepare(c,town)
	for line in runs:
		if not line is int: return false
		var seats := riders(c,at,line)
		if not seats: return false
		at = step(at,seats)
	history = runs.duplicate()
	return true

func restore(c,data: Variant):
	if c.built.size()!=9 or not data is Array or data.size()!=4: return
	if not data[0] is int or data[0] not in range(-1,3): return
	if not data[1] is Array or data[1].size()!=3: return
	var check = get_script().new()
	check.sponsor = data[0]
	for i in 3:
		var runs = data[1][i]
		if runs==[]: continue
		if check.sponsor<0 or not check.replay(c,i,runs) or check.at!=END: return
		check.gold[i] = runs.size()==check.target
	if check.sponsor>=0 and data[1][check.sponsor]==[]: return
	sponsor = data[0]
	best = data[1].duplicate(true)
	gold = check.gold.duplicate()
	if data[2] is int and data[2] in range(3):
		if not replay(c,data[2],data[3]) or at==END:
			host = -1
			history = []

func start(ui,town: int):
	begin(ui.s.council,town)
	ui.game.store_progress()
	ui.open("excursions")

func drive(ui,line: int):
	# An explicit passenger booking overrides the matching yard hold.
	var w = ui.s.council.winter
	if w.freight_only(line): w.held &= ~1
	ui.chapter.board.choose(ui,line)

func advise(ui):
	hint = suggest(ui.s.council)
	ui.open("excursions")

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	if host<0:
		ui.heading("Spring excursions    /    %d of 3"%count())
		ui.copy("Take nine groups on two-stop outings. Match the minimum train count to earn a gold ticket and another $2 per booking.")
		if sponsor<0:
			ui.copy("Your first host gets a second local coach, $4 per passenger booking and an autumn mail departure from the depot. Others earn $2.")
		else:
			ui.copy(c.NAMES[sponsor]+" keeps the extra coach. Base bonuses are $4 here and $2 at other hosts.")
		for i in 3:
			var action := "Start outing"
			if best[i]:
				ui.copy(LETTERS[i])
				action = ("Gold ticket" if gold[i] else "Ride again")+"    /    Best %d    •    +$%d"%[best[i].size(),fee(i)]
			var ticket: Button = ui.button(ui.sheet,EVENTS[i]+"    •    "+c.NAMES[i]+"\n"+action,start.bind(ui,i),ui.GREEN if not best[i] else ui.INK)
			var guide = ui.chapter.board.guide
			var photo := AtlasTexture.new()
			photo.atlas = load("res://art/home_"+guide.PHOTOS[i]+".jpg")
			photo.region = guide.CROPS[i]
			ticket.icon = photo
			ticket.add_theme_constant_override("icon_max_width",102)
			ticket.add_theme_constant_override("h_separation",18)
			ticket.alignment = HORIZONTAL_ALIGNMENT_LEFT
		ui.button(ui.sheet,"Back to council",ui.open.bind("council"),ui.INK)
		return
	ui.heading(EVENTS[host]+"    /    Trains run    %d"%history.size())
	var towns := []
	for i in doubles: towns.append(c.NAMES[i])
	ui.copy("The green groups board from top to bottom, one per stop. Locals take two at towns with three works or the first host. Double seats today at "+", ".join(towns)+".")
	for row in 3:
		var strip := HBoxContainer.new()
		ui.sheet.add_child(strip)
		for col in 3:
			var index := row*3+col
			var done: bool = at[row]>=col*2+2
			var current: bool = at[row]/2==col
			var card = ui.panel(strip,ui.GREEN if current else ("756654" if done else ui.INK),9)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.custom_minimum_size.x = 292
			var route: String = c.NAMES[stops[index*2]]+" → "+c.NAMES[stops[index*2+1]]
			if done: route = "Arrived"
			elif current and at[row]%2==1: route = "Last stop    •    "+c.NAMES[stops[index*2+1]]
			ui.label(card,parties[index]+"\n"+route,15,ui.CREAM,true)
	var left := distance(c,at)
	var pace := "Gold still possible" if left+history.size()==target else "Try again for gold after this outing"
	ui.label(ui.sheet,"Gold in %d trains    •    At least %d left    •    "%[target,left]+pace,17,ui.RED,true)
	for j in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for k in 3:
			var line := j*3+k
			var seats := riders(c,at,line)
			var text: String = "Drive "+c.NAMES[line]+"    ·    "+str(line+1)+"\n"+(names(at,seats) if seats else "No riders")
			var b: Button = ui.button(row,text,drive.bind(ui,line),ui.RED if hint==line else ui.GREEN if seats.size()==2 else ui.INK)
			b.add_theme_font_size_override("font_size",14)
			b.custom_minimum_size.x = 292
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = not seats
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	ui.button(tools,"Suggest a train    ·    H" if hint<0 else "Try "+c.NAMES[hint],advise.bind(ui),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hint>=0:
		ui.button(tools,"See passengers",inspect.bind(ui),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if c.winter.job>=0:
		ui.button(tools,"Plan with freight",ui.open.bind("winter"),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(tools,"Back to the railway",ui.close,ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# Stage one representative per group, keeping the third figure free for
# local passengers and hotel guests. A manual switch can change the seats.
func colors(c,line: int) -> Array:
	if host<0 or not c.finished() or c.winter.freight_only(line): return []
	var badges := []
	for row in riders(c,at,line):
		badges.append(c.built[row*3+at[row]/2])
	return badges

func inspect(ui):
	ui.close()
	var game = ui.game
	game.platform_view(0)
	for i in game.party.actors.size():
		var actor: Array = game.party.actors[i]
		game.loading[0].pose(actor,actor[0],PI+(i-1)*.21,0.,0.,.81 if i==2 else 0.)
	game.focus = Vector3(.36,1.,6.23)
	game.yaw = PI-.18
	game.pitch = .16
	game.distance = 3.36
	game.update_view()

func staged(c,manifest: Array) -> Array:
	if hint>=0 and manifest==[-1,-1]: return colors(c,hint)
	if host<0 or manifest.min()<0: return []
	var a: int = manifest[0]
	var b: int = manifest[1]
	return colors(c,a if a==b else c.orders.corridor(c,a,b))

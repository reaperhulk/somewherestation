extends RefCounted

const Keeper = preload("res://keeper.gd")
const TITLES := ["Shift whistle","Market day","Matinee"]
const AWARDS := [
	"Marta fits a brass anvil above the freight clock. The foundry crew can hear noon from the bridge.",
	"Inés hangs a ripe apple over the shop clock. The stalls open together for the first time.",
	"Mr. Bell mounts a gilded lyre above the hotel clock. Every player makes the downbeat."
]
var awards := 0
var jewels := 0
var active := -1
var left := [0,0,0]
var routes := []
var repeat := 0
var message := ""
var cache := {}

func price(c,town: int) -> int:
	var n: int = c.built.count(town)
	return 0 if awards==7 else 180-15*n-15*maxi(0,n-3)

func stride(c,i: int) -> int:
	return 3 if c.built.count(i)>=4 else 2

func hours(c,line: int) -> int:
	if line<3: return stride(c,line)
	for i in 3:
		if c.MASK[line]&(1<<i) and c.built.count(i)<3: return 1
	return 2

func step(c,at: Array,line: int) -> Array:
	var dest := at.duplicate()
	for i in 3:
		if c.MASK[line]&(1<<i):
			dest[i] -= hours(c,line)
			if dest[i]<0: return []
	return dest

# The deficit strictly decreases. Cache the shortest way to noon and
# reject a wind that would leave an isolated tick with no legal train.
func distance_to_noon(c,at: Array) -> int:
	if not at: return 99
	if at.max()==0: return 0
	var key: int = at[0]*144+at[1]*12+at[2]
	if not cache.has(key):
		var best := 99
		for i in 6: best = mini(best,1+distance_to_noon(c,step(c,at,i)))
		cache[key] = best
	return cache[key]

func partner(c,town: int) -> int:
	var a := (town+1)%3
	var b := (town+2)%3
	return b if (c.built.count(b)>c.built.count(a))!=bool(repeat%2) else a

func last_train(c,town: int) -> int:
	return c.MASK.find((1<<town)|(1<<partner(c,town)))

func start_at(c,town: int) -> Array:
	# Compose a solvable starting position from local and through calls.
	var values := [0,0,0]
	var near := partner(c,town)
	var far := 3-town-near
	var a := hours(c,last_train(c,town))
	var b := hours(c,c.MASK.find((1<<town)|(1<<far)))
	values[town] = stride(c,town)*(1+int(town==c.home))+a+b
	values[near] = stride(c,near)+a
	values[far] = b
	if awards==7:
		var add := (repeat%3)*hours(c,c.MASK.find((1<<near)|(1<<far)))
		values[near] += add
		values[far] += add+stride(c,far)
	return values

func commission(s,town: int) -> bool:
	var c = s.council
	if not c.finished() or town not in range(3) or active>=0 or (awards!=7 and awards&(1<<town)): return false
	var cost := price(c,town)
	if s.funds<cost: return false
	s.funds -= cost
	active = town
	left = start_at(c,town)
	routes.clear()
	message = TITLES[town]+"    •    Wind all three clocks to noon"
	return true

func options(c) -> Array:
	var lines := []
	if active>=0:
		for line in 6:
			if distance_to_noon(c,step(c,left,line))<99: lines.append(line)
	return lines

func departures(c) -> Array:
	# Reserve the final through service before choosing the first card.
	# Any remaining winds can be reordered because they only subtract hours.
	var lines := options(c)
	if lines.size()<=2: return lines
	var first: int = lines[0]
	if not jewels&(1<<active):
		var last := last_train(c,active)
		var spare := step(c,left,last)
		var best := distance_to_noon(c,spare)
		if best==0: first = last
		elif best<99:
			for line in lines:
				if distance_to_noon(c,step(c,spare,line))==best-1:
					first = line
					break
	for line in lines:
		if (line<3)!=(first<3): return [first,line]
	return [first,lines[0] if first!=lines[0] else lines[1]]

func preview(c,line: int) -> String:
	var after := step(c,left,line)
	var last := last_train(c,active)
	var tip := "All three strike noon" if after.max()==0 else "%d more by rail"%distance_to_noon(c,after)
	if not jewels&(1<<active) and distance_to_noon(c,step(c,left,last))<99:
		if after.max()==0: tip = "Noon    •    Ruby fitted" if line==last else "Noon    •    No ruby"
		elif distance_to_noon(c,step(c,after,last))==99: tip = "Closes the ruby route"
		else: tip = "Save "+c.NAMES[last]+" for last"
	return "Drive "+c.NAMES[line]+"    /    "+TITLES[active]+"\nAfter    %d    /    %d    /    %d o’clock\n"%[12-after[0],12-after[1],12-after[2]]+tip

func arrive(c,line: int,notes: Array):
	if active<0 or not c.finished() or line not in options(c): return
	routes.append(line)
	left = step(c,left,line)
	message = c.NAMES[line]+"    •    "+times()
	if left.max()==0:
		var reward: String = AWARDS[active]
		var earned: bool = line==last_train(c,active) and not jewels&(1<<active)
		if earned:
			jewels |= 1<<active
			notes.append(c.NAMES[active]+" unlocked a ruby bench. Open Spring excursions and press C.")
		if awards==7:
			repeat += 1
			reward = "Sunday concert %d    •    All three clocks struck together in %d trains."%[repeat,routes.size()-int(Keeper.used(routes))]
		message = ("Ruby bench in "+c.NAMES[active]+"    •    " if earned else "")+reward
		awards |= 1<<active
		active = -1
		routes.clear()
	notes.append(message)

func times() -> String:
	return "%d    /    %d    /    %d o’clock"%[12-left[0],12-left[1],12-left[2]]

func restore(c,data: Variant):
	if c.built.size()!=9: return
	if not data is Array or data.size()!=5: return
	if not data[0] is int or data[0] not in range(8) or not data[1] is int or data[1]<0 or data[1]>1000000: return
	if not data[4] is int or data[4] not in range(8): return
	awards = data[0]
	jewels = data[4]&awards
	repeat = data[1] if awards==7 else 0
	var town = data[2]
	if not town is int or town not in range(3) or (awards!=7 and awards&(1<<town)): return
	if not data[3] is Array or data[3].size()>18: return
	var at := start_at(c,town)
	var used := false
	for move in data[3]:
		if not move is int or move not in range(12): return
		var line: int = move%6
		if move>=Keeper.HAND:
			if used or Keeper.reason(c,self,town,at,line): return
			used = true
		at = step(c,at,line)
		if not at: return
	if at.max()==0 or distance_to_noon(c,at)==99: return
	active = town
	left = at
	routes = data[3].duplicate()

func view(ui,town: int):
	ui.close()
	var g = ui.game
	g.street_view()
	g.focus = Vector3(g.Model.SHOP_X[town]-1.22,[3.78,4.1,5.4][town],-1.04)
	g.distance = 4.95
	g.pitch = .14
	g.yaw = -.15
	g.update_view()

func buy(ui,town: int):
	if not commission(ui.s,town): return
	ui.game.build_shop(4)
	ui.game.store_progress()
	ui.game.play_effect(preload("res://audio/clock.wav"))
	view(ui,town)

func page(ui):
	var s = ui.s
	var c = s.council
	ui.heading("Main Street    /    The noon bells")
	ui.sheet.add_theme_constant_override("separation",7)
	if active<0:
		ui.copy("Wind the three street clocks with train arrivals. Each commission adds a permanent ornament to that town’s clock. More works lower the price." if awards!=7 else "All three ornaments are in place. Run a free Sunday concert. The starting hours change after each concert.")
		if message: ui.copy(message)
		ui.label(ui.sheet,"Treasury    $%d    •    %d of 3 ornaments"%[s.funds,count()],17,ui.GREEN,true)
		for i in 3:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			var title: String = c.NAMES[i]+"    /    "+TITLES[i]+("    •    Ruby" if jewels&(1<<i) else "")
			if awards!=7 and awards&(1<<i):
				ui.button(row,"Visit    •    "+title,view.bind(ui,i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			else:
				var cost := price(c,i)
				var b = ui.button(row,title+("    $%d"%cost if cost else "    •    Free"),buy.bind(ui,i),ui.RED)
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.disabled = s.funds<cost
				if awards==7: ui.button(row,"Visit",view.bind(ui,i))
	else:
		ui.copy("Bring all three clocks to noon. A single stop winds one by two hours, or three with four works. Through trains wind both by two if each has three works, otherwise one. Only trains that keep noon possible wind the clocks.")
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for i in 3:
			var b = ui.button(row,c.NAMES[i]+"    •    %d o’clock"%(12-left[i]),view.bind(ui,i),ui.INK)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.label(ui.sheet,TITLES[active]+"    •    %d trains run    /    %d more by rail"%[routes.size()-int(Keeper.used(routes)),distance_to_noon(c,left)],17,ui.GREEN,true)
		if not jewels&(1<<active):
			var last := last_train(c,active)
			var possible := distance_to_noon(c,step(c,left,last))<99
			ui.copy("For a ruby bench in "+c.NAMES[active]+", save "+c.NAMES[last]+" for last." if possible else "Finish the ornament now. Try for its ruby again at a Sunday concert.")
		elif routes: ui.copy("Last turn by hand" if routes.back()>=6 else "Last service    •    "+c.NAMES[routes.back()])
		if c.plans.host>=0:
			var label := "Key used" if Keeper.used(routes) else "One free turn"
			ui.button(ui.sheet,"K    "+Keeper.NAMES[c.plans.host]+" at "+c.NAMES[c.plans.host]+"    •    "+label,ui.open.bind("keeper"),ui.RED)
	for j in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for k in 3:
			var line := j*3+k
			var winds: bool = line in options(c)
			var text: String = "Drive "+c.NAMES[line]
			if active>=0:
				text += "\n"+(("+%d hours"%stride(c,line) if line<3 else "+%d at both stops"%hours(c,line)) if winds else "Fares only")
			var b = ui.button(row,text,ui.chapter.board.choose.bind(ui,line),ui.GREEN if winds or active<0 else ui.INK)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.custom_minimum_size.x = 218
	ui.button(ui.sheet,"Back to the railway",ui.close,ui.INK)

func count() -> int:
	return int(bool(awards&1))+int(bool(awards&2))+int(bool(awards&4))

extends RefCounted

# The first work owns the equipment. The player can reassign its destination
# between trains. Packed crates stay at the shed, crews finish their shift.
const TITLES := ["Forge siding","Fruit reserve","Relief crews"]
const PROMISE := ["Extra wagon on one through line","Save fruit for a later local","Alternate locals for extra supplies"]
const WINTER := ["Swap second wagons","Trade rear for lead","Rotate two rows"]
const STORY := [
	"Marta has a spare set of points. Pick a through line from Red Bluff and she’ll send an extra wagon from the far end on every run.",
	"Inés sets aside one crate on each train calling at Cottonwood. Send the chosen local to collect the entire reserve. Changing the destination keeps the fruit.",
	"Mr. Bell’s crews bring all three supplies when you alternate Silver Bend and the chosen local. Either can go first. Changing routes resets the shift."
]
const BOTH := [
	"Marta sends wagons on both through lines from Red Bluff. Pick the stop that gets one extra supply.",
	"Inés saves crates on every Cottonwood call. The priority local takes the reserve plus one. The other local gets one fresh apple crate while any are in store.",
	"Change locals to bring all three supplies. The new stop sends the bonus. On a Silver Bend run, the previous local sends it instead."
]
const UNLOCK := ["Both through lines carry wagons","Both locals collect fruit","Any change of local brings supplies"]
var apprentices := 0
var both_crews := 0
var seals := 0
var pending := -1
var target := -1
var reserve := 0
var last := -1

func active(c) -> bool:
	return c.built.size() in range(1,9) and target in range(3) and target!=c.built[0]

func paired(c) -> bool:
	return active(c) and seals==(7^(1<<c.built[0]))

func call_units(c) -> int:
	return 1+c.built.count(c.built[0])

func assign(c,town: int) -> bool:
	if c.built.size() not in range(1,9) or town not in range(3) or town==c.built[0]: return false
	if target!=town:
		if not paired(c): last = -1
		if target>=0 and c.built.size()==1:
			c.opening.clear()
			c.shift.future = -1
	target = town
	return true

func capacity(c) -> int:
	return 3+c.built.count(1)

func restore(c,data):
	if not data is Array or data.size() not in [3,4] or not data.all(func(i): return i is int): return
	if not assign(c,data[0]): return
	if data.size()==4 and data[3] in range(8): seals = data[3]&~(1<<c.built[0])
	if c.built[0]==1: reserve = clampi(data[1],0,capacity(c))
	if c.built[0]==2 and (data[2] in [2,target] or (paired(c) and data[2] in range(3))): last = data[2]

func bonus(c,line: int) -> Array:
	var extra := [0,0,0]
	if not active(c): return extra
	if paired(c):
		match c.built[0]:
			0:
				if line in [3,4]:
					var stop := line-2
					extra[stop] = 1+c.built.count(0)+int(stop==target)
			1:
				if reserve and line!=1 and line in range(3):
					extra[1] = reserve+1 if line==target else 1
			2:
				if line in range(3) and last>=0 and line!=last:
					var stop := last if line==2 else line
					extra = [1,1,1]
					extra[stop] += c.built.count(2)-1+int(stop==target)
		return extra
	match c.built[0]:
		0:
			if line==c.orders.corridor(c,0,target): extra[target] = 1+c.built.count(0)
		1:
			if line==target: extra[1] = reserve
		2:
			if line in [2,target] and last>=0 and line!=last:
				extra = [1,1,1]
				extra[target] += c.built.count(2)-1
	if qualified(target) and extra.max(): extra[unit(c)] += 1
	return extra

func qualified(town: int) -> bool:
	return town in range(3) and bool(seals&(1<<town))

func unit(c) -> int:
	return 1 if c.built[0]==1 else target

func reward(c) -> String:
	return "+1 "+["iron","food","hand"][unit(c)]+" per starred run"

func trial_line(c) -> int:
	return c.orders.corridor(c,0,target) if c.built[0]==0 else target

func estimate(c) -> Array:
	var v = preload("res://works_plan.gd").new().projected(c)
	var old = v.tour
	v.first.seals |= 1<<target
	var new_tour = old.get_script().new()
	new_tour.linked = old.linked.duplicate()
	new_tour.prepare(v)
	var results := []
	for t in [old,new_tour]:
		var standard: int = t.remaining([0,0])
		t.select_schedule(true)
		results.append([standard,t.remaining([0,0])])
	return results

func double_trial(s,town: int) -> bool:
	if town==s.council.home or s.first_load<0: return false
	return town==s.first_load or (s.first_load==3 and town!=s.cab_teacher())

func trained_seals(site: int,home: int) -> int:
	if home<0 or site==home or not apprentices&(1<<site): return 0
	return (7^(1<<site)) if both_crews&(1<<site) else 1<<home

func training_lock(s) -> String:
	var c = s.council
	if c.home<0 or c.built: return "Choose a home first"
	var town: int = c.goal()
	if both_crews&(1<<town): return "Both crews trained"
	if apprentices&(1<<town) and not double_trial(s,town): return "Home crew trained"
	if s.done&3: return "Finish today’s booking"
	var early = preload("res://early_services.gd")
	if early.active(s): return early.blocked(s,town)
	return "" if s.celebrated else "After the night train"

func train_home(ui):
	if ui.page!="council" or training_lock(ui.s): return
	pending = ui.s.council.goal()
	var early = preload("res://early_services.gd")
	if early.active(ui.s): early.drive(ui,pending)
	else: ui.chapter.board.choose(ui,pending)
	pending = -1

func challenge(ui):
	var c = ui.s.council
	if ui.page!="first_work" or not active(c) or qualified(target) or ui.s.done&3: return
	pending = trial_line(c)
	ui.chapter.board.choose(ui,pending)
	pending = -1

func arrive(c,line: int):
	if not active(c): return
	match c.built[0]:
		1:
			if line==target: reserve = 0
			elif c.MASK[line]&2: reserve = mini(capacity(c),reserve+1)
		2:
			if line in [2,target] or (paired(c) and line in range(3)): last = line

func status(c) -> String:
	if not active(c): return "Choose a destination"
	if paired(c): return "Both crews    •    "+c.NAMES[target]+" first"
	match c.built[0]:
		0: return c.NAMES[c.orders.corridor(c,0,target)]+"    +"+c.quantities(bonus(c,c.orders.corridor(c,0,target)))
		1: return "%d / %d crates for "%[reserve,capacity(c)]+c.NAMES[target]
	return "Start at either local" if last<0 else "Next local    /    "+c.NAMES[2 if last==target else target]

func set_route(ui,town: int):
	if not assign(ui.s.council,town): return
	ui.game.store_progress()
	ui.game.refresh()
	ui.open("first_work")

func page(ui):
	var c = ui.s.council
	var owner: int = c.built[0]
	ui.sheet.add_theme_constant_override("separation",4)
	ui.heading(c.WORKS[owner][0]+"    /    "+TITLES[owner])
	ui.copy(BOTH[owner] if paired(c) else STORY[owner])
	if owner==2 and paired(c):
		ui.copy("Each extra work in Silver Bend adds one to the bonus. A priority town sends one more.")
	else:
		ui.copy("Until work nine, each extra work in "+c.NAMES[owner]+" "+["adds one more supply per wagon.","makes room for one more crate.","adds one more supply from the chosen town."][owner])
	for town in 3:
		if town==owner: continue
		var title: String = c.NAMES[town]
		if paired(c):
			if owner==0: title += "    /    "+c.NAMES[c.orders.corridor(c,owner,town)]
			if owner==1: title += "    /    %d food now"%bonus(c,town)[1]
			if owner==2 and last==town: title += "    /    Last stop"
		else:
			match owner:
				0: title += "    /    "+c.NAMES[c.orders.corridor(c,owner,town)]+"    +%d "%(1+c.built.count(owner)+int(qualified(town)))+c.GOODS[town]
				1: title += "    /    Local collects up to %d food"%(capacity(c)+int(qualified(town)))
				2: title += "    /    Alternate with Silver Bend"
		if town==target: title += "    •    Priority" if paired(c) else "    •    Selected"
		if qualified(town): title += "    ✓"
		var b = ui.button(ui.sheet,title,set_route.bind(ui,town),ui.RED if town==target else ui.GREEN)
		b.disabled = town==target
	var heading := status(c)
	if paired(c):
		heading = ["Both sidings open","%d / %d crates in reserve"%[reserve,capacity(c)],"Last local    /    "+(c.NAMES[last] if last>=0 else "None")][owner]
	ui.label(ui.sheet,heading,18,ui.GREEN,true)
	if active(c):
		ui.copy("Total supplies on arrival    /    "+c.name_for(c.goal())+" needs "+c.quantities(c.missing(c.goal())) if c.missing(c.goal()).max() else "Supplies ready for "+c.name_for(c.goal()))
		var preferred := target
		if owner==0: preferred = c.orders.corridor(c,0,target)
		if owner==1 and not reserve: preferred = 1
		if owner==2 and last==target: preferred = 2
		for i in 2:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for j in 3:
				var line := i*3+j
				ui.chapter.board.line_button(ui,row,line)
				var b = row.get_child(-1)
				if line==preferred: b.name = "FirstDeparture"
				if bonus(c,line).max(): b.text = "★  "+b.text
		ui.label(ui.sheet,"★    Includes the first workplace’s extra supplies",16,ui.INK)
		var link: String = c.NAMES[c.orders.corridor(c,owner,target)]
		if paired(c):
			var partner: int = 3-c.home-owner
			if partner in c.built:
				ui.copy("After X, press B for "+c.NAMES[partner]+". Call again for +%d more on gold."%c.built.count(partner))
			elif c.built.size()<8: ui.copy("Build in "+c.NAMES[partner]+" to add a second call on starred trains.")
			ui.label(ui.sheet,"Free tour relays    •    ★ Final leg    W then X to choose +%d on gold"%call_units(c),16,ui.GREEN,true)
		elif qualified(target):
			ui.copy("Qualify the other town too    /    "+UNLOCK[owner])
			ui.label(ui.sheet,"Earned    /    "+reward(c)+"    •    Free tour relays on "+link,16,ui.GREEN,true)
		else:
			var trial = preload("res://pilot_run.gd")
			ui.copy(trial.RULES[owner]+" Brake on gold at the first stop.")
			var trips := estimate(c)
			var forecast = ui.label(ui.sheet,"Free relay on "+link+"    /    Estimated trains    •    Tour %d → %d    •    Charter %d → %d"%[trips[0][0],trips[1][0],trips[0][1],trips[1][1]],16,ui.GREEN,true)
			forecast.mouse_filter = Control.MOUSE_FILTER_STOP
			forecast.tooltip_text = ("Using the saved building order." if c.sites else "Keeping the next project and balancing later works.")+" New orders or a different yard can change the totals."
			var drive = ui.button(ui.sheet,"G    "+trial.TITLES[owner]+"    /    Drive "+c.NAMES[trial_line(c)]+"    •    "+reward(c),challenge.bind(ui),ui.RED)
			drive.disabled = bool(ui.s.done&3)
	ui.button(ui.sheet,"Valley council",ui.open.bind("council"),ui.INK)

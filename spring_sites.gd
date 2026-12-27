extends VBoxContainer

const Special = preload("res://town_special.gd")
const Slots = preload("res://service_plans.gd").SITES
var desk
var next_town: int
var from_builders: bool
var drafts := []

# Six sites are shared between two neighbours. Four lock a special,
# three apiece lock the fair. Home always has exactly three.
static func possible(home: int,built: Array) -> Array:
	var result := []
	for side in [1,2]:
		var town: int = (home+side)%3
		if built.count(3-home-town)<=2: result.append(town)
	if built.count((home+1)%3)<=3 and built.count((home+2)%3)<=3:
		result.append(Special.FAIR)
	return result

static func consequence(c,town: int) -> String:
	var before := possible(c.home,c.built)
	var after := possible(c.home,c.built+[town])
	if after.size()==1:
		return "Earns "+Special.TITLES[after[0]]+" plate" if before.size()>1 else "Already set    /    "+Special.TITLES[after[0]]
	for city in before:
		if city not in after: return "Rules out "+Special.TITLES[city]
	return "Keeps %d routes open"%after.size()

# Change only the necessary sites, latest first. Leave the opening pair,
# earlier trade terms and the player's next selection intact where possible.
static func closest(c,next: int,city: int,plan: Array) -> Array:
	if city not in possible(c.home,c.built+[next]): return []
	var draft := plan.duplicate()
	draft[c.built.size()] = next
	var town: int = city if city!=Special.FAIR else (c.home+1)%3
	var other: int = 3-c.home-town
	var need: int = 3-draft.count(town) if city==Special.FAIR else maxi(0,4-draft.count(town))
	for i in range(Slots.size()-1,-1,-1):
		var slot: int = Slots[i]
		if not need or slot<=c.built.size(): break
		if draft[slot]==(other if need>0 else town):
			draft[slot] = town if need>0 else other
			need -= signi(need)
	return draft

func page(ui,town: int,builders := false):
	from_builders = builders
	name = "SpringSites"
	desk = ui
	next_town = town
	var c = ui.s.council
	var planner = ui.chapter.board.planner
	planner.prepare(ui)
	ui.heading("Spring trains    /    "+c.name_for(town)+" next")
	ui.copy("Four works in one town secure its special. Three in each town bring the Valley fair. Choose a train to review the fewest changes to your building order.").custom_minimum_size.x = 865
	ui.sheet.add_child(self)
	add_theme_constant_override("separation",7)
	for side in [1,2,3]:
		var city: int = (c.home+side)%3 if side!=3 else Special.FAIR
		var draft := closest(c,town,city,planner.draft)
		drafts.append(draft)
		var title: String = "%d    %s    /    %s"%[side,Special.TITLES[city],c.NAMES[city] if city<3 else "All towns"]
		var detail := "Unavailable after this project" if city in possible(c.home,c.built) else "Ruled out by earlier works"
		if draft:
			var changed := []
			for slot in Slots:
				if draft[slot]!=planner.draft[slot]: changed.append("%d → %s"%[Slots.find(slot)+1,c.NAMES[draft[slot]]])
			detail = "Nine works keys    •    "+",   ".join(changed) if changed else "Matches the current plan"
			title += "    •    %d Red Bluff    /    %d Cottonwood    /    %d Silver Bend"%[draft.count(0),draft.count(1),draft.count(2)]
		var pick = ui.button(self,title+"\n"+Special.RULES[city]+"\n"+detail,review.bind(side-1),ui.GREEN if draft else ui.INK)
		pick.disabled = draft.is_empty()
		pick.focus_mode = Control.FOCUS_NONE
	ui.copy("The special can carry up to three groups at once. Review the order before saving. No supplies are spent.")
	ui.button(ui.sheet,"Esc    Back to both sites",back,ui.INK)

func review(i: int):
	if not drafts[i]: return
	var planner = desk.chapter.board.planner
	if planner.draft!=drafts[i]:
		planner.remember()
		planner.draft = drafts[i].duplicate()
	desk.open("works_plan")

func back():
	if from_builders:
		desk.open("builders_train")
		return
	desk.open("works_choice")
	desk.sheet.get_node("WorksChoice").select(next_town)

func key(code: int):
	if code==KEY_ESCAPE: back()
	elif code in [KEY_1,KEY_2,KEY_3]: review(code-KEY_1)

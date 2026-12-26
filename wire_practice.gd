extends RefCounted

var watch := 1
var compare := false

func open(ui,n := 1):
	watch = n
	compare = false
	ui.open("wire_practice")

func key(ui,code: int):
	var plan = ui.chapter.board.planner
	var site := 3*watch
	var editable: bool = site>=ui.s.council.built.size()
	match code:
		KEY_ESCAPE: ui.open("works_plan")
		KEY_W: open(ui,3-watch)
		KEY_D:
			if editable:
				compare = not compare
				ui.open("wire_practice")
		KEY_P:
			if editable and compare: plan.toggle(ui,plan.SITES.find(site))
		_: ui.sheet.find_child("WireSample",true,false).key(code)

func page(ui):
	var c = ui.s.council
	var plan = ui.chapter.board.planner
	var m = c.midnight
	var site := 3*watch
	var maker: int = m.equipment(plan.draft,watch)
	var locked: bool = site<c.built.size()
	if compare: maker = 3-plan.base-maker
	var other: int = 3-plan.base-maker
	ui.heading("Wire practice    /    "+m.WATCH[watch])
	ui.copy("Work %d (plan key %d) supplies the keys for all three trains of watch %d. Try the same puzzle with either supplier. At midnight, the seasons and your stops change the wires."%[site+1,plan.SITES.find(site)+1,watch+1] if not locked else "Work %d is open. Its keys serve all three trains of watch %d. At midnight, the seasons and your stops change the wires."%[site+1,watch+1])
	ui.label(ui.sheet,c.NAMES[maker]+"    /    "+m.TOOLS[maker]+"    •    "+("Alternative" if compare else ("Built" if locked else "In your plan")),19,ui.RED,true)
	ui.copy(m.RULES[maker]+" Press 1–%d or click. Pale keys are down."%(5+2*watch))
	var frame = ui.panel(ui.sheet)
	var sample := preload("res://wire_panel.gd").new()
	sample.name = "WireSample"
	sample.custom_minimum_size = Vector2(938,166)
	frame.add_child(sample)
	sample.practice = ui.label(ui.sheet,"",17,ui.GREEN,true)
	sample.sample(maker,watch)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"H    Hint",sample.key.bind(KEY_H),ui.GREEN)
	ui.button(row,"X    Reset",sample.key.bind(KEY_X),ui.INK)
	ui.button(row,"W    Try watch %d"%(4-watch),open.bind(ui,3-watch),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not locked: ui.button(row,"D    Try "+c.NAMES[other],key.bind(ui,KEY_D),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if compare: ui.button(row,"P    Put in plan",key.bind(ui,KEY_P),ui.RED)
	ui.button(row,"Esc    Back",ui.open.bind("works_plan"),ui.INK)

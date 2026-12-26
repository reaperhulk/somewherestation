extends "res://site_work.gd"

# The planner owns undo and persistence. Even the forecast gets its own draft.
var plan
var previous := []
var old_visible := false
var heading: Label
var timetable: Label
var swap: Button
var slots: HBoxContainer
var other: int
var controls_visible: bool

func begin(g, i: int):
	game = g
	index = i
	var ui = g.desk
	var planner = ui.chapter.board.planner
	plan = planner.get_script().new()
	plan.base = planner.base
	plan.draft = planner.draft.duplicate()
	previous = g.view_book.snapshot(g)
	controls_visible = ui.controls.visible
	ui.shade.hide()
	ui.controls.hide()
	ui.add_child(self)
	g.reset_view()
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",6)
	heading = ui.label(stack,"",20,ui.HONEY,true)
	timetable = ui.label(stack,"",17,ui.CREAM)
	timetable.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	slots = HBoxContainer.new()
	stack.add_child(slots)
	var actions := HBoxContainer.new()
	stack.add_child(actions)
	swap = ui.button(actions,"",change_town)
	ui.button(actions,"B    Balance",fill.bind(false))
	ui.button(actions,"Space    Favor this town",fill.bind(true))
	ui.button(actions,"Return    Use draft",leave.bind(true),ui.RED)
	ui.button(actions,"Esc    Cancel",leave.bind(false),ui.INK)
	for b in actions.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_top = -220
	offset_bottom = -16
	refresh_preview()

func clear_model():
	if not sample: return
	sample.free()
	if game.landmarks[index]: game.landmarks[index].visible = old_visible

func change_town():
	clear_model()
	index = other
	refresh_preview()

func fill(favor: bool):
	plan.draft = game.service.council.built.duplicate()
	plan.fill(posmod(index-plan.base,3) if favor else 0)
	refresh_preview()

func move_work(n: int):
	var slot: int = plan.SITES[n]
	if slot<game.service.council.built.size(): return
	plan.draft[slot] = 3-plan.base-plan.draft[slot]
	refresh_preview()

func refresh_preview():
	clear_model()
	var ui = game.desk
	var board = ui.chapter.board
	var c = ui.s.council
	other = 3-plan.base-index
	var count: int = plan.draft.count(index)
	if game.landmarks[index]:
		old_visible = game.landmarks[index].visible
		game.landmarks[index].hide()
	sample = preload("res://civic_works.gd").new()
	sample.build(index,count,-2,c.plans.partner if c.plans.loan_from==index else -1)
	game.add_child(sample)
	sample.ring()
	game.focus = sample.to_global([Vector3(0,1.51,.35),Vector3(0,1.61,.19),Vector3(0,1.99,.48)][index])
	if sample.vane: game.focus.y += [.45,.24,.69 if count==6 else .24][index]
	game.yaw = board.WORK_YAW[index]
	game.pitch = board.WORK_PITCH[index]
	game.distance = [9.4,11.2,12.35][index]
	game.update_view()
	var latest: String = c.WORKS[index][count-1] if count else "Empty site"
	heading.text = "%s    /    %s    •    %d of 6       |       %s    •    %d of 6       |       1–6    Move a project"%[c.NAMES[index],latest,count,c.NAMES[other],6-count]
	var stops := []
	for town in preload("res://mesa_line.gd").itinerary(plan.draft): stops.append(c.NAMES[town])
	var v = plan.forecast(c)
	var hub: int = v.outings.terminal(v)
	var stage: int = v.outings.stage(v)
	var ride: String = c.NAMES[hub]+"    •    "
	if stage>=0: ride += "Meet the "+c.NAMES[stage]+" stage"
	else: ride += plan.Plans.PERKS[plan.draft.count(hub)-4]
	timetable.text = "High Mesa    "+ " → ".join(stops)+"        /        Spring at "+ride
	if count in [0,6]:
		var short_town: int = index if not count else other
		timetable.text += "        /        Supply "+c.NAMES[short_town]+" early for teamsters"
	swap.text = "Tab    See "+c.NAMES[other]
	for b in slots.get_children():
		slots.remove_child(b)
		b.queue_free()
	for n in 6:
		var slot: int = plan.SITES[n]
		var city: int = plan.draft[slot]
		var level: int = plan.draft.slice(0,slot).count(city)
		var locked: bool = slot<c.built.size()
		var label := "Open" if locked else str(n+1)
		var b = ui.button(slots,label+"    "+c.NAMES[city]+"\n"+c.WORKS[city][level],move_work.bind(n),ui.GREEN if city==index else ui.INK)
		b.disabled = locked
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL

func _process(delta: float):
	if sample: sample.advance_bell(delta)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo or event.alt_pressed or event.is_command_or_control_pressed(): return
	match event.keycode:
		KEY_TAB: change_town()
		KEY_SPACE: fill(true)
		KEY_B: fill(false)
		KEY_ENTER,KEY_KP_ENTER: leave(true)
		KEY_ESCAPE: leave(false)
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6: move_work(event.keycode-KEY_1)

func leave(keep: bool):
	if game.site_work!=self: return
	clear_model()
	game.site_work = null
	var ui = game.desk
	ui.controls.visible = controls_visible
	ui.shade.show()
	game.view_book.apply_view(previous,game)
	hide()
	queue_free()
	if not keep: return
	var planner = ui.chapter.board.planner
	if plan.draft!=planner.draft:
		planner.remember()
		planner.draft = plan.draft.duplicate()
	if ui.page=="home_preview": planner.close(ui,true)
	else: ui.open("works_plan")

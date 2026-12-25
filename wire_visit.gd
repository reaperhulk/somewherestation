extends "res://site_work.gd"

# A same-day stamp on a split local or western train identifies the pickup.
# Ordinary split waybills carry negative completion dates.
static func latest(s) -> int:
	if not s.register.entries or s.done: return -1
	var entry: Dictionary = s.register.entries[0]
	if entry.day!=s.day-1 or entry.pair[0]==entry.pair[1]: return -1
	if entry.get("train")!="local" and (s.level<2 or entry.get("train")!="west"): return -1
	for town in entry.pair:
		var stage: int = s.stamps[town]
		if stage<2: continue
		var i: int = town*3+stage-1
		# Edith’s press is installed when the western line opens.
		if i==2 and s.level<2: continue
		if s.charter.dates[i]==entry.day: return i
	return -1

var heading: Label
var story: Label
var keep_button: Button
var back_button: Button
var answers := []
var question := 0
var original: Node3D

func begin(g, i: int):
	game = g
	index = i
	var ui = g.desk
	answers = [ui.s.seats.choices[i],ui.s.tags.choices[i]]
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",8)
	heading = ui.label(stack,"",19,ui.HONEY,true)
	story = ui.label(stack,"",17,ui.CREAM)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	story.custom_minimum_size.y = 50
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",9)
	for n in 2: options.append(ui.button(row,"",try_on.bind(n)))
	keep_button = ui.button(row,"",advance,ui.RED)
	back_button = ui.button(row,"Esc    Later",leave.bind(false),ui.INK)
	for child in row.get_children():
		child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		child.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -186
	scene()
	ask()

func scene():
	match index:
		1:
			game.ortega_view()
			if game.site_work: game.distance = 8.7
		2: game.bluff.press_view(game)
		4:
			game.school_view()
			if game.site_work: game.distance = 11.6
		5: game.orchard_view()
		7: game.bend_stop.fountain_view(game)
		8:
			# Keep the same performance through both questions and the reply.
			if game.focus!=game.view_book.CLINIC_FOCUS: game.bend_stop.clinic_view(game)
	game.update_view()

func desktop(bird: bool):
	game.focus = game.cottonwood.DESK+Vector3.UP*(.077 if bird else .018)
	game.distance = 1.13
	game.pitch = .45 if bird else .79
	game.yaw = 1.07 if bird else .16
	game.update_view()

func ask():
	var s = game.service
	var who: String = s.letters.WRITERS[index]
	heading.text = s.TOWNS[index/3]+"    /    "+who+"    •    "+s.LETTERS[index/3][index%3]
	question = answers.find(-1)
	if question<0:
		for button in options: button.hide()
		story.text = game.desk.HomeNote.message(s,index)
		if index==4 and not game.cottonwood.recital[1]: desktop(answers[1]==1)
		if index==1: game.ortega_tile_view()
		keep_button.text = "Return    Back to the railway"
		back_button.hide()
		var activity := ""
		match index:
			1:
				if not s.rain.planted: activity = "Split the rainwater"
			4: activity = "Sew the window shades"
			5: activity = "Visit the orchard"
			7: activity = "Sail Ramón’s boat"
			8:
				if s.birds.unlocked(s): activity = "Dr. Chen’s birds"
		if activity:
			options[0].text = "3    "+activity
			options[0].modulate = Color.WHITE
			options[0].pressed.disconnect(try_on.bind(0))
			options[0].pressed.connect(lesson)
			options[0].show()
		return
	var seat: Array = s.seats.STORIES[index]
	var tag: Array = s.tags.TAGS[index]
	story.text = seat[0] if question==0 else tag[0]
	for n in 2: options[n].text = str(n+1)+"    "+(seat[1][n] if question==0 else tag[n+1])
	keep_button.text = "Return    Next" if answers.count(-1)>1 else "Return    Keep & read reply"
	pick = -1
	try_on(0)

func clear_preview():
	if index==7: game.bend_stop.paint_pool(game.service.tags.choices[7])
	if sample:
		sample.free()
		sample = null
	if original:
		original.show()
		original = null

func try_on(n: int):
	if question<0 or pick==n: return
	pick = n
	for j in 2: options[j].modulate = Color("ffcc76") if j==n else Color.WHITE
	clear_preview()
	game.desk_sound(game.TAG)
	var preview := answers.duplicate()
	preview[question] = n
	if index==1:
		original = game.west_land().home
		original.hide()
		var house = game.Bluff.Ortega.new()
		sample = house
		game.add_child(house)
		house.build(game.service,preview)
		house.panes.set_shader_parameter("dusk",game.evening)
		if question==0:
			game.focus = house.SITE+(house.STEP if n==0 else house.STOVE)
			game.distance = 2.72
			game.pitch = .79 if n==0 else .034
			game.yaw = -.21 if n==0 else -.05
		else:
			game.focus = house.CENTER
			game.distance = 8.7
			game.pitch = .37
			game.yaw = -.33
	elif index==7 and question==1:
		game.bend_stop.paint_pool(n)
		game.focus = game.bend_stop.town.fountain.position+Vector3(0,.38,.99)
		game.distance = 1.56
		game.pitch = .155
		game.yaw = -.08
	elif index==2:
		game.bluff.pull_press()
	elif index==4 and question==1:
		var gift := Model.new()
		sample = gift
		game.add_child(gift)
		game.cottonwood.school_gifts(gift,n,preview[0])
		gift.finish()
		desktop(n==1)
	game.update_view()

func advance():
	if question<0:
		leave(false)
		return
	answers[question] = pick
	if not answers.has(-1):
		clear_preview()
		var s = game.service
		if s.seats.choices[index]<0: s.seats.choose(s,index,answers[0])
		if s.tags.choices[index]<0: s.tags.choose(s,index,answers[1])
		if index==1: game.west_land().settle_home(s,game.evening)
		if index==4: game.cottonwood.settle(s,game.evening)
		if index==7: game.bend_stop.paint_pool(s.tags.choices[7])
		game.store_progress()
		game.desk_sound(game.CHECK_MARK)
		scene()
	ask()

func lesson():
	if question>=0: return
	if index==7:
		leave(false)
		game.FountainVisit.open_pool(game.desk)
		return
	if index==5 or (index==8 and game.service.birds.unlocked(game.service)):
		leave(false)
		game.desk.open("orchard" if index==5 else "birds")
		return
	if index==4:
		leave(false)
		preload("res://sewing_class.gd").open(game)
		return
	if index!=1 or game.service.rain.planted: return
	leave(false)
	game.desk.water_porch()

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_3: lesson()
		KEY_1,KEY_LEFT: try_on(0)
		KEY_2,KEY_RIGHT: try_on(1)
		KEY_ENTER,KEY_KP_ENTER: advance()
		KEY_ESCAPE: leave(false)

func leave(_keep: bool):
	if not game.site_work: return
	clear_preview()
	game.site_work = null
	hide()
	queue_free()
	game.desk.controls.show()
	scene()
	game.desk.update()

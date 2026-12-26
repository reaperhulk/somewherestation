extends PanelContainer

var game
var meal
var c
var dock
var frame: Transform3D
var jars := []
var drive: Button
var garden: Button
var note: Label
var lamp: OmniLight3D

func build(ui):
	game = ui.game
	c = ui.s.council
	meal = c.winter.breakfast
	frame = game.camera.global_transform
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	ui.controls.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9))
	var column := VBoxContainer.new()
	add_child(column)
	note = ui.label(column,"",17,ui.CREAM,true)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	column.add_child(row)
	for i in 3:
		var b = ui.button(row,"",select.bind(i),ui.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		jars.append(b)
	drive = ui.button(row,"",depart,ui.RED)
	drive.custom_minimum_size.x = 217
	if meal.watered: garden = ui.button(row,"G    "+c.NAMES[meal.garden_train()],depart.bind(true),ui.GREEN)
	if meal.gifts: ui.button(row,"C    Spring car",coaches,ui.GREEN)
	if game.landmarks[1].team or (c.winter.reunion and c.winter.reunion[0]==1):
		ui.button(row,"Tab    "+("Pear" if game.landmarks[1].team else "Tin train"),extra,ui.INK)
	ui.button(row,"Return    Freight",ui.open.bind("winter"),ui.INK)
	for item in row.get_children(): item.focus_mode = Control.FOCUS_NONE
	refresh()
	# Soft light from the school window. Only present for this portrait.
	lamp = OmniLight3D.new()
	game.landmarks[1].add_child(lamp)
	lamp.position = Vector3(-.32,1.28,1.56)
	lamp.light_color = Color("ffdfb5")
	lamp.light_specular = .1
	lamp.light_energy = .66
	lamp.omni_range = 1.69

func refresh():
	for i in 3:
		var label: String = meal.BAKING[i] if meal.gifts&(1<<i) else ("Unpack" if meal.packed==i else meal.JAM[i]+" jam")
		jars[i].text = "%d   %s\n%s"%[i+1,c.NAMES[i],label]
	drive.text = "Space    "+c.NAMES[meal.line(c,meal.packed)] if meal.packed>=0 else "All three served" if meal.gifts==7 else "Choose a jar"
	drive.disabled = blocked()
	if garden:
		garden.visible = meal.packed>=0 and meal.line(c,meal.packed)!=meal.garden_train()
		garden.disabled = blocked(true)
	if meal.packed>=0:
		note.text = meal.status(c)+" for "+c.NAMES[meal.packed]+"    •    Bring back "+meal.BAKING[meal.packed].to_lower()
		if drive.disabled and (not garden or not garden.visible or garden.disabled): note.text += "    /    Finish your bookings first"
	else:
		note.text = "School breakfast    /    Choose a town to send jam. Bring back a treat for the children." if meal.gifts!=7 else "Breakfast is ready. Choose a plate to read the note."

func select(town: int):
	if meal.gifts&(1<<town):
		note.text = meal.NOTES[town]
		return
	meal.packed = -1 if meal.packed==town else town
	game.store_progress()
	game.desk_sound(preload("res://audio/clack.wav"),1.32)
	refresh()

func coaches():
	game.desk.open("spring_coaches" if c.outings.host<0 else "excursions")
	var pick = game.desk.sheet.find_child("BreakfastPick",true,false)
	if pick: pick.grab_focus()

func extra():
	c.winter.team_key(game,KEY_TAB)

func blocked(alternate := false) -> bool:
	var s = game.service
	if meal.packed<0 or s.done&3 or game.moving or game.driver or s.district.pledge>=0 or s.album.selected>=0 or s.reminder()>=0: return true
	var line: int = meal.line(c,meal.packed)
	if alternate:
		if not meal.watered or meal.garden_train()==line: return true
		line = meal.garden_train()
	var pair: int = c.pair_for(s,line)
	return not s.available_pair(pair/3,pair%3)

func depart(alternate := false):
	if blocked(alternate): return
	game.desk.chapter.board.choose(game.desk,meal.garden_train() if alternate else meal.line(c,meal.packed))

func dismiss():
	hide()
	if is_instance_valid(lamp): lamp.queue_free()
	dock.show()
	queue_free()

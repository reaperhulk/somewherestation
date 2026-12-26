extends PanelContainer

var game
var meal
var frame: Transform3D
var dock
var hint: Label
var row: HBoxContainer
var choices := []
var selected := -1
var plant: Button

func build(ui,state):
	game = ui.game
	meal = state
	game.focus = Vector3(20.1,.49,-1.77)
	if meal.plot>=0: game.focus.x = game.apple.PLOTS[meal.plot].x
	game.yaw = PI-.03
	game.pitch = .25
	game.distance = 2.6
	game.update_view()
	frame = game.camera.global_transform
	game.apple_dock = self
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	ui.controls.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f5",9))
	var column := VBoxContainer.new()
	add_child(column)
	hint = ui.label(column,"",17,ui.CREAM,true)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row = HBoxContainer.new()
	column.add_child(row)
	for i in 2:
		var title: String = "Cottonwood local" if i==0 else ui.s.council.NAMES[meal.seed_train]
		var b = ui.button(row,"%d    "%(i+1)+title,select.bind(i),ui.GREEN)
		choices.append(b)
	plant = ui.button(row,"Space    Plant",sow,ui.RED)
	ui.button(row,"8    School pantry",pantry,ui.GREEN)
	ui.button(row,"Return    Winter freight",back,ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	refresh()

func refresh():
	var c = game.service.council
	for b in choices: b.visible = meal.plot<0
	plant.visible = meal.plot<0
	plant.disabled = selected<0
	if meal.plot>=0:
		var train: String = c.NAMES[meal.garden_train()]
		hint.text = train+"    •    Any school jam and +$2 per paid booking" if meal.watered else "Bring water on the next "+train+" train. Then it carries any school jam and earns +$2 per booking."
	elif selected<0:
		hint.text = "Pick a bed by the fence. Its train will carry any school jam and earn +$2 per booking."
	else:
		hint.text = "Plant here permanently? Bring water on "+("the Cottonwood local" if selected==0 else c.NAMES[meal.seed_train])+" to earn the bonus."
		for i in 2: choices[i].add_theme_color_override("font_color",Color("ffcb6a") if i==selected else Color(game.desk.CREAM))

func select(i: int):
	if meal.plot>=0: return
	selected = i
	game.desk_sound(preload("res://audio/clack.wav"),1.2)
	refresh()

func sow():
	if selected<0 or meal.plot>=0: return
	meal.plot = selected
	game.fit_apple()
	game.store_progress()
	game.desk_sound(preload("res://audio/atlas_bell.wav"),1.2)
	refresh()

func pantry():
	game.service.council.winter.visit(game.desk,1)

func back():
	game.desk.open("winter")

func handle(event):
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1,KEY_2: select(event.keycode-KEY_1)
			KEY_8: pantry()
			KEY_SPACE: sow()
			KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER: back()
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT and event.pressed:
		var cam = game.camera
		var ray: Vector3 = cam.project_ray_normal(event.position)
		var hit = Plane(Vector3.UP,.09).intersects_ray(cam.project_ray_origin(event.position),ray)
		if hit==null: return
		for i in 2:
			if absf(hit.x-game.apple.PLOTS[i].x)<.38 and absf(hit.z-game.apple.PLOTS[i].z)<.31: select(i)

func dismiss():
	hide()
	dock.show()
	queue_free()

extends Control

# Project the hooks from the ticket window so hit testing follows the
# window size, camera offset and zoom. Leave orbit gestures to the station.
var ui
# A saved camera can enter either display before the first guided visit.
var selected := 0
var pressed := -1
var origin := Vector2.ZERO
var reading := false

func setup(desk):
	ui = desk
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hide()

func at_playbill() -> bool:
	var g = ui.game
	return g.playbill!=null and g.town.visible and g.focus.is_equal_approx(g.Playbill.FOCUS)

func at_pass() -> bool:
	var g = ui.game
	return g.focus.is_equal_approx(g.Counter.PASS_FOCUS) and g.scenery.counter.visible and g.scenery.counter.punched!=0

func at_counter() -> bool:
	var g = ui.game
	return g.focus.is_equal_approx(g.Counter.FOCUS) and g.scenery.counter.visible

func counter_items() -> int:
	if ui.game.scenery.penny_whistle: return 5
	return 4 if ui.game.scenery.counter.punched else 3

func at_tray() -> bool:
	var g = ui.game
	return g.scenery.parcel_tray!=null and g.scenery.parcel_tray.visible and g.focus.is_equal_approx(g.ParcelTray.FOCUS)

func at_bundle() -> bool:
	var g = ui.game
	return g.scenery.note_bundle!=null and g.scenery.note_bundle.visible and g.focus.is_equal_approx(g.NoteBundle.FOCUS)

func at_copy() -> bool:
	var g = ui.game
	return g.scenery.depot_copy!=null and g.scenery.depot_copy.visible and g.focus.is_equal_approx(g.DepotCopy.FOCUS)

func at_table() -> bool:
	var g = ui.game
	return g.scenery.supper_table!=null and g.scenery.supper_table.visible and g.focus.is_equal_approx(g.SupperTable.FOCUS)

func at_line() -> bool:
	var g = ui.game
	return g.scenery.porter_line!=null and g.scenery.porter_line.visible and g.focus.is_equal_approx(g.PorterLine.FOCUS)

func at_book() -> bool:
	var g = ui.game
	return g.scenery.evening_book!=null and g.scenery.evening_book.visible and g.focus.is_equal_approx(g.EveningBook.FOCUS)

func flag_town() -> int:
	var g = ui.game
	if not g.street_mode or not g.street or not g.street.bunting or not g.street.bunting.visible: return -1
	var line = g.street.bunting
	for i in 3:
		if line.mask & (63<<(6*i)) and g.focus.is_equal_approx(line.target(i)): return i
	return -1

func at_tiles() -> bool:
	return ui.game.focus==ui.game.Tiles.FOCUS

func at_stand() -> bool:
	var g = ui.game
	if not g.street_mode or not g.street or not g.street.press or not g.street.press.visible: return false
	var stand = g.street.press
	if g.focus.is_equal_approx(stand.FOCUS): return ui.s.district.publishing()
	return stand.headline>=0 and g.focus.is_equal_approx(stand.to_global(stand.rack(stand.headline/15)))

func stand_items() -> Array:
	var stand = ui.game.street.press
	if not ui.game.focus.is_equal_approx(stand.FOCUS): return [9+stand.headline/15]
	var items := [9,10,11]
	if stand.editions==[7,7,7]: items.append(12)
	for site in 3:
		for town in 3:
			if stand.editions[town] & (1<<site): items.append(town*3+site)
	return items

func step_stand(key: Key):
	var items := stand_items()
	var step := -1 if key in [KEY_LEFT,KEY_UP] else 1
	if key in [KEY_LEFT,KEY_RIGHT]:
		select(items[posmod(items.find(selected)+step,items.size())])
		return
	# Follow the town column, skipping empty cards. The collector’s
	# volume at the far right shares the Silver Bend column.
	var column := mini(selected-9,2) if selected>=9 else selected/3
	var row := 0 if selected>=9 else selected%3+1
	for n in range(1,5):
		var target := posmod(row+n*step,4)
		var index := column+9 if not target else column*3+target-1
		if index in items:
			select(index)
			return

func open_issue(index: int):
	var d = ui.s.district
	reading = true
	if index<9:
		ui.edition = index/3
		ui.read_clipping(index%3)
	elif index==12:
		if d.clippings.count()==9: ui.open("extra")
		else:
			var next: int = d.clippings.next_story(d,0)
			ui.edition = next/3
			ui.read_clipping(next%3)
	elif ui.game.street.press.headline>=0 and index-9==ui.game.street.press.headline/15:
		ui.home_edition()
	else:
		ui.edition = index-9
		ui.open("gazette")

func at_marks() -> bool:
	var g = ui.game
	return g.freight_marks!=null and g.focus.is_equal_approx(g.freight_marks.to_global(g.freight_marks.CENTER))

func at_loans() -> bool:
	var g = ui.game
	return g.street_mode and g.porch==0 and g.street and g.street.loans and g.focus.is_equal_approx(g.street.loans.FOCUS)

func at_posters() -> bool:
	var g = ui.game
	return g.street_mode and g.porch==0 and g.street and g.street.posters and g.focus==g.street.posters.FOCUS

func at_toy() -> bool:
	var g = ui.game
	return g.street_mode and g.porch==0 and g.street and g.street.toy and g.street.toy.relays>0 and g.focus==g.street.toy.focus()

func at_crates() -> bool:
	var g = ui.game
	if not g.street_mode or g.porch!=0 or not g.street or not g.street.brands: return false
	return g.focus==g.Model.Labels.FOCUS+Vector3.UP*(0.13 if g.street.toy else 0.)

func at_cider() -> bool:
	var g = ui.game
	return g.street_mode and g.porch<0 and g.focus==g.Model.CIDER_FOCUS and ui.s.cider.filled()>0

func at_bottles() -> bool:
	var g = ui.game
	return g.street_mode and g.porch==1 and g.focus==g.Model.STORE_WINDOW and ui.s.cider.tasted!=0

# Invert the mercantile grid in panes.gdshader. Column zero is signage.
# The painted display sits 23 mm behind the front surface of the sash.
const BAY := Vector2(0.655/4.,0.858/3.38)

func bottle_center(index: int) -> Vector3:
	var g = ui.game
	return g.street.to_global(g.Model.STORE_WINDOW+Vector3((index%3-0.5)*BAY.x,(0.804-index/3)*BAY.y,-0.063))

func at_blends() -> bool:
	var g = ui.game
	return g.street_mode and g.porch<0 and g.focus==g.Model.BLEND_FOCUS and ui.s.cider.tasted!=0

func next_blend(index: int, step: int) -> int:
	for j in 9:
		index = posmod(index+step,9)
		if ui.s.cider.tasted & (1<<index): return index
	return -1

func at_pictures() -> bool:
	return picture_room()>=0

func picture_room() -> int:
	var g = ui.game
	if not g.street_mode or not g.street or not g.street.keepsakes: return -1
	for room in 3:
		if g.focus.is_equal_approx(g.Model.Keepsakes.focus(room)): return room
	return -1

func next_picture(index: int, step: int) -> int:
	for j in 9:
		index = posmod(index+step,9)
		if ui.s.hotel.homes[index]>=0: return index
	return -1

func at_replies() -> bool:
	var game = ui.game
	return not game.town.visible and game.focus==game.Replies.FOCUS and not ui.s.spares.replies.is_empty()

func at_seals() -> bool:
	return ui.game.focus==ui.game.SORTING_FOCUS and ui.s.postmarks.mask!=0

# The fourth transom carries the album seal once all nine cards are in.
func has_seal(i: int) -> bool:
	return ui.s.postmarks.mask==511 if i==9 else (ui.s.postmarks.mask & (1<<i))!=0

func next_seal(i: int, step: int) -> int:
	for n in 10:
		i = posmod(i+step,10)
		if has_seal(i): return i
	return 0

# Match the west face of Model.ticket_window and the paper in panes.gdshader.
func seal_center(i: int) -> Vector3:
	var column := 0 if i==9 else i%3-1
	return Vector3(-4.4675,1.31+0.347*0.72,3.65+0.30*(i/3)+column*0.30*0.244)

func available() -> bool:
	var game = ui.game
	if game.moving or game.special or not ui.controls.visible or ui.page!="": return false
	if at_marks():
		return game.distance<=3.4 and absf(angle_difference(game.yaw,game.cars[3].rotation.y))<0.6 and game.pitch<0.5
	if at_loans(): return game.distance<=2.6 and absf(angle_difference(game.yaw,0.))<0.51 and game.pitch<0.29
	if at_posters(): return game.distance<=3.5 and absf(angle_difference(game.yaw,-PI/2))<.65 and game.pitch<.45
	if at_toy(): return game.distance<=2.6 and absf(angle_difference(game.yaw,0.))<0.65 and game.pitch<0.24
	if at_table(): return game.distance<=4.0 and game.pitch>=0.25 and absf(angle_difference(game.yaw,PI))<0.8
	if flag_town()>=0: return game.distance<=4.8 and absf(angle_difference(game.yaw,0.))<.68 and game.pitch<.45
	if at_stand(): return game.distance<=5.5 and absf(angle_difference(game.yaw,0.))<0.62 and game.pitch<0.8
	if at_line(): return game.distance<=3.5 and absf(angle_difference(game.yaw,0.))<0.72 and game.pitch<0.49
	if at_playbill(): return game.distance<=4. and absf(angle_difference(game.yaw,0.))<.68 and game.pitch<.42
	if at_counter() or at_pass(): return game.distance<=2.5 and game.pitch>.4 and absf(angle_difference(game.yaw,-PI/2))<.88
	if at_tray(): return game.distance<=2.5 and game.pitch>.55
	if at_book() or at_copy() or at_bundle(): return game.distance<=2.5 and game.pitch>0.36
	if at_replies():
		return game.distance<=5 and absf(angle_difference(game.yaw,PI))<0.78 and game.pitch<0.49
	if at_pictures():
		return game.distance<=3.6 and absf(angle_difference(game.yaw,0.))<0.65 and game.pitch<0.48
	if at_blends() or at_bottles():
		return game.distance<=3.5 and absf(angle_difference(game.yaw,0.))<0.65 and game.pitch<0.42
	if at_cider():
		return game.distance>=2.6 and game.distance<=6.0 and absf(angle_difference(game.yaw,0.))<0.65 and game.pitch<0.42
	if at_crates():
		return game.distance<=3.5 and absf(angle_difference(game.yaw,0.))<0.8 and game.pitch<0.65
	var display: bool = at_seals() or (at_tiles() and game.scenery.tiles!=null) or (game.focus==game.PinCase.FOCUS and game.scenery.pins!=null)
	return display and game.distance<=2.5 and absf(angle_difference(game.yaw,-PI/2))<0.8 and game.pitch<0.5

func sync():
	visible = available()
	if visible:
		var town := flag_town()
		if town>=0:
			if selected/6!=town or selected<0 or not ui.s.fair.flags.dates[selected]:
				selected = ui.game.street.bunting.step(town*6-1,1)
		elif at_playbill():
			if selected not in ui.game.playbill.tickets: selected = ui.game.playbill.tickets[0]
		elif at_tray():
			var slots: Array = ui.game.scenery.parcel_tray.slots
			if selected not in slots: selected = slots[0]
		elif at_marks():
			var marks: Array = ui.game.freight_marks.marks
			if selected not in range(9) or marks[selected]<0: selected = marks.find_custom(func(pick): return pick>=0)
		elif at_posters():
			if selected not in ui.game.street.posters.towns: selected = ui.game.street.posters.towns[0]
		elif at_loans():
			if selected not in ui.s.yard.lending.returned: selected = ui.s.yard.lending.returned.back()
		elif at_counter(): selected = clampi(selected,0,counter_items()-1)
		elif at_table() or at_toy() or at_copy(): selected = clampi(selected,0,2)
		elif at_stand():
			var items := stand_items()
			if selected not in items: selected = items[0]
		elif at_line(): selected = clampi(selected,0,ui.game.scenery.porter_line.guests.size()-1)
		elif at_book():
			if not ui.game.scenery.evening_book.has_tab(selected): selected = 0
		elif at_replies():
			selected = clampi(selected,0,ui.s.spares.replies.size()-1)
		elif at_pictures():
			var room := picture_room()
			if selected not in range(9) or ui.s.hotel.homes[selected]<0 or selected/3!=room:
				selected = next_picture(room*3-1,1)
		elif at_cider() or at_blends():
			if selected not in range(6,15) or not (ui.s.cider.tasted & (1<<(selected-6))):
				if at_blends(): selected = 6+next_blend(-1,1)
				else: selected = clampi(selected,0,ui.s.cider.filled()-1)
		elif at_seals():
			if not has_seal(selected): selected = next_seal(-1,1)
		else: selected = clampi(selected,0,8)
		queue_redraw()
	else:
		pressed = -1

func select(index: int):
	selected = index
	queue_redraw()

func hook(index: int, y := 0.0) -> Vector2:
	var g = ui.game
	if flag_town()>=0: return g.camera.unproject_position(g.street.bunting.center(index)+Vector3.UP*y)
	if at_playbill():
		return g.camera.unproject_position(g.playbill.to_global(g.playbill.stub(index)+Vector3.UP*y))
	if at_pass():
		return g.camera.unproject_position(g.scenery.counter.to_global(g.Counter.paper_point(g.Counter.punch_center(g.scenery.counter.face_slot(index)))+Vector3.BACK*y))
	if at_counter():
		if index==4: return g.camera.unproject_position(g.PennyWhistle.FOCUS+Vector3.LEFT*y)
		if index==3: return g.camera.unproject_position(g.scenery.counter.to_global(g.Counter.PAPER+Vector3.BACK*y))
		var desk = g.scenery.counter
		return g.camera.unproject_position(desk.to_global(desk.CENTERS[index]+Vector3.BACK*y))
	if at_tray():
		var tray = g.scenery.parcel_tray
		return g.camera.unproject_position(tray.to_global(tray.top(index)+Vector3.BACK*y))
	if at_bundle():
		var bundle = g.scenery.note_bundle
		return g.camera.unproject_position(bundle.to_global(bundle.TOP+Vector3.BACK*y))
	if at_copy():
		var book = g.scenery.depot_copy
		return g.camera.unproject_position(book.to_global(book.center_of(index)+Vector3.BACK*y))
	if at_marks():
		var signs = g.freight_marks
		return g.camera.unproject_position(signs.to_global(signs.center_of(index)+Vector3.UP*y))
	if at_loans():
		var shelf = g.street.loans
		return g.camera.unproject_position(shelf.to_global(shelf.CENTERS[index]+Vector3.UP*y))
	if at_posters(): return g.camera.unproject_position(g.street.posters.center(index)+Vector3.UP*y)
	if at_toy():
		var toy = g.street.toy
		return g.camera.unproject_position(toy.to_global(toy.car(index)+Vector3(0,0.134+y,0.066)))
	if at_table():
		var table = g.scenery.supper_table
		return g.camera.unproject_position(table.to_global(table.place(index)+Vector3(0,.03,y)))
	if at_bottles(): return g.camera.unproject_position(bottle_center(index)+Vector3.UP*y)
	if at_stand():
		var stand = g.street.press
		var center: Vector3 = stand.card(index) if index<9 else stand.rack(index-9)
		return g.camera.unproject_position(stand.to_global(center+Vector3.UP*y))
	if at_line(): return g.camera.unproject_position(g.PorterLine.center(index)+Vector3.UP*y)
	if at_book():
		var book = g.scenery.evening_book
		if index>0:
			return g.camera.unproject_position(book.to_global(book.envelope(index)+Vector3.BACK*y))
		return g.camera.unproject_position(book.to_global(Vector3(0,book.height,y)))
	if at_replies():
		return g.camera.unproject_position(g.Replies.center(index)+Vector3.UP*y)
	if at_pictures():
		return g.camera.unproject_position(g.Model.Keepsakes.center_of(index)+Vector3.UP*y)
	if at_seals():
		return g.camera.unproject_position(seal_center(index)+Vector3.UP*y)
	if at_blends() or (at_cider() and index>=6):
		return g.camera.unproject_position(g.street.to_global(g.Model.blend_tile(index-6)+Vector3.UP*y))
	if at_cider():
		return g.camera.unproject_position(g.street.to_global(g.Model.cider_label(index)+Vector3.UP*y))
	if at_crates():
		return g.camera.unproject_position(g.Model.Labels.crate(index)+Vector3(0,y,0.225))
	if at_tiles():
		return g.camera.unproject_position(g.scenery.tiles.to_global(Vector3((index-4)*g.Tiles.WIDTH,y,0)))
	var point := Vector3(g.PinCase.offset(index),y,0.035)
	return g.camera.unproject_position(g.scenery.pins.to_global(point))

func slot(point: Vector2) -> int:
	var g = ui.game
	var camera: Camera3D = g.camera
	if flag_town()>=0: return g.street.bunting.pick(camera,point,flag_town())
	if at_playbill(): return g.playbill.pick(camera,point)
	if at_pass(): return g.scenery.counter.pick_punch(camera,point)
	if at_counter():
		if g.scenery.penny_whistle and g.scenery.penny_whistle.hit(camera,point): return 4
		return g.scenery.counter.pick(camera,point)
	if at_tray(): return g.scenery.parcel_tray.pick(camera,point)
	if at_bundle(): return g.scenery.note_bundle.pick(camera,point)
	if at_copy(): return g.scenery.depot_copy.pick(camera,point)
	if at_marks(): return g.freight_marks.pick(camera,point)
	if at_loans(): return g.street.loans.pick(camera,point)
	if at_posters(): return g.street.posters.pick(camera,point)
	if at_toy(): return g.street.toy.pick(camera,point)
	if at_table(): return g.scenery.supper_table.pick(camera,point)
	if at_bottles():
		var ray := camera.project_ray_normal(point)
		if ray.z>=0: return -1
		var eye := camera.project_ray_origin(point)-bottle_center(0)
		var hit := eye-ray*(eye.z/ray.z)
		var col := roundi(hit.x/BAY.x)
		var row := roundi(-hit.y/BAY.y)
		if col not in range(3) or row not in range(3): return -1
		if absf(hit.x-col*BAY.x)>0.073 or absf(hit.y+row*BAY.y)>0.106: return -1
		return row*3+col
	if at_stand():
		var index: int = g.street.press.pick(camera,point)
		return index if index in stand_items() else -1
	if at_line(): return g.scenery.porter_line.pick(camera,point)
	if at_book(): return g.scenery.evening_book.pick(camera,point)
	if at_replies(): return g.scenery.replies.pick(camera,point)
	if at_pictures():
		var ray := camera.project_ray_normal(point)
		if ray.z>=0: return -1
		var eye := camera.project_ray_origin(point)
		var hit: Vector3 = eye+ray*((g.Model.Keepsakes.center_of(0).z-eye.z)/ray.z)
		for i in 9:
			if ui.s.hotel.homes[i]<0: continue
			var delta: Vector3 = hit-g.Model.Keepsakes.center_of(i)
			if absf(delta.x)<=0.139 and absf(delta.y)<=0.076: return i
		return -1
	if at_seals():
		var eye := camera.project_ray_origin(point)
		var direction := camera.project_ray_normal(point)
		if direction.x<=0: return -1
		var touch := eye+direction*((seal_center(0).x-eye.x)/direction.x)
		for i in 10:
			if has_seal(i) and touch.distance_squared_to(seal_center(i))<= (0.075**2 if i==9 else 0.0365**2):
				return i
		return -1
	if (at_cider() or at_blends()) and ui.s.cider.tasted:
		var ray := camera.project_ray_normal(point)
		if ray.z>=0: return -1
		var offset: Vector3 = camera.project_ray_origin(point)-g.street.to_global(g.Model.blend_tile(0))
		var hit := offset-ray*(offset.z/ray.z)
		var tile := roundi(hit.x/g.Model.TILE_STEP)
		if absf(hit.y)<=0.095 and tile in range(9) and ui.s.cider.tasted & (1<<tile):
			return 6+tile
		if at_blends(): return -1
	if at_cider():
		var base: Vector3 = g.street.to_global(g.Model.cider_label(0))
		var ray := camera.project_ray_normal(point)
		if ray.z>=0: return -1
		var offset := camera.project_ray_origin(point)-base
		var hit := offset-ray*(offset.z/ray.z)
		var index := roundi(hit.x/g.Model.LABEL_STEP)
		return index if index in range(ui.s.cider.filled()) and absf(hit.y)<=0.095 else -1
	if at_crates():
		var eye := camera.project_ray_origin(point)
		var direction := camera.project_ray_normal(point)
		if direction.z>=0: return -1
		var offset: Vector3 = eye-g.street.brands.global_position
		var hit := offset-direction*(offset.z/direction.z)
		var column := 1+roundi(hit.x/g.Model.Labels.STEP)
		var row := 1-roundi(hit.y/g.Model.Labels.STEP)
		return 3*column+row if column in range(3) and row in range(3) else -1
	var display: Node3D = g.scenery.tiles if at_tiles() else g.scenery.pins
	var from := display.to_local(camera.project_ray_origin(point))
	var ray := display.global_basis.inverse()*camera.project_ray_normal(point)
	if ray.z>=0: return -1
	var plane := 0.0 if at_tiles() else 0.035
	var hit := from+ray*((plane-from.z)/ray.z)
	if at_tiles():
		var index := floori(hit.x/g.Tiles.WIDTH+4.5)
		return index if index in range(9) and absf(hit.y)<=g.Tiles.WIDTH/2 else -1
	if absf(hit.y)>0.132: return -1
	for i in 9:
		if absf(hit.x-g.PinCase.offset(i))<=0.0605:
			return i
	return -1

func show_picture(index: int):
	if index/3!=picture_room():
		ui.game.keepsake_view(index/3)
	select(index)

func visit(index: int):
	if flag_town()>=0:
		select(index)
		ui.open("pennant")
		return
	if at_playbill():
		select(index)
		ui.s.players.read(ui,ui.game.playbill.show_index*2+index)
		return
	if at_pass():
		select(index)
		ui.game.desk_sound(ui.game.LEAF)
		ui.open("route_pass")
		if ui.game.scenery.counter.reverse: ui.pass_book.flip(ui)
		ui.pass_book.cells[index].grab_focus()
		reading = true
		return
	if at_counter():
		if index==4:
			ui.game.issue_view()
			return
		if index==3:
			ui.game.pass_view(0,ui.game.scenery.counter.reverse)
			return
		select(index)
		if index==1: ui.game.scenery.counter.strike(ui.game)
		else: ui.choose(index/2)
		return
	if at_tray():
		select(index)
		ui.game.desk_sound(ui.game.LEAF)
		ui.open("parcels" if index==10 else "parcel_reply")
		reading = true
		return
	if at_bundle():
		ui.game.desk_sound(ui.game.LEAF)
		ui.open("note_index")
		return
	if at_book():
		if index==0: ui.open("tale_index")
		elif ui.game.scenery.evening_book.has_tab(index):
			ui.show_postscripts(ui.s.charter.tales.issues(index-1)[0])
		return
	if at_pictures():
		show_picture(index)
		reading = true
		ui.open("souvenir")
		return
	select(index)
	if at_loans():
		ui.open("loan_story")
		reading = true
		return
	if at_copy():
		ui.read_tag(ui.s.sketchbook.pages[index]*3+index)
		return
	if at_marks():
		ui.read_tag(index)
		return
	if at_posters():
		ui.s.yard.openings.read(ui,index)
		return
	if at_toy():
		var job: int = ui.s.yard.repairs.next_job(ui.s,index)
		if job>=0:
			var pair: Vector2i = ui.s.yard.repairs.ROUTES[job]
			ui.preview_route(pair.x*3+pair.y)
		else:
			ui.open("signal_report")
			reading = true
		return
	if at_table():
		var meal = ui.s.supper
		var f: int = meal.ROUTES[meal.menu][index]
		if meal.matches(ui.s,index,f):
			ui.preview_route(index*3+f)
		else:
			ui.platform_supper()
			reading = true
		return
	if at_bottles():
		reading = true
		ui.tasting_town = index/3
		ui.tasting_blend = index
		ui.open("blend" if ui.s.cider.tasted & (1<<index) else "pitcher")
		return
	if at_stand():
		open_issue(index)
		return
	if at_line():
		reading = true
		ui.seat_index = ui.game.scenery.porter_line.guests[index]
		ui.open("keepsake")
		return
	if at_replies():
		reading = true
		ui.read_pair(ui.game.scenery.replies.keys[index])
		return
	if at_seals():
		if index==9: ui.open("postmarks")
		else:
			reading = true
			ui.read_mark(index)
		return
	if at_blends() or (at_cider() and index>=6):
		reading = true
		ui.tasting_town = (index-6)/3
		ui.read_blend(index-6)
		return
	if at_cider():
		ui.open("cider_story")
		return
	if at_crates():
		if not ui.s.scales.available(ui.s,index): return
		ui.scale_return = ""
		if ui.s.celebrated and ui.s.scales.balanced(index): ui.spare_slip(index)
		else: ui.next_slip(index)
		return
	if at_tiles():
		ui.open("tile")
		return
	reading = true
	if ui.s.stamps[index/3]>index%3:
		ui.read_letter(index)
	else:
		ui.read_waybill(index/3)

func handle(event: InputEvent) -> bool:
	if not visible or not available(): return false
	if event is InputEventKey and event.pressed and not event.echo:
		if flag_town()>=0 and not event.alt_pressed and not event.is_command_or_control_pressed():
			if event.keycode==KEY_SPACE:
				ui.game.play_waltz()
				return true
			if ui.game.waltz and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER]:
				ui.game.waltz.stop(ui.game)
		if at_toy() and event.keycode==KEY_U and not event.alt_pressed and not event.is_command_or_control_pressed() and ui.s.yard.loads>selected and selected>=0:
			ui.s.yard.openings.read(ui,selected)
			return true
		if at_pass() and not event.alt_pressed:
			var counter = ui.game.scenery.counter
			if event.keycode==KEY_U and counter.punched==511:
				counter.end_song(ui.game)
				counter.turn_pass(not counter.reverse)
				ui.game.desk_sound(ui.game.LEAF)
				queue_redraw()
				return true
			if event.keycode==KEY_SPACE:
				counter.play_pass(ui.game,counter.reverse)
				return true
			if event.keycode in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
				var step := -3 if event.keycode==KEY_UP else (3 if event.keycode==KEY_DOWN else (-1 if event.keycode==KEY_LEFT else 1))
				select(counter.face_slot(posmod(counter.face_slot(selected)+step,9)))
				return true
		if at_tray() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var slots: Array = ui.game.scenery.parcel_tray.slots
			var other := (selected+5)%10
			if selected<10 and event.keycode in [KEY_UP,KEY_DOWN] and other in slots:
				select(other)
			else:
				var step := -1 if event.keycode in [KEY_LEFT,KEY_UP] else 1
				select(slots[posmod(slots.find(selected)+step,slots.size())])
			return true
		if at_marks() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			select(ui.game.freight_marks.step(selected,event.keycode))
			return true
		if at_stand() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			step_stand(event.keycode)
			return true
		if at_book() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var book = ui.game.scenery.evening_book
			if not book.letters: return false
			select(book.step(selected,-1 if event.keycode in [KEY_LEFT,KEY_UP] else 1))
			return true
		if at_replies() and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var count: int = ui.s.spares.replies.size()
			if event.keycode in [KEY_LEFT,KEY_RIGHT]:
				select(posmod(selected+(-1 if event.keycode==KEY_LEFT else 1),count))
			else:
				var rows := 1+(count-1-selected%6)/6
				select(selected%6+6*posmod(selected/6+(-1 if event.keycode==KEY_UP else 1),rows))
			return true
		if at_crates() and event.keycode==KEY_U:
			var pending: Array = ui.s.spares.unanswered(selected)
			if not pending.is_empty():
				reading = true
				ui.scale_return = ""
				ui.scale_index = selected
				ui.read_local(pending[0])
			return true
		if (at_crates() or at_bottles()) and event.keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
			var column := selected%3 if at_bottles() else selected/3
			var row := selected/3 if at_bottles() else selected%3
			match event.keycode:
				KEY_LEFT: column -= 1
				KEY_RIGHT: column += 1
				KEY_UP: row -= 1
				KEY_DOWN: row += 1
			column = posmod(column,3)
			row = posmod(row,3)
			select(3*row+column if at_bottles() else 3*column+row)
			return true
		if at_cider() and ui.s.cider.tasted and event.keycode in [KEY_UP,KEY_DOWN]:
			if event.keycode==KEY_DOWN: select(6+next_blend(-1,1))
			else: select(0)
			return true
		if event.keycode in [KEY_LEFT,KEY_RIGHT]:
			if flag_town()>=0:
				var next: int = ui.game.street.bunting.step(selected,-1 if event.keycode==KEY_LEFT else 1)
				if next/6!=flag_town(): ui.game.pennant_view(next/6)
				select(next)
				return true
			if at_playbill():
				if ui.game.playbill.tickets.size()==2: select(1-selected)
				return true
			if at_blends() or (at_cider() and selected>=6):
				select(6+next_blend(selected-6,-1 if event.keycode==KEY_LEFT else 1))
				return true
			if at_pictures():
				var item := next_picture(selected,-1 if event.keycode==KEY_LEFT else 1)
				show_picture(item)
				return true
			if at_seals():
				select(next_seal(selected,-1 if event.keycode==KEY_LEFT else 1))
				return true
			if at_posters():
				var items: Array = ui.game.street.posters.towns
				var step := -1 if event.keycode==KEY_LEFT else 1
				select(items[posmod(items.find(selected)+step,items.size())])
				return true
			if at_loans():
				var step := -1 if event.keycode==KEY_LEFT else 1
				for n in range(1,4):
					var item := posmod(selected+n*step,3)
					if item in ui.s.yard.lending.returned:
						select(item)
						break
				return true
			var count: int = ui.s.cider.filled() if at_cider() else 9
			if at_table() or at_toy() or at_copy(): count = 3
			if at_counter(): count = counter_items()
			if at_line(): count = ui.game.scenery.porter_line.guests.size()
			select(posmod(selected+(-1 if event.keycode==KEY_LEFT else 1),count))
			return true
		if event.keycode in [KEY_ENTER,KEY_KP_ENTER]:
			visit(selected)
			return true
	if ui.game.waltz and flag_town()>=0:
		if event is InputEventMouseMotion: return false
		if event is InputEventMouseButton and event.pressed: ui.game.waltz.stop(ui.game)
	if event is InputEventMouseMotion:
		if event.button_mask:
			if event.position.distance_to(origin)>5:
				pressed = -1
		else:
			pressed = -1
			var index := slot(event.position)
			if index>=0 and index!=selected:
				select(index)
	if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		var index := slot(event.position)
		if event.pressed:
			pressed = index
			origin = event.position
		elif index>=0 and index==pressed and event.position.distance_to(origin)<=5:
			pressed = -1
			visit(index)
			return true
		else:
			pressed = -1
	return false

func _draw():
	if selected<0 or not available(): return
	if flag_town()>=0:
		if ui.game.waltz:
			caption(ui.game.waltz.caption+"    /    Space to stop")
		else:
			draw_tip(ui.s.fair.flags.STORIES[selected][0],"Read pennant",.16,true)
		return
	if at_playbill():
		draw_tip(ui.s.TOWNS[selected],"Audience letter",-.057)
		return
	if at_pass():
		var song = ui.game.scenery.counter.song
		if song and song.active>=0:
			var nameplate: String = "Home" if song.active==song.CODA else ui.branch_jobs.TRAINS[ui.s.register.LINES[song.active]]
			caption(("Second crossings" if ui.game.scenery.counter.reverse else "Nine Little Windows")+"    /    "+nameplate+"    •    Space to stop")
			return
		var train: String = ui.s.register.LINES[selected]
		var r := hook(selected).distance_to(hook(selected,.012))
		draw_arc(hook(selected),r,0,TAU,32,Color(ui.INK),5.,true)
		draw_arc(hook(selected),r,0,TAU,32,Color(ui.HONEY),2.,true)
		var action := "Read diary" if ui.s.register.punches.has(train) else "Find this train"
		var counter = ui.game.scenery.counter
		if counter.reverse:
			action = "Read return" if counter.returned & (1<<selected) else ("Next trip" if ui.s.register.homeward()==train else "See route")
		draw_tip(ui.branch_jobs.TRAINS[train],action,.012)
		return
	if at_counter():
		if selected==4: draw_tip("The Penny Whistle","Inspect",.104)
		elif selected==3: draw_tip("Conductor’s pass","Inspect",.1)
		elif selected==1: draw_tip("Service bell","Ring" if ui.s.done&4 else "Fill the tender",.115)
		else:
			var kind := selected/2
			draw_tip(ui.s.TASKS[kind],"Change booking" if ui.s.manifest[kind]>=0 else "Choose a town",.082)
		return
	if at_tray():
		var tray = ui.game.scenery.parcel_tray
		if selected==10:
			draw_tip("Edith’s book" if tray.finished else ui.s.parcels.GOODS[tray.sender],"Read" if tray.finished else "Plan delivery",.04)
		else:
			draw_tip(ui.s.bluff_street.OWNERS[selected%5]+"    /    "+ui.s.TOWNS[1+selected/5],"Read reply",.018)
		return
	if at_bundle():
		draw_tip("Passenger notes","Read",.112)
		return
	if at_copy():
		draw_tip(ui.s.TOWNS[ui.s.sketchbook.pages[selected]],"Read freight tag",.034)
		return
	if at_marks():
		draw_mark()
		return
	if at_loans():
		draw_tip(ui.s.yard.lending.ITEMS[selected],"Read story",-.07-ui.game.street.loans.CENTERS[selected].y)
		return
	if at_posters():
		var action := "Opening days"
		if not ui.game.polka and not ui.game.porch_music.unavailable(ui.game): action += "    /    Space for polka"
		draw_tip(ui.s.TOWNS[selected],action,-.4)
		return
	if at_toy():
		var crew = ui.s.yard.repairs
		var job: int = crew.next_job(ui.s,selected)
		var action: String = "Preview "+crew.JOBS[job].to_lower() if job>=0 else "Crew report"
		if ui.s.yard.loads>selected: action += "    /    U for opening day"
		draw_tip(ui.s.TOWNS[selected],action,-0.14)
		return
	if at_table():
		var meal = ui.s.supper
		var f: int = meal.ROUTES[meal.menu][selected]
		var label: String = ui.s.TOWNS[selected]+"    /    "+meal.DISHES[f]
		var action := "Preview train" if meal.matches(ui.s,selected,f) else "See menu"
		if not meal.active(): action = "Read supper story"
		elif meal.served & (1<<selected): action = "Served    /    See menu"
		draw_tip(label,action,.18)
		return
	if at_bottles():
		draw_bottle()
		return
	if at_stand():
		var d = ui.s.district
		var stand = ui.game.street.press
		if selected<9:
			draw_tip(d.clippings.HEADLINES[selected],"Read reply" if d.clippings.delivered(selected) else "Send clipping",0.068,true)
		elif selected==12:
			draw_tip("Collector’s volume","Extra edition" if d.clippings.count()==9 else "Next clipping",0.18,true)
		elif stand.headline>=0 and selected-9==stand.headline/15:
			draw_tip("Home edition","Read the front page",0.18,true)
		else:
			draw_tip(ui.s.TOWNS[selected-9]+" Gazette","Open paper",0.18,true)
		return
	if at_line():
		var guest: int = ui.game.scenery.porter_line.guests[selected]
		draw_tip(ui.s.seats.REUNIONS[guest][0],ui.s.letters.WRITERS[guest]+"    /    Day %d"%absi(ui.s.keepsakes.dates[guest]),-0.063)
		return
	if at_book():
		var book = ui.game.scenery.evening_book
		if selected:
			draw_tip(ui.s.letters.WRITERS[selected-1],"Read postscript",0.014)
		else:
			var action := "Open the book" if book.binding>=0 else "%d of 27 printed"%book.editions
			if book.letters: action += "    /    Arrows for letters"
			draw_tip("Lantern tales",action,0.16)
		return
	if at_replies():
		var key: int = ui.game.scenery.replies.keys[selected]
		draw_tip(ui.s.spares.article(key/10,key%10)[0],ui.s.letters.WRITERS[key/10]+"    /    Day %d"%ui.s.spares.replies[key],0.085,true)
		return
	if at_pictures():
		var inn = ui.s.hotel
		draw_tip(inn.WORKS[selected][0],"Letter from "+ui.s.TOWNS[inn.homes[selected]],0.083,true)
		return
	if at_seals():
		if selected==9:
			draw_tip("Edith’s gold seal","Open album",-0.075)
		else:
			draw_tip(ui.s.postmarks.CARDS[selected][0],ui.s.TOWNS[selected/3]+" → "+ui.s.TOWNS[selected%3],-0.045)
		return
	if at_blends() or (at_cider() and selected>=6):
		var id := selected-6
		draw_tip(ui.s.cider.BLENDS[id][0],ui.s.TOWNS[id/3]+"   /   "+ui.blend_pair(id),0.105,true)
		return
	var mail = ui.s.letters
	var town := selected/3
	var nameplate: String = ui.s.TOWNS[town]+"   /   "+mail.WRITERS[selected]
	var action := "Answer letter"
	if at_cider():
		nameplate = ui.s.cider.ORDERS[selected][0]
		action = "Read shipping labels"
	elif at_crates():
		nameplate = ui.s.CARGO[town][selected%3]
		action = "Weigh shipment"
		if ui.s.spares.dates[selected]:
			var destination: int = ui.s.spares.route(selected,ui.s.spares.choices[selected])%3
			action = "Letter from "+ui.s.TOWNS[destination]
		elif not ui.s.scales.available(ui.s,selected):
			action = "Awaiting freight"
		elif ui.s.scales.balanced(selected):
			action = "Second uses" if ui.s.celebrated else "Read label"
	elif at_tiles():
		if ui.s.charter.tiles & (1<<selected):
			action = "Read the tile"
		elif ui.s.seats.choices[selected]<0:
			action = "Take a window seat"
		else:
			action = "Invite to light the lamp"
	elif mail.dates[selected]:
		action = "Read reply from day %d"%absi(mail.dates[selected])
	elif ui.s.stamps[town]<=selected%3:
		action = "View waybill No. %03d"%(town*3+ui.s.stamps[town]+1)
	elif mail.draft>=0:
		action = "Waiting reply" if mail.draft/2==selected else "Read letter"
	var gold := Color(ui.HONEY)
	if at_crates():
		draw_crate(nameplate,action,gold)
		return
	draw_tip(nameplate,action,-0.076 if at_tiles() else -0.10)

func draw_mark():
	var signs = ui.game.freight_marks
	var outline := PackedVector2Array()
	for corner in [Vector2(-1,1),Vector2.ONE,Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
		var edge: Vector2 = corner*signs.HALF
		var point: Vector3 = signs.center_of(selected)+Vector3(edge.x,edge.y,0)
		outline.append(ui.game.camera.unproject_position(signs.to_global(point)))
	draw_polyline(outline,Color(ui.INK),6.,true)
	draw_polyline(outline,Color(ui.HONEY),3.,true)
	# The plaques already have gold edges. Point into the timber gap
	# beside the selected one so the cursor stands out against the frame.
	var edge_mid := (outline[0]+outline[3])*0.5
	var pointer := PackedVector2Array([edge_mid,edge_mid+Vector2(-19,-12),edge_mid+Vector2(-19,12)])
	draw_colored_polygon(pointer,Color(ui.HONEY))
	pointer.append(edge_mid)
	draw_polyline(pointer,Color(ui.INK),3.,true)
	var lines := [ui.s.TOWNS[selected/3],ui.s.CARGO[selected/3][selected%3],"Read tag    /    Return"]
	var x := 22. if hook(selected).x>size.x*0.5 else size.x-244.
	side_card(lines,x,222)

func draw_bottle():
	var center := bottle_center(selected)
	var outline := PackedVector2Array()
	for corner in [Vector2(-1,1),Vector2.ONE,Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
		outline.append(ui.game.camera.unproject_position(center+Vector3(corner.x*0.073,corner.y*0.106,0)))
	draw_polyline(outline,Color(ui.INK),5.,true)
	draw_polyline(outline,Color(ui.HONEY),3.,true)
	var c = ui.s.cider
	var filled: bool = (c.tasted & (1<<selected))!=0
	var action := "Read story" if filled else ("Plan" if c.first[selected/3]==c.CLOSED else "See pitcher")
	var lines := ["Bottle %d    /    %s"%[selected+1,ui.s.TOWNS[selected/3]],
		c.BLENDS[selected][0] if filled else ui.blend_pair(selected),action+"    /    Return"]
	# Prefer the clear wall on the right, away from the clerk.
	side_card(lines,size.x-266. if hook(selected).x<size.x-326. else 24.,242)

func side_card(lines: Array, x: float, width: float):
	var font := get_theme_default_font()
	var pos := Vector2(x,size.y*0.43).round()
	draw_style_box(ui.box(ui.INK,7,0),Rect2(pos,Vector2(width,102)))
	for i in lines.size():
		draw_string(font,pos+Vector2(0,27+i*28),lines[i],HORIZONTAL_ALIGNMENT_CENTER,width,18,Color(ui.HONEY if i==2 else ui.CREAM))

func outline_issue():
	var g = ui.game
	var stand = g.street.press
	var center: Vector3 = stand.card(selected) if selected<9 else stand.rack(selected-9)
	var outline := PackedVector2Array()
	for corner in [Vector2(-1,1),Vector2.ONE,Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
		var edge := Vector3(corner.x*0.296,corner.y*0.069,0)
		if selected>=9:
			edge = Vector3(corner.x*0.155,corner.y*0.209,0).rotated(Vector3.RIGHT,stand.TILT)
		outline.append(g.camera.unproject_position(stand.to_global(center+edge)))
	draw_polyline(outline,Color(ui.INK),5.,true)
	draw_polyline(outline,Color(ui.HONEY),3.,true)

func draw_tip(nameplate: String, action: String, offset: float, above := false):
	var gold := Color(ui.HONEY)
	var tip := hook(selected,offset)
	var dy := -12 if above else 12
	var triangle := PackedVector2Array([tip,tip+Vector2(-9,dy),tip+Vector2(9,dy)])
	var rack := at_stand()
	var close: bool = rack and not ui.game.focus.is_equal_approx(ui.game.street.press.FOCUS)
	if rack: outline_issue()
	else:
		if at_table():
			draw_colored_polygon(PackedVector2Array([tip+Vector2(0,-5),tip+Vector2(-15,15),tip+Vector2(15,15)]),Color(ui.INK))
		draw_colored_polygon(triangle,gold)
	var line := (nameplate if at_book() or at_bundle() or close else "‹    "+nameplate+"    ›")+"      •      "+action
	line += "      /      Return"
	if flag_town()>=0 and ui.s.fair.opened and ui.s.fair.flags.count()>=6 and not ui.game.muted and ui.game.porch_music.level:
		line += "    •    Space for waltz"
	if at_pass():
		var counter = ui.game.scenery.counter
		if counter.punched==511: line += "    •    U to turn"
		if (not counter.reverse or counter.returned) and not ui.game.porch_music.unavailable(ui.game): line += "    •    Space for music"
	caption(line,rack and not close)

func caption(line: String, high := false):
	var font := get_theme_default_font()
	var width := font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
	var pos := Vector2((size.x-width)*0.5,size.y*0.33 if high else size.y-178).round()
	draw_style_box(ui.box(ui.INK,7,0),Rect2(pos-Vector2(18,27),Vector2(width+36,42)))
	draw_string(font,pos,line,HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(ui.CREAM))

func draw_crate(cargo: String, action: String, gold: Color):
	var g = ui.game
	var center: Vector3 = g.Model.Labels.crate(selected)+Vector3.BACK*0.237
	var outline := PackedVector2Array()
	for corner in [Vector2(-1,1),Vector2.ONE,Vector2(1,-1),Vector2(-1,-1),Vector2(-1,1)]:
		outline.append(g.camera.unproject_position(center+Vector3(corner.x,corner.y,0)*0.189))
	draw_polyline(outline,gold,3.,true)
	var font := get_theme_default_font()
	var lines := [cargo]
	if ui.s.scales.balanced(selected):
		lines.append("%d lb at each end"%ui.s.scales.weights(selected).x)
	lines.append(action)
	var pending: Array = ui.s.spares.unanswered(selected)
	if not pending.is_empty():
		lines.append("Unanswered    %d    /    U"%pending.size())
	elif not ui.s.spares.neighbors(selected).is_empty():
		lines.append("All stories answered")
	if ui.s.scales.available(ui.s,selected): lines.append("Arrows to select    /    Return")
	var width := 0.
	for line in lines:
		width = maxf(width,font.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x)
	var x := size.x-width-44 if hook(selected).x<size.x*0.59 else 44.
	var pos := Vector2(x,size.y*0.47).round()
	draw_style_box(ui.box(ui.INK,8,0),Rect2(pos-Vector2(16,29),Vector2(width+32,lines.size()*28+16)))
	for i in lines.size():
		draw_string(font,pos+Vector2(0,i*28),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,18,gold if i==0 else Color(ui.CREAM))

extends RefCounted

# Camera preferences are independent of railway time, lighting and bookings.
# Follow shots keep their local angles so they can be recalled on any curve.
const Ortega = preload("res://ortega_home.gd")
const Tram = preload("res://arroyo_tram.gd")
const WORKS_FOCUS := Vector3(32.7,-.29,-5.5)
const PLAYERS_FOCUS := Vector3(23.72,.62,.86)
const GIFTS_FOCUS := Vector3(4.99,3.21,-13.53)
const CLINIC_FOCUS := Vector3(4,3.37,-14.)
const SCHOOL_FOCUS := Vector3(23.72,1.76,-.34)
const WICK_FOCUS := Vector3(-2,1.776,6.078)
const BAGGAGE_FOCUS := Vector3(-2.927,0.748,5.86)
const MODES := ["Railway","Engine","Pilot","Driving wheels","Cab","Platform","Main Street","Porch","Depot garden","Fireman","Goods entrance","Headlamp","Tender","Tender trucks","Domes","Whistle","Stack","Pilot beam","Crosshead","Crank pin","Bell","Air pump","Washout plugs","Valve chest","Passenger coach","Front windows","Rear windows"]
const ROD_MODES := [3,18,19,21,22,23]
var slots := [[],[],[]]

func snapshot(game) -> Array:
	var mode := 0
	if game.coach_shot>=0:
		mode = 24+game.coach_shot
	elif game.rod_view:
		mode = ROD_MODES[game.rod_view]
	elif game.tender_mode:
		mode = 13 if game.underframe_view else 12
	elif game.bell_mode:
		mode = 20
	elif game.dome_mode:
		mode = 16 if game.stack_mode else (15 if game.valve_mode else 14)
	elif game.lamp_mode:
		mode = 17 if game.link_mode else 11
	elif game.follow:
		mode = (9 if game.fireman_view else 4) if game.cab_view else (3 if game.running_gear else (2 if game.pilot_mode else 1))
	elif not game.town.visible:
		mode = 10
	elif game.platform_mode:
		mode = 5
	elif game.street_mode:
		mode = 7 if game.porch>=0 else (6 if game.scenery.cut_open else 8)
	return [mode,game.focus,wrapf(game.yaw,-PI,PI),game.pitch,game.distance,game.porch]

func valid(row: Variant) -> bool:
	if not row is Array or row.size()!=6: return false
	if not row[0] is int or row[0] not in range(MODES.size()): return false
	if not row[1] is Vector3 or not row[1].is_finite(): return false
	if not row[1].is_equal_approx(row[1].clamp(Vector3(-37,-1,-20),Vector3(52,7,12))): return false
	for i in [2,3,4]:
		if not (row[i] is float or row[i] is int) or not is_finite(row[i]): return false
	var minimum := .42 if row[0]==0 and row[1].is_equal_approx(preload("res://counter.gd").PASS_FOCUS) else .95
	if row[0]==0 and row[1].is_equal_approx(preload("res://penny_whistle.gd").FOCUS): minimum = .30
	if row[0]==0 and reading_target(row[1]).y==3: minimum = .61
	if row[0]==20: minimum = .60
	if row[0]==0 and (row[1].is_equal_approx(preload("res://sunday_table.gd").BOOK) or row[1].is_equal_approx(preload("res://sunday_table.gd").PLATE)): minimum = .55
	if absf(row[2])>3.142 or row[3]<0 or row[3]>1.3 or row[4]<minimum or row[4]>174: return false
	return row[5] is int and (row[5] in range(3) if row[0]==7 else row[5]==-1)

func restore(data: Variant):
	slots = [[],[],[]]
	if not data is Array or data.size()!=3: return
	for i in 3:
		if valid(data[i]):
			slots[i] = data[i].duplicate()

const Porch = preload("res://paper_porch.gd")
const Stand = preload("res://homework.gd")
const SUBJECTS := [Porch.ROOM,Porch.PAGE,Porch.NAP,Porch.BINDINGS,
	Stand.ON_PORCH+Stand.CENTER,Stand.ON_GROUND+Stand.CENTER]
const TITLES := ["Reading room","Posted edition","Pepper","Traveling Shelf"]
const DESKS := ["Red Bluff desk","Cottonwood desk","Silver Bend desk"]

# Preferences can outlive a railway. Match only the exact targets
# so a manually panned landscape remains a fixed geographic view.
func reading_target(at: Vector3) -> Vector2i:
	for site in Porch.SITES.size():
		var delta: Vector3 = at-Porch.SITES[site]
		if delta.length_squared()>4.: continue
		var rotation := Basis(Vector3.UP,Porch.ANGLES[site])
		for index in SUBJECTS.size():
			if at.is_equal_approx(Porch.SITES[site]+rotation*SUBJECTS[index]):
				return Vector2i(site,index)
	return Vector2i(-1,-1)

func caption(row: Array) -> String:
	var name_text: String = MODES[row[0]]
	if row[0]==6:
		for town in 3:
			if row[1].is_equal_approx(preload("res://fair_line.gd").target(town)):
				name_text = ["Gazette","Cider","Bandstand"][town]+" pennants"
	if row[0]==8 and row[1]==BAGGAGE_FOCUS: name_text = "Baggage cart"
	if row[0]==0:
		var at: Vector3 = row[1]
		var target := reading_target(at)
		if row[4]>=30: name_text = "Whole railway"
		elif target.y>=4: name_text = DESKS[target.x]
		elif target.x>=0: name_text = TITLES[target.y]
		elif at.is_equal_approx(preload("res://silver_lift.gd").GEAR): name_text = "Lift gear"
		elif at==preload("res://ride_map.gd").LIFT: name_text = "Silver Bend lift"
		elif at==Tram.FOCUS or at.is_equal_approx(Vector3(clampf(at.x,Tram.THERE.x,Tram.HERE.x),Tram.HERE.y,Tram.HERE.z)+Tram.LOOK):
			name_text = "Arroyo tram"
		elif at.is_equal_approx(Ortega.CENTER): name_text = "Ortega home"
		elif at.is_equal_approx(Ortega.SITE+Ortega.STEP): name_text = "Elena’s step"
		elif at.is_equal_approx(Ortega.SITE+Ortega.STOVE): name_text = "Elena’s kitchen"
		elif at.x< -16: name_text = "Red Bluff"
		elif at.x< -8: name_text = "Creek"
		elif at.is_equal_approx(preload("res://sunday_table.gd").PLATE): name_text = "Sunday plate"
		elif at.is_equal_approx(preload("res://sunday_table.gd").BOOK): name_text = "Sandwich book"
		elif at.is_equal_approx(preload("res://sunday_table.gd").SMALL): name_text = "Little chair"
		elif at in preload("res://sunday_table.gd").VIEWS: name_text = "Sunday lunch"
		elif at.is_equal_approx(preload("res://cider_flats.gd").WAGON_DOORS): name_text = "Wagon doors"
		elif at.is_equal_approx(preload("res://cider_flats.gd").LOADING_DOCK): name_text = "Loading dock"
		elif at.x>36: name_text = "Cider Flats"
		elif at==WORKS_FOCUS: name_text = "Cider Flats crossing"
		elif at==PLAYERS_FOCUS: name_text = "School musicians"
		elif at.is_equal_approx(preload("res://school_board.gd").FOCUS): name_text = "School maps"
		elif at==SCHOOL_FOCUS: name_text = "Cottonwood schoolhouse"
		elif at.x>16: name_text = "Cottonwood"
		elif at.x>9: name_text = "East tunnel"
		elif at==preload("res://counter.gd").FOCUS: name_text = "Ticket counter"
		elif at.is_equal_approx(preload("res://counter.gd").PASS_FOCUS): name_text = "Conductor’s pass"
		elif at.is_equal_approx(preload("res://depot_timetable.gd").FOCUS): name_text = "Depot timetable"
		elif at.is_equal_approx(preload("res://penny_whistle.gd").FOCUS): name_text = "The Penny Whistle"
		elif at==WICK_FOCUS: name_text = "Platform lantern"
		elif at.z>4: name_text = "Depot"
		elif at.distance_squared_to(preload("res://fountain.gd").CENTER)<1.: name_text = "Silver Bend fountain"
		elif at==preload("res://hill_post.gd").STAMP: name_text = "Lucía’s counter"
		elif at==preload("res://hill_post.gd").FOCUS: name_text = "Hill post office"
		elif at==GIFTS_FOCUS: name_text = "Clinic gifts"
		elif at.is_equal_approx(preload("res://clinic_birds.gd").CENTER+Vector3.DOWN*.15): name_text = "Four Little Birds"
		elif at.is_equal_approx(preload("res://silver_bend.gd").PIA): name_text = "Pia’s Railway"
		elif at==CLINIC_FOCUS: name_text = "Silver Bend clinic"
		elif at.z< -11: name_text = "Silver Bend"
		elif at.z< -3: name_text = "North Row"
	return "%s    ·    %.1f×"%[name_text,48.5/row[4]]

func wait_for_depot(i: int, game) -> bool:
	return game.moving and not slots[i].is_empty() and slots[i][0] in [5,6,7,8]

func recall(i: int, game):
	var row: Array = slots[i]
	if row.is_empty() or wait_for_depot(i,game): return
	if row[0]==0 and row[4]<30:
		var target := reading_target(row[1])
		if target.y>=4:
			# The desk stays in the original town. Its floor height and
			# position depend on whether that town still hosts the porch.
			var stand = game.homework[target.x]
			if not stand: return
			row = row.duplicate()
			row[1] = stand.aim()
		elif target.x>=0:
			var display = game.paper_porch
			if target.y==3 and (not display or not display.volumes): return
			if not display or (target.y==1 and display.loads!=7) or (target.y==2 and not display.asleep): return
			if display.host!=target.x:
				row = row.duplicate()
				row[1] = display.transform*SUBJECTS[target.y]
				row[2] = wrapf(row[2]+display.rotation.y-Porch.ANGLES[target.x],-PI,PI)
	apply_view(row,game)

func apply_view(row: Array, game):
	game.reset_view()
	if row[0]==0 and row[1].x< -17 and not game.bluff: return
	if row[0]==0 and row[1].x>36 and not game.flats: return
	if row[0]==0 and row[1].x>17 and not game.cottonwood: return
	if row[0]==0 and row[1].z< -11 and not game.bend_stop: return
	match row[0]:
		1: game.engine_view()
		24,25,26: game.coach_view(row[0]-24)
		2: game.number_seven()
		3:
			game.engine_view()
			game.running_gear = true
		4,9: game.beside_cab(row[0]==9)
		5: game.platform_view()
		10: game.goods_view()
		18,19,21,22,23: game.rods_view(ROD_MODES.find(row[0]))
		11,17: game.headlamp_view(row[0]==17)
		14,15,16,20: game.dome_view(row[0]==15,row[0]==16,row[0]==20)
		12,13: game.tender_view(row[0]==13)
		6,7,8:
			game.street_view()
			if row[0]==8:
				game.scenery.cutaway(false)
			elif row[0]==7 and game.street and row[5]<game.service.level:
				game.porch = row[5]
				game.street.show_fair(false)
	game.focus = row[1]
	game.yaw = row[2]
	game.pitch = row[3]
	game.distance = row[4]
	game.update_view()
	# Switching between two desks or two porch subjects does not cross
	# the usual camera-mode boundary. Refresh the new subject's help too.
	game.desk.update()

extends "res://branch.gd"

# A flag stop on the back curve. The train uses the existing rails,
# axle sounds and signals for the entire trip.
const STOP := Vector3(0,0,-7.8)
const Plaza = preload("res://silver_plaza.gd")
var stage := -1
const Bench = preload("res://seed_bench.gd")
var bench: Bench
var waiting := -1
var guests := 0
var town: Plaza
var lift := preload("res://silver_lift.gd").new()

func build(game):
	track.free()
	rail.free()
	track = game.scenery.track
	rail = game.rail_sound
	route = game.path
	duration = 14.+DWELL
	var ground := Plaza.new()
	add_child(ground)
	ground.shelf()
	game.scenery.mesas.open_passes(game.east!=null,true)
	add_child(lift)
	lift.build()

func settle(s, dusk: float):
	if not bench and s.seeds.dates.size(): bench = Bench.new()
	if bench: bench.settle(self,s.seeds.dates.size(),true)
	if stage==s.stamps[2] and waiting==s.charter.held[2] and guests==s.exchange.lineup(): return
	guests = s.exchange.lineup()
	stage = s.stamps[2]
	waiting = s.charter.held[2]
	if town: town.free()
	town = Plaza.new()
	add_child(town)
	town.populate(stage,waiting,guests)
	town.display_score(s.concert)
	light_windows(dusk)

func light_windows(dusk: float):
	if town.lantern:
		town.glass.set_shader_parameter("dusk",dusk)
		town.lantern.light_energy = 1.26*dusk
		town.lantern.visible = dusk>.01
	if town.batches.has(5): town.batches[5].mesh.material.set_shader_parameter("dusk",dusk)

static func eligible(s) -> bool:
	return s.stamps[2]>0 and s.done==7 and s.album.selected<0 and 2 in s.manifest

func start(game):
	active = true
	car = 3 if game.service.manifest[1]==2 else 2
	stop = route.get_closest_offset(STOP)+game.CAR_OFFSETS[car]-game.PARKED
	arrival = 14.*stop/route.get_baked_length()

func local_offset(progress: float, _parked: float) -> float:
	return progress

func conduct(game):
	if game.conductor or game.moving or game.porch_music.unavailable(game): return
	game.conductor = preload("res://bandstand.gd").new()
	game.conductor.start(game)

func timetable(ui):
	var s = ui.s
	ui.heading("Silver Bend    /    %d of 3"%stage)
	ui.copy(s.charter.story(s,2) if waiting else s.LETTERS[2][stage-1])
	if stage<3:
		ui.button(ui.sheet,"Plan the "+("fountain" if stage==1 else "clinic"),ui.preview_route.bind(s.charter.route(s,2)))
	if s.album.selected>=0: ui.copy("Take the local for your photograph.")
	elif not eligible(s): ui.copy("Book passengers or freight for Silver Bend, fill the other car and top up the tender.")
	else: ui.copy("The "+("boxcar" if s.manifest[1]==2 else "coach")+" stops below the bandstand. The local pays the same fare.")
	ui.button(ui.sheet,"Stop at Silver Bend    •    17 seconds"+("    +$%d"%s.quote() if s.done==7 else ""),ui.game.run_bend,ui.RED).disabled = not eligible(s)
	if stage>0 and ui.game.bluff: ui.button(ui.sheet,"Canyon Mail    /    via Red Bluff",ui.open.bind("canyon"))
	if ui.s.celebrated and ui.game.east: ui.button(ui.sheet,"Orchard Flyer    /    to Cottonwood",ui.open.bind("flyer"))
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"Visit the square",ui.view.bind(ui.game.bend_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if stage>0:
		var button = ui.button(row,"Lead the band",conduct.bind(ui.game))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = ui.game.porch_music.unavailable(ui.game)
		if button.disabled: button.tooltip_text = "Enable sound and station music. Wait for any concert to finish."
	if s.concert.size()==8:
		ui.button(row,"Guest musicians",ui.open.bind("guest_music")).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back",ui.close,ui.INK)

extends "res://tests/desk.gd"

const Service = preload("res://service.gd")
const Boat = preload("res://timetable_boat.gd")

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	var slot := "user://ramon-%d.cfg"%OS.get_process_id()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	assert(s.book_pair(2,2) and s.serve(2) and s.dispatch())
	s.concert = [0,2,1,0,2,1,0,2]
	assert(s.book_pair(0,2) and s.serve(2) and s.dispatch(false,false,false,false,false,true))
	assert(s.exchange.join_train(s,0))
	game.refresh()
	assert(ui.neighbors_button.visible and "Fountain" in ui.neighbors_button.text)
	await capture("ramon-invite")
	game.bend_stop.conduct(game)
	var band = game.conductor
	assert(band and not band.square_trip.visible)
	band.finish()
	assert(band.square_trip.visible)
	await capture("ramon-encore")
	case_key(KEY_6)
	assert(game.moving and ui.ride_map.touring and game.bend_stop.meet_diaz)
	game._process(18.)
	assert(not game.moving and game.site_work and s.stamps[2]==2)
	var visit = game.site_work
	visit.set_process(false)
	var brothers = game.bend_stop.town.brothers
	assert(brothers.size()==2 and not game.scenery.visible)
	var look: Vector2 = brothers[1].last_look
	await capture("ramon-pool")
	puff(visit,.25)
	assert(visit.stage==0 and s.boat_ports==0 and visit.miss)
	case_key(KEY_H)
	assert(visit.on_target())
	await capture("ramon-trail")
	case_key(KEY_ENTER)
	visit._process(2.8)
	assert(visit.stage==1 and s.boat_ports==1)
	assert(brothers[1].last_look!=look)
	case_key(KEY_ESCAPE)
	assert(game.camera.projection==Camera3D.PROJECTION_PERSPECTIVE)
	assert(not game.site_work and game.bend_stop.boat.visible and game.scenery.visible)
	assert(game.bend_stop.boat.position.is_equal_approx(Boat.spot(5.)))
	assert(s.save_game(slot,1)==OK)
	var restored := Service.new()
	assert(restored.restore(slot)==1 and restored.boat_ports==1)
	assert(restored.book_pair(1,0) and not game.FountainVisit.offer(restored))
	assert(game.FountainVisit.offer(s)=="Sail the boat")
	case_key(KEY_6)
	visit = game.site_work
	visit.set_process(false)
	assert(visit.stage==1 and not game.bend_stop.boat.visible)
	assert(game.camera.projection==Camera3D.PROJECTION_ORTHOGONAL)
	await capture("ramon-school")
	puff(visit,1.2)
	assert(visit.stage==2)
	for i in 8: case_key(KEY_RIGHT)
	assert(visit.on_target())
	await capture("ramon-target")
	case_key(KEY_ENTER)
	visit._process(.54)
	await capture("ramon-sail")
	visit._process(2.)
	assert(s.boat_ports==3 and visit.next.visible)
	assert(game.camera.projection==Camera3D.PROJECTION_PERSPECTIVE)
	assert(visit.applause==0.)
	visit._process(.74)
	assert(brothers[0].last_cheer>.85 and brothers[1].last_cheer==1.)
	if DisplayServer.get_name()!="headless":
		for brother in brothers:
			var town = game.bend_stop.town
			var arm: Array = brother.arms[1]
			var local: Transform3D = brother.frame.affine_inverse()
			var wrist: Vector3 = local*town.batches[2].get_instance_transform(arm[3]).origin
			var elbow: Vector3 = local*town.batches[2].get_instance_transform(arm[2]).origin
			assert(wrist.y>.8 and absf(elbow.distance_to(wrist)-.194)<.0001)
			assert(absf(elbow.distance_to(Vector3(.132,.649,0))-.194)<.0001)
	await capture("ramon-doctor")
	visit._process(1.4)
	assert(visit.applause<0. and not visit.is_processing())
	for brother in brothers: assert(brother.last_cheer==0.)
	case_key(KEY_ENTER)
	assert(game.moving and game.scenery.visible and not game.site_work and s.stamps[2]==3)
	game._process(18.)
	assert(ui.page=="birds" and s.birds.unlocked(s))
	case_key(KEY_ESCAPE)
	assert(ui.page=="bend")
	await capture("ramon-bend")
	press("Sail Ramón")
	visit = game.site_work
	assert(visit.stage==0)
	for i in 3:
		visit.aim()
		visit.launch()
		visit._process(4.)
	visit._process(.74)
	var replay = game.bend_stop.town.brothers
	assert(replay[0].last_cheer>.85 and visit.is_processing())
	case_key(KEY_ESCAPE)
	assert(not visit.is_processing() and game.scenery.visible)
	for brother in replay: assert(brother.last_cheer==0.)
	assert(game.bend_stop.boat.visible and s.boat_ports==3)
	assert(game.bend_stop.boat.position.is_equal_approx(Boat.spot(15.)))
	await capture("ramon-keepsake")
	assert(s.save_game(slot,1)==OK and restored.restore(slot)==1 and restored.boat_ports==3)
	DirAccess.remove_absolute(slot)
	game.free()
	# Release the remaining ride and fountain voices on the mixer thread.
	await create_timer(.35).timeout
	print("Fountain trip tests passed")
	quit()

func puff(visit,seconds: float):
	case_key(KEY_SPACE)
	visit._process(seconds)
	var up := InputEventKey.new()
	up.keycode = KEY_SPACE
	game._unhandled_input(up)
	assert(visit.duration>0.)
	visit._process(4.)

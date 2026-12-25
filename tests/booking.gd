extends "res://tests/desk.gd"

func run():
	if "--integration" not in OS.get_cmdline_user_args():
		quit(1)
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	case_key(KEY_G,true)
	assert(ui.page=="" and ui.notes.stories.rows(ui).is_empty())
	assert(not ui.first_button.visible)
	ui.choose(0)
	var form = ui.sheet.get_child(-1)
	assert(root.gui_get_focus_owner()==form.picks[0] and form.pair==[0,0])
	await capture("ticket-road")
	form.picks[2].mouse_entered.emit()
	assert(form.pair==[2,2] and form.inset.routes==[0,0,2])
	assert("New line" in form.outcome.text and s.manifest==[-1,-1])
	assert(form.doubles[2].get_node(form.doubles[2].focus_neighbor_left)==form.picks[2])
	await capture("ticket-band")
	case_key(KEY_ESCAPE)
	form.doubles[2].pressed.emit()
	assert(s.done==0 and s.manifest==[-1,-1])
	# The first split leaves a coach and a load waiting across the valley.
	ui.choose(0)
	press("Cottonwood")
	ui.choose(1)
	form = ui.sheet.get_child(-1)
	form.picks[2].grab_focus()
	assert(form.pair==[1,2] and form.inset.routes==[0,0,0])
	assert("Train +$27" in form.income.text and "$11 left" in form.project.text and "needs freight next" in form.outcome.text)
	await capture("ticket-split")
	form.picks[2].pressed.emit()
	assert(s.manifest==[1,2] and s.done==3)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.charter.held==[0,1,2])
	assert(game.bend_stop and not ui.FirstRides.untried(s,2) and not ui.first_button.visible)
	ui.choose(1)
	press("Cottonwood")
	ui.choose(0)
	form = ui.sheet.get_child(-1)
	form.picks[2].grab_focus()
	assert(form.pair==[2,1] and form.outcome.text.count("+1 stamp")==2)
	await capture("ticket-connect")
	form.picks[2].pressed.emit()
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.stamps==[0,1,1] and game.bend_stop)
	assert(ui.first_button.visible)
	await capture("first-ride-invite")
	case_key(KEY_A,true)
	assert(ui.page=="first_rides")
	var first = ui.sheet.get_child(-2)
	assert(first.offers=={"bend":8})
	await capture("first-ride-offer")
	case_key(KEY_ESCAPE)
	first.buttons.bend.pressed.emit()
	assert(s.done==0 and s.manifest==[-1,-1])
	ui.choose(1)
	form = ui.sheet.get_child(-1)
	form.picks[1].grab_focus()
	assert(form.inset.routes==[0,2,1])
	await capture("ticket-school")
	form.doubles[1].pressed.emit()
	assert(s.manifest==[1,1] and s.done==3 and s.quote()>0)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.stamps==[0,2,1] and game.east)
	ui.choose(0)
	form = ui.sheet.get_child(-1)
	assert(form.inset.routes==[0,1,1])
	await capture("ticket-east")
	ui.close()
	game.act(4)
	assert(s.level==1 and not game.bluff)
	case_key(KEY_5)
	press("Railway growth")
	await capture("survey-plan")
	case_key(KEY_ESCAPE)
	ui.close()
	ui.choose(0)
	form = ui.sheet.get_child(-1)
	assert("Build General store" in form.project.text and form.inset.routes[0]==0)
	# Focus changes must not retarget a row's matching-pair shortcut.
	form.doubles[2].grab_focus()
	form.doubles[0].pressed.emit()
	assert(s.manifest==[0,0] and s.done==3)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(not game.bluff and s.ready_to_build())
	var survey: Curve3D = game.Bluff.west_curve(game.path)
	game.act(4)
	assert(survey.point_count==game.bluff.section.point_count)
	for index in survey.point_count:
		assert(survey.get_point_position(index)==game.bluff.section.get_point_position(index))
	assert(game.Bluff.suggest(s,0)==-1)
	await check_ortega()
	case_key(KEY_5)
	press("Railway growth")
	await capture("survey-open")
	case_key(KEY_ESCAPE)
	ui.close()
	# The route preview respects a passenger booking even when it earns less.
	var prior_pair: Array = s.manifest.duplicate()
	var prior_done: int = s.done
	ui.reserve(0,2)
	var before: int = s.funds
	case_key(KEY_5)
	press("Railway growth")
	press("Silver Bend / Red Bluff")
	assert(ui.page=="planner" and ui.planner.selected==6)
	case_key(KEY_ESCAPE)
	assert(ui.page=="rail_growth" and s.manifest==[2,-1] and s.funds==before)
	case_key(KEY_ESCAPE)
	ui.close()
	s.manifest = prior_pair
	s.done = prior_done
	game.refresh()
	ui.choose(0)
	form = ui.sheet.get_child(-1)
	assert(form.inset.routes==[1,1,1] and game.bluff)
	assert("1 more project" in form.project.text)
	await capture("ticket-store")
	ui.close()
	await check_first_rides()
	await check_birds()
	game.silence_train()
	await create_timer(.25).timeout
	game.free()
	await check_line_plan()
	game.silence_train()
	await create_timer(.25).timeout
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	await check_bunting()
	check_phrases()
	game.silence_train()
	await create_timer(.25).timeout
	game.free()
	await check_casks()
	await check_sandwiches()
	await check_lines()
	game.silence_train()
	await create_timer(.25).timeout
	game.free()
	await check_sundays()
	game.silence_train()
	await create_timer(.25).timeout
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	await check_pass_trips()
	game.silence_train()
	await create_timer(.25).timeout
	if render:
		for frame in 28: await RenderingServer.frame_post_draw
	game.free()
	await process_frame
	print("Booking tests passed")
	quit()

# The dummy rendering server does not retain MultiMesh transforms.
func check_ortega():
	var slot := "user://ortega-test-%d.cfg"%OS.get_process_id()
	case_key(KEY_6)
	press("Ortega home")
	assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Ortega home"))
	assert(game.bluff.home.stage==ui.s.charter.EMPTY)
	ui.controls.hide()
	for pair in [[0,1],[1,0],[0,0]]:
		var town = preload("res://service.gd").new()
		for i in 3:
			assert(town.book_pair(i,i) and town.serve(2) and town.dispatch()>0)
			if i!=1: assert(town.improve())
		assert(town.book_pair(pair[0],pair[1]) and town.serve(2) and town.dispatch(game.Bluff.eligible(town))>0)
		assert(town.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.restore(slot)==1)
		game.bluff.settle_home(resumed,game.evening)
		var house = game.bluff.home
		var expected: int = town.charter.COMPLETE
		if pair[0]!=0: expected = town.charter.GOODS
		if pair[1]!=0: expected = town.charter.PEOPLE
		assert(house.stage==expected and house.visible)
		game.bluff.cutaway(true)
		assert(not house.visible)
		game.bluff.cutaway(false)
		game.bluff.settle_home(resumed,game.evening)
		assert(game.bluff.home==house and house.visible)
		await capture(["","ortega-family","ortega-tin","ortega-home"][expected])
		if expected==3:
			await check_tinwork(town,slot)
		else:
			assert(resumed.book_pair(pair[1],pair[0]) and resumed.serve(2) and resumed.dispatch(game.Bluff.eligible(resumed))>0)
			assert(game.Bluff.Ortega.progress(resumed)==resumed.charter.COMPLETE)
	DirAccess.remove_absolute(slot)
	game.bluff.settle_home(ui.s,game.evening)
	ui.controls.show()
	game.reset_view()
	game.update_view()

func check_tinwork(town,slot: String):
	var original = game.service
	for version in 4:
		var pick := version%2
		var tin := pick if version<2 else 1-pick
		assert(town.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.restore(slot)==1)
		game.bluff.settle_home(resumed,game.evening)
		game.service = resumed
		ui.s = resumed
		ui.controls.show()
		case_key(KEY_6)
		press("Sit with Elena")
		press(resumed.seats.STORIES[1][1][pick])
		assert(game.bluff.home.tile==pick)
		if version==1:
			await capture("ortega-reply")
			case_key(KEY_ESCAPE)
			assert(ui.page=="west")
			await capture("ortega-visit")
		press("See Elena’s tile")
		assert(ui.page=="")
		assert(game.focus==game.Bluff.Ortega.SITE+(game.Bluff.Ortega.STEP if pick==0 else game.Bluff.Ortega.STOVE))
		ui.controls.hide()
		var snapshot: Array = game.view_book.snapshot(game)
		assert(game.view_book.valid(snapshot) and game.view_book.caption(snapshot).begins_with("Elena’s"))
		if version<2: await capture("ortega-step" if pick==0 else "ortega-stove")
		ui.controls.show()
		case_key(KEY_6)
		press("Tin scraps")
		press(resumed.tags.TAGS[1][tin+1])
		assert(game.bluff.home.tinwork==tin and ui.HomeNote.ready(resumed,1))
		press("Visit the Ortegas")
		assert(game.focus==game.Bluff.Ortega.CENTER)
		assert(resumed.save_game(slot,1)==OK)
		var loaded = preload("res://service.gd").new()
		assert(loaded.restore(slot)==1)
		game.bluff.settle_home(original,game.evening)
		game.bluff.settle_home(loaded,game.evening)
		assert(game.bluff.home.tile==pick and game.bluff.home.tinwork==tin)
	game.service = original
	ui.s = original

func check_cables(lift):
	var original: float = lift.height
	var beams: MultiMesh = lift.batches[0]
	for step in 41:
		var deck := lerpf(lift.LOW,lift.HIGH,step/40.)
		lift.raise_to(deck)
		for slot in lift.cables:
			var inner := beams.get_instance_transform(slot)
			var outer := beams.get_instance_transform(slot+1)
			var weight := beams.get_instance_transform(slot+2)
			assert(is_equal_approx(inner.origin.y-inner.basis.y.y*.5,deck+.57))
			assert(is_equal_approx(outer.origin.y-outer.basis.y.y*.5,weight.origin.y+lift.DROP*.5))
			assert(is_equal_approx(absf(outer.origin.x-inner.origin.x),2.*lift.RADIUS))
			assert(is_equal_approx(inner.basis.y.y+outer.basis.y.y,2.*lift.AXLE-lift.LOW-lift.HIGH-1.14))
			assert(weight.origin.y>lift.DROP*.5)
		for rib in lift.rims:
			var part: Transform3D = lift.trim.batches[0].get_instance_transform(rib[0])
			var angle: float = rib[3]-rib[1]*(deck-lift.LOW)/lift.RADIUS
			assert(part.basis.x.normalized().distance_to(Vector3(cos(angle),sin(angle),0))<.0001)
	lift.raise_to(original)

func check_first_rides():
	if render: check_cables(game.bend_stop.lift)
	var s = ui.s
	var first = ui.FirstRides
	s.penciled = [s.day,5]
	assert(first.proposal(s,0)==-1 and first.proposal(s,2)==5)
	ui.first_button.pressed.emit()
	var card = ui.sheet.get_child(-2)
	assert(card.offers.east==5 and card.schedule.east[0][2]=="Coach")
	assert(card.offers.west==-1 and card.schedule.bend[0][2]=="Freight")
	card.buttons.west.pressed.emit()
	var change = ui.sheet.get_child(-3)
	assert(ui.page=="first_change" and change.changes==[3] and change.schedule.west[0][2]=="Freight")
	await capture("first-change-pencil")
	case_key(KEY_ESCAPE)
	assert(ui.page=="first_rides" and root.gui_get_focus_owner()==ui.sheet.get_child(-2).buttons.west)
	change.links[0].pressed.emit()
	case_key(KEY_ESCAPE)
	assert(s.reminder()==5 and s.done==0)
	case_key(KEY_A,true)
	ui.sheet.get_child(-2).buttons.west.pressed.emit()
	ui.sheet.get_child(-3).links[0].pressed.emit()
	assert(s.penciled.is_empty() and s.manifest==[1,0] and s.done==3 and not game.moving)
	case_key(KEY_ESCAPE)
	s.manifest = [-1,-1]
	s.done = 0
	ui.update()
	case_key(KEY_A,true)
	card = ui.sheet.get_child(-2)
	assert(card.offers.size()==3)
	card.buttons.east.grab_focus()
	await capture("first-ride-lines")
	case_key(KEY_ESCAPE)
	ui.reserve(0,1)
	var slot := "user://first-rides-test.cfg"
	for train in ["west","east","bend"]:
		case_key(KEY_A,true)
		card = ui.sheet.get_child(-2)
		assert(card.offers.has(train))
		var key: int = card.offers[train]
		if train=="west": assert(key==3 and "missing fare" in card.buttons.west.text)
		card.buttons[train].pressed.emit()
		assert(s.manifest==[key/3,key%3] and s.done==3)
		var fill: Button = root.gui_get_focus_owner()
		assert("Fill tender" in fill.text)
		fill.pressed.emit()
		var ride: Button = root.gui_get_focus_owner()
		assert("Start scenic ride" in ride.text and s.done==7)
		if train=="west":
			await capture("first-ride-ready")
			card = ui.sheet.get_child(-2)
			assert(card.offers.bend==-1)
			card.buttons.bend.pressed.emit()
			assert(ui.page=="first_change" and s.manifest==[1,0] and s.done==7)
			change = ui.sheet.get_child(-3)
			assert(change.changes==[6,5] and change.schedule.bend[0][2]=="Coach")
			var coach: float = change.schedule.bend[0][3]
			await capture("first-change-coach")
			change.links[1].grab_focus()
			assert(change.schedule.bend[0][2]=="Freight" and change.schedule.bend[0][3]>coach)
			await capture("first-change-load")
			press("Keep tickets")
			assert(s.manifest==[1,0] and s.done==7 and not game.moving)
			ride = ui.sheet.get_child(-2).buttons.west
		if train=="east":
			# Try a conflicting pair with the tender full, then accept
			# a coach change. The board must match the actual stop.
			case_key(KEY_ESCAPE)
			assert(s.book_pair(2,0))
			s.penciled = [s.day+1,3]
			case_key(KEY_A,true)
			ui.sheet.get_child(-2).buttons.east.pressed.emit()
			change = ui.sheet.get_child(-3)
			assert(change.changes==[3,7])
			await capture("first-change-tomorrow")
			change.links[0].pressed.emit()
			assert(s.manifest==[1,0] and s.done==7 and s.penciled.is_empty())
			card = ui.sheet.get_child(-2)
			assert(card.schedule.east[0][2]=="Coach" and is_equal_approx(card.schedule.east[0][3],change.schedule.east[0][3]))
			ride = root.gui_get_focus_owner()
			assert(ride==card.buttons.east and not game.moving)
		var stop: Array = ui.sheet.get_child(-2).schedule[train][0].duplicate()
		var day: int = s.day
		var revenue: int = s.funds+s.quote()
		ride.pressed.emit()
		assert(is_equal_approx(game.branch_line().arrival,stop[3]))
		assert(game.branch_line().car==(3 if stop[2]=="Freight" else 2))
		assert(game.moving and ui.ride_map.touring and not ui.first_button.visible)
		assert(s.register.punches[train]==day and s.funds==revenue)
		game._process(ui.ride_map.times[0]+1.2)
		assert(not game.follow and ui.ride_map.shot==0)
		await capture("first-ride-"+train)
		if train=="west":
			assert(game.cargo.packing=="tin" and game.cargo.visible)
			assert(game.cargo.batches[0].mesh.material.get_shader_parameter("rolled")==preload("res://art/rolled_steel.png"))
			if render:
				case_key(KEY_H)
				await capture("tin-dock")
				case_key(KEY_H)
		if train=="bend":
			var low: Vector3 = game.focus
			game._process(2.35)
			assert(ui.ride_map.shot==0 and is_equal_approx(game.focus.y-low.y,1.42))
			case_key(KEY_B,true)
			assert(not ui.ride_map.touring and game.focus==game.bend_stop.lift.GEAR)
			assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Lift gear"))
			case_key(KEY_H)
			await capture("lift-gear")
			case_key(KEY_H)
			case_key(KEY_A,true)
			assert(ui.ride_map.touring and ui.ride_map.shot==0)
			await capture("scenic-lift-high")
			game._process(1.1)
			assert(ui.ride_map.shot==0 and game.focus.z<low.z-2.)
			await capture("scenic-lift-landing")
			game._process(1.7)
			assert(ui.ride_map.shot==1 and game.focus==ui.ride_map.HOME)
		game._process(40.)
		assert(not game.moving and ui.first_button.visible==(train!="bend"))
		assert(s.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.restore(slot)==1 and resumed.register.punches==s.register.punches)
		assert(first.available(resumed)==(train!="bend"))
		assert(game.bluff.home.stage==game.Bluff.Ortega.progress(resumed))
	DirAccess.remove_absolute(slot)

func check_bunting():
	var s = ui.s
	for trip in 9:
		var p := trip%3
		assert(s.book_pair(p,p) and s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4)
	game.build_shop(4)
	game.refresh()
	ui.open("finale")
	press("Keep running")
	var flags = s.fair.flags
	for trip in 8:
		var p := (trip/2+2)%3
		var f := trip/2%3
		ui.choose(4)
		press("Fair bunting")
		assert(ui.page=="bunting")
		if trip<2:
			await capture("fair-start"+str(trip))
			press("Book freight to Red Bluff")
			assert(s.manifest==[-1,0])
			ui.reserve(0,p)
		else:
			press(s.fair.GUESTS[p][trip%2])
			if trip==2: await capture("fair-book")
			press("Book    /    %s coach    /    %s freight"%[s.TOWNS[p],s.TOWNS[f]])
		assert(s.manifest==[p,f])
		if not s.done&4: ui.choose(2)
		ui.choose(3)
		game._process(14.1)
		assert(flags.count()==maxi(0,trip-1))
		if trip<2: assert(not game.street.bunting)
		else: assert(game.street.bunting.pieces==flags.count())
		if trip%2==1 and trip<6:
			ui.choose(4)
			press(s.TOWNS[f])
			assert(s.fair.built[f])
	ui.choose(4)
	press("Open the fair")
	assert(game.band.playing)
	await create_timer(.16).timeout
	game.band.stop()
	await create_timer(.16).timeout
	await capture("flag-festival")
	press("Fair bunting")
	press("Inés and the pickers")
	await capture("fair-first-six")
	var sparse = game.street.bunting
	var first_song = preload("res://pennant_waltz.gd").new(flags)
	assert(first_song.order==[1,4,8,11,12,15,18,19] and first_song.tune.get_length()==12.)
	assert(sparse.pieces==6 and sparse.step(1,1)==4 and sparse.step(1,-1)==15)
	case_key(KEY_ESCAPE)
	assert(ui.page=="festival" and root.gui_get_focus_owner().text.begins_with("Fair bunting"))
	press("Back to the railway")
	case_key(KEY_G,true)
	var menu: Array = ui.notes.stories.rows(ui)
	var flags_row := menu.find_custom(func(row): return row[5]=="fair")
	assert(ui.page=="line_stories" and flags_row>=0 and menu[flags_row][1]==6)
	case_key(KEY_1+flags_row)
	assert(ui.page=="bunting")
	case_key(KEY_ESCAPE)
	assert(ui.page=="line_stories")
	case_key(KEY_ESCAPE)
	assert(ui.page=="")
	case_key(KEY_R)
	assert(ui.page=="planner")
	for key in 9:
		ui.planner.cells[key].grab_focus()
		var options: Array = flags.openings(s,key/3,key%3)
		assert(options.size()==(0 if key in [1,5,6] else 2))
		assert(ui.planner.cells[key].get_child_count()==int(not options.is_empty()))
		assert(flags.aboard(s,key/3,key%3)==-1)
		assert("Pennant" not in ui.planner.notes.text)
	ui.planner.cells[4].grab_focus()
	await capture("fair-fares")
	case_key(KEY_U)
	assert(ui.page=="fair_train" and ui.preview_cell==4)
	await capture("fair-guests")
	case_key(KEY_ESCAPE)
	assert(ui.planner.selected==4 and root.gui_get_focus_owner()==ui.planner.cells[4])
	ui.planner.cells[1].grab_focus()
	press("Fair guests")
	assert(root.gui_get_focus_owner().text.begins_with("Back to these fares"))
	await capture("fair-sewn")
	case_key(KEY_ESCAPE)
	assert(ui.planner.selected==1 and s.manifest==[-1,-1] and flags.commission==-1)
	case_key(KEY_ESCAPE)
	for i in 18:
		if flags.dates[i]: continue
		var p := i/6
		var f := i%3
		ui.choose(4)
		press("Valley fair and letters")
		press("Fair bunting")
		press(s.fair.GUESTS[p][i/3%2])
		var title: String = "Invite    /    %s coach    /    %s freight"%[s.TOWNS[p],s.TOWNS[f]]
		press(title)
		assert(s.manifest==[p,f] and flags.commission==i)
		if i==0:
			ui.open("fair")
			press("Fair bunting")
			await capture("fair-invitation")
			press("Withdraw invitation")
			assert(flags.commission==-1 and s.manifest==[0,0])
			ui.close()
			case_key(KEY_R)
			assert(ui.planner.selected==0)
			case_key(KEY_U)
			press("Invite    /    The paper carriers")
			assert(flags.commission==3 and s.manifest==[0,0])
			case_key(KEY_R)
			assert("The last copy" in ui.planner.notes.text)
			ui.planner.cells[2].grab_focus()
			assert("Pennant waits" in ui.planner.notes.text)
			case_key(KEY_U)
			await capture("fair-replace")
			case_key(KEY_ESCAPE)
			assert(flags.commission==3 and s.manifest==[0,0])
			ui.planner.cells[0].grab_focus()
			press("Fair guests")
			press("Invite    /    Edith")
			assert(ui.page=="" and flags.commission==0)
			ui.open("errands")
			press("Find by errand")
			press("Pennant · A backward R")
			press("Red Bluff   →   Red Bluff")
			assert(ui.planner.selected==0 and ui.notes.trains.return_key==0)
			case_key(KEY_U)
			case_key(KEY_ESCAPE)
			assert(ui.planner.selected==0 and ui.notes.trains.return_key==0)
			case_key(KEY_ESCAPE)
			assert(ui.page=="errands" and root.gui_get_focus_owner().get_meta("train")==0)
			ui.close()
		if i==17:
			ui.open("fair")
			press("Fair bunting")
			press("The paper carriers")
			await capture("fair-pending")
			ui.close()
		var job: String = "Pennant · "+flags.STORIES[i][0]
		assert(job in ui.notes.trains.errands(s,p,f))
		assert(job not in ui.notes.trains.errands(s,p,(f+1)%3))
		ui.choose(3)
		assert(job in s.register.entries[0].errands)
		assert(flags.dates[i]==s.day-1 and flags.commission==-1)
		game._process(14.1)
	case_key(KEY_R)
	assert(not ui.planner.invitations)
	case_key(KEY_U)
	assert(ui.page=="planner")
	ui.close()
	ui.open("fair")
	press("Fair bunting")
	assert(flags.count()==18)
	if render:
		var strip = ui.sheet.get_child(2)
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		click.position = Vector2(32.,34.)
		strip._gui_input(click)
		assert(ui.flag_group==0)
	for g in 6:
		press(s.fair.GUESTS[g/2][g%2])
		await capture("fair-flags"+str(g))
	press("See pennants")
	assert(ui.page=="" and ui.guide.visible and ui.guide.selected==15)
	var line = game.street.bunting
	assert(line.pieces==18 and line.mesh.get_faces().size()==516*3)
	await capture("fair-pointer")
	for i in 3: case_key(KEY_LEFT)
	assert(ui.guide.selected==12)
	var book = game.view_book
	book.slots[0] = book.snapshot(game)
	assert(book.valid(book.slots[0]) and "Bandstand pennants" in book.caption(book.slots[0]))
	game.reset_view()
	book.recall(0,game)
	assert(ui.guide.visible and ui.guide.flag_town()==2)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==11 and ui.guide.flag_town()==1)
	case_key(KEY_KP_ENTER)
	assert(ui.page=="pennant")
	case_key(KEY_ESCAPE)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==12)
	click_hook(16)
	assert(ui.page=="pennant" and ui.guide.selected==16)
	await capture("fair-reading")
	case_key(KEY_ESCAPE)
	for n in 18:
		var index := (16+n)%18
		assert(ui.guide.selected==index and ui.guide.slot(ui.guide.hook(index))==index)
		case_key(KEY_RIGHT)
	game.street.show_fair(false)
	assert(not line.visible and not ui.guide.available())
	game.street.show_fair(true)
	assert(line.visible)
	game.muted = true
	case_key(KEY_SPACE)
	assert(not game.waltz)
	game.muted = false
	ui.open("fair")
	press("Fair bunting")
	game.evening = 1.
	game.lighting()
	await capture("waltz-menu")
	game.start_waltz()
	await create_timer(.16).timeout
	press("Play waltz")
	var w = game.waltz
	game._process(.01)
	assert(game.waltz==w and w.active==1)
	assert(w and not game.band.playing and game.porch_music.playing and w.tune.get_length()==30.)
	assert(w.order==[1,0,2,4,3,5,8,6,7,11,9,10,12,13,14,15,16,17,18,19])
	for bar in 20:
		w.show_bar(game,bar*1.5+.07)
		assert(w.active==w.order[bar])
		if bar<18: assert(ui.guide.selected==w.active and ui.guide.flag_town()==w.active/6)
		if bar in [0,7,15,19]: await capture("waltz-"+str(bar))
	await create_timer(.2).timeout
	case_key(KEY_SPACE)
	assert(not game.waltz and not game.porch_music.playing)
	assert(line.material_override.get_shader_parameter("solo")==Vector2.ZERO)
	await create_timer(.2).timeout
	case_key(KEY_SPACE)
	await create_timer(.2).timeout
	game.reset_view()
	game._process(.01)
	assert(not game.waltz and not game.porch_music.playing)

func check_phrases():
	var f = preload("res://fair_flags.gd").new()
	var roll: AudioStreamWAV = load("res://audio/pennants.wav")
	var master := roll.data
	var stride := int(roll.mix_rate*1.5)*4
	var rng := RandomNumberGenerator.new()
	rng.seed = 1887
	for count in range(6,19):
		f.dates.fill(0)
		for g in 6:
			f.dates[3*g+rng.randi_range(0,2)] = 10-g
		for i in range(6,count):
			var index := rng.randi_range(0,17)
			while f.dates[index]: index = (index+1)%18
			f.dates[index] = 12+i
		var song = preload("res://pennant_waltz.gd").new(f)
		var data: PackedByteArray = song.tune.data
		assert(data.size()==stride*(count+2))
		var group := 6
		var seen := []
		for bar in count+2:
			var flag: int = song.order[bar]
			assert(data.slice(bar*stride,(bar+1)*stride)==master.slice(flag*stride,(flag+1)*stride))
			if bar>=count: continue
			assert(f.dates[flag]>0 and flag not in seen and flag/3<=group)
			if flag/3==group: assert(f.dates[flag]>f.dates[seen.back()])
			group = flag/3
			seen.append(flag)
	print("Verified all 13 lengths with reversed first visits and mixed commissions")

func check_casks():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	for key in [4,4,4,3,1,4,5,7,1,3,4]:
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		assert(s.dispatch(false,s.day>=4,false,s.day>=9))
	game.refresh()
	assert(s.packing.dates==[9,10,11] and game.flats)
	var freight = s.packing.casks
	var path := "user://five-casks-%d.cfg"%OS.get_process_id()
	for i in 3:
		var solutions := []
		for mask in 32:
			freight.mask = mask
			if freight.balanced(): solutions.append(mask)
		assert(solutions==[[13,18],[24],[28]][i])
		freight.mask = 0
		case_key(KEY_E,true)
		press("Packing house")
		press("Five casks")
		if i:
			press("Sunday lunch")
			assert(game.focus==game.flats.Lunch.VIEWS[i-1])
			case_key(KEY_E,true)
			press("Packing house")
			press("Five casks")
		for j in 5:
			if solutions[0] & (1<<j):
				case_key(KEY_1+j)
				var focus = root.gui_get_focus_owner()
				assert(focus and focus.text.begins_with("Balanced" if freight.balanced() else str(j+1)))
				if not freight.balanced():
					assert(s.save_game(path,1)==OK)
					var part = preload("res://service.gd").new()
					assert(part.try_restore(path)==1 and part.packing.casks.mask==freight.mask)
					assert(ui.notes.stories.east(part)[3]=="casks")
					if i==0 and j==0:
						ui.close()
						ui.cover.show_cover()
						ui.cover.notes_button.pressed.emit()
						press("Along the line")
						assert(ui.cover.visible and ui.page=="line_stories")
						case_key(KEY_ESCAPE)
						assert(ui.page=="notes" and root.gui_get_focus_owner().text.begins_with("Along the line"))
						case_key(KEY_G,true)
						case_key(KEY_1)
						assert(not ui.cover.visible and ui.page=="casks" and freight.mask==1)
					await capture("cask-work-%d-%d"%[i,j])
		assert(freight.balanced())
		await capture("cask-ready-%d"%i)
		press("Balanced")
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==freight.PAIRS[i])
		case_key(KEY_ESCAPE)
		assert(ui.page=="casks")
		press("Balanced")
		press("Book both fares")
		press("Fill the tender")
		assert(s.save_game(path,1)==OK)
		var other = preload("res://service.gd").new()
		assert(other.try_restore(path)==1 and other.packing.ready(other))
		assert(other.dispatch(false,true) and other.packing.casks.dates==freight.dates)
		var day: int = s.day
		press("Depart")
		assert(game.moving and game.flats.active and freight.dates.back()==day and not freight.mask)
		assert((game.flats.lunch.guests if game.flats.lunch else 0)==i)
		game._process(game.flats.refill+.3)
		var table = game.flats.lunch
		assert(table.guests==i+1 and table.mesh.get_surface_count()==1)
		var bounds: AABB = table.transform*table.mesh.get_aabb()
		assert(is_equal_approx(bounds.position.y,-.012))
		assert(bounds.position.x>37.7 and bounds.end.x<40.46)
		assert(bounds.position.z>2.5 and bounds.end.z<4.25)
		assert(table.mesh.get_faces().size()<6600)
		var mesh = table.mesh
		game.flats.set_lunch(i+1)
		assert(table.mesh==mesh)
		game._process(40.)
		assert(not game.moving and s.register.entries[0].notes.any(func(note): return note.begins_with("Five casks")))
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1 and copy.packing.casks.dates==freight.dates)
	DirAccess.remove_absolute(path)
	case_key(KEY_E,true)
	press("Packing house")
	press("Five casks")
	await capture("cask-end")
	press("Sunday lunch")
	var view = game.view_book.snapshot(game)
	assert(ui.page=="" and game.view_book.valid(view) and game.view_book.caption(view).begins_with("Sunday lunch"))
	case_key(KEY_E,true)
	press("Packing house")
	press("Five casks")
	case_key(KEY_ESCAPE)
	assert(ui.page=="packing")
	press("Three tin cups")
	var cups = ui.cups
	cups.advance(3.)
	for j in 3:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = true
		tap.position = game.camera.unproject_position(game.flats.counter.global_position+Vector3(.02+j*.27,.754,.4))
		game._unhandled_input(tap)
		assert(cups.answer==j+1)
	case_key(KEY_ESCAPE)
	assert(game.focus==view[1])
	ui.close()
	for bad in [[[],32],[[10],0],[[12,12],0],[[12,13,14],1],[[12,13,15],0],[["12"],3]]:
		var check = preload("res://five_casks.gd").new()
		check.restore(s,11,bad)
		assert(check.dates.is_empty() and not check.mask)

func check_lines():
	var s = ui.s
	var stories = ui.notes.stories
	s.level = 3
	game.build_shop(3)
	s.day = 74
	s.replies = 7
	s.fair.opened = true
	s.fair.flags.dates = [12,15,0,18,0,0,19,0,0,0,22,0,0,23,0,0,24,0]
	s.ferry.dates = [27,28]
	s.ferry.foundry = 2
	s.bluff_street.dates = [14,16,17,0,0]
	s.postmarks.mask = 511
	s.postmarks.rounds.dates[0] = [31,32,33]
	s.postmarks.rounds.dates[2] = [39]
	s.postmarks.rounds.active = 2
	game.refresh()
	assert(s.book_pair(0,1))
	var before := [s.day,s.funds,s.done,s.manifest.duplicate()]
	case_key(KEY_G,true)
	assert(stories.rows(ui).size()==6)
	assert(stories.rows(ui)[4][5]=="bend")
	case_key(KEY_6)
	assert(ui.page=="bunting")
	case_key(KEY_ESCAPE)
	assert(ui.page=="line_stories")
	var first: Button = root.gui_get_focus_owner()
	var pin: Button = first.get_node(first.focus_neighbor_right)
	assert(pin.text=="Pin")
	pin.pressed.emit()
	assert(s.story_pin=="west" and root.gui_get_focus_owner().get_meta("line")=="west")
	var row: Button = root.gui_get_focus_owner()
	row.get_node(row.focus_neighbor_bottom).grab_focus()
	case_key(KEY_P)
	assert(s.story_pin=="east" and stories.pinned(ui)==stories.rows(ui)[1])
	await capture("line-bookmark")
	case_key(KEY_P)
	assert(s.story_pin=="" and root.gui_get_focus_owner().get_meta("line")=="east")
	await capture("line-stories")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_4)
	assert(ui.page=="round_letter" and ui.round_page==2)
	ui.close()
	case_key(KEY_G,true)
	case_key(KEY_1)
	assert(ui.page=="bluff_book")
	ui.close()
	s.bluff_street.dates = [14,16,17,18,19]
	assert(stories.west(s)[3]=="parcels")
	s.story_pin = "west"
	assert(stories.pinned(ui)[3]=="parcels")
	for i in 10: s.parcels.ledger.append([i/2,20+2*i,21+2*i,1+i%2])
	var j = s.juniper
	assert(stories.west(s)[3]=="halt")
	j.dates = [40,41,42,43]
	assert(stories.west(s)[0]=="Juniper picnic")
	j.guests = [44,45,46,47]
	assert(stories.west(s)[0]=="Four signatures")
	j.signed_on = [48,49,50,51]
	assert(stories.west(s)[3]=="badge")
	j.badge = [52,53,54,55]
	assert(stories.west(s)[3]=="tags")
	j.torn.dates = [56,57,58,59]
	assert(stories.west(s)[3]=="calls")
	assert(stories.pinned(ui)[3]=="calls")
	s.story_pin = ""
	# The seventh row only appears after the dedication. Existing lines
	# retain their numbers, even with all seven on screen together.
	s.celebrated = true
	s.level = 4
	case_key(KEY_G,true)
	assert(stories.rows(ui).size()==7)
	var tab: Button = ui.sheet.get_child(-3).get_child(0)
	tab.grab_focus()
	case_key(KEY_P)
	assert(s.story_pin=="pass" and root.gui_get_focus_owner().get_meta("line")=="pass")
	await capture("all-seven-lines")
	assert(ui.sheet.get_parent().size.y<=720)
	case_key(KEY_7)
	assert(ui.page=="pass_trips")
	ui.close()
	assert(before==[s.day,s.funds,s.done,s.manifest])

func check_sandwiches():
	var s = ui.s
	var book = s.packing.book
	var path := "user://sandwich-%d.cfg"%OS.get_process_id()
	assert(ui.notes.stories.east(s)[3]=="cups")
	case_key(KEY_G,true)
	case_key(KEY_1)
	assert(ui.page=="cups" and not s.packing.book_open())
	var cups = ui.cups
	for phrase in cups.CALLS:
		cups.advance(4.)
		for note in phrase: case_key(KEY_1+int(note)-1)
	assert(s.packing.book_open())
	case_key(KEY_ESCAPE)
	assert(ui.page=="packing")
	await capture("sandwich-unlock")
	press("The sandwich book")
	for i in 3:
		assert(ui.page=="sandwich" and not book.solved())
		var valid := []
		for k in 27:
			var choice := [k/9,k/3%3,k%3]
			if book.fits(i,choice): valid.append(choice)
		assert(valid.size()==1)
		assert(not ui.branch_jobs.ranked(s).any(func(row): return row.train=="flats"))
		await capture("sandwich-puzzle-%d"%i)
		for col in 3:
			for tick in valid[0][col]:
				case_key(KEY_1+col)
				if col==0 and tick==0:
					assert(s.save_game(path,1)==OK)
					var partial = preload("res://service.gd").new()
					assert(partial.try_restore(path)==1 and partial.packing.book.picks==book.picks)
					assert(ui.notes.stories.east(partial)[3]=="sandwich")
		assert(book.solved() and root.gui_get_focus_owner().text.begins_with("Pack lunch"))
		await capture("sandwich-ready-%d"%i)
		assert(ui.sheet.get_parent().size.y<=720)
		press("Pack lunch")
		case_key(KEY_ESCAPE)
		assert(ui.page=="sandwich")
		press("Pack lunch")
		await capture("sandwich-ticket-%d"%i)
		press("Book both fares")
		press("Fill the tender")
		assert(s.save_game(path,1)==OK)
		var other = preload("res://service.gd").new()
		assert(other.try_restore(path)==1 and other.packing.ready(other))
		assert(other.dispatch(false,true) and other.packing.book.dates==book.dates and other.packing.book.solved())
		press("Depart")
		assert(game.moving and game.flats.active and book.dates.size()==i+1 and book.picks==[0,0,0])
		var table = game.flats.lunch
		var earlier = table.mesh
		assert(table.recipes==i)
		game._process(game.flats.refill+.1)
		assert(table.recipes==i+1 and table.spread==i)
		assert(table.mesh.get_surface_count()==1)
		if i: assert(earlier==table.mesh)
		else:
			assert(table.mesh.get_faces().size()==earlier.get_faces().size()+84*3)
			# The cloth ends at .372. Even the ribbon clears the edge.
			var added: PackedVector3Array = table.mesh.get_faces().slice(earlier.get_faces().size())
			var box := AABB(added[0],Vector3.ZERO)
			for point in added: box = box.expand(point)
			assert(is_equal_approx(box.position.y,.589) and box.end.z<.372)
			assert(box.position.x>.204 and box.position.z>-.081+.162)
		game._process(40.)
		assert(not game.moving and s.register.entries[0].notes.has("Sunday lunch    •    "+book.TITLES[i]))
		assert(s.save_game(path,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(path)==1 and restored.packing.book.dates==book.dates)
		case_key(KEY_G,true)
		case_key(KEY_1)
	assert(not book.solved() and ui.page=="sandwich")
	await capture("sandwich-final")
	press("See the plate")
	var setting = game.flats.lunch
	var plated = setting.mesh
	var shot = game.view_book.snapshot(game)
	assert(game.view_book.valid(shot) and game.view_book.caption(shot).begins_with("Sunday plate"))
	game.view_book.slots[1] = shot
	game.lunch_view()
	game.view_book.recall(1,game)
	assert(game.reading_lunch() and game.focus.is_equal_approx(setting.PLATE))
	for recipe in [2,0,1]:
		assert(setting.spread==recipe and plated==setting.mesh)
		assert(book.recipe(recipe) in ui.instruction.text)
		assert(setting.mesh.surface_get_material(0).get_shader_parameter("served"))
		await capture("plate-%d"%recipe)
		if recipe==0:
			var click := InputEventMouseButton.new()
			click.position = game.camera.unproject_position(setting.PLATE)
			click.button_index = MOUSE_BUTTON_LEFT
			assert(game.recipe_hit(click.position))
			for down in [true,false]:
				click.pressed = down
				game._unhandled_input(click)
		else: case_key(KEY_SPACE)
		assert(setting.turn.is_running())
		setting.turn.custom_step(.7)
	assert(setting.spread==2)
	case_key(KEY_U)
	assert(ui.page=="sandwich")
	press("Read at the table")
	var table = game.flats.lunch
	assert(game.reading_lunch() and "Space to turn" in ui.instruction.text)
	var views = game.view_book
	game.zoom_by(.3)
	views.slots[1] = views.snapshot(game)
	assert(views.valid(views.slots[1]) and views.caption(views.slots[1]).begins_with("Sandwich book"))
	game.lunch_view()
	assert(not game.reading_lunch())
	views.recall(1,game)
	assert(game.reading_lunch())
	var before := [s.day,s.funds,s.done,s.manifest.duplicate(),book.dates.duplicate()]
	for i in 3:
		if i==1:
			var tap := InputEventMouseButton.new()
			tap.position = game.camera.unproject_position(table.BOOK+Vector3(.1,0,0))
			tap.button_index = MOUSE_BUTTON_LEFT
			assert(game.recipe_hit(tap.position))
			for down in [true,false]:
				tap.pressed = down
				game._unhandled_input(tap)
		else: case_key(KEY_SPACE)
		var motion: Tween = table.turn
		assert(motion.is_running())
		case_key(KEY_SPACE)
		assert(motion==table.turn)
		motion.custom_step(.28)
		var leaf: Vector3 = table.mesh.surface_get_material(0).get_shader_parameter("leaf")
		assert(is_equal_approx(leaf.z,.5))
		motion.custom_step(.4)
		assert(table.spread==i)
	assert(before==[s.day,s.funds,s.done,s.manifest,book.dates])
	case_key(KEY_U)
	assert(ui.page=="sandwich")
	case_key(KEY_ESCAPE)
	assert(ui.page=="packing")
	ui.close()
	for bad in [[[15],[3,0,0]],[[15,15],[0,2,1]],[[14],[0,0,0]],[[16],[0,0,0]],[[15,16,17],[1,1,1]],[["15"],[0,0,0]]]:
		var check = preload("res://sandwich_book.gd").new()
		check.restore(s,14,bad)
		assert(check.dates.is_empty() and check.picks==[0,0,0])
	DirAccess.remove_absolute(path)

func table_orders(list) -> int:
	if list.guests.size()==9:
		var bars := preload("res://chair_music.gd").order(list.guests)
		assert(bars.size()==12 and bars[3]==27 and bars[7]==28 and bars[11]==29)
		for i in 9: assert(bars[i+i/3]==list.guests[i]+9*(i%3))
		return 1
	var count := 0
	for i in 9:
		if list.possible(i):
			assert(i not in list.guests)
			for j in list.guests.size()%3:
				var prior: int = list.guests[-1-j]
				assert(prior/3!=i/3 and prior%3!=i%3)
			list.guests.append(i)
			count += table_orders(list)
			list.guests.pop_back()
	assert(count>0)
	return count

func check_sundays():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.town_lamps = false # Replay the pre-lamp local charter.
	var list = s.sundays
	assert(table_orders(list)==2592)
	var path := "user://sundays-%d.cfg"%OS.get_process_id()
	for key in [4,4,4,3,1,4,5,7,1,3,4,1,7,4,1,7,4]:
		if s.day in range(12,15): s.packing.casks.mask = [13,24,28][s.day-12]
		if s.day in range(15,18):
			s.packing.verses = 3
			s.packing.book.picks = [[1,0,2],[2,1,0],[0,2,1]][s.day-15]
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(false,s.day>=4,false,s.day>=9))
	assert(s.packing.book.dates==[15,16,17] and not list.unlocked(s))
	for town in 3:
		while s.stamps[town]<3:
			assert(s.book_pair(town,town) and s.serve(2) and s.dispatch())
	for i in 4: assert(s.improve())
	game.build_shop(4)
	game.refresh()
	ui.open("finale")
	press("Keep running")
	assert(list.unlocked(s))
	assert(s.seats.choose(s,4,1))
	ui.open("sandwich")
	press("One more place")
	await capture("sunday-blank")
	var order := [4,0,8,5,6,1,7,2,3]
	for n in 9:
		var i: int = order[n]
		assert(ui.page=="sundays" and list.possible(i))
		ui.visitor_cells[i].pressed.emit()
		if n==0: await capture("sunday-card")
		press("Invite and preview")
		assert(ui.page=="planner" and ui.planner.selected==i and list.invited==i)
		if n==0:
			case_key(KEY_ESCAPE)
			assert(ui.page=="sunday_guest" and list.invited==i)
			case_key(KEY_ESCAPE)
			await capture("sunday-invited")
			assert(ui.page=="sundays" and root.gui_get_focus_owner()==ui.visitor_cells[i])
			ui.visitor_cells[i].pressed.emit()
			press("Withdraw invitation")
			assert(list.invited==-1 and ui.page=="sundays")
			ui.visitor_cells[i].pressed.emit()
			press("Invite and preview")
			await capture("sunday-guest-plan")
		var job: String = list.task(s)
		assert(ui.planner.effects(s,i/3,i%3).has(job))
		assert(ui.notes.trains.errands(s,i/3,i%3).has("Sunday · "+s.letters.WRITERS[i]))
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1 and copy.sundays.invited==i and copy.sundays.guests==order.slice(0,n))
		copy.district.pledge = 0
		assert(not copy.sundays.rides(copy,i/3,i%3))
		copy.district.pledge = -1
		assert(copy.book_pair((i/3+1)%3,i%3) and copy.serve(2) and copy.dispatch())
		assert(copy.sundays.invited==i)
		ui.planner.confirm.pressed.emit()
		assert(s.manifest==[i/3,i%3])
		game.act(2)
		var fare: int = s.quote()
		var balance: int = s.funds
		game.act(3)
		game._process(42.)
		assert(s.funds==balance+fare and list.invited==-1 and list.guests==order.slice(0,n+1))
		assert(s.register.entries[0].notes.has(job))
		case_key(KEY_G,true)
		var row: int = ui.notes.stories.rows(ui).find_custom(func(item): return item[3]==("joinery" if n==8 else "sundays"))
		assert(row>=0)
		case_key(KEY_1+row)
		if n==8:
			assert(ui.page=="joinery")
			case_key(KEY_ESCAPE)
		assert(ui.page=="sundays")
		if n==3: await capture("sunday-guests")
		if n%3==2:
			ui.visitor_cells[i].pressed.emit()
			await capture("sunday-story-%d"%(n/3))
			case_key(KEY_ESCAPE)
			assert(ui.page=="sundays" and root.gui_get_focus_owner()==ui.visitor_cells[i])
			press("The Extra Chair")
			var score = ui.chair_music
			await create_timer(.2).timeout
			assert(score.verses==1+n/3 and score.tune.data.size()==score.verses*4*score.STRIDE)
			assert(game.porch_music.playing and score.cursor>0)
			var bank: AudioStreamWAV = load("res://audio/extra_chair.wav")
			assert(bank.format==AudioStreamWAV.FORMAT_16_BITS and bank.stereo and bank.mix_rate==24000)
			assert(is_equal_approx(score.tune.get_length(),9.6*score.verses))
			if n==8 and render:
				score.set_process(false)
				score.cursor = 5.38
				score.queue_redraw()
				await capture("chair-score")
			press("Stop")
			assert(not game.porch_music.playing)
			press("Sunday 1")
			await create_timer(.2).timeout
			assert(score.bars[3]==29 and score.tune.data.size()==4*score.STRIDE)
			case_key(KEY_ESCAPE)
			assert(not game.porch_music.playing and ui.page=="sundays" and root.gui_get_focus_owner()==ui.visitor_cells[i])
	game.porch_music.level = 0
	press("The Extra Chair")
	assert(ui.chair_music.bars.size()==12 and not ui.chair_music.tune)
	ui.close()
	assert(not ui.chair_music)
	game.porch_music.level = 1
	assert(s.save_game(path,1)==OK)
	var final = preload("res://service.gd").new()
	assert(final.try_restore(path)==1 and final.sundays.guests==order and final.sundays.days==list.days)
	await check_joinery(path)
	for bad in [[[4,4],[18,19],-1],[[0,1],[18,19],-1],[[4],[17],-1],[[],[],9],[[4],[18],1],[[4,0],[19,18],-1]]:
		var broken = preload("res://one_more_place.gd").new()
		broken.restore(s,bad)
		assert(broken.guests.is_empty() and broken.invited==-1)
	DirAccess.remove_absolute(path)

func check_joinery(path: String):
	var s = ui.s
	var chair = s.packing.chair
	var table = game.flats.lunch
	assert(table.parts.is_empty())
	var base: int = table.mesh.get_faces().size()
	for first in [1,7]:
		for paint in [3,5]:
			var test = preload("res://sunday_table.gd").new()
			test.set_places(3,3,[first,paint,4])
			var added: PackedVector3Array = test.mesh.get_faces().slice(base)
			assert(added.size()>0 and test.mesh.get_surface_count()==1)
			for v in added:
				assert(absf(v.x)<.18 and v.y>=0 and v.y<=.96)
				assert(v.z<-.412 or (v.y>=.588 and v.z<-.14 and v.z>-.27))
			test.free()
	ui.open("sundays")
	press("The little chair")
	var route := [7,5,4]
	for i in 3:
		assert(ui.page=="joinery" and chair.keys==route.slice(0,i))
		assert(ui.sheet.get_parent().size.y<=720)
		var title: String = chair.NAMES[route[i]]
		if i==0:
			await capture("little-order")
			press("Marta")
			case_key(KEY_ESCAPE)
			press("Cancel the order")
			assert(chair.choice==-1)
		press(title)
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==route[i])
		assert(s.packing.message()==chair.REQUESTS[i])
		assert(ui.branch_jobs.selected.items.has("Little chair    •    "+title))
		press("Book both fares")
		press("Fill the tender")
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1 and copy.packing.chair.choice==route[i])
		assert(copy.dispatch(false,true) and copy.packing.chair.keys.size()==i)
		press("Depart")
		assert(game.flats.active and chair.keys.size()==i+1 and chair.choice==-1)
		assert(table.parts.size()==i)
		game._process(game.flats.refill+.1)
		assert(table.parts==chair.keys and table.recipes==3)
		game._process(40.)
		assert(s.register.entries[0].notes.has("Little chair    •    "+title))
		assert(s.save_game(path,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.try_restore(path)==1 and saved.packing.chair.keys==chair.keys and saved.packing.chair.dates==chair.dates)
		case_key(KEY_G,true)
		var n: int = ui.notes.stories.rows(ui).find_custom(func(row): return row[3]=="joinery")
		assert(n>=0)
		case_key(KEY_1+n)
		await capture("little-page-%d"%i)
		press("Visit the little chair")
		var shot = game.view_book.snapshot(game)
		assert(game.view_book.valid(shot) and game.view_book.caption(shot).begins_with("Little chair"))
		assert(game.visiting_child()==(i==2))
		await capture("little-chair-%d"%i)
		if i==2:
			var child = table.visitor
			assert(child.mesh.get_surface_count()==1 and child.visibility_range_end==8.)
			assert("Space to wave" in ui.instruction.text)
			child.greeting.custom_step(2.5)
			var prior = child.greeting
			case_key(KEY_SPACE)
			assert(child.greeting!=prior and child.greeting.is_running())
			child.greeting.custom_step(.82)
			var lift: Vector3 = child.get_instance_shader_parameter("hello")
			assert(lift.x>1.5 and lift.z>.99)
			case_key(KEY_SPACE)
			assert(child.get_instance_shader_parameter("hello")==lift)
			child.greeting.custom_step(2.)
			assert(child.get_instance_shader_parameter("hello").is_zero_approx())
			game.lunch_view()
			assert(not game.visiting_child())
			game.view_book.slots[0] = shot
			game.view_book.recall(0,game)
			assert(game.visiting_child())
			case_key(KEY_U)
			assert(ui.page=="joinery")
		else:
			assert(not table.visitor)
			ui.open("joinery")
	case_key(KEY_ESCAPE)
	assert(ui.page=="sundays")
	var legacy = preload("res://little_chair.gd").new()
	var first_entry = s.register.entries.front()
	var train: String = first_entry.train
	first_entry.erase("train")
	legacy.restore(s,[chair.keys,chair.dates,-1])
	assert(legacy.keys==chair.keys)
	first_entry.train = "local"
	var mismatch = preload("res://little_chair.gd").new()
	mismatch.restore(s,[chair.keys,chair.dates,-1])
	assert(mismatch.keys.is_empty())
	first_entry.train = train
	for data in [[[7],[s.sundays.days.back()],-1],[[7,7],chair.dates.slice(0,2),-1],[[],[],5],[route,chair.dates,4]]:
		var bad = preload("res://little_chair.gd").new()
		bad.restore(s,data)
		assert(bad.keys.is_empty() and bad.choice==-1)

func check_line_plan():
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	var plan = ui.line_plan
	ui.choose(0)
	ui.sheet.get_child(-1).picks[2].grab_focus()
	await capture("open-counter")
	case_key(KEY_L)
	assert(ui.page=="line_plan" and plan.town==2 and plan.keys==[8])
	var tab = root.gui_get_focus_owner()
	assert(tab.text.begins_with("3") and tab.get_node(tab.focus_neighbor_bottom)==plan.entry_action)
	await capture("open-band")
	case_key(KEY_2)
	assert(plan.keys==[4,4] and plan.inset.routes==[0,2,0])
	await capture("open-school")
	case_key(KEY_1)
	assert(plan.keys.size()==3 and plan.steps.size()==5 and plan.build_first)
	assert(plan.inset.routes==[2,0,2])
	await capture("open-west")
	assert(ui.sheet.get_parent().size.x<=1280 and ui.sheet.get_parent().size.y<=720)
	assert(s.day==1 and s.done==0 and s.stamps==[0,0,0] and not s.penciled and s.funds==0)
	var route: Array = plan.keys.duplicate()
	var steps: Array = plan.steps.duplicate(true)
	case_key(KEY_ESCAPE)
	assert(ui.page=="passengers" and not s.done)
	assert(ui.sheet.get_child(-1).selected==2 and root.gui_get_focus_owner()==ui.sheet.get_child(-1).picks[2])
	press("Open a line")
	assert(plan.town==0)
	case_key(KEY_1)
	press("Book today")
	assert(s.manifest==[route[0]/3,route[0]%3] and s.reminder(1)==route[1] and s.planned_build())
	ui.choose(1)
	case_key(KEY_L)
	assert(plan.keys==route and plan.entry_action.text.begins_with("Keep tickets"))
	press("Keep tickets")
	assert(ui.page=="" and s.planned_build())
	var file := "user://line-plan-%d.cfg"%OS.get_process_id()
	assert(s.save_game(file,1)==OK)
	var saved = preload("res://service.gd").new()
	assert(saved.try_restore(file)==1 and saved.planned_build())
	assert(saved.penciled==s.penciled and saved.manifest==s.manifest)
	DirAccess.remove_absolute(file)
	for row in steps:
		assert(s.day==row[0])
		if row[2]<0:
			ui.choose(1)
			case_key(KEY_L)
			case_key(KEY_1)
			assert(plan.steps[0]==row)
			await capture("open-build-%d"%s.level)
			press("Visit Town")
			assert(ui.page=="town" and s.ready_to_build())
			press("Build ")
		else:
			var key: int = route.pop_front()
			if not s.done:
				ui.choose(1)
				case_key(KEY_L)
				case_key(KEY_1)
				assert(plan.keys[0]==key)
				press("Book ")
			assert(s.quote()==row[2])
			game.act(2)
			game.act(3)
			game._process(14.1)
		assert(s.funds==row[3])
	assert(game.bluff and s.level==2)
	ui.choose(0)
	case_key(KEY_L)
	assert(plan.town==1 and plan.keys.size()==1)
	case_key(KEY_ESCAPE)
	press("Red Bluff")
	ui.choose(1)
	case_key(KEY_L)
	assert(plan.keys[0]/3==0 and plan.keys[0]%3==1)
	await capture("open-held")
	case_key(KEY_ESCAPE)
	assert(ui.page=="freight" and s.manifest==[0,-1])
	ui.close()

func check_birds():
	var s = ui.s
	var birds = s.birds
	for i in 3:
		if s.stamps[2]<3: assert(s.book_pair(2,2) and s.serve(2) and s.dispatch())
	assert(birds.unlocked(s) and not birds.count())
	game.refresh()
	ui.cover.show_cover()
	ui.cover.notes_button.pressed.emit()
	press("Along the line")
	var story = ui.notes.stories
	for button in ui.sheet.find_children("*","Button",true,false):
		if button.get_meta("line","")=="bend":
			button.grab_focus()
			break
	case_key(KEY_P)
	assert(story.pinned(ui)[3]=="birds" and s.story_pin=="bend")
	case_key(KEY_ESCAPE)
	assert(ui.page=="notes")
	case_key(KEY_ESCAPE)
	assert(ui.page=="cover" and ui.cover.story_button.visible)
	ui.cover.story_button.pressed.emit()
	assert(not ui.cover.visible and ui.page=="birds")
	ui.close()
	var slot := "user://little-birds-test.cfg"
	for i in [1,3,2,0,4]:
		if i==4:
			ui.cover.show_cover()
			assert("4 of 5" in ui.cover.story_button.text and ui.cover.story_button.tooltip_text=="Balance the rail")
			await capture("story-title")
			ui.cover.story_button.pressed.emit()
		else:
			case_key(KEY_B,true)
			if i==1: await capture("birds-timetable")
			press("Four Little Birds")
		if i==1: await capture("birds-invite")
		if i==2: await capture("birds-letter")
		if i==4:
			assert(not birds.balanced())
			await capture("birds-tip")
			case_key(KEY_2)
			case_key(KEY_4)
			assert(birds.balanced() and birds.order==[0,3,2,1])
			await capture("birds-level")
			assert(s.save_game(slot,1)==OK)
			var saved = preload("res://service.gd").new()
			assert(saved.restore(slot)==1 and saved.birds.order==birds.order)
		var title: String = birds.NAMES[i] if i<4 else "Hang the birds"
		press("Book    •    "+title)
		assert(s.manifest==[birds.KEYS[i]/3,birds.KEYS[i]%3] and s.done==3)
		press("Fill tender")
		assert(s.done==7)
		var day: int = s.day
		press("Ride")
		assert(game.moving and ui.ride_map.touring and birds.dates[i]==day)
		game._process(17.5)
		assert(not game.moving)
		assert(s.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.restore(slot)==1 and resumed.birds.dates==birds.dates and resumed.birds.order==birds.order)
		assert(resumed.story_pin=="bend" and story.bend(resumed)==story.pinned(ui).slice(0,5))
	DirAccess.remove_absolute(slot)
	case_key(KEY_B,true)
	press("Four Little Birds")
	await capture("birds-done")
	press("Delivery notes")
	await capture("birds-notes")
	case_key(KEY_ESCAPE)
	assert(ui.page=="birds")
	press("Day ")
	assert(game.bend_stop.mobile and ui.page=="")
	assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Four Little Birds"))
	case_key(KEY_H)
	game._process(.75)
	var rail = game.bend_stop.mobile
	assert(rail.rotation.y>.05 and rail.song==rail.AIR[0])
	for j in 4:
		rail.phrase(j*rail.PHRASE+.2)
		assert(rail.angles[j]>.15 and rail.angles.count(0.)==3)
	rail.phrase(9.8)
	assert(rail.angles.min()>0.)
	rail.phrase(12.)
	assert(rail.angles.count(0.)==4)
	var mirrored := preload("res://clinic_birds.gd").new()
	mirrored.build([1,2,3,0])
	assert(mirrored.song==rail.AIR[1])
	for song in rail.AIR:
		var track: AudioStreamOggVorbis = load(song)
		assert(not track.loop and absf(track.get_length()-12.)<.01)
	mirrored.free()
	await capture("birds-window")
	game.reset_view()
	game.focus = game.view_book.CLINIC_FOCUS
	game.distance = 7.18
	game.pitch = .375
	game.yaw = -.235
	game.update_view()
	await capture("birds-clinic")
	case_key(KEY_H)
	game.porch_music.silence()
	game.reset_view()
	case_key(KEY_B,true)
	press("Four Little Birds")
	press("Pia’s Railway")
	var pia = birds.pia
	assert(ui.page=="window_trains" and story.pinned(ui)[3]==ui.page)
	await capture("pia-first")
	case_key(KEY_1)
	case_key(KEY_3)
	assert(pia.missed and not pia.solved and not s.done)
	var tickets := [[0,1],[2,0],[3,2],[1,3]]
	for i in 4:
		var key: int = [2,6,5,7][i]
		if i:
			ui.cover.show_cover()
			ui.cover.story_button.pressed.emit()
			assert(ui.page=="window_trains")
		if i==3: await capture("pia-last")
		case_key(KEY_1+tickets[i][0])
		assert(pia.coach==tickets[i][0])
		press(str(1+tickets[i][1])+"    ")
		assert(pia.solved and not s.done and pia.days.size()==i)
		assert(s.save_game(slot,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.restore(slot)==1 and saved.birds.pia.solved and saved.birds.pia.days==pia.days)
		case_key(KEY_ESCAPE)
		assert(ui.page=="birds")
		press("Pia’s Railway")
		press("Book    •    Pia")
		assert(s.manifest==[key/3,key%3] and s.done==3)
		press("Fill tender")
		assert(s.done==7 and story.pinned(ui)[4]=="Ride")
		if i==1: await capture("pia-ride")
		var day: int = s.day
		press("Ride")
		assert(game.moving and ui.ride_map.touring and pia.days.back()==day and not pia.solved)
		game._process(17.5)
		assert(not game.moving)
		assert(s.save_game(slot,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.restore(slot)==1 and resumed.birds.pia.days==pia.days and not resumed.birds.pia.solved)
	DirAccess.remove_absolute(slot)
	ui.cover.show_cover()
	ui.cover.story_button.pressed.emit()
	assert(ui.page=="window_trains" and story.pinned(ui)[1]==4)
	await capture("pia-letters")
	case_key(KEY_ESCAPE)
	assert(ui.page=="birds")
	press("Pia’s Railway")
	var stop = game.bend_stop
	var lift = stop.lift
	assert(not stop.pia)
	press("Meet Pia")
	assert(game.with_pia() and stop.pia.visible and lift.height==lift.HIGH)
	assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Pia’s Railway"))
	await capture("pia-top")
	for step in 44:
		var old: float = lift.height
		game._process(.1)
		assert(lift.height<=old and lift.height>=lift.LOW)
		assert(is_equal_approx(stop.pia.position.y,lift.height))
		if step==27: await capture("pia-waving")
	assert(lift.height==lift.LOW)
	game._process(.2)
	case_key(KEY_SPACE)
	game._process(1.1)
	assert(lift.height>lift.LOW and lift.height<lift.HIGH)
	case_key(KEY_U)
	assert(ui.page=="window_trains")
	ui.close()
	game.reset_view()
	game.update_view()
	assert(not game.pia_hint and not stop.pia.visible and lift.height==lift.LOW)
	assert(s.book_pair(2,2) and s.serve(2))
	game.run_bend()
	assert(game.moving)
	game._process(stop.arrival+2.9)
	assert(lift.height>lift.LOW and not stop.pia.visible)
	game._process(17.5)
	assert(not game.moving and lift.height==lift.LOW)

func check_pass_trips():
	var s = ui.s
	s.day = 40
	s.level = 4
	s.celebrated = true
	s.stamps = [3,3,3]
	game.build_shop(4)
	game.refresh()
	assert(ui.first_button.visible)
	case_key(KEY_A,true)
	assert(ui.page=="pass_trips")
	var board = ui.sheet.get_child(-2)
	assert(board.changes=={"halt":"bluff_book","flats":"orchard"})
	await capture("pass-projects")
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and not s.done)
	var stories = ui.notes.stories
	case_key(KEY_G,true)
	stories.toggle(ui,"pass")
	assert(stories.pinned(ui)[0]=="Ride the pass")
	ui.close()
	s.album.selected = 0
	ui.update()
	assert(stories.pinned(ui)[3]=="album")
	stories.resume(ui)
	assert(ui.page=="album" and s.album.selected==0)
	ui.close()
	assert(not ui.first_button.visible)
	s.album.selected = -1
	s.district.pledge = 0
	assert(not ui.PassTrips.available(s))
	assert(stories.pinned(ui)[3]=="town")
	s.district.pledge = -1
	for i in 7: s.register.punches[s.register.LINES[i]] = i+1
	ui.update()
	case_key(KEY_A,true)
	board = ui.sheet.get_child(3)
	assert(not board.buttons and board.links.size()==2)
	assert(stories.pinned(ui)[6]=="" and "Orchard" in stories.pinned(ui)[4])
	await capture("pass-locked")
	board.links[0].pressed.emit()
	assert(ui.page=="bluff_book")
	ui.close()
	s.register.punches.clear()
	s.bluff_street.dates = [3,4,5,6,7]
	s.orchard.dates = [30,31,32,32,33,34]
	for i in 10: s.parcels.ledger.append([i/2,8+2*i,9+2*i,1+i%2])
	game.refresh()
	s.penciled = [s.day,1]
	ui.first_button.pressed.emit()
	board = ui.sheet.get_child(-2)
	assert(board.buttons.size()==9 and board.selected=="local")
	assert(board.fares.local[board.indexes.local]==1)
	board.buttons.canyon.grab_focus()
	var event := InputEventKey.new()
	event.keycode = KEY_RIGHT
	event.pressed = true
	var first: Array = board.schedule.canyon.duplicate(true)
	board.buttons.canyon.gui_input.emit(event)
	for j in 2:
		assert(first[j][2]!=board.schedule.canyon[j][2])
		assert(is_equal_approx(absf(first[j][3]-board.schedule.canyon[j][3]),board.gap))
	assert(s.reminder()==1 and not s.done and "Replaces" in board.warning.text)
	await capture("pass-options")
	case_key(KEY_ESCAPE)
	board.action.pressed.emit()
	assert(s.reminder()==1 and not s.done)
	var count := 0
	for train in s.register.LINES:
		case_key(KEY_A,true)
		board = ui.sheet.get_child(-2)
		board.buttons[train].grab_focus()
		for key in board.fares[train]:
			var trip := {"done":7,"manifest":[key/3,key%3],"level":4,"stamps":s.stamps,"album":s.album,"seeds":s.seeds,
				"celebrated":true,"district":s.district,"juniper":s.juniper,"parcels":s.parcels,"bluff_street":s.bluff_street}
			assert(train in ui.branch_jobs.stops(trip,true))
			count += 1
		board.buttons[train].pressed.emit()
		assert(root.gui_get_focus_owner()==board.action)
		board.action.pressed.emit()
		assert(s.done==3 and not game.moving)
		press("Fill tender")
		assert(s.done==7 and not game.moving)
		press("Scenic ride")
		assert(game.moving and ui.ride_map.touring and s.register.entries[0].train==train)
		game._process(46.)
		assert(not game.moving and s.register.punches.has(train))
	assert(count==39)
	for i in 9:
		var train: String = s.register.homeward()
		assert(stories.pinned(ui)[0]=="Second crossings" and stories.pinned(ui)[6]==train)
		if i==0:
			ui.cover.show_cover()
			ui.cover.story_button.pressed.emit()
		else: case_key(KEY_A,true)
		board = ui.sheet.get_child(-2)
		assert(board.selected==train and board.buttons.size()==1)
		if not i: await capture("pass-homeward")
		press("Book both")
		press("Fill tender")
		press("Scenic ride")
		assert(game.moving and ui.ride_map.touring and s.register.crossings.size()==i+1)
		game._process(46.)
	assert(ui.first_button.visible)
	print("Played every pass trip in both directions across ",count," available fares")
	var proof = s.register.proof
	case_key(KEY_A,true)
	assert(ui.page=="proof")
	case_key(KEY_1)
	case_key(KEY_2)
	assert(proof.lines[0]=="local" and proof.lines[1]=="local")
	assert(stories.pinned(ui).slice(0,3)==["Set the type",1,9])
	case_key(KEY_H)
	assert(proof.hint and proof.lines[0]==proof.lines[1])
	await capture("print-hint")
	var answer := ["local","west","bend","limited","east","flyer","canyon","flats","halt"]
	var path := "user://test-nine-%d.cfg"%OS.get_process_id()
	for key in 9:
		for j in 10:
			if proof.lines[key]==answer[key]: break
			case_key(KEY_1+key)
		assert(proof.lines[key]==answer[key])
		if key==4:
			assert(s.save_game(path,1)==OK)
			var restored = preload("res://service.gd").new()
			assert(restored.restore(path)==1 and restored.register.proof.lines==proof.lines and not restored.register.proof.printed)
	assert(proof.ready() and not proof.printed and s.done==0)
	await capture("print-ready")
	press("Print this timetable")
	assert(proof.printed)
	assert(stories.pinned(ui).slice(0,4)==["The Printer’s Nine",0,9,"proof"])
	press("See the timetable")
	assert(game.at_timetable() and game.timetable.dates.count(0)==9)
	var saved_view = game.view_book.snapshot(game)
	assert(game.view_book.valid(saved_view) and "Depot timetable" in game.view_book.caption(saved_view))
	case_key(KEY_SPACE)
	assert(not game.timetable.tune)
	await capture("depot-sheet")
	case_key(KEY_5)
	assert(ui.page=="pass_trips" and ui.sheet.get_child(-2).fares=={"east":[4]})
	case_key(KEY_ESCAPE)
	assert(ui.page=="proof" and not s.done)
	ui.close()
	game.reset_view()
	game.update_view()
	assert(s.book_pair(1,1) and s.serve(2))
	game.act(3)
	game._process(17.)
	assert(not proof.count())
	var running := []
	for key in [3,6,5,0,7,4,2,8,1]:
		running.append(key)
		case_key(KEY_A,true)
		case_key(KEY_1+key)
		assert(ui.page=="pass_trips")
		press("Book both")
		assert(s.manifest==[key/3,key%3])
		press("Fill tender")
		if key==6:
			await capture("print-ride")
			ui.close()
			ui.cover.show_cover()
			assert("Ride Canyon Mail" in ui.cover.story_button.tooltip_text)
			ui.cover.story_button.pressed.emit()
			assert(ui.page=="pass_trips" and ui.pass_key==key and s.done==7)
		var day: int = s.day
		press("Scenic ride")
		assert(game.moving and proof.days[key]==day and s.register.entries[0].train==answer[key])
		game._process(46.)
		assert(s.save_game(path,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.restore(path)==1 and saved.register.proof.printed and saved.register.proof.days==proof.days)
		assert(saved.register.proof.lines==answer)
		var partial = game.timetable.arrange(saved.register.proof.lines)
		assert(game.timetable.order==running and is_equal_approx(partial.get_length(),2.1*(1+running.size())))
	DirAccess.remove_absolute(path)
	case_key(KEY_A,true)
	case_key(KEY_8)
	assert(proof.count()==9 and ui.page=="proof" and proof.selected==7)
	assert(stories.pinned(ui)[3]=="press_run" and "hand press" in stories.pinned(ui)[4])
	await capture("print-edition")
	press("See the timetable")
	assert(game.at_timetable() and game.timetable.dates==proof.days)
	assert(game.timetable.mesh.get_surface_count()==1)
	for key in 9:
		var point = game.camera.unproject_position(game.Timetable.center(key))
		assert(game.Timetable.pick(game.camera,point)==key)
		for down in [true,false]:
			var tap := InputEventMouseButton.new()
			tap.position = point
			tap.button_index = MOUSE_BUTTON_LEFT
			tap.pressed = down
			game._unhandled_input(tap)
		assert(ui.page=="proof" and proof.selected==key)
		ui.close()
	case_key(KEY_H)
	game.update_view()
	await capture("depot-edition")
	var paper = game.timetable
	var music = game.porch_music
	music.level = 0
	case_key(KEY_SPACE)
	assert(not paper.tune)
	music.level = 1
	game.muted = false
	case_key(KEY_SPACE)
	await create_timer(.2).timeout
	assert(paper.tune and music.playing and paper.tune.get_length()==21.)
	# Walk the score on a fixed clock first. A software-rendered frame
	# can take longer than a whole phrase while shaders compile.
	assert(paper.cursor==0. and "Valley Limited" in ui.instruction.text)
	var bank: AudioStreamWAV = load("res://audio/type.wav")
	assert(bank.mix_rate==24000 and bank.stereo and bank.format==AudioStreamWAV.FORMAT_16_BITS)
	var bytes := bank.data
	var score: PackedByteArray = paper.tune.data
	var sequence := [4,5,6,0,8,2,1,7,3,9]
	var stride: int = paper.STRIDE
	for i in sequence.size():
		var start: int = sequence[i]*stride
		assert(score.slice(i*stride,(i+1)*stride)==bytes.slice(start,start+stride))
		paper.advance(game,(i+.45)*2.1)
		assert(paper.active==(running[i] if i<9 else 9))
		if i==4: await capture("set-in-type")
	case_key(KEY_SPACE)
	assert(not paper.tune and not music.playing and music.stream==music.porch)
	case_key(KEY_SPACE)
	await create_timer(.2).timeout
	assert(paper.active==3)
	paper.sync(game)
	assert(paper.cursor>0. and paper.active==(running[int(paper.cursor)] if paper.cursor<9. else 9))
	case_key(KEY_H)
	case_key(KEY_U)
	assert(not paper.tune and not music.playing)
	assert(ui.page=="proof")
	case_key(KEY_ESCAPE)
	assert(ui.page=="")
	game.reset_view()
	game.update_view()
	var run = proof.press
	var timetable: Array = proof.days.duplicate()
	for key in [5,6,1]:
		case_key(KEY_A,true)
		case_key(KEY_N)
		assert(ui.page=="press_run" and not run.solved and not game.scenery.penny_whistle)
		assert(run.ticket(proof,run.dates.size())==key)
		case_key(KEY_1+(key+1)%9)
		assert(ui.page=="press_run" and run.feedback and not s.done)
		if key==5: await capture("press-miss")
		case_key(KEY_H)
		assert(run.feedback=="dates")
		if key==6: await capture("press-clues")
		case_key(KEY_1+key)
		assert(run.solved and ui.page=="pass_trips")
		assert(ui.sheet.get_child(-2).fares=={answer[key]:[key]})
		case_key(KEY_ESCAPE)
		assert(ui.page=="press_run" and root.gui_get_focus_owner().text.begins_with(str(key+1)))
		assert(s.save_game(path,1)==OK)
		var resumed = preload("res://service.gd").new()
		assert(resumed.try_restore(path)==1)
		assert(resumed.register.proof.press.due(resumed.register.proof,key))
		assert(resumed.story_pin=="pass" and stories.pinned(ui)[7]==key)
		if key==6:
			ui.close()
			ui.cover.show_cover()
			assert("The Traveling Press" in ui.cover.story_button.text)
			await capture("resume-press")
			ui.cover.story_button.pressed.emit()
			assert(ui.page=="pass_trips" and ui.pass_key==key and not s.done)
			case_key(KEY_ESCAPE)
		if key==5:
			ui.close()
			assert(s.book_pair(1,2) and s.serve(2))
			game.act(3)
			game._process(17.)
			assert(run.solved and not run.dates)
			case_key(KEY_A,true)
			press("The Traveling Press")
		case_key(KEY_1+key)
		press("Book both")
		press("Fill tender")
		if key==5: await capture("press-ride")
		var dispatched: int = s.day
		press("Scenic ride")
		assert(game.moving and run.dates.back()==dispatched and not run.solved)
		game._process(46.)
		assert(s.save_game(path,1)==OK)
		resumed = preload("res://service.gd").new()
		assert(resumed.try_restore(path)==1 and resumed.register.proof.press.dates==run.dates)
		assert(resumed.register.proof.days==timetable)
	DirAccess.remove_absolute(path)
	case_key(KEY_A,true)
	case_key(KEY_N)
	assert(ui.page=="press_run" and run.dates.size()==3)
	assert(stories.pinned(ui)[0]=="The Penny Whistle")
	await capture("press-issue")
	press("See the first issue")
	var issue = game.scenery.penny_whistle
	assert(game.reading_issue() and issue.mesh.get_surface_count()==1)
	assert(issue.mesh.get_faces().size()==32*3)
	for point in issue.mesh.get_faces():
		var pos: Vector3 = issue.to_global(point)
		assert(pos.x> -4.738 and pos.x< -4.51 and pos.z>3.36 and pos.z<3.5775)
		assert(pos.y>=.91849 and pos.y<.932)
	var shot: Array = game.view_book.snapshot(game)
	assert(game.view_book.valid(shot) and "Penny Whistle" in game.view_book.caption(shot))
	case_key(KEY_H)
	game.update_view()
	await capture("penny-whistle")
	case_key(KEY_H)
	game.counter_view()
	assert(ui.guide.counter_items()==5 and ui.guide.slot(ui.guide.hook(4))==4)
	ui.guide.select(0)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==4)
	if render:
		for vertex in issue.mesh.get_faces():
			var pixel = game.camera.unproject_position(issue.to_global(vertex))
			assert(root.get_visible_rect().has_point(pixel))
	await capture("penny-window")
	click_hook(4)
	assert(game.reading_issue())
	case_key(KEY_U)
	assert(ui.page=="press_run")
	ui.close()
	var click := InputEventMouseButton.new()
	click.position = game.camera.unproject_position(issue.global_position)
	click.button_index = MOUSE_BUTTON_LEFT
	for down in [true,false]:
		click.pressed = down
		game._unhandled_input(click)
	assert(ui.page=="press_run")
	case_key(KEY_ESCAPE)
	assert(ui.page=="proof")
	ui.close()
	game.scenery.cutaway(true)
	assert(not issue.visible)
	game.scenery.cutaway(false)
	assert(issue.visible)
	case_key(KEY_U)
	assert(ui.page=="press_run")
	case_key(KEY_ESCAPE)
	assert(ui.page=="proof")
	case_key(KEY_ESCAPE)
	assert(ui.page=="")
	var letters = run.copy_61
	case_key(KEY_U)
	case_key(KEY_C)
	assert(ui.page=="copy_61" and letters.route==-1)
	await capture("copy-circuit")
	case_key(KEY_4)
	assert(ui.page=="pass_trips" and letters.route==3)
	case_key(KEY_ESCAPE)
	assert(ui.page=="copy_61" and root.gui_get_focus_owner().text.begins_with("4"))
	s.album.selected = 0
	ui.open("copy_61")
	case_key(KEY_1)
	assert(ui.page=="copy_61" and letters.route==3)
	s.album.selected = -1
	ui.open("copy_61")
	case_key(KEY_1)
	for stage in 3:
		var key: int = [1,5,6][stage]
		assert(ui.page=="pass_trips" and letters.due(key))
		var line: String = letters.TRAINS[key]
		var letter_board = ui.sheet.get_child(-2)
		assert(letter_board.fares=={line:[key]})
		var letter_calls: Array = letter_board.schedule[line]
		assert(letter_calls.size()==3)
		for stop in [letter_calls[0],letter_calls[1]]:
			assert(stop[1]==s.TOWNS[key/3 if stop[2]=="Coach" else key%3])
		press("Book both")
		press("Fill tender")
		assert(stories.pinned(ui)[7]==key)
		if stage==0: await capture("copy-trip")
		if stage==1:
			ui.close()
			case_key(KEY_G,true)
			assert("Ride Orchard Flyer" in stories.pinned(ui)[4])
			await capture("resume-copy-trip")
			stories.resume(ui)
			assert(ui.page=="pass_trips" and ui.pass_key==key and s.done==7)
		var day: int = s.day
		press("Scenic ride")
		assert(game.moving and letters.days.size()==stage+1 and letters.days.back()==day)
		game._process(46.)
		assert(s.save_game(path,1)==OK)
		var loaded = preload("res://service.gd").new()
		assert(loaded.try_restore(path)==1)
		var kept = loaded.register.proof.press.copy_61
		assert(kept.route==0 and kept.days==letters.days)
		assert(loaded.story_pin=="pass" and stories.pinned(ui)[3]=="copy_61")
		case_key(KEY_A,true)
		case_key(KEY_N)
		press("Copy No. 61")
		assert(ui.page=="copy_61")
		case_key(KEY_5)
		assert(ui.page=="copy_61" and letters.route==0)
		if stage<2: press("Carry")
	assert(stories.pinned(ui).slice(0,3)==["Copy No. 61",3,3])
	ui.close()
	ui.cover.show_cover()
	ui.cover.story_button.pressed.emit()
	assert(ui.page=="copy_61")
	await capture("copy-letters")
	case_key(KEY_ESCAPE)
	assert(ui.page=="press_run")
	ui.close()
	DirAccess.remove_absolute(path)
	game.issue_view()
	case_key(KEY_U)
	case_key(KEY_C)
	press("See the letters")
	for i in 3:
		if i==1:
			click.position = game.camera.unproject_position(issue.letter.global_position)
			for down in [true,false]:
				click.pressed = down
				game._unhandled_input(click)
		elif i==2: case_key(KEY_SPACE)
		assert(issue.index==i and issue.letter and issue.letter.mesh.get_faces().size()==6)
		var stock = issue.letter.material_override
		assert(stock.get_shader_parameter("paper").resource_path=="res://art/reply_%d.png"%[1,2,0][i])
		assert(stock.get_shader_parameter("row")==[2.,3.,4.][i])
		issue.turn.custom_step(.4)
		assert(is_equal_approx(issue.letter.position.y,.00055))
		if render:
			for v in issue.letter.mesh.get_faces():
				var screen = game.camera.unproject_position(issue.letter.to_global(v))
				assert(root.get_visible_rect().has_point(screen))
		await capture(["reply-school","reply-clinic","reply-barber"][i])
		case_key(KEY_U)
		assert(ui.page=="copy_61")
		ui.close()
	case_key(KEY_SPACE)
	assert(issue.index==-1 and not issue.letter)
	case_key(KEY_SPACE)
	game.counter_view()
	assert(issue.index==-1 and not issue.letter)
	case_key(KEY_A,true)
	case_key(KEY_N)
	case_key(KEY_C)
	case_key(KEY_R)
	var room = letters.room
	assert(ui.page=="reading_room" and room.host<0)
	await capture("room-invite")
	case_key(KEY_3)
	assert(ui.page=="pass_trips" and ui.pass_key==5)
	case_key(KEY_ESCAPE)
	assert(ui.page=="reading_room" and root.gui_get_focus_owner().text.begins_with("3"))
	case_key(KEY_2)
	for i in 3:
		var key: int = [4,7,1][i]
		assert(ui.page=="pass_trips" and room.host==1 and ui.pass_key==key)
		assert(ui.sheet.get_child(-2).fares=={room.LINES[key]:[key]})
		press("Book both")
		press("Fill tender")
		assert(stories.pinned(ui)[7]==key)
		if i==0: await capture("room-train")
		press("Scenic ride")
		assert(game.moving and room.days.size()==i+1)
		game._process(46.)
		assert(s.save_game(path,1)==OK)
		var loaded = preload("res://service.gd").new()
		assert(loaded.try_restore(path)==1)
		var saved_room = loaded.register.proof.press.copy_61.room
		assert(saved_room.host==1 and saved_room.days==room.days)
		stories.resume(ui)
		if i==2:
			assert(ui.page=="pepper" and stories.pinned(ui).slice(0,3)==["Pepper’s Return Ticket",0,3])
			case_key(KEY_ESCAPE)
		assert(ui.page=="reading_room")
		case_key(KEY_3)
		assert(room.host==1 and ui.page=="reading_room")
		assert(game.paper_porch.host==1 and game.paper_porch.loads==[2,6,7][i])
		press("Visit the room")
		assert(game.at_porch() and ui.page=="")
		var lamp_player = game.paper_porch
		assert(lamp_player.score(letters)==[[1],[1,2],[1,2,0,4]][i])
		game.muted = true
		case_key(KEY_SPACE)
		assert(not lamp_player.tune)
		game.muted = false
		case_key(KEY_SPACE)
		assert(lamp_player.tune and game.porch_music.stream==lamp_player.tune)
		assert(lamp_player.tune.mix_rate==24000 and lamp_player.tune.stereo)
		assert(lamp_player.tune.get_length()==lamp_player.order.size()*3.75)
		for part in lamp_player.order.size():
			lamp_player.illuminate(part*3.75+.1)
			assert(lamp_player.material_override.get_shader_parameter("solo")==lamp_player.order[part])
		await create_timer(.24).timeout
		case_key(KEY_SPACE)
		assert(not lamp_player.tune and not game.porch_music.playing)
		assert(lamp_player.material_override.get_shader_parameter("solo")==-1)
		case_key(KEY_U)
		assert(ui.page=="reading_room")
		var prior: Mesh = game.paper_porch.mesh
		game.refresh()
		assert(game.paper_porch.mesh==prior)
		if i<2: press("Send")
	assert(not game.paper_porch.asleep and game.paper_porch.mesh.get_faces().size()/3==1520)
	var stored_angle: Array = game.view_book.slots[2]
	var current: Array = game.view_book.snapshot(game)
	game.view_book.slots[2] = [0,game.paper_porch.transform*game.paper_porch.NAP,0.,.144,1.08,-1]
	game.view_book.recall(2,game)
	assert(game.view_book.snapshot(game)==current)
	game.view_book.slots[2] = stored_angle
	await capture("room-open")
	case_key(KEY_P)
	assert(ui.page=="pepper" and room.bylines.is_empty())
	case_key(KEY_ESCAPE)
	assert(ui.page=="reading_room")
	press("Today")
	assert(ui.pass_key==4)
	press("Book both")
	press("Fill tender")
	var total: int = s.quote()
	press("Scenic ride")
	game._process(46.)
	assert(s.register.total(0)==total and s.register.entries[0].charges["Reading room"]==8)
	assert(room.today(letters,s.day)==7)
	assert(s.save_game(path,1)==OK)
	var reopened = preload("res://service.gd").new()
	assert(reopened.try_restore(path)==1 and reopened.register.entries[0].charges["Reading room"]==8)
	assert(reopened.register.proof.press.copy_61.room.bylines==[s.day-1])
	var saved_book = reopened.register.proof.press.copy_61
	saved_book.room.restore_serial(reopened,[])
	assert(saved_book.room.bylines==[s.day-1])
	assert(not room.wants_column(letters,s.day+2))
	assert(room.next_column(letters,s.day+2)==s.day+3)
	assert(stories.pinned(ui).slice(0,4)==["Pepper’s Return Ticket",1,3,"pepper"])
	for part in [2,3]:
		ui.open("reading_room")
		case_key(KEY_P)
		assert(ui.page=="pepper")
		press("Next installment")
		assert(ui.pass_key==room.today(letters,s.day))
		press("Book both")
		assert(stories.pinned(ui)[7]==room.today(letters,s.day))
		ui.close()
		stories.resume(ui)
		assert(ui.page=="pass_trips" and not ui.shelf_trip)
		press("Fill tender")
		press("Scenic ride")
		game._process(46.)
		assert(room.bylines.size()==part and room.bylines.back()==s.day-1)
	assert(not room.wants_column(letters,s.day))
	assert(s.save_game(path,1)==OK)
	var finished = preload("res://service.gd").new()
	assert(finished.try_restore(path)==1 and finished.register.proof.press.copy_61.room.bylines==room.bylines)
	ui.open("pepper")
	press("Visit Pepper")
	assert(game.at_pepper() and game.at_porch() and ui.page=="")
	case_key(KEY_ENTER)
	assert(not game.at_pepper() and game.at_porch())
	case_key(KEY_U)
	case_key(KEY_P)
	case_key(KEY_ESCAPE)
	assert(ui.page=="reading_room")
	DirAccess.remove_absolute(path)
	await check_porches(letters)
	await check_shelf(letters,path)

func check_porches(letters):
	var room = letters.room
	var old_days: Array = room.days
	var old_host: int = room.host
	var old_route: int = letters.route
	var views = game.view_book
	var saved_slots: Array = views.slots.duplicate(true)
	ui.close()
	ui.controls.hide()
	for site in 3:
		room.host = site
		for ordering in 6:
			letters.route = ordering
			var bits := 0
			for step in 3:
				room.days = old_days.slice(0,step+1)
				game.paper_porch.install(game.service.register.proof,game.evening)
				bits |= 1<<(room.ticket(letters,step)/3)
				assert(game.paper_porch.loads==bits)
				assert(game.paper_porch.material_override.get_shader_parameter("furnished")==bool(bits&2))
				assert(game.paper_porch.material_override.get_shader_parameter("lit")==bool(bits&4))
			var score: Array = game.paper_porch.score(letters)
			assert(score.slice(0,3)==[letters.ROUTES[ordering][1],letters.ROUTES[ordering][2],letters.ROUTES[ordering][0]])
			assert(score[3]==site+3)
		game.refresh()
		game.porch_view()
		var display = game.paper_porch
		assert(game.at_porch() and display.host==site)
		if site>0:
			var original: Array = views.slots.duplicate(true)
			views.recall(1,game)
			assert(game.porch_page())
			views.recall(2,game)
			assert(game.at_pepper())
			views.recall(0,game)
			assert(game.focus.is_equal_approx(display.aim()) and views.slots==original)
			game.porch_view()
		views.slots[0] = views.snapshot(game)
		assert(views.caption(views.slots[0]).begins_with("Reading room"))
		var bounds: AABB = display.mesh.get_aabb()
		assert(bounds.position.z>0 and bounds.end.z<1.12)
		assert(display.mesh.get_surface_count()==1 and display.asleep and display.mesh.get_faces().size()/3<3500)
		assert(display.visibility_range_end==23. and display.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		for i in 8:
			var pt: Vector3 = display.to_global(bounds.get_endpoint(i))
			var screen: Vector2 = game.camera.unproject_position(pt)
			assert(root.get_visible_rect().has_point(screen),"%d / %d   %s"%[site,i,screen])
		for night in 2:
			game.evening = float(night)
			game.lighting()
			assert(display.material_override.get_shader_parameter("dusk")==float(night))
			await capture("reading-%d-%d"%[site,night])
		game.pepper_view()
		assert(game.at_pepper())
		views.slots[2] = views.snapshot(game)
		assert(views.valid(views.slots[2]) and views.caption(views.slots[2]).begins_with("Pepper"))
		var arrays: Array = display.mesh.surface_get_arrays(0)
		var dog := 0
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			if arrays[Mesh.ARRAY_TEX_UV][i].x> -5.5: continue
			dog += 1
			var vertex: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			assert(vertex.y>=.5689 and vertex.z>.293 and vertex.y<.88)
			var point: Vector2 = game.camera.unproject_position(display.to_global(vertex))
			assert(root.get_visible_rect().has_point(point),"%d %s %s %s"%[site,vertex,point,root.get_visible_rect()])
		assert(dog>300)
		if site==1: await capture("pepper")
		case_key(KEY_ENTER)
		assert(game.at_porch() and not game.at_pepper())
		var printed := 0
		for idx in arrays[Mesh.ARRAY_INDEX]:
			if arrays[Mesh.ARRAY_TEX_UV][idx].x>=0.: printed += 1
		assert(printed==72)
		case_key(KEY_SPACE)
		var tune = display.tune
		case_key(KEY_ENTER)
		assert(game.at_porch() and game.porch_page() and tune and display.tune==tune)
		for side in [-1,1]:
			for edge in [-1,1]:
				var corner: Vector3 = display.to_global(display.PAGE+Vector3(.288*side,.352*edge,0))
				assert(root.get_visible_rect().has_point(game.camera.unproject_position(corner)))
		views.slots[1] = views.snapshot(game)
		assert(views.valid(views.slots[1]) and views.caption(views.slots[1]).begins_with("Posted edition"))
		var covered: bool = site==2 and root.get_visible_rect().size.aspect()<=16./9.+.00001
		assert((game.camera.cull_mask==display.PORCH_LAYER)==covered)
		if covered:
			game.yaw += .4
			game.update_view()
			assert(not game.room_mask)
			game.yaw = display.rotation.y
			game.update_view()
			game.evening = 0.
			game.lighting()
			assert(not game.room_mask)
			game.evening = 1.
			game.lighting()
			assert(game.room_mask)
		if site==1: await capture("porch-edition")
		if render and (selected.is_empty() or selected.has("porch-edition")):
			await measure_wall(display,site)
		var center: Vector2 = game.camera.unproject_position(display.print_aim())
		assert(display.hit(game.camera,center) and not display.hit(game.camera,Vector2.ZERO))
		for down in [true,false]:
			var click := InputEventMouseButton.new()
			click.position = center
			click.button_index = MOUSE_BUTTON_LEFT
			click.pressed = down
			game._unhandled_input(click)
		assert(game.at_porch() and not game.porch_page() and not game.room_mask)
		case_key(KEY_SPACE)
	case_key(KEY_SPACE)
	assert(game.paper_porch.tune)
	await create_timer(.24).timeout
	game.reset_view()
	game.update_view()
	assert(not game.paper_porch.tune and not game.porch_music.playing)
	views.restore(saved_slots)
	room.host = old_host
	letters.route = old_route
	room.days = old_days
	game.refresh()


# Compare all three settings. Only the Silver Bend page is isolated in play.
func measure_wall(display,site: int):
	var scale_before := Engine.time_scale
	Engine.time_scale = 0.
	var camera: Camera3D = game.camera
	var mask := camera.cull_mask
	if game.room_mask: camera.cull_mask = game.room_mask
	var report := PackedStringArray()
	var before: Image
	var baseline_calls := 0
	for isolated in [false,true]:
		if isolated:
			camera.cull_mask = display.PORCH_LAYER
		for frame in 4: await RenderingServer.frame_post_draw
		var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var faces := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var shadows := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		report.append("%d calls %d triangles %d shadows"%[calls,faces,shadows])
		var image := root.get_texture().get_image()
		if isolated:
			assert(calls<baseline_calls,"Expected fewer visible draws for room %d, got %d and %d"%[site,baseline_calls,calls])
			var identical := image.get_data()==before.get_data()
			report.append("same pixels %s"%str(identical))
			if site==2 and game.room_mask:
				assert(calls==1 and identical)
			assert(image.save_png("build/isolated-%d.png"%site)==OK)
		else:
			baseline_calls = calls
			before = image
			assert(image.save_png("build/complete-%d.png"%site)==OK)
	camera.cull_mask = mask
	Engine.time_scale = scale_before
	print("WALL ",site,"   "," / ".join(report))


func circuits(room,mask: int,town: int,left: int) -> int:
	if left==0: return int(town==room.host)
	var total := 0
	for dest in 3:
		var key := town*3+dest
		if dest==town or mask&(1<<key): continue
		var continuations := circuits(room,mask|(1<<key),dest,left-1)
		assert(room.can_finish(dest,mask|(1<<key),left-1)==(continuations>0))
		total += continuations
	return total

func check_shelf(letters,path: String):
	var s = game.service
	var room = letters.room
	for host in 3:
		var test = preload("res://reading_room.gd").new()
		test.host = host
		assert(circuits(test,0,host,6)==6)
	assert(room.host==1 and room.shelf.is_empty())
	var stories = ui.notes.stories
	assert(stories.pinned(ui).slice(0,4)==["The Traveling Shelf",0,6,"shelf"])
	var route := [3,1,5,6,2,7]
	ui.open("reading_room")
	case_key(KEY_B)
	assert(ui.page=="shelf")
	for i in route.size():
		var key: int = route[i]
		assert(room.accepts(key))
		if i==3:
			assert(not room.accepts(7))
			case_key(KEY_2)
			assert(ui.page=="shelf")
		case_key(KEY_1+key%3)
		assert(ui.page=="pass_trips" and ui.pass_key==key and ui.shelf_trip)
		assert(ui.sheet.get_child(-2).fares=={room.LINES[key]:[key]})
		if not i:
			case_key(KEY_ESCAPE)
			assert(ui.page=="shelf" and room.shelf.is_empty())
			case_key(KEY_1)
		press("Book both")
		assert(stories.pinned(ui).slice(6)==[room.LINES[key],key,true])
		ui.close()
		stories.resume(ui)
		assert(ui.page=="pass_trips" and ui.shelf_trip and ui.pass_key==key)
		press("Fill tender")
		assert(s.save_game(path,1)==OK)
		var pending = preload("res://service.gd").new()
		assert(pending.try_restore(path)==1 and pending.story_pin=="pass")
		var restored := {"s":pending,"branch_jobs":ui.branch_jobs}
		var trip: Array = stories.railway(restored)
		assert(trip.slice(6)==[room.LINES[key],key,true] and trip[4].begins_with("Ride "))
		if i==3:
			ui.close()
			ui.cover.show_cover()
			assert("The Traveling Shelf" in ui.cover.story_button.text)
			assert(trip[4] in ui.cover.message.text and "Day %d"%s.day in ui.cover.message.text)
			var pin: String = s.story_pin
			s.story_pin = ""
			ui.cover.update_story()
			assert(not ui.cover.story_button.visible and ui.cover.message.text==ui.cover.railway_detail)
			s.story_pin = pin
			ui.cover.update_story()
			await capture("resume-shelf")
			ui.cover.story_button.pressed.emit()
			assert(ui.page=="pass_trips" and ui.shelf_trip and ui.pass_key==key)
		var quote: int = s.quote()
		press("Scenic ride")
		assert(room.shelf.size()==i+1 and room.shelf.back()==[s.day-1,key])
		game._process(46.)
		assert(s.register.total(0)==quote)
		assert(game.paper_porch.volumes==route.slice(0,i+1))
		assert(game.paper_porch.mesh.get_surface_count()==1)
		assert(game.paper_porch.mesh.get_faces().size()/3==3448+84*(i+1))
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1 and copy.register.proof.press.copy_61.room.shelf==room.shelf)
		assert(stories.pinned(ui).slice(0,4)==["The Traveling Shelf",i+1,6,"shelf"])
		stories.resume(ui)
		assert(ui.page=="shelf")
	assert(room.lender()==room.host and not room.accepts(3))
	var bad = room.shelf.duplicate(true)
	bad[3][1] = 7
	var saved = room.shelf.duplicate(true)
	room.restore_shelf(s,bad)
	assert(room.shelf.is_empty())
	room.restore_shelf(s,saved)
	assert(room.shelf==saved)
	press("Visit the six books")
	assert(game.at_porch() and ui.page=="")
	case_key(KEY_R,true)
	assert(not game.paper_porch.tune)
	await capture("traveling-shelf")
	var display = game.paper_porch
	for i in route.size():
		var center := Vector3(display.FIRST_BOOK+display.BOOK_STEP*i,.68,.522)
		var pixel: Vector2 = game.camera.unproject_position(display.to_global(center))
		assert(display.pick_book(game.camera,pixel)==i)
		for down in [true,false]:
			var event := InputEventMouseButton.new()
			event.button_index = MOUSE_BUTTON_LEFT
			event.pressed = down
			event.position = pixel
			game._unhandled_input(event)
		assert(ui.page=="bookplate" and ui.volume==i)
		assert(room.EXCERPTS.has(route[i]) and room.EXCERPTS[route[i]].size()==2)
		if i==2: await capture("shelf-excerpt")
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and game.at_porch())
	case_key(KEY_B)
	assert(ui.page=="bookplate" and ui.volume==5)
	case_key(KEY_BRACKETRIGHT)
	assert(ui.volume==0)
	case_key(KEY_BRACKETLEFT)
	assert(ui.volume==5)
	case_key(KEY_3)
	assert(ui.volume==2)
	case_key(KEY_R)
	assert(display.playing_books and display.order==[2,0,3,4,1,5])
	assert(display.tune.stereo and display.tune.mix_rate==24000 and display.tune.get_length()==22.5)
	for i in 6:
		display.illuminate(i*3.75+.1)
		assert(display.material_override.get_shader_parameter("solo")==6+i)
	press("Close book")
	assert(display.playing_books)
	case_key(KEY_SPACE)
	assert(not display.playing_books and display.tune.get_length()==15.)
	case_key(KEY_R)
	assert(display.playing_books)
	case_key(KEY_R)
	assert(not display.tune and not game.porch_music.playing)
	assert(game.at_porch() and ui.page=="")
	game.reset_view()
	await check_keeps(room,path)
	DirAccess.remove_absolute(path)

func check_keeps(room,path: String):
	var s = ui.s
	var stories = ui.notes.stories
	var collections := {}
	for mask in 8:
		var bits := 0
		for step in 3:
			var choices: Array = room.return_options()
			assert(choices.size()==2)
			var key: int = choices[(mask>>step)&1]
			var volume: int = room.kept(key)
			assert(volume==room.reverse_fare(choices[1-((mask>>step)&1)]))
			assert(volume%3==key/3 and room.INSCRIPTIONS.has(volume))
			bits |= 1<<volume
			room.keeps.append([s.day+step,key])
		assert(room.return_options().is_empty())
		collections[bits] = true
		room.keeps.clear()
	assert(collections.size()==8)
	ui.open("shelf")
	case_key(KEY_K)
	for i in 3:
		assert(ui.page=="keeps")
		var key: int = room.return_options()[i%2]
		case_key(KEY_1+i%2)
		assert(ui.page=="pass_trips" and ui.shelf_trip and ui.pass_key==key)
		if i==0:
			case_key(KEY_ESCAPE)
			assert(ui.page=="keeps" and room.keeps.is_empty())
			case_key(KEY_1)
		press("Book both")
		press("Fill tender")
		assert(s.save_game(path,1)==OK)
		var pending = preload("res://service.gd").new()
		assert(pending.try_restore(path)==1)
		var ticket: Array = stories.railway({"s":pending,"branch_jobs":ui.branch_jobs})
		assert(ticket[0]=="One to Keep" and ticket.slice(6)==[room.LINES[key],key,true])
		ui.close()
		stories.resume(ui)
		var quote: int = s.quote()
		press("Scenic ride")
		assert(room.keeps.size()==i+1 and room.keeps.back()==[s.day-1,key])
		assert(room.dispatch_return==-1)
		game._process(46.)
		assert(s.register.total(0)==quote)
		assert(s.save_game(path,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(path)==1 and restored.register.proof.press.copy_61.room.keeps==room.keeps)
		stories.resume(ui)
		if i==2:
			assert(ui.page=="rail_school")
			case_key(KEY_ESCAPE)
	assert(ui.page=="keeps" and room.return_options().is_empty())
	var saved: Array = room.keeps.duplicate(true)
	var bad: Array = saved.duplicate(true)
	bad[1][1] = bad[0][1]
	room.restore_keeps(s,bad)
	assert(room.keeps.is_empty())
	room.restore_keeps(s,saved)
	assert(room.keeps==saved)
	case_key(KEY_ESCAPE)
	assert(ui.page=="shelf")
	case_key(KEY_K)
	press("Visit the six books")
	var display = game.paper_porch
	assert(game.at_porch() and display.mesh.get_surface_count()==1)
	assert(display.mesh.get_faces().size()/3==3448+84*6+24*3)
	var ribbons := 0
	for row in saved: ribbons |= 1<<room.kept(row[1])
	assert(display.marked==ribbons)
	var mesh: Mesh = display.mesh
	display.install(s.register.proof,game.evening)
	assert(display.mesh==mesh)
	await capture("keepers")
	case_key(KEY_Z)
	assert(game.at_bindings() and game.at_porch())
	await capture("bindings")
	var before: Image
	if render and (selected.is_empty() or selected.has("bindings")):
		var photo := root.get_texture().get_image()
		before = photo
		for j in 6:
			var y: float = .569+.61*display.book_height(display.volumes[j])
			var local := Vector3(display.FIRST_BOOK+display.BOOK_STEP*j,y,.528)
			var center := Vector2i(game.camera.unproject_position(display.to_global(local)))
			var light := 0.
			var dark := 1.
			for x in range(-12,13):
				for dy in range(-9,10):
					var value := photo.get_pixelv(center+Vector2i(x,dy)).get_luminance()
					light = maxf(light,value)
					dark = minf(dark,value)
			print("BINDING ",j+1," label contrast ",light-dark)
			assert(light-dark>.20)
	for i in 6:
		var point := Vector3(display.FIRST_BOOK+display.BOOK_STEP*i,.68,.522)
		var pixel: Vector2 = game.camera.unproject_position(display.to_global(point))
		assert(root.get_visible_rect().grow(-80).has_point(pixel))
		assert(display.pick_book(game.camera,pixel)==i)
		case_key(KEY_1+i)
		assert(ui.page=="bookplate" and ui.volume==i)
		case_key(KEY_ESCAPE)
		assert(game.at_bindings() and ui.page=="")
	case_key(KEY_ENTER)
	assert(game.at_porch() and not game.at_bindings())
	case_key(KEY_Z)
	case_key(KEY_Z)
	assert(game.at_porch() and not game.at_bindings())
	var chosen: int = display.volumes.find(room.kept(saved[0][1]))
	case_key(KEY_B)
	assert(ui.page=="bookplate" and ui.volume==5)
	case_key(KEY_1+chosen)
	assert(ui.page=="bookplate" and ui.volume==chosen)
	await capture("inscription")
	case_key(KEY_R,true)
	check_trio(display)
	case_key(KEY_ESCAPE)
	assert(display.trio)
	case_key(KEY_R)
	assert(display.playing_books and not display.trio)
	case_key(KEY_R,true)
	assert(display.trio and not display.playing_books)
	case_key(KEY_SPACE)
	assert(not display.trio and display.tune.get_length()==15.)
	case_key(KEY_SPACE)
	assert(not display.tune)
	ui.open("keeps")
	press("Play Three Ribbons")
	assert(game.at_bindings() and ui.page=="" and display.trio)
	display.illuminate(9.1)
	await capture("ribbon-coda")
	if render and selected.has("ribbon-coda") and selected.has("bindings"):
		var after := root.get_texture().get_image()
		assert(before!=null and before.get_size()==after.get_size())
		for j in 6:
			var local := Vector3(display.FIRST_BOOK+display.BOOK_STEP*j,.658,.522)
			var center := Vector2i(game.camera.unproject_position(display.to_global(local)))
			var total := 0.
			for x in range(-7,8):
				for dy in range(-7,8):
					var pt := center+Vector2i(x,dy)
					total += after.get_pixelv(pt).get_luminance()-before.get_pixelv(pt).get_luminance()
			print("RIBBON ",j+1," light gain ",total/225.)
			if j in display.order: assert(total/225.>.045)
			else: assert(absf(total/225.)<.04)
	case_key(KEY_R,true)
	assert(not display.tune and display.material_override.get_shader_parameter("solo")==-1)
	game.muted = true
	case_key(KEY_R,true)
	assert(not display.tune)
	game.muted = false
	await check_rail_school(room,path)

func check_rail_school(room,path: String):
	var s = ui.s
	var stories = ui.notes.stories
	var routes := 0
	var outcomes := {}
	for first in room.lesson_options():
		room.lessons = [[s.day,first]]
		assert(room.lesson_options().size()==2 and room.reverse_fare(first) not in room.lesson_options())
		for second in room.lesson_options():
			room.lessons.append([s.day+1,second])
			assert(room.lesson_options().size()==1)
			room.lessons.append([s.day+2,room.lesson_options()[0]])
			var mask := 0
			for town in 3:
				assert(room.arrival(town,true) and room.arrival(town,false))
				if room.arrival(town,true)<room.arrival(town,false): mask |= 1<<town
			assert(mask in range(1,7))
			outcomes[mask] = true
			routes += 1
			room.lessons.resize(1)
	room.lessons.clear()
	assert(routes==12 and outcomes.size()==6)
	game.reset_view()
	ui.open("keeps")
	case_key(KEY_S)
	assert(ui.page=="rail_school")
	await capture("school-routes")
	for i in 3:
		var key: int = room.lesson_options()[0]
		case_key(KEY_1)
		assert(ui.page=="pass_trips" and ui.pass_key==key and ui.shelf_trip)
		if i==0:
			case_key(KEY_ESCAPE)
			assert(ui.page=="rail_school" and room.lessons.is_empty())
			case_key(KEY_1)
		press("Book both")
		press("Fill tender")
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1)
		var pin: Array = stories.railway({"s":copy,"branch_jobs":ui.branch_jobs})
		assert(pin[0]=="School by Rail" and pin.slice(6)==[room.LINES[key],key,true])
		ui.close()
		stories.resume(ui)
		var quote: int = s.quote()
		press("Scenic ride")
		assert(room.lessons.size()==i+1 and room.lessons.back()==[s.day-1,key])
		game._process(46.)
		assert(s.register.total(0)==quote and room.dispatch_return==-1)
		assert(s.save_game(path,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(path)==1 and restored.register.proof.press.copy_61.room.lessons==room.lessons)
		stories.resume(ui)
		assert(ui.page=="rail_school")
	assert(room.lesson_options().is_empty())
	await capture("school-lessons")
	for site in 3:
		case_key(KEY_1+site)
		assert(ui.page=="" and game.homework_at()==site)
		var stand = game.homework[site]
		var mesh: Mesh = stand.mesh
		assert(stand.subject==[6,1,2][site])
		assert(stand.teacher_first==(room.arrival(site,true)<room.arrival(site,false)))
		assert(mesh.get_surface_count()==1 and mesh.get_faces().size()<=450*3)
		game.display_homework(room)
		assert(stand.mesh==mesh)
		await capture("homework-%d"%site)
	case_key(KEY_ENTER)
	assert(ui.page=="rail_school")
	var saved: Array = room.lessons.duplicate(true)
	var bad: Array = saved.duplicate(true)
	bad[1][1] = room.reverse_fare(bad[0][1])
	room.restore_lessons(s,bad)
	assert(room.lessons.is_empty())
	room.restore_lessons(s,saved)
	assert(room.lessons==saved)
	case_key(KEY_ESCAPE)
	assert(ui.page=="keeps")
	ui.close()
	await check_class_views(room)
	await check_picture_post(room,path)

func check_picture_post(room,path: String):
	var s = ui.s
	var post = room.post
	var stories = ui.notes.stories
	var seen := {}
	ui.open("rail_school")
	case_key(KEY_P)
	case_key(KEY_A)
	assert(ui.page=="picture_post" and root.gui_get_focus_owner()==ui.picture_choices[0])
	for i in 12:
		var key: int = post.today(room,s.day)
		var slip := ""
		if i>=6:
			assert(post.stage(s)==i%3 and post.fee(s)==6+2*(i%3))
			assert(post.order(s,key).contains(post.PUPILS[key/3]))
			slip = post.receipt(s,key)
			assert(slip.begins_with("The valley in print" if i<9 else "The lantern show"))
		var answer: int = room.SCHOOL_FARES.find(key)
		assert(answer>=0)
		if i<6:
			assert(not seen.has(key))
			seen[key] = true
		var original: Array = s.manifest.duplicate()
		case_key(KEY_1+(answer+1)%6)
		assert(ui.page=="picture_post" and not ui.picture_hint.is_empty() and s.manifest==original)
		assert(root.gui_get_focus_owner()==ui.picture_choices[(answer+1)%6])
		if i==0: await capture("picture-clue")
		if i==1:
			var clue: String = ui.picture_hint
			case_key(KEY_A)
			assert(ui.page=="post_album" and ui.post_leaf==0)
			case_key(KEY_2)
			assert(ui.post_leaf==0)
			press("Read pupil")
			assert(ui.post_reverse)
			case_key(KEY_ESCAPE)
			assert(ui.page=="picture_post" and ui.picture_hint==clue and root.gui_get_focus_owner()==ui.picture_choices[(answer+1)%6])
		case_key(KEY_1+answer)
		assert(ui.page=="pass_trips" and ui.pass_key==key and ui.shelf_trip)
		if i==0:
			case_key(KEY_ESCAPE)
			assert(ui.page=="picture_post" and ui.picture_hint.is_empty())
			case_key(KEY_1+answer)
		press("Book both")
		press("Fill tender")
		assert(s.save_game(path,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(path)==1 and copy.register.proof.press.copy_61.room.post.days==post.days)
		var pin: Array = stories.railway({"s":copy,"branch_jobs":ui.branch_jobs})
		if i>=6:
			assert(post.receipt(copy,key)==slip and copy.quote()==s.quote())
		assert(pin[0]=="The Picture Post" and pin.slice(6)==[room.LINES[key],key,true])
		ui.close()
		stories.resume(ui)
		var quote: int = s.quote()
		press("Scenic ride")
		game._process(46.)
		assert(s.register.total(0)==quote and room.dispatch_return==-1)
		assert(s.register.entries[0].charges.get("Picture Post",0)==(6+2*(i%3) if i>=6 else 0))
		if i>=6:
			if i%3==2: slip += "    •    F at a school desk to see the print."
			assert(slip in s.register.entries[0].notes)
			assert(post.prints==(3 if i==11 else (1 if i>=8 else 0)))
			var tampered: Dictionary = s.register.entries[0].duplicate(true)
			tampered.charges["Picture Post"] = 9
			assert(not s.register.valid(tampered,s.day))
			copy.day += 1
			assert(post.fee(copy)==6)
		assert(post.days.size()==mini(i+1,6))
		stories.resume(ui)
		assert(ui.page=="picture_post")
		if i==6: await capture("picture-daily")
	assert(seen.size()==6)
	var saved: Array = post.days.duplicate()
	var bad: Array = saved.duplicate()
	bad[2] = bad[1]
	post.restore(room,s,bad)
	assert(post.days.is_empty())
	post.restore(room,s,saved)
	assert(post.days==saved)
	var daily: int = post.today(room,s.day)
	for pair in 9:
		var receipt := {}
		s.pair_quote(pair/3,pair%3,receipt)
		assert(receipt.get("Picture Post",0)==(6 if pair==daily else 0))
	assert(s.save_game(path,1)==OK)
	var restored = preload("res://service.gd").new()
	assert(restored.try_restore(path)==1 and restored.register.entries[0].charges["Picture Post"]==10)
	assert(post.fee(restored)==6 and post.project(restored)[0]=="The valley in print")
	var reloaded = restored.register.proof.press.copy_61.room
	var notes := {}
	press("Signed cards")
	assert(ui.page=="post_album" and ui.post_leaf==5 and not ui.post_reverse)
	case_key(KEY_BRACKETRIGHT)
	assert(ui.post_leaf==0)
	case_key(KEY_BRACKETLEFT)
	assert(ui.post_leaf==5)
	for i in 6:
		case_key(KEY_1+i)
		for back in [false,true]:
			assert(ui.post_leaf==i and ui.post_reverse==back and root.gui_get_focus_owner()==ui.post_flip)
			var note: String = post.note(room,i,back)
			assert(reloaded.post.note(reloaded,i,back)==note)
			notes[note] = true
			if i==4: await capture("card-pupil" if back else "card-signed")
			case_key(KEY_F)
	assert(notes.size()==12 and post.days==saved)
	assert(reloaded.post.prints==3)
	reloaded.post.restore_prints(restored,0)
	assert(reloaded.post.prints==3)
	restored.register.entries.clear()
	reloaded.post.restore_prints(restored,3)
	assert(reloaded.post.prints==3)
	reloaded.post.restore_prints(restored,7)
	assert(reloaded.post.prints==0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="picture_post")
	case_key(KEY_ESCAPE)
	assert(ui.page=="rail_school")
	case_key(KEY_3)
	var stand = game.homework[2]
	var original_mesh: Mesh = stand.mesh
	for n in [1,2,0]:
		case_key(KEY_F)
		assert(stand.sheet_id==n and stand.mesh==original_mesh)
		assert(game.homework[1].sheet_id==0)
		assert(not game.print_song)
		if n:
			await capture("class-print-%d"%n)
			var player = game.porch_music
			var prior: int = player.level
			player.level = 0
			case_key(KEY_SPACE)
			assert(not game.print_song)
			player.level = 1
			game.muted = true
			case_key(KEY_SPACE)
			assert(not game.print_song)
			game.muted = false
			case_key(KEY_SPACE)
			var phrase: AudioStreamWAV = game.print_song
			assert(phrase and phrase==player.stream and player.playing)
			assert(phrase.stereo and phrase.mix_rate==24000 and phrase.get_length()==(12. if n==1 else 16.5))
			assert(ui.instruction.text.contains("Space to stop"))
			case_key(KEY_SPACE)
			assert(not game.print_song and not player.playing)
			case_key(KEY_SPACE)
			assert(game.print_song)
			player.level = prior
	stand.turn(2)
	assert(stand.sheet_id==2)
	var saved_level: int = game.porch_music.level
	game.porch_music.level = 1
	case_key(KEY_SPACE)
	assert(game.print_song)
	case_key(KEY_2)
	assert(game.homework_at()==1 and not game.print_song and not game.porch_music.playing)
	game.porch_music.level = saved_level
	stand.turn(2)
	assert(stand.sheet_id==0)
	case_key(KEY_ENTER)
	ui.close()

func check_class_views(room):
	var views = game.view_book
	var original: Array = views.slots.duplicate(true)
	var host: int = room.host
	var collection: Array = room.keeps.duplicate(true)
	var records: Array = room.lessons.duplicate(true)
	var favorites := []
	for site in 3:
		game.homework_view(site)
		var saved: Array = views.snapshot(game)
		assert(views.valid(saved) and views.caption(saved).begins_with(views.DESKS[site]))
		favorites.append(saved)
	game.porch_view()
	game.inspect_bindings()
	var shelf: Array = views.snapshot(game)
	assert(views.valid(shelf) and views.caption(shelf).begins_with("Traveling Shelf"))
	var invalid := shelf.duplicate()
	invalid[4] = .59
	assert(not views.valid(invalid))
	invalid[4] = .61
	invalid[1] += Vector3(.01,0,0)
	assert(not views.valid(invalid))
	# A favorite from another railway must not take the player to an
	# empty field or change the angle while waiting for the deliveries.
	game.reset_view()
	game.update_view()
	var before: Array = views.snapshot(game)
	room.lessons = []
	var titles: Array = room.shelf
	room.shelf = []
	game.refresh()
	views.restore([shelf,favorites[0],favorites[1]])
	for i in 3:
		views.recall(i,game)
		assert(views.snapshot(game)==before)
	room.shelf = titles
	room.lessons = records
	# Exchange every selection for the other book from the same town.
	for row in room.keeps:
		row[1] = room.reverse_fare(room.kept(row[1]))
	for site in 3:
		room.host = site
		game.refresh()
		views.restore([shelf,favorites[site],favorites[(site+1)%3]])
		for i in 3:
			case_key(KEY_7+i)
			if not i:
				assert(game.at_bindings() and is_equal_approx(game.distance,.61))
				assert(absf(angle_difference(game.yaw,game.paper_porch.rotation.y+.146))<.0001)
				continue
			var town := (site+i-1)%3
			var stand = game.homework[town]
			assert(game.homework_at()==town and stand.subject==[3,7,5][town])
			assert(ui.instruction.text.begins_with(game.service.TOWNS[town]+" homework"))
			assert(views.slots[i]==favorites[town])
			var tag := "raised" if town==site else "ground"
			await capture("study-%s-%d"%[tag,town])
			var limited: bool = tag=="ground" and town==2 and ui.controls.visible and is_equal_approx(root.get_visible_rect().size.aspect(),16./9.)
			assert((game.camera.far==3.5)==limited)
			if render and selected.has("study-%s-%d"%[tag,town]):
				var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
				var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
				print("STUDY %s %d   %d calls %d primitives"%[tag,town,calls,triangles])
				if limited: await probe_study_depth(town)
			if limited:
				var full: float = game.valley_far
				game.yaw += .1
				game.update_view()
				assert(game.camera.far==full and game.valley_far==0.)
				case_key(KEY_7+i)
				assert(game.camera.far==3.5)
	views.restore(original)
	room.keeps = collection
	room.host = host
	game.reset_view()
	game.refresh()
	game.update_view()

func probe_study_depth(town: int):
	var camera: Camera3D = game.camera
	var original: float = game.valley_far
	var full_calls := 0
	var full_count := 0
	var speed := Engine.time_scale
	Engine.time_scale = 0.
	var before: Image
	for limit in [original,3.5]:
		camera.far = limit
		for frame in 4: await RenderingServer.frame_post_draw
		var calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var triangles := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var image := root.get_texture().get_image()
		if not before:
			before = image
			full_calls = calls
			full_count = triangles
		else:
			var delta := image.compute_image_metrics(before,false)
			print("STUDY depth %d   %d to %d calls   %d to %d primitives  max %.6f mean %.6f"%[town,full_calls,calls,full_count,triangles,delta.max,delta.mean])
			assert(calls<full_calls and triangles<full_count and delta.max<=2. and delta.mean<.001)
	camera.far = 3.5
	Engine.time_scale = speed

func check_trio(display):
	assert(display.trio and display.tune is AudioStreamSynchronized)
	assert(display.tune.stream_count==3 and display.tune.get_length()==12.)
	assert(display.order==[3,1,4])
	var mask := 0
	for i in 3:
		var stem: AudioStreamWAV = display.tune.get_sync_stream(i)
		var key: int = display.volumes[display.order[i]]
		assert(key%3==i and stem.resource_path=="res://audio/ribbon_%d.wav"%key)
		assert(stem.stereo and stem.mix_rate==24000 and stem.get_length()==12.)
		display.illuminate(3.*i+.1)
		assert(display.material_override.get_shader_parameter("solo")==6+display.order[i])
		mask |= 1<<display.order[i]
	display.illuminate(9.1)
	assert(display.material_override.get_shader_parameter("solo")==12+mask)

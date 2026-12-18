extends SceneTree

const Station = preload("res://station.tscn")

func _init():
	call_deferred("check")

func check():
	# Run real persistence only inside a fresh, isolated XDG directory.
	var profile := OS.get_environment("XDG_DATA_HOME")
	if not profile.contains("/build/launch-") or not OS.get_user_data_dir().begins_with(profile+"/") or FileAccess.file_exists("user://station.cfg"):
		quit(2)
		return
	var g = Station.instantiate()
	root.add_child(g)
	assert(g.persist and g.desk.cover.fresh and g.desk.page=="cover")
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_4
	g._unhandled_input(key)
	assert(not g.moving and g.service.day==1)
	g.desk.cover.settings("options")
	g.desk.settings(6)
	assert(g.muted and root.gui_get_focus_owner().text.begins_with("Sound"))
	g.desk.settings(5)
	assert(g.quality==2 and not FileAccess.file_exists(g.SAVE))
	key.keycode = KEY_ESCAPE
	g._unhandled_input(key)
	assert(g.desk.page=="cover" and g.desk.cover.column.visible)
	g.desk.cover.start_button.pressed.emit()
	assert("Passengers" in g.desk.instruction.text)
	g.desk.reserve(0,2)
	assert("Silver Bend" in g.desk.instruction.text)
	var digest := FileAccess.get_sha256(g.SAVE)
	assert(not digest.is_empty())
	g.free()
	g = Station.instantiate()
	root.add_child(g)
	assert(g.desk.page=="cover" and not g.desk.cover.fresh and g.muted and g.quality==2)
	g.desk.cover.settings("options")
	g.desk.settings(5)
	assert(g.quality==0 and FileAccess.get_sha256(g.SAVE)==digest)
	g.desk.cover.return_to_cover()
	g.desk.cover.enter_station()
	assert(g.service.manifest==[2,-1] and not g.party.visible)
	g.desk.reserve(1,2)
	g.desk.choose(2)
	g.desk.choose(3)
	assert(g.moving and g.service.stamps==[0,0,1])
	g.free()
	g = Station.instantiate()
	root.add_child(g)
	assert(g.quality==0 and g.muted and "Day 2" in g.desk.cover.message.text)
	assert(g.service.day==2 and not g.moving)
	g.service.level=4
	g.service.celebrated=false
	assert(g.store_progress())
	g.free()
	g = Station.instantiate()
	root.add_child(g)
	assert(g.desk.page=="cover")
	g.desk.cover.enter_station()
	assert(g.desk.page=="finale" and g.evening==1)
	g.desk.acknowledge()
	assert(g.service.celebrated and g.desk.page=="")
	# Close the app while the ninth issue is in transit. Its saved story
	# must populate the rack even though the arrival callback never ran.
	g.service.fair.unpack([[2,2,2],[true,true,true],[2,2,2],true])
	g.service.district.stage = [3,3,3]
	g.service.district.rides = 8
	g.service.district.printed = [7,7,3]
	g.build_shop(4)
	assert(g.service.donate(2,2) and g.service.select(1,1))
	g.service.serve(2)
	g.act(3)
	assert(g.moving and g.street.press.editions==[7,7,3])
	g.free()
	g = Station.instantiate()
	root.add_child(g)
	assert(g.street.press.editions==[7,7,7] and "9 of 9" in g.desk.cover.message.text)
	g.desk.cover.enter_station()
	g.press_view()
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 1.1
	g._unhandled_input(pinch)
	assert(g.distance<4.45)
	var orbit := InputEventMouseMotion.new()
	orbit.button_mask = MOUSE_BUTTON_MASK_LEFT
	orbit.relative = Vector2(4,0)
	g._unhandled_input(orbit)
	assert(g.street_mode and g.pitch<0.1)
	g.service.funds = g.service.MAIL_COST
	g.desk.build_mail()
	assert(g.service.mail_open and g.service.funds==0)
	g.desk.close()
	g.desk.reserve(0,0)
	g.desk.reserve(1,1)
	g.act(3)
	g._process(14.1)
	g.desk.reserve(0,1)
	g.desk.reserve(1,2)
	g.act(3)
	assert(g.moving and g.scenery.mail_level==1)
	g.free()
	g = Station.instantiate()
	root.add_child(g)
	assert(g.service.mail_town==2 and g.service.replies==2)
	assert(g.scenery.mail_level==2 and "1 of 3 replies" in g.desk.cover.message.text)
	print("Launch tests passed")
	quit()

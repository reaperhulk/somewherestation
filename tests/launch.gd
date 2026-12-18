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
	print("Launch tests passed")
	quit()

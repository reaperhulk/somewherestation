extends SceneTree

func _init():
	var s = preload("res://service.gd").new()
	assert(not s.improve())
	for trip in 10:
		assert(s.dispatch() == 0)
		for task in 3:
			assert(s.serve(task))
			assert(not s.serve(task))
		assert(s.dispatch() > 0)
		s.improve()
	assert(s.level == 4 and s.day == 11 and not s.improve())
	var slot := "user://test-station.cfg"
	assert(s.serve(2))
	assert(s.save_game(slot,2)==OK)
	assert(s.register.entries.size()==7 and s.register.entries[0].day==10)
	assert(s.register.entries[-1].day==4)
	var records: Array = s.register.entries.duplicate(true)
	var saved_funds = s.funds
	s = preload("res://service.gd").new()
	assert(s.restore(slot)==2)
	assert(s.day==11 and s.level==4 and s.funds==saved_funds and s.done==4)
	assert(s.save_game(slot,0)==OK)
	assert(s.restore(slot)==0)
	assert(s.register.entries==records)
	var data := ConfigFile.new()
	assert(data.load(slot)==OK)
	var invalid: Dictionary = records[0].duplicate(true)
	invalid.pair = [1,3]
	data.set_value("station","register",[false,invalid,records[1],records[1],records[0],records[2]])
	assert(data.save(slot)==OK and s.restore(slot)==0)
	assert(s.register.entries==[records[1],records[2]] and s.funds==saved_funds)
	data.erase_section_key("station","register")
	assert(data.save(slot)==OK and s.restore(slot)==0 and s.register.entries.is_empty())
	assert(s.dispatch()==0 and s.register.entries.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	print("Service tests passed")
	quit()

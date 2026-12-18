extends SceneTree
const Service = preload("res://service.gd")
const SLOT = "user://campaign-test.cfg"

func _init():
	var mixed = Service.new()
	assert(mixed.select(0,1) and mixed.select(1,2))
	assert(mixed.quote()==27)
	assert(mixed.dispatch()==0 and mixed.serve(2))
	assert(mixed.dispatch()==27 and mixed.stamps==[0,0,0])
	assert(mixed.improve())
	mixed.funds = 500
	assert(not mixed.improve())
	var s = Service.new()
	for trip in 9:
		var town := trip%3
		assert(s.select(0,(town+1)%3) and s.select(0,town))
		assert(s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.manifest==[town,-1])
		assert(s.select(1,town) and s.serve(2))
		var expected: int = s.quote()
		assert(s.dispatch()==expected and s.done==0)
		assert(s.stamps[town]==1+trip/3)
		s.improve()
	assert(s.level==4 and s.day==10 and not s.celebrated)
	s.celebrated = true
	assert(s.save_game(SLOT,1)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.celebrated and s.stamps==[3,3,3])
	for task in 3:
		assert(s.serve(task))
	assert(s.dispatch()>0 and s.day==11)
	var legacy := ConfigFile.new()
	legacy.set_value("station","service",[6,41,2,5,0])
	assert(legacy.save(SLOT)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==0 and s.stamps==[1,1,1] and s.manifest==[2,-1])
	assert(s.serve(1) and s.dispatch()>0)
	legacy.set_value("station","manifest",[3,-1])
	assert(legacy.save(SLOT)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.day==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	print("Campaign tests passed")
	quit()

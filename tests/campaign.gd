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
	assert(fair_routes())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	print("Campaign tests passed")
	quit()

func fair_routes() -> bool:
	var short = Service.new()
	short.level = 4
	short.celebrated = true
	short.fair.loads[0] = 2
	short.funds = 69
	assert(not short.build_venue(0) and short.funds==69)
	short.funds += 1
	assert(short.build_venue(0) and short.funds==0)
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		var s = Service.new()
		s.level = 4
		s.funds = 6
		s.celebrated = true
		s.stamps = [3,3,3]
		assert(not s.build_venue(order[0]))
		for trip in 8:
			var stage := int(trip/2)
			var people: int = order[(stage+2)%3]
			var freight: int = order[stage%3]
			assert(s.select(0,people))
			assert(s.save_game(SLOT,0)==OK)
			var saved = s.fair.pack()
			s = Service.new()
			assert(s.restore(SLOT)==0 and s.fair.pack()==saved)
			assert(s.manifest==[people,-1])
			assert(s.select(1,freight))
			if s.fair.built[2]:
				assert(s.done==7)
			else:
				assert(s.serve(2))
			assert(s.dispatch()>0)
			assert(s.stamps==[3,3,3])
			if stage>0:
				assert(s.fair.guests[people]==1+trip%2)
			if stage<3 and trip%2:
				var before := [s.fare(0,0),s.fare(1,0)]
				assert(s.build_venue(freight))
				assert(not s.build_venue(freight))
				for kind in 2:
					assert(s.fare(kind,0)==before[kind]+(6 if kind==freight else 0))
		assert(s.fair.ready())
		s.fair.opened = true
		assert(s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.fair.opened)
		assert(s.select(0,1) and s.select(1,2) and s.dispatch()>0)
		assert(s.fair.guests==[2,2,2] and s.fair.loads==[2,2,2])
	return true

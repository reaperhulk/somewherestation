extends "res://tests/school_stage.gd"

func counts() -> Array:
	var gate = game.headgate
	var totals := []
	for level in [2,1,0,2]:
		gate.toys.detail(gate,level>0,level==2)
		var tris := 0
		for batch in gate.batches.values():
			var n: int = batch.visible_instance_count
			tris += (batch.instance_count if n<0 else n)*batch.mesh.get_faces().size()/3
		totals.append(tris)
	assert(totals[0]==totals[3])
	return [gate.batches.size(),totals[0],totals[1],totals[2]]

func run():
	await setup_stage()
	ui.close()
	var m = ui.s.council.markets
	# Composite exhibition to check every toy against both edges of
	# every cargo. Real railways have schools in at most two towns.
	m.best = [9,9,9,9,9,9]
	m.books = 63
	m.requests = [0,1,2,2,1,0]
	m.pals.earned = 238
	game.refresh()
	var before := counts()
	assert(not game.headgate.toys.gifts)
	m.pals.replies = 238
	game.refresh()
	var after := counts()
	print("Garden batches and near/middle/far triangles ",before," -> ",after)
	assert(before[0]==after[0] and before[1]<after[1] and before[3]==after[3])
	# The existing stamp is three little boards per answered envelope.
	assert(after[2]-before[2]==12*3*12 and after[1]>after[2])
	var train = game.headgate.toys
	train.visit(ui,0)
	var seen := []
	for i in 6:
		case_key(KEY_1+i)
		assert(train.gifts[i].size()==2)
		if i in [2,3,5]: await shot("presents-"+str(i))
		for id in train.gifts[i]:
			tap_toy(train.stand(i,id)+Vector3.UP*.052)
			assert(train.gift==id and train.inspecting(game) and game.at_garden())
			if not id in seen:
				seen.append(id)
				await shot("present-"+str(id))
			case_key(KEY_ENTER)
			assert(ui.page=="market_story")
			if id==7 and i==2: await shot("present-story")
			case_key(KEY_ESCAPE)
			assert(train.inspecting(game) and not ui.page)
			case_key(KEY_ESCAPE)
			assert(not train.inspecting(game) and train.selected==i)
	assert(seen.size()==6)
	case_key(KEY_G)
	var first: int = train.gift
	for n in 6: case_key(KEY_RIGHT)
	assert(first>=0 and train.gift==first)
	case_key(KEY_R)
	assert(train.reading and ui.page=="market_story")
	ui.close()
	if render:
		for frame in 4: await RenderingServer.frame_post_draw
	DirAccess.remove_absolute(slot)
	game.free()
	await process_frame
	print("School gifts tests passed")
	quit()

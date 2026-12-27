extends "res://tests/home_guide.gd"

func verify():
	var p = preload("res://works_plan.gd").new()
	var d = p.deliveries
	var checks := 0
	var blocked := 0
	var revised := 0
	for home in 3:
		for mask in 64:
			var c = preload("res://valley_council.gd").new()
			p.base = home
			c.home = home
			p.draft = []
			for i in 6:
				p.draft.append((home+1+((mask>>i)&1))%3)
				if i%2: p.draft.append(home)
			c.built = p.draft.slice(0,1+mask%8)
			d.order = c.built.front()
			c.orders.sent[d.order].resize(c.built.count(d.order)-1)
			c.orders.sent[d.order].fill(home)
			for spent in [false,true]:
				d.spend = spent
				for target in 3:
					d.buyer = target
					d.compare(c,p)
					for row in d.rows:
						checks += 1
						var minimum := 7
						for edits in 64:
							var sites: Array = p.draft.duplicate()
							var changes := 0
							for i in 6:
								if edits&(1<<i):
									var index: int = p.SITES[i]
									if index<c.built.size():
										changes = 7
										break
									sites[index] = 3-home-sites[index]
									changes += 1
							if changes<minimum and d.possible(c,sites,row.source,target,d.order if spent else -1): minimum = changes
						assert(minimum==(row.plan.changed.size() if row.plan else 7))
						if not row.plan:
							blocked += 1
							continue
						var v = c.get_script().new()
						v.home = home
						v.built = row.plan.sites.duplicate()
						assert(v.built.slice(0,c.built.size())==c.built)
						if v.built!=p.draft: revised += 1
						v.orders.sent = c.orders.sent.duplicate(true)
						if spent: v.orders.sent[d.order].append(home)
						for town in 3: v.tour.linked[town] = v.orders.sent[town].size()
						for slot in row.slots:
							assert(slot.rank==v.orders.sent[slot.source].size() and slot.rank<v.built.count(slot.source))
							v.orders.sent[slot.source].append(target)
						if row.source<0: assert(v.orders.shared_depot(v,target))
						else: assert(v.orders.return_orders(v,row.source,target).size()==2)
	print("Delivery drafts ",checks," alternatives, ",blocked," unavailable, ",revised," revised")
	assert(checks==2688 and blocked>0 and revised>0)

func shot(name: String):
	await process_frame
	await process_frame
	fits()
	await capture(name)

func run():
	if not render: verify()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = ui.s
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	ui.chapter.enabled = true
	game.refresh()
	var c = s.council
	var p = ui.chapter.board.planner
	var d = p.deliveries
	ui.open("council")
	press("Red Bluff")
	case_key(KEY_H)
	press("Nine works")
	case_key(KEY_B)
	var original: Array = p.draft.duplicate()
	await shot("delivery-menu")
	case_key(KEY_D)
	assert(ui.page=="delivery_plan" and d.order==-1 and d.rows.size()==3)
	await shot("delivery-compare")
	case_key(KEY_2)
	assert(ui.page=="works_plan" and p.draft.count(1)==4 and p.service_edits==["6"])
	case_key(KEY_Z)
	assert(p.draft==original)
	case_key(KEY_ESCAPE)
	case_key(KEY_H)
	press("Confirm permanent home")
	ui.close()
	c.built = [1,2,0,1,2,0,1]
	c.focus = 2
	c.sites = original.duplicate()
	c.orders.sent[1] = [0,2]
	game.refresh()
	c.orders.offer(ui,1)
	await shot("delivery-risk")
	case_key(KEY_D)
	assert(d.buyer==0 and d.order==1 and not d.spend)
	assert(d.rows[0].plan and d.rows[1].plan and not d.rows[2].plan)
	await shot("delivery-hold")
	case_key(KEY_Q)
	assert(d.spend and not d.rows[0].plan and not d.rows[1].plan)
	await shot("delivery-spend")
	case_key(KEY_1)
	assert(ui.page=="delivery_plan")
	case_key(KEY_S)
	assert(d.buyer==1 and d.rows[0].plan)
	case_key(KEY_ESCAPE)
	assert(ui.page=="order_offer" and not game.driver and c.sites==original and c.orders.sent[1]==[0,2])
	case_key(KEY_D)
	case_key(KEY_2)
	assert(ui.page=="works_plan" and p.draft.count(1)==4 and c.sites==original)
	press("Save building order")
	assert(c.goal()==1 and c.sites==p.draft and c.orders.sent[1]==[0,2])
	assert(s.save_game(slot,1)==OK)
	var resume := Service.new()
	assert(resume.try_restore(slot)==1 and resume.council.sites==c.sites)
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Delivery plan tests passed")
	quit()

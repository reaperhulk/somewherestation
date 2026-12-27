extends "res://tests/home_guide.gd"

# Enumerate legal completions independently of the service planner.
# Spend two actual slots per recipient, never reusing a waybill.
func cheapest(c,p,book,mask: int) -> Dictionary:
	var result := {}
	for bits in 64:
		var sites: Array = p.draft.duplicate()
		var edits := 0
		for i in 6:
			if bits&(1<<i):
				var slot: int = p.SITES[i]
				sites[slot] = 3-p.base-sites[slot]
				edits += 1
		if sites.slice(0,c.built.size())!=c.built: continue
		var left := []
		var supplier := -1
		for town in 3:
			if sites.count(town)>3: supplier = town
			left.append(sites.count(town)-c.orders.sent[town].size())
		if book.spend: left[book.order] -= 1
		for target in 3:
			if not mask&(1<<target): continue
			if supplier==target:
				left[target] = -1
				break
			for i in 2:
				left[supplier if supplier>=0 else (target+i+1)%3] -= 1
		if left.min()>=0: result[supplier] = mini(edits,result.get(supplier,7))
	return result

func check_invitations(c,p):
	var book = p.invitations
	book.order = p.deliveries.order
	book.spend = p.deliveries.spend
	for mask in range(1,8):
		book.guests = mask
		book.compare(c,p)
		var prices := cheapest(c,p,book,mask)
		for row in book.rows:
			assert(prices.get(row.hub,7)==(row.plan.changed.size() if row.plan else 7))
			if not row.plan: continue
			var v = c.get_script().new()
			v.home = p.base
			v.built = row.plan.sites.duplicate()
			assert(v.built.slice(0,c.built.size())==c.built)
			v.orders.sent = c.orders.sent.duplicate(true)
			if book.spend: v.orders.sent[book.order].append(p.base)
			# Consume every spare before the ninth opening. Then deliver
			# one distinct pair per invitation using actual freight slots.
			for town in 3:
				for extra in row.spare[town]: v.orders.sent[town].append((town+1)%3)
				v.tour.linked[town] = v.orders.sent[town].size()
			v.orders.Lists.restore(v,[mask,row.hub])
			assert(v.orders.guests==[mask,row.hub])
			for town in 3:
				assert(v.orders.Lists.due(v,v.orders.guests,town).size()==row.need[town])
			var earned := []
			for route in v.orders.Links.routes(v):
				if not mask&(1<<route.buyer): continue
				for slot in route.slots:
					assert(v.orders.sent[slot.source].size()<v.built.count(slot.source))
					assert(route.buyer in v.orders.Lists.due(v,v.orders.guests,slot.source))
					v.orders.sent[slot.source].append(route.buyer)
				var job: int = v.coach.works.index(v,route.buyer)
				assert(v.coach.works.unlocked(v,job))
				earned.append(v.coach.TITLES[job])
			assert(row.titles==earned)
			for town in 3: assert(not v.orders.Lists.advice(v,town))
			for town in 3: assert(v.orders.sent[town].size()==v.built.count(town))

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
				check_invitations(c,p)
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
	var book = p.invitations
	case_key(KEY_P)
	assert(ui.page=="invitation_plan" and book.guests==7)
	assert(book.rows[0].spare==[1,1,1] and not book.rows[1].plan)
	await shot("invitation-three")
	case_key(KEY_S)
	assert(book.guests==5 and book.rows[1].need==[0,4,0])
	await shot("invitation-pair")
	case_key(KEY_2)
	assert(ui.page=="works_plan" and p.draft.count(1)==4 and p.guests==[5,1])
	await shot("guest-draft")
	case_key(KEY_P)
	case_key(KEY_X)
	assert(not p.guests)
	case_key(KEY_Z)
	assert(p.guests==[5,1])
	case_key(KEY_Z)
	assert(not p.guests)
	assert(p.draft==original)
	case_key(KEY_D)
	assert(ui.page=="delivery_plan" and d.order==-1 and d.rows.size()==3)
	await shot("delivery-compare")
	case_key(KEY_2)
	assert(ui.page=="works_plan" and p.draft.count(1)==4 and p.service_edits==["6"])
	case_key(KEY_Z)
	assert(p.draft==original)
	case_key(KEY_P)
	case_key(KEY_1)
	assert(p.guests==[7,-1])
	press("Keep for practice")
	case_key(KEY_H)
	press("Confirm permanent home")
	assert(c.orders.guests==[7,-1])
	ui.open("work_orders")
	case_key(KEY_X)
	assert(not c.orders.guests)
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
	case_key(KEY_P)
	assert(book.guests==1 and book.rows[0].plan and book.rows[1].plan)
	case_key(KEY_D)
	assert(book.guests==5 and not book.rows[0].plan and not book.rows[1].plan)
	assert(book.fallback==1)
	await shot("invitation-short")
	case_key(KEY_R)
	assert(book.guests==1 and book.fallback==0 and c.sites==original)
	case_key(KEY_Q)
	assert(book.spend and not book.rows[0].plan and not book.rows[1].plan)
	case_key(KEY_ESCAPE)
	assert(ui.page=="delivery_plan" and not d.spend and c.sites==original)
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
	assert(not resume.council.orders.guests)
	ui.close()
	p.begin(ui)
	case_key(KEY_P)
	case_key(KEY_D)
	case_key(KEY_2)
	assert(p.guests==[1,1])
	press("Save building order")
	assert(c.orders.guests==[1,1])
	assert(s.save_game(slot,1)==OK)
	resume = Service.new()
	assert(resume.try_restore(slot)==1)
	var saved = resume.council
	assert(saved.orders.guests==[1,1])
	var lists = c.orders.Lists
	assert("Hold 2 until work nine" in lists.advice(saved,1))
	assert("Night supper" in lists.advice(saved,1))
	ui.open("work_orders")
	await shot("guest-hold")
	c.orders.offer(ui,1)
	await shot("guest-offer")
	ui.close()
	c.stock = [35,35,35]
	assert(c.invest(s,1))
	assert(c.invest(s,0,solve(0,1)))
	c.tour.prepare(c)
	assert(lists.due(c,c.orders.guests,1)==[0,0])
	assert(s.save_game(slot,1)==OK)
	resume = Service.new()
	assert(resume.try_restore(slot)==1)
	assert(resume.council.orders.guests==[1,1] and not resume.council.sites)
	assert(lists.due(resume.council,resume.council.orders.guests,1)==[0,0])
	assert("Red Bluff ×2" in lists.advice(c,1))
	ui.open("work_orders")
	await shot("guest-buyers")
	c.orders.offer(ui,1)
	assert("★" in ui.sheet.get_node("Buyer0").text)
	assert("Risks guest list" in ui.sheet.get_node("Buyer2").text)
	await shot("guest-risk")
	c.orders.sent[1].append(0)
	assert(lists.due(c,c.orders.guests,1)==[0])
	c.orders.sent[1].append(0)
	assert(not lists.advice(c,1) and c.coach.works.unlocked(c,13))
	ui.open("work_orders")
	case_key(KEY_X)
	assert(not c.orders.guests)
	for bad in [null,[],[0,-1],[5,0],[2,1],[7,2],["x",-1],[1,8]]:
		lists.restore(c,bad)
		assert(not c.orders.guests)
	game.free()
	if render:
		for frame in 36: await RenderingServer.frame_post_draw
	await process_frame
	print("Delivery plan tests passed")
	quit()

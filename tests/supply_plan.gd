extends "res://tests/home_guide.gd"

const Supply = preload("res://supply_plan.gd")

func sweep():
	var checked := 0
	var faster := 0
	var peak := 0
	var c := preload("res://valley_council.gd").new()
	for home in 3:
		c.home = home
		for mask in 64:
			var order := []
			for k in 6:
				order.append((home+1+((mask>>k)&1))%3)
				if k%2: order.append(home)
			for locked in 9:
				c.built = order.slice(0,locked)
				for town in [(home+1)%3,(home+2)%3]:
					for first in [locked,3*(locked/3+1)]:
						# Putting all remaining supplier works first gives an
						# independent upper bound, even with a late contract.
						var greedy := order.duplicate()
						var left := order.count(town)-c.built.count(town)
						var live := c.built.duplicate()
						var expected := 0
						for i in range(locked,9):
							if i>=first:
								expected += c.Contract.rate(c,town)
							if i%3!=2:
								greedy[i] = town if left>0 else 3-home-town
								left -= 1
							c.built.append(greedy[i])
						c.built = live
						var result := Supply.improve(order,home,town,locked,first)
						var value: int = Supply.timeline(result,town,first)[0]
						assert(value==expected and result.count(town)==order.count(town))
						assert(result.slice(0,locked)==live)
						var gain: int = value-Supply.timeline(order,town,first)[0]
						assert(gain>=0 and (gain or result==order))
						if gain: faster += 1
						peak = maxi(peak,gain)
						checked += 1
	print("Supply plan ",checked," comparisons, ",faster," improved, up to ",peak," extra units")
	assert(faster>0 and checked==6912)

func run():
	if not render: sweep()
	game = preload("res://station.tscn").instantiate()
	game.service = opening()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	ui.chapter.enabled = true
	var s = ui.s
	var c = s.council
	s.celebrated = true
	s.fair.opened = true
	game.build_shop(4)
	game.refresh()
	var p = ui.chapter.board.planner
	var f = p.supply
	ui.open("council")
	press("Red Bluff")
	press("Nine works")
	case_key(KEY_B)
	var before: Array = p.draft.duplicate()
	await capture("supplier-entry")
	fits()
	case_key(KEY_G)
	assert(ui.page=="supply_plan" and before==f.order)
	assert(root.gui_get_focus_owner().text.begins_with("Return"))
	await capture("supplier-even")
	fits()
	case_key(KEY_R)
	assert(f.order!=before and p.draft==before and f.order.count(2)==3)
	await capture("supplier-first")
	fits()
	case_key(KEY_Z)
	assert(f.order==before)
	case_key(KEY_1)
	assert(f.order.count(2)==4)
	case_key(KEY_ESCAPE)
	assert(ui.page=="works_plan" and p.draft==before)
	press("G    Supplies")
	case_key(KEY_L)
	case_key(KEY_ENTER)
	assert(ui.page=="works_plan" and p.draft!=before and p.service_edits)
	case_key(KEY_Z)
	assert(p.draft==before and c.home<0)
	case_key(KEY_ESCAPE)
	assert(c.found(s,0))
	c.built = before.slice(0,4)
	c.Contract.restore(c,[0,1,1])
	c.prioritize(before[4])
	c.restore_sites(before)
	ui.open("council")
	press("Edit nine works")
	case_key(KEY_G)
	assert(Supply.earliest(c,2)==6 and Supply.earliest(c,1)==4)
	case_key(KEY_1)
	assert(f.order==before and not f.undo)
	case_key(KEY_4)
	assert(f.order[4]!=before[4] and c.sites==before)
	await capture("supplier-locked")
	fits()
	press("Return    Keep")
	assert(p.draft==f.order and c.sites==before)
	press("Save building order")
	assert(c.sites==f.order and c.contract_source==1)
	assert(s.save_game(slot,1)==OK)
	var copy := Service.new()
	assert(copy.try_restore(slot)==1 and copy.council.sites==c.sites and copy.council.contract_round==1)
	DirAccess.remove_absolute(slot)
	game.free()
	await create_timer(.3).timeout
	print("Supply plan tests passed")
	quit()

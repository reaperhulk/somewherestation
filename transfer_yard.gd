extends RefCounted

# A through service leaves a wagon from the far town. A different service
# calling here can take it, and leave its own wagon in the same movement.
var host := -1
var origin := -1
var candidate := -1

func price(c,town: int) -> int:
	return 180-20*c.built.count(town)

func buy(s,town: int) -> bool:
	var c = s.council
	if not s.celebrated or host>=0 or c.built.size() not in range(3,9) or town not in c.built: return false
	if s.funds<price(c,town): return false
	s.funds -= price(c,town)
	host = town
	return true

func restore(c,data):
	if c.built.size()<3 or not data is Array or data.size()!=2: return
	if not data[0] is int or data[0] not in c.built.slice(0,8): return
	host = data[0]
	if c.built.size()<9 and data[1] is int and data[1] in range(3) and data[1]!=host: origin = data[1]

func crew(c,line: int) -> bool:
	return host>=0 and line in range(3,6) and c.MASK[line]&(1<<host)

func collects(c,line: int) -> bool:
	return origin>=0 and (line==host or crew(c,line)) and not c.MASK[line]&(1<<origin)

func apply(c,line: int,cargo: Array):
	if collects(c,line): cargo[origin] += c.built.count(host)

func arrive(c,line: int,notes: Array):
	if host<0: return
	if collects(c,line):
		notes.append(c.NAMES[host]+" transfer    •    "+str(c.built.count(host))+" "+c.GOODS[origin]+" from "+c.NAMES[origin])
		origin = -1
	if crew(c,line): origin = c.MASK.find(c.MASK[line]^(1<<host))

func select(ui,town: int):
	candidate = town
	ui.open("transfer_yard")

func fund(ui):
	if buy(ui.s,candidate):
		ui.game.play_effect(preload("res://audio/bell.wav"))
		ui.game.store_progress()
		ui.game.refresh()
		select(ui,host)

# Compare the same future works on both railways. With no saved plan,
# keep the current priority and balance the remaining sites.
func forecast(c,town: int) -> Array:
	var p := preload("res://works_plan.gd").new()
	p.base = c.home
	p.draft = c.sites.duplicate()
	if not p.draft:
		p.draft = c.built.duplicate()
		p.draft.append(c.goal())
		p.fill(0)
	var v = p.forecast(c)
	var plain: int = v.tour.remaining([0,0])
	v.yard.host = town
	var revised := preload("res://closing_tour.gd").new()
	revised.linked = v.tour.linked.duplicate()
	revised.prepare(v)
	return [plain,revised.remaining([0,0])]

func inspect(ui):
	var g = ui.game
	ui.close()
	g.leave_porch()
	g.reset_view()
	g.focus = g.transfer_car.transform*Vector3(0,1.04,0)
	g.yaw = g.transfer_car.rotation.y+.32
	g.pitch = .53
	g.distance = 4.73*maxf(1.,1.68/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()

func page(ui):
	var c = ui.s.council
	ui.heading("Transfer yard    /    "+("Choose a junction" if host<0 else c.NAMES[host]))
	ui.sheet.add_theme_constant_override("separation",6)
	if host<0:
		ui.copy("Build one permanent yard before the ninth work opens. Each local work saves $20 on construction and adds one supply to each transfer.")
		ui.label(ui.sheet,"Treasury    $%d    •    Choose a town to compare routes"%ui.s.funds,17,ui.GREEN,true)
		var towns := HBoxContainer.new()
		ui.sheet.add_child(towns)
		for i in 3:
			var text: String = c.NAMES[i]+("    /    $%d"%price(c,i) if i in c.built else "    /    No works")
			var b = ui.button(towns,text,select.bind(ui,i),ui.RED if candidate==i else ui.INK)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.disabled = i not in c.built
	var town := host if host>=0 else candidate
	if town in c.built:
		var a := (town+1)%3
		var b := (town+2)%3
		var first: int = c.orders.corridor(c,town,a)
		var second: int = c.orders.corridor(c,town,b)
		var n: int = c.built.count(town)
		ui.copy("Alternate these two trains. Each leaves a wagon for the other. The "+c.NAMES[town]+" local can also take it. Other lines leave it waiting.")
		for pair in [[first,a],[second,b]]:
			ui.label(ui.sheet,"%s leaves %d %s from %s"%[c.NAMES[pair[0]],n,c.GOODS[pair[1]],c.NAMES[pair[1]]],17,ui.GREEN,true)
		ui.copy("The first two works each give a tour ticket. Spend one to move freight onto a different coach train when both call here. In winter, crews cover the first stop on both routes.")
		if host<0:
			var times := forecast(c,town)
			ui.label(ui.sheet,("Your plan" if c.sites else "Balanced forecast")+"    /    Best tour    %d trains without yard    •    %d here"%times,17,ui.GREEN,true)
			var cost := price(c,town)
			var bld = ui.button(ui.sheet,"Build permanently in "+c.NAMES[town]+"    /    $%d left"%(ui.s.funds-cost) if cost<=ui.s.funds else "Earn $%d more"%(cost-ui.s.funds),fund.bind(ui),ui.RED)
			bld.disabled = cost>ui.s.funds
		else:
			ui.label(ui.sheet,"Waiting    /    %d %s from %s"%[n,c.GOODS[origin],c.NAMES[origin]] if origin>=0 else "No wagon waiting    /    Start with either through train",17,ui.RED,true)
			if origin>=0 and ui.game.transfer_car:
				ui.button(ui.sheet,"Inspect wagon    /    W during the ride    •    Gold at the last stop earns +1",inspect.bind(ui),ui.INK)
			var tools := HBoxContainer.new()
			ui.sheet.add_child(tools)
			for line in [first,second,town]:
				var btt = ui.button(tools,c.NAMES[line]+("\nCollect wagon" if collects(c,line) else "\nLeave wagon" if line!=town else "\nLocal"),ui.chapter.board.choose.bind(ui,line),ui.RED if collects(c,line) else ui.GREEN)
				btt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the council",ui.open.bind("council"),ui.INK)

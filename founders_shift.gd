extends RefCounted

# A ticket belongs to one building interval. Only actual arrivals advance
# it, so a changed junction or an unrelated booking leaves the wagon waiting.
var school := preload("res://wagon_school.gd").new()
var shop := preload("res://company_store.gd").new()
var ticket := -1
var future := -1
var step := 0
var deck := preload("res://wagon_deck.gd").new()

# One entry per building interval. Clearing a ticket keeps its signed pass.
var passes := [-1,-1,-1,-1,-1,-1,-1]

func restore_passes(c,data):
	if c.built.size()<2 or not data is Array or data.size()!=7: return
	var towns := [c.built[0],c.home if c.built[0]==c.built[1] else c.built[1]]
	for i in 7:
		if not data[i] is int or data[i] not in towns: continue
		if i+2<c.built.size() or (i+2==c.built.size() and step==2):
			passes[i] = data[i]

func occasion(c) -> String:
	return "all six evenings" if c.built.size()==8 else c.markets.DAYS[c.built.size()+4]

func clear():
	shop.diverted = false
	deck.moves.clear()
	ticket = -1
	step = 0

func restore(c,data):
	if c.built.size() not in range(2,9) or not data is Array or data.size()!=3: return
	if not data.all(func(n): return n is int): return
	if data[0]!=c.built.size() or data[1] not in [0,1] or data[2] not in range(3): return
	ticket = data[1]
	step = data[2]

func run(c,sites: Array,choice: int) -> Array:
	var shop: int = sites[0]
	if shop==sites[1]: return [shop,c.orders.corridor(c,shop,(shop+1+choice)%3)]
	return [sites[choice],sites[1-choice]]

func load_for(c,sites: Array,choice: int) -> Array:
	var freight := [0,0,0]
	if sites[0]==sites[1]:
		var shop: int = sites[0]
		freight[(shop+2-choice)%3] = 1+sites.count(shop)
	else:
		freight[c.home] = 2
		freight[sites[choice]] = sites.count(sites[choice])
	for city in 3:
		if school.crews&(1<<city): freight[city] += 1
	return freight

func next(c) -> int:
	if ticket<0 or step>=2 or c.built.size() not in range(2,9): return -1
	if step==1 and shop.diverted: return shop.line(c,ticket)
	return run(c,c.built,ticket)[step]

func payload(c) -> Array:
	return ticket_load(c,ticket,shop.cost(c))

func ticket_load(c,i: int,charge: bool) -> Array:
	var load := load_for(c,c.built,i)
	if charge: load[shop.goods(c,i)] -= 1
	var prize := deck.reward()
	if prize>=0: load[prize] += 2
	return load

func apply(c,line: int,gain: Array):
	shop.apply(c,line,gain)
	if step!=1 or line!=next(c): return
	var extra := payload(c)
	for i in 3: gain[i] += extra[i]

func arrive(c,line: int,notes: Array):
	if next(c)!=line: return
	step += 1
	if step==1: notes.append("Founders’ wagon loaded    •    Take "+c.NAMES[next(c)]+" before building.")
	else:
		shop.arrive(c,notes)
		notes.append("Founders’ wagon delivered    •    +"+c.quantities(payload(c)))
		var t := deck.reward()
		if t>=0:
			passes[c.built.size()-2] = t
			notes.append("Packed deck    •    Includes 2 extra "+c.GOODS[t])
			notes.append("Founders’ Week    •    "+c.NAMES[t]+" trains may deliver first for "+occasion(c)+".")

func title(c) -> String:
	if c.built.size()==1: return "Compare shifts"
	if step==2: return "Shift done"
	if ticket<0: return "Guild shift" if c.built[0]==c.built[1] else "Co-op shift"
	return "Load" if step==0 else "Deliver"

func hint(c) -> String:
	if shop.diverted and shop.owner<0: return "Open the only store    •    Council → F → R to undo"
	if step==0: return "Load the founders’ wagon"
	return ("Packed wagon    •    +" if deck.reward()>=0 else "Council → F → P    •    Pack    /    +")+c.quantities(payload(c))

func select(ui,choice: int):
	var c = ui.s.council
	if ui.page!="founders_shift" or c.built.size() not in range(1,9) or choice not in [0,1]: return
	if c.built.size()==1:
		c.prioritize(c.options()[choice])
	else:
		if step!=0: return
		ticket = choice
	ui.game.store_progress()
	ui.open("council")

func key(ui,code: int):
	if code==KEY_ESCAPE: ui.open("council")
	elif code==KEY_G: school.open(ui)
	elif code==KEY_W: ui.game.wagon_visit.begin(ui)
	elif code==KEY_D: drive(ui)
	elif code==KEY_R: shop.toggle(ui)
	elif code==KEY_P and step==1: ui.open("wagon_deck")
	elif code in [KEY_1,KEY_2]: select(ui,code-KEY_1)
	elif code==KEY_X and ticket>=0 and not step:
		clear()
		ui.game.store_progress()
		ui.open("council")

func itinerary(c,sites: Array,i: int) -> String:
	var lines := run(c,sites,i)
	return c.NAMES[lines[0]]+" → "+c.NAMES[lines[1]]+"    •    +"+c.quantities(load_for(c,sites,i))

func after(c) -> String:
	var line := next(c)
	if line<0: return ""
	var gain: Array = c.yield_for(line)
	var need: Array = c.missing(c.goal())
	for i in 3: need[i] = maxi(0,need[i]-gain[i])
	if need.max(): return "Still needed after this train    •    "+c.quantities(need)
	return "After this train    •    "+c.name_for(c.goal())+" supplies ready"

func page(ui):
	var c = ui.s.council
	var sites: Array = c.built
	ui.sheet.add_theme_constant_override("separation",6)
	if sites.size()==1:
		ui.heading("The second work    /    Who shares the wagon?")
		ui.copy("Each new building from the second through the eighth funds one two-train shift. Pick a site to plan it. Building seals the agreement.")
		for i in 2:
			var town: int = c.options()[i]
			var pair := sites+[town]
			var name := "Guild" if town==sites[0] else "Co-op"
			ui.button(ui.sheet,"%d    Plan "%(i+1)+c.name_for(town)+" in "+c.NAMES[town]+"    /    "+name,select.bind(ui,i),ui.RED if town==c.goal() else ui.GREEN)
			ui.label(ui.sheet,"Trade    •    "+c.Bids.terms(pair),16,ui.INK,true)
			for j in 2: ui.label(ui.sheet,itinerary(c,pair,j),16,ui.GREEN)
			ui.label(ui.sheet,c.water.promise(pair)+"    /    Store on "+("a local" if town==sites[0] else "a home through line"),16,ui.INK,true)
	else:
		var guild: bool = sites[0]==sites[1]
		ui.heading(("Guild" if guild else "Co-op")+" shift    /    Work %d of 9"%(sites.size()+1))
		if guild: ui.copy("Load at "+c.NAMES[sites[0]]+". The through train brings supplies from the town it skips. Each work at the guild adds one unit.")
		else: ui.copy("Run both neighbors’ locals. The second brings two supplies from home and one for each work in the first town.")
		ui.label(ui.sheet,"Building    /    "+c.name_for(c.goal())+"    •    "+("Need "+c.quantities(c.missing(c.goal())) if c.missing(c.goal()).max() else "Supplies ready"),17,ui.INK,true)
		for i in 2:
			var label: String = ("Closed" if step else "Reserve") if ticket!=i else ["Reserved","Loaded","Delivered"][step]
			var text := "%d    "%(i+1)+label+"    /    "+itinerary(c,sites,i)
			if step and ticket==i and shop.diverted:
				text = label+"    /    "+c.NAMES[run(c,sites,i)[0]]+" → "+c.NAMES[shop.line(c,i)]+"    •    Store delivery"
			elif not step and shop.eligible(c,i):
				if shop.owner<0:
					text += "\nOptional store    /    "+shop.benefit(c,i)
					text += "\nWinter    /    "+shop.itinerary(c,shop.winter_slots(c,i))+" → back"
				else: text += "\nStore route available    /    "+c.NAMES[shop.line(c,i)]
			var b = ui.button(ui.sheet,text,select.bind(ui,i),ui.RED if ticket==i else ui.GREEN)
			b.disabled = step>0
		shop.page(ui,c)
		if step==2: ui.copy("The crew has finished this shift. Open the next work to fund another shift, through work eight.")
		else:
			var second: int = c.home if guild else sites[1]
			var prize_text: String = "Pack for +2 "+c.GOODS[sites[0]]+" or +2 "+c.GOODS[second]
			ui.copy(prize_text+" after loading. Detours keep the wagon. Building ends the shift.")
			if ticket>=0:
				var line := next(c)
				if step==1:
					var prize := deck.reward()
					var action: String = "Packed    •    +2 "+c.GOODS[prize] if prize>=0 else "Pack the wagon    •    %d of 5 loads    /    Earn 2 extra supplies"%deck.moves.size()
					ui.button(ui.sheet,"P    "+action,key.bind(ui,KEY_P),ui.GREEN)
				ui.label(ui.sheet,after(c),17,ui.GREEN,true)
				ui.button(ui.sheet,"D    Drive "+c.NAMES[line]+"    /    +"+c.quantities(c.yield_for(line)),drive.bind(ui),ui.RED)
				if not step: ui.button(ui.sheet,"X    Cancel reservation",key.bind(ui,KEY_X),ui.INK)
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if sites.size()>=2 and step<2 and not ui.s.done&3:
		ui.button(footer,"W    "+("Inspect load" if step else "Compare wagons"),key.bind(ui,KEY_W),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if school.town(c)>=0 and not ui.s.done&3:
		var city := school.town(c)
		var lesson: String = "Qualified" if school.crews&(1<<city) else "Train crew"
		ui.button(footer,"G    "+lesson+"    /    +1 "+c.Bids.SINGLE[city],key.bind(ui,KEY_G),ui.GREEN).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Esc    Back to council",ui.open.bind("council"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

func drive(ui):
	var line := next(ui.s.council)
	if line>=0 and ui.page=="founders_shift": ui.chapter.board.choose(ui,line)

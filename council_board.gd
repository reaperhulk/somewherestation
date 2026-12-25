extends RefCounted

var pending := -1
var job := preload("res://works_job.gd").new()

func found(ui,town: int):
	var c = ui.s.council
	if pending!=town:
		pending = town
		ui.open("council")
	elif c.found(ui.s,town):
		pending = -1
		ui.close()
		ui.game.store_progress()

func project(ui,town: int):
	var c = ui.s.council
	if town not in c.options(): return
	if c.goal()!=town:
		c.focus = town
		ui.game.store_progress()
		ui.open("council")
	elif c.needs_job(town):
		job.start(town,c.built.count(town)/2)
		ui.open("works_job")
	else: complete(ui)

func complete(ui):
	var c = ui.s.council
	var town: int = c.goal()
	if town<0 or not c.invest(ui.s,town,job): return
	ui.game.play_effect(preload("res://audio/bell.wav"))
	ui.game.build_shop(4)
	ui.close()
	ui.game.street_view()
	ui.game.focus = Vector3(ui.game.Model.SHOP_X[town]+.45,[3.12,3.44,4.74][town],-1.04)
	ui.game.distance = 5.4
	ui.game.pitch = .18
	ui.game.yaw = -.16
	ui.game.update_view()
	ui.game.store_progress()

func replay(ui):
	var c = ui.s.council
	if not c.finished(): return
	c.tour.restart()
	c.finale = 0
	c.report = "Return engagement"
	ui.game.store_progress()
	ui.open("council")

func timetable(ui,c):
	var t = c.tour
	t.prepare(c)
	ui.heading(c.ENDINGS[c.home])
	ui.copy("Guests ride in the order their works opened. Freight starts at "+c.NAMES[t.queues[1][0][1]]+", your leading supplier. Choose either highlighted stop. Each match adds $1 per paid train after the tour.")
	for kind in 2:
		var n: int = t.cursor[kind]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",5)
		ui.sheet.add_child(row)
		var label = ui.label(row,["Coach","Freight"][kind],17,ui.INK,true)
		label.custom_minimum_size.x = 82
		for i in 9:
			var call: Array = t.queues[kind][i]
			var panel = ui.panel(row,"e1c99c" if i<n else (ui.RED if i==n else ui.GREEN),6)
			var stop = ui.label(panel,"✓" if i<n else t.ABBR[call[0]],15,ui.INK if i<n else ui.CREAM)
			stop.custom_minimum_size.x = 62
			stop.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.tooltip_text = c.WORKS[call[1]][call[2]]+"   /   "+t.load_name(kind,i)
	ui.label(ui.sheet,"%d departures    •    %d shared    •    Best possible finish in %d more"%[t.runs.size(),t.cursor[0]+t.cursor[1]-t.runs.size(),t.remaining(t.cursor)],17,ui.GREEN,true)
	if t.options(t.cursor).size()==2:
		var tip = ui.button(ui.sheet,"Ask the dispatcher for a hint",show_advice.bind(ui),ui.INK)
		tip.name = "Advice"
	for line in t.choices(c):
		ui.button(ui.sheet,"Drive "+c.NAMES[line]+"    /    "+t.cargo(line)+"    •    "+t.hint(line),choose.bind(ui,line),ui.RED if line==t.next(t.cursor,0) else ui.GREEN)

func show_advice(ui):
	var c = ui.s.council
	var t = c.tour
	var line: int = t.recommended()
	var other: int = t.options(t.cursor).front()
	if other==line: other = t.options(t.cursor).back()
	var extra: int = 1+t.remaining(t.advance(t.cursor,other))-t.remaining(t.cursor)
	var tip = ui.sheet.get_node("Advice")
	tip.text = "Either train can still match the shortest route." if extra==0 else "Take "+c.NAMES[line]+" first to save one departure."
	tip.disabled = true

func page(ui):
	var s = ui.s
	var c = s.council
	ui.sheet.add_theme_constant_override("separation",7)
	if c.home<0:
		ui.heading("Where will your railway be based?")
		ui.copy("Two projects earn a town a seat. Your home is permanent. It determines how you gather supplies, which works you can build and the last journey of the campaign.")
		for i in 3:
			var title: String = s.TOWNS[i]+"    /    "+c.HOMES[i]
			if pending==i: title = "Confirm permanent home    /    "+s.TOWNS[i]
			elif not c.eligible(s,i): title += "    •    %d / 2 projects"%s.stamps[i]
			ui.button(ui.sheet,title,found.bind(ui,i),ui.RED if pending==i else ui.GREEN).disabled = not c.eligible(s,i)
			ui.copy(c.RULES[i])
		ui.button(ui.sheet,"Decide later",cancel.bind(ui),ui.INK)
		return
	if c.built.size()<9 or c.tour.legacy:
		ui.heading(c.HOMES[c.home]+"    /    "+s.TOWNS[c.home])
		ui.copy(c.RULES[c.home])
	ui.label(ui.sheet,c.power()+"    •    "+inventory(c) if c.built.size()<9 else "Nine works completed",17,ui.RED,true)
	if c.finished():
		ui.heading(c.ENDINGS[c.home])
		ui.copy(c.FINISH[c.home])
		ui.copy(c.tour.letter(c))
		ui.copy("Day %d    •    Nine works built    •    The railway remains open for town stories and excursions."%s.day)
		if c.tour.record:
			ui.copy("This tour took %d trains. Your record of %d shared runs earns +$%d per paid train. The shortest route takes %d departures."%[c.finale,c.tour.bonus(),c.tour.bonus(),c.tour.remaining([0,0])])
		ui.button(ui.sheet,"Run another tour    /    Keep your works and best bonus",replay.bind(ui),ui.RED)
	elif c.built.size()==9 and not c.tour.legacy:
		timetable(ui,c)
	elif c.built.size()==9:
		var stages := []
		for line in c.itinerary(): stages.append(c.NAMES[line])
		ui.copy(c.ENDINGS[c.home]+"    /    "+" → ".join(stages))
		line_button(ui,ui.sheet,c.itinerary()[c.finale])
	else:
		ui.copy("Build twice away, then once at home. Your opening order sets the guest list. Your biggest partner sends freight first.")
		for town in c.options():
			var n: int = c.built.count(town)
			var text: String = s.TOWNS[town]+"    /    "+c.name_for(town)
			var price: String = c.quantities(c.price(town))
			if c.goal()!=town: text = "Plan    •    "+text
			elif not c.missing(town).max() and s.celebrated and not c.needs_fair(s): text = (job.TITLES[town] if c.needs_job(town) else "Build")+"    •    "+text
			else: text = "Planned    •    "+text
			var reward: String = c.PERKS[n] if c.built.size()<8 else "Unlock "+c.ENDINGS[c.home]
			var pick: Button = ui.button(ui.sheet,text+"\n"+price+"    /    "+reward,project.bind(ui,town),ui.RED if c.goal()==town else ui.GREEN)
			pick.disabled = c.goal()==town and (c.missing(town).max()>0 or not s.celebrated or c.needs_fair(s))
		if not s.celebrated:
			ui.copy("Branch stops already fill your stores. The first night train opens construction and the six council services.")
		else:
			if not s.fair.opened:
				ui.button(ui.sheet,"Open the fair to start the second round" if c.needs_fair(s) else "Prepare the valley fair    /    Required after three works",ui.open.bind("town"),ui.RED if c.needs_fair(s) else ui.INK)
			for i in 2:
				var row := HBoxContainer.new()
				ui.sheet.add_child(row)
				for j in 3: line_button(ui,row,i*3+j)
	if c.built:
		var names := []
		for i in 3:
			names.append("%s  %d"%[s.TOWNS[i],c.built.count(i)])
		ui.button(ui.sheet,"Works ledger    /    "+"    •    ".join(names),ui.open.bind("works_ledger"),ui.INK)
	ui.button(ui.sheet,"Back to the railway",ui.close,ui.GREEN)

func ledger(ui):
	var c = ui.s.council
	ui.heading("The valley we built    /    %d of 9"%c.built.size())
	ui.sheet.add_theme_constant_override("separation",5)
	var counts := [0,0,0]
	for index in c.built.size():
		var town: int = c.built[index]
		var n: int = counts[town]
		ui.label(ui.sheet,c.WORKS[town][n]+"    •    "+ui.s.TOWNS[town]+"    /    "+(c.PERKS[n] if index<8 else c.ENDINGS[c.home]),17,ui.GREEN,true)
		ui.label(ui.sheet,c.STORY[town][n],15,ui.INK)
		counts[town] += 1
	ui.button(ui.sheet,"Back to the council",ui.open.bind("council"))

func cancel(ui):
	pending = -1
	ui.close()

func inventory(c) -> String:
	return ("%d iron    %d food    %d hand"%c.stock)+("" if c.stock[2]==1 else "s")

func line_button(ui,row,line: int):
	var c = ui.s.council
	var caption: String = c.NAMES[line]
	if c.built.size()<9: caption += "\n+"+c.quantities(c.yield_for(line))
	else: caption = "Drive    /    "+caption
	var b: Button = ui.button(row,caption,choose.bind(ui,line),ui.GREEN)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.custom_minimum_size.x = 243
	b.tooltip_text = cargo(ui.s,line)

func cargo(s,line: int) -> String:
	var key: int = s.council.pair_for(s,line)
	return s.request(0,key/3)+"  +  "+s.request(1,key%3)

func venue(s) -> int:
	for i in 3:
		if s.fair.can_build(i,s.funds): return i
	return -1

func action(ui):
	var s = ui.s
	if s.council.home<0: ui.open("council")
	elif venue(s)>=0: ui.build_venue(venue(s))
	elif not s.fair.opened and s.fair.ready(): ui.festival()
	elif s.council.needs_fair(s): ui.open("fair")
	else: ui.open("council")

func sync(ui):
	var s = ui.s
	var c = s.council
	var h = ui.chapter
	ui.left.text = "Chapter II    /    Valley council"
	ui.instruction.text = "The night train has arrived. Choose a permanent home for your railway."
	h.keys = [-1,-2]
	var captions := ["Choose your home\nCompare three ways to run the railway","Valley fair\nVisit the fair" if s.fair.opened else "Valley fair\nBuild venues and bring the guests"]
	if c.home>=0:
		ui.instruction.text = c.report
		ui.left.text = inventory(c)
		if c.home==2:
			h.band.show()
			h.band.text = "Company"
			if c.troupe.available(c):
				h.band.text = "Take stage" if c.troupe.cast.size()==3 else "Cast %d/3"%c.troupe.cast.size()
		h.keys = c.suggestions(s)
		if c.finished():
			h.keys = [-1,-3]
			captions = [c.ENDINGS[c.home]+"\nRead the last letter","Station desk\nContinue with local stories"]
			ui.left.text = "Nine works    /    Campaign complete"
		else:
			captions.clear()
			for line in h.keys:
				if c.built.size()==9 and not c.tour.legacy:
					var t = c.tour
					var kind := "Shared train" if h.keys.size()==1 else ("Coach" if line==t.next(t.cursor,0) else "Freight")
					captions.append("Drive "+c.NAMES[line]+"    /    "+kind+"\n"+t.cargo(line)+"\n"+t.hint(line))
					continue
				var gain: String = "+"+c.quantities(c.yield_for(line)) if c.built.size()<9 else c.ENDINGS[c.home]
				var tip: String = c.power() if c.built.size()<9 else "Leg %d of %d    •    Other trains keep your place"%[c.finale+1,c.itinerary().size()]
				if c.troupe.needs(c,line): tip = "Bring "+c.troupe.PEOPLE[line*2]+" and "+c.troupe.PEOPLE[line*2+1]+" aboard"
				if c.letters.request(c,line-3)>=0: tip = "Stop on gold for "+c.letters.TITLES[line-3].to_lower()
				captions.append("Drive "+c.NAMES[line]+"    /    "+gain+"\n"+cargo(s,line)+"\n"+tip)
			h.build_now.show()
			if venue(s)>=0: h.build_now.text = "Build "+s.fair.VENUES[venue(s)]+"    $70"
			elif not s.fair.opened and s.fair.ready(): h.build_now.text = "Open the valley fair"
			elif c.needs_fair(s): h.build_now.text = "Valley fair    /    %d of 6 guests"%(s.fair.guests[0]+s.fair.guests[1]+s.fair.guests[2])
			elif c.built.size()<9:
				h.build_now.text = "%d / 9    •    %s    /    %s"%[c.built.size(),c.name_for(c.goal()),c.quantities(c.missing(c.goal()))]
			elif not c.tour.legacy:
				ui.left.text = "Guests %d/9    •    Loads %d/9"%c.tour.cursor
				h.build_now.text = "Tour timetable"
			else: h.build_now.text = "Closing tour    /    %d of %d"%[c.finale,c.itinerary().size()]
	for i in 2:
		h.shunts[i].hide()
		h.trains[i].get_parent().visible = i<captions.size()
		if i<captions.size():
			h.trains[i].text = "%d    "%(i+1)+captions[i]
			h.trains[i].tooltip_text = captions[i]

func choose(ui,line: int):
	if line==-1: ui.open("council")
	elif line==-2: ui.open("fair")
	elif line==-3: ui.chapter.flip()
	else:
		var s = ui.s
		if not s.celebrated or s.done&3 or line not in range(6): return
		var key: int = s.council.pair_for(s,line)
		ui.chapter.depart(key)
		var cab = ui.game.driver
		# Set the promised points before departure. Settlement still
		# follows the actual route, including a manually changed switch.
		if cab and cab.junction: cab.choose(1 if line==0 else 2)

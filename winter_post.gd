extends VBoxContainer

# The freight plan includes every move. The passenger draft contains
# only occupied departures, including those shared with winter freight.
var ui
var c
var o
var w
var selected := 0
var offers := []
var senders := []
var buttons := []
var cache := {}
var message: Label

static func schedule(model,mask: int,memo: Dictionary) -> Dictionary:
	var outing = model.outings
	var yard = model.winter
	var pos: Array = outing.at
	var start: int = yard.ride_cost(model,pos,mask)
	if start<0: return {}
	var at: Array = yard.tracks
	var freight := []
	var rides := []
	var held := 0
	var free := 0
	var left := mask
	while at!=yard.goal:
		var hint: Array = yard.shared_hint(model,at,pos,memo,left)
		var line: int = hint[2]
		var seats: Array = outing.riders(model,pos,line)
		if hint[3]: held |= 1<<freight.size()
		if seats and not hint[3]:
			left &= ~outing.cards.stamp(model,outing,pos,line,seats)
			pos = outing.step(pos,seats)
			rides.append(line)
		elif line==model.plans.partner: free += 1
		freight.append(line)
		at = yard.step(at,line)
	var shared := rides.size()
	while pos!=outing.END:
		var line: int = outing.cards.solve(model,outing,pos,left)[1]
		var seats: Array = outing.riders(model,pos,line)
		left &= ~outing.cards.stamp(model,outing,pos,line,seats)
		pos = outing.step(pos,seats)
		rides.append(line)
	assert(not left and rides.size()==start)
	return {"mask":mask,"freight":freight,"held":held,"rides":rides,"shared":shared,"free":free,
		"days":freight.size()-free+rides.size()-shared,"extra":outing.history.size()+start-outing.target}

# Keep as many requested cards as possible at the fastest passenger
# pace, breaking ties by remaining service days.
static func compare(model,mask: int,memo: Dictionary) -> Array:
	var outing = model.outings
	var requested := schedule(model,mask,memo)
	if requested and requested.rides.size()==outing.distance(model,outing.at):
		return [requested,requested]
	var fastest := schedule(model,0,memo)
	for subset in range(1,mask):
		if subset&mask!=subset: continue
		var n: int = outing.cards.solve(model,outing,outing.at,subset)[0]
		if n!=fastest.rides.size(): continue
		var option := schedule(model,subset,memo)
		if not option or option.extra!=fastest.extra: continue
		if [-outing.cards.count(subset),option.days]<[-outing.cards.count(fastest.mask),fastest.days]:
			fastest = option
	return [fastest,requested]

func begin(desk):
	name = "WinterPost"
	ui = desk
	c = ui.s.council
	w = c.winter
	o = c.outings
	selected = o.cards.wanted
	ui.heading(w.TARGETS[w.job]+"    /    "+o.EVENTS[o.host])
	ui.copy("Choose postcards for the outing. Each adds $1 to future passenger bookings here. Both plans sort the wagons in the fewest ordinary moves.").custom_minimum_size.x = 820
	ui.sheet.add_child(self)
	for i in 3:
		var b = ui.button(self,"",key.bind(KEY_1+i),ui.GREEN)
		b.disabled = o.cards.mailed[o.host]&(1<<i)!=0
		senders.append(b)
	message = ui.label(self,"",16,ui.GREEN,true)
	for code in [KEY_G,KEY_M]:
		buttons.append(ui.button(self,"",key.bind(code),ui.GREEN if code==KEY_G else ui.RED))
	ui.copy("Choose a plan to replace the spring draft. Run freight first, then finish any remaining rides in the passenger timetable. Use J for free shunts, otherwise C. Other crews are excluded.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"4    Toggle all",key.bind(KEY_4),ui.INK)
	ui.button(row,"Esc    Back without changes",key.bind(KEY_ESCAPE),ui.INK).size_flags_horizontal = SIZE_EXPAND_FILL
	refresh()

func refresh():
	offers = compare(c,selected,cache)
	for i in 3:
		var site: int = o.cards.site(o.host,i)
		var label: String = "Mailed" if senders[i].disabled else ("Carry" if selected&(1<<i) else "Add")
		senders[i].text = "%d    %s    /    "%[i+1,label]+o.parties[site]+"    →    "+c.NAMES[3+i]+"    •    "+o.cards.SCENES[o.host][i]
	message.text = "%d freight moves    •    Gold in %d rides    •    %d already run"%[w.distances[w.tracks],o.target,o.history.size()]
	for i in 2:
		var option: Dictionary = offers[i]
		var button: Button = buttons[i]
		button.disabled = not option or (i==1 and offers[0].mask==selected)
		if not option:
			button.text = "These cards can’t travel together. Remove a request or try another outing."
			continue
		if button.disabled:
			button.text = "Shortest outing includes all selected cards" if selected else "Choose a card above to compare"
			continue
		var cards := []
		for j in 3:
			if option.mask&(1<<j): cards.append(str(j+1))
		var prize := ("Card " if cards.size()==1 else "Cards ")+", ".join(cards) if cards else "No new cards"
		var pace := "Gold" if not option.extra else "%d over gold"%option.extra
		button.text = ("M    All requests" if i else "G    Fewest rides")+"    /    "+prize+"    •    %d rides left    •    "%option.rides.size()+pace+"\n%d days left    •    %d shared    •    %d shunts    •    %d rides after freight"%[option.days,option.shared,option.free,option.rides.size()-option.shared]

func key(code: int):
	if ui.page!="winter_post" or w.plan or w.job<0 or o.host<0: return
	if code==KEY_ESCAPE:
		ui.open("winter")
	elif code in [KEY_G,KEY_M]:
		var i := int(code==KEY_M)
		if buttons[i].disabled: return
		var option: Dictionary = offers[i]
		w.plan = option.freight.duplicate()
		w.held = option.held
		o.plan.steps = option.rides.duplicate()
		o.plan.hint = -1
		o.cards.wanted = option.mask
		ui.game.store_progress()
		ui.game.refresh()
		ui.open("winter")
	elif code in [KEY_1,KEY_2,KEY_3,KEY_4]:
		var free: int = 7^o.cards.mailed[o.host]
		if code==KEY_4: selected = 0 if selected==free else free
		else: selected ^= free&(1<<(code-KEY_1))
		refresh()

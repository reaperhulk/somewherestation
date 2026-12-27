extends VBoxContainer

# The last winter delivery determines one-way track. The first water
# delivery and spring host determine departures from the depot.
var winters := []
var offices := []
var meters := []
var winter := 0
var office := 0
var host := -1
var trial
var prices := []
var cache := {}
var top: float

func prepare(c,town: int):
	host = town
	var w = c.winter
	if w.supplied.size()==3:
		winters = [w.supplied.back()]
	else:
		for i in 3:
			if i not in w.supplied and (i!=w.job or w.supplied.size()==2): winters.append(i)
	var m = c.mail
	offices = [m.delivered.front()] if m.delivered else [m.job] if m.job>=0 else [host,(host+1)%3,(host+2)%3]
	var water = c.water
	meters = [water.served.front()] if water.served else [water.job] if water.job>=0 else [0,1,2]
	trial = c.get_script().new()
	trial.home = c.home
	trial.built = c.built.duplicate()
	trial.outings.sponsor = c.outings.sponsor if c.outings.sponsor>=0 else host
	trial.outings.panels = c.outings.panels
	trial.outings.signers = c.outings.signers.duplicate()
	trial.outings.cards.mailed = c.outings.cards.mailed.duplicate()
	trial.shift.school.crews = c.shift.school.crews
	c.mail.copy_freight(c,trial)

func compare():
	var key := Vector2i(winter,office)
	if cache.has(key):
		prices = cache[key]
		return
	var last: int = winters[winter]
	trial.winter.supplied = [(last+1)%3,(last+2)%3,last]
	var m = trial.mail
	m.delivered = [] if offices[office]==host else [offices[office]]
	prices = []
	for meter in meters:
		trial.water.served = [meter]
		var row := []
		for seal in 3:
			m.seals[host] = seal
			m.prepare(trial,host)
			row.append(m.target)
		prices.append(row)
	cache[key] = prices

func toggle(view):
	if visible:
		hide()
		view.driver.offset_top = top
		view.compare_button.text = "B    Compare"
	else:
		top = view.driver.offset_top
		view.compare_button.text = "B    Close"
		show()
		draw_table(view)

func change(view,code: int):
	if code==KEY_W: winter = (winter+1)%winters.size()
	elif code==KEY_O: office = (office+1)%offices.size()
	else: return
	draw_table(view)

func draw_table(view):
	for node in get_children():
		remove_child(node)
		node.queue_free()
	compare()
	var ui = view.driver.game.desk
	var c = ui.s.council
	var bar := HBoxContainer.new()
	add_child(bar)
	ui.label(bar,c.mail.JOBS[host]+"    /    Shortest mail route",18,ui.HONEY,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for key in [KEY_W,KEY_O]:
		var fixed: bool = (winters if key==KEY_W else offices).size()==1
		var title: String = "Last winter delivery    •    "+c.NAMES[winters[winter]] if key==KEY_W else "Night office    •    "+c.NAMES[offices[office]]
		if fixed: ui.label(bar,title+"    ",16,ui.CREAM)
		else:
			var b = ui.button(bar,OS.get_keycode_string(key)+"    "+title,change.bind(view,key))
			b.focus_mode = Control.FOCUS_NONE
	var grid := GridContainer.new()
	grid.columns = 4
	add_child(grid)
	for i in 4:
		var title: String = "First water delivery" if i==0 else "No pass stamp"
		if i>=2:
			var line: int = c.mail.seal_line(c,i-1,c.outings.cards.mailed[host])
			title = "%d    "%(view.pair[i-2]+1)+c.NAMES[line]+(" local" if line<3 else "")
			if c.mail.seals[host]==i-1: title += "    ✓"
		ui.label(grid,title,17,ui.CREAM,true).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in meters.size():
		ui.label(grid,c.NAMES[meters[i]],16,ui.CREAM)
		var row: Array = prices[i]
		for j in 3:
			var faster: bool = j>0 and row[j]<row[3-j]
			var cost := "%d trains"%row[j]
			if j and row[j]<row[0]: cost += "    •    Save %d"%(row[0]-row[j])
			ui.label(grid,cost,16,ui.HONEY if faster else ui.CREAM,faster)
	ui.label(self,"With today’s stamps and signatures    /    Choose window %d or %d, then F to stamp.    ✓    Saved choice"%[view.pair[0]+1,view.pair[1]+1],16,ui.HONEY)
	view.driver.offset_top = top-get_combined_minimum_size().y-12.

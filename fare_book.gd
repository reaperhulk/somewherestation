extends RefCounted

# The left column is the highlighted fare on entry. Browsing the
# other column never calls select(), even for a donated booking.
const ROWS := 8
var left := -1
var right := -1
var options := []
var jobs := false
var watch_return := false
var leaf := 0
var pages := 1
var rows := []
var totals := []
var focus := 1

func _init(s, anchor: int):
	left = anchor
	for key in 9:
		if key!=left and s.available_pair(key/3,key%3):
			options.append(key)
	right = options[0]
	for key in options:
		if s.pair_quote(key/3,key%3)>s.pair_quote(right/3,right%3): right = key

func collect(s):
	var first := {}
	var other := {}
	totals = [s.pair_quote(left/3,left%3,first),s.pair_quote(right/3,right%3,other)]
	if jobs:
		var planner := preload("res://planner.gd").new()
		first.clear()
		other.clear()
		for effect in planner.effects(s,left/3,left%3): first[effect] = "Yes"
		for effect in planner.effects(s,right/3,right%3): other[effect] = "Yes"
	rows.clear()
	# Keep changes together, then list the common work and base fares.
	var names := first.keys()+other.keys().filter(func(key): return not first.has(key))
	for same in [false,true]:
		for name in names:
			if (first.get(name)==other.get(name))!=same: continue
			var row := [name]
			for column in [first,other]:
				if not column.has(name): row.append("—")
				elif jobs: row.append(column[name])
				else: row.append("$%d"%column[name])
			rows.append(row)
	pages = maxi(1,ceili(float(rows.size())/ROWS))
	leaf = clampi(leaf,0,pages-1)

func line(ui, grid, values: Array, ink: String, bold := false):
	for i in 3:
		var cell: Label = ui.label(grid,values[i],16,ink,bold)
		cell.custom_minimum_size.x = 458 if i==0 else 130
		if i: cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT

func build(ui):
	var s = ui.s
	collect(s)
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("Compare trips    /    Day %d"%s.day)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",14)
	grid.add_theme_constant_override("v_separation",5)
	ui.sheet.add_child(grid)
	line(ui,grid,["Work on board" if jobs else "Fare breakdown","Selected","Alternative"],ui.RED,true)
	line(ui,grid,["Passengers",s.TOWNS[left/3],s.TOWNS[right/3]],ui.INK)
	line(ui,grid,["Freight",s.TOWNS[left%3],s.TOWNS[right%3]],ui.INK)
	line(ui,grid,["Trip total", "$%d"%totals[0],"$%d"%totals[1]],ui.GREEN,true)
	var delta: int = totals[1]-totals[0]
	var difference := "Same earnings" if not delta else "Alternative earns $%d %s"%[absi(delta),"more" if delta>0 else "less"]
	line(ui,grid,[difference,"","Page %d of %d"%[leaf+1,pages] if pages>1 else ""],ui.RED,true)
	for j in ROWS:
		var i := leaf*ROWS+j
		if i<rows.size():
			var row: Array = rows[i]
			line(ui,grid,row,ui.GREEN if row[1]==row[2] else ui.INK)
		else:
			line(ui,grid,["Regular valley service" if i==0 else " "," "," "],ui.GREEN)
	ui.label(ui.sheet,"Job payments are included in the total." if jobs else "A dash means the fare does not apply. Donated tickets earn $0.",16,ui.INK)
	var controls := HBoxContainer.new()
	ui.sheet.add_child(controls)
	var captions := ["Previous    ·    A","Next    ·    D",("Fares" if jobs else "Jobs")+"    ·    J","Next page    ·    N"]
	for i in 4:
		var button: Button = ui.button(controls,captions[i],choose.bind(ui,i))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i==3 and pages==1:
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
	ui.button(ui.sheet,"Preview alternative    /    "+s.TOWNS[right/3]+" passengers    •    "+s.TOWNS[right%3]+" freight",choose.bind(ui,4),ui.RED)
	ui.button(ui.sheet,"Back to selected fare    /    Esc",ui.open.bind("planner"),ui.INK)

func choose(ui, action: int):
	if ui.page!="compare" or ui.fare_book!=self: return
	match action:
		0,1:
			right = options[posmod(options.find(right)+(1 if action else -1),options.size())]
			leaf = 0
		2:
			jobs = not jobs
			leaf = 0
		3:
			if pages==1: return
			leaf = (leaf+1)%pages
		4:
			ui.preview_route(right)
			return
	focus = action
	ui.open("compare")

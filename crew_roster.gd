extends RefCounted

# Only the player's accepted requests persist. Reopening the sheet
# recalculates from today's tour links, without changing a live letter.
var wanted := 7
var rows := []

func quote(m) -> Array:
	var lead := -1
	var cost := 999
	for edge in m.routes[m.DEPOT]:
		var n: int = m.riders.search(m,edge[0],m.START,0)[0]
		if n>=0 and n<cost:
			cost = n
			lead = edge[0]
	return [m.target,cost,lead]

func compare(c):
	rows.clear()
	var trial = c.mail.get_script().new()
	for office in 3:
		trial.delivered = [office]
		trial.networks[office] = trial.network(c,office)
		var row := []
		for job in 3:
			trial.prepare(c,job)
			row.append(quote(trial))
		rows.append(row)

func total(row: Array) -> int:
	var trains := 0
	for job in 3: trains += row[job][int(bool(wanted&(1<<job)))]
	return trains

func offer(ui):
	var c = ui.s.council
	if c.mail.job>=0 or c.mail.delivered or not c.mail.unlocked(c) or c.outings.sponsor==c.water.served[0]: return
	wanted = 7
	compare(c)
	ui.open("crew_roster")

func key(ui,code: int):
	var c = ui.s.council
	if code==KEY_ESCAPE:
		ui.open("autumn_mail")
	elif code in [KEY_R,KEY_C,KEY_S]:
		wanted ^= 1<<[KEY_R,KEY_C,KEY_S].find(code)
		ui.open("crew_roster")
	elif code in range(KEY_1,KEY_4) and not c.mail.delivered and c.mail.job<0 and c.finished():
		c.mail.riders.requests = wanted
		c.mail.start(ui,code-KEY_1)

func page(ui):
	var c = ui.s.council
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Night office    /    Post crews")
	ui.copy("Choose which towns should have a crew on every Midnight wire arrival. Each crew needs two post riders on that town’s letter.")
	var tools := HBoxContainer.new()
	ui.sheet.add_child(tools)
	for job in 3:
		var title: String = ["R","C","S"][job]+"    "+c.NAMES[job]+("\n✓  Crew" if wanted&(1<<job) else "\nMail only")
		ui.button(tools,title,key.bind(ui,[KEY_R,KEY_C,KEY_S][job]),ui.GREEN if wanted&(1<<job) else ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy("Read across for trains per letter. +1 means one train over gold. The office opens on your first delivery and stamps its local on the other two.")
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation",8)
	ui.sheet.add_child(grid)
	for title in ["Open first","Red Bluff","Cottonwood","Silver Bend","Total"]:
		var label = ui.label(grid,title,16,ui.INK,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.custom_minimum_size.x = 120
	var best := mini(total(rows[0]),mini(total(rows[1]),total(rows[2])))
	for office in 3:
		var row: Array = rows[office]
		var trains := total(row)
		var b = ui.button(grid,"%d    "%(office+1)+c.NAMES[office],key.bind(ui,KEY_1+office),ui.RED)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for job in 3:
			var cost: int = row[job][int(bool(wanted&(1<<job)))]
			var extra: int = cost-row[job][0]
			var card = ui.panel(grid,ui.INK,9)
			ui.label(card,str(cost)+("   +%d"%extra if extra else "   Gold"),16,ui.HONEY if extra else ui.CREAM).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sum_card = ui.panel(grid,ui.GREEN if trains==best else "655541",9)
		ui.label(sum_card,str(trains)+("   ✓" if trains==best else ""),18,ui.CREAM,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ui.copy("Start with 1–3. We’ll save your requests and choose the quicker pickup order as each letter opens. Change or drop riders with R before driving.")
	ui.button(ui.sheet,"Esc    Back without booking",key.bind(ui,KEY_ESCAPE),ui.INK)

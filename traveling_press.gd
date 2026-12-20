extends RefCounted

# The first printed coach for each town and the last printed freight
# for each town supply the two halves of three lost waybills.
const OPENING := [
	"“I bought a hand press for a dollar. The seller threw in a drawer of type and three tickets. The tickets went through the wash.”    — Nico",
	"“A newspaper needs pictures. My sister cut the first one in pear wood. She says to mind the ink. I have already sat in it.”    — Nico",
	"“We need a reporter for the last page. I’ve asked the little girl who knows every dog on this line by name.”    — Nico"
]
const RIDER := ["Nico","Alma","The reporter"]
const LOAD := ["the hand press","the woodcut","the blank sheets"]
const NEWS := [
	["At the Bluff, Nico set his name in type. The barber held up a mirror so he could read it.",
	"Nico set up shop in the schoolyard. By noon the class had printed a rule against homework.",
	"Nico printed visiting cards for the patients. A boy in bed six asked for two hundred."],
	["Alma drew the barber asleep in his chair. He ordered a dozen copies to advertise a quiet shave.",
	"Alma drew the teacher crossing the creek on stilts. The teacher lent her the stilts to get the height right.",
	"Alma sketched the lift from below. All you can see of the passengers are the soles of their boots."],
	["Our reporter counted seven dogs at the ferry. The smallest had crossed twice and answered to two names.",
	"Three school dogs share a lunch pail. Our reporter has established that the owner is a fourth dog.",
	"The clinic dog made his rounds at six. Our reporter followed him to a fifth breakfast behind the laundry."]
]
const FOOT := [
	["The press took a corner of the barber shop.","The press sits on two school desks.","The press rode the lift alone."],
	["The barber wrapped the block in a hot towel.","The class inked the block with a potato.","A nurse set the block to dry on the sill."],
	["The ferry brought a ream ashore.","Every pupil folded a sheet.","The nurses pinned up the first copy."]
]
var copy_61 := preload("res://copy_61.gd").new()
var dates := []
var solved := false
var selected := 0
var feedback := ""

func sources(proof) -> Array:
	var order := range(9)
	order.sort_custom(func(a,b): return proof.days[a]<proof.days[b])
	var coaches := []
	var freight := []
	var seen := []
	for key in order:
		if key/3 not in seen:
			seen.append(key/3)
			coaches.append(key)
	seen.clear()
	for i in 9:
		var key: int = order[8-i]
		if key%3 not in seen:
			seen.append(key%3)
			freight.append(key)
	# Keep at least two split bookings in each set of three.
	if coaches[0]/3==freight[0]%3 and coaches[1]/3==freight[1]%3:
		freight.push_back(freight.pop_front())
	return [order,coaches,freight]

func ticket(proof,index: int) -> int:
	var src := sources(proof)
	return (src[1][index]/3)*3+src[2][index]%3

func due(proof,key: int) -> bool:
	return solved and dates.size()<3 and ticket(proof,dates.size())==key

func restore(s,data: Variant):
	var proof = s.register.proof
	if proof.count()!=9 or not data is Array or data.size()!=2: return
	if not data[0] is Array or data[0].size()>3 or not data[1] is bool: return
	if not s.integers(data[0],data[0].size(),1) or (data[0].size()==3 and data[1]): return
	var last: int = proof.days.max()
	for i in data[0].size():
		var day: int = data[0][i]
		if day<=last or day>=s.day: return
		var key := ticket(proof,i)
		for entry in s.register.entries:
			if entry.day==day and (entry.get("train")!=proof.lines[key] or entry.pair!=[key/3,key%3]): return
		last = day
	dates = data[0].duplicate()
	solved = data[1]
	if solved: selected = ticket(proof,dates.size())

func deliver(s,train: String,notes: Array):
	if dates.size()==3:
		copy_61.deliver(s,train,notes)
		return
	if not solved: return
	var proof = s.register.proof
	var key: int = 3*s.manifest[0]+s.manifest[1]
	if not due(proof,key) or train!=proof.lines[key]: return
	dates.append(s.day)
	solved = false
	feedback = ""
	selected = 0
	notes.append("The Traveling Press    •    "+("Read the first issue" if dates.size()==3 else "%d of 3 tickets"%dates.size())+"    /    Shift A, N")

func clue(ui,kind: int,reveal: bool) -> String:
	var proof = ui.s.register.proof
	var src := sources(proof)
	var index := dates.size()
	var key: int = src[kind+1][index]
	var pos: int = src[0].find(key)
	# Count printed runs only. Days between them can be unrelated trips.
	var step := index+1
	var anchor := pos+step if pos+step<9 else pos-step
	var name: String = ui.branch_jobs.TRAINS[proof.lines[src[0][anchor]]]
	var distance: String = ["one train","two trains","three trains"][index]
	var where := "the freight stop" if kind else "the coach stop"
	var action: String = "Send "+LOAD[index]+" to" if kind else RIDER[index]+" rides to"
	var tip := "    (Day %d)"%proof.days[key] if reveal else ""
	return "%s %s %s %s “%s”.%s"%[action,where,distance,"before" if anchor>pos else "after",name,tip]

func pick(ui,key: int):
	if ui.page!="press_run" or dates.size()==3: return
	var proof = ui.s.register.proof
	if not solved:
		selected = key
		var answer := ticket(proof,dates.size())
		if key!=answer:
			feedback = "Check both halves again."
			if key/3==answer/3: feedback = "The coach is right. Check the freight column."
			if key%3==answer%3: feedback = "The freight is right. Check the coach row."
			ui.open("press_run")
			return
		solved = true
		if not ui.game.store_progress():
			solved = false
			return
		feedback = ""
		ui.game.desk_sound(preload("res://audio/punch.wav"))
	if due(proof,key): ui.resume_pass(proof.lines[key],key)

func rule(parent,color: String,vertical := false):
	var line := ColorRect.new()
	line.color = Color(color)
	line.custom_minimum_size = Vector2(1,2) if vertical else Vector2(0,2)
	parent.add_child(line)

func edition(ui):
	var proof = ui.s.register.proof
	ui.sheet.add_theme_constant_override("separation",8)
	rule(ui.sheet,ui.INK)
	var mast = ui.label(ui.sheet,"The Penny Whistle",42,ui.INK,true)
	mast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var price = ui.label(ui.sheet,"VOL. 1,  NO. 1        •        SOMEWHERE,  1887        •        ONE PENNY OR A PIECE OF NEWS",15,ui.RED)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rule(ui.sheet,ui.INK)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation",16)
	ui.sheet.add_child(columns)
	for i in 3:
		if i: rule(columns,ui.INK,true)
		var column := VBoxContainer.new()
		column.custom_minimum_size.x = 260
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.add_theme_constant_override("separation",8)
		columns.add_child(column)
		var key := ticket(proof,i)
		ui.label(column,["A dollar press","In pear wood","The dog report"][i],22,ui.INK,true)
		ui.label(column,"Day %d    /    %s"%[dates[i],ui.branch_jobs.TRAINS[proof.lines[key]]],16,ui.RED)
		rule(column,ui.RED)
		ui.label(column,ui.s.TOWNS[key/3].to_upper(),15,ui.GREEN)
		var story = ui.label(column,NEWS[i][key/3],17,ui.INK,true)
		story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		story.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ui.label(column,"FREIGHT    /    "+ui.s.TOWNS[key%3].to_upper(),14,ui.GREEN)
		var note = ui.label(column,FOOT[i][key%3],17,ui.INK)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.y = 68
	rule(ui.sheet,ui.INK)
	ui.copy("“We printed sixty copies and sold sixty-one. I shall have to write one out by hand.”    — Nico, editor")

func page(ui,cells: Array):
	var proof = ui.s.register.proof
	if dates.size()==3:
		edition(ui)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for b in [ui.button(row,"See the first issue at the ticket window",ui.view.bind(ui.game.issue_view),ui.RED),ui.button(row,"Copy No. 61    •    %d of 3 letters    /    C"%copy_61.days.size(),ui.open.bind("copy_61"))]:
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		var index := dates.size()
		ui.heading("The Traveling Press    /    Ticket %d of 3"%(index+1))
		ui.copy(OPENING[index])
		ui.copy("Count the nine trains by date. Choose one square for both stops. Rows are coaches, columns are freight.")
		for kind in 2: ui.copy(clue(ui,kind,feedback=="dates"))
		var grid := GridContainer.new()
		grid.columns = 3
		ui.sheet.add_child(grid)
		for key in 9:
			var text := "%d    •    %s → %s\nDay %d    /    %s"%[key+1,ui.s.TOWNS[key/3],ui.s.TOWNS[key%3],proof.days[key],ui.branch_jobs.TRAINS[proof.lines[key]]]
			var b = ui.button(grid,text,pick.bind(ui,key),ui.RED if due(proof,key) else ui.GREEN)
			b.custom_minimum_size = Vector2(286,65)
			b.disabled = solved and key!=selected
			cells.append(b)
		if solved: ui.copy("Ticket mended. Choose the red train to finish booking.")
		else:
			if feedback and feedback!="dates": ui.copy(feedback)
			ui.button(ui.sheet,"Hide dates    /    H" if feedback=="dates" else "Show the two clue dates    /    H",hint.bind(ui),ui.INK)
	ui.button(ui.sheet,"The Printer’s Nine    /    Esc",ui.open.bind("proof"),ui.INK)

func hint(ui):
	if solved or dates.size()==3: return
	feedback = "" if feedback=="dates" else "dates"
	ui.open("press_run")

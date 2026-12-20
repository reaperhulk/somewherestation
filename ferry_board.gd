extends VBoxContainer

var panel
var ui
var book
var boat
var picked := 0
var travel := 0.
var title: Label
var rule: Label
var banks: Label
var note: Label
var picks := []
var sail: Button
var undo: Button
var replay: Button
var tip: Button

func line(parent, color, size, serif := false) -> Label:
	var label = ui.label(parent,"",size,color,serif)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label

func button(row, text: String, action: Callable, color: String) -> Button:
	var key = ui.button(row,text,action,color)
	key.focus_mode = FOCUS_NONE
	key.size_flags_horizontal = SIZE_EXPAND_FILL
	return key

func open(owner_panel):
	panel = owner_panel
	ui = panel.ui
	book = ui.s.ferry.crossing
	custom_minimum_size.x = 958
	add_theme_constant_override("separation",7)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel",ui.box("f4dfae",5,9))
	add_child(paper)
	var strip := VBoxContainer.new()
	paper.add_child(strip)
	title = line(strip,"82341a",18,true)
	rule = line(strip,ui.INK,16)
	banks = line(self,ui.CREAM,17)
	var goods := HBoxContainer.new()
	add_child(goods)
	for i in 6: picks.append(button(goods,"",toggle.bind(i),ui.GREEN))
	note = line(self,ui.HONEY,16)
	var row := HBoxContainer.new()
	add_child(row)
	sail = button(row,"",cross,ui.RED)
	sail.custom_minimum_size.x = 274
	tip = button(row,"H    Hint",hint,ui.GREEN)
	undo = button(row,"Z    Undo",back,ui.GREEN)
	replay = button(row,"T    Restart",restart,ui.GREEN)
	button(row,"Esc    Bell",close,ui.INK)
	var g = ui.game
	g.landing.launch()
	boat = g.landing.boat
	g.focus = boat.NEAR.lerp(boat.FAR,.5)+Vector3.DOWN*.095
	g.yaw = -.1
	g.pitch = .41
	g.distance = 1.87
	g.update_view()
	refresh()

func names(bits: int) -> Array:
	var loads := []
	for i in book.LOADS[book.chapter].size():
		if bits&(1<<i): loads.append(book.LOADS[book.chapter][i])
	return loads

func list(bits: int) -> String:
	return ", ".join(names(bits)) if bits else "—"

func refresh():
	var k: int = book.chapter
	var won: bool = book.won()
	var best: String = str(book.best[k].size()) if book.best.size()>k else "—"
	title.text = "THE LAST FERRY    /    %d of 3     •     %s      /      Trips   %d     Best   %s     Goal   %d"%[k+1,book.NAMES[k],book.history.size(),best,book.PAR[k]]
	rule.text = book.LETTERS[k] if won and not travel else "Keep apart when unattended. "+book.RULES[k]
	var ashore: int = book.full()^picked if travel else book.full()
	banks.text = "Far bank    %s           /           Landing    %s"%[list(book.far&ashore),list((book.full()^book.far)&ashore)]
	for i in 6:
		var key: Button = picks[i]
		key.visible = not won and i<book.LOADS[k].size()
		if not key.visible: continue
		key.text = "%d   %s%s"%[i+1,book.LOADS[k][i],"   ✓" if picked&(1<<i) else ""]
		key.disabled = travel>0. or not (book.available()&(1<<i))
	var issue: String = book.problem(picked)
	if won:
		note.text = "Your skiff stays at the landing." if k==2 else "All safely across. The next party is waiting."
		sail.text = "Return    "+("Next party" if k<2 else "Play again")
	else:
		note.text = "Take up to %d from the %s.    •    "%[book.capacity(),"far bank" if book.returning() else "landing"]+(issue if issue else "Safe to row.")
		sail.text = "Return    "+("Row back" if book.returning() else "Row across")+(" empty" if not picked else "   (%d)"%book.count(picked))
	if travel>0.:
		note.text = "Crossing with "+list(picked) if picked else "Rowing empty"
		sail.text = "Crossing…"
	sail.disabled = travel>0. or (not won and issue!="")
	tip.disabled = travel>0. or won
	undo.disabled = travel>0. or book.history.is_empty()
	replay.disabled = travel>0.
	if not travel:
		boat.sail(float(book.returning()))
		boat.cargo(names(picked))
	panel.resize_panel()

func hint():
	if tip.disabled: return
	var cargo: int = book.hint()
	note.text = "The ferryman suggests taking "+list(cargo)+"." if cargo else "The ferryman suggests rowing back empty."

func toggle(i: int):
	if travel or book.won() or not (book.available()&(1<<i)): return
	var next := picked^(1<<i)
	if book.count(next)>book.capacity():
		if book.capacity()==1: next = 1<<i
		else:
			note.text = "Both places taken. Click a checked load to put it ashore."
			return
	picked = next
	ui.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()

func cross():
	if sail.disabled: return
	if book.won():
		book.restart((book.chapter+1)%3)
		save()
		return
	if not book.row(picked): return
	travel = .86
	ui.game.store_progress()
	refresh()

func advance(delta: float):
	if not travel: return
	travel = maxf(0.,travel-delta)
	var t := travel/.86
	boat.sail(1.-t if book.returning() else t)
	if not travel:
		picked = 0
		ui.game.desk_sound(preload("res://audio/atlas_bell.wav"),1.5 if book.won() else 1.)
		refresh()

func save():
	picked = 0
	ui.game.store_progress()
	refresh()

func back():
	if undo.disabled: return
	book.undo()
	save()

func restart():
	if travel: return
	book.restart(book.chapter)
	save()

func close():
	boat.moored()
	boat.visible = book.best.size()==3
	ui.s.ferry.market.display(boat,ui.s.day)
	panel.puzzle = null
	panel.stack.show()
	panel.board.text = "C    The Last Ferry    /    %d of 3"%book.best.size()
	panel.update_market()
	panel.remove_child(self)
	queue_free()
	panel.resize_panel()
	panel.frame()

func handle(code: int):
	match code:
		KEY_ESCAPE: close()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: cross()
		KEY_Z,KEY_BACKSPACE: back()
		KEY_T: restart()
		KEY_H: hint()
		KEY_M: ui.game.toggle_sound()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6: toggle(code-KEY_1)

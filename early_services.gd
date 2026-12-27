extends RefCounted

# These are ordinary paid bookings, using the platforms that actually
# exist today. The two-stop train is selected at the junction, so changing
# the points still changes the supplies and the lamps brought home.
const SPECIAL := [3,5,4]
const INVITE := [
	"Load steel on the Valley Limited",
	"Run the Orchard Flyer early",
	"Tour two towns on Canyon Mail"
]
const RULES := [
	"Load steel on a Red Bluff local or empty Valley Limited for 3 extra supplies per stop on your next two-stop train.",
	"Ride the Flyer early. Load fruit on the Cottonwood local for 4 extra supplies per stop on your next trip away from town.",
	"Canyon Mail visits two towns. Pair it with a Cottonwood local in either order to earn 4 extra of each supply."
]
const CLOSED := ["Build the store","Finish the schoolhouse","Build the bandstand"]

static func active(s) -> bool:
	return s.level<4 and not s.celebrated and (not s is Dictionary or s.has("council")) and s.council.home>=0

static func has_flyer(s,home: int) -> bool:
	return home==1 or (home>=0 and s.council.plans.links&1 and preload("res://flag_stops.gd").ranch(s))

static func flyer(s) -> bool:
	return s.done==7 and 1 in s.manifest and 2 in s.manifest and active(s) and has_flyer(s,s.council.home) and s.stamps[1]>=2 and s.stamps[2]>=1 and s.parcels.handcar<0 and s.album.selected<0 and s.district.pledge<0

static func platform(s,line: int,home: int) -> String:
	if line==5 and not has_flyer(s,home): return "After the night train"
	var open := [s.level>=2,s.stamps[1]>=2,s.stamps[2]>=1]
	for i in 3:
		if s.council.MASK[line]&(1<<i) and not open[i]: return CLOSED[i]
	return ""

static func blocked(s,line: int) -> String:
	var lock := platform(s,line,s.council.home)
	if lock: return lock
	if s.done&3 or s.reminder()>=0 or s.album.selected>=0 or s.district.pledge>=0 or s.parcels.handcar>=0: return "Finish today's booking"
	return ""

# Prefer the direction that completes more projects. Red Bluff needs
# freight on the outward journey until the hotel opens to passengers.
static func ticket(s,line: int) -> int:
	var key: int = s.council.KEYS[line]
	if line<3: return key
	var a := key/3
	var b := key%3
	if not a and s.level<3: return b*3
	var forward: int = s.charter.awards(s,a,b).size()
	var reverse: int = s.charter.awards(s,b,a).size()
	if reverse>forward or (reverse==forward and s.pair_quote(b,a)>s.pair_quote(a,b)): return b*3+a
	return key

static func drive(ui,line: int):
	var s = ui.s
	if not active(s) or blocked(s,line): return
	if ui.page not in ["council","exchange","clock_delivery","sister_quote"] and (ui.page!="" or not s.council.morning or line!=s.council.morning.front()): return
	ui.chapter.depart(ticket(s,line))
	var cab = ui.game.driver
	if cab and cab.junction: cab.choose(1 if line==0 else (3 if line==5 else 2))

static func mark_sisters(b: Button,s,c,line: int):
	var extra: String = c.plans.pioneer_note(c,line)
	if extra:
		var growth := "Two works in the sending town double the load." if line<2 else "Each stop with two works adds another food."
		b.tooltip_text = extra+"    /    "+growth+("\n"+b.tooltip_text if b.tooltip_text else "")
	var hint: String = s.charter.sister_hint(c,line)
	if hint:
		b.text = b.text.replace(c.NAMES[line],c.NAMES[line]+"  ♥")
		b.tooltip_text = hint+("\n"+b.tooltip_text if b.tooltip_text else "")

static func board(ui):
	var s = ui.s
	var c = s.council
	var next: int = c.morning.front() if c.morning else -1
	var caption := "P    Plan supplies and lamps    /    Build after the night train"
	if next>=0: caption = "P    Edit plan    /    Next   "+c.NAMES[next]+"    •    %d left"%c.morning.size()
	if c.held_supply>=0: caption = "P    Edit plan    /    Freight held    •    "+c.held_label()+" before the lamps go up"
	ui.button(ui.sheet,caption,ui.chapter.board.guide.replan.bind(ui),ui.INK)
	for i in 2:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for j in 3:
			var line := 3*i+j
			var lock := blocked(s,line)
			var text := "%d    %s"%[line+1,c.NAMES[line]]
			var tip := lock
			if not lock:
				var key := ticket(s,line)
				var pair := [key/3,key%3]
				var awards: Array = s.charter.awards(s,pair[0],pair[1])
				var gifts: Array = s.new_lamps(c.LINES[line])
				text += "\n+"+c.quantities(c.yield_for(line,true))
				text += "\n"+("+%d stamp%s"%[awards.size(),"" if awards.size()==1 else "s"] if awards else "Fare $%d"%s.pair_quote(pair[0],pair[1]))
				if gifts: text += "   •   +%d lamp%s"%[gifts.size(),"" if gifts.size()==1 else "s"]
				tip = s.request(0,pair[0])+" + "+s.request(1,pair[1])+"    /    $%d"%s.pair_quote(pair[0],pair[1])
				for note in s.charter.preview(s,pair[0],pair[1]): tip += "\n"+note
				var stage: String = c.plans.stage_note(c,line)
				if stage:
					text = text.replace(c.NAMES[line],c.NAMES[line]+" + stage")
					tip += "\n"+stage
			else: text += "\n"+lock
			if line==SPECIAL[c.home] and not lock:
				text = text.replace(c.NAMES[line],c.NAMES[line]+("  ✓" if c.contract else "  ★"))
				tip += "\n"+("Contract active" if c.contract else "Brake on gold at the first stop to try for a supply contract.")
			var b = ui.button(row,text,drive.bind(ui,line),ui.RED if (next if next>=0 else SPECIAL[c.home])==line else ui.GREEN)
			b.disabled = not lock.is_empty()
			if line==next and not lock: b.name = "HomeDeparture"
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = tip
			if not lock: mark_sisters(b,s,c,line)

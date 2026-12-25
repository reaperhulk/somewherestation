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
	"Load steel on a Red Bluff local or an empty Valley Limited. The next two-stop train earns 3 extra supplies per stop.",
	"Ride the Orchard Flyer before the night train. Load fruit on a Cottonwood local to earn 4 extra supplies per stop on your next run away from Cottonwood.",
	"Canyon Mail visits two towns. Pair it with a Cottonwood local in either order to earn 4 extra of each supply."
]
const CLOSED := ["Build the store","Finish the schoolhouse","Build the bandstand"]

static func active(s) -> bool:
	return s.level<4 and not s.celebrated and (not s is Dictionary or s.has("council")) and s.council.home>=0

static func flyer(s) -> bool:
	return s.done==7 and 1 in s.manifest and 2 in s.manifest and active(s) and s.council.home==1 and s.stamps[1]>=2 and s.stamps[2]>=1 and s.parcels.handcar<0 and s.album.selected<0 and s.district.pledge<0

static func blocked(s,line: int) -> String:
	var c = s.council
	if line==5 and c.home!=1: return "After the night train"
	var open := [s.level>=2,s.stamps[1]>=2,s.stamps[2]>=1]
	for i in 3:
		if c.MASK[line]&(1<<i) and not open[i]: return CLOSED[i]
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
	if ui.page!="council" or not active(s) or blocked(s,line): return
	ui.chapter.depart(ticket(s,line))
	var cab = ui.game.driver
	if cab and cab.junction: cab.choose(1 if line==0 else (3 if line==5 else 2))

static func board(ui):
	var s = ui.s
	var c = s.council
	ui.copy("Stock up now. Construction opens after the night train.")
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
			else: text += "\n"+lock
			var b = ui.button(row,text,drive.bind(ui,line),ui.RED if SPECIAL[c.home]==line else ui.GREEN)
			b.disabled = not lock.is_empty()
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.tooltip_text = tip

extends RefCounted

# Each freight destination supplies the passenger on the following leg.
# The first split booking determines a closed circuit through all three towns.
const PAGE := 6
const STARTS := [1,2,3,5,6,7]
const GLASS := ["Ruby","Jade","Cobalt"]
const REPLIES := [
	"The surveyor held a red pane over the pocket mirror. A red spot danced on my shovel all the way up the grade.",
	"The orchard keeper cut a leaf from a broken green bottle. You can see a little bubble caught in its stem.",
	"The tinsmith brought blue glass from a lamp. He backed it with a scrap of the engineer’s old watch case."
]
var first := -1
var days := []
var display := 0

func unlocked(s) -> bool:
	return s.celebrated and s.register.leaves[PAGE]>0

func leg(key: int, step: int) -> int:
	var a := key/3
	var b := key%3
	var c := 3-a-b
	return [key,b*3+c,c*3+a][step]

func next() -> int:
	return leg(first,days.size()) if first>=0 and days.size()<3 else -1

func pack() -> Array:
	return [first,days.duplicate(),display]

func restore(s, data: Variant):
	first = -1
	days.clear()
	display = 0
	if not unlocked(s) or not data is Array or data.size()!=3: return
	if not data[0] is int or data[0] not in STARTS: return
	if not data[1] is Array or data[1].size()>3: return
	var previous: int = s.register.leaves[PAGE]
	for step in data[1].size():
		var date = data[1][step]
		if not date is int or date<=previous or date>=s.day: return
		if not s.parcels.consistent(s,date,leg(data[0],step)): return
		previous = date
	first = data[0]
	days = data[1].duplicate()
	if days.size()==3 and data[2] is int and data[2] in range(6): display = data[2]

func deliver(s, notes: Array):
	if not unlocked(s) or next()!=s.manifest[0]*3+s.manifest[1]: return
	var town: int = s.manifest[0]
	days.append(s.day)
	notes.append("A borrowed star    •    "+GLASS[town]+"    /    "+REPLIES[town])

func inlays() -> Vector3:
	var colors := Vector3.ZERO
	for i in days.size():
		var step := posmod(display%3+(-i if display>=3 else i),3)
		colors[i] = leg(first,step)/3+1
	return colors

func choose(ui, key: int):
	if not days.is_empty() or not unlocked(ui.s) or key not in STARTS+[-1]: return
	first = key
	ui.game.store_progress()
	ui.open("relay")

func arrange(ui, reverse: bool):
	if days.size()!=3: return
	display = (display+3)%6 if reverse else display/3*3+(display+1)%3
	ui.game.cars[1].bunker.decorate(inlays())
	ui.game.store_progress()
	ui.open("relay")

func page(ui):
	var s = ui.s
	ui.heading("A borrowed star    /    %d of 3"%days.size())
	if first<0:
		ui.copy("“Can we keep that flash of light?” The crew have saved three settings on the tender. Choose the first train. Each freight town sends the next maker, until the last crate goes home.")
		ui.copy("Passengers first, freight second. The makers set ruby red for Red Bluff, jade green for Cottonwood and cobalt blue for Silver Bend.")
		for town in 3:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for key in STARTS:
				if key/3!=town: continue
				var title: String = s.TOWNS[town]+"  →  "+s.TOWNS[key%3]
				ui.button(row,title,choose.bind(ui,key)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		for i in 3:
			var key := leg(first,i)
			var town := key/3
			var route: String = s.TOWNS[town]+" passengers  ·  "+s.TOWNS[key%3]+" freight"
			if i<days.size():
				ui.label(ui.sheet,GLASS[town]+"    /    Day %d"%days[i],16,ui.RED,true)
				ui.copy(REPLIES[town])
			elif i==days.size():
				ui.copy("Bring the "+GLASS[town].to_lower()+" glass next. Other trains can run in between.")
				if s.available_pair(town,key%3):
					ui.button(ui.sheet,"Preview    /    "+route,ui.preview_route.bind(key),ui.RED)
				else:
					ui.copy(route+"    /    Deliver or cancel the donation first.")
			else:
				ui.label(ui.sheet,"%d    %s"%[i+1,route],16,ui.GREEN)
		if days.is_empty(): ui.button(ui.sheet,"Change the first train",choose.bind(ui,-1))
		if days.size()==3:
			var colors := inlays()
			ui.copy("Three flashes came back from the hill. The surveyor saw us.    /    "+GLASS[int(colors.x)-1]+" · "+GLASS[int(colors.y)-1]+" · "+GLASS[int(colors.z)-1])
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			ui.button(row,"Rotate colors",arrange.bind(ui,false)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(row,"Reverse direction",arrange.bind(ui,true)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(ui.sheet,"Ride beside the tender",ui.view.bind(ui.game.tender_view))
	ui.button(ui.sheet,"Back to the notebook",ui.open.bind("notebook"),ui.INK)

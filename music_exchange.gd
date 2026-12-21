extends RefCounted

# Two reciprocal pairs. Outbound passengers carry the conductor's copy,
# inbound passengers bring the new part. The cases travel by freight.
const ROUTES := [2,6,5,7]
const VOICES := ["Harmonica","Flute"]
const TITLES := ["Red Bluff    /    The pocket reed","Cottonwood    /    The school flute"]
const NOTES := [
	"Mr. Bell plays into the cut at Red Bluff. A little brass reed in the surveyor’s pocket buzzes in sympathy.",
	"Marta brings her harmonica to Silver Bend. The band tries to hold one low note as long as she can.",
	"At Cottonwood the band marches twice round the school. A flute at the window takes the last two beats.",
	"Mrs. Reed brings her flute up the lift. The children take the stairs, whistling the high part all the way."
]
var dates := [0,0,0,0]

func ready(i: int) -> bool:
	return dates[2*i]>0 and dates[2*i+1]>0

func lineup() -> int:
	return int(ready(0))+2*int(ready(1))

func restore(s, data: Variant):
	if s.concert.is_empty() or not s.integers(data,4,0): return
	for i in 4:
		var day: int = data[i]
		if not day: continue
		if day<=absi(s.charter.dates[6]) or day>=s.day or data.count(day)!=1: return
		if not s.parcels.consistent(s,day,ROUTES[i]): return
	dates = data.duplicate()

func pending(s) -> int:
	if s.concert.is_empty() or s.district.pledge>=0: return -1
	var leg := ROUTES.find(s.manifest[0]*3+s.manifest[1])
	return leg if leg>=0 and not dates[leg] else -1

func travel(s, notes: Array):
	var leg := pending(s)
	if leg<0: return
	dates[leg] = s.day
	var voice: int = leg/2
	var message: String = VOICES[voice]+(" joins the band" if ready(voice) else " exchange    /    1 of 2")
	notes.append("Silver Bend    •    "+message)

func page(ui):
	var s = ui.s
	ui.heading("Guest musicians")
	if ui.BandTrain.offer(s)==ui.BandTrain.TOUR:
		var tour := HBoxContainer.new()
		ui.sheet.add_child(tour)
		for voice in 2:
			var name: String = ["Marta’s harmonica","Mrs. Reed’s flute"][voice]
			ui.button(tour,"Drive to invite "+name,ui.BandTrain.invite.bind(ui,voice),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy("Send Mr. Bell’s band out and bring a guest back. The cases travel the other way by freight. Take either train first.")
	for i in 2:
		var label = TITLES[i]+("    •    Joined" if ready(i) else "")
		ui.label(ui.sheet,label,19,ui.INK,true)
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		for j in 2:
			var leg := 2*i+j
			var key: int = ROUTES[leg]
			var title: String = ("Band to "+s.TOWNS[i]) if j==0 else ("Bring "+["Marta","Mrs. Reed"][i])
			if dates[leg]: title += "    •    Day %d"%dates[leg]
			var action = read_ticket.bind(ui,leg) if dates[leg] else ui.preview_route.bind(key)
			var button = ui.button(row,title,action,ui.GREEN if dates[leg] else ui.RED)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.copy("Pick a train to preview both fares. Open a dated ticket to read the story. Donated trips leave the tickets open.")
	if ready(0) or ready(1):
		ui.button(ui.sheet,"Lead the band",ui.game.bend_stop.conduct.bind(ui.game)).disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(ui.sheet,"Silver Bend",ui.open.bind("bend"),ui.INK)

func read_ticket(ui, leg: int):
	ui.guest_leg = leg
	ui.open("guest_ticket")

func story(ui, leg: int):
	ui.heading(TITLES[leg/2])
	ui.copy("Day %d    /    %s passengers    •    %s freight"%[dates[leg],ui.s.TOWNS[ROUTES[leg]/3],ui.s.TOWNS[ROUTES[leg]%3]])
	ui.copy(NOTES[leg])
	if ready(leg/2):
		ui.copy("Use %d during Echoes at Silver Bend to bring the %s in or out."%[4+leg/2,VOICES[leg/2].to_lower()])
	else:
		ui.button(ui.sheet,"Preview the other train",ui.preview_route.bind(ROUTES[leg^1]))
	ui.button(ui.sheet,"Guest musicians",ui.open.bind("guest_music"),ui.INK)

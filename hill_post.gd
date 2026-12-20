extends RefCounted

# Positive dates are passengers up the lift, negative dates are freight.
const JOBS := [["The sorting clerk","The letter writer"],["Pigeonholes","The parcel scales"]]
const LINES := [
	["Lucía put a stool by the counter. She knows three men named John Díaz and which one gets the seed catalogues.",
	"The new writer charges a penny a page. She says the last line is free, so everybody saves the news for the bottom."],
	["Ramón sent a wall of little boxes. The twins get one each. They’ve been writing to each other all morning.",
	"The scales came up on the lift. The first parcel weighed two pounds. It was a birthday cake for the lift man."]
]
const FOCUS := Vector3(-6.58,3.15,-14.78)
var dates := []
var letters := preload("res://arroyo_letters.gd").new()

func counts() -> Array:
	var people := dates.filter(func(d): return d>0).size()
	return [people,dates.size()-people]

func entry(kind: int, step: int) -> String:
	return "Hill post office    •    "+JOBS[kind][step]

func pending(s) -> int:
	if not s.celebrated or s.district.pledge>=0 or s.album.selected>=0 or dates.size()==4: return -1
	var kind := 0 if s.manifest==[2,0] else 1
	if kind and s.manifest!=[0,2]: return -1
	return kind if counts()[kind]<2 else -1

func deliver(s, notes: Array):
	var kind := pending(s)
	if kind<0: return
	var step: int = counts()[kind]
	dates.append(s.day if kind==0 else -s.day)
	notes.append(entry(kind,step))

func restore(s, data: Variant):
	if not s.celebrated or not data is Array or data.size()>4: return
	var received := [0,0]
	var last := 0
	for d in data:
		if not d is int or d<=-s.day or d>=s.day or absi(d)<=last: return
		last = absi(d)
		var kind := int(d<0)
		if received[kind]>=2 or not s.parcels.consistent(s,last,6 if d>0 else 2): return
		for row in s.register.entries:
			if row.day==last and entry(kind,received[kind]) not in row.notes: return
		received[kind] += 1
	dates = data.duplicate()

const STAMP := FOCUS+Vector3(-.16,.19,.23)
const VOICES := [["Harmonica","Flute"],["Guitar","Hammered strings"]]

func order() -> String:
	var key := ""
	for d in dates: key += "p" if d>0 else "f"
	return key

const TAKES = preload("res://post_cues.gd").STAMPS

func recording(arrangement := "") -> String:
	if dates.size()!=4: return ""
	if arrangement.is_empty(): arrangement = order()
	return "res://audio/penny_"+arrangement+".ogg" if TAKES.has(arrangement) else ""

func voices(arrangement: String) -> String:
	var parts := PackedStringArray()
	var steps := [0,0]
	for car in arrangement:
		var kind := int(car=="f")
		parts.append(VOICES[kind][steps[kind]])
		steps[kind] += 1
	return "  ·  ".join(parts)

func listen(game, arrangement: String, compare := true):
	var player = game.porch_music
	if recording(arrangement).is_empty() or player.unavailable(game): return
	var counter = game.bend_stop.post
	var offset := 0.
	if compare and player.playing and player.stream.resource_path==counter.track_path:
		offset = player.get_playback_position()
		if offset>=12.4: offset = 0. # The last four strikes are shared.
	counter.score(self,arrangement)
	player.begin(game,load(counter.track_path),offset)

func perform(game, arrangement := ""):
	if dates.size()!=4 or game.porch_music.unavailable(game): return
	game.reset_view()
	game.focus = STAMP
	game.distance = 2.81
	game.pitch = .135
	game.yaw = -.16
	listen(game,order() if arrangement.is_empty() else arrangement,false)

func songbook(ui):
	var player = ui.game.porch_music
	var off: bool = player.unavailable(ui.game)
	ui.heading("A Penny a Page")
	ui.copy("“I promised the lift man he could call the tune. He keeps changing his mind.”    — Lucía")
	if off: ui.copy("Check Sound and Station music in Settings, or wait for the other players to finish.")
	else: ui.copy("Switch rows to hear the same passage. Watch Lucía to start your choice from the beginning.")
	var group := ButtonGroup.new()
	var arrangements := TAKES.keys()
	arrangements.erase(order())
	arrangements.push_front(order())
	var active: bool = player.playing and player.stream.resource_path==ui.game.bend_stop.post.track_path
	for take in arrangements:
		var title := ("Your deliveries    /    " if take==order() else "")+voices(take)
		var item = ui.button(ui.sheet,title,listen.bind(ui.game,take),ui.GREEN)
		item.set_meta("take",take)
		item.toggle_mode = true
		item.button_group = group
		item.disabled = off
		item.button_pressed = player.stream.resource_path==recording(take) if active else take==order()
		for state in ["pressed","hover_pressed"]:
			item.add_theme_stylebox_override(state,ui.box(ui.RED,6,11))
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var watch = ui.button(row,"Watch Lucía",ui.view.bind(func(): perform(ui.game,group.get_pressed_button().get_meta("take"))))
	watch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	watch.disabled = off
	ui.button(row,"Stop music",player.silence)
	ui.button(row,"Music of the valley",ui.open.bind("atlas_music"),ui.INK)

func visit(game):
	game.reset_view()
	game.focus = FOCUS
	game.distance = 5.63
	game.pitch = .38
	game.yaw = -.18

func crossing(game, parcel := -1):
	game.reset_view()
	var tram = game.bend_stop.tram
	game.focus = tram.FOCUS
	game.distance = 13.4
	game.pitch = .603
	game.yaw = .086
	if tram.cart:
		tram.send(parcel)
		if parcel>=0:
			game.focus = tram.HERE+tram.LOOK
			game.distance = 3.
			game.pitch = .3
		listen(game,order() if parcel<0 else letters.TAKES[parcel],false)

func book(ui, key: int):
	preload("res://planner.gd").reserve_plan(ui,key,-1,false)
	ui.open("hill_post")

func fill(ui):
	ui.game.act(2)
	ui.open("hill_post")

func page(ui):
	var s = ui.s
	ui.heading("Hill post office    /    %d of 4"%dates.size())
	if dates.is_empty():
		ui.copy("“The lift man keeps our mail in his hat. Help us open a proper counter by the fountain.”    — Lucía")
		ui.copy("Send the clerk first for blue paint or the pigeonholes first for red. Both routes take the other car to Red Bluff.")
	else:
		var received := [0,0]
		for d in dates:
			var kind := int(d<0)
			ui.copy("Day %d    •    "%absi(d)+LINES[kind][received[kind]])
			received[kind] += 1
		var trips := HBoxContainer.new()
		ui.sheet.add_child(trips)
		var stop = ui.button(trips,"Visit the post office",ui.view.bind(visit.bind(ui.game)))
		stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title: String = ["","Arroyo landing","Arroyo trestle","Arroyo rails","Send the mail tram"][dates.size()]
		ui.button(trips,title,ui.view.bind(crossing.bind(ui.game))).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if dates.size()==4:
			ui.button(ui.sheet,"Return mail    /    %d of 3"%(3-letters.choices.count(-1)),ui.open.bind("arroyo_letters"))
			ui.copy("Lucía stamps the letters in delivery order.    "+voices(order()))
			var music = ui.game.porch_music
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			var song = ui.button(row,"Play A Penny a Page",ui.view.bind(perform.bind(ui.game)),ui.RED)
			song.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			song.disabled = music.unavailable(ui.game)
			ui.button(row,"Stop music",music.silence)
	if dates.size()<4:
		var progress := counts()
		var key: int = s.manifest[0]*3+s.manifest[1] if s.done&3==3 else -1
		if s.district.pledge>=0 or s.album.selected>=0: ui.copy("Finish the donation or photograph first.")
		else:
			if s.done&3: ui.copy("Booking another pair replaces your current tickets.")
			for i in 2:
				if progress[i]==2: continue
				var pair := 6 if i==0 else 2
				var task: String = JOBS[i][progress[i]]
				if key!=pair:
					var car := "passengers" if i==0 else "freight"
					ui.button(ui.sheet,"Book Silver Bend "+car+"    /    "+task,book.bind(ui,pair))
				elif s.done!=7: ui.button(ui.sheet,"Fill the tender    /    "+task,fill.bind(ui),ui.RED)
				else: ui.button(ui.sheet,"Run the Mail    /    "+task+"    +$%d"%s.quote(),ui.game.run_mail,ui.RED)
	ui.button(ui.sheet,"Canyon Mail",ui.open.bind("canyon"),ui.INK)

extends "res://ferry_board.gd"

var pair := [0,1]
var page := -1
var receipts := []
var listen: Button
var song
var bar := -1

func open(owner_panel):
	panel = owner_panel
	ui = panel.ui
	book = ui.s.ferry.market
	boat = ui.game.landing.boat
	custom_minimum_size.x = 956
	add_theme_constant_override("separation",7)
	var paper := PanelContainer.new()
	paper.add_theme_stylebox_override("panel",ui.box("f4dfae",5,9))
	add_child(paper)
	var strip := VBoxContainer.new()
	paper.add_child(strip)
	title = line(strip,"82341a",18,true)
	rule = line(strip,ui.INK,16)
	var ledger := HBoxContainer.new()
	add_child(ledger)
	for i in 6:
		var key := button(ledger,"",read_slip.bind(i),ui.INK)
		key.disabled = i>=book.slips.size()
		if key.disabled: key.text = "—"
		else:
			var slip: Array = book.slips[i]
			key.text = "%d    %s → %s"%[i+1,book.PETS[slip[1]],book.GOODS[slip[2]]]
		receipts.append(key)
	note = line(self,ui.HONEY,16)
	var row := HBoxContainer.new()
	add_child(row)
	for i in 2: picks.append(button(row,"",cycle.bind(i),ui.GREEN))
	sail = button(row,"",cross,ui.RED)
	sail.custom_minimum_size.x = 280
	if book.slips.size()==6:
		listen = button(row,"L    Across and Back",play_song,ui.GREEN)
	button(row,"Esc    Bell",close,ui.INK)
	var g = ui.game
	g.focus = boat.NEAR+Vector3.DOWN*.085
	g.yaw = -.1
	g.pitch = .41
	g.distance = 1.65
	g.update_view()
	if book.slips.size()==6: page = 5
	elif book.slips:
		pair[0] = book.slips.back()[2]
		pair[1] = (pair[0]+1)%3
	refresh()
	panel.resize_panel()

func refresh():
	var n: int = book.slips.size()
	var reading := page>=0
	var towns: Array = ui.s.TOWNS
	for i in 6: receipts[i].modulate = Color(ui.HONEY) if i==page else Color.WHITE
	for key in picks: key.visible = not reading
	sail.disabled = false
	if reading:
		var slip: Array = book.slips[page]
		var a: int = slip[1]
		var b: int = slip[2]
		title.text = "MARKET DAY     /     Day %d     •     %s to %s     /     %s to %s"%[slip[0],book.RIDERS[a],towns[a],book.GOODS[b],towns[b]]
		rule.text = book.STORIES[a][b]
		note.text = "All six stalls open. A different trade rides the skiff each day." if n==6 else "Choose a numbered receipt to see that day’s crossing."
		if listen:
			listen.disabled = ui.game.porch_music.unavailable(ui.game)
			if listen.disabled: note.text = "Check Sound and Station music, or wait for the other players to finish."
		sail.text = "Return    Next receipt" if n==6 else "Return    New booking"
		boat.cargo(book.cargo(slip.slice(1)))
		return
	title.text = "MARKET DAY     /     Six stalls     •     %d of 6     /     Coach to %s"%[n,towns[pair[0]]]
	rule.text = "Trade between different towns. Each freight stop gets the next coach. Use each ordered pair once."
	boat.cargo(book.cargo(pair))
	picks[0].text = "P    %s    /    %s"%[book.RIDERS[pair[0]],towns[pair[0]]]
	picks[1].text = "F    %s    /    %s"%[book.GOODS[pair[1]],towns[pair[1]]]
	var issue: String = book.problem(pair)
	if ui.s.album.selected>=0: issue = "Finish the photograph first."
	elif ui.s.district.pledge>=0: issue = "Finish the pledge first."
	sail.disabled = issue!=""
	note.text = issue if issue else "%s brings the %s. Send %s to %s."%[book.RIDERS[pair[0]],book.PETS[pair[0]].to_lower(),book.GOODS[pair[1]].to_lower(),book.RIDERS[pair[1]]]
	if issue: sail.text = "Check booking"
	elif ui.s.done!=7 or ui.s.manifest!=pair: sail.text = "Return    Book both & fill tender"
	else: sail.text = "Return    Depart    +$%d"%ui.s.quote()

func read_slip(i: int):
	if i>=book.slips.size(): return
	stop_song()
	page = i
	ui.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()
	panel.resize_panel()

func cycle(i: int):
	if page>=0: return
	pair[i] = (pair[i]+1)%3
	ui.game.desk_sound(preload("res://audio/clack.wav"))
	refresh()

func cross():
	if page>=0:
		if book.slips.size()==6: read_slip((page+1)%6)
		else: back()
		return
	if sail.disabled: return
	var s = ui.s
	var g = ui.game
	if s.done!=7 or s.manifest!=pair:
		if not s.book_pair(pair[0],pair[1]): return
		for group in g.loading: group.begin()
		g.act(2)
		refresh()
		return
	book.signing = true
	close()
	panel.leave()
	g.bluff.stand.west = pair[0]==0
	match pair[0]:
		0: g.run_west()
		1: g.run_east()
		2: g.run_bend()
	book.signing = false

func back():
	if page>=0 and book.slips.size()<6:
		page = -1
		refresh()
		panel.resize_panel()

func close():
	stop_song()
	boat.moored()
	book.display(boat,ui.s.day)
	panel.puzzle = null
	panel.stack.show()
	panel.remove_child(self)
	queue_free()
	panel.resize_panel()
	panel.frame()

func handle(code: int):
	match code:
		KEY_ESCAPE: close()
		KEY_ENTER,KEY_KP_ENTER,KEY_SPACE: cross()
		KEY_P,KEY_F: cycle(int(code==KEY_F))
		KEY_BACKSPACE: back()
		KEY_L: play_song()
		KEY_M:
			stop_song()
			ui.game.toggle_sound()
			refresh()
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6: read_slip(code-KEY_1)

func play_song():
	if not listen: return
	if song:
		stop_song()
		return
	var g = ui.game
	if g.porch_music.unavailable(g):
		refresh()
		return
	song = preload("res://market_waltz.gd").new(book.slips)
	g.porch_music.begin(g,song.tune)
	listen.text = "L    Stop music"
	g.focus = boat.NEAR.lerp(boat.FAR,.5)+Vector3.DOWN*.085
	g.distance = 1.87
	g.update_view()
	perform(0.)

func perform(seconds: float):
	if seconds>=song.tune.get_length():
		stop_song()
		return
	var phrase := int(seconds/song.LENGTH)
	var beat := int(seconds/song.BAR)
	if bar!=beat:
		bar = beat
		page = mini(phrase,5)
		refresh()
		if phrase==6:
			var home: int = book.slips.back()[2]
			title.text = "ACROSS AND BACK     /     Home to "+ui.s.TOWNS[home]
			rule.text = "“That last turn was mine,” says %s. “Let’s take it together.”"%book.RIDERS[home]
			note.text = "All three together" if bar%2 else book.RIDERS[home]+"    •    "+song.VOICES[home]
		else:
			var solo: int = book.slips[page][1+bar%2]
			note.text = "Across and Back    /    "+book.RIDERS[solo]+(" answers" if bar%2 else " calls")+"    •    "+song.VOICES[solo]
	# Change cargo only at rest. Six alternating crossings finish at
	# the landing, with the last trade still on board for the coda.
	var t := smoothstep(.12,2.86,fposmod(seconds,song.LENGTH)) if phrase<6 else 0.
	boat.sail(t if phrase%2==0 else 1.-t)

func advance(_delta: float):
	if not song: return
	var player = ui.game.porch_music
	if player.stream!=song.tune or not player.playing:
		stop_song()
		return
	perform(player.get_playback_position())

func stop_song():
	if not song: return
	var g = ui.game
	var player = g.porch_music
	if player.stream==song.tune:
		player.silence()
		player.stream = player.porch
	song = null
	bar = -1
	listen.text = "L    Across and Back"
	g.focus = boat.NEAR+Vector3.DOWN*.085
	g.distance = 1.65
	g.update_view()
	boat.sail(0.)
	refresh()

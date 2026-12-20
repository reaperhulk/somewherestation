extends Control

const CHART = preload("res://chair_chart.gd").BARS
const VOICES := ["Dulcimer","Flute","Reed"]
const STRIDE := 57600*4
var ui
var player
var verses: int
var bars := []
var tune: AudioStreamWAV
var first := 0
var cursor := -1.
var latency := 0.

static func order(guests: Array) -> Array:
	var result := []
	for row in guests.size()/3:
		for col in 3:
			result.append(guests[row*3+col]+9*col)
		result.append(27+row)
	if result: result[-1] = 29
	return result

func build(desk):
	ui = desk
	player = ui.game.porch_music
	bars = order(ui.s.sundays.guests)
	verses = bars.size()/4
	ui.heading("The Extra Chair    /    Two-step")
	ui.copy("Each guest brings a melody. Freight picks the instrument. Listen for the whole band at the end of each Sunday.")
	custom_minimum_size = Vector2(660,106*verses)
	ui.sheet.add_child(self)
	stop()
	if player.unavailable(ui.game):
		ui.copy("Check Sound and Station music in Settings, or wait for the other players to finish.")
	else:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"Play all",play.bind(-1),ui.RED).size_flags_horizontal = SIZE_EXPAND_FILL
		for i in verses:
			ui.button(row,"Sunday %d"%(i+1),play.bind(i)).size_flags_horizontal = SIZE_EXPAND_FILL
		ui.button(row,"Stop",stop,ui.INK).size_flags_horizontal = SIZE_EXPAND_FILL
		play(-1)
	ui.button(ui.sheet,"One more place    /    Esc",ui.open.bind("sundays"),ui.INK)

func play(row: int):
	if player.unavailable(ui.game): return
	stop()
	first = maxi(row,0)*4
	var bank: AudioStreamWAV = load("res://audio/extra_chair.wav")
	var samples := bank.data
	var data := PackedByteArray()
	var end := bars.size() if row<0 else first+4
	bars[end-1] = 29
	for i in range(first,end):
		var start: int = bars[i]*STRIDE
		data.append_array(samples.slice(start,start+STRIDE))
	tune = AudioStreamWAV.new()
	tune.mix_rate = bank.mix_rate
	tune.stereo = true
	tune.format = AudioStreamWAV.FORMAT_16_BITS
	tune.data = data
	cursor = first
	latency = AudioServer.get_output_latency()
	player.begin(ui.game,tune)
	set_process(true)

func stop():
	set_process(false)
	if tune and player.stream==tune:
		player.silence()
		player.stream = player.porch
	tune = null
	bars = order(ui.s.sundays.guests)
	cursor = -1.
	queue_redraw()

func _process(_delta):
	if not player.playing or player.stream!=tune:
		stop()
		return
	var seconds: float = player.get_playback_position()+AudioServer.get_time_since_last_mix()-latency
	cursor = maxf(cursor,first+seconds/2.4)
	queue_redraw()

func _draw():
	var ink := Color(ui.INK)
	var red := Color(ui.RED)
	var width := size.x/4
	for i in bars.size():
		var x := i%4*width
		var y := i/4*106.
		var active := floori(cursor)==i
		var bar: int = bars[i]
		var name_text: String = ui.s.letters.WRITERS[bar%9] if bar<27 else ("Finale" if bar==29 else "Turnaround")
		var voice: String = VOICES[bar%3] if bar<27 else "Together"
		var color := red if active else ink
		if active: draw_rect(Rect2(x,y,width,100),Color("eac990"))
		draw_string(ui.title_font,Vector2(x,y+21),name_text,HORIZONTAL_ALIGNMENT_CENTER,width,17,color)
		draw_string(get_theme_default_font(),Vector2(x,y+39),voice,HORIZONTAL_ALIGNMENT_CENTER,width,13,color)
		for j in 5:
			draw_line(Vector2(x,y+55+j*8),Vector2(x+width,y+55+j*8),Color("9b845a"),.8)
		draw_line(Vector2(x,y+55),Vector2(x,y+87),ink,1.)
		var phrase: Array = CHART[bar]
		for j in phrase.size():
			var tick: int = phrase[j][0]
			var until: int = phrase[j+1][0] if j+1<phrase.size() else 16
			var lit := active and (cursor-i)*16>=tick and (cursor-i)*16<until
			var pos := Vector2(x+tick*width/16+2,y+88-(phrase[j][1]-59)*1.8)
			draw_line(pos,pos+Vector2((until-tick)*width/16-4,0),red if lit else Color(ui.GREEN),6.,true)
		if active:
			var at := x+(cursor-i)*width
			draw_line(Vector2(at,y+46),Vector2(at,y+95),red,2.,true)

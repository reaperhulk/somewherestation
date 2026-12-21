extends RefCounted

const Score = preload("res://lamp_score.gd")
# Onset in eighth notes and MIDI pitch, from tests/lamps_music.py.
const NOTES = [
	[0,62,2,66,3,69,5,71,6,67,9,64,10,61],
	[0,69,1,74,3,71,4,69,6,67,8,66,9,64],
	[0,66,1,69,2,74,3,78,6,76,7,74,9,73,11,69],
	[0,69,2,66,3,62,6,59,7,62,8,67,9,64,11,61],
	[0,74,1,76,2,78,4,74,5,71,6,67,8,71,9,69],
	[0,66,2,64,3,62,5,66,6,67,7,71,9,73,10,69],
	[0,62,1,66,2,69,3,71,5,74,6,71,9,69,10,64],
	[0,74,3,71,5,69,6,67,7,66,8,64,9,61],
	[0,69,2,74,4,78,6,79,8,76,9,73,10,69],
]

class Roll extends Control:
	var notes: Array
	var concealed := false
	var player: AudioStreamPlayer
	var clip: AudioStreamWAV
	var cursor := -1.

	func _ready():
		set_process(false)

	func follow(music: AudioStreamPlayer, sample: AudioStreamWAV):
		player = music
		clip = sample
		set_process(true)

	func _process(_delta):
		if player.playing and player.stream==clip:
			cursor = clampf(player.get_playback_position()/4.,0.,1.)
		else:
			cursor = -1.
			clip = null
			set_process(false)
		queue_redraw()

	func _draw():
		if cursor>=0.:
			var x := 13.+cursor*(size.x-26.)
			draw_line(Vector2(x,1),Vector2(x,31),Color("ffab65"),2.)
		if concealed:
			draw_string(get_theme_default_font(),Vector2(0,21),"Play clue",HORIZONTAL_ALIGNMENT_CENTER,size.x,14,Color("ffe3a0"))
			return
		for j in 3:
			draw_line(Vector2(12,7+j*9),Vector2(size.x-12,7+j*9),Color("ffffff36"))
		for j in range(0,notes.size(),2):
			var at := Vector2(13+(size.x-26)*notes[j]/12.,26-(notes[j+1]-59))
			draw_circle(at,3.1,Color("ffe3a0"),true,-1.,true)
			draw_line(at,at+Vector2(0,-5),Color("ffe3a0"),1.5)

var ui
var issue: int
var answer: Array
var picks := [-1,-1,-1]
var rolls := []
var tickets := []
var caption: Label
var hints: Button
var phrase: AudioStreamWAV
var showing := false

func stop():
	if phrase and ui.game.porch_music.stream==phrase:
		ui.game.porch_music.silence()
	phrase = null

func play(part: int, slot: int):
	stop()
	var player = ui.game.porch_music
	if player.unavailable(ui.game):
		reveal(true)
		return
	phrase = Score.music([part])
	player.begin(ui.game,phrase)
	rolls[slot].follow(player,phrase)

func build(desk):
	ui = desk
	var tales = ui.s.charter.tales
	issue = tales.related(ui.tale_index)
	answer = tales.guests(issue)
	ui.heading("The missing names")
	ui.label(ui.sheet,"VALLEY GAZETTE    /    "+tales.TALES[issue][0],17,ui.RED,true)
	ui.copy("Edith has the music, but the names are missing. Play each town’s part on the left. Pick the passenger who plays it back.")
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation",7)
	grid.add_theme_constant_override("v_separation",7)
	ui.sheet.add_child(grid)
	for town in 3:
		var clue: String = char(65+town)+"   "+ui.s.TOWNS[town]
		card(grid,clue,answer[town],play.bind(answer[town],4*town),ui.INK)
		for j in 3:
			var i := town*3+j
			var b := card(grid,str(i+1)+"   "+ui.s.letters.WRITERS[i],i,choose.bind(i),ui.GREEN)
			tickets.append(b)
	caption = ui.label(ui.sheet,"",16,ui.INK,true)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	hints = ui.button(row,"",toggle)
	ui.button(row,"Check & print    /    P",check,ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Back    /    Esc",ui.open.bind("tales"),ui.INK)
	reveal(ui.game.porch_music.unavailable(ui.game))

func card(grid, title: String, part: int, action: Callable, color: String) -> Button:
	var b: Button = ui.button(grid,title,action,color)
	b.add_theme_font_size_override("font_size",15)
	b.custom_minimum_size = Vector2(170,77)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for state in ["normal","hover","focus","pressed"]: b.get_theme_stylebox(state).content_margin_bottom = 40.
	var roll := Roll.new()
	roll.notes = NOTES[part]
	roll.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(roll)
	roll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	roll.offset_top = 35.
	rolls.append(roll)
	return b

func link(links: Array):
	for i in 12:
		var b: Button = links[i]
		b.focus_neighbor_left = b.get_path_to(links[i-1] if i%4 else b)
		b.focus_neighbor_right = b.get_path_to(links[i+1] if i%4<3 else b)
		b.focus_neighbor_top = b.get_path_to(links[i-4] if i>=4 else links[-1])
		b.focus_neighbor_bottom = b.get_path_to(links[i+4] if i<8 else hints)
	hints.focus_neighbor_top = hints.get_path_to(links[8])
	links[0].grab_focus()

func reveal(on: bool):
	showing = on
	for town in 3:
		rolls[town*4].concealed = not on
		rolls[town*4].queue_redraw()
	hints.text = "Hide notes    /    H" if on else "Show notes    /    H"
	caption.text = "Match the spacing and height of the notes in each row." if on else "A, B, C   Hear the towns      •      1–9   Try a passenger"

func toggle():
	reveal(not showing)

func choose(i: int):
	picks[i/3] = i
	for j in 3:
		var k := i/3*3+j
		var b: Button = tickets[k]
		b.text = ("✓ " if i==k else "")+str(k+1)+"   "+ui.s.letters.WRITERS[k]
		b.get_theme_stylebox("normal").bg_color = Color(ui.RED if i==k else ui.GREEN)
	play(i,i/3*4+1+i%3)
	caption.text = ui.s.letters.WRITERS[i]+"    /    "+Score.VOICES[i]+"      •      "+("Try printing the story." if -1 not in picks else "Choose one guest per town.")

func check():
	if ui.page!="gazette_score": return
	var missed := []
	for i in 3:
		if picks[i]!=answer[i]: missed.append(ui.s.TOWNS[i])
	if missed:
		caption.text = ("Check these towns" if showing or -1 in picks else "Listen again")+"    /    "+", ".join(missed)
		return
	var tales = ui.s.charter.tales
	if issue!=tales.related(ui.tale_index) or not tales.publish(picks): return
	ui.game.refresh()
	ui.read_tale(issue)
	ui.game.store_progress()

func key(code: Key):
	if code>=KEY_1 and code<=KEY_9: choose(code-KEY_1)
	elif code>=KEY_A and code<=KEY_C: play(answer[code-KEY_A],(code-KEY_A)*4)
	elif code==KEY_H: toggle()
	elif code==KEY_P: check()

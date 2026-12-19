extends Control

const NOTES := [preload("res://audio/mandolin0.wav"),preload("res://audio/mandolin1.wav"),
	preload("res://audio/mandolin2.wav"),preload("res://audio/mandolin3.wav")]
const PITCH := ["D","F♯","A","B"]
const BEATS := [0.35,0.35,0.35,0.35,0.60,0.35,0.75]
var ui
var slot: int
var melody: String
var cursor := 0
var playing := -1
var wait := 0.
var message: Label
var title: Label
var author: Label
var count: Button
var strings := []
var voices := []

var duet := false
const GUITAR := [preload("res://audio/guitar0.wav"),preload("res://audio/guitar1.wav"),preload("res://audio/guitar2.wav")]
# Leave the top note of the chord to the mandolin whenever possible.
const HARMONY := [1,0,1,2]
var together: Button
var from_book := false
var lesson := -1

var from_duets := false

func build(desk, book := false, pairs := false):
	from_duets = pairs
	from_book = book
	ui = desk
	var trip = ui.s.picnic
	ui.heading("The picnic mandolin")
	author = ui.label(ui.sheet,"",18,ui.RED,true)
	title = ui.label(ui.sheet,"",23,ui.GREEN,true)
	custom_minimum_size = Vector2(510,114)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.sheet.add_child(self)
	message = ui.label(ui.sheet,"",17,ui.INK)
	message.custom_minimum_size = Vector2(510,48)
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var keyboard := HBoxContainer.new()
	ui.sheet.add_child(keyboard)
	for i in 4:
		var key: Button = ui.button(keyboard,"%d    /    %s"%[i+1,PITCH[i]],strike.bind(i))
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strings.append(key)
		var player := AudioStreamPlayer.new()
		player.stream = NOTES[i]
		player.volume_db = -7.
		player.max_polyphony = 3
		add_child(player)
		voices.append(player)
	together = ui.button(ui.sheet,"",toggle_duet)
	ui.button(ui.sheet,"Listen again    /    L",listen,ui.RED)
	count = ui.button(ui.sheet,"",browse)
	ui.button(ui.sheet,"Back to the "+("duets" if pairs else ("songbook" if book else "guest"))+"    /    Esc",leave,ui.INK)
	lesson = ui.song_slot if book else trip.lesson(ui.picnic_town)
	load_tune(lesson,pairs)

func leave():
	if from_book: ui.song_slot = slot
	ui.open("duets" if from_duets else ("songbook" if from_book else "picnic_guest"))

func toggle_duet():
	var trip = ui.s.picnic
	if not trip.paired(slot):
		playing = -1
		message.text = "Learn both Game and Music with "+ui.s.letters.WRITERS[slot/2]+" to play together."
		queue_redraw()
		return
	load_tune(slot,not duet)

func load_tune(index: int, paired := false):
	var trip = ui.s.picnic
	slot = index
	duet = paired
	if duet and voices.size()==NOTES.size():
		for chord in GUITAR:
			var guitar := AudioStreamPlayer.new()
			guitar.stream = chord
			guitar.volume_db = -12.
			guitar.max_polyphony = 2
			add_child(guitar)
			voices.append(guitar)
	for voice in voices: voice.stop()
	melody = trip.medley(ui.s,slot) if duet else trip.tune(ui.s,slot)
	title.text = trip.PLANS[slot/2][slot%2][0]
	author.text = ui.s.letters.WRITERS[slot/2]+"    •    "+("Game" if slot%2==0 else "Music")
	if duet: author.text += " first    /    Duet"
	cursor = 0
	update_count()
	listen()

func update_count():
	var trip = ui.s.picnic
	var action := "Back to solo" if duet else ("Replay duet" if trip.duets & (1<<slot) else "Play duet")
	if not trip.paired(slot): action = "How to unlock a duet"
	together.text = action+"    /    D    •    %d of 18 played"%trip.performed()
	if from_duets:
		together.text = action+"    /    D"
		count.text = "Next duet    /    %d of 18 played"%trip.performed()
		return
	var more: int = trip.songs & ~(1<<lesson)
	count.text = ("Next tune" if more else "Start over")+"    /    %d of 18 learned"%trip.learned()

func browse():
	var trip = ui.s.picnic
	for step in range(1,19):
		var next := (slot+step)%18
		if from_duets:
			if not trip.paired(next): continue
			load_tune(next,true)
			return
		if next==lesson or trip.songs & (1<<next):
			load_tune(next)
			return

func sound(i: int, beat: int):
	if ui.game.muted: return
	voices[i].play()
	# Let the previous chord ring across the next thumb stroke.
	if duet and beat in [0,2,5,7,10,11] and i+1==int(melody[beat]):
		voices[NOTES.size()+HARMONY[i]].play()

func listen():
	if cursor==melody.length(): cursor = 0
	playing = 0
	wait = 0.
	message.text = "Follow the notes, then answer with keys 1–4 or a click."
	_process(0.)

func _process(delta):
	if playing<0 or not is_visible_in_tree(): return
	wait -= delta
	if wait>0.: return
	if playing==melody.length():
		playing = -1
		message.text = "Your turn. Take your time. L plays the tune again."
	else:
		sound(int(melody[playing])-1,playing)
		wait = BEATS[playing-5 if duet and playing>=5 else playing]
		playing += 1
	queue_redraw()

func strike(i: int):
	playing = -1
	if cursor==melody.length(): cursor = 0
	sound(i,cursor)
	if i+1!=int(melody[cursor]):
		message.text = "Try key "+melody[cursor]+" here. Your earlier notes still count."
	else:
		cursor += 1
		if cursor==melody.length():
			var trip = ui.s.picnic
			if duet:
				if trip.perform(slot):
					ui.game.store_progress()
					update_count()
				message.text = trip.DUETS[slot/2][slot%2]
				queue_redraw()
				return
			if slot==trip.lesson(slot/6) and not (trip.songs & (1<<slot)):
				trip.songs |= 1<<slot
				ui.game.store_progress()
				update_count()
			message.text = ui.s.letters.WRITERS[slot/2]+" joins in. You know all seven notes."
		else:
			message.text = "Keep going. L repeats the whole tune."
	queue_redraw()

func _draw():
	var pitch_step := 19.
	for i in 4:
		var y := 85.-i*pitch_step
		draw_line(Vector2(12,y),Vector2(size.x-12,y),Color("c5a577"),2.)
	var font := get_theme_default_font()
	for i in melody.length():
		var p := Vector2((i+0.5)*size.x/melody.length(),85.-(int(melody[i])-1)*pitch_step).round()
		var active := i==playing-1 if playing>=0 else i==cursor
		var done := i<playing if playing>=0 else i<cursor
		if active: draw_circle(p,21. if duet else 23.,Color(ui.HONEY),true,-1,true)
		draw_circle(p,18.,Color(ui.RED if active else (ui.GREEN if done else ui.INK)),true,-1,true)
		draw_string(font,p+Vector2(-17,6),melody[i],HORIZONTAL_ALIGNMENT_CENTER,34,18,Color(ui.CREAM))

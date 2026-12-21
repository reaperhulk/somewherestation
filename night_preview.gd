extends "res://site_work.gd"

# A rehearsal has no trip clock, whistle, fare or publication.
var ticket
var previous := []
var light := 0.
var visits := preload("res://night_visits.gd").new()
var heading: Label
var story: Label
var listen: Button
var elapsed := 4.
var latency := 0.

func begin(g, i: int):
	game = g
	var ui = g.desk
	ticket = ui.dedication_ticket
	previous = g.view_book.snapshot(g)
	light = g.evening
	g.evening = 1.
	g.lighting()
	ui.shade.hide()
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425fa",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",7)
	heading = ui.label(stack,"",18,ui.HONEY,true)
	story = ui.label(stack,"",17,ui.CREAM)
	story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",8)
	ui.button(row,"←   Previous",step.bind(-1))
	ui.button(row,"→   Next",step.bind(1))
	listen = ui.button(row,"Space   Listen",play)
	ui.button(row,"Return   Pick + town view",choose.bind(true),ui.RED)
	ui.button(row,"T   Pick + train view",choose.bind(false))
	ui.button(row,"Esc   Ticket",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.focus_mode = Control.FOCUS_NONE
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_top = -145
	offset_bottom = -18
	latency = AudioServer.get_output_latency()
	browse(i)

func step(direction: int):
	browse(posmod(index+direction,9))

func browse(i: int):
	ticket.stop_phrase()
	elapsed = 4.
	visits.clear(game)
	index = i
	var s = game.service
	visits.stops = [i]
	visits.frame(game,0)
	visits.pan(game,.5)
	game.update_view()
	var note := visits.caption(s,0,s.charter.punch_story(s,i))
	var shot := "Town view" if s.charter.town_views & (1<<i) else "Train view"
	if game.desk.night_picks[i/3]==i: shot += "    •    On ticket"
	heading.text = "%d of 9    /    %s    •    %s"%[i+1,note[0],shot]
	story.text = note[1]
	listen.text = "Space   Preview" if game.porch_music.unavailable(game) else "Space   "+ticket.Score.VOICES[i]

func play():
	ticket.audition(index)
	elapsed = 0.
	visits.solo = index==6

func _process(delta: float):
	if elapsed>=4.: return
	var music = game.porch_music
	if ticket.phrase and music.playing and music.stream==ticket.phrase:
		elapsed = clampf(music.get_playback_position()+AudioServer.get_time_since_last_mix()-latency,0.,4.)
	else:
		elapsed = minf(4.,elapsed+delta)
	visits.pan(game,smoothstep(0.,4.,elapsed))
	if visits.solo:
		if elapsed<4.: visits.play(game,elapsed)
		else: game.bend_stop.town.conduct(1,0.)
	game.update_view()

func choose(town: bool):
	var book = game.service.charter
	if town: book.town_views |= 1<<index
	else: book.town_views &= ~(1<<index)
	ticket.entry = index
	if game.desk.night_picks[index/3]!=index: ticket.mark(false)
	else: game.desk_sound(game.PUNCH)
	game.store_progress()
	leave(true)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_LEFT: step(-1)
		KEY_RIGHT: step(1)
		KEY_SPACE: play()
		KEY_ENTER,KEY_KP_ENTER: choose(true)
		KEY_T: choose(false)
		KEY_ESCAPE: leave(false)
		KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9: browse(event.keycode-KEY_1)

func leave(_keep: bool):
	if game.site_work!=self: return
	set_process(false)
	ticket.stop_phrase()
	visits.clear(game)
	if visits.glow: visits.glow.queue_free()
	game.site_work = null
	game.evening = light
	game.lighting()
	game.desk.controls.show()
	game.desk.shade.show()
	game.view_book.apply_view(previous,game)
	ticket.queue_redraw()
	hide()
	queue_free()

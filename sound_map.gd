extends "res://class_map.gd"

# Inés plays the first route in train order, then doubles back.
const WALKS := [[0,1,2],[2,0,2,1],[1,0,1,2,0]]
const SOUNDS := ["Bell","Bees","Chain"]
const CUES := [preload("res://audio/atlas_bell.wav"),preload("res://audio/atlas_bees.wav"),preload("res://audio/atlas_chain.wav")]
const BEAT := 1.12
var game
var atlas
var voice := AudioStreamPlayer.new()
var line: Label
var listen: Button
var walk := 0
var cursor := 0
var playing := false
var answering := false
var delay := 0.
var lit := -1

func attach(ui,book):
	game = ui.game
	atlas = book
	walk = atlas.echoes%3
	voice.volume_db = -10
	add_child(voice)
	set_process(false)
	visibility_changed.connect(on_visibility)
	line = ui.label(ui.sheet,"",17,ui.INK)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	listen = ui.button(row,"Listen",start,ui.RED)
	listen.custom_minimum_size.x = 186
	for i in 3:
		var key = ui.button(row,SOUNDS[i],tap.bind(i))
		key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text = "Try each sound. Then listen and echo Inés." if atlas.echoes<3 else "Three walks learned. Inés taps them out for her father."
	prompt()

func prompt():
	listen.text = "Listen    /    %d sounds"%WALKS[walk].size()

func on_visibility():
	if is_visible_in_tree(): return
	voice.stop()
	set_process(false)

func start():
	cursor = 0
	playing = true
	answering = false
	listen.text = "Hear again"
	cue()
	set_process(true)

func cue():
	var town: int = stops[WALKS[walk][cursor]]
	line.text = "Inés    •    %d of %d    /    %s"%[cursor+1,WALKS[walk].size(),SOUNDS[town]]
	ring(town)
	delay = BEAT

func ring(town: int):
	lit = town
	queue_redraw()
	if game.muted or not (game.persist or game.record_train): return
	voice.stream = CUES[town]
	voice.play()

func _process(delta: float):
	delay -= delta
	if delay<.32 and lit>=0:
		lit = -1
		queue_redraw()
	if delay>0: return
	if playing:
		cursor += 1
		if cursor<WALKS[walk].size():
			cue()
			return
		playing = false
		answering = true
		cursor = 0
		line.text = "Your turn. Play the %d sounds in order."%WALKS[walk].size()
	set_process(false)

func tap(town: int):
	if playing: return
	ring(town)
	delay = .79
	set_process(true)
	if not answering:
		line.text = "%s    /    %s"%[game.service.TOWNS[town],SOUNDS[town]]
		return
	var route: Array = WALKS[walk]
	if town!=stops[route[cursor]]:
		cursor = 0
		line.text = "Try from the start, or listen again."
		return
	cursor += 1
	if cursor<route.size():
		line.text = "%s    •    %d of %d    /    Keep going."%[SOUNDS[town],cursor,route.size()]
		return
	answering = false
	if walk==atlas.echoes:
		atlas.echoes += 1
		game.store_progress()
	line.text = ["Her father taps along on the flour tin.","He knows the river by the second link.","He plays the whole walk back to her."][walk]
	walk = (walk+1)%3
	prompt()

func _draw():
	super()
	if lit>=0:
		draw_circle(POINTS[lit],26,RUST,false,4,true)

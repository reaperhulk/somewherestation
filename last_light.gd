extends AudioStreamSynchronized

# One clock for all the players. Dropping a part only changes its gain.
const PARTS := ["Guitar","Harmonica","Mandolin","Upright bass","Fiddle"]
const OPEN := [0,2,3,1,4]
const GAIN := [0.,-2.,-4.,-3.,-4.]
var enabled := [true,true,true,true,true]
var buttons := []

func _init():
	stream_count = PARTS.size()
	set_sync_stream(0,preload("res://audio/light_guitar.ogg"))
	set_sync_stream(1,preload("res://audio/light_harmonica.ogg"))
	set_sync_stream(2,preload("res://audio/light_mandolin.ogg"))
	set_sync_stream(3,preload("res://audio/light_bass.ogg"))
	set_sync_stream(4,preload("res://audio/light_fiddle.ogg"))

func mix(level: int):
	var voices := 0
	for i in PARTS.size():
		if level>=OPEN[i] and enabled[i]: voices += 1
	if not voices:
		enabled[0] = true
		voices = 1
	var trim := linear_to_db(1./sqrt(float(voices)))
	for i in PARTS.size():
		var unlocked: bool = level>=OPEN[i]
		var audible: bool = unlocked and enabled[i]
		set_sync_stream_volume(i,GAIN[i]+trim if audible else -100.)
		if buttons.is_empty() or not is_instance_valid(buttons[i]): continue
		var status := ("Solo" if voices==1 else "In") if audible else "Out"
		if not unlocked: status = ["","Open the general store","Open the Copper Hotel","Open the freight office","Light Main Street"][i]
		buttons[i].text = "%d    %s    /    %s"%[i+1,PARTS[i],status]
		buttons[i].disabled = not unlocked or (audible and voices==1)

func toggle(ui, i: int):
	if buttons[i].disabled: return
	enabled[i] = not enabled[i]
	mix(ui.s.level)

func play_music(ui, outside: bool):
	var game = ui.game
	var player = game.porch_music
	if player.unavailable(game): return
	mix(ui.s.level)
	if not outside or not player.playing or player.stream!=self:
		player.begin(game,self)
	if outside:
		ui.close()
		game.sunset = true
		game.postcard_view()

func page(ui):
	var game = ui.game
	var player = game.porch_music
	ui.heading("Last Light")
	ui.copy([
		"The guitarist sits on the depot steps, keeping time with one dusty boot.",
		"A freight hand plucks the big bass. The guitarist feels the beat through the depot steps.",
		"A harmonica answers from the store. The guitarist plays the opening bars again, just to hear the reply.",
		"From the hotel balcony a mandolin picks up the tune. Down on the depot steps, the guitarist tips his hat.",
		"Julián tunes his fiddle under the first street lamp. By the last note, the whole block is playing."
	][ui.s.level])
	if game.muted or not player.level:
		ui.copy("Turn on Sound and Station music in Settings to hear the players.")
	elif game.band.playing:
		ui.copy("The band is still playing. Come back after the concert.")
	else:
		ui.copy("Play the tune, then use 1–5 to bring players in and out. Keep at least one part in.")
	buttons.clear()
	for i in PARTS.size():
		buttons.append(ui.button(ui.sheet,"",toggle.bind(ui,i)))
	mix(ui.s.level)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	var play = ui.button(row,"Play from the start",play_music.bind(ui,false),ui.RED)
	var dusk = ui.button(row,"Listen at dusk",play_music.bind(ui,true))
	for button in [play,dusk,ui.button(row,"Stop music",player.silence)]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play.disabled = player.unavailable(game)
	dusk.disabled = play.disabled
	ui.button(ui.sheet,"Back to the railway    /    Esc",ui.close,ui.INK)

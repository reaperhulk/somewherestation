extends AudioStreamSynchronized

# All four parts run on one clock. Only the gains change when a player
# sits out, so a returning instrument can enter halfway through a phrase.
const PARTS := ["Depot guitar","Clinic cornet","School flute","Bean tin"]
var buttons := []

func _init():
	stream_count = PARTS.size()
	for i in stream_count:
		set_sync_stream(i,load("res://audio/harvest_%s.ogg"%["guitar","cornet","flute","tin"][i]))

func mix(mask: int):
	for i in stream_count:
		var playing := bool(mask & (1<<i))
		set_sync_stream_volume(i,0. if playing else -100.)
		if buttons.is_empty() or not is_instance_valid(buttons[i]): continue
		var solo := mask==(1<<i)
		buttons[i].text = "%d    %s    /    %s"%[i+1,PARTS[i],"Solo" if solo else ("In" if playing else "Out")]
		buttons[i].disabled = solo

func toggle(ui, i: int):
	var next: int = ui.s.seeds.parts ^ (1<<i)
	if not next: return
	ui.s.seeds.parts = next
	mix(next)
	ui.game.store_progress()

func play(game):
	if game.service.seeds.dates.size()!=4 or game.porch_music.unavailable(game): return
	mix(game.service.seeds.parts)
	game.porch_music.begin(game,self)

func page(ui):
	var music = ui.game.porch_music
	ui.heading("Rattle of the Pods")
	ui.copy("The children save one tin of beans for the band. A shake on the way up, a softer one on the way down.")
	if ui.game.muted or not music.level:
		ui.copy("Turn on Sound and Station music in Settings to listen. Use 1–4 to choose who plays.")
	else:
		ui.copy("Use 1–4 to change the quartet as it plays. The Flyer will use your arrangement on its next trip.")
	buttons.clear()
	for i in stream_count:
		buttons.append(ui.button(ui.sheet,"",toggle.bind(ui,i)))
	mix(ui.s.seeds.parts)
	ui.button(ui.sheet,"Play the harvest tune",play.bind(ui.game),ui.RED).disabled = music.unavailable(ui.game)
	ui.button(ui.sheet,"Listen to A Pocketful of Seeds",ui.s.seeds.listen.bind(ui.game)).disabled = music.unavailable(ui.game)
	ui.button(ui.sheet,"Stop music",music.silence)
	ui.button(ui.sheet,"Back to the Flyer",ui.open.bind("flyer"),ui.INK)

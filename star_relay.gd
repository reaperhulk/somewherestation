extends RefCounted

# Each freight destination supplies the passenger on the following leg.
# The first split booking determines a closed circuit through all three towns.
const PAGE := 6
const STARTS := [1,2,3,5,6,7]
const GLASS := ["Ruby","Jade","Cobalt"]
const REPLIES := [
	"The surveyor held a red pane over the pocket mirror. A red spot danced on my shovel all the way up the grade.",
	"The orchard keeper cut a leaf from a broken green bottle. You can see a little bubble caught in its stem.",
	"The tinsmith brought blue glass from a lamp. He backed it with a scrap of the engineer’s old watch case."
]
var first := -1
var days := []
var display := 0

func unlocked(s) -> bool:
	return s.celebrated and s.register.leaves[PAGE]>0

func leg(key: int, step: int) -> int:
	var a := key/3
	var b := key%3
	var c := 3-a-b
	return [key,b*3+c,c*3+a][step]

func next() -> int:
	return leg(first,days.size()) if first>=0 and days.size()<3 else -1

func pack() -> Array:
	return [first,days.duplicate(),display]

func restore(s, data: Variant):
	first = -1
	days.clear()
	display = 0
	if not unlocked(s) or not data is Array or data.size()!=3: return
	if not data[0] is int or data[0] not in STARTS: return
	if not data[1] is Array or data[1].size()>3: return
	var previous: int = s.register.leaves[PAGE]
	for step in data[1].size():
		var date = data[1][step]
		if not date is int or date<=previous or date>=s.day: return
		if not s.parcels.consistent(s,date,leg(data[0],step)): return
		previous = date
	first = data[0]
	days = data[1].duplicate()
	if days.size()==3 and data[2] is int and data[2] in range(6): display = data[2]

func deliver(s, notes: Array):
	if not unlocked(s) or next()!=s.manifest[0]*3+s.manifest[1]: return
	var town: int = s.manifest[0]
	days.append(s.day)
	notes.append("A borrowed star    •    "+GLASS[town]+"    /    "+REPLIES[town])

func inlays() -> Vector3:
	var colors := Vector3.ZERO
	for i in days.size():
		var step := posmod(display%3+(-i if display>=3 else i),3)
		colors[i] = leg(first,step)/3+1
	return colors

func choose(ui, key: int):
	if not days.is_empty() or not unlocked(ui.s) or key not in STARTS+[-1]: return
	first = key
	ui.game.store_progress()
	ui.open("relay")

# Four equal-length sections share a downbeat and end at silence.
# Copy only the earned calls, then the crew's reply. Keep music out of saves.
const SECONDS := 4.
var performance: AudioStreamWAV

func score() -> AudioStreamWAV:
	var master: AudioStreamWAV = load("res://audio/mirror.wav")
	var source := master.data
	var size := source.size()/4
	var pcm := PackedByteArray()
	var order := inlays()
	for i in days.size():
		var key := int(order[i])-1
		pcm.append_array(source.slice(key*size,(key+1)*size))
	pcm.append_array(source.slice(3*size))
	var tune := AudioStreamWAV.new()
	tune.format = master.format
	tune.stereo = master.stereo
	tune.mix_rate = master.mix_rate
	tune.data = pcm
	return tune

func play(ui):
	var player = ui.game.porch_music
	if days.is_empty() or player.unavailable(ui.game): return
	performance = score()
	player.begin(ui.game,performance)
	ui.view(ui.game.tender_view)

func shine(seconds: float, count: int) -> Vector3:
	var light := Vector3.ZERO
	if seconds<0. or seconds>=SECONDS*(count+1): return light
	var index := int(seconds/SECONDS)
	var phase := fposmod(seconds,SECONDS)
	var beat := fposmod(phase*1.5,1.)
	var intensity := (.38+.62*(1.-smoothstep(.05,.76,beat)))*smoothstep(0.,.05,phase)*(1.-smoothstep(3.62,4.,phase))
	if index<count:
		light[index] = intensity
	else:
		# The crew answer with all installed stars together.
		for i in count: light[i] = intensity
	return light

func sync(player: AudioStreamPlayer, bunker):
	if player.stream!=performance or not player.playing:
		performance = null
		bunker.illuminate(Vector3.ZERO)
		return
	# A departure may add another star before this arrangement ends.
	var calls := roundi(performance.get_length()/SECONDS)-1
	bunker.illuminate(shine(player.get_playback_position(),calls))

func stop(ui):
	if performance and ui.game.porch_music.stream==performance:
		ui.game.porch_music.silence()
		sync(ui.game.porch_music,ui.game.cars[1].bunker)

func arrange(ui, reverse: bool):
	if days.size()!=3: return
	stop(ui)
	display = (display+3)%6 if reverse else display/3*3+(display+1)%3
	ui.game.cars[1].bunker.decorate(inlays())
	ui.game.store_progress()
	ui.open("relay")

func page(ui):
	var s = ui.s
	ui.heading("A borrowed star    /    %d of 3"%days.size())
	if first<0:
		ui.copy("“Can we keep that flash of light?” The crew have saved three settings on the tender. Choose the first train. Each freight town sends the next maker, until the last crate goes home.")
		ui.copy("Passengers first, freight second. The makers set ruby red for Red Bluff, jade green for Cottonwood and cobalt blue for Silver Bend.")
		for town in 3:
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			for key in STARTS:
				if key/3!=town: continue
				var title: String = s.TOWNS[town]+"  →  "+s.TOWNS[key%3]
				ui.button(row,title,choose.bind(ui,key)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		for i in 3:
			var key := leg(first,i)
			var town := key/3
			var route: String = s.TOWNS[town]+" passengers  ·  "+s.TOWNS[key%3]+" freight"
			if i<days.size():
				ui.label(ui.sheet,GLASS[town]+"    /    Day %d"%days[i],16,ui.RED,true)
				ui.copy(REPLIES[town])
			elif i==days.size():
				ui.copy("Bring the "+GLASS[town].to_lower()+" glass next. Other trains can run in between.")
				if s.available_pair(town,key%3):
					ui.button(ui.sheet,"Preview    /    "+route,ui.preview_route.bind(key),ui.RED)
				else:
					ui.copy(route+"    /    Deliver or cancel the donation first.")
			else:
				ui.label(ui.sheet,"%d    %s"%[i+1,route],16,ui.GREEN)
		if days.is_empty(): ui.button(ui.sheet,"Change the first train",choose.bind(ui,-1))
		if days.size()==3:
			var colors := inlays()
			ui.copy("Three flashes came back from the hill. The surveyor saw us.    /    "+GLASS[int(colors.x)-1]+" · "+GLASS[int(colors.y)-1]+" · "+GLASS[int(colors.z)-1])
			var row := HBoxContainer.new()
			ui.sheet.add_child(row)
			ui.button(row,"Rotate colors",arrange.bind(ui,false)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.button(row,"Reverse direction",arrange.bind(ui,true)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bar := HBoxContainer.new()
		ui.sheet.add_child(bar)
		if not days.is_empty():
			var player = ui.game.porch_music
			ui.button(bar,"Play Mirror Waltz",play.bind(ui),ui.RED).disabled = player.unavailable(ui.game)
			if performance and player.stream==performance and player.playing:
				ui.button(bar,"Stop music",stop.bind(ui))
		ui.button(bar,"Ride beside the tender",ui.view.bind(ui.game.tender_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"Back to the notebook",ui.open.bind("notebook"),ui.INK)

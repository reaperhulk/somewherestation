extends Control

# Local fair guests signal at the two old landings. A call is played in
# yards, so coasting gives the player more time between whistle pulls.
const Landing = preload("res://flag_stops.gd")
const PHRASES := [[13.,4.],[17.,10.,3.],[15.,4.],[16.,8.,2.],[12.,3.],[17.,11.,3.]]
const TONES := [[0,4],[4,2,0],[2,7],[7,4,2],[4,7],[0,4,7]]
const MARGIN := 1.95
const WHO := [2,2,5,5,6,4]
var winner := -1
var played := 0
var missed := false
var group := 0
var gap := 0.
var whistle: Button

static func offers(s, pair: Array) -> Array:
	var result := []
	if not s.fair.opened or s.fair.flags.commission>=0 or s.album.selected>=0: return result
	for i in s.fair.flags.openings(s,pair[0],pair[1]):
		var side: int = i/3%2
		result.append({"side":side,"at":Landing.DISTANCES[side],"design":i,"index":WHO[i/3],"load":s.fair.GUESTS[i/6][side]})
	return result

func begin(cab):
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size.y = 32
	var stack = cab.buttons.get_parent()
	stack.add_child(self)
	stack.move_child(self,1)
	cab.scale_line.hide()
	cab.add_key("X    Whistle",cab.sound_call,cab.game.desk.RED)
	whistle = cab.buttons.get_child(-1)

func ready_for_note() -> bool:
	return not missed and played<PHRASES[group].size() and absf(gap-PHRASES[group][played])<=MARGIN

func sound(cab):
	# The normal greeting is a pair of short steam puffs. Transpose one
	# greeting for each successful mark, in the group's own intervals.
	if not ready_for_note() or cab.speed<=0.:
		# A repeated tap on the same band is harmless. Keep the rests
		# between notes quiet once a phrase has begun.
		if played>0 and played<PHRASES[group].size() and gap<PHRASES[group][played-1]-MARGIN:
			missed = true
			display(cab)
		cab.game.whistle(true)
		return
	cab.game.mechanism.smoke.pull(true)
	cab.game.desk_sound(preload("res://audio/greeting.wav"),pow(2.,TONES[group][played]/12.))
	var call: Dictionary = cab.flags.calls.front()
	var cloth = cab.flags.posts[call.side][0].get_child(0)
	cloth.material_override.set_shader_parameter("solo",Vector2(call.design,1.))
	cloth.create_tween().tween_property(cloth.material_override,"shader_parameter/solo",Vector2(call.design,0.),.36)
	played += 1
	display(cab)

func display(cab):
	var call: Dictionary = cab.flags.calls.front()
	group = call.design/3
	gap = call.at-cab.metres
	var phrase: Array = PHRASES[group]
	var cue := "Tap X once per gold band"
	if missed: cue = "Missed a note"
	elif played==phrase.size(): cue = "Call complete    •    Roll past the flag"
	elif cab.speed<=0.: cue = "Power to roll    •    X on gold"
	elif ready_for_note(): cue = "Whistle now    /    X"
	cab.label.text = call.load+"    •    "+cue
	cab.report.text = "%d / %d    •    %.1f yd/s    •    %.1f yd left"%[played,phrase.size(),cab.speed,gap]
	cab.pass_button.text = "2    Pass for\n"+(cab.flags.calls[1].load if cab.flags.calls.size()>1 else "Depot")
	whistle.modulate = Color("ffce78") if ready_for_note() else Color.WHITE
	queue_redraw()

func advance(cab):
	var call: Dictionary = cab.flags.calls.front()
	gap = call.at-cab.metres
	var phrase: Array = PHRASES[group]
	if played<phrase.size() and gap<phrase[played]-MARGIN: missed = true
	if gap>0.: return
	if not missed and played==phrase.size() and award(cab.game.service,call.design):
		cab.flags.lower(call.side,true)
		if cab.flags.calls.size()>1: cab.flags.lower(cab.flags.calls.back().side,false)
		cab.flags.calls.clear()
		cab.game.engine_bell.pull(true)
		cab.game.new_pennant = winner
		cab.game.store_progress()
		cab.pass_button.text = "2    Read pennant"
		reset(cab)
	else:
		cab.pass_flag()

func award(s, index: int) -> bool:
	if winner>=0 or s.register.entries.is_empty(): return false
	var row: Dictionary = s.register.entries[0]
	var flags = s.fair.flags
	if row.train!="local" or row.day!=s.day-1 or row.day in flags.dates: return false
	if not s.fair.opened or flags.commission>=0 or not flags.eligible(s,index): return false
	if row.pair!=[index/6,index%3]: return false
	winner = index
	flags.dates[index] = row.day
	s.last_report = "Whistle call    •    "+flags.STORIES[index][0]+"    /    %d of 18 pennants"%flags.count()
	row.notes.append(s.last_report)
	return true

func reset(cab):
	played = 0
	missed = false
	if not cab.flags.calls:
		hide()
		whistle.hide()
		cab.scale_line.show()

func read_story(ui):
	var fair = ui.s.fair
	var entry: Array = fair.flags.STORIES[winner]
	ui.heading(entry[0])
	ui.label(ui.sheet,fair.GUESTS[winner/6][winner/3%2]+"    /    "+ui.s.TOWNS[winner%3]+" cloth",19,ui.RED,true)
	ui.copy(entry[1])
	ui.copy("Find the new pennant on Main Street after arrival.    •    %d of 18 sewn"%fair.flags.count())
	ui.button(ui.sheet,"Back to the train    /    Esc",ui.close)

func _draw():
	var span := maxf(20.,gap)
	var unit := (size.x-32.)/span
	var mid := size.y*.5
	var x := 16.+unit*(span-gap)
	draw_line(Vector2(16,mid),Vector2(size.x-16,mid),Color("568581"),4.)
	for i in PHRASES[group].size():
		var at: float = 16.+unit*(span-PHRASES[group][i])
		var color := Color("65c7ac") if i<played else (Color("bb7863") if missed else Color("f2bd61"))
		draw_rect(Rect2(at-MARGIN*unit,4,2*MARGIN*unit,size.y-8),color)
		draw_circle(Vector2(at,mid),5.,Color("193735"))
	draw_line(Vector2(x,0),Vector2(x,size.y),Color.WHITE,5.)
	draw_circle(Vector2(x,mid),7.,Color.WHITE)

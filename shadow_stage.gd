extends Control

# A backlit paper screen. Draw only earned cutouts and animate the final show.
var picks := []
var clock := 0.
var music
var cue: Button
var tune: AudioStreamSynchronized
const PARTS := ["orchard","canyon","owl","rabbit","rain","wind"]
const PLAY := "Play Come Home Early    ·    18 s"
const INK := Color("2d2131")
const GOLD := Color("f6be68")
const VELVET := Color("802f2c")

func _ready():
	custom_minimum_size = Vector2(550,150)
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(picks.size()==3)

static func score(selection: Array) -> AudioStreamSynchronized:
	var song := AudioStreamSynchronized.new()
	song.stream_count = 3
	for i in 3:
		song.set_sync_stream(i,load("res://audio/shadow_"+PARTS[2*i+selection[i]]+".ogg"))
	return song

func controls(ui, row):
	music = ui.game.porch_music
	cue = ui.button(row,PLAY,toggle.bind(ui.game),ui.RED)
	cue.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cue.disabled = music.unavailable(ui.game)
	if ui.game.muted: cue.text = "Sound off    ·    M to unmute"
	elif not music.level: cue.text = "Station music off in Settings"
	visibility_changed.connect(func():
		if not is_visible_in_tree(): stop())
	tree_exiting.connect(stop)

func toggle(game):
	if tune:
		stop()
	elif not music.unavailable(game):
		tune = score(picks)
		cue.text = "Stop Come Home Early"
		clock = 0.
		music.begin(game,tune)
		queue_redraw()

func stop():
	if not tune: return
	if is_instance_valid(music) and music.stream==tune:
		music.silence()
		music.stream = music.porch
	tune = null
	if is_instance_valid(cue): cue.text = PLAY

func _process(delta):
	if not is_visible_in_tree(): return
	if tune and (not music.playing or music.stream!=tune): stop()
	if tune:
		clock = music.get_playback_position()
	else:
		clock += delta
	queue_redraw()

func cut(path: Array, dye := INK):
	draw_colored_polygon(PackedVector2Array(path),dye)

func oval(x: float,y: float,w: float,h: float,angle := 0.):
	draw_set_transform(Vector2(x,y),angle,Vector2(w,h))
	draw_circle(Vector2.ZERO,1.,INK)
	draw_set_transform(Vector2.ZERO)

func _draw():
	var w := size.x
	var mid := w*.5
	draw_rect(Rect2(0,0,w,150),Color("431e28"))
	draw_rect(Rect2(10,8,w-20,134),GOLD)
	for i in 14:
		draw_rect(Rect2(10,10+i*9,w-20,9),Color("ad4738").lerp(Color("ffda89"),float(i)/13.))
	draw_circle(Vector2(mid+62,61),31,Color("fff1b9"))
	for i in 29:
		draw_circle(Vector2(50+(i*71)%int(w-100),16+(i*37)%49),.9,Color("ffe9ac"))
	if picks.size():
		for side in [-1,1]:
			draw_set_transform(Vector2(mid,0),0.,Vector2(side,1))
			if picks[0]:
				cut([Vector2(35,123),Vector2(83,101),Vector2(101,97),Vector2(110,68),Vector2(151,66),Vector2(158,40),Vector2(216,37),Vector2(223,72),Vector2(mid-10,70),Vector2(mid-10,136),Vector2(35,136)],Color("803836"))
				cut([Vector2(84,136),Vector2(137,98),Vector2(174,94),Vector2(187,67),Vector2(mid-10,67),Vector2(mid-10,136)])
			else:
				for i in 3:
					var x := 119.+i*48
					draw_line(Vector2(x,129),Vector2(x+6,78-i*8),INK,8)
					for j in 5:
						var c := Vector2(x+6+cos(j*1.26)*19,77-i*8+sin(j*1.26)*12)
						draw_circle(c,19,INK)
						draw_circle(c+Vector2(4,7),3,VELVET)
			draw_set_transform(Vector2.ZERO)
	if picks.size()==3:
		for i in 36:
			var rain: bool = picks[2]==0
			var t := fposmod(float(i)*.618+clock*(.82 if rain else .28),1.)
			var p := Vector2(62+(i*113)%int(w-122)-18*t,22+88*t) if rain else Vector2(60+t*(w-140),31+i*29%76+sin(t*12+i)*4)
			draw_line(p,p+(Vector2(-2,7) if rain else Vector2(15,-2)),Color(1,.92,.71,.55),1.3,true)
	if tune:
		# One threaded bead per bar. The courier joins on bar five.
		for bar in 12:
			var bead := Vector2(mid-110+20*bar,17)
			draw_circle(bead,3. if bar==int(clock/1.5) else 1.7,GOLD if clock>=bar*1.5 else INK)
	var beat := clock*TAU if tune else clock*3.
	if picks.size()>1 and (not tune or clock>=6.):
		var x := mid+lerpf(-62.,31.,smoothstep(6.,11.,clock)) if tune else mid-15+sin(clock*1.5)*25
		var y := 88.+sin(beat*.5)*8
		if picks[1]:
			var rest := smoothstep(10.,11.,clock) if tune else 0.
			y = 111.-absf(sin(beat))*20*(1.-rest)
			oval(x,y,22,12)
			oval(x+16,y-12,11,10)
			for j in 2:
				# Pivot each ear at its root to answer the hammer strokes.
				var tap := maxf(0.,sin(beat*2.-j*PI))
				var angle := -.28-j*.4-rest*.62*tap*tap
				oval(x+16-j*3+sin(angle)*14,y-17-cos(angle)*14,4,17,angle)
				oval(x-6+j*20,y+10,10,3)
			draw_circle(Vector2(x-21,y-4),6,INK)
		else:
			for side in [-1,1]:
				oval(x+side*23,y-7,25,8,side*.55*sin(beat))
				draw_circle(Vector2(x+side*7,y-13),10,INK)
			oval(x,y,14,19)
			for side in [-1,1]: draw_circle(Vector2(x+side*7,y-13),3,GOLD)
		draw_rect(Rect2(x+13,y-3,16,10),GOLD)
		draw_polyline(PackedVector2Array([Vector2(x+13,y-3),Vector2(x+21,y+3),Vector2(x+29,y-3)]),INK,1.)
	draw_rect(Rect2(10,126,w-20,14),INK)
	for side in [-1,1]:
		draw_set_transform(Vector2(0 if side==1 else w,0),0.,Vector2(side,1))
		for i in 3:
			var d := 75-i*17
			cut([Vector2(9,9),Vector2(d,9),Vector2(d-8,44),Vector2(28-i*6,95),Vector2(d-22,139),Vector2(9,139)],VELVET.darkened(i*.18))
		draw_rect(Rect2(9,93,21,5),GOLD)
		draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(8,7,w-16,136),GOLD,false,2.)

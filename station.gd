extends Node3D

const Model = preload("res://model.gd")
var scenery := Model.new()
const SAVE := "user://station.cfg"
var persist := true
var service = preload("res://service.gd").new()
var path := Curve3D.new()
var cars := []
var mechanism := preload("res://motion.gd").new()
var sounds := AudioStreamPlayer.new()
var muted := false
var travelled := 0.0
var follow := false
const CAR_OFFSETS := [0.0, 2.91, 5.79, 9.34]
var camera := Camera3D.new()
var sun := DirectionalLight3D.new()
var focus := Vector3(0,1,1)
var yaw := -0.31
var pitch := 0.59
var distance := 46.0
var journey := 0.0
var moving := false
var evening := 0.0
var sunset := false
var lamps := []
var buttons := []
var status := Label.new()
var quality := 1
var args := OS.get_cmdline_user_args()
var frame := 0
var times := []
var last := 0
var peak_calls := 0
var peak_faces := 0

func _ready():
	add_child(scenery)
	scenery.landscape(path)
	for i in CAR_OFFSETS.size():
		var car := Model.new()
		add_child(car)
		if i==1:
			car.moving_stock = true
			car.tender()
		else:
			car.rolling_stock(i==0)
		cars.append(car)
	cars[0].add_child(mechanism)
	sounds.volume_db = -12
	add_child(sounds)
	add_child(camera)
	camera.fov = 37
	camera.attributes = CameraAttributesPractical.new()
	camera.environment = Environment.new()
	var env := camera.environment
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("30212a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d6e1ff")
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	add_child(sun)
	sun.rotation_degrees = Vector3(-32,-55,0)
	sun.light_color = Color("ffe7c8")
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 75
	for x in [-2.9,0.82]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffac52")
		lamp.omni_range = 3.4
		lamp.position = Vector3(x,1.74,5.85)
		lamps.append(lamp)
		add_child(lamp)
	sunset = "--dusk" in args
	evening = float(sunset)
	lighting()
	persist = not ("--bench" in args or "--smoke" in args or "--portrait" in args or "--integration" in args)
	if persist:
		quality = service.restore(SAVE)
		for level in range(1,service.level+1):
			build_shop(level)
	hud()
	if "--eco" in args:
		quality = 0
	if "--ultra" in args:
		quality = 2
	configure()
	refresh()
	update_view()
	if "--portrait" in args:
		follow = true
		pitch = 0.28
		distance = 10
		yaw = -0.52
		for i in 18:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("build/engine.png")
		get_tree().quit()
	if "--smoke" in args:
		for i in 4:
			act(i)
		if not moving or service.day!=2 or service.funds!=16:
			get_tree().quit(1)
			return
		act(4)
		_process(7.0)
		if not moving or mechanism.last_beat<=0:
			get_tree().quit(1)
			return
		_process(7.1)
		if moving or service.level!=1 or service.funds!=0 or buttons[0].disabled:
			get_tree().quit(1)
			return
		print("Station ready")
		get_tree().quit()

func hud():
	var layer := CanvasLayer.new()
	add_child(layer)
	var margin := MarginContainer.new()
	layer.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["top","bottom","left","right"]:
		margin.add_theme_constant_override("margin_"+side,24)
	var column := VBoxContainer.new()
	margin.add_child(column)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status.add_theme_font_size_override("font_size",21)
	status.add_theme_color_override("font_color",Color("ffedc7"))
	status.add_theme_constant_override("outline_size",5)
	status.add_theme_color_override("font_outline_color",Color("271917"))
	column.add_child(status)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(gap)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_child(row)
	row.add_theme_constant_override("separation",10)
	for i in 6:
		var button := Button.new()
		button.custom_minimum_size = Vector2(140,48)
		for state in ["normal","hover","pressed","disabled","focus"]:
			var style := StyleBoxFlat.new()
			style.bg_color = {"normal":"21483f","hover":"387363","pressed":"713921","disabled":"362b29cc","focus":"00000000"}[state]
			style.set_corner_radius_all(6)
			style.set_content_margin_all(12)
			if state=="focus":
				style.border_color = Color("f5bf75")
				style.set_border_width_all(2)
			button.add_theme_stylebox_override(state,style)
		button.pressed.connect(act.bind(i))
		row.add_child(button)
		buttons.append(button)

func play_effect(sample: AudioStream):
	if persist and not muted:
		sounds.stream = sample
		sounds.play()

func act(i):
	if i < 3 and not moving:
		if service.serve(i):
			play_effect(preload("res://audio/clack.wav"))
	elif i == 3 and not moving and service.dispatch():
		moving = true
		play_effect(preload("res://audio/whistle.wav"))
		if persist:
			sunset = true
	elif i == 4 and service.improve():
		build_shop(service.level)
		play_effect(preload("res://audio/bell.wav"))
	elif i == 5:
		quality = (quality+1)%3
		configure()
	refresh()
	if persist and service.save_game(SAVE,quality)!=OK:
		status.text += "   •   Could not save"

func build_shop(level: int):
	var shop := Model.new()
	add_child(shop)
	shop.house(-9+level*3.6,-1.8,3,1.8+level*0.25,["87442c","81917a","b85834","d4b36f"][level-1])
	shop.finish()

func configure():
	var shrubs := scenery.scatter.multimesh
	shrubs.visible_instance_count = int(shrubs.instance_count*[0.55,0.82,1.0][quality])
	get_viewport().scaling_3d_scale = [0.67,0.85,1.0][quality]
	get_viewport().msaa_3d = [0,0,2][quality]
	camera.environment.ssao_enabled = quality>0
	camera.attributes.dof_blur_far_enabled = quality>0
	camera.attributes.dof_blur_near_enabled = quality>0
	camera.attributes.dof_blur_amount = 0.033
	sun.directional_shadow_mode = [0,1,2][quality]

func refresh():
	var message = "Prepare the train for departure"
	if moving:
		message = "Next arrival on its way"
	elif service.done==7:
		message = "Ready to depart"
	if service.level==4:
		message += "   •   Town restored"
	status.text = "SOMEWHERE STATION     /     1887      •      Day %d      •      $%d\n%s" % [service.day,service.funds,message]
	for i in 3:
		buttons[i].disabled = moving or bool(service.done & (1<<i))
		buttons[i].text = service.TASKS[i] + (" ✓" if service.done & (1<<i) else "")
	buttons[3].text = "Depart   +$%d" % (16+4*service.level)
	buttons[3].disabled = moving or service.done!=7
	var level = service.level
	buttons[4].disabled = level==4 or service.funds<service.COSTS[level]
	buttons[4].text = "Town complete" if level==4 else "%s   $%d" % [service.PROJECTS[level],service.COSTS[level]]
	buttons[5].text = ["Eco","Balanced","Ultra"][quality]+"   /   Quality"

func lighting():
	var env := camera.environment
	env.background_color = Color("30212a").lerp(Color("1b1832"),evening)
	env.ambient_light_color = Color("d6e1ff").lerp(Color("94aaff"),evening)
	env.ambient_light_energy = lerpf(0.38,0.55,evening)
	sun.light_color = Color("ffe4b7").lerp(Color("ff9464"),evening)
	sun.light_energy = lerpf(1.03,0.24,evening)
	sun.rotation_degrees.x = lerpf(-29,-12,evening)
	for lamp in lamps:
		lamp.visible = evening>0.01
		lamp.light_energy = 3.0*evening

func _unhandled_input(event):
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F:
		follow = not follow
		if follow:
			distance = 10
			pitch = 0.27
			yaw = -0.44
		else:
			reset_view()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_M:
		muted = not muted
		if muted:
			sounds.stop()
			mechanism.exhaust.stop()
		else:
			play_effect(preload("res://audio/clack.wav"))
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_L:
		sunset = not sunset
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			yaw -= event.relative.x*0.006
			pitch = clampf(pitch+event.relative.y*0.005,0.16,1.3)
		elif event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			follow = false
			focus -= Basis(Vector3.UP,yaw)*Vector3(event.relative.x,0,event.relative.y)*distance*0.001
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(6,distance*0.9)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(65,distance*1.1)
	if event is InputEventKey and event.pressed and event.keycode==KEY_HOME:
		reset_view()

func reset_view():
	follow = false
	focus = Vector3(0,1,1)
	distance = 46
	pitch = 0.59
	yaw = -0.31

func update_view():
	var length := path.get_baked_length()
	var progress := length*smoothstep(0,1,journey)
	var metres := progress-travelled
	if metres < 0:
		metres += length
	mechanism.advance(metres,persist and not muted)
	travelled = progress
	for i in cars.size():
		var offset := fposmod(3.55-CAR_OFFSETS[i]+progress,length)
		cars[i].transform = path.sample_baked_with_rotation(offset,true).rotated_local(Vector3.UP,-PI/2)

	var heading := yaw
	if follow:
		focus = cars[0].position + Vector3.UP*1.25
		heading += cars[0].rotation.y
	camera.position = focus+Basis(Vector3.UP,heading)*Vector3(0,sin(pitch),cos(pitch))*distance
	camera.look_at(focus)
	camera.attributes.dof_blur_far_distance = distance*1.15
	camera.attributes.dof_blur_near_distance = distance*0.74

func _process(delta):
	scenery.fan.rotate_z(delta*0.56)
	if evening != float(sunset):
		evening = move_toward(evening,float(sunset),delta*0.45)
		lighting()
	if moving and not "--bench" in args:
		journey += delta/14
		if journey >= 1:
			journey = 0
			moving = false
			play_effect(preload("res://audio/bell.wav"))
			sunset = false
			refresh()
	if "--bench" in args:
		benchmark()
	update_view()

func benchmark():
	frame += 1
	if frame==1:
		for i in 4:
			act(i)
	var t := clampf((frame-12)/90.0,0,1)
	yaw = -0.31+t*1.5
	distance = 46-26*sin(t*PI)
	focus.z = 1+6*sin(t*PI)
	journey = t*0.4
	var now := Time.get_ticks_usec()
	if frame>12:
		times.append((now-last)/1000.0)
		peak_calls = maxi(peak_calls,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		peak_faces = maxi(peak_faces,Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	last = now
	if frame in [12,57,102] and "--capture" in args:
		get_viewport().get_texture().get_image().save_png("build/view-%d-%d.png"%[quality,frame])
		last = Time.get_ticks_usec()
	if frame==102:
		times.sort()
		print("BENCH preset=%d GPU=%s resolution=%s median_ms=%.2f p95_ms=%.2f peak_calls=%d peak_primitives=%d" % [quality,RenderingServer.get_video_adapter_name(),get_viewport().size,times[45],times[85],peak_calls,peak_faces])
		get_tree().quit()

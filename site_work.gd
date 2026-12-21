extends PanelContainer

# The two first-day freight tags can be fitted right at the delivery site.
# Preview geometry is temporary. A committed tag uses the normal save path.
const Model = preload("res://model.gd")
const STAKE := Vector3(-13.68,.82,5.09)
const GATE := Vector3(20.98,.85,1.35)
var game
var index: int
var pick := -1
var sample: Node3D
var options := []

static func install(game_node, i: int):
	var choice: int = game_node.service.tags.choices[i]
	if choice<0: return
	var parent: Node3D = game_node.survey if i==0 else game_node.cottonwood.plots
	# The lamp cap replaces the stake as the line reaches the creek.
	var west: bool = i==0 and game_node.bluff!=null
	if west: parent = game_node.bluff.stand
	if not parent or parent.has_node("FreightTag"): return
	var detail := make(i,choice)
	if west: detail.position = parent.BASE+Vector3.UP*1.51
	parent.add_child(detail)

static func make(i: int, choice: int) -> Node3D:
	var m := Model.new()
	m.name = "FreightTag"
	if i==0:
		m.position = STAKE
		m.part(Vector3(0,.08,0),Vector3(.063,.19,.063),"cf9857")
		if choice==0:
			m.part(Vector3(-.137,.16,0),Vector3(.35,.049,.052),"79402b")
			m.strut(Vector3(0,.028,0),Vector3(-.16,.15,0),.029,"9d5c2e")
			var p := Vector3(-.243,.132,0)
			m.part(p+Vector3.DOWN*.04,Vector3(.032,.09,.032),m.IRON,Vector3.ZERO,1)
			for j in 6:
				var d := .116+.112*pow(j/5.,2)
				m.part(p+Vector3.DOWN*(.086+.029*j),Vector3(d,.033,d),m.BRASS,Vector3.ZERO,1)
			m.part(p+Vector3.DOWN*.266,Vector3.ONE*.047,"623719",Vector3.ZERO,2)
		else:
			m.part(Vector3(0,.088,0),Vector3(.11,.086,.105),"f8eacf",Vector3.ZERO,2)
			for tail in 2:
				var tip := Vector3(-.025,.09,.028*tail)
				for j in 7:
					var angle := .26+tail*.66+.24*sin(j*1.4+tail)
					var step := Vector3(-.077,0,0).rotated(Vector3.BACK,angle)
					m.part(tip+step*.5,Vector3(.087,.068,.016),"fff8df" if j%2==0 else "f3e5cf",Vector3(.15,0,angle))
					tip += step
	else:
		m.position = GATE
		# Ben faces into the pen, left palm just above the rail.
		var arms := []
		m.figure(Vector3.ZERO,"b23d25","ecb358","bd764d",.81,false,"341f15",arms)
		var arm: Array = arms[1]
		var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
		var lift := Basis(Vector3.RIGHT,-1.86)
		var raise_arm := Transform3D(lift,shoulder-lift*shoulder)
		m.groups[1][arm[0]][0] = raise_arm*arm[1]
		m.groups[2][arm[2]][0] = raise_arm*arm[3]
		m.part(Vector3(0,.734,0),Vector3(.187,.022,.187),"6b3320",Vector3.ZERO,1)
		var face := Transform3D(Basis(Vector3.UP,PI),Vector3(19.83,.064,1.68)-GATE)
		for group in m.groups:
			for item in group: item[0] = face*item[0]
		m.set_meta("palm",GATE+m.groups[2][arm[2]][0].origin)
		m.part(Vector3(19.83,.032,1.68)-GATE,Vector3(.52,.064,.32),"825033")
		m.part(Vector3(0,.075,0),Vector3(.106,.23,.106),"794632")
		m.part(Vector3(0,.098,.09),Vector3(1.47,.355,.075),"6e3827")
		for y in [-.057,.253]:
			m.part(Vector3(0,y,.133),Vector3(1.45,.018,.015),"dfaa62")
		for side in [-1,1]:
			m.part(Vector3(.677*side,.098,.137),Vector3.ONE*.037,m.BRASS,Vector3.ZERO,2)
		var lettering := Label3D.new()
		lettering.position = Vector3(0,.098,.137)
		lettering.text = "BEN’S GATE" if choice==0 else "VISITORS WELCOME"
		lettering.font_size = 64
		lettering.pixel_size = .0031 if choice==0 else .00192
		lettering.modulate = Color("ffe1a2")
		lettering.outline_size = 0
		lettering.visibility_range_end = 18.
		m.add_child(lettering)
	m.finish()
	return m

func begin(g, i: int):
	game = g
	index = i
	var ui = game.desk
	ui.controls.hide()
	ui.add_child(self)
	add_theme_stylebox_override("panel",ui.box("142425f8",10,14))
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation",8)
	var tag: Array = ui.s.tags.TAGS[i]
	ui.label(stack,tag[0],18,ui.CREAM,true)
	var row := HBoxContainer.new()
	stack.add_child(row)
	row.add_theme_constant_override("separation",9)
	for n in 2:
		options.append(ui.button(row,str(n+1)+"    "+tag[n+1],try_on.bind(n)))
	ui.button(row,"Return    Keep this",leave.bind(true),ui.RED)
	ui.button(row,"Esc    Later",leave.bind(false),ui.INK)
	for b in row.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_left = 25
	offset_right = -25
	offset_bottom = -18
	offset_top = -126
	game.reset_view()
	game.focus = STAKE+Vector3(-.143,-.086,0) if i==0 else GATE
	game.distance = 2.31 if i==0 else 3.55
	game.pitch = .162
	game.yaw = -.24 if i==0 else .16
	game.update_view()
	try_on(0)

func try_on(n: int):
	if n==pick: return
	if sample: sample.free()
	pick = n
	sample = make(index,n)
	game.add_child(sample)
	for j in 2: options[j].modulate = Color("ffcc76") if j==n else Color.WHITE
	game.desk_sound(preload("res://audio/atlas_bell.wav") if index==0 and n==0 else game.TAG)

func handle(event):
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.keycode:
		KEY_1,KEY_LEFT: try_on(0)
		KEY_2,KEY_RIGHT: try_on(1)
		KEY_ENTER,KEY_KP_ENTER: leave(true)
		KEY_ESCAPE: leave(false)

func leave(keep: bool):
	if not game.site_work: return
	sample.free()
	var ui = game.desk
	if keep and ui.s.tags.choose(ui.s,index,pick):
		install(game,index)
		game.desk_sound(game.CHECK_MARK)
		game.store_progress()
	game.site_work = null
	hide()
	queue_free()
	ui.controls.show()
	game.show_first_site(index/3)
	ui.update()
	game.update_view()

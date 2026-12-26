extends "res://model.gd"

# A hand-held tinplate teaching model. Only two mesh batches are needed
# for the case and all six cars. Each notch exchanges one pair of cars.
const CREAM := "ffe8af"
const GOLD := "e6a449"
const EDGE := "431e16"
const INK := "192428"
const STEP := 1.16
var town: int
var order: Array
var origin := []
var pieces := []
var elapsed := 0.
var reversed := false
var running := false
var frame: Transform3D
var strip: PanelContainer
var dock: Control
var key: Button

func block(p: Vector3,w: float,h: float,d: float,color: String,angle := 0.):
	part(p,Vector3(w,h,d),color,Vector3(0,0,angle),5,2)

func disc(p: Vector3,r: float,color: String):
	part(p,Vector3(r,.013,r),color,Vector3(PI/2,0,0),1,2)

func build(g,source: int):
	town = source
	var c = g.service.council
	order = c.winter.PAIRING[source]
	var paint = g.landmarks[source].TRIM
	block(Vector3(0,0,-.048),1.44,.692,.091,EDGE)
	block(Vector3.ZERO,1.403,.652,.018,"233a38")
	for side in [-1,1]:
		block(Vector3(0,side*.331,.019),1.454,.056,.058,"9a4a24")
		block(Vector3(0,side*.356,.022),1.47,.016,.07,GOLD)
		block(Vector3(.704*side,0,.018),.056,.644,.062,"994420")
		block(Vector3(.671*side,0,.029),.013,.613,.042,GOLD)
		for y in [-.33,.33]:
			disc(Vector3(.702*side,y,.054),.031,GOLD)
			block(Vector3(.702*side,y,.062),.016,.004,.003,EDGE,.56)
	for row in 2:
		var y := .152-row*.298
		block(Vector3(0,y-.116,.029),1.342,.019,.036,GOLD)
		for i in 3:
			var p := Vector3((i-1)*.433,y,.052)
			origin.append(p)
			var first := [groups[5].size(),groups[1].size()]
			var coat: String = paint[source if row==0 else c.home]
			block(p,.375,.153,.055,coat)
			block(p+Vector3(0,.085,0),.406,.029,.074,INK)
			block(p+Vector3(0,.098,.001),.395,.008,.077,GOLD)
			block(p+Vector3(0,-.069,.024),.398,.023,.033,INK)
			block(p+Vector3(0,-.057,.033),.389,.006,.018,GOLD)
			for side in [-1,1]:
				block(p+Vector3(side*.17,.006,.03),.012,.127,.012,GOLD)
				block(p+Vector3(side*.117,.006,.03),.01,.15,.01,GOLD,side*.52)
				var wheel := p+Vector3(side*.129,-.074,.034)
				disc(wheel,.068,INK)
				disc(wheel+Vector3.BACK*.01,.045,"ae6124")
				disc(wheel+Vector3.BACK*.02,.022,GOLD)
			block(p+Vector3(0,.006,.032),.13,.103,.012,EDGE)
			for n in i+1:
				block(p+Vector3((n-i*.5)*.039,.006,.041),.025,.025,.008,CREAM,PI/4)
			var car := []
			for k in 2:
				var shape := 5 if not k else 1
				for j in range(first[k],groups[shape].size()):
					car.append([shape,j,groups[shape][j][0]])
			pieces.append(car)
	finish(true)
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame = g.camera.global_transform
	var depth: float = g.distance*.63
	global_transform = Transform3D(frame.basis.scaled(Vector3.ONE*depth*.58),frame*Vector3(0,g.camera.v_offset-.011*depth,-depth))
	# A small fill in the shade of the Cottonwood pantry.
	if town==1:
		var lamp := OmniLight3D.new()
		add_child(lamp)
		lamp.position = Vector3(-.12,.18,.96)
		lamp.omni_range = 1.6*depth*.58
		lamp.light_specular = 0.
		lamp.light_energy = .38*depth*depth
		lamp.light_color = Color("ffe6ca")
	var ui = g.desk
	dock = ui.controls.get_node("StationDock")
	dock.hide()
	strip = ui.panel(ui.controls,"142425f5",9)
	var row := HBoxContainer.new()
	strip.add_child(row)
	var title = ui.label(row,c.NAMES[town]+" to "+c.NAMES[c.home]+"    •    "+c.winter.EXCHANGE[town],18,ui.HONEY,true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	key = ui.button(row,"Space    Wind up",wind,ui.RED)
	key.custom_minimum_size.x = 192
	ui.button(row,"Tab    Put away",c.winter.visit.bind(ui,town),ui.GREEN)
	ui.button(row,"Return    Winter freight",ui.open.bind("winter"),ui.GREEN)
	for button in row.get_children():
		if button is Button: button.focus_mode = Control.FOCUS_NONE
	set_process(false)

func _exit_tree():
	if is_instance_valid(strip):
		strip.hide()
		strip.queue_free()
	if is_instance_valid(dock): dock.show()

func wind():
	if running: return
	elapsed = 0.
	running = true
	key.disabled = true
	set_process(true)
	get_parent().desk_sound(preload("res://audio/clock.wav"),1.2)

func _process(delta: float):
	var old := int(elapsed/STEP)
	elapsed = minf(3.*STEP,elapsed+delta)
	for i in range(old,mini(3,int(elapsed/STEP)+1)):
		var u := clampf(elapsed/STEP-i,0.,1.)
		var mix := smoothstep(.18,.82,u)
		var rise := smoothstep(0.,.18,u)-smoothstep(.82,1.,u)
		var a: int = order[i]
		var b := i+3
		var shift: Vector3 = (origin[b]-origin[a])*(1.-mix if reversed else mix)
		# The carriers pass on separate planes and bow apart at mid-stroke.
		shift += Vector3(.12,.074,0)*sin(PI*mix)
		move_car(a,shift+Vector3.BACK*.116*rise)
		move_car(b,-shift+Vector3.BACK*.224*rise)
	if int(elapsed/STEP)>old: get_parent().desk_sound(preload("res://audio/clack.wav"),.88+.13*old)
	if elapsed>=3.*STEP:
		reversed = not reversed
		running = false
		key.disabled = false
		key.text = "Space    Rewind" if reversed else "Space    Wind up"
		set_process(false)

func move_car(index: int,offset: Vector3):
	for item in pieces[index]:
		batches[item[0]].set_instance_transform(item[1],item[2].translated(offset))

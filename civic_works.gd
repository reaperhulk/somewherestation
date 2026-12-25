extends "res://model.gd"

# Branch coordinates, independent of the copy of the town seal on Main Street.
const SITES := [Vector3(-18.56,0,2.4),Vector3(23.7,0,9.08),Vector3(0,2.25,-15)]
const IVORY := "ffdc98"
const LACQUER := "972b22"
const PINE := "20544d"
const SLATE := "354046"
var level := 0
var signs := []

func hit_sign(camera: Camera3D,pixel: Vector2) -> bool:
	var origin := to_local(camera.project_ray_origin(pixel))
	var ray := global_basis.inverse()*camera.project_ray_normal(pixel)
	if ray.z>=0.: return false
	for rect in signs:
		if rect.intersects_ray(origin,ray)!=null: return true
	return false

func build(town: int, count: int):
	level = count
	position = SITES[town]
	if town==1: rotation.y = PI
	match town:
		0: foundry()
		1: packing()
		2: stage_house()
	street_details = true
	finish()
	for batch in get_children():
		if batch is MultiMeshInstance3D and batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			batch.visibility_range_end = 22.

func signboard(title: String, p: Vector3, width: float, paint: String):
	signs.append(AABB(p-Vector3(width*.5,.194,.04),Vector3(width,.388,.1)))
	part(p,Vector3(width,.33,.08),paint)
	for side in [-1,1]:
		part(p+Vector3(0,side*.164,0),Vector3(width+.05,.032,.105),BRASS)
		part(p+Vector3(side*(width*.5-.091),0,.043),Vector3(.078,.078,.012),BRASS,Vector3(0,0,PI/4),5)
	var ink := Label3D.new()
	ink.text = title
	ink.position = p+Vector3.BACK*.043
	ink.modulate = Color("ffe5ab")
	ink.font_size = 64
	ink.pixel_size = .0032
	ink.outline_size = 0
	ink.double_sided = false
	ink.visibility_range_end = 18.
	add_child(ink)

func sash(p: Vector3, width: float):
	part(p,Vector3(width,.61,.055),WOOD)
	part(p+Vector3.BACK*.032,Vector3(width-.08,.53,.016),"315056",Vector3.ZERO,5,2)
	for i in [-1,0,1]:
		part(p+Vector3(i*width*.29,0,.044),Vector3(.025,.56,.025),IVORY,Vector3.ZERO,5)
		part(p+Vector3(0,i*.267,.044),Vector3(width,.035,.028),IVORY,Vector3.ZERO,5)

func stack_at(x: float):
	var p := Vector3(x,0,-.44)
	part(p+Vector3.UP*1.51,Vector3(.44,3.02,.43),"9d482e",Vector3.ZERO,0,BRICK)
	for y in [2.42,2.87,3.]:
		part(p+Vector3.UP*y,Vector3(.49,.076,.48),SLATE)
	part(p+Vector3.UP*3.05,Vector3(.35,.024,.34),"31242a")

func foundry():
	part(Vector3(0,.13,0),Vector3(2.84,.34,2.43),"875032",Vector3.ZERO,0,DECKING,22)
	part(Vector3(0,1.12,-.39),Vector3(2.54,1.64,.93),"af5936",Vector3.ZERO,0,BRICK)
	part(Vector3(0,1.96,-.23),Vector3(2.86,.14,1.6),SLATE,Vector3(-.09,0,0))
	stack_at(-.87)
	# Firebox and open sliding doors.
	part(Vector3(0,.87,.088),Vector3(1.02,1.15,.09),IRON)
	# The hearth is luminous even on the lowest tier. No local shadow map.
	var hearth := MeshInstance3D.new()
	var coal := BoxMesh.new()
	coal.size = Vector3(.694,.293,.033)
	var fire := StandardMaterial3D.new()
	fire.emission_enabled = true
	fire.emission = Color("ff6518")
	fire.emission_energy_multiplier = 3.2
	coal.material = fire
	hearth.mesh = coal
	hearth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hearth.position = Vector3(0,.738,.146)
	add_child(hearth)
	for i in 11:
		part(Vector3((i-5)*.063,.619+.032*sin(i*1.68),.179),Vector3(.077,.072,.063),"a73914",Vector3(0,0,i*.4),5)
	for i in 5:
		part(Vector3((i-2)*.153,.752,.185),Vector3(.018,.34,.018),IRON,Vector3.ZERO,5)
	for y in [.559,.921]: part(Vector3(0,y,.194),Vector3(.842,.069,.096),SLATE)
	for side in [-1,1]:
		var p := Vector3(.87*side,.93,.167)
		part(p,Vector3(.67,1.25,.084),PINE,Vector3.ZERO,0,DECKING,6)
		for y in [-.49,.49]: part(p+Vector3(0,y,.053),Vector3(.66,.054,.035),IRON)
		strut(p+Vector3(-.29,-.48,.057),p+Vector3(.29,.48,.057),.054,IRON)
		part(Vector3(side*1.29,1.01,.06),Vector3(.115,1.48,.17),WOOD)
	part(Vector3(-.42,.48,.8),Vector3(.35,.36,.34),WOOD,Vector3.ZERO,1)
	part(Vector3(-.42,.72,.8),Vector3(.57,.135,.23),IRON)
	part(Vector3(-.42,.79,.8),Vector3(.58,.034,.24),"a49885")
	signboard("EXCHANGE" if level==6 else ("ENGINE WORKS" if level>=5 else "SWITCH FORGE"),Vector3(0,1.43,1.196) if level>=3 else Vector3(0,1.75,.42),2.46,SLATE)
	if level>=2:
		part(Vector3(0,2.23,-.21),Vector3(1.93,.55,.83),WOOD)
		sash(Vector3(0,2.24,.211),1.89)
		part(Vector3(0,2.58,-.21),Vector3(2.24,.095,1.04),ROOF)
	if level>=3:
		for side in [-1,1]:
			part(Vector3(1.28*side,1.08,1.09),Vector3(.12,1.6,.13),SLATE)
			strut(Vector3(side*1.28,1.22,1.09),Vector3(side*.92,1.62,1.09),.085,SLATE)
		for y in [1.63,1.96]: part(Vector3(0,y,1.09),Vector3(2.89,.063,.112),SLATE)
		for i in 10:
			strut(Vector3(-1.36+i*.272,1.65+i%2*.28,1.09),Vector3(-1.36+(i+1)*.272,1.93-i%2*.28,1.09),.041,"a04c32")
	if level>=4:
		for i in 13:
			part(Vector3((i-6)*.221,2.067,.87),Vector3(.025,.024,.872),"bd794c",Vector3(.058,0,0),5)
		part(Vector3(0,2.026,.87),Vector3(2.93,.067,.87),ROOF,Vector3(.058,0,0))
	if level>=5:
		stack_at(.87)
		var hub := Vector3(.64,.726,.87)
		part(hub,Vector3(.82,.155,.82),IRON,Vector3(PI/2,0,0),1)
		part(hub+Vector3.BACK*.084,Vector3(.7,.029,.7),LACQUER,Vector3(PI/2,0,0),1)
		for i in 6: part(hub+Vector3.BACK*.11,Vector3(.654,.048,.042),SLATE,Vector3(0,0,i*PI/6),5)
		part(hub+Vector3.BACK*.147,Vector3(.185,.11,.185),BRASS,Vector3(PI/2,0,0),1)
	if level==6:
		signboard("CANYON",Vector3(0,2.82,-.12),1.68,LACQUER)
		for side in [-1,1]: part(Vector3(side*.63,2.7,-.12),Vector3(.064,.4,.07),IRON)

func packing():
	part(Vector3(0,.171,1.172),Vector3(1.93,.49,.34),"b77642",Vector3.ZERO,0,DECKING,16)
	part(Vector3(0,.14,0),Vector3(4.04,.55,2.02),"9f6538",Vector3.ZERO,0,DECKING,34)
	part(Vector3(0,1.05,-.49),Vector3(3.69,1.37,.96),"c98845",Vector3.ZERO,0,CLAPBOARD)
	for side in [-1,1]:
		var x: float = side*1.78
		part(Vector3(x,1.12,.83),Vector3(.112,1.5,.112),PINE)
		strut(Vector3(x,1.32,.83),Vector3(x-side*.44,1.77,.83),.077,PINE)
		sash(Vector3(.58*side,1.11,0),.9)
		part(Vector3(0,1.98,side*.56),Vector3(4.17,.09,1.22),PINE,Vector3(side*.33,0,0),0,4,17)
	part(Vector3(0,2.19,0),Vector3(4.21,.117,.14),"734225")
	part(Vector3(0,1.79,.85),Vector3(3.86,.14,.14),IVORY)
	signboard("VALLEY GRAIN" if level==6 else ("FRUIT EXPRESS" if level>=4 else "PACKING SHED"),Vector3(0,1.89,1.14) if level>=4 else Vector3(0,1.68,1.14),2.31,LACQUER)
	for i in 4:
		var p := Vector3((i-1.5)*.63,.561,.61)
		part(p,Vector3(.58,.29,.54),"ac5932",Vector3.ZERO,0,CLAPBOARD)
		for side in [-1,1]:
			part(p+Vector3(side*.24,0,.278),Vector3(.056,.32,.03),"dca566")
		for j in 9:
			part(p+Vector3((j%3-1)*.158,.155+.025*sin(j),(j/3-1)*.154),Vector3.ONE*.153,["bb2816","f69b27","99aa42"][(i+j/7)%3],Vector3.ZERO,2)
	if level>=2:
		part(Vector3(-1.44,1.073,.065),Vector3(.616,1.316,.21),"ade2d5",Vector3.ZERO,0,DECKING,6)
		for y in [.51,1.61]: part(Vector3(-1.44,y,.182),Vector3(.591,.06,.038),SLATE)
		for i in 3: part(Vector3(-1.44,1.09,.18),Vector3(.395,.038,.026),IVORY,Vector3(0,0,i*PI/3),5)
	if level>=3:
		for side in [-1,1]:
			var pot := Vector3(side*1.55,.569,.536)
			part(pot,Vector3(.38,.32,.38),"a74628",Vector3.ZERO,1)
			for j in 9:
				var angle := j*2.4
				var offset := Vector3(sin(angle),0,cos(angle))
				part(pot+offset*.108+Vector3.UP*.283,Vector3(.125,.39,.152),["679031","9baf47"][j%2],Vector3(.65,angle,0),2)
	if level>=4:
		for i in 19:
			var x := (i-9)*.202
			var tint := IVORY if i%2 else LACQUER
			part(Vector3(x,1.627,1.186),Vector3(.203,.053,.747),tint,Vector3(.38,0,0),0,CANVAS)
			part(Vector3(x,1.467,1.534),Vector3(.202,.131,.044),tint,Vector3.ZERO,5)
	if level>=5:
		part(Vector3(0,2.27,0),Vector3(1.62,.69,.91),"ba5933")
		sash(Vector3(0,2.36,.46),1.41)
		part(Vector3(0,2.71,0),Vector3(1.91,.102,1.15),PINE)
	if level==6:
		for side in [-1,1]:
			var p := Vector3(side*1.434,0,-.391)
			part(p+Vector3.UP*2.23,Vector3(.857,1.825,.857),"cc8749",Vector3.ZERO,1)
			for y in [2.38,2.75,3.1]: part(p+Vector3.UP*y,Vector3(.88,.041,.88),SLATE,Vector3.ZERO,1)
			for i in 5: part(p+Vector3.UP*(3.16+i*.067),Vector3(.98-i*.2,.079,.98-i*.2),PINE,Vector3.ZERO,1)

func stage_house():
	# Keep the score, instruments and conductor visible below the eaves.
	for side in [-1,1]:
		var leg := Vector3(side*1.432,0,.593)
		for y in [.86,1.94]:
			part(leg+Vector3.UP*y,Vector3(.199,.117,.199),BRASS,Vector3.ZERO,1)
		for j in 4:
			part(leg+Vector3(side*.052*j,1.42,.079),Vector3(.071,1.294,.114),[LACQUER,"681627"][j%2],Vector3(0,0,-side*.061*j),1)
		if level>=2:
			for j in 9:
				var a := j/8.
				part(Vector3(side*(.077+a*1.29),2.055-.154*sin(a*PI),1.55-.51*a*a),Vector3(.234,.323,.16),LACQUER,Vector3.ZERO,2)
				part(Vector3(side*(.077+a*1.29),1.927-.154*sin(a*PI),1.55-.51*a*a),Vector3(.077,.112,.077),BRASS,Vector3.ZERO,2)
		if level>=4:
			var box := Vector3(side*1.944,0,.53)
			part(box+Vector3.UP*.28,Vector3(.71,.63,.94),PINE,Vector3.ZERO,0,DECKING,7)
			for j in 5: part(box+Vector3(.14*(j-2),.782,.441),Vector3(.058,.382,.058),IVORY,Vector3.ZERO,1)
			part(box+Vector3(0,.98,.441),Vector3(.78,.087,.135),BRASS)
			if level>=5:
				for z in [-.39,.39]:
					part(box+Vector3(side*.29,1.326,z),Vector3(.088,1.54,.088),IVORY)
				part(box+Vector3.UP*2.124,Vector3(.95,.116,1.21),LACQUER)
				part(box+Vector3.UP*2.213,Vector3(.773,.062,1.08),BRASS)
				part(box+Vector3(0,2.323,.32),Vector3(.16,.232,.16),BRASS,Vector3.ZERO,2)
	signboard("GRAND THEATRE" if level==6 else ("OPERA HOUSE" if level>=3 else "HIRING HALL"),Vector3(0,2.289,1.953),2.396,PINE)
	if level>=3:
		# A scalloped brass crown clears the lettering from both platforms.
		for i in 13:
			var x := (i-6)*.178
			var y := 2.51+.235*cos(x*1.47)
			part(Vector3(x,(y+2.46)*.5,1.951),Vector3(.18,y-2.45,.07),LACQUER)
			part(Vector3(x,y,1.951),Vector3(.183,.052,.087),BRASS,Vector3(0,0,-.32*sin(x*1.47)),5)
			part(Vector3(x,2.045,1.954),Vector3(.086,.106,.086),IVORY,Vector3.ZERO,2)
		part(Vector3(0,2.592,1.997),Vector3(.147,.147,.025),BRASS,Vector3(0,0,PI/4),5)
	for side in [-1,1]:
		strut(Vector3(side*1.13,2.29,1.94),Vector3(side*1.13,2.29,1.29),.075,BRASS)
	if level==6:
		for i in 8:
			var a := i*PI/4
			var p := Vector3(sin(a)*.444,3.141,cos(a)*.444)
			part(p,Vector3(.082,.709,.082),IVORY,Vector3.ZERO,1)
		for i in 6:
			var d := 1.278-i*.204
			part(Vector3(0,3.493+.091*i,0),Vector3(d,.106,d),LACQUER,Vector3.ZERO,1)
		part(Vector3(0,4.08,0),Vector3.ONE*.29,BRASS,Vector3.ZERO,2)

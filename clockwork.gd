extends "res://model.gd"

const TRIM := "ffe5ad"
const CENTER := Vector3(25.36,1.13,6.71)
var cars := 0
var train
var melody: AudioStream
var latency := 0.

func build(n: int):
	position = CENTER
	cars = n
	for x in [-.245,.245]:
		for z in [-.231,.231]:
			part(Vector3(x,-.432,z),Vector3(.069,.566,.069),WOOD)
			part(Vector3(x,-.22,z),Vector3(.077,.049,.077),BRASS)
	for trim in [[-.174,.052,.661,"67331c"],[-.137,.018,.64,BRASS],[-.081,.097,.606,"146360"],[-.03,.019,.629,BRASS],[-.008,.034,.642,"7f4126"]]:
		part(Vector3.UP*trim[0],Vector3(trim[2],trim[1],trim[2]),trim[3])
	for i in 3:
		var p := Vector3((i-1)*.154,-.082,-.306)
		part(p,Vector3(.052,.052,.009),BRASS,Vector3(0,0,PI/4))
		part(p+Vector3.FORWARD*.008,Vector3(.034,.034,.011),TRIM if i<n else IRON,Vector3(0,0,PI/4))
	finish()
	# The wheel centers sit 65 mm either side of each car's midpoint.
	# Their paths have radii hypot(261 ± 45, 65) = 226 and 313 mm.
	var plate := MeshInstance3D.new()
	var enamel := StandardMaterial3D.new()
	enamel.albedo_texture = preload("res://art/clockwork.svg")
	enamel.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	enamel.metallic = .23
	enamel.roughness = .38
	var face := PlaneMesh.new()
	face.size = Vector2(.64,.64)
	face.material = enamel
	plate.mesh = face
	plate.position.y = .01
	plate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plate.visibility_range_end = 16.
	add_child(plate)
	train = preload("res://model.gd").new()
	add_child(train)
	train.part(Vector3.UP*.046,Vector3(.195,.076,.195),"9c3c27",Vector3.ZERO,1)
	train.part(Vector3.UP*.092,Vector3(.213,.023,.213),BRASS,Vector3.ZERO,1)
	train.part(Vector3.UP*.145,Vector3(.037,.102,.037),BRASS,Vector3.ZERO,1)
	for side in [-1,1]:
		train.part(Vector3(.033*side,.201,0),Vector3(.079,.014,.079),BRASS,Vector3(PI/2,0,0),1)
		train.part(Vector3(.033*side,.201,0),Vector3(.045,.016,.045),"4e311e",Vector3(PI/2,0,0),1)
	for i in n:
		var angle := (i-1)*.89
		var frame := Transform3D(Basis(Vector3.UP,angle),Vector3(0,0,-.261).rotated(Vector3.UP,angle))
		var mark := []
		for batch in train.groups: mark.append(batch.size())
		carriage(i)
		for shape in train.groups.size():
			for j in range(mark[shape],train.groups[shape].size()):
				train.groups[shape][j][0] = frame*train.groups[shape][j][0]
	train.finish()
	for model in [self,train]:
		for node in model.get_children():
			if node is MultiMeshInstance3D: node.visibility_range_end = 16.

func carriage(i: int):
	train.part(Vector3.UP*.049,Vector3(.208,.027,.103),["902d22","774126","c54327"][i])
	for side in [-1,1]:
		for x in [-.065,.065]:
			train.part(Vector3(x,.032,side*.045),Vector3(.044,.014,.044),IRON,Vector3(PI/2,0,0),1)
			train.part(Vector3(x,.032,side*.053),Vector3(.022,.006,.022),BRASS,Vector3(PI/2,0,0),1)
	if i==0:
		train.part(Vector3(.103,.096,0),Vector3(.069,.012,.069),IRON,Vector3(0,0,PI/2),1)
		train.part(Vector3(.112,.096,0),Vector3(.038,.009,.038),TRIM,Vector3(0,0,PI/2),1)
		for side in [-1,1]:
			train.part(Vector3(.026,.069,side*.044),Vector3(.124,.008,.009),BRASS)
		train.part(Vector3(.033,.096,0),Vector3(.081,.14,.081),IRON,Vector3(0,0,PI/2),1)
		for x in [.098,.014]: train.part(Vector3(x,.096,0),Vector3(.086,.012,.086),BRASS,Vector3(0,0,PI/2),1)
		train.part(Vector3(.066,.15,0),Vector3(.042,.064,.042),IRON,Vector3.ZERO,1)
		train.part(Vector3(.066,.18,0),Vector3(.06,.019,.06),BRASS,Vector3.ZERO,1)
		train.part(Vector3(-.067,.111,0),Vector3(.074,.101,.103),"ad3723")
		train.part(Vector3(-.067,.128,0),Vector3(.043,.042,.107),TRIM)
		train.part(Vector3(-.067,.167,0),Vector3(.1,.021,.127),GREEN)
	else:
		train.part(Vector3.UP*.101,Vector3(.187,.085,.095),"aa6129" if i==1 else "b4351c")
		train.part(Vector3.UP*.149,Vector3(.204,.019,.111),TRIM)
		for h in [.076,.135]:
			train.part(Vector3.UP*h,Vector3(.19,.005,.098),BRASS)
		if i==1:
			for k in 4: train.part(Vector3((k-1.5)*.042,.108,0),Vector3(.031,.042,.099),"ffd582")
		else:
			for tilt in [-.75,.75]: train.part(Vector3.UP*.103,Vector3(.012,.102,.1),WOOD,Vector3(0,0,tilt))

func wind(book, game):
	melody = book.score()
	latency = AudioServer.get_output_latency()
	game.porch_music.begin(game,melody)

func sync(player):
	if not melody: return
	if player.playing and player.stream==melody:
		spin(maxf(0.,player.get_playback_position()+AudioServer.get_time_since_last_mix()-latency))
	else:
		train.rotation.y = 0.
		melody = null

func spin(seconds: float):
	train.rotation.y = -TAU*seconds/4.

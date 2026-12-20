extends "res://planters.gd"

# Local +Z looks out from the back wall. Each floor begins at the end
# of the existing foundation, beyond the classroom's rear windows.
const SITES := [Vector3(-26.64,0,-.97),Vector3(23.72,0,-2.47),Vector3(4.,2.25,-16.69)]
const ANGLES := [0.,PI,PI]
const PAINT := ["7f3027","21574b","284e71"]
const GOLD := "edbb65"
const CREAM := "ffdda2"
const LAMP := Vector3(.764,1.237,.328)
var host := -1
var loads := 0
var asleep := false
var volumes := []
var marked := 0

const ROOM := Vector3(0,.97,.39)

func aim() -> Vector3:
	return transform*ROOM

const Paper = preload("res://penny_whistle.gd")
const PAGE := Vector3(.236,1.328,.155)
const PORCH_LAYER := 1<<18
const PAGE_DISTANCE := 1.22
const PAGE_PITCH := .02
const PRINT_SCALE := .00064
var pressed := Vector2.INF

func print_aim() -> Vector3:
	return transform*PAGE

func hit(camera: Camera3D,pixel: Vector2) -> bool:
	var direction := camera.project_ray_normal(pixel)
	if direction.dot(global_basis.z)>=0.: return false
	var plane := Plane(global_basis.z,to_global(PAGE))
	var contact = plane.intersects_ray(camera.project_ray_origin(pixel),direction)
	if contact==null: return false
	var delta := (to_local(contact)-PAGE).abs()
	var half_page := Paper.SIZE*PRINT_SCALE*.5
	return delta.x<=half_page.x and delta.y<=half_page.y

func install(proof, dusk: float):
	var book = proof.press.copy_61
	var room = book.room
	var mask := 0
	for i in room.days.size(): mask |= 1<<(room.ticket(book,i)/3)
	var earned: bool = mask==7 and room.bylines.size()==3
	var titles := []
	if earned:
		for row in room.shelf: titles.append(row[1])
	var ribbons := 0
	if earned:
		for row in room.keeps: ribbons |= 1<<room.kept(row[1])
	if loads==mask and host==room.host and asleep==earned and titles==volumes and ribbons==marked: return
	marked = ribbons
	volumes = titles
	asleep = earned
	loads = mask
	host = room.host
	layers = PORCH_LAYER
	position = SITES[host]
	rotation.y = ANGLES[host]
	visibility_range_end = 23.
	visibility_range_end_margin = 2.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2(-1,0))
	frame()
	if loads&1: looking_glass()
	if loads&2: settle()
	if loads&4: oil_lamp()
	if volumes: bindings()
	if loads==7: broadsheet(proof)
	if asleep: sleeping_dog()
	tool.generate_normals()
	tool.index()
	mesh = tool.commit()
	tool = null
	if not material_override:
		var stain := ShaderMaterial.new()
		stain.shader = preload("res://paper_porch.gdshader")
		stain.set_shader_parameter("grain",load("res://art/timber.png"))
		stain.set_shader_parameter("coat",load("res://art/rolled_steel.png"))
		stain.set_shader_parameter("horizon",load("res://art/horizon.png"))
		stain.set_shader_parameter("paper",load("res://art/penny_whistle.png"))
		stain.set_shader_parameter("flame",LAMP)
		material_override = stain
	material_override.set_shader_parameter("lit",bool(loads&4))
	material_override.set_shader_parameter("furnished",bool(loads&2))
	material_override.set_shader_parameter("asleep",asleep)
	light(dusk)

func light(dusk: float):
	material_override.set_shader_parameter("dusk",dusk)

func frame():
	var paint: String = PAINT[host]
	plank(Vector3(0,.054,.51),Vector3(2.16,.15,1.018),"603923")
	for j in 6:
		plank(Vector3(0,.149,.086+j*.17),Vector3(2.2,.04,.167),["ad7041","ad774b","b47743"][j%3])
	plank(Vector3(0,.082,1.031),Vector3(2.2,.118,.053),paint)
	plank(Vector3(0,1.049,.046),Vector3(2.08,1.76,.088),"45271d")
	for i in 13:
		plank(Vector3((i-6)*.16,1.049,.108),Vector3(.156,1.76,.036),["915332","9e5a32","ab663b"][i%3])
	for side in [-1,1]:
		var x: float = side*1.017
		plank(Vector3(x,1.047,.124),Vector3(.084,1.756,.125),paint)
		plank(Vector3(x,1.043,.841),Vector3(.088,1.748,.088),paint)
		for y in [.245,1.817]:
			plank(Vector3(x,y,.841),Vector3(.128,.152,.128),CREAM)
			plank(Vector3(x,y+.046,.841),Vector3(.138,.025,.138),paint)
		plank(Vector3(x,1.66,.649),Vector3(.077,.092,.359),CREAM)
	plank(Vector3(0,1.969,.535),Vector3(2.26,.104,1.065),"37423f")
	plank(Vector3(0,1.905,1.052),Vector3(2.284,.141,.08),paint)
	for y in [1.861,1.951]:
		plank(Vector3(0,y,1.1),Vector3(2.276,.014,.016),CREAM)
	for i in range(-4,5):
		var root := Vector3(i*.246,1.906,1.103)
		for side in [-1,1]:
			plank(root+Vector3(.029*side,0,0),Vector3(.034,.019,.01),GOLD)
		plank(root,Vector3(.021,.052,.01),GOLD)

func looking_glass():
	var center := Vector3(-.485,1.331,.152)
	plank(center,Vector3(.696,.776,.052),"512719")
	tool.set_uv(Vector2(-2,0))
	for side in [-1,1]:
		plank(center+Vector3(.309*side,0,.044),Vector3(.036,.736,.036),GOLD)
		plank(center+Vector3(0,.35*side,.044),Vector3(.58,.036,.036),GOLD)
	tool.set_uv(Vector2(-3,0))
	plank(center+Vector3(0,0,.032),Vector3(.582,.664,.012),"99bac5")
	tool.set_uv(Vector2(-1,0))

func settle():
	var paint: String = PAINT[host]
	for side in [-1,1]:
		var x: float = side*.73
		for z in [.274,.598]:
			plank(Vector3(x,.345,z),Vector3(.086,.352,.086),paint)
		plank(Vector3(x,.696,.213),Vector3(.075,.402,.069),paint)
		plank(Vector3(x,.475,.427),Vector3(.094,.081,.448),"613522")
	for i in 3:
		plank(Vector3(0,.542,.282+.151*i),Vector3(1.715,.054,.146),["cf8849","c6783c","d58b4c"][i])
	for y in [.691,.827]:
		plank(Vector3(0,y,.27),Vector3(1.716,.117,.045),paint)
		for side in [-1,1]:
			plank(Vector3(.73*side,y,.298),Vector3(.024,.024,.011),GOLD)
	plank(Vector3(0,.858,.294),Vector3(1.68,.012,.004),CREAM)
	plank(Vector3(0,.347,.435),Vector3(1.406,.052,.067),"6c3419")

func oil_lamp():
	plank(Vector3(.764,1.003,.271),Vector3(.354,.053,.29),"512e1e")
	plank(Vector3(.764,.922,.186),Vector3(.064,.109,.119),PAINT[host])
	tool.set_uv(Vector2(-2,0))
	lathe(LAMP,[[-.207,.105],[-.18,.105],[-.16,.047],[-.139,.068],[-.098,.089],[-.069,.056],[-.06,.054]],
		["a46229",GOLD,"84481e","c48837",GOLD,"965020"],12)
	tool.set_uv(Vector2(-4,0))
	lathe(LAMP,[[-.06,.049],[.004,.083],[.075,.041],[.253,.034]],["ffbc48","fff6b2","ffe49a"],12)
	tool.set_uv(Vector2(-5,0))
	lathe(LAMP,[[.051,.154],[.067,.155],[.162,.105],[.177,.054],[.201,.048]],
		[CREAM,"245da0","5089c1",GOLD],16)
	tool.set_uv(Vector2(-1,0))

# The last .36 units of the bench are clear of Pepper's ears.
# Bindings face the platform in the order the players sent the books.
const BINDINGS := Vector3(-.657,.681,.498)
const FIRST_BOOK := -.795
const BOOK_STEP := .055

func book_height(key: int) -> float:
	return .197+.017*(key%3)+.011*(key/3)

func pick_book(camera: Camera3D,pixel: Vector2) -> int:
	if not volumes or not is_visible_in_tree(): return -1
	var direction := camera.project_ray_normal(pixel)
	if direction.dot(global_basis.z)>=0.: return -1
	var plane := Plane(global_basis.z,to_global(Vector3(0.,0.,.522)))
	var contact = plane.intersects_ray(camera.project_ray_origin(pixel),direction)
	if contact==null: return -1
	var p := to_local(contact)
	var index := roundi((p.x-FIRST_BOOK)/BOOK_STEP)
	if index<0 or index>=volumes.size(): return -1
	if p.y<.569 or p.y>.569+book_height(volumes[index]): return -1
	return index

func bindings():
	var dye := {1:"99502c",2:"25576b",3:"76353e",5:"356147",6:"57375c",7:"90572c"}
	for i in volumes.size():
		var key: int = volumes[i]
		var x := FIRST_BOOK+BOOK_STEP*i
		var h := book_height(key)
		var center := Vector3(x,.569+h*.5,.444)
		plank(center,Vector3(.042,h-.01,.132),"d9af73")
		for side in [-1,1]:
			plank(center+Vector3(side*.023,0,0),Vector3(.004,h,.148),dye[key])
		tool.set_uv(Vector2(-1.25,h))
		plank(center+Vector3(0,0,.072),Vector3(.042,h,.012),dye[key])
		tool.set_uv(Vector2(-1,0))
		for along in [.026,h-.029]:
			plank(Vector3(x,.569+along,.525),Vector3(.044,.006,.006),GOLD)
		tool.set_uv(Vector2(-1.375,h))
		plank(Vector3(x,.569+h*.61,.525),Vector3(.023,.026,.006),CREAM)
		tool.set_uv(Vector2(-1,0))
		if marked&(1<<key):
			# A ribbon leaves the page block and folds over the top band.
			var silk: String = ["e85634","36bfa0","5ca9ed"][key%3]
			plank(Vector3(x,.569+h,.493),Vector3(.022,.006,.078),silk)
			plank(Vector3(x,.569+h-.028,.531),Vector3(.022,.056,.006),silk)
	tool.set_uv(Vector2(-1,0))

func broadsheet(proof):
	# Clip the top fold to the wall between mirror and lamp.
	plank(Vector3(.236,1.323,.14),Vector3(.578,.726,.028),"e8c487")
	plank(Vector3(.236,1.706,.15),Vector3(.612,.04,.048),"41241b")
	tool.set_color(Color.WHITE)
	for rect in Paper.layout(proof):
		for uv in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var offset: Vector2 = uv*Vector2(rect[2],rect[3])
			var at := (Vector2(rect[0],rect[1])+offset-Paper.SIZE*.5)*PRINT_SCALE
			tool.set_uv((rect[4]+offset)/Paper.SHEET)
			tool.add_vertex(PAGE+Vector3(at.x,-at.y,0))

const NAP := Vector3(0,.701,.526)

# Each part is a closed ellipsoid, with a distinct smoothing group.
# UV.y weights the rise of the ribs, leaving the paws flat on the seat.
var patch := 0

func oval(center: Vector3,radii: Vector3,tint: String,tilt := 0.,breath := 0.,sides := 10):
	patch += 1
	tool.set_smooth_group(patch)
	tool.set_uv(Vector2(-6,breath))
	var tone := Color(tint)
	var shape := Basis(Vector3.BACK,tilt)*Basis.from_scale(radii)
	var previous := PackedVector3Array()
	var rows := sides/2
	for j in rows+1:
		var ring := PackedVector3Array()
		var angle := PI*(float(j)/rows-.5)
		for i in sides:
			var radial := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/sides)*cos(angle) if j>0 and j<rows else Vector3.ZERO
			ring.append(center+shape*(radial+Vector3.UP*sin(angle)))
		if j:
			for i in sides:
				var k := (i+1)%sides
				if j>1: face(previous[i],previous[k],ring[i],tone)
				if j<rows: face(ring[i],previous[k],ring[k],tone)
		previous = ring

func sleeping_dog():
	patch = 0
	# Saddle, chest, white socks and the tail tucked around the near hip.
	oval(Vector3(.052,.687,.463),Vector3(.311,.118,.145),"9a4e28",0.,1.,16)
	oval(Vector3(.104,.729,.452),Vector3(.225,.087,.136),"42251e",-.04,1.,14)
	oval(Vector3(-.129,.682,.474),Vector3(.133,.111,.136),"e0b383",.05,.72,12)
	oval(Vector3(.226,.664,.519),Vector3(.136,.095,.111),"ab562a",.07,.35,12)
	oval(Vector3(.196,.604,.619),Vector3(.181,.032,.038),"75351e",.06)
	oval(Vector3(.044,.598,.621),Vector3(.069,.028,.034),"ffe0b4",-.05)
	for side in [-1,1]:
		oval(Vector3(-.254+side*.057,.603,.577),Vector3(.056,.034,.103),"f4ca96")
	# Red collar and brass stud, dark fall ears and cream muzzle.
	oval(Vector3(-.083,.691,.482),Vector3(.042,.118,.153),"af2620",-.10,.46,12)
	oval(Vector3(-.078,.675,.634),Vector3(.023,.025,.009),"edbd58",0.,.46,10)
	oval(Vector3(-.255,.708,.54),Vector3(.129,.123,.115),"ba612c",0.,.15,16)
	for side in [-1,1]:
		oval(Vector3(-.255+side*.105,.691,.566),Vector3(.043,.094,.058),"4d271e",side*.19,.15)
		oval(Vector3(-.255+side*.052,.729,.642),Vector3(.028,.005,.007),"231812",side*.11,.15,8)
		oval(Vector3(-.255+side*.052,.755,.632),Vector3(.021,.009,.011),"f2b575",side*.18,.15,8)
	oval(Vector3(-.255,.674,.642),Vector3(.078,.056,.058),"f5d6ac",0.,.15,12)
	oval(Vector3(-.255,.693,.692),Vector3(.031,.022,.017),"291a1c",0.,.15)

# The Last Lamp. Splice only when requested. A different song may take
# over the station player while the room is still in view.
const STRIDE := 90000*4
const LENGTH := 3.75
var tune: AudioStream
var trio := false
var order := []
var phrase := -1
var latency := 0.

func score(book) -> Array:
	var parts := []
	for i in book.room.days.size():
		parts.append(book.room.ticket(book,i)/3)
	if parts.size()==3: parts.append(3+book.room.host)
	return parts

# Phrase ids follow the six directed fares, skipping the diagonal.
const BOOK_PAIRS := [1,2,3,5,6,7]
var playing_books := false

# Keep the parts indexed by receiving town. Each voice follows the ribbon
# on its own spine, even when the lending circuit ran in reverse.
func ensemble() -> Array:
	var parts := [-1,-1,-1]
	for i in volumes.size():
		if marked&(1<<volumes[i]): parts[volumes[i]%3] = i
	return [] if parts.has(-1) else parts

func play_trio(game):
	if not game.at_porch(): return
	var parts := ensemble()
	if parts.is_empty(): return
	if tune:
		var same := trio
		stop(game)
		if same: return
	if game.porch_music.unavailable(game): return
	var voices := AudioStreamSynchronized.new()
	voices.stream_count = 3
	for town in 3:
		voices.set_sync_stream(town,load("res://audio/ribbon_%d.wav"%volumes[parts[town]]))
	trio = true
	order = parts
	tune = voices
	start(game)

func toggle(game,books := false):
	if books and not volumes: return
	if tune:
		var same := not trio and books==playing_books
		stop(game)
		if same: return
	var player = game.porch_music
	if not game.at_porch() or player.unavailable(game): return
	if books:
		order = []
		for key in volumes: order.append(BOOK_PAIRS.find(key))
	else: order = score(game.service.register.proof.press.copy_61)
	if not order: return
	playing_books = books
	var source: AudioStreamWAV = load("res://audio/traveling_shelf.wav" if books else "res://audio/last_lamp.wav")
	var bank := source.data
	var pcm := PackedByteArray()
	for part in order:
		pcm.append_array(bank.slice(part*STRIDE,(part+1)*STRIDE))
	var splice := AudioStreamWAV.new()
	splice.mix_rate = source.mix_rate
	splice.stereo = true
	splice.format = AudioStreamWAV.FORMAT_16_BITS
	splice.data = pcm
	tune = splice
	start(game)

func start(game):
	latency = AudioServer.get_output_latency()
	game.porch_music.begin(game,tune)
	illuminate(0.)
	game.desk.update()

func illuminate(seconds: float):
	var index := clampi(floori(seconds/3.),0,3) if trio else clampi(floori(seconds/LENGTH),0,order.size()-1)
	if index==phrase: return
	phrase = index
	var solo: int
	if trio:
		if index==3:
			var mask := 0
			for spine in order: mask |= 1<<spine
			solo = 12+mask
		else: solo = 6+order[index]
	else: solo = 6+index if playing_books else int(order[index])
	material_override.set_shader_parameter("solo",solo)

func sync(game):
	var player = game.porch_music
	if not game.at_porch() or player.stream!=tune or not player.playing or player.unavailable(game):
		stop(game)
		return
	illuminate(player.get_playback_position()+AudioServer.get_time_since_last_mix()-latency)

func stop(game):
	if not tune: return
	if game.porch_music.stream==tune:
		game.porch_music.silence()
		game.porch_music.stream = game.porch_music.porch
	tune = null
	trio = false
	playing_books = false
	phrase = -1
	material_override.set_shader_parameter("solo",-1)
	game.desk.update()

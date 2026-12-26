extends TextureRect

const LIVERY := ["9f3923","166054","244d76"]
const CREAM := "ffdda2"
const Keeper = preload("res://shopkeepers.gd")
const WOOD := "894625"
const STORIES := [
	"The smith brought six rail spikes for the door. We used five. The sixth holds up his hat.",
	"Inés asked us to save the smallest apples. They fit through the ticket window, one for every child.",
	"The first crew brought its own bench. Every evening somebody carves one more name underneath."
]
var clerk := Keeper.new()
var view := SubViewport.new()
var camera := Camera3D.new()
var ui
var note: Label
var back := "works_ledger"
var item := 0
var paint: String
var trim: String
var paid := []
var entries := []
var index := -1
var buttons := []

func box(x,y,z,w,h,d,color,boards := 1):
	clerk.part(Vector3(x,y,z),Vector3(w,h,d),color,Vector3.ZERO,0,clerk.DECKING if boards>1 else -1,boards)

func drum(x,y,z,w,h,color):
	clerk.part(Vector3(x,y,z),Vector3(w,h,w),color,Vector3.ZERO,1)

func sign_at(text: String,p: Vector3,scale_factor: float):
	var label := Label3D.new()
	label.position = p
	label.text = text
	label.modulate = Color(CREAM)
	label.font_size = 64
	label.pixel_size = scale_factor
	label.outline_size = 0
	clerk.add_child(label)

func shelves(c,line: int):
	box(0,-.06,0,7,.12,5,"bb7a47",29)
	box(0,1,-1.09,7,2.7,.15,"b17c48",34)
	for side in [-1,1]:
		var x: float = side*1.35
		box(x,1,-.94,1.42,2.16,.18,"43271e")
		for j in [-1,1]:
			box(x+.68*j,1,-.77,.081,2.16,.41,WOOD)
			box(x+.68*j,1,-.55,.041,2.16,.021,trim)
		for row in 5:
			var y := .32+.345*row
			box(x,y,-.76,1.36,.055,.43,WOOD)
			box(x,y,-.54,1.36,.018,.02,"df9551")
			for i in 7:
				var px := x+(i-3)*.17
				var ink: String = [paint,trim,"963726","db9741","326257"][(row*2+i/3)%5]
				if row%2==0:
					drum(px,y+.133,-.685,.126,.201,ink)
					drum(px,y+.238,-.685,.129,.021,clerk.BRASS)
					box(px,y+.13,-.622,.077,.067,.006,CREAM)
				else:
					box(px,y+.131,-.694,.137,.205,.151,"dbb375")
					box(px,y+.134,-.616,.14,.105,.014,ink)
					box(px,y+.14,-.606,.08,.012,.008,CREAM)
	box(0,1.54,-.533,2.07,.346,.151,paint)
	for side in [-1,1]:
		box(0,1.54+.174*side,-.521,2.15,.035,.186,clerk.BRASS)
		clerk.part(Vector3(.917*side,1.54,-.45),Vector3(.081,.081,.025),CREAM,Vector3(0,0,PI/4))
	sign_at(c.NAMES[line].to_upper(),Vector3(0,1.54,-.45),.00276)
	box(0,1.25,-.923,1.18,.157,.08,trim)
	sign_at("COMPANY STORE",Vector3(0,1.25,-.877),.00164)

func counter():
	box(0,.264,.486,3.68,.528,.54,paint,22)
	for i in 5:
		var x := .72*(i-2)
		box(x,.279,.764,.628,.349,.033,trim)
		box(x,.279,.786,.574,.303,.018,paint)
		clerk.part(Vector3(x,.279,.8),Vector3(.118,.118,.013),clerk.BRASS,Vector3(0,0,PI/4))
	box(0,.549,.48,3.82,.088,.712,WOOD,10)
	box(0,.552,.84,3.82,.023,.016,clerk.BRASS)
	# Bound daybook, rules, spine and a pencil.
	for i in [-1,1]:
		box(.457+.139*i,.608,.58,.28,.026,.327,"742616")
		box(.457+.139*i,.634,.58,.263,.036,.308,"ffe1a9")
		for j in 7:
			box(.457+.14*i,.653,.476+.034*j,.219,.002,.002,"b08455")
		box(.457+.113*i,.654,.58,.002,.002,.272,"af3322")
	clerk.part(Vector3(.59,.666,.59),Vector3(.019,.27,.019),"c58024",Vector3(PI/2,.36,0),1)
	for entry in ui.s.register.entries:
		if entry.charges.get("Company store")!=3: continue
		var ink := Label3D.new()
		ink.text = "Day %d      $3"%entry.day
		ink.position = Vector3(.318,.657,.46+.034*paid.size())
		ink.rotation.x = -PI/2
		ink.modulate = Color("1f2934")
		ink.font_size = 64
		ink.pixel_size = .00036
		ink.outline_size = 0
		clerk.add_child(ink)
		entries.append(ink)
		paid.append(str(entry.day))
	# Brass service bell.
	drum(-.35,.611,.63,.28,.035,clerk.IRON)
	drum(-.35,.64,.63,.242,.023,clerk.BRASS)
	for j in 7: drum(-.35,.661+.012*j,.63,.224*sqrt(1.-j*j/49.),.016,clerk.BRASS)
	drum(-.35,.755,.63,.021,.056,clerk.IRON)
	drum(-.35,.792,.63,.077,.023,clerk.BRASS)
	for x in [-1.62,1.62]:
		drum(x,.716,.44,.236,.244,"337468")
		drum(x,.846,.44,.25,.032,clerk.BRASS)
		drum(x,.876,.44,.08,.041,clerk.BRASS)
		box(x,.718,.557,.13,.089,.009,CREAM)

func stock():
	var x := -1.02
	box(x,.622,.47,.739,.055,.443,"d69c5b")
	for side in [-1,1]:
		box(x,.707,.47+.211*side,.735,.131,.025,"ba7142",6)
		box(x+.358*side,.71,.47,.032,.204,.451,"a86031")
	if item==1:
		for j in 2:
			for k in 3-j:
				for i in 5-j:
					var p := Vector3(x+.143*(i-2+.5*j),.721+.112*j,.47+.128*(k-1+.5*j))
					clerk.part(p,Vector3.ONE*.144,["cb341c","d95c28","a7b435"][(i+2*k+j)%3],Vector3.ZERO,2)
					if j: clerk.part(p+Vector3.UP*.074,Vector3(.012,.045,.012),WOOD,Vector3(0,0,.3))
	elif item==0:
		for j in 3:
			for k in 4-j:
				var z := .47+(k-1.5+.5*j)*.092
				box(x,.689+.081*j,z,.642,.075,.081,"5a5350")
				for side in [-1,1]: box(x+side*.202,.689+.081*j,z,.034,.079,.088,clerk.BRASS)
	else:
		for i in 3:
			var px := x+(i-1)*.203
			drum(px,.789,.47,.182,.28,["bc6032","38624d","71372a"][i])
			drum(px,.934,.47,.194,.032,clerk.IRON)
			drum(px,.973,.47,.042,.06,clerk.BRASS)
			box(px,.803,.56,.092,.084,.01,CREAM)
	box(x,.714,.707,.457,.121,.02,paint)
	sign_at(["RAIL","APPLES","CREW"][item],Vector3(x,.714,.722),.00172)

func build(desk,origin: String):
	ui = desk
	back = origin
	var c = ui.s.council
	var shop = c.shift.shop
	var line: int = shop.line(c,shop.owner)
	item = shop.goods(c,shop.owner)
	paint = LIVERY[c.built[shop.owner]]
	trim = LIVERY[c.built[1-shop.owner]] if line>=3 else "733723"
	name = "StoreCounter"
	ui.heading(c.NAMES[line]+"    /    Company store")
	ui.sheet.add_child(self)
	expand_mode = EXPAND_IGNORE_SIZE
	custom_minimum_size = Vector2(824,366)
	view.size = Vector2i(824,366)*(2 if ui.game.quality==2 else 1)
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(view)
	texture = view.get_texture()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.environment = Environment.new()
	camera.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	camera.environment.ambient_light_color = Color("ffebdc")
	camera.environment.ambient_light_energy = .68
	view.add_child(camera)
	var light := DirectionalLight3D.new()
	light.rotation = Vector3(-.72,-.57,0)
	light.light_energy = 1.55
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	light.directional_shadow_max_distance = 8.
	view.add_child(light)
	view.add_child(clerk)
	shelves(c,line)
	counter()
	stock()
	clerk.dress_at(item,Transform3D(Basis(Vector3.UP,.11),Vector3(-.04,0,-.038)),paint,"e8af5a",item!=1,item)
	clerk.finish(true)
	clerk.stop_visit()
	var summary: String = "Opened after "+c.WORKS[c.built[shop.opened-1]][c.built.slice(0,shop.opened-1).count(c.built[shop.opened-1])]+"    •    +$3 per booking"
	if c.built.size()<9: summary += "    •    +1 "+c.Bids.SINGLE[item]+" until work 9"
	ui.label(ui.sheet,summary,17,ui.GREEN,true)
	note = ui.copy("")
	note.custom_minimum_size = Vector2(824,49)
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	for text in ["1    Ring bell","2    Inspect stock","3    Read daybook","Esc    Back"]:
		var b = ui.button(row,text,select.bind(buttons.size()),ui.INK)
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		buttons.append(b)
	select(0)

func select(i: int):
	if i==3:
		ui.open(back)
		return
	index = i
	for entry in entries: entry.visible = i==2
	for j in 3: buttons[j].disabled = j==i and i!=0
	var target: Vector3 = [Vector3(0,.96,0),Vector3(-.96,.79,.46),Vector3(.47,.65,.55)][i]

	if not i:
		clerk.visit(item)
		ui.game.play_effect(preload("res://audio/atlas_bell.wav"))
		note.text = STORIES[item]
	else:
		clerk.stop_visit()
		note.text = ["The smith binds each stack twice. Loose iron can punch straight through the side of a wagon.","The top layer hides the bruises. Those go into the crew’s pie before the morning train.","The crew’s lunch pails come back with the night mail. The brass knob means hot coffee."][item]
		if i==2:
			note.text = "No store fares in the current register. Book passengers and freight on the store line to earn $3." if not paid else "Store fares in the current register    •    $%d    /    Service days "%(paid.size()*3)+", ".join(paid)
	camera.size = [4.08,1.34,1.02][i]
	camera.rotation = Vector3(-[.125,.38,.94][i],[-.113,.17,-.14][i],0)
	camera.position = target+camera.basis.z*4.
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	set_process(i==0)

func _process(_delta):
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	if clerk.greeting<0: set_process(false)

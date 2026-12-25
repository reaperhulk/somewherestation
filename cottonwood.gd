extends "res://model.gd"

# The second creek shares the valley's water mesh and local shader coordinates.
const Valley = preload("res://valley.gd")
const SHIFT := 41.
const Flora = preload("res://flora.gd")
var brush: Flora
var players
var plots
var calf := preload("res://calf.gd").new()
var recital := [0,0,0]
var stage := -1
const Bench = preload("res://seed_bench.gd")
var bench: Bench
var board
var shades
var waiting := -1
var picked := 0
var crossing := 0
var baskets
var market_plots := []
var market_prizes := 0
static var soil: ArrayMesh
var terrain: Valley

func river(x: float,z: float) -> float:
	return terrain.river(x-SHIFT,z)

func elevation(x: float,z: float) -> float:
	return height(terrain,x,z)

# Reserve the two approaches and the return curve across the creek.
static func margin(x: float,z: float) -> float:
	if z<0. and x<24.: return absf(z+5.5+2.05*(1.-smoothstep(15.,26.,x)))
	var clearance := absf(Vector2(maxf(0.,x-28.),z).length()-5.5)
	return minf(clearance,absf(absf(z)-5.5)) if x>28. else clearance

func height(v, x: float, z: float) -> float:
	var n: float = v.noise.get_noise_2d(x,z)
	var bank: float = v.river(x-SHIFT,z)+.19*n
	var hills := maxf(smoothstep(6.5,10.8,absf(z)),smoothstep(32.,36.,x))
	hills *= smoothstep(1.,2.4,margin(x,z))
	# Grade the boarding platform, its end steps and the path behind the benches.
	if z>5.: hills *= smoothstep(0.,1.8,maxf(absf(x-23.7)-4.1,z-8.))
	if z>7.: hills *= smoothstep(0.,.87,maxf(absf(x-23.7)-2.16,absf(z-9.08)-1.12))
	var y := hills*(1.34+1.23*n)*smoothstep(1.5,3.,bank)-.012
	y -= 1.68*(1.-smoothstep(.68,1.82,bank))
	return lerpf(v.elevation(16.,z),y,smoothstep(16.,18.4,x))

# Collapse only level runs where the road tint is constant along each
# of the three rows. Leave an extra sample beside slopes for normals.
static func level_run(points: PackedVector3Array, colors: PackedColorArray, i: int, w: int) -> bool:
	for j in [i-w,i,i+w]:
		if colors[j-1]!=colors[j] or colors[j+1]!=colors[j]: return false
		for k in range(j-2,j+3):
			if points[k].y!=points[i].y: return false
	return true

func cut(v) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Match the quarter-unit seam. Only the creek needs fine spacing across it.
	var xs := PackedFloat32Array()
	for i in 23: xs.append(16.+i*.5)
	for i in 36: xs.append(27.25+i*.25)
	xs.append(36.)
	var w := xs.size()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	for row in 91:
		var z := clampf(row*.25-11.25,-11.,11.)
		for col in w:
			var x := xs[col]
			var y := -1.89 if row==0 or row==90 or col==w-1 else height(v,x,z)
			var tint := Color("eeb273").lerp(Color("ac522a"),smoothstep(.15,1.4,y))
			var road := absf(z-2.4-.42*sin(x*1.6))
			tint = tint.lerp(Color("ffd694"),(1.-smoothstep(.4,1.,road))*smoothstep(-.5,0.,y))
			if y< -1.: tint = Color("9c4e2e")
			points.append(Vector3(x,y,z))
			colors.append(tint.srgb_to_linear())
	var above := PackedInt32Array()
	var count := 0
	for row in 91:
		var current := PackedInt32Array()
		for col in w:
			var i := row*w+col
			if row>1 and row<89 and col>=2 and col<w-2 and col%12 and level_run(points,colors,i,w):
				current.append(-1)
				continue
			current.append(count)
			count += 1
			tool.set_color(colors[i])
			tool.add_vertex(points[i])
		if row: Valley.stitch(tool,above,current,row==1 or row==90,false)
		above = current
	tool.generate_normals()
	tool.optimize_indices_for_cache()
	tool.deindex()
	tool.index()
	return tool.commit()

func build(quality: int):
	brush = Flora.new()
	var v := Valley.new()
	terrain = v
	if not soil: soil = cut(v)
	v.mount(noise_texture(),soil,Valley.creek,SHIFT)
	add_child(v)
	for trim in [[-2.11,.35,22.6,"452620"],[-2.225,.10,22.8,"71381e"],[-1.99,.048,22.63,"ca864a"],[-1.92,.09,22.23,"a66532"]]:
		part(Vector3(26.16,trim[0],0),Vector3(20.,trim[1],trim[2]),trim[3])
	add_child(brush)
	brush.rng.seed = 1888
	for p in [Vector3(18.72,0,-1.77),Vector3(21.47,0,-1.82),Vector3(28.66,0,-2.4)]:
		tree(p,1.1,true)
	# These cottonwoods never need a cutaway. Keep them first on all tiers.
	for i in 1330:
		var x := brush.rng.randf_range(16.12,35.85)
		var z := brush.rng.randf_range(-10.8,10.8)
		if margin(x,z)<1.01 or (x<28.6 and x>18.15 and z> -2.2 and z<3.1): continue
		var y := height(v,x,z)
		if y< -1.: continue
		var r := brush.rng.randf_range(.21,.65)
		if absf(x-23.7)<4.05 and z>5.7 and z<8.: continue
		if absf(x-22.7)<3.34 and z>2.12 and z<4.68: continue
		if absf(x-20.25)<.86 and absf(z-8.22)<.58: continue
		if absf(x-23.7)<2.36 and z>=8. and z<10.34: continue
		# Keep the school's rear landing clear without changing later rolls.
		if absf(x-23.72)<1.56 and z< -2.2 and z> -4.01: z = -4.01
		brush.plant(Vector3(x,y-.042,z),r,r,1 if y< -.15 else [2,4,5,2,3][i%5])
	brush.upload()
	brush.configure(quality)
	finish()

func tree(p: Vector3, scale_tree: float, tall: bool):
	var b = brush
	var top := p+Vector3(-.04,.78,0)*scale_tree
	Flora.limb(self,p,top,.143*scale_tree)
	for i in 5:
		var tip := top+Vector3(.66,1.18+i*.22 if tall else .55+i*.084,0).rotated(Vector3.UP,i*2.4)*scale_tree
		var joint := top.lerp(tip,.54)+Vector3(.08,-.12,.04)*scale_tree
		Flora.limb(self,top,joint,.087*scale_tree)
		Flora.limb(self,joint,tip,.054*scale_tree)
		for j in (10 if tall else 5):
			var offset := Vector3(b.rng.randf_range(-.41,.41),b.rng.randf_range(-.4,.4),b.rng.randf_range(-.41,.41))
			var r: float = scale_tree*b.rng.randf_range(.77,1.27)
			b.plant(tip+offset*scale_tree-Vector3.UP*r*.44,r,r,0)

# Read the waybill only at arrival. Rebuild the lots independently of the land.
func settle(s, dusk: float, arriving := false):
	if s.shades.hung:
		if not shades:
			shades = preload("res://school_shades.gd").new()
			add_child(shades)
			shades.build()
		shades.paint(s.shades.hung)
	var atlas = s.yard.openings.atlas
	if s.stamps[1]>=2 and atlas.bound():
		if not board:
			board = preload("res://school_board.gd").new()
			add_child(board)
		board.display(atlas.displayed())
	if not bench and s.seeds.dates.size(): bench = Bench.new()
	if bench: bench.settle(self,s.seeds.dates.size(),false)
	# Leave the unfinished span in place until the train is home and
	# the outside route can replace it in the same refresh.
	var work: int = mini(5,s.orchard.count()) if arriving and crossing<6 else s.orchard.count()
	var market = s.council.market
	if picked!=s.orchard.count() or crossing!=work or market_plots!=market.trees or market_prizes!=market.ribbons:
		market_plots = market.trees.duplicate()
		market_prizes = market.ribbons
		crossing = work
		picked = s.orchard.count()
		if baskets: baskets.free()
		baskets = harvest(s.orchard)
		add_child(baskets)
	var lesson := Vector2i(s.tags.choices[4],s.seats.choices[4])
	if stage==s.stamps[1] and waiting==s.charter.held[1] and recital==s.seeds.reel.dates and lesson==school_choice: return
	school_choice = lesson
	recital = s.seeds.reel.dates.duplicate()
	# Give the harmonica player a clear sightline to the bench.
	if bench: bench.position.x = Bench.SCHOOL.x+(.445 if recital[1] else 0.)
	stage = s.stamps[1]
	waiting = s.charter.held[1]
	if plots: plots.free()
	plots = new()
	add_child(plots)
	plots.recital = recital
	plots.corral(stage>0,waiting==s.charter.PEOPLE)
	if stage>=2 or (stage==1 and waiting):
		plots.school(stage>=2 or waiting==s.charter.PEOPLE,stage>=2 or waiting==s.charter.GOODS)
	if stage>=3 or (stage==2 and waiting):
		plots.orchard(stage>=3 or waiting==s.charter.PEOPLE,stage>=3 or waiting==s.charter.GOODS)
	if stage>=2:
		school_gifts(plots,lesson.x,lesson.y)
		plots.players.build(plots)
	plots.finish(true)
	if stage>=2: plots.players.rest(plots)
	light_windows(dusk)

func light_windows(dusk: float):
	if plots and plots.batches.has(5):
		plots.batches[5].mesh.material.set_shader_parameter("dusk",dusk)

func corral(done: bool, people: bool):
	var p := Vector3(20.1,0,0)
	if done:
		for side in [-1,1]:
			for j in 5:
				post(p.x+(j-2)*.88,1.35*side,.85,"784530",.108)
			for j in 2:
				post(p.x+side*1.76,(j-.5)*.9,.85,"784530",.108)
			for y in [.28,.57]:
				part(p+Vector3(0,y,1.36*side),Vector3(3.63,.113,.072),"ad7346")
				part(p+Vector3(side*1.77,y,0),Vector3(.072,.113,2.77),"99603b")
		part(p+Vector3(.86,.435,1.42),Vector3(1.82,.085,.05),WOOD,Vector3(0,0,.29))
	elif people:
		part(p+Vector3(0,.31,-1.78),Vector3(2.78,.025,.025),"ffdf92")
	else:
		for i in 12:
			part(p+Vector3((i%4)*.15,.065+(i/4)*.14,0),Vector3(.14,.14,1.12),"a86742")
	if done or people:
		rancher(p+Vector3(-1.47,0,1.62))
		calf.build(self,Vector3(21.18,0,-.21),"53362d",false)
		calf.build(self,Vector3(19.76,0,.52),"994426",true)

# A painted casing behind the glazed sash. The wall casts the shadow.
func sash(center: Vector3, yaw: float):
	var angle := Vector3(0,yaw,0)
	part(center,Vector3(.798,1.22,.068),"ffe0ac",angle,5)
	part(center+Vector3.BACK.rotated(Vector3.UP,yaw)*.037,Vector3(.68,1.11,.038),"213b43",angle,5,15)

var bell_parts := []
var bell_angle := 0.
const BELL := Vector3(23.72,3.44,-.11)

func swing_bell(angle: float):
	if angle==bell_angle: return
	bell_angle = angle
	var pivot := BELL+Vector3.UP*.324
	var axis := Basis(Vector3.BACK,angle)
	var turn := Transform3D(axis,pivot-axis*pivot)
	for piece in bell_parts: batches[1].set_instance_transform(piece[0],turn*piece[1])

# The papers already lie on these two desktops. Keep a desk clear if
# a guest musician has taken that place on the school porch.
const DESK := Vector3(24.694,.676,.76)
var school_choice := Vector2i(-1,-1)

func school_gifts(model, tag: int, lesson: int):
	if tag<0: return
	var paper := SurfaceTool.new()
	if tag==1: paper.begin(Mesh.PRIMITIVE_TRIANGLES)
	var folded := false
	for j in 2:
		if recital[1-j]: continue
		var p := DESK-Vector3.RIGHT*(1.948*j)
		if tag==0:
			model.part(p,Vector3(.34,.018,.232),"ad7243",Vector3.ZERO,5)
			model.part(p+Vector3.UP*.011,Vector3(.302,.006,.197),"203940",Vector3.ZERO,5)
			model.part(p+Vector3(.195,.001,.04),Vector3(.018,.018,.126),"fff4d4",Vector3(0,-.34,0),5)
			if lesson==0:
				for k in 12:
					var a := k*TAU/12.
					model.part(p+Vector3(.067*cos(a),.015,.067*sin(a)),Vector3(.008,.002,.037),"e8e3bc",Vector3(0,-a,0),5)
				for k in 4: model.part(p+Vector3.UP*.015,Vector3(.128,.002,.005),"f3ebc5",Vector3(0,k*PI/4.,0),5)
			elif lesson==1:
				for k in 7:
					model.part(p+Vector3((k-3)*.04,.015,0),Vector3(.009,.002,.122 if k%3==0 else .048),"eee3be",Vector3.ZERO,5)
			continue
		folded = true
		# Two folded wings meet along the breast. The head and tail
		# taper to points above the paper, facing the classroom steps.
		for side in [-1,1]:
			var wing := Vector3(side*.047,.08,0)
			var chest := Vector3(0,.085,.06)
			var rear := Vector3(0,.048,-.063)
			var base := Vector3(side*.031,0,.008)
			var tip := Vector3(side*.173,.144,-.072)
			var head := Vector3(0,.188,.109)
			var cheek := Vector3(side*.012,.155,.106)
			for face in [[base,chest,wing],[base,wing,rear],[wing,chest,tip],
					[wing,tip,rear],[rear,tip,Vector3(0,.14,-.173)],
					[chest,cheek,head],[base,cheek,chest],[cheek,Vector3(0,.143,.163),head]]:
				paper.set_color(Color("ffefc9" if side==1 else "f5d7aa").srgb_to_linear())
				for corner in face: paper.add_vertex(p+corner)
	if folded:
		paper.generate_normals()
		var bird := MeshInstance3D.new()
		bird.mesh = paper.commit()
		var stock := StandardMaterial3D.new()
		stock.vertex_color_use_as_albedo = true
		stock.cull_mode = BaseMaterial3D.CULL_DISABLED
		bird.material_override = stock
		bird.visibility_range_end = 14.
		model.add_child(bird)

func school(people: bool, goods: bool):
	var p := Vector3(23.72,0,-.69)
	var trim := "ffe0ac"
	part(p+Vector3.UP*.12,Vector3(3.3,.26,3.56),"865338",Vector3.ZERO,0,DECKING,24)
	part(p+Vector3(0,.055,1.91),Vector3(1.31,.15,.34),WOOD)
	part(p+Vector3(0,1.32,-.29),Vector3(3.,2.18,2.54),"a53626",Vector3.ZERO,0,DEPOT_SIDING,-1)
	# Rotate the depot attic so the gable faces the platform. Its lower
	# edge overlaps the wall and the apex sits inside the ridge.
	part(p+Vector3(0,2.756,-.29),Vector3(2.54,.762,3.15),"a53626",Vector3(0,PI/2,0),0,DEPOT_SIDING,0)
	for side in [-1,1]:
		part(p+Vector3(side*1.47,1.32,1.),Vector3(.141,2.18,.14),trim)
		part(p+Vector3(side*1.47,1.32,-1.56),Vector3(.141,2.18,.14),trim,Vector3.ZERO,5)
		var slope := Vector3(side*.45,PI/2,0)
		part(p+Vector3(side*.83,2.74,-.29),Vector3(3.04,.121,1.91),"485457",slope,0,4,side*10)
		for z in [1.24,-1.82]:
			part(p+Vector3(side*.83,2.74,z),Vector3(1.91,.15,.1),trim,Vector3(0,0,-side*.45),5)
		sash(p+Vector3(.82*side,1.36,-1.57),PI)
		for z in [-.85,.27]:
			sash(p+Vector3(1.51*side,1.36,z),side*PI/2)
		var pane := p+Vector3(side*.925,1.36,1.012)
		part(pane,Vector3(.612,1.08,.081),"213b43",Vector3.ZERO,5,15)
		for dx in [-.32,0,.32]:
			part(pane+Vector3(dx,0,.052),Vector3(.045,1.18,.05),trim,Vector3.ZERO,5)
		for dy in [-.56,0,.56]:
			part(pane+Vector3(0,dy,.06),Vector3(.72,.061,.082),trim,Vector3.ZERO,5)
		var vent := p+Vector3(0,2.682,-.29+1.28*side)
		part(vent,Vector3(.307,.307,.056),trim,Vector3(0,0,PI/4),5)
		part(vent+Vector3(0,0,.031*side),Vector3(.218,.218,.026),GREEN,Vector3(0,0,PI/4),5)
	part(p+Vector3(0,2.34,-1.59),Vector3(3.2,.145,.149),trim,Vector3.ZERO,5)
	part(p+Vector3(0,2.34,1.03),Vector3(3.2,.145,.149),trim)
	part(p+Vector3(0,1.105,1.022),Vector3(.85,1.71,.12),trim)
	part(p+Vector3(0,1.06,1.095),Vector3(.687,1.61,.074),GREEN)
	part(p+Vector3(.235,1.01,1.15),Vector3.ONE*.079,BRASS,Vector3.ZERO,2)
	var bell := BELL
	for y in [-.36,.36]:
		part(bell+Vector3.UP*y,Vector3(.89,.113,.85),trim)
	for x in [-.316,.316]:
		for z in [-.311,.311]:
			part(bell+Vector3(x,0,z),Vector3(.089,.7,.089),"a53626")
	part(bell+Vector3.UP*.48,Vector3(.71,.17,.69),"364345")
	part(bell+Vector3.UP*.17,Vector3(.067,.317,.067),IRON)
	part(bell,Vector3(.37,.31,.37),BRASS,Vector3.ZERO,1,20)
	part(bell-Vector3.UP*.146,Vector3(.46,.064,.46),BRASS,Vector3.ZERO,1)
	for j in range(groups[1].size()-3,groups[1].size()):
		bell_parts.append([j,groups[1][j][0]])
	if goods:
		for i in (2 if people else 6):
			if people and recital[1-i]: continue
			var d := p+Vector3(.974*(-1 if i%2 else 1),.26 if i<2 else 0.,1.45+i/2*.89)
			part(d+Vector3.UP*.37,Vector3(.56,.055,.34),"d29451")
			part(d+Vector3(.03,.405,.013),Vector3(.21,.017,.15),"f9deac",Vector3.ZERO,5)
			for dx in [-.19,.19]:
				part(d+Vector3(dx,.19,0),Vector3(.061,.37,.28),WOOD)
	if people:
		players = preload("res://school_players.gd").new()
		for i in 2: players.figure(self,i)
		if recital.count(0)<3:
			players.guests = preload("res://porch_guests.gd").new()
			players.guests.build(self,recital)

func orchard(people: bool, goods: bool):
	if goods:
		brush = Flora.new()
		brush.rng.seed = 1892
	for i in 6:
		var p := tree_at(i)
		if people and goods:
			tree(p,.55,false)
		elif people:
			part(p,Vector3(.54,.043,.54),"643926",Vector3.ZERO,1)
		else:
			var sack := Vector3(25.73+i%3*.45,.149,-1.+i/3*.48)
			part(sack,Vector3(.416,.331,.412),"ba854b",Vector3.ZERO,2)
			tree(sack,.39,false)
	if people:
		figure(Vector3(26.92,0,2.22),"365846","dba655","aa6541",.97,true,"352321")
	if goods:
		add_child(brush)
		brush.upload()

static func tree_at(i: int) -> Vector3:
	return Vector3(26.12+(i%2)*1.59,0.,-1.44+(i/2)*1.54)

func harvest(book) -> Node3D:
	var m := preload("res://model.gd").new()
	m.street_details = true
	preload("res://cider_flats.gd").works(self,m,crossing)
	var fruiting: Array = book.order.duplicate()
	for row in market_plots.size():
		var tree: int = row*2+market_plots[row]/2
		if tree not in fruiting: fruiting.append(tree)
	for i in fruiting:
		var p := tree_at(i)+Vector3(.22,0,.49)
		m.part(p+Vector3.UP*.107,Vector3(.536,.22,.384),"664027")
		for side in [-1,1]:
			m.part(p+Vector3(.275*side,.139,0),Vector3(.045,.283,.45),"955931")
			for y in [.068,.186]:
				m.part(p+Vector3(0,y,.213*side),Vector3(.577,.095,.032),"c38850")
		m.part(p+Vector3(0,.169,.233),Vector3(.2,.091,.012),"ffe1ac",Vector3.ZERO,5)
		m.part(p+Vector3(0,.17,.242),Vector3(.083,.055,.011),book.COLOR[i],Vector3.ZERO,5)
		for j in 8:
			var fruit := p+Vector3((j%4-1.5)*.128,.25+.025*sin(4.*j+i),.092 if j<4 else -.092)
			m.part(fruit,Vector3(.139,.132,.135),book.COLOR[i] if j%4 else "ffc35f",Vector3.ZERO,2)
			m.part(fruit+Vector3.UP*.069,Vector3(.011,.046,.012),WOOD,Vector3(0,0,.22),5)
		var row: int = i/2
		var contracted: bool = row<market_plots.size() and market_plots[row]/2==i%2
		if contracted:
			var ink := "a33726" if market_plots[row]%2==0 else "1b6356"
			for side in [-1,1]:
				var badge := p+Vector3(.304*side,.155,0)
				m.part(badge,Vector3(.018,.171,.28),ink,Vector3.ZERO,5)
				for h in [-.061,.061]:
					m.part(badge+Vector3(.011*side,h,0),Vector3(.007,.009,.247),"f6c564",Vector3.ZERO,5)
				if market_prizes&(1<<row):
					for tilt in [-1,1]:
						m.part(badge+Vector3(.024*side,-.06,.026*tilt),Vector3(.016,.117,.042),"1759a6",Vector3(-.23*tilt,0,0),5)
					for j in 6:
						m.part(badge+Vector3(.034*side,.028,0),Vector3(.022,.163,.055),"2568b1",Vector3(j*PI/6,0,0),5)
					m.part(badge+Vector3(.053*side,.028,0),Vector3(.09,.025,.09),BRASS,Vector3(0,0,PI/2),1)
		if book.count()==6 or contracted:
			var root := tree_at(i)
			for k in 4:
				var angle: float = k*1.58+i
				var apple := root+Vector3(.378*cos(angle),.69+.11*sin(2.4*k+i),.378*sin(angle))
				m.part(apple,Vector3.ONE*.126,book.COLOR[i],Vector3.ZERO,2)
	m.finish()
	# The small fruit and stems drop out together beyond the town view.
	for batch in m.get_children():
		if batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			batch.visibility_range_end = 21.
	return m

extends RefCounted

# Only the letter being read gets a folded face and raised wax. The four
# pieces in each distant pigeonhole stay in the original office batch.
const Returns = preload("res://feeder_returns.gd")
const PAPER := "f6dea2"
const INK := "53291d"
const FOIL := "ffc55d"
const CALL := ["Red Bluff","Cottonwood","Silver Bend"]
const FIELD := ["ac3120","126853","264e83"]
const REPLY := [
	"Marta lit a second lamp for the night shift.",
	"Inés kept the envelopes for next year’s seeds.",
	"Mr. Bell put the conductors on the playbill."
]
var current := -1
var page: MeshInstance3D
var elapsed := 0.
var routes := []
var surface: SurfaceTool

func slot(i: int) -> Vector3:
	return Vector3((i-1)*.316,.941,.202)

func target(i: int) -> Vector3:
	return slot(i)+Vector3(0,.16,.40)

func here(g) -> bool:
	return current>=0 and g.distance<1.3 and g.focus.is_equal_approx(g.night_office.to_global(target(current)))

func covers(camera: Camera3D,pixel: Vector2) -> bool:
	if current<0: return false
	var origin := page.to_local(camera.project_ray_origin(pixel))
	var direction := page.global_basis.inverse()*camera.project_ray_normal(pixel)
	return direction.z<0. and AABB(Vector3(-.125,-.077,0),Vector3(.25,.154,.007)).intersects_ray(origin,direction)!=null

func pick(b,camera: Camera3D,pixel: Vector2) -> int:
	if current>=0 or not b.near_rail: return -1
	var origin: Vector3 = b.to_local(camera.project_ray_origin(pixel))
	var ray: Vector3 = b.global_basis.inverse()*camera.project_ray_normal(pixel)
	if ray.z>=0.: return -1
	var p := origin+ray*((slot(0).z-origin.z)/ray.z)
	for i in 3:
		if b.sorted_letters[i]==0: continue
		var d := p-slot(i)
		if absf(d.x)<.125 and absf(d.y)<.077: return i
	return -1

func cycle(g):
	var list: Array = g.service.council.mail.delivered
	show_letter(g,list[(list.find(current)+1)%list.size()])

func put_away(b):
	if current<0: return
	for k in 4:
		b.batches[5].set_instance_transform(b.rack[current]+k,b.layout[4*current+k])
	page.free()
	page = null
	current = -1

func show_letter(g,i: int):
	var b = g.night_office
	var m = g.service.council.mail
	if i not in m.delivered: return
	put_away(b)
	current = i
	routes.clear()
	for town in 3:
		var stop := Returns.signer(m.networks[i]>>10,town)
		if stop>=0: routes.append([town,stop])
	for k in 4:
		var pose: Transform3D = b.layout[4*i+k]
		pose.origin.z -= .382
		b.batches[5].set_instance_transform(b.rack[i]+k,pose)
	page = MeshInstance3D.new()
	page.mesh = envelope(m.gold[i])
	page.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(page)
	elapsed = 0.
	advance(0.)
	g.focus = b.to_global(target(i))
	g.yaw = b.rotation.y+.09*(i-1)
	g.pitch = .072
	g.distance = .438*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.update_view()
	g.desk.chapter.sync()

func advance(delta: float):
	elapsed += delta
	# Clear the shelf edge first, then rise above the Morse keys.
	var lift := smoothstep(.09,.31,elapsed)
	var slide := smoothstep(.27,.58,elapsed)
	page.position = slot(current)+Vector3(0,.16*lift,.032*smoothstep(0.,.1,elapsed)+.368*slide)
	page.rotation.z = .037*sin(slide*PI)-.018*slide

func caption() -> String:
	if not routes: return REPLY[current]
	var pairs := []
	for route in routes: pairs.append(CALL[route[0]]+" at "+CALL[route[1]])
	if routes.size()==2 and routes[0][1]==routes[1][1]:
		return CALL[routes[0][0]]+" & "+CALL[routes[1][0]]+" sign at "+CALL[routes[0][1]]
	return "Signed    •    "+"    /    ".join(pairs)

# Coordinates are millimetres on the model. Opaque layers use one material.
func tri(a: Vector2,b: Vector2,c: Vector2,z: float,paint: String):
	surface.set_color(Color(paint))
	surface.set_normal(Vector3.BACK)
	var points := [a,b,c] if (b-a).cross(c-a)<0 else [a,c,b]
	for p in points: surface.add_vertex(Vector3(p.x,p.y,z)*.001)

func stroke(a: Vector2,b: Vector2,w: float,z: float,paint: String):
	var n := (b-a).orthogonal().normalized()*w*.5
	tri(a-n,b-n,a+n,z,paint)
	tri(a+n,b-n,b+n,z,paint)

func disk(center: Vector2,r: float,z: float,paint: String,n := 32,wax := false):
	var last := center+Vector2.RIGHT*r
	for k in range(1,n+1):
		var angle := TAU*k/n
		var point := center+Vector2.from_angle(angle)*(r+(.85*sin(5*angle)+.7*sin(9*angle) if wax else 0.))
		tri(center,last,point,z,paint)
		last = point

func emblem(i: int,ink: String):
	var p := Vector2(0,-4)
	if i==0:
		# Foundry anvil
		stroke(p+Vector2(-12,5),p+Vector2(11,5),5.,6.,ink)
		tri(p+Vector2(-12,4),p+Vector2(10,4),p+Vector2(1,-6),6.1,ink)
		stroke(p+Vector2(1,1),p+Vector2(1,-8),7.,6.2,ink)
		stroke(p+Vector2(-7,-8),p+Vector2(9,-8),3.,6.3,ink)
	elif i==1:
		for k in 5:
			disk(p+Vector2.from_angle(-PI*.5+k*TAU/5)*7.,4.7,6.,ink,12)
		disk(p,3.,6.2,ink,10)
	else:
		for k in 6:
			stroke(p,p+Vector2.from_angle(k*PI/3)*12.,2.5,6.,ink)
		disk(p,4.,6.2,ink,12)

func envelope(gold: bool) -> ArrayMesh:
	surface = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tint: String = FIELD[current]
	stroke(Vector2(-125,0),Vector2(125,0),154.,0.,PAPER)
	for side in [-1,1]:
		var corner := Vector2(side*125,-77)
		tri(corner,Vector2(side*125,77),Vector2(0,0),.15,"e4be83")
		stroke(corner,Vector2(0,12),1.7,.3,"9f6942")
		stroke(Vector2(side*116,-56),Vector2(side*116,54),1.5,.45,"bb864e")
	tri(Vector2(-125,77),Vector2(125,77),Vector2(0,-13),.55,"945532")
	tri(Vector2(-125,77),Vector2(125,77),Vector2(0,-9),.7,"ffebb9")
	for side in [-1,1]:
		stroke(Vector2(side*106,70),Vector2(0,-2),1.7,.9,tint)
		stroke(Vector2(side*97,70),Vector2(0,4),.8,1.,tint)
	stroke(Vector2(-106,70),Vector2(106,70),1.5,1.1,tint)
	for k in range(-2,3):
		disk(Vector2(k*12,52),5. if k==0 else 2.5,1.3,tint,4)
	for j in routes.size():
		var x := (j-(routes.size()-1)*.5)*100.
		var p := Vector2(x,-51.)
		stroke(p-Vector2(35,0),p+Vector2(35,0),21.,1.2,INK)
		stroke(p-Vector2(34,0),p+Vector2(34,0),19.,1.4,"ffebb9")
		for k in 2:
			disk(p+Vector2(21*(2*k-1),0),8.,1.6,FIELD[routes[j][k]],4)
		stroke(p-Vector2(9,0),p+Vector2(9,0),1.8,1.7,INK)
		for d in [-1,1]: stroke(p+Vector2(9,0),p+Vector2(3,d*5),2.,1.8,INK)
	var seal := Vector2(0,-4)
	disk(seal+Vector2(1,-2),26.,2.,INK,48,true)
	disk(seal,26.,3.,tint,48,true)
	disk(seal,22.,4.,FOIL if gold else "efba8a")
	disk(seal,20.,4.5,INK)
	disk(seal,19.,5.,tint)
	for k in 24: disk(seal+Vector2.from_angle(k*PI/12)*16.,.96,5.5,FOIL if gold else PAPER,6)
	emblem(current,FOIL if gold else PAPER)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://reply_paper.gdshader")
	mat.set_shader_parameter("grain",preload("res://model.gd").noise_texture())
	surface.set_material(mat)
	var result := surface.commit()
	surface = null
	return result

extends "res://planters.gd"

# The hitching rail runs along z=2.08, with posts every .72.
# Two bolts go through each of the four posts. Keep every fitting
# in one mesh and leave the garden path behind the reader clear.
const CENTER := Vector3(5.28,.537,2.162)
const GOLD := "f4bc57"
const INK := "123837"
var panels := []
var record := []
var pressed := Vector2.INF

func print_panel(center: Vector3,size: Vector2,region: Rect2):
	tool.set_color(Color.WHITE)
	for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
		tool.set_uv((region.position+corner*region.size)/Vector2(900,260))
		tool.add_vertex(center+Vector3((corner.x-.5)*size.x,(.5-corner.y)*size.y,0))
	tool.set_uv(Vector2.ZERO)

func disc(p: Vector3,radius: float,paint: String,points := 12,star := false):
	var last := p+Vector3.UP*radius
	for i in range(1,points+1):
		var d := radius*(.45 if star and i%2 else 1.)
		var next := p+Vector3.UP.rotated(Vector3.BACK,TAU*i/points)*d
		face(p+Vector3.BACK*.004,last,next,Color(paint))
		last = next

func arrow(x: float,d: float):
	var p := Vector3(x,-.08,.048)
	plank(p,Vector3(.083,.013,.011),GOLD)
	face(p+Vector3(.059*d,0,.007),p+Vector3(.009*d,.034,.007),p+Vector3(.009*d,-.034,.007),Color(GOLD))

func display(c,booking: Array):
	var p = c.plans
	var key := [booking[0],booking[1],p.stage_hub,p.double_stage,p.driver_badges,p.school_town()]
	if key==record: return
	record = key
	panels.clear()
	position = CENTER
	visibility_range_end = 14.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_uv(Vector2.ZERO)
	plank(Vector3.ZERO,Vector3(2.193,.72,.064),"613425")
	plank(Vector3.BACK*.031,Vector3(2.155,.689,.018),INK)
	for side in [-1,1]:
		plank(Vector3(0,.349*side,.018),Vector3(2.25,.046,.10),"995027")
		plank(Vector3(0,.331*side,.058),Vector3(2.19,.012,.019),GOLD)
		plank(Vector3(1.08*side,0,.045),Vector3(.04,.686,.034),"bc7834")
		for x in [-1.08,-.36,.36,1.08]:
			disc(Vector3(x,side*.35,.07),.013,GOLD,8)
	print_panel(Vector3(0,.249,.042),Vector2(1.92,.151),Rect2(1,191,898,68))
	var towns := [booking[0],booking[1]]
	var hub: int = p.stage_hub
	if hub>=0:
		towns = [0,1,2]
		towns.erase(hub)
		towns.insert(1,hub)
		arrow(-.356,-1.)
		arrow(.356,1.)
	else:
		arrow(0.,1.)
		if p.double_stage:
			arrow(0.,-1.)
	var width := .573 if hub>=0 else .778
	for i in towns.size():
		var town: int = towns[i]
		var x := (i-1)*.714 if hub>=0 else (i-.5)*.98
		var line := 5-hub if hub>=0 else town
		if p.stage_source(line)<0 or (hub>=0 and town!=hub): line = -1
		var center := Vector3(x,-.071,.052)
		var half := Vector2(width,.438)*.5
		panels.append([Rect2(Vector2(x,-.071)-half,half*2.),line])
		plank(center-Vector3.BACK*.008,Vector3(width+.016,.454,.012),GOLD if line>=0 else "96562e")
		print_panel(center,half*2.,Rect2(300*town+1,1,298,188))
		if line<0: continue
		var seal := center+Vector3(half.x-.048,.181,.01)
		if town==p.school_town():
			for side in [-1,1]:
				var foot := seal+Vector3(side*.022,-.067,-.004)
				plank(foot,Vector3(.029,.105,.006),"a8261c")
				plank(foot+Vector3.BACK*.004,Vector3(.007,.104,.002),GOLD)
		disc(seal,.074,"64331f",20)
		disc(seal+Vector3.BACK*.005,.067,GOLD,20)
		disc(seal+Vector3.BACK*.01,.056,"172f39",20)
		if p.driver_badges & (1<<line):
			disc(seal+Vector3.BACK*.015,.051,"ffe291",10,true)
		else: disc(seal+Vector3.BACK*.015,.017,"b7793e")
	tool.generate_normals()
	tool.index()
	mesh = tool.commit()
	tool = null
	if not material_override:
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://overland.gdshader")
		enamel.set_shader_parameter("poster",preload("res://art/overland.svg"))
		material_override = enamel

func hit(camera: Camera3D,pixel: Vector2) -> int:
	var ray := camera.project_ray_normal(pixel)
	if ray.z>=0: return -2
	var point = Plane(Vector3.BACK,CENTER.z+.052).intersects_ray(camera.project_ray_origin(pixel),ray)
	if point==null: return -2
	var at := Vector2(point.x-CENTER.x,point.y-CENTER.y)
	for item in panels:
		if item[0].has_point(at): return item[1]
	return -1 if absf(at.x)<=1.125 and absf(at.y)<=.372 else -2

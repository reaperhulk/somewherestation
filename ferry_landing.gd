extends MeshInstance3D

# Local origin is the trunnion. Timber, yoke, mouth and clapper share a
# surface. Alpha selects a moving group or the direction of the wood grain.
const PIER := Vector3(-8.08,.02,8.35)
const STEP := .52
const GOLD := "f9bd52"
const IRON := "322d29"
const OAK := "955432"
var close: ArrayMesh
var far: ArrayMesh
var foundry: int
var elapsed := 0.
var hits := 0
var boat
var unit := BoxMesh.new()

func launch():
	if not boat:
		boat = preload("res://skiff.gd").new()
		add_child(boat)
		boat.build(foundry)
	boat.show()

func mount(g):
	position = PIER
	foundry = g.service.ferry.foundry
	var finish := ShaderMaterial.new()
	finish.shader = preload("res://ferry_landing.gdshader")
	finish.set_shader_parameter("grain",preload("res://model.gd").noise_texture())
	finish.set_shader_parameter("badge",preload("res://art/ferry_plate.svg"))
	close = build(g.cars[0].metalwork,true)
	far = build(g.cars[0].metalwork,false)
	for surface in [close,far]: surface.surface_set_material(0,finish)
	mesh = far
	unit = null

func fit(eye: Vector3):
	var near := eye.distance_squared_to(PIER)<(110. if mesh==close else 90.)
	if near!=(mesh==close): mesh = close if near else far

func beam(t, p: Vector3, size: Vector3, paint: String, tag := .8, angle := 0., tilt := 0.):
	var color := Color(paint).srgb_to_linear()
	color.a = tag
	t.set_color(color)
	var basis := Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,tilt)
	var data := unit.get_mesh_arrays()
	for index in data[Mesh.ARRAY_INDEX]:
		t.set_normal(basis*data[Mesh.ARRAY_NORMAL][index])
		t.add_vertex(p+basis*(size*data[Mesh.ARRAY_VERTEX][index]))

func build(lathe, detailed: bool) -> ArrayMesh:
	var t := SurfaceTool.new()
	t.begin(Mesh.PRIMITIVE_TRIANGLES)
	var brass := "d99438" if foundry==1 else "e1c19a"
	var enamel := "126459" if foundry==1 else "8f201e"
	for side in [-1,1]:
		var x: float = .42*side
		beam(t,Vector3(x,-.739,0),Vector3(.116,1.958,.125),OAK)
		beam(t,Vector3(x,.126,0),Vector3(.154,.121,.156),IRON,1.)
		beam(t,Vector3(x,0,.078),Vector3(.077,.077,.04),GOLD,1.,PI/4.)
		beam(t,Vector3(.16,-1.06,.227*side),Vector3(1.53,.132,.071),"69351e",.65)
		if detailed:
			for depth in [-1,1]:
				beam(t,Vector3(x,-.775,.138*depth),Vector3(.068,.384,.057),"824422",.8,0.,-.569*depth)
			beam(t,Vector3(x,-.593,0),Vector3(.124,.061,.14),IRON,1.)
			beam(t,Vector3(x,-.593,.076),Vector3(.03,.03,.016),brass,1.,PI/4.)
			beam(t,Vector3(x,-.18,0),Vector3(.124,.052,.133),enamel,1.)
			beam(t,Vector3(x,.22,0),Vector3(.14,.05,.142),GOLD,1.)
	beam(t,Vector3(0,.124,0),Vector3(1.056,.103,.121),"67391f",.65)
	for i in (10 if detailed else 1):
		beam(t,Vector3(-.516+i*.15 if detailed else .159,-.961,0),Vector3(.146 if detailed else 1.5,.065,.632),[OAK,"b77940","ab6631"][i%3],.7)
	if detailed:
		beam(t,Vector3(0,.124,.07),Vector3(.496,.093,.021),IRON,.91)
		# A crank carries a hanging pull. The cord follows the tip
		# in translation and stays plumb through each reversal.
		beam(t,Vector3(.304,0,.129),Vector3(.032,.036,.296),GOLD,.5)
		beam(t,Vector3(.304,-.296,.26),Vector3(.016,.602,.016),"dfa05a",.13)
		for y in [-.59,-.717]:
			beam(t,Vector3(.304,y,.26),Vector3(.044,.023,.044),GOLD,.13)
		beam(t,Vector3(.304,-.65,.26),Vector3(.041,.119,.041),enamel,.13)
	beam(t,Vector3(0,0,0),Vector3(.808,.074,.074),IRON,1.)
	beam(t,Vector3(0,0,0),Vector3(.543,.089,.096),enamel,.5)
	var rows := [[-.13,.001,"412313",.5],[-.135,.072,"55311a",.5],[-.33,.129,"814017",.5],[-.45,.214,"59321b",.5],
		[-.45,.251,GOLD,.5],[-.427,.251,brass,.5],[-.368,.198,brass,.5],[-.193,.142,brass,.5],
		[-.122,.136,GOLD,.5],[-.097,.09,brass,.5],[-.055,.046,IRON,.5],[-.032,.041,IRON,.5],[-.032,0.]]
	if detailed:
		rows.insert(7,[-.342,.186,GOLD,.5])
		rows.insert(8,[-.329,.185,enamel,.5])
		rows.insert(9,[-.306,.176,GOLD,.5])
		rows.insert(10,[-.293,.169,brass,.5])
		rows.insert(12,[-.161,.141,GOLD,.5])
		rows.insert(13,[-.147,.146,brass,.5])
	else:
		rows = [rows[3],rows[4],rows[6],rows[7],rows[9],rows[11],rows[12]]
	lathe.spin(t,0.,rows,28 if detailed else 8)
	lathe.spin(t,0.,[[-.557,.011,IRON,0.],[-.473,.022,GOLD,0.],[-.447,.044,brass,0.],[-.419,.036,IRON,0.],[-.401,.011,IRON,0.],[-.017,.011]],12 if detailed else 4)
	t.index()
	return t.commit()

func rest():
	set_instance_shader_parameter("swing",Vector4(1.,0.,1.,0.))

func advance(g,delta: float) -> bool:
	elapsed += delta
	var phase := elapsed/STEP
	var reached := mini(8,floori(phase+.5))
	if reached>hits:
		hits = reached
		if phase-hits+.5<.45:
			var note: int = g.service.ferry.TUNES[foundry-1][hits-1]
			g.desk_sound(preload("res://audio/atlas_bell.wav"),pow(2.,note/12.))
	if phase>=9.5:
		rest()
		return false
	var swing := sin(phase*PI)*smoothstep(0.,.5,phase)*(1.-smoothstep(7.5,9.5,phase))
	set_instance_shader_parameter("swing",Vector4(cos(.26*swing),sin(.26*swing),cos(.065*swing),-sin(.065*swing)))
	return true

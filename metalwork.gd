extends MeshInstance3D

# Each row is height, radius and the metal on the way to the next row.
# A single indexed surface serves the stack, sand and steam domes and bell,
# plus the dished smokebox door, fasteners and arched cab roof.
const STEEL := "303137"
const BLACK := "141318"
const GILT := "ecb957"
const BRONZE := "955123"
const RED := "87231b"
const STACK_IRON := .56
const STACK_BAND := .58
const STACK_MESH := .60
const JACKET := .64
const DOME_ENAMEL := .66
const NUMBER_FACE := .76
const CAB_TIN := 254./255.
static var casting: ArrayMesh
static var distant: ArrayMesh
static var service: ArrayMesh

func select_detail(reduced: bool, nearest_depth := 0., pixels := 0.):
	# Keep full profiles at inspection range. Separate thresholds prevent
	# oscillation as the camera follows the locomotive around a curve.
	var limit := 96. if mesh!=casting else 84.
	var target := distant if reduced else (service if nearest_depth*limit>pixels else casting)
	if mesh!=target: mesh = target

func _init():
	if not casting:
		casting = build(false)
		distant = build(true)
		service = build(false,true)
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://metalwork.gdshader")
		enamel.set_shader_parameter("rolled",preload("res://art/rolled_steel.png"))
		enamel.set_shader_parameter("badge",preload("res://art/round_seven.svg"))
		casting.surface_set_material(0,enamel)
		distant.surface_set_material(0,enamel)
		service.surface_set_material(0,enamel)
	mesh = casting

func build(reduced: bool, medium := false) -> ArrayMesh:
	# With the tire below 28 px across, a 12-sided smokebox and
	# stack and 10-sided domes stay within half a pixel of round.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The spark screen closes the throat above the shadow core. At
	# distance collapse the tiny steps and use a plain dark cap.
	var stack := [
		[1.56,.204,BRONZE],[1.66,.194,GILT],[1.69,.169,STEEL],
		[1.84,.127,BRONZE],[1.87,.158,"49464a",STACK_IRON],
		[2.045,.298,"723c27",STACK_BAND],[2.095,.298,GILT],
		[2.102,.282,STEEL,STACK_IRON],[2.197,.181,BLACK],
		[2.218,.181,GILT],[2.247,.196,BRONZE,STACK_IRON],
		[2.247,.146,BLACK],[2.208,.141,BLACK,STACK_MESH],[2.208,0.]]
	if reduced:
		stack = [
			[1.56,.204,BRONZE],[1.66,.194,GILT],[1.69,.169,STEEL],
			[1.86,.142,"49464a"],[2.045,.298,"65402b"],[2.095,.298,GILT],
			[2.102,.282,STEEL],[2.205,.181,GILT],[2.247,.196,BRONZE],
			[2.247,.146,BLACK],[2.24,0.]]
	spin(tool,-1.18,stack,12 if reduced else 16)
	# Peened heads sit on the flats of the copper retaining band.
	# Inset the feet slightly so the low pyramids meet the sheet.
	for i in (0 if reduced else 16):
		var radial := Vector3.RIGHT.rotated(Vector3.UP,(i+0.5)*TAU/16.)
		var seat := Vector3(-1.18,2.07,0.)+radial*0.291
		var along := Vector3.UP.cross(radial)*0.019
		var rise := Vector3.UP*0.019
		var corners := [along,rise,-along,-rise]
		var tip := seat+radial*0.01
		for j in 4:
			var a: Vector3 = seat+corners[j]
			var b: Vector3 = seat+corners[(j+1)%4]
			tool.set_color(Color(GILT).srgb_to_linear())
			tool.set_normal((b-a).cross(tip-a).normalized())
			tool.add_vertex(a)
			tool.add_vertex(tip)
			tool.add_vertex(b)
	for x in [-0.45,0.145]:
		spin(tool,x,[
			[1.56,0.226,BRONZE],[1.664,0.203,GILT],[1.695,0.178,BRONZE],
			[1.711,0.161,RED,1. if reduced else DOME_ENAMEL],[1.873,0.161,GILT],[1.895,0.185,BRONZE],
			[1.922,0.185,GILT],[1.992,0.147,GILT],[2.042,0.073,BRONZE],
			[2.06,0.039,GILT],[2.075,0.0]],10 if reduced else 16,Transform3D.IDENTITY,6)
	# Vertex alpha selects the swinging shell or the clapper. The
	# fixed bearings and pin share the same opaque metal surface.
	moving_part = .5
	var lip := [[1.791,.043,BLACK],[1.703,.093,BRONZE],[1.703,.108,GILT],
		[1.722,.109,BRONZE],[1.751,.079,GILT],[1.855,.063,GILT],[1.882,0.]]
	if not reduced and not medium:
		lip = [[1.817,.033,BLACK],[1.752,.068,"5d321e"],[1.726,.089,BRONZE],
			[1.703,.096,GILT],[1.703,.106,BRONZE],[1.710,.11,GILT],
			[1.718,.11,"ce8640"],[1.723,.102,GILT],[1.751,.079,GILT],
			[1.795,.067,BRONZE],[1.8,.067,GILT],[1.807,.069,BRONZE],
			[1.812,.066,GILT],[1.839,.060,GILT],[1.858,.044,BRONZE],
			[1.858,.027,GILT],[1.877,.023,GILT],[1.877,0.]]
	spin(tool,-.81,lip,8 if reduced else (12 if medium else 20))
	moving_part = 0.
	spin(tool,-.81,[
		[1.688,.009,BRONZE],[1.708,.021,BRONZE],[1.725,.008,BLACK],[1.822,.008]],4 if reduced else 8)
	moving_part = 1.
	# Flare the feet into the curved boiler. Keep the uprights outside
	# the full swept width of the skirt, even on the return stroke.
	for side in [-1,1]:
		var mount := Transform3D(Basis.IDENTITY,Vector3(0,0,side*.146))
		var post := [[1.56,.025,STEEL],[1.86,.017,STEEL],[1.86,0.]]
		if not reduced and not medium:
			post = [[1.56,.044,BRONZE],[1.631,.044,GILT],[1.638,.037,STEEL],
				[1.661,.022,STEEL],[1.794,.017,BRONZE],[1.806,.022,STEEL],[1.839,.022,STEEL],[1.839,0.]]
		spin(tool,-.81,post,5 if reduced else 8,mount)
		if not reduced and not medium:
			var journal := Transform3D(Basis(Vector3.RIGHT,side*PI/2),Vector3(-.81,1.839,0))
			spin(tool,0.,[[.122,.028,STEEL],[.16,.028,BRONZE],[.17,.023,GILT],[.17,0.]],12,journal)
			spin(tool,0.,[[.17,.015,BRONZE],[.18,.015,GILT],[.184,.012,GILT],[.184,0.]],6,journal)
	var pin := Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-.81,1.839,0))
	spin(tool,0.,[[-.166,.013,BRONZE],[.166,.013,GILT],[.166,0.]],6,pin)
	# Twelve tapered hex heads on the smokebox. Local up points forward.
	for bolt in 12:
		var angle := bolt*TAU/12
		var center := Vector3(-1.598,1.19+0.28*sin(angle),0.28*cos(angle))
		var frame := Transform3D(Basis(Vector3.BACK,PI/2)*Basis(Vector3.UP,angle),center)
		# At distance keep the bright face and drop the subpixel walls.
		var head := [[0.022,0.021,GILT],[0.022,0.]]
		if not reduced: head.push_front([0.,0.024,BRONZE])
		spin(tool,0.,head,6,frame)
	# Turn the rim, flat bolt seat, convex door and recessed enamel badge
	# as one open shell. The existing shadow core closes the back.
	var door := Transform3D(Basis(Vector3.BACK,PI/2),Vector3(-1.56,1.19,0))
	spin(tool,0.,[
		[0.,0.352,BLACK],[0.031,0.334,"736451"],[0.038,0.316,STEEL],
		[0.038,0.248,BLACK],[0.03,0.237,"535056"],[0.058,0.215,"45434a"],
		[0.079,0.106,BRONZE],[0.09,0.106,GILT],[0.095,0.089,BRONZE],
		[0.089,0.085,RED,NUMBER_FACE],[0.089,0.]],12 if reduced else 20,door)
	cab_roof(tool)
	if not reduced:
		for side in [-1,1]: feedwater(tool,side,medium)
		lamp_bezel(tool,medium)
		for side in [-1,1]: runner(tool,side)
		draw_link(tool)
	whistle(tool,reduced or medium)
	lamp_hood(tool,reduced)
	if not reduced:
		for side in [-1,1]: handrail(tool,side,medium)
	air_pump(tool,reduced,medium)
	if not reduced and not medium:
		for side in [-1,1]: cylinder_head(tool,side)
	tool.index()
	return tool.commit()

# Local up points toward the pilot. The flat studs in the cylinder
# finish double as seats here and remain visible on the distant mesh.
const BORE := Vector3(-1.09,.60,.674)
const BARREL := Vector3(.247,.65,.247)

func cylinder_head(tool: SurfaceTool,side: int):
	var front := BORE*Vector3(1,1,side)+Vector3.LEFT*BARREL.y*.5
	var axis := Basis(Vector3.BACK,PI/2)
	var center := Transform3D(axis,front)
	spin(tool,0.,[[0.,.041,BRONZE],[.009,.041,GILT],[.013,.035,STEEL],
		[.013,.026,BLACK],[.016,.022,BRONZE],[.016,0.]],12,center)
	spin(tool,0.,[[.016,.019,BRONZE],[.026,.016,GILT],[.026,0.]],6,center)
	for i in 8:
		var angle := TAU*i/8
		var seat := front+Vector3(0,cos(angle),sin(angle))*.38*BARREL.x
		var frame := Transform3D(axis*Basis(Vector3.UP,angle),seat)
		spin(tool,0.,[[0.,.011,BRONZE],[.011,.009,GILT],[.011,0.]],6,frame)

var moving_part := 1.

func spin(tool: SurfaceTool, x: float, rows: Array, sides := 16, frame := Transform3D.IDENTITY, curved := -1):
	for i in rows.size()-1:
		var a: Array = rows[i]
		var b: Array = rows[i+1]
		var slope := Vector2(b[0]-a[0],a[1]-b[1]).normalized()
		# A continuous highlight across the two pressed brass courses.
		# Preserve the sharp lip and the joint beneath the finial.
		var lower := slope
		var upper := slope
		if i==curved or (curved>=0 and i==curved+1):
			lower = Vector2(a[1],a[0]-1.876).normalized()
			upper = Vector2(b[1],b[0]-1.876).normalized()
		var paint := Color(a[2]).srgb_to_linear()
		paint.a = a[3] if a.size()>3 else moving_part
		tool.set_color(paint)
		for j in sides:
			var angle := TAU*j/sides
			var next := TAU*((j+1)%sides)/sides
			var p := Vector3(cos(angle),0,sin(angle))
			var q := Vector3(cos(next),0,sin(next))
			point(tool,p,lower,x,a,frame)
			point(tool,q,lower,x,a,frame)
			point(tool,p,upper,x,b,frame)
			if b[1]>0:
				point(tool,p,upper,x,b,frame)
				point(tool,q,lower,x,a,frame)
				point(tool,q,upper,x,b,frame)

func point(tool: SurfaceTool, radial: Vector3, slope: Vector2, x: float, row: Array, frame: Transform3D):
	tool.set_normal(frame.basis*(radial*slope.x+Vector3.UP*slope.y))
	tool.add_vertex(frame*(Vector3(x,row[0],0)+radial*row[1]))

# The arched tin skin shares the moving metalwork surface. Its lower
# plate is a shadow-casting box, closing the underside above the crew.
func panel(tool: SurfaceTool, paint: String, a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, tag := 1.):
	var normal := (c-a).cross(b-a).normalized()
	var reverse := normal.dot(outward)<0.
	tool.set_normal(-normal if reverse else normal)
	var color := Color(paint).srgb_to_linear()
	color.a = tag
	tool.set_color(color)
	for point in [a,d,c,a,c,b] if reverse else [a,b,c,a,c,d]:
		tool.add_vertex(point)

# Fold a wear strip around the pilot. Both halves meet on the center
# plane even though their outer edges sit forward of the shadow cores.
func runner(tool: SurfaceTool, side: int):
	var toe := Vector3(-2.18,.281,0)
	var span := Vector3(.377,0,side*.657)
	var front := Vector3(-.657,0,side*.377).normalized()
	var profile := [[.016,.037,"54483d"],[.039,.037,"ba9d72"],[.046,.029,"372f2c"],
		[.046,-.027,"897564"],[.036,-.038,BLACK],[.016,-.038]]
	var inner := PackedVector3Array()
	var outer := PackedVector3Array()
	for row in profile:
		var start := toe+Vector3.UP*float(row[1])
		inner.append(start+Vector3.RIGHT*(row[0]/front.x))
		outer.append(start+span+front*row[0]+span.normalized()*.021)
	for k in profile.size()-1:
		var facing := Vector3.UP if k==0 else (Vector3.DOWN if k==4 else front)
		panel(tool,profile[k][2],inner[k],outer[k],outer[k+1],inner[k+1],facing)
	panel(tool,STEEL,outer[0],outer[1],outer[4],outer[5],span)
	panel(tool,STEEL,outer[1],outer[2],outer[3],outer[4],span)
	# One peened stud per slat, seated through the iron.
	var axes := Basis(front.cross(Vector3.UP),front,Vector3.UP)
	for i in range(1,7):
		var seat := Transform3D(axes,toe+span*(i/6.)+front*.045)
		spin(tool,0.,[[0.,.017,BRONZE],[.009,.012,GILT],[.009,0.]],6,seat)

# Sweep a hexagonal iron bar around a half circle. The two legs
# disappear inside the dark mouth of the drawhead at x = -1.921.
func draw_link(tool: SurfaceTool):
	var colors := ["817369","b6a281","71665c","433b39","292629","413c3d"]
	var prior := PackedVector3Array()
	for i in range(-1,10):
		var angle := PI*clampi(i,0,8)/8.
		var radial := Vector3(-sin(angle),0,cos(angle))
		var center := Vector3(-1.918 if i in [-1,9] else -2.017,.795,0)+radial*.039
		var ring := PackedVector3Array()
		for j in 6:
			var phase := TAU*j/6.
			ring.append(center+.013*(radial*cos(phase)+Vector3.UP*sin(phase)))
		if prior.size():
			for j in 6:
				var k := (j+1)%6
				panel(tool,colors[j],prior[j],prior[k],ring[k],ring[j],ring[j]+ring[k]-center*2.)
		prior = ring
	# Flared shoulder on a forged shank. Only the grip is brass.
	spin(tool,0.,[[.852,.029,STEEL],[.861,.029,"806853"],[.865,.016,BLACK],
		[.891,.016,BRONZE],[.895,.026,GILT],[.906,.022,BRONZE],[.906,0.]],
		8,Transform3D(Basis.IDENTITY,Vector3(-1.866,0,0)))

func crown(z: float) -> Vector3:
	return Vector3(1.,2.046-0.31*z*z,z)

func cab_roof(tool: SurfaceTool):
	const HALF := 0.665
	const EDGE := 0.625
	const TIN := "353338"
	var span := Vector3.RIGHT*HALF
	for i in 8:
		var a := crown(EDGE*(i-4)/4.)
		var b := crown(EDGE*(i-3)/4.)
		panel(tool,TIN,a-span,b-span,b+span,a+span,Vector3.UP,CAB_TIN)
		for side in [-1.,1.]:
			var out := Vector3.RIGHT*float(side)
			var p := a+out*HALF
			var q := b+out*HALF
			var drop := Vector3.DOWN*0.018
			panel(tool,"a67036",p,q,q+drop,p+drop,out)
			panel(tool,"4d2520",p+drop,q+drop,Vector3(q.x,1.898,q.z),Vector3(p.x,1.898,p.z),out)
			# Folded standing seams, raised just above the skin.
			p = a+out*0.409
			q = b+out*0.409
			var ridge := Vector3.UP*0.013
			for lip in [-1.,1.]:
				var foot := out*(0.012*float(lip))
				panel(tool,"65544a",p+foot,q+foot,q+ridge,p+ridge,Vector3.UP)
	for side in [-1.,1.]:
		var out := Vector3.BACK*float(side)
		var rim := crown(EDGE*float(side))
		var bead := rim+out*0.012+Vector3.DOWN*0.01
		var base := Vector3(1.,1.898,rim.z)
		panel(tool,BRONZE,rim-span,rim+span,bead+span,bead-span,out)
		panel(tool,GILT,bead-span,bead+span,base+span,base-span,out)
		# Close the triangular ends of the rolled eaves.
		for end in [-1.,1.]:
			tool.set_normal(Vector3.RIGHT*float(end))
			var offset := span*float(end)
			for point in [rim,base,bead] if end==side else [rim,bead,base]:
				tool.add_vertex(point+offset)
	# The ventilator has a dark throat between two flared rain lips.
	var rings := [[2.027,0.263,0.188,BLACK],[2.077,0.263,0.188,BRONZE],
		[2.064,0.286,0.211,GILT],[2.076,0.286,0.211,BLACK],
		[2.087,0.263,0.188,BLACK],[2.119,0.263,0.188,STEEL],
		[2.103,0.31,0.235,BRONZE],[2.117,0.31,0.235,TIN],
		[2.146,0.267,0.192]]
	var previous := PackedVector3Array()
	for i in rings.size():
		var ring: Array = rings[i]
		var points := PackedVector3Array()
		for corner in [Vector2.ONE,Vector2(-1,1),-Vector2.ONE,Vector2(1,-1)]:
			points.append(Vector3(1.+corner.x*ring[1],ring[0],corner.y*ring[2]))
		if i:
			for j in 4:
				var k := (j+1)%4
				var out := (points[j]+points[k])*0.5-Vector3(1.,ring[0],0.)
				if ring[0]<rings[i-1][0]: out = Vector3.DOWN
				panel(tool,rings[i-1][3],previous[j],previous[k],points[k],points[j],out)
		previous = points
	panel(tool,TIN,previous[0],previous[1],previous[2],previous[3],Vector3.UP,CAB_TIN)

# Each injector feeds a non-return valve ahead of the sand dome. Run
# the pipe above the tire and below the washout plugs, into the cab.
func feedwater(tool: SurfaceTool, side: int, medium: bool):
	const COPPER := "c87441"
	const X := -0.731
	const Z := 0.484
	const Y := 1.102
	var body := Transform3D(Basis.IDENTITY,Vector3(X,0,Z*side))
	if medium:
		spin(tool,0.,[[1.075,.04,GILT],[1.126,.04,COPPER],[1.199,.05,BRONZE],[1.24,.05,GILT],[1.271,0.]],6,body)
		spin(tool,0.,[[.39,.068,BRONZE],[.437,.068,GILT],[.475,.032]],6,Transform3D(Basis(Vector3.RIGHT,side*PI/2),Vector3(X,1.215,0)))
		spin(tool,0.,[[X,.019,COPPER],[.51,.019]],5,Transform3D(Basis(Vector3.BACK,-PI/2),Vector3(0,Y,Z*side)))
		return
	spin(tool,0.,[
		[1.062,.018,BRONZE],[1.075,.041,GILT],[1.126,.041,BRONZE],
		[1.142,.03,COPPER],[1.184,.036,GILT],[1.199,.051,BRONZE],
		[1.237,.051,STEEL],[1.246,.04,GILT],[1.271,.035,BRONZE],
		[1.271,0.]],8,body)
	var out := Basis(Vector3.RIGHT,side*PI/2)
	var tap := Transform3D(out,Vector3(X,1.215,0))
	spin(tool,0.,[[.39,.068,BRONZE],[.437,.068,GILT],[.448,.032,BRONZE],[.47,.032]],8,tap)
	var pipe := Transform3D(Basis(Vector3.BACK,-PI/2),Vector3(0,Y,Z*side))
	spin(tool,0.,[[X,.027,BRONZE],[-.67,.027,GILT],[-.644,.033,COPPER],[-.628,.019,COPPER],[.456,.019,GILT],[.51,.032]],6,pipe)
	# Straps fastened to the two aft boiler bands.
	for x in [-.36,.16]:
		var saddle := Transform3D(out,Vector3(x,Y,0))
		spin(tool,0.,[[.397,.014,STEEL],[.484,.014]],6,saddle)
		spin(tool,0.,[[x-.022,.018,BRONZE],[x-.018,.026,GILT],[x+.018,.026,BRONZE],[x+.022,.018]],6,pipe)

const VENT := .72
# Seat the foot just inside the top sheet. The rolled lip clears the
# widest part of the spark arrester, even at its full .298 radius.
func lamp_hood(tool: SurfaceTool, reduced: bool):
	if reduced:
		spin(tool,-1.590,[[1.951,.059,STEEL],[2.015,.059,BRONZE],
			[2.024,.091,GILT],[2.056,0.]],8)
		return
	spin(tool,-1.590,[
		[1.951,.079,BRONZE],[1.965,.061,"785132",VENT],
		[2.019,.061,BLACK],[2.016,.094,GILT],
		[2.028,.094,"b16b28",VENT],[2.061,0.]],12)

# Rolled front edge, recessed screw seat and a black gasket against
# the reflector. Local height points forward from the flat glass.
const GLASS := Vector3(-1.805,1.758,0)
func lamp_bezel(tool: SurfaceTool, medium: bool):
	var front := Basis(Vector3.BACK,PI/2)
	if medium:
		spin(tool,0.,[[-.034,.166,BRONZE],[.008,.166,GILT],[.008,.124,BLACK],[-.001,.118]],16,Transform3D(front,GLASS))
		return
	spin(tool,0.,[
		[-.034,.158,"704122"],[-.026,.166,GILT],[-.002,.166,BRONZE],
		[.008,.159,GILT],[.008,.152,"916337"],[.005,.148,"a67639"],
		[.005,.130,GILT],[.011,.126,"b37c3d"],[.008,.121,BLACK],
		[-.001,.118]],24,Transform3D(front,GLASS))
	for i in 8:
		var angle := (i+.5)*TAU/8.
		var center := GLASS+Vector3(-.005,.139*sin(angle),.139*cos(angle))
		spin(tool,0.,[[0.,.007,BRONZE],[.004,.0055,"ffe39e"],[.004,0.]],6,Transform3D(front,center))

# The narrow throat between the cup and the bell sits above the steam dome.
const WHISTLE := Vector3(.145,2.189,0.)
const VALVE_PIN := Vector3(.145,2.102,.182)
const VALVE_EYE := Vector3(.239,1.961,.182)
const GUIDE := Vector3(.330,1.985,.182)

func whistle(tool: SurfaceTool, reduced: bool):
	if reduced:
		spin(tool,WHISTLE.x,[[2.04,.046,BRONZE],[2.16,.035,GILT],
			[2.183,.072,BRONZE],[2.358,.069,GILT],[2.385,0.]],6)
		return
	spin(tool,WHISTLE.x,[
		[2.039,.069,BRONZE],[2.063,.067,GILT],[2.072,.03,BRONZE],
		[2.118,.03,GILT],[2.128,.057,BRONZE],[2.166,.074,GILT],
		[2.179,.074,BLACK],[2.179,.021,STEEL],[2.207,.021,BLACK],
		[2.207,.069,GILT],[2.346,.069,BRONZE],[2.355,.076,GILT],
		[2.37,.071,BRONZE],[2.385,.023,GILT],[2.408,.02,GILT],[2.408,0.]],10)
	# Cross shaft on the engineer's side. The link ends just outside the dome.
	var pivot := VALVE_PIN
	var shaft := Transform3D(Basis(Vector3.RIGHT,PI/2),pivot)
	spin(tool,0.,[[-.166,.016,BRONZE],[-.028,.016,GILT],[-.021,.028,BRONZE],[.017,.028,GILT],[.017,0.]],6,shaft)
	var eye := VALVE_EYE
	var link := eye-pivot
	moving_part = .82
	spin(tool,0.,[[0.,.015,STEEL],[link.length(),.011]],6,Transform3D(Basis(Quaternion(Vector3.UP,link.normalized())),pivot))
	spin(tool,0.,[[-.015,.022,BRONZE],[.015,.022,GILT],[.015,0.]],6,Transform3D(shaft.basis,eye))
	var cord := GUIDE-eye
	moving_part = .92
	spin(tool,0.,[[0.,.006,"aa7942"],[cord.length(),.006]],4,Transform3D(Basis(Quaternion(Vector3.UP,cord.normalized())),eye))
	moving_part = 1.
	# Recess the cord end in the dark bore of a fixed brass fairlead.
	var socket := Transform3D(Basis(Vector3.BACK,PI/2),GUIDE)
	spin(tool,0.,[[-.009,.025,BRONZE],[-.002,.025,GILT],[.005,.019,BRONZE],
		[.005,.011,BLACK],[-.002,.009,BLACK],[-.002,0.]],8,socket)

# Single-stage brake compressor on the engineer's running board.
# The narrow waist exposes the piston rod between steam and air cylinders.
const PUMP := Vector3(-1.269,.966,.553)

func handrail(tool: SurfaceTool, side: int, medium: bool):
	# Run from the cab to a capped end above the pump exhaust.
	const HEIGHT := 1.432
	var rail := Transform3D(Basis(Vector3.BACK,PI/2),Vector3(0,HEIGHT,side*.416))
	spin(tool,0.,[[-.511,.014,GILT],[1.45,.014,BRONZE],
		[1.456,.019,GILT],[1.471,.012,GILT],[1.476,0.]],6,rail)
	var outward := Basis(Vector3.RIGHT,side*PI/2)
	for i in 4:
		var x := -1.4+.52*i
		if medium:
			spin(tool,0.,[[.36,.017,BRONZE],[.416,.017]],5,Transform3D(outward,Vector3(x,HEIGHT,0)))
			continue
		# Feet bed into the four jacket bands. The collars wrap the grip.
		spin(tool,0.,[[.36,.024,BRONZE],[.391,.024,GILT],[.401,.013,STEEL],
			[.416,.013]],6,Transform3D(outward,Vector3(x,HEIGHT,0)))
		spin(tool,0.,[[-x-.024,.014,BRONZE],[-x-.016,.023,GILT],
			[-x+.016,.023,BRONZE],[-x+.024,.014]],6,rail)
		if i<3:
			# Washout plugs between bands, over the painted sockets.
			spin(tool,0.,[[.409,.028,BRONZE],[.437,.028,GILT],[.443,.023,GILT],
				[.443,0.]],6,Transform3D(outward,Vector3(x+.26,1.155,0)))

func air_pump(tool: SurfaceTool, reduced: bool, medium: bool):
	var frame := Transform3D(Basis.IDENTITY,PUMP)
	if reduced:
		spin(tool,0.,[[0.,.094,STEEL],[.21,.094,BRONZE],[.26,.065,STEEL],
			[.31,.099,STEEL],[.50,.099,GILT],[.53,0.]],6,frame)
		return
	const IRON := "514445"
	const COPPER := "c87441"
	var rows := [[0.,.106,BLACK],[.024,.106,BRONZE],[.034,.081,BLACK]]
	for i in 5:
		var y := .042+.03*i
		rows.append_array([[y,.098,IRON],[y+.009,.098,BLACK],[y+.018,.081,BLACK]])
	rows.append_array([[.192,.081,BRONZE],[.2,.103,IRON],[.22,.103,BRONZE],
		[.226,.038,GILT],[.245,.015,"f4dfc9"],[.309,.015,BRONZE],
		[.309,.099,GILT],[.32,.099,IRON],[.323,.089,STEEL,JACKET],
		[.468,.089,BRONZE],[.474,.102,GILT],[.491,.102,IRON],
		[.491,.056,BRONZE],[.509,.038,GILT],[.538,.038,BRONZE],[.545,0.]])
	if medium:
		# Keep copper return lines, steam jacket and animated collar.
		rows = [[0.,.102,BLACK],[.192,.099,BRONZE]]+rows.slice(19)
	spin(tool,0.,rows,8 if medium else 12,frame)
	# Six hex heads sit on the flat annulus, clear of the oil cup.
	for index in (0 if medium else 6):
		var seat := Vector3(.078,.491,0.).rotated(Vector3.UP,index*TAU/6)
		spin(tool,0.,[[0.,.011,BRONZE],[.011,.011,GILT],[.011,0.]],6,frame.translated_local(seat))
	# The brass collar slides between the two gland faces.
	moving_part = .98
	spin(tool,0.,[[.246,.014,BRONZE],[.249,.027,GILT],[.258,.027,BRONZE],[.261,.014]],8,frame)
	moving_part = 1.
	for x in [-.076,.076]:
		spin(tool,x,[[.218,.012,IRON],[.317,.012]],6,frame)
	# Exhaust stub into the smokebox and copper return to the cab.
	var exhaust := Transform3D(Basis(Vector3.RIGHT,-PI/2),PUMP+Vector3.UP*.397)
	spin(tool,0.,[[.075,.027,BRONZE],[.173,.027,GILT],[.18,.042,IRON],[.207,.042]],8,exhaust)
	var outlet := PUMP+Vector3.UP*.057+Vector3.FORWARD*.04
	var along := Basis(Vector3.BACK,-PI/2)
	spin(tool,0.,[[.066,.022,BRONZE],[.126,.022,GILT],[.146,.027,COPPER],
		[.157,.012,COPPER],[.722,.012,GILT],[.737,.019,COPPER],[.752,.012]],6,Transform3D(along,outlet))
	var elbow := outlet+Vector3.RIGHT*.745
	spin(tool,0.,[[-.01,.016,COPPER],[.284,.016,BRONZE],[.31,.022,GILT],[.321,.019]],6,Transform3D(Basis.IDENTITY,elbow))
	spin(tool,0.,[[-.013,.016,COPPER],[.14,.016,GILT],[.166,.023,COPPER],[.183,.016,COPPER],
		[.99,.016,BRONZE],[1.04,.027]],6,Transform3D(along,elbow+Vector3.UP*.31))

# Pressure builds as the tender fills. The crane clock pauses in menus
# and is cleared on departure. Consume missed strokes without replaying them.
const REVERSALS := [.25,.50,.78,1.10,1.50,2.]
const STROKES := [preload("res://audio/compress.wav"),preload("res://audio/return_stroke.wav")]

func charge(previous: float, now: float, sounds):
	var index := REVERSALS.bsearch(now,false)
	if sounds and index>0:
		var impact: float = REVERSALS[index-1]
		if previous<impact and now-impact<.09:
			sounds.contact(to_global(PUMP+Vector3.UP*.27),STROKES[(index-1)%2],1.04-.014*index,-14.)
	var lift := 0.
	if index<REVERSALS.size() and now>0.:
		var start: float = REVERSALS[index-1] if index else 0.
		var phase := smoothstep(start,REVERSALS[index],now)
		lift = .035*(phase if index%2==0 else 1.-phase)
	set_instance_shader_parameter("pump_lift",lift)

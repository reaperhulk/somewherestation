extends MeshInstance3D

# Each row is height, radius and the metal on the way to the next row.
# A single indexed surface serves the stack, sand and steam domes and bell,
# plus the dished smokebox door and its fasteners.
const STEEL := "303137"
const BLACK := "141318"
const GILT := "ecb957"
const BRONZE := "955123"
const RED := "87231b"
static var casting: ArrayMesh

func _init():
	if not casting:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		spin(tool,-1.18,[
			[1.56,0.204,BRONZE],[1.66,0.194,GILT],[1.69,0.169,STEEL],
			[1.84,0.127,BRONZE],[1.87,0.158,STEEL],[2.048,0.292,BLACK],
			[2.092,0.292,STEEL],[2.21,0.181,GILT],[2.247,0.196,BRONZE],
			[2.247,0.146,BLACK],[1.94,0.108]])
		for x in [-0.45,0.145]:
			spin(tool,x,[
				[1.56,0.226,BRONZE],[1.664,0.203,GILT],[1.695,0.178,BRONZE],
				[1.711,0.161,RED],[1.873,0.161,GILT],[1.895,0.185,BRONZE],
				[1.922,0.185,GILT],[1.992,0.147,GILT],[2.042,0.073,BRONZE],
				[2.06,0.039,GILT],[2.075,0.0]])
		# Vertex alpha selects the swinging shell or the clapper. The
		# fixed bearings and pin share the same opaque metal surface.
		moving_part = 0.5
		spin(tool,-0.81,[
			[1.791,0.043,BLACK],[1.703,0.093,BRONZE],[1.703,0.108,GILT],[1.722,0.109,BRONZE],[1.751,0.079,GILT],
			[1.855,0.063,GILT],[1.882,0.0]],12)
		moving_part = 0.
		spin(tool,-0.81,[
			[1.697,0.009,BRONZE],[1.715,0.021,BRONZE],[1.731,0.008,BLACK],[1.822,0.008]],6)
		moving_part = 1.
		for side in [-1,1]:
			var mount := Transform3D(Basis.IDENTITY,Vector3(0,0,side*0.128))
			spin(tool,-0.81,[[1.606,0.025,STEEL],[1.86,0.017,STEEL],[1.86,0.]],6,mount)
		var pin := Transform3D(Basis(Vector3.RIGHT,PI/2),Vector3(-0.81,1.839,0))
		spin(tool,0.,[[-0.15,0.013,BRONZE],[0.15,0.013,GILT],[0.15,0.]],6,pin)
		# Twelve tapered hex heads on the smokebox. Local up points forward.
		for bolt in 12:
			var angle := bolt*TAU/12
			var center := Vector3(-1.598,1.19+0.28*sin(angle),0.28*cos(angle))
			var frame := Transform3D(Basis(Vector3.BACK,PI/2)*Basis(Vector3.UP,angle),center)
			spin(tool,0.,[[0.,0.024,BRONZE],[0.022,0.021,GILT],[0.022,0.]],6,frame)
		# Turn the rim, flat bolt seat, convex door and recessed enamel badge
		# as one open shell. The existing shadow core closes the back.
		var door := Transform3D(Basis(Vector3.BACK,PI/2),Vector3(-1.56,1.19,0))
		spin(tool,0.,[
			[0.,0.352,BLACK],[0.031,0.334,"736451"],[0.038,0.316,STEEL],
			[0.038,0.248,BLACK],[0.03,0.237,"535056"],[0.058,0.215,"45434a"],
			[0.079,0.106,BRONZE],[0.09,0.106,GILT],[0.095,0.089,BRONZE],
			[0.089,0.085,RED],[0.089,0.]],20,door)
		tool.index()
		casting = tool.commit()
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://metalwork.gdshader")
		casting.surface_set_material(0,enamel)
	mesh = casting

var moving_part := 1.

func spin(tool: SurfaceTool, x: float, rows: Array, sides := 16, frame := Transform3D.IDENTITY):
	for i in rows.size()-1:
		var a: Array = rows[i]
		var b: Array = rows[i+1]
		var slope := Vector2(b[0]-a[0],a[1]-b[1]).normalized()
		var paint := Color(a[2]).srgb_to_linear()
		paint.a = moving_part
		tool.set_color(paint)
		for j in sides:
			var angle := TAU*j/sides
			var next := TAU*((j+1)%sides)/sides
			var p := Vector3(cos(angle),0,sin(angle))
			var q := Vector3(cos(next),0,sin(next))
			point(tool,p,slope,x,a,frame)
			point(tool,q,slope,x,a,frame)
			point(tool,p,slope,x,b,frame)
			if b[1]>0:
				point(tool,p,slope,x,b,frame)
				point(tool,q,slope,x,a,frame)
				point(tool,q,slope,x,b,frame)

func point(tool: SurfaceTool, radial: Vector3, slope: Vector2, x: float, row: Array, frame: Transform3D):
	tool.set_normal(frame.basis*(radial*slope.x+Vector3.UP*slope.y))
	tool.add_vertex(frame*(Vector3(x,row[0],0)+radial*row[1]))

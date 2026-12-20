extends MeshInstance3D

# One small indexed surface for the cut sandstone, tile, glazing and water.
# The original plaza batches keep the distant silhouette and its shadow.
const CENTER := Vector3(-4.,2.25,-15.)
const POOL := .415
const IMPACT := .81
const EIGHTH := PI/4.
static var castings := {}
var tool: SurfaceTool

func build(done: bool, column: bool):
	position = CENTER
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 27.
	visibility_range_end_margin = 2.
	var stage := 2 if done else int(column)
	if not castings.has(stage):
		tool = SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		profile([[1.11,.31],[1.186,.36],[1.186,.421],[1.158,.458],[1.025,.458],[1.,.429],[1.,.387]],
			["985737","cd8a50","e9b878","f6cb92","cf9359","906044"])
		profile([[1.088,.125],[1.088,.267]],["267472"],3)
		if column:
			profile([[.285,.39],[.285,.47],[.218,.49],[.174,.58],[.139,.6]],["804425","e8b468","bd773d","f8cd87"])
			profile([[.15,1.04],[.18,1.14],[.279,1.16],[.415,1.24],[.45,1.384],[.468,1.401],[.468,1.451],[.43,1.48],[.115,1.48]],
				["bb733f","f5ce86","954827","237470","dda431","ffe2a0","c57a30","277478"])
		if done:
			for i in 8: pour(i)
		tool.index()
		tool.optimize_indices_for_cache()
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://fountain.gdshader")
		paint.set_shader_parameter("stone",preload("res://art/grit.png"))
		tool.set_material(paint)
		castings[stage] = tool.commit()
		tool = null
	mesh = castings[stage]

func point(p: Vector3, normal: Vector3, tint: Color, kind: int, uv: Vector2):
	tool.set_normal(normal)
	tool.set_color(tint)
	tool.set_uv(uv)
	tool.set_uv2(Vector2(kind,0))
	tool.add_vertex(p)

func profile(rings: Array, paints: Array, kind := 0):
	for j in paints.size():
		var slope := Vector2(rings[j+1][1]-rings[j][1],rings[j][0]-rings[j+1][0]).normalized()
		var tint := Color(paints[j]).srgb_to_linear()
		for i in 32:
			for corner in [0,2,1,1,2,3]:
				var u: float = (i+corner%2)/32.
				var r: Array = rings[j+corner/2]
				var axis := Vector3.RIGHT.rotated(Vector3.UP,TAU*u)
				point(axis*r[0]+Vector3.UP*r[1],axis*slope.x+Vector3.UP*slope.y,tint,kind,Vector2(u,float(corner/2)))

# In normalized flight time the jet drops 1.20 units under gravity.
# Its cross section narrows as speed rises. The toe dips into the pool.
static func center(t: float) -> Vector2:
	return Vector2(.433+(IMPACT-.433)*t,1.423+.192*t-1.20*t*t)

func pour(i: int):
	var radial := Vector3.RIGHT.rotated(Vector3.UP,EIGHTH*i)
	var side := radial.cross(Vector3.UP)
	var base := Vector3.UP*POOL
	# Pool coordinates are local to each jet. Mirror the ripple at the
	# two sector boundaries so every splash costs one distance function.
	for j in 4:
		for k in [-1,j+1,j]:
			var v := Vector3.ZERO if k<0 else radial.rotated(Vector3.UP,(k-2)*EIGHTH*.25)*1.025
			point(base+v,Vector3.UP,Color.WHITE,1,Vector2(radial.dot(v)-IMPACT,side.dot(v)))
	for j in 8:
		for k in 5:
			for corner in [0,2,1,1,2,3]:
				var t: float = (j+corner/2)*.127
				var angle: float = TAU*(k+corner%2)/5.
				var p := center(t)
				var tangent := radial*.377+Vector3.UP*(.192-2.4*t)
				var n := side*cos(angle)+tangent.cross(side).normalized()*sin(angle)
				var radius := .027*sqrt(.41/tangent.length())
				point(radial*p.x+Vector3.UP*p.y+n*radius,n,Color.WHITE,2,Vector2(t,i*.327))

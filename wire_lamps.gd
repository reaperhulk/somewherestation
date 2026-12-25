extends MeshInstance3D

# One opaque surface for all three porch bays. Brass caps mark gold stops.
const POSTS := [-3.7,-2.,0.,1.7]
const GLASS := ["ff6334","58e899","78b2ff"]
var order := []
var medal := 0

func hang(wire):
	if order==wire.visits and medal==wire.gold: return
	order = wire.visits.duplicate()
	medal = wire.gold
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 25.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in order.size():
		var bay := i/3
		var x := lerpf(POSTS[bay],POSTS[bay+1],(i%3+1)*.25)
		var center := Vector3(x,1.831-.018*int(i%3==1),6.12)
		var metal := "ffbf47" if medal&(1<<i) else "40282a"
		var glass: String = GLASS[order[i]]
		var profile := [[.001,-.144],[.061,-.127],[.073,-.097],[.104,-.051],[.104,.047],[.067,.094],[.077,.107],[.014,.143],[.012,.188]]
		for j in 8:
			var a: Array = profile[j]
			var b: Array = profile[j+1]
			a = [a[0]*.76,a[1]*.67]
			b = [b[0]*.76,b[1]*.67]
			var lit := j in [2,3,4]
			var paint := Color(glass if lit else metal).srgb_to_linear()
			paint.a = 1. if lit else 0.
			for k in 10:
				var left := Vector3(sin(k*TAU/10),0,cos(k*TAU/10))
				var right := left.rotated(Vector3.UP,TAU/10)
				var normal := (left+right).normalized()
				var base: Vector3 = center+Vector3.UP*a[1]
				var top: Vector3 = center+Vector3.UP*b[1]
				tool.set_color(paint)
				tool.set_normal((normal*(b[1]-a[1])+Vector3.UP*(a[0]-b[0])).normalized())
				for p in [base+left*a[0],top+left*b[0],top+right*b[0],base+left*a[0],top+right*b[0],base+right*a[0]]:
					tool.add_vertex(p)
	tool.index()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://wire_lamps.gdshader")
	tool.set_material(paint)
	mesh = tool.commit()

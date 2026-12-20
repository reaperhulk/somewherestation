extends "res://shop_display.gd"

# One surface for the stand, turned clay and painted decoration.
const GLAZE := ["ae351f","127052","224e83"]
const CREAM := "ffdf99"
const GOLD := "ffb22d"
const INK := "321d22"
const SIDES := 24
var catalog := 0

func vessel(town: int, count: int, sides: int):
	var center := Vector3((town-1)*0.331,0.51,0)
	# Ground the foot on the boards without a separate shadow caster.
	for i in sides:
		surface.set_normal(Vector3.UP)
		surface.set_color(Color("402015").srgb_to_linear())
		surface.add_vertex(center+Vector3.UP*0.001)
		for j in [i+1,i]:
			var angle: float = TAU*j/sides
			surface.set_color(Color("a86132").srgb_to_linear())
			surface.add_vertex(center+Vector3(sin(angle)*0.103,0.001,cos(angle)*0.103))
	var neck: float = [0.065,0.043,0.097][town]
	var height: float = [0.32,0.411,0.289][town]
	var glaze: String = GLAZE[town]
	var profile := PackedVector2Array([
		Vector2(0.077,0),Vector2(0.079,0.018),Vector2(0.114,0.057),
		Vector2(0.132,0.096),Vector2(0.135,0.109),Vector2(0.14,0.154),
		Vector2(0.14,0.168),Vector2(0.129,0.208),Vector2(0.122,0.218),
		Vector2(neck,0.261),Vector2(neck,height-0.023),Vector2(neck+0.012,height-0.015),
		Vector2(neck+0.012,height),Vector2(neck-0.009,height),Vector2(neck-0.009,0.248),Vector2(0,0.242)])
	var bands := [INK,glaze,glaze,CREAM,glaze,CREAM,glaze,CREAM,glaze,glaze,INK,GOLD,CREAM,INK,INK]
	for j in bands.size():
		var a := profile[j]
		var b := profile[j+1]
		var slope := (b-a).normalized()
		# Keep all 24 painted teeth even on a twelve-sided jar. Place
		# the extra vertices on the chords of the neighboring rings.
		var steps := SIDES if j==6 else sides
		var midpoint := Vector2(cos(PI/sides),1)
		for i in steps:
			var start := midpoint if steps>sides and i%2==1 else Vector2.ONE
			var end := midpoint if steps>sides and i%2==0 else Vector2.ONE
			surface.set_color(Color(bands[j]).srgb_to_linear())
			point(center,a*start,slope,i,steps)
			point(center,b*start,slope,i,steps)
			point(center,a*end,slope,i+1,steps)
			if b.x==0: continue # The second triangle collapses at the axis.
			if j==6: surface.set_color(Color(CREAM).srgb_to_linear())
			point(center,a*end,slope,i+1,steps)
			point(center,b*start,slope,i,steps)
			point(center,b*end,slope,i+1,steps)
	# Center the six possible gold diamonds on the aisle-facing side.
	for i in count:
		var x := (i-0.5*(count-1))*1.22
		var slope := Vector2(0.005,0.045).normalized()
		surface.set_color(Color(GOLD).srgb_to_linear())
		for y in [-1,1]:
			point(center,Vector2(0.14,0.132),slope,x-y*0.46)
			point(center,Vector2(0.14+y*0.002,0.132+y*0.02),slope,x)
			point(center,Vector2(0.14,0.132),slope,x+y*0.46)

func mount(bits: int):
	if catalog==bits: return
	catalog = bits
	position = Vector3(-2.056,0.28,-0.555)
	visibility_range_end = 10
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rebuild(build_display,.39)

func build_display(compact: bool):
	var bits := catalog
	for side in [-1,1]:
		for z in [-0.133,0.133]:
			plank(Vector3(0.432*side,0.234,z),Vector3(0.054,0.468,0.054),"734029")
		plank(Vector3(0,0.414,0.158*side),Vector3(0.911,0.094,0.03),"944526")
		plank(Vector3(0,0.481,0.1*side),Vector3(1.044,0.058,0.196),"c57c3c" if side==1 else "b86d37")
	for x in [-0.433,0.433]:
		plank(Vector3(x,0.415,0.176),Vector3(0.021,0.021,0.006),GOLD)
	for town in 3:
		var count := 0
		for theme in 3:
			var pair := (bits>>(theme*6+town*2))&3
			count += (pair&1)+(pair>>1)
		if count: vessel(town,count,12 if compact else SIDES)

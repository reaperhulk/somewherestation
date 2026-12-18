extends Node3D

# One contiguous height field with a cutaway edge. All scenery uses the
# same world coordinates, including the clearance around the oval.
const WIDTH := 128
const DEPTH := 88
const WATER := -1.31
const BED := -1.68
var noise := FastNoiseLite.new()

func _init():
	noise.seed = 1887
	noise.frequency = 0.65
	noise.fractal_octaves = 4

func river(x: float,z: float) -> float:
	return absf(x + 9.8 + 1.45*sin(z*0.52) - 0.6*cos(z*0.85))

func rail(x: float,z: float) -> float:
	return absf(Vector2(x/12,z/7.8).length()-1)*7.8

func elevation(x: float,z: float) -> float:
	var n := noise.get_noise_2d(x,z)
	var rough := smoothstep(0.72,2.4,rail(x,z))*smoothstep(0.0,2.0,maxf(absf(x)-6.9,absf(z)-6.3))
	var bank := river(x,z)+0.26*n
	var cut := -BED*(1-smoothstep(0.68,1.82,bank))
	var ridge := maxf(0,maxf(-z-6.4,absf(x)-12.2)-maxf(z+3,0)*0.58)
	var hill := clampf(ridge*0.66+n*0.45,0,1.2)
	return rough*(0.28+0.5*n+hill*1.22)*smoothstep(1,2.5,bank)-cut-0.012

func vertex_at(col: int,row: int) -> Vector3:
	var x := clampf(col*0.25-16,-16,16)
	var z := clampf(row*0.25-11,-11,11)
	var edge := col<0 or row<0 or col>WIDTH or row>DEPTH
	return Vector3(x,-1.89 if edge else elevation(x,z),z)

func build(texture: Texture2D):
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(-1,DEPTH+2):
		for col in range(-1,WIDTH+2):
			var v := vertex_at(col,row)
			var bank := river(v.x,v.z)
			var trail := minf(absf(v.z-0.7-0.35*sin(v.x*0.71)),absf(v.x+1.0))
			var tint := Color("eeb273").lerp(Color("b15d36"),smoothstep(0.18,1.6,v.y))
			var shade := smoothstep(0.22,1.55,Vector2(v.x+6.0,v.z-3.0).length())
			tint = tint.lerp(Color("ffdaa1"),(1-smoothstep(0.5,1.15,trail))*(1-smoothstep(4,7,v.z)))
			tint = tint.lerp(Color("685441"),1-smoothstep(0.58,1.05,rail(v.x,v.z)))
			tint = tint.lerp(Color("796f46"),1-smoothstep(0.8,2.4,bank))
			if v.y < BED-0.1:
				tint = Color("9c4e2e")
			surface.set_color(tint.srgb_to_linear() * lerpf(0.52,1.0,shade))
			surface.add_vertex(v)
			if row>=0 and col>=0:
				var d := (row+1)*(WIDTH+3)+col+1
				var a := d-WIDTH-4
				for idx in [a,a+1,d,a,d,d-1]:
					surface.add_index(idx)
	surface.generate_normals()
	var land := MeshInstance3D.new()
	land.mesh = surface.commit()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sand.gdshader")
	paint.set_shader_parameter("grain",texture)
	paint.set_shader_parameter("grit_tex",preload("res://art/grit.png"))
	land.material_override = paint
	land.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(land)
	var water := MeshInstance3D.new()
	var stream := BoxMesh.new()
	# Recess the end caps behind the cutaway walls.
	stream.size = Vector3(6.6,0.56,21.998)
	water.position = Vector3(-9.8,WATER-0.28,0)
	water.mesh = stream
	var ripple := ShaderMaterial.new()
	ripple.shader = preload("res://stream.gdshader")
	ripple.set_shader_parameter("grain",texture)
	water.material_override = ripple
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

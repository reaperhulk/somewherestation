extends RefCounted

# The moving hands, sleeve and pole precede every mail desk upgrade.
const FACE := Vector3(-2.085,1.376,6.164)
const SHOULDER := Vector3(-1.37,1.074,6.08)
const STAFF_CENTER := Vector3(0,0.106,0)
const STAFF_SIZE := Vector3(0.025,0.37,0.025)
const HOIST := Vector3(0.011,0.208,0)
var flag := MeshInstance3D.new()
var dial := MeshInstance3D.new()
var hands: int
var sleeve: int
var glove: int
var forearm: int
const UPPER := 0.181
const LOWER := 0.181
const CUFF := 52
const BADGE := 53
var staff: int
var minute := -1
var raise_angle := -1.0
var parts := {}
const NECK := Vector3(-1.55,1.095,6.06)
var head := []
var glance := -1.0

func build(m):
	baggage_cart(m)
	timepiece(m)
	var base := Vector3(-1.55,0.34,6.06)
	sleeve = m.groups[1].size()+3
	glove = m.groups[2].size()+1
	var first := [m.groups[0].size()+2,m.groups[1].size()+6,m.groups[2].size()+2]
	m.figure(base,"284051","23363c","de975e",1.08,false,"513122")
	# Pull the brim forward as a leather visor. The brass cord sits above it.
	var brim: int = first[1]
	m.groups[1][brim][0] = Transform3D(Basis(Vector3.RIGHT,0.09).scaled_local(Vector3(0.267,0.019,0.294)),base+Vector3(0,0.941,0.046))
	m.part(base+Vector3.UP*0.966,Vector3(0.253,0.035,0.253),m.IRON,Vector3.ZERO,1)
	m.part(base+Vector3.UP*0.982,Vector3(0.258,0.009,0.258),m.BRASS,Vector3.ZERO,1)
	m.part(base+Vector3.UP*1.041,Vector3(0.284,0.047,0.284),"284051",Vector3.ZERO,1)
	m.part(base+Vector3(0,1.003,0.143),Vector3(0.059,0.036,0.048),m.BRASS,Vector3(PI/2,0,0),1,BADGE)
	for side in [-1,1]:
		m.part(base+Vector3(side*0.03,0.818,0.111),Vector3(0.077,0.026,0.03),"513122",Vector3(0,side*0.24,-side*0.22),2)
		m.part(base+Vector3(side*0.058,0.808,0.102),Vector3(0.027,0.014,0.021),"513122",Vector3(0,0,side*0.37),2)
	for shape in 3:
		for i in range(first[shape],m.groups[shape].size()):
			head.append([shape,i,m.groups[shape][i][0]])
	head.append([m.HEAD,0,m.groups[m.HEAD][0][0]])
	# Keep the extra sleeve out of the head pivot. The two cuffs
	# share a finish and measure their braid from the wrist end.
	m.groups[1][sleeve-2][2].r = CUFF
	forearm = m.groups[1].size()
	m.part(base,Vector3.ONE,"284051",Vector3.ZERO,1,CUFF)
	for side in [-1,1]:
		m.part(base+Vector3(side*0.051,0.706,0.12),Vector3(0.068,0.074,0.015),"fff0d6",Vector3(0,side*0.31,-side*0.58))
		m.part(base+Vector3(side*0.029,0.69,0.144),Vector3(0.051,0.036,0.022),"82291b",Vector3(0,0,side*0.19))
		m.part(base+Vector3(side*0.067,0.587,0.102),Vector3(0.026,0.15,0.019),"172836",Vector3(0,side*0.42,-side*0.34))
	m.part(base+Vector3(0,0.69,0.152),Vector3.ONE*0.033,"b43923",Vector3.ZERO,2)
	for j in 3:
		m.part(base+Vector3(0,0.48+j*0.074,0.124),Vector3.ONE*0.026,m.BRASS)
	staff = m.groups[0].size()
	m.part(base,STAFF_SIZE,"ad7133")
	var linen := QuadMesh.new()
	linen.size = Vector2(0.226,0.16)
	linen.subdivide_width = 11
	linen.subdivide_depth = 2
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://signal_flag.gdshader")
	linen.material = cloth
	flag.mesh = linen
	flag.extra_cull_margin = 0.26
	flag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flag.visibility_range_end = 30.
	m.add_child(flag)

func timepiece(m):
	var axis := Vector3(PI/2,0,0)
	# Fit the bracket between the clock bezel and the lantern base.
	m.part(FACE+Vector3(0,0.227,-0.038),Vector3(0.061,0.036,0.061),m.IRON)
	m.part(FACE+Vector3(0,0.243,-0.126),Vector3(0.085,0.021,0.234),m.BRASS)
	m.part(FACE-Vector3.BACK*0.085,Vector3(0.47,0.132,0.47),m.IRON,axis,1)
	m.part(FACE-Vector3.BACK*0.026,Vector3(0.426,0.042,0.426),m.BRASS,axis,1)
	m.part(FACE,Vector3(0.383,0.019,0.383),"fff3d6",axis,1)
	for i in 12:
		var angle := TAU*i/12
		m.part(FACE+Vector3(0,0.157,0.013).rotated(Vector3.BACK,angle),Vector3(0.023 if i%3==0 else 0.013,0.043,0.008),m.IRON,Vector3(0,0,angle))
	# One cutout over the large, legible hour marks near the station.
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = preload("res://art/dial.png")
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.5
	var plate := QuadMesh.new()
	plate.size = Vector2.ONE*0.389
	plate.material = paint
	dial.mesh = plate
	dial.position = FACE+Vector3.BACK*0.019
	dial.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dial.visibility_range_end = 12
	m.add_child(dial)
	m.part(FACE+Vector3.BACK*0.045,Vector3(0.032,0.017,0.032),m.BRASS,axis,1)
	hands = m.groups[0].size()
	for i in 4:
		m.part(FACE,Vector3.ONE*0.01,m.IRON)

static func hour_for(day: int) -> int:
	return (day+7)%12+1

func set_time(day: int, journey: float):
	# One dial revolution per circuit, with the hour hand carrying over
	# to the next departure. A stopped train needs no transform writes.
	var ticks := hour_for(day)%12*60+floori(journey*60.0)
	if ticks!=minute:
		minute = ticks
		for i in 2:
			var angle := -TAU*ticks/(60 if i==0 else 720)
			var h := 0.168 if i==0 else 0.113
			var b := Basis(Vector3.BACK,angle)
			var depth := 0.027+i*0.009
			var center := FACE+b*Vector3(0,h*0.4,depth)
			parts[0].set_instance_transform(hands+i,Transform3D(b.scaled_local(Vector3(0.008+i*0.005,h,0.006)),center))
			var tip := FACE+b*Vector3(0,h*0.78,depth)
			var diamond := b*Basis(Vector3.BACK,PI/4)
			var width := 0.021+i*0.008
			parts[0].set_instance_transform(hands+i+2,Transform3D(diamond.scaled_local(Vector3(width,width,0.007)),tip))
	# Follow the departing engine, then look back along the platform.
	var look := smoothstep(0.0,0.11,journey)*(1.0-smoothstep(0.23,0.39,journey))
	if look!=glance:
		glance = look
		var turn := Basis(Vector3.UP,-0.78*look)*Basis(Vector3.RIGHT,-0.11*look)
		var pivot := Transform3D(turn,NECK-turn*NECK)
		for piece in head:
			parts[piece[0]].set_instance_transform(piece[1],pivot*piece[2])
	var lift := smoothstep(0.0,0.055,journey)*(1.0-smoothstep(0.314,0.38,journey))
	var phase := journey*TAU*10.
	var angle := 0.14+lift*(1.52+0.12*sin(phase))
	if angle==raise_angle and lift==0.:
		return
	raise_angle = angle
	var upper := Basis(Vector3.BACK,angle)*Basis(Vector3.RIGHT,-0.26)
	var elbow := SHOULDER-upper.y*UPPER
	# The forearm leads the stroke, then the pole rocks in the grip.
	# The model lengths stay fixed through the lift and recovery.
	var bend := 0.052+lift*(0.53+0.31*sin(phase+0.6))
	var lower := Basis(Vector3.BACK,angle+bend)*Basis(Vector3.RIGHT,-0.48)
	var hand := elbow-lower.y*LOWER
	parts[1].set_instance_transform(sleeve,Transform3D(upper.scaled_local(Vector3(0.108,UPPER+0.046,0.11)),(SHOULDER+elbow)*0.5))
	parts[1].set_instance_transform(forearm,Transform3D(lower.scaled_local(Vector3(0.101,LOWER,0.102)),(elbow+hand)*0.5+lower.y*0.022))
	var pole := Basis(Vector3.BACK,-0.15-lift*(0.24+0.092*sin(phase-0.43)))
	parts[2].set_instance_transform(glove,Transform3D(pole.scaled_local(Vector3(0.098,0.115,0.107)),hand))
	parts[0].set_instance_transform(staff,Transform3D(pole.scaled_local(STAFF_SIZE),hand+pole*STAFF_CENTER))
	flag.transform = Transform3D(pole,hand+pole*HOIST)
	flag.set_instance_shader_parameter("stroke",Vector2(phase if lift>0. else 0.,lift))

func baggage_cart(m):
	var p := Vector3(-2.898,0.34,5.83)
	m.part(p+Vector3.UP*0.289,Vector3(1.058,0.068,0.48),"873922")
	for side in [-1,1]:
		m.part(p+Vector3(0,0.235,side*0.173),Vector3(1.03,0.061,0.057),m.WOOD)
		for x in [-0.36,0.36]:
			var hub := p+Vector3(x,0.133,side*0.245)
			m.part(hub,Vector3(0.266,0.052,0.266),m.IRON,Vector3(PI/2,0,0),1,7)
		m.part(p+Vector3(-0.567,0.513,side*0.21),Vector3(0.038,0.54,0.038),m.IRON,Vector3(0,0,0.254))
	m.part(p+Vector3(-0.632,0.764,0),Vector3(0.054,0.057,0.55),m.WOOD)
	for i in 3:
		var center: Vector3 = p+[Vector3(-0.193,0.472,0),Vector3(0.306,0.435,0),Vector3(-0.208,0.707,0)][i]
		var size: Vector3 = [Vector3(0.537,0.298,0.406),Vector3(0.384,0.224,0.339),Vector3(0.414,0.17,0.305)][i]
		# The strap wraps across the lid. Only the raised lock casts a shadow.
		m.part(center,size,["683a24","345049","b57433"][i],Vector3.ZERO,0,50)
		m.part(center+Vector3(0,size.y*0.17,size.z*0.5),Vector3(0.084,0.047,0.018),m.BRASS,Vector3.ZERO,0,51)

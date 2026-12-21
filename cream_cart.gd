extends "res://model.gd"

const SITE := Vector3(-5.87,.37,9.29)
const CENTER := SITE+Vector3(0,.86,0)
const RED := "a03228"
const STRIPES := [RED,"317357","24557a"]
const IVORY := "fff0bd"
const TRIM := "166561"
var stock := []
var sleeves := []
var phase := 0.
var waving := false

func build(state: Array):
	stock = state.duplicate()
	position = SITE
	part(Vector3(0,-.26,0),Vector3(2.41,.48,1.2),"885335",Vector3.ZERO,0,DECKING,13)
	part(Vector3(0,-.026,0),Vector3(2.49,.055,1.28),"c08351",Vector3.ZERO,0,DECKING,19)
	for side in [-1,1]:
		var hub := Vector3(-.49,.29,.364*side)
		for i in 12:
			var a := i*TAU/12
			var radius := Vector3(cos(a),sin(a),0.)
			part(hub+radius*.268,Vector3(.042,.15,.054),IRON,Vector3(0,0,a))
			part(hub+radius*.133,Vector3(.233,.022,.03),IVORY,Vector3(0,0,a))
		part(hub,Vector3(.116,.107,.116),BRASS,Vector3(PI/2,0,0),1)
		part(Vector3(.43,.19,.213*side),Vector3(.059,.38,.059),TRIM)
		part(Vector3(.572,.55,.204*side),Vector3(.223,.049,.049),CEDAR_CART)
		if state[1]:
			part(Vector3(.465*side,1.188,0),Vector3(.04,.825,.041),BRASS)
			part(Vector3(-.04+.39*side,1.394,.383),Vector3(.016,.217,.016),BRASS)
	part(Vector3(-.063,.519,0),Vector3(1.165,.49,.623),TRIM)
	part(Vector3(-.063,.77,0),Vector3(1.24,.052,.692),IVORY)
	part(Vector3(.038,.522,.321),Vector3(.847,.331,.022),BRASS)
	part(Vector3(.038,.522,.337),Vector3(.801,.29,.018),RED)
	sign_text("ICE CREAM",Vector3(.038,.524,.353),.00227)
	for i in 3:
		var at := Vector3(-.344+i*.293,.797,.03)
		var full: bool = state[0] & (1<<i) or state[1]>0
		part(at+Vector3.UP*.032,Vector3(.231,.062,.231),BRASS,Vector3.ZERO,1)
		part(at+Vector3.UP*.06,Vector3(.2,.026,.2),IRON,Vector3.ZERO,1)
		if full:
			for j in 3:
				part(at+Vector3(.052*cos(j*2.1),.102,.052*sin(j*2.1)),Vector3.ONE*.116,["efaa41","fff4cc","b2e6eb"][i],Vector3.ZERO,2)
	if state[1]:
		figure(Vector3(.952,0,.038),"e5b879","fce2b1","ba6745",.95,true,"3a2519",sleeves)
		for i in 11:
			var x := (i-5)*.138-.044
			var shade: String = STRIPES[state[2]] if i%2 else IVORY
			for side in [-1,1]:
				part(Vector3(x,1.526,.238*side),Vector3(.138,.045,.51),shade,Vector3(.34*side,0,0))
				part(Vector3(x,1.396,.474*side),Vector3(.138,.111,.034),shade)
				part(Vector3(x,1.344,.474*side),Vector3(.138,.035,.119),shade,Vector3(PI/2,0,0),1)
		part(Vector3(-.04,1.623,0),Vector3(1.57,.044,.055),BRASS)
		part(Vector3(-.04,1.208,.383),Vector3(1.075,.192,.04),TRIM)
		sign_text(preload("res://cream_run.gd").FLAVOR[state[2]].to_upper(),Vector3(-.04,1.212,.41),.00216)
	# Keep the shadow silhouettes of the vendor, wheels and canopy.
	# The scoops and small facial details already sit in their shade.
	street_details = true
	finish(true)
	for child in get_children():
		child.visibility_range_end = 12. if child is Label3D or child.multimesh!=batches[0] else 26.

const CEDAR_CART := "7d4027"

func sign_text(title: String, at: Vector3, scale_factor: float):
	var sign := Label3D.new()
	sign.text = title
	sign.position = at
	sign.font_size = 64
	sign.pixel_size = scale_factor
	sign.modulate = Color(IVORY)
	sign.outline_size = 0
	add_child(sign)

# Raise the free hand to passing trains. Leave the batches untouched
# during the pause, and always rotate from the original shoulder pose.
func greet(delta: float):
	if sleeves.is_empty(): return
	phase = fmod(phase+delta,7.)
	if not waving and phase>2.4: return
	waving = phase<=2.4
	var arm: Array = sleeves[1]
	var weight := smoothstep(.1,.78,phase)*(1.-smoothstep(1.8,2.4,phase))
	var shoulder: Vector3 = arm[1]*Vector3(0,.5,0)
	var turn := Basis(Vector3.BACK,weight*(1.99+.21*sin(9.*phase)))*Basis(Vector3.RIGHT,-.43*weight)
	var pose := Transform3D(turn,shoulder-turn*shoulder)
	batches[1].set_instance_transform(arm[0],pose*arm[1])
	batches[2].set_instance_transform(arm[2],pose*arm[3])

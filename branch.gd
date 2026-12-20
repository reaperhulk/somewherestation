extends Node3D

const Model = preload("res://model.gd")
const Track = preload("res://track.gd")
var route := Curve3D.new()
var section := Curve3D.new()
var track := Track.new()
var rail := preload("res://rail_sound.gd").new()
var duration := 0.
var departure := 0.
var extra := 0.
var active := false
const DWELL := 3.
var car := 3
var deck: ShaderMaterial
# Use the center of the stopped car for the lateral layout of the dock.
var dock_x := -23.7
var stop := 0.
var arrival := 0.

func mileage(t: float) -> float:
	var seconds := t*duration
	if seconds<=arrival: return stop*smoothstep(0.,arrival,seconds)
	return lerpf(stop,route.get_baked_length(),smoothstep(arrival+DWELL,duration,seconds))

func unloading(t: float) -> bool:
	var seconds := t*duration-arrival
	return active and seconds>=0 and seconds<DWELL

func stop_weight(t: float) -> float:
	var at := t*duration-arrival
	return smoothstep(-2.8,0.,at)*(1.-smoothstep(DWELL,DWELL+2.8,at))

# Signals on the shared line keep their original mileage.
func local_offset(progress: float, parked: float) -> float:
	var start := departure-parked
	var run := section.get_baked_length()
	return progress-extra*clampf((progress-start)/run,0.,1.)

# Reuse the original sleeper slots where the tracks share a bed. Follow
# the bisector of the two curves so each timber reaches both outer rails.
func fan(game, reverse: bool) -> float:
	var oval: Curve3D = game.path
	var span := section.get_baked_length()
	var spacing: float = oval.get_baked_length()/game.scenery.tie_indices.size()
	var last := 0.
	var edge := departure+span-extra if reverse else departure
	var first := floori(edge/spacing) if reverse else ceili(edge/spacing)
	for i in ceili(6./spacing):
		var slot := first-i if reverse else first+i
		var a := oval.sample_baked_with_rotation(slot*spacing)
		var at := section.get_closest_offset(a.origin)
		var b := section.sample_baked_with_rotation(at)
		for pass_index in 3:
			var tangent := (a.basis.z+b.basis.z).normalized()
			at = clampf(at+(b.origin-a.origin).dot(tangent),0.,span)
			b = section.sample_baked_with_rotation(at)
		var spread := a.origin.distance_to(b.origin)
		if spread>1.35: break
		var axes := a.basis.slerp(b.basis,.5).scaled_local(Vector3(1.15+spread,.08,.13))
		var center := (a.origin+b.origin)*.5+Vector3.UP*.075
		game.scenery.sleepers.set_instance_transform(game.scenery.tie_indices[slot],Transform3D(axes,center))
		last = span-at if reverse else at
	return last

# Lay one stringer per span instead of stacking short blocks under
# every tie. Keep the beam ends centered over the trestle caps.
static func stringers(path: Curve3D, model, start: float, end: float):
	var a := path.sample_baked_with_rotation(start)
	var b := path.sample_baked_with_rotation(end)
	for x in [-.48,.48]:
		var p := a*Vector3(x,-.06,0)
		var q := b*Vector3(x,-.06,0)
		var yaw := Vector3.FORWARD.signed_angle_to(q-p,Vector3.UP)
		model.part((p+q)*.5,Vector3(.15,.19,p.distance_to(q)+.012),model.WOOD,Vector3(0,yaw,0))

func lay(game, model, terrain, points = null):
	add_child(track)
	track.open_ends = true
	var span := section.get_baked_length()
	var count := roundi(span/.262)
	var step := span/count
	var start := fan(game,false)+.83*step
	var end := span-fan(game,true)-.83*step
	var bridges := PackedByteArray()
	var previous := Transform3D.IDENTITY
	var beam_start := 0.
	for i in count:
		var frame := section.sample_baked_with_rotation(i*step)
		var rot := Vector3(0,frame.basis.get_euler().y,0)
		var bank: float = terrain.river(frame.origin.x,frame.origin.z)
		bridges.append(int(bank<1.95))
		if bank<1.95:
			if i==0 or not bridges[i-1]: beam_start = maxf(0.,(i-.5)*step)
			if i%4==0:
				stringers(section,model,beam_start,i*step)
				beam_start = i*step
				model.trestle_bent(terrain,frame,previous,rot)
				previous = frame
			if i==count-1: stringers(section,model,beam_start,span)
		else:
			if i>0 and bridges[i-1]: stringers(section,model,beam_start,(i-.5)*step)
			previous = Transform3D.IDENTITY
		if i*step>=start and i*step<=end:
			model.part(frame.origin+Vector3.UP*.074,Vector3(1.15,.08,.13),model.WOOD,rot,5,8)
	if points:
		var main = game.scenery.track
		var start_tie := roundi(departure*main.trestles.size()/game.path.get_baked_length())
		main.build(game.path,main.trestles,start_tie)
		var step_main: float = game.path.get_baked_length()/main.trestles.size()
		track.build(section,bridges,0,game.path.sample_baked_with_rotation(start_tie*step_main))
		points.link(main,track)
	else:
		track.build(section,bridges)
	sound_joints(game)

func sound_joints(game):
	rail.build(game.path,game.scenery.track,game.PARKED,game.CAR_OFFSETS,self)

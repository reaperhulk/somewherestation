extends "res://model.gd"

const PALETTE = preload("res://bird_rail.gd")
const CENTER := Vector3(2.933,3.83,-13.42)
const AIR := ["res://audio/bird_wren.ogg","res://audio/bird_finch.ogg"]
const PHRASE := 2.4
var clock := 0.
var song: String
var hooks := []
var pendulums := []
var angles := [0.,0.,0.,0.]

func build(order: Array):
	position = CENTER
	song = AIR[order[0]]
	part(Vector3(0,.10,-.053),Vector3(.034,.033,.206),BRASS)
	part(Vector3(0,.05,0),Vector3(.012,.106,.012),BRASS)
	part(Vector3.ZERO,Vector3(.91,.024,.027),"9c512c")
	for j in 4:
		var k: int = order[j]
		var x: float = [-2,-1,1,2][j]*.204
		var d := .185 if j in [0,3] else .30
		var p := Vector3(x,-d,0)
		var r := .038+.006*k
		var face := -signf(x)
		var head := p+Vector3(r*face,r*.68,0)
		hooks.append(Vector3(x,0,0))
		var bars: int = groups[0].size()
		var round_start: int = groups[2].size()
		part(Vector3(x,-d*.5,0),Vector3(.005,d,.005),BRASS)
		part(Vector3(x,0,0),Vector3(.025,.035,.034),BRASS)
		part(p,Vector3(2.48,1.96,1.65)*r,PALETTE.PAINT[k],Vector3.ZERO,2)
		part(head,Vector3.ONE*1.37*r,PALETTE.PAINT[k],Vector3.ZERO,2)
		part(head+Vector3.RIGHT*face*r*.74,Vector3(.59,.31,.35)*r,BRASS)
		part(p+Vector3(-1.29*face,.29,0)*r,Vector3(1.63,.31,.54)*r,PALETTE.WINGS[k],Vector3(0,0,-.34*face))
		for side in [-1,1]:
			part(p+Vector3(-.24,0,.69*side)*r,Vector3(1.68,1.16,.53)*r,PALETTE.WINGS[k],Vector3.ZERO,2)
			part(head+Vector3(.19*face,.14,.61*side)*r,Vector3.ONE*.29*r,IRON,Vector3.ZERO,2)
		# The brass collar stays put. Move the string, tail, beak and
		# six round parts as one rigid carving about its own hook.
		var parts := []
		for shape in [0,2]:
			for index in range(bars if shape==0 else round_start,groups[shape].size()):
				if shape==0 and index==bars+1: continue
				parts.append([shape,index,groups[shape][index][0]])
		pendulums.append(parts)
	finish(true)
	for node in get_children(): node.visibility_range_end = 13.

func swing(j: int,angle: float):
	if angles[j]==angle: return
	angles[j] = angle
	var spin := Basis(Vector3.BACK,angle)
	var motion := Transform3D(spin,hooks[j]-spin*hooks[j])
	for entry in pendulums[j]:
		batches[entry[0]].set_instance_transform(entry[1],motion*entry[2])

func phrase(seconds: float):
	for j in 4:
		var t := seconds-j*PHRASE
		var a := 0.
		if t>0. and t<PHRASE:
			a = .154*sin(TAU*t*1.25)*smoothstep(0.,.16,t)*(1.-smoothstep(1.65,PHRASE,t))
		elif seconds>9.6 and seconds<12.:
			a = .053*sin((seconds-9.6)*TAU/.8)*sin(PI*(seconds-9.6)/2.4)
		swing(j,a)

func flutter(game,delta: float):
	clock += delta
	rotation.y = .108*sin(clock*1.74)
	var music = game.porch_music
	if music.playing and music.stream.resource_path==song:
		phrase(music.get_playback_position()+AudioServer.get_time_since_last_mix()-game.band_latency)
	elif angles.count(0.)!=4:
		phrase(-1.)

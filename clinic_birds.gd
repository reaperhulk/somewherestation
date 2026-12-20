extends "res://model.gd"

const PALETTE = preload("res://bird_rail.gd")
const CENTER := Vector3(2.933,3.83,-13.42)
var clock := 0.

func build(order: Array):
	position = CENTER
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
		part(Vector3(x,-d*.5,0),Vector3(.005,d,.005),BRASS)
		part(Vector3(x,0,0),Vector3(.025,.035,.034),BRASS)
		part(p,Vector3(2.48,1.96,1.65)*r,PALETTE.PAINT[k],Vector3.ZERO,2)
		part(head,Vector3.ONE*1.37*r,PALETTE.PAINT[k],Vector3.ZERO,2)
		part(head+Vector3.RIGHT*face*r*.74,Vector3(.59,.31,.35)*r,BRASS)
		part(p+Vector3(-1.29*face,.29,0)*r,Vector3(1.63,.31,.54)*r,PALETTE.WINGS[k],Vector3(0,0,-.34*face))
		for side in [-1,1]:
			part(p+Vector3(-.24,0,.69*side)*r,Vector3(1.68,1.16,.53)*r,PALETTE.WINGS[k],Vector3.ZERO,2)
			part(head+Vector3(.19*face,.14,.61*side)*r,Vector3.ONE*.29*r,IRON,Vector3.ZERO,2)
	finish()
	for node in get_children(): node.visibility_range_end = 13.

func flutter(delta: float):
	clock += delta
	rotation.y = .108*sin(clock*1.74)

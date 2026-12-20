extends "res://seed_bench.gd"

# The three brackets share one surface. Reuse the school and clinic castings.
const POSTS := [-6.8,-3.1,1.03]
var planted := []

func grow(days: Array):
	if planted==days: return
	planted = days.duplicate()
	if days.is_empty():
		mesh = null
		return
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in days.size():
		var p := Vector3(POSTS[i]+.32,.78,.47)
		plank(p+Vector3(-.095,-.028,0),Vector3(.52,.056,.155),"352e29")
		plank(p+Vector3(-.32,-.073,0),Vector3(.102,.154,.103),"be843c")
		plank(p+Vector3(-.205,-.112,0),Vector3(.064,.138,.068),"44372f")
		lathe(p,[[0,.135],[.04,.152],[.228,.19],[.235,.211],[.305,.211],[.305,.184],[.269,.184],[.269,0]],
			["754128","b7582d","71351e","ea9858","ffbc83","623626","422a1b"],14)
		lathe(p,[[.139,.174],[.171,.181]],["fadc9a"],14)
		for j in 3:
			var angle := 2.4*j+i
			var root := p+Vector3(.08*(j-1),.269,.048*cos(angle))
			var tip := root+Vector3(.137*(j-1),.61-.185*absf(j-1)+.025*sin(angle),.081*sin(angle))
			stalk(root,tip,angle,1.16)
			if days[i]>0:
				sun(tip,.22*(j-1),i+j)
			else:
				flower(tip,angle*.09,0,Color("f83a18"))
				var bud := root.lerp(tip,.65)
				var end := bud+Vector3(.057*cos(angle),.067,.116)
				stalk(bud,end,angle,.32)
				flower(end,.3*sin(angle),0,Color("ef5625"))
				lathe(bud,[[-.184,0],[-.14,.023],[-.032,.028],[0,.012]],["98b83b","629429","3e6723"],6)
	mount(finish(),Vector3.ZERO,21.)
	name = "Main Street flowers"

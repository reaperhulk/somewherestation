extends "res://model.gd"

# A plank and a painted stake mark each bed. The left bed is
# served by the local, the right one by the train that brought the seeds.
const PLOTS := [Vector3(20.55,0,-1.86),Vector3(19.65,0,-1.86)]
var stage := -1

func build(plot: int,watered: bool):
	stage = 0 if plot<0 else 1+plot+2*int(watered)
	for i in 2:
		var p: Vector3 = PLOTS[i]
		if plot>=0 and i!=plot: continue
		part(p,Vector3(.66,.113,.475),"57321d")
		for side in [-1,1]:
			part(p+Vector3(0,.043,side*.24),Vector3(.71,.156,.036),"ab6434")
			part(p+Vector3(.33*side,.043,0),Vector3(.035,.159,.447),"ba8049")
			for end in [-1,1]:
				part(p+Vector3(.324*side,.081,.26*end),Vector3.ONE*.019,IRON,Vector3.ZERO,2)
		var ink := "14746a" if i==0 else "ac3223"
		part(p+Vector3(.232,.212,.111),Vector3(.034,.32,.036),"dba766")
		part(p+Vector3(.232,.344,.091),Vector3(.184,.145,.021),ink)
		for j in i+1:
			part(p+Vector3(.232+.044*(j-i*.5),.344,.079),Vector3(.019,.081,.008),"ffedbd")
		if plot<0: continue
		var top := p+Vector3(-.039,.466,.01)
		strut(p+Vector3(-.052,.047,0),top,.038,"845133")
		if watered: strut(top,top+Vector3(.045,.38,.02),.029,"754124")
		# Add a handful of pale stones around the stem.
		for j in 15:
			var a := j*2.4
			var r := .104+.031*(j%4)
			part(p+Vector3(1.34*r*cos(a),.056,.91*r*sin(a)),Vector3(.054,.026,.039),["aa7951","724833","936040"][j%3],Vector3(0,a,0),2)
		for k in (8 if watered else 3):
			var base := top+Vector3(.004*k,.087*k-.272,0)
			var dir := Vector3(.175+.043*sin(5.2*k),.081+.023*cos(k*2.5),0).rotated(Vector3.UP,2.4*k)
			var tip := base+dir
			strut(base,tip,.016,"85572c")
			for j in 5:
				var a := k*2.4+(j-2)*1.31
				var leaf := Vector3(.059,.029,0).rotated(Vector3.UP,a)
				part(tip+leaf,Vector3(.162,.031,.076),["639633","a5bd48","467a32"][j%3],Vector3(0,a,.44),2)
			if watered and k in [1,2,4,5,7]:
				for j in 5:
					var petal := Vector3(.027,0,0).rotated(Vector3.BACK,j*TAU/5.)
					part(tip+petal+Vector3(0,.056,-.034),Vector3(.047,.047,.032),"ffdfdf",Vector3.ZERO,2)
				part(tip+Vector3(0,.056,-.056),Vector3.ONE*.033,"fac14c",Vector3.ZERO,2)
	finish()
	for batch in get_children():
		batch.visibility_range_end = 19.
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

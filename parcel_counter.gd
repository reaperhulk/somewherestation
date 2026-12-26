extends "res://spring_windows.gd"

const LOADS := ["Tools","Seeds","Scripts"]
const LETTERS := [
	"Marta found her father’s initials under the rust on the smallest wrench.",
	"Inés packed a seed for each child who came to watch the train.",
	"Mr. Bell kept a spare copy for the little prompter under the stage."
]
var town := -1
var source := -1
var order := []
var bundles := [[],[],[]]
var stacked := []
var ages := [0.,0.,0.]
var clue := ""

func open_counter(cab):
	begin_visit(cab)
	var g = cab.game
	town = cab.wagon_trip[0]
	source = cab.wagon_trip[1]
	var first: int = (town+cab.wagon_trip[2])%3
	var last: int = (first+1+(source+town)%2)%3
	order = [first,3-first-last,last]
	clue = "%s after %s. %s must go between them."%[LOADS[last],LOADS[first],LOADS[order[1]]]
	center = -.19
	carve()
	for i in 3:
		var b = g.desk.button(controls,"%d    "%(i+1)+LOADS[i],pack_box.bind(i),g.desk.GREEN)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
	g.desk.button(controls,"K    Back to driving",leave,g.desk.RED).focus_mode = Control.FOCUS_NONE
	cab.label.text = clue
	cab.report.text = "Pack from the bottom"
	g.coach_view(1)
	g.distance = 1.04*maxf(1.,1.5/g.get_viewport().get_visible_rect().size.aspect())
	g.camera.near = g.distance-.30
	g.update_view()

func carve():
	var feet := Vector3(center-.012,1.124,0)
	passenger(self,feet,.558,town,town,[])
	for shape in groups.size():
		for j in range(groups[shape].size()-1,-1,-1):
			var tr: Transform3D = groups[shape][j][0]
			if shape!=HEAD and tr.origin.y<1.32: groups[shape].remove_at(j)
			else: groups[shape][j][0] = relief(tr)
	frame(center)
	var base := Vector3(center,1.312,.657)
	part(base,Vector3(.276,.075,.142),"274341")
	for side in [-1,1]:
		part(base+Vector3(0,.035*side,0),Vector3(.283,.008,.155),"a26631")
		part(base+Vector3(.111*side,0,.073),Vector3(.009,.069,.005),BRASS)
		for y in [-1,1]:
			part(base+Vector3(.111*side,.022*y,.077),Vector3.ONE*.006,"ffcf75",Vector3.ZERO,2)
	badge(base+Vector3.BACK*.076,town)
	for i in 3:
		var start := []
		for group in groups: start.append(group.size())
		var p := Vector3(center+(i-1)*.091,1.376,.649)
		part(p,Vector3(.079,.05,.049),["bd7c40","f5d492","d9975e"][i])
		part(p+Vector3.UP*.022,Vector3(.082,.009,.052),"eed1a0")
		for side in [-1,1]:
			part(p+Vector3(.027*side,0,0),Vector3(.006,.053,.054),"743822")
		part(p+Vector3.BACK*.027,Vector3(.039,.005,.039),RIBBON[i],Vector3(PI/2,0,0),1)
		badge(p+Vector3.BACK*.031,i)
		for shape in groups.size():
			for j in range(start[shape],groups[shape].size()):
				bundles[i].append([shape,j,groups[shape][j][0]])
	finish(true)
	for child in get_children(): child.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pack_box(i: int):
	if i in stacked or stacked.size()==3: return
	if order[stacked.size()]!=i:
		driver.report.text = "Try another parcel"
		return
	stacked.append(i)
	controls.get_child(i).disabled = true
	driver.report.text = "%d / 3 packed"%stacked.size()
	if stacked.size()==3:
		var g = driver.game
		var m = g.service.council.mail
		if m.contracts[town]<0:
			m.contracts[town] = source
			g.store_progress()
		driver.label.text = LETTERS[town]
		driver.report.text = "+$4    "+m.NAMES[source]+" → "+m.NAMES[town]
	else:
		driver.label.text = clue if stacked.size()==1 else "Last parcel locks in $4 extra for "+greeting()+"."

func greeting() -> String:
	var names = driver.game.service.council.mail.NAMES
	return names[source]+" riders with "+names[town]+" freight"

func wave(delta: float):
	for k in stacked.size():
		var i: int = stacked[k]
		if ages[i]>=.34: continue
		ages[i] = minf(.34,ages[i]+delta)
		var t := smoothstep(0.,.34,ages[i])
		var shift := Vector3((1-i)*.091,.055*k,.060)*t+Vector3.UP*.032*sin(t*PI)
		for item in bundles[i]:
			batches[item[0]].set_instance_transform(item[1],item[2].translated(shift))

func key(code: int):
	if code in [KEY_ESCAPE,KEY_K]: leave()
	elif code in range(KEY_1,KEY_4): pack_box(code-KEY_1)

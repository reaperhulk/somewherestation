extends "res://shopkeepers.gd"

# Two couples share the temporary floor between the steps and the platform.
const CENTER := Vector3(23.64,.46,2.12)
const PHRASE := 3.6
var order: Array
var tune: AudioStream
var latency := 0.
var figure_index := -1
var front := 0
var active_mark := -1

func gather_dancers(book, player):
	position = CENTER
	order = book.order.duplicate()
	tune = player.stream
	latency = AudioServer.get_output_latency()
	set_process(false)
	part(Vector3(0,-.238,0),Vector3(3.64,.476,1.36),"b57943",Vector3.ZERO,0,DECKING,35)
	for side in [-1,1]:
		part(Vector3(0,-.045,.68*side),Vector3(3.69,.108,.049),WOOD)
	front = groups[0].size()
	for i in 6:
		part(Vector3((i-2.5)*.59,-.043,.71),Vector3(.48,.077,.016),book.COLOR[order[i]])
	for i in 4:
		var first := []
		for batch in groups: first.append(batch.size())
		dress_at(i,Transform3D.IDENTITY,["237476","a43921","3a4970","9b532c"][i],HATS[i],i in [0,3],[0,1,1,2][i])
		# Collect the whole costume as well as the greeting arm and head.
		var pieces: Array = actors[i][2]
		var assigned := {}
		for piece in pieces: assigned[Vector2i(piece[0],piece[1])] = true
		for shape in groups.size():
			for j in range(first[shape],groups[shape].size()):
				var rest: Transform3D = groups[shape][j][0]
				if assigned.has(Vector2i(shape,j)): continue
				var slot: int = j-first[shape]
				var joint := 0
				if shape==0 and slot<2: joint = 4+slot
				if shape==1 and slot in [0,2]: joint = 4+slot/2
				if shape==1 and slot>=4 and rest.origin.y<.3*SIZES[i]: joint = 7
				if (shape==1 and slot==1) or (shape in [2,HAND] and slot==0): joint = 6
				pieces.append([shape,j,rest,joint])
	finish()
	perform(0.)

func sync(player):
	if not tune: return
	if not player.playing or player.stream!=tune:
		perform(7.*PHRASE)
		tune = null
		return
	perform(maxf(0.,player.get_playback_position()+AudioServer.get_time_since_last_mix()-latency))

func perform(seconds: float):
	var bar := mini(6,int(seconds/PHRASE))
	if bar!=active_mark:
		for i in 6:
			var mark := Transform3D(Basis.from_scale(Vector3(.48,.077,.016)),Vector3((i-2.5)*.59,-.043,.71))
			if i==bar:
				mark.origin.y += .048
				mark.basis.y *= 1.7
			batches[0].set_instance_transform(front+i,mark)
		active_mark = bar
	figure_index = order[bar] if bar<6 else 6
	var t := clampf(seconds/PHRASE-bar,0.,1.)
	var swing := sin(TAU*t)
	var pulse := sin(PI*t)
	var turn := TAU*smoothstep(0.,1.,t)
	var step := sin(4.*TAU*t)
	var orbit := 0.
	var spin := 0.
	var lift := .25*pulse
	var approach := 0.
	var bow := 0.
	match figure_index:
		0: orbit = turn
		1:
			approach = .13*swing
			lift = .94*pulse
		2:
			spin = turn
			lift = .65*pulse
		3:
			orbit = -turn
			lift = .78*pulse
		4:
			spin = .83*swing
			lift = .85*absf(swing)
		5:
			orbit = .96*swing
			approach = .084*pulse
		6:
			bow = smoothstep(.15,.46,t)*(1.-smoothstep(.63,.93,t))
			step *= 1.-smoothstep(.02,.25,t)
	for actor in actors:
		var i: int = actor[0]
		var size: float = SIZES[i]
		var side := 1. if i%2 else -1.
		var pair := -1. if i<2 else 1.
		var angle := orbit*pair
		var center := Vector3(.88*pair,0,0)
		var feet := center+Vector3(side*(.405-approach),0,0).rotated(Vector3.UP,angle)
		var facing := angle-side*(.79+spin)
		var base := Transform3D(Basis(Vector3.UP,facing),feet)
		var body := base*pivot(Vector3.RIGHT,.5*bow,Vector3.UP*.4*size)
		var arm := body*pivot(Vector3.BACK,lift*1.47,Vector3(.143,.681,-.017)*size)
		var hand := arm*pivot(Vector3.BACK,lift*(.76+.19*step),Vector3(.167,.523,.02)*size)
		var head := body*pivot(Vector3.UP,-side*.26*pulse,Vector3.UP*.699*size)
		var left := body*pivot(Vector3.BACK,-.52*lift,Vector3(-.143,.681,-.017)*size)
		var joints := [body,arm,hand,head,
			base*pivot(Vector3.RIGHT,.31*step,Vector3(-.076,.4,0)*size),
			base*pivot(Vector3.RIGHT,-.31*step,Vector3(.076,.4,0)*size),left,base]
		for piece in actor[2]:
			batches[piece[0]].set_instance_transform(piece[1],joints[piece[3]]*piece[2])

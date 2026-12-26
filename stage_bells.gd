extends RefCounted

# Built into the stage's existing wood, hardware and turned detail batches.
const PAINT := ["af3531","218578","33629b"]
const PITCH := [.84,1.05,1.26]
const CENTER := Vector3(0,.76,1.909)
const GAP := .48
const SAMPLE = preload("res://audio/atlas_bell.wav")
var tops := []
var caps := []
var lit := -1
var notes := []
var elapsed := 0.
var voice: AudioStreamPlayer

func anchor(i: int) -> Vector3:
	return CENTER+Vector3.RIGHT*((i-1)*GAP)

func build(site,line: int):
	var trim := "7c2922" if line==4 else "186053"
	site.part(CENTER+Vector3.DOWN*.17,Vector3(1.44,.09,.43),"833e25")
	site.part(CENTER+Vector3.DOWN*.129,Vector3(1.45,.018,.44),site.BRASS,Vector3.ZERO,5)
	site.part(CENTER+Vector3.DOWN*.108,Vector3(1.47,.032,.45),"512e21")
	# The octagonal deck reaches z=1.81. The stair tread ends at 1.996.
	site.part(CENTER+Vector3.DOWN*.40,Vector3(1.30,.37,.112),trim)
	site.part(CENTER+Vector3.DOWN*.567,Vector3(1.396,.046,.158),"592815")
	for side in [-1,1]:
		site.part(CENTER+Vector3(side*.631,-.383,0),Vector3(.084,.326,.143),"823d20")
		for h in [-.243,-.52]:
			site.part(CENTER+Vector3(side*.631,h,0),Vector3(.102,.044,.156),site.BRASS,Vector3.ZERO,5)
	for i in 3:
		var p := anchor(i)
		site.part(p+Vector3.DOWN*.075,Vector3(.39,.041,.39),site.IRON,Vector3.ZERO,1)
		site.part(p+Vector3.DOWN*.044,Vector3(.36,.026,.36),site.BRASS,Vector3.ZERO,1)
		site.part(p+Vector3.UP*.018,Vector3(.345,.104,.345),PAINT[i],Vector3.ZERO,1,2)
		site.part(p+Vector3.UP*.065,Vector3(.36,.031,.36),site.BRASS,Vector3.ZERO,1)
		tops.append(site.groups[2].size())
		site.part(p+Vector3.UP*.071,Vector3(.329,.197,.329),PAINT[i],Vector3.ZERO,2)
		site.part(p+Vector3.UP*.178,Vector3(.029,.087,.029),site.IRON,Vector3(0,PI/4,0),5)
		site.part(p+Vector3.UP*.218,Vector3(.126,.044,.126),site.BRASS,Vector3.ZERO,2)
		caps.append(site.groups[2].back()[0])
		for stud in i+1:
			site.part(p+Vector3(.055*(stud-.5*i),-.17,.217),Vector3(.033,.033,.013),"ffda80",Vector3(0,0,PI/4),5)
	# Inlaid wings with a raised brass lozenge.
	for side in [-1,1]:
		for i in 3:
			site.part(CENTER+Vector3(side*.315,-.34-.05*i,.059),Vector3(.432-.072*i,.019,.008),site.BRASS,Vector3(0,0,side*.09),5)
	site.part(CENTER+Vector3(0,-.39,.061),Vector3(.157,.157,.013),site.BRASS,Vector3(0,0,PI/4),5)
	site.part(CENTER+Vector3(0,-.39,.072),Vector3(.102,.102,.018),trim,Vector3(0,0,PI/4),5)

func light(site,i: int):
	var batch: MultiMesh = site.batches[2]
	if lit>=0:
		batch.set_instance_transform(tops[lit]+1,caps[lit])
		batch.set_instance_color(tops[lit],Color(PAINT[lit]))
	lit = i
	if i>=0: batch.set_instance_color(tops[i],Color("ffec80"))

func press(site,phase: float):
	var depth := .032*sin(PI*clampf(phase,0.,1.))
	site.batches[2].set_instance_transform(tops[lit]+1,caps[lit].translated(Vector3.DOWN*depth))

func stop(site):
	if voice: voice.stop()
	notes = []
	light(site,-1)

func start(site,g):
	stop(site)
	elapsed = 0.
	notes = g.service.council.winter.arrival_call
	advance(site,g,0.)

func advance(site,g,delta: float):
	var beat := .43
	var previous := floori(elapsed/beat)
	elapsed += delta
	var index := floori(elapsed/beat)
	if index>=notes.size():
		light(site,-1)
		notes = []
		return
	if index!=previous or elapsed==0.:
		light(site,notes[index])
		if not g.muted and g.porch_music.level:
			if not voice:
				voice = AudioStreamPlayer.new()
				voice.stream = SAMPLE
				site.add_child(voice)
			voice.volume_db = -18. if g.porch_music.level==1 else -12.
			voice.pitch_scale = PITCH[lit]
			voice.play()
	var phase := fmod(elapsed,beat)
	if phase>=.35:
		if lit>=0: light(site,-1)
	elif phase<=.31 or phase-delta<.31: press(site,phase/.31)

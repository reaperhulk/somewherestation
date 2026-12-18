extends RefCounted

# The spout swings in the vertical plane from the standpipe to the rear
# hatch of the parked tender. Store its parts in the depot's cylinder batch.
const PIVOT := Vector3(1.99,2.62,6.29)
const HATCH := Vector3(0.66,1.54,0)
const RAISED := 0.88
const LOWERED := -0.123
const DROP := 0.235
const DURATION := 2.34
const COPPER := "ac5834"
var elapsed := -1.0
var angle := RAISED
var mouth := Vector3.ZERO
var landing := Vector3.ZERO
var flow := 0.0
var reach: float
var axis: Basis
var fittings := []
var nozzle := []
var jet: int
var spray: int
var cut_open := false

func build(m):
	var base := Vector3(PIVOT.x,0,PIVOT.z)
	for row in [[1.43,2.24,0.155,m.IRON],[0.454,0.24,0.276,m.GREEN],[0.594,0.062,0.3,m.BRASS],
			[1.27,0.175,0.198,m.GREEN],[2.33,0.051,0.214,m.BRASS],[2.485,0.225,0.206,m.IRON]]:
		m.part(base+Vector3.UP*row[0],Vector3(row[2],row[1],row[2]),row[3],Vector3.ZERO,1,2)
	m.part(PIVOT,Vector3.ONE*0.285,m.IRON,Vector3.ZERO,2)
	# Local Y runs along the spout, from the counterweight to the curved lip.
	var first: int = m.groups[1].size()
	for row in [[-0.21,0.44,0.08,m.IRON],[-0.437,0.23,0.234,m.GREEN],[-0.51,0.025,0.24,m.BRASS],
			[1.25,2.5,0.133,m.IRON],[0.194,0.078,0.19,COPPER],[1.14,0.046,0.155,m.BRASS],
			[2.39,0.079,0.175,COPPER]]:
		m.part(Vector3.UP*row[0],Vector3(row[2],row[1],row[2]),row[3],Vector3.ZERO,1,2)
	for j in range(first,m.groups[1].size()):
		fittings.append(m.groups[1][j][0])
	for row in [[0.082,0.242,0.146,m.IRON],[0.205,0.061,0.181,COPPER],[0.236,0.004,0.117,"12161a"]]:
		m.part(-Vector3.UP*row[0],Vector3(row[2],row[1],row[2]),row[3],Vector3.ZERO,1,2)
		nozzle.append(m.groups[1].back()[0])
	jet = m.groups[1].size()
	m.part(PIVOT,Vector3.ONE*0.001,"8bcadc",Vector3.ZERO,1,22)
	spray = m.groups[2].size()
	for i in 7:
		m.part(PIVOT,Vector3.ONE*0.001,"d3f8ff",Vector3.ZERO,2)

func align(parts: Dictionary, tender: Transform3D):
	landing = tender*HATCH
	var ground := (landing-PIVOT)*Vector3(1,0,1)
	reach = ground.length()/cos(LOWERED)
	axis = Basis.looking_at(-ground.normalized())
	swing(parts[1],RAISED)
	show_flow(parts)

func swing(batch: MultiMesh, elevation: float):
	angle = elevation
	var frame := axis*Basis(Vector3.RIGHT,PI/2-angle)
	var arm := Transform3D(frame.scaled_local(Vector3(1,reach/2.5,1)),PIVOT)
	var start := jet-nozzle.size()-fittings.size()
	for i in fittings.size():
		batch.set_instance_transform(start+i,arm*fittings[i])
	var bend := PIVOT+frame.y*reach
	mouth = bend-Vector3.UP*DROP
	for i in nozzle.size():
		batch.set_instance_transform(jet-nozzle.size()+i,nozzle[i].translated(bend))

func show_flow(parts: Dictionary):
	if not cut_open:
		parts[1].visible_instance_count = -1 if flow>0 else jet
		parts[2].visible_instance_count = -1 if flow>0 else spray

func pour(parts: Dictionary, intensity: float):
	var change := (flow>0)!=(intensity>0)
	flow = intensity
	if change:
		show_flow(parts)
	if flow==0:
		return
	var width := maxf(0.001,0.103*intensity)
	var length := maxf(0.001,(mouth.y-landing.y)*minf(intensity*2.0,1.0))
	var center := mouth-Vector3.UP*length*0.5
	parts[1].set_instance_transform(jet,Transform3D(Basis.IDENTITY.scaled(Vector3(width,length,width)),center))
	for i in 7:
		var t := fposmod(elapsed*3.7+i/7.0,1.0)
		var radius := maxf(0.001,(0.042-t*0.021)*smoothstep(0.5,1.0,intensity))
		var offset := Vector3(0.039+t*0.133,0.53*t*(1.0-t),0).rotated(Vector3.UP,i*2.4)
		parts[2].set_instance_transform(spray+i,Transform3D(Basis.IDENTITY.scaled(Vector3(radius,radius*1.42,radius)),landing+offset))

func start():
	elapsed = 0.0

func advance(parts: Dictionary, delta: float):
	if elapsed<0:
		return
	elapsed += delta
	var lowered := smoothstep(0,0.45,elapsed)*(1.0-smoothstep(1.88,DURATION,elapsed))
	var next := lerpf(RAISED,LOWERED,lowered)
	if next!=angle:
		swing(parts[1],next)
	var strength := smoothstep(0.45,0.59,elapsed)*(1.0-smoothstep(1.71,1.88,elapsed))
	if strength>0 or flow>0:
		pour(parts,strength)
	if elapsed>=DURATION:
		elapsed = -1.0

func clear_track(parts: Dictionary):
	if elapsed>=0:
		advance(parts,DURATION)

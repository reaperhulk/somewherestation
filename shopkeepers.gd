extends "res://model.gd"

# Facing the north rail. Only the waving arm and the parts above the
# collar need updating as the engine goes by.
const COATS := ["8a4924","456449","40526a","8b3945","376a78"]
const HATS := ["c69253","f4cf86","723d24","9c653a","ebae61"]
const SKIN := ["b7794e","95552e","bf7746","cf8e5b","a35f39"]
const HAIR := ["39241a","382119","251b16","613924","352019"]
const SIZES := [1.08,1.15,1.04,1.09,1.02]
const GROUP := 99
var greeting := -1
var elapsed := 0.

const HAND := HEAD+1
static var hand_mesh: ArrayMesh

func _init():
	groups.append([])

func part_mesh(shape: int) -> Mesh:
	if shape!=HAND: return super.part_mesh(shape)
	if not hand_mesh: hand_mesh = preload("res://waving_hand.gd").new().cast()
	return hand_mesh

func finish(keep_batches := false):
	super.finish(keep_batches)
	for node in get_children():
		if node is MultiMeshInstance3D and node.multimesh==batches.get(HAND):
			node.visibility_range_end = 6.5
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func gather(line, street):
	position = Vector3(-24,.205,-3.365)
	for i in 5:
		if street.dates[i]: dress(i,line.lot(i)+24.)
	finish()
	for node in get_children():
		if node is MultiMeshInstance3D:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if not node.visibility_range_end: node.visibility_range_end = line.WINDOW_RANGE
	set_process(false)

func dress(i: int, x: float):
	var root := Transform3D(Basis(Vector3.UP,PI+.12*(i%3-1)),Vector3(x+.51,0,0))
	dress_at(i,root,COATS[i],HATS[i],i in [0,3,4],[0,1,1,2,0][i])

# During a wave the wrist keeps moving after the shoulder and head
# settle. Cache angles separately so a held pose needs no GPU writes.
class Wave:
	var limbs := [[],[],[],[]]
	var lift := 0.
	var bend := 0.
	var turn := 0.
	var valid := true

func dress_at(i: int, root: Transform3D, coat: String, hat: String, skirt: bool, style: int):
	var size: float = SIZES[i]
	var first := []
	for batch in groups: first.append(batch.size())
	figure(Vector3.ZERO,coat,hat,SKIN[i],size,skirt,HAIR[i],null,true)
	# Split the right sleeve at the elbow, retaining a little overlap.
	var sleeve: Array = groups[1][first[1]+3]
	var upper: Transform3D = sleeve[0]
	var offset := upper.basis.y*.234
	upper.basis = upper.basis.scaled_local(Vector3(1,.55,1))
	var forearm: int = groups[1].size()
	groups[1].append([upper.translated(-offset),sleeve[1],sleeve[2]])
	sleeve[0] = upper.translated(offset)
	sleeve[2] = Color(TURNED,0,0,1)
	# Bind the small silhouette and the detailed hand to the same
	# sleeve. Turn the resting thumb forward beside the hip.
	for side in 2:
		var arm: Transform3D = groups[1][forearm if side else first[1]+1][0]
		var axes := arm.basis.orthonormalized()
		if not side: axes *= Basis(Vector3.UP,-2.14)
		var cuff := Transform3D(axes.scaled(Vector3.ONE*size),arm.origin-arm.basis.y*.49)
		groups[HAND].append([cuff,linear_paint(SKIN[i]),Color.WHITE])
		groups[2][first[2]+side][0] = cuff*Transform3D(Basis.from_scale(Vector3(.069,.085,.039)),Vector3(0,-.035,0))
	tailor(Vector3.ZERO,size,HAIR[i],style)
	if skirt: part(Vector3(0,.75,-.14)*size,Vector3.ONE*.146*size,HAIR[i],Vector3.ZERO,2)
	for j in 3: part(Vector3(0,.464+j*.058,.119)*size,Vector3.ONE*.023*size,BRASS)
	if i in [2,4]:
		part(Vector3(0,.49,.121)*size,Vector3(.202,.28,.026)*size,"61331d" if i==2 else "ffedc5")
	var pieces := []
	for shape in groups.size():
		for j in range(first[shape],groups[shape].size()):
			var rest: Transform3D = groups[shape][j][0]
			var joint := 0
			if shape==1 and j==first[1]+3: joint = 1
			elif (shape==HAND and j==first[HAND]+1) or (shape==1 and j==forearm) or (shape==2 and j==first[2]+1): joint = 2
			elif shape==HEAD or rest.origin.y>.71*size: joint = 3
			if joint: pieces.append([shape,j,rest,joint])
			groups[shape][j][0] = root*rest
	var wave := Wave.new()
	for piece in pieces: wave.limbs[piece[3]].append(piece)
	actors.append([i,root,pieces,false,wave])

static func pivot(axis: Vector3, angle: float, center: Vector3) -> Transform3D:
	var rotation := Basis(axis,angle)
	return Transform3D(rotation,center-rotation*center)

func move_joint(pieces: Array, joint: Transform3D) -> int:
	for piece in pieces:
		batches[piece[0]].set_instance_transform(piece[1],joint*piece[2])
	return pieces.size()

func pose(actor: Array, lift: float, turn: float, beat: float) -> int:
	var wave: Wave = actor[4]
	var shoulder := not wave.valid or wave.lift!=lift
	var bend := lift*(.84+.38*sin(beat)) if lift else 0.
	var changed := 0
	var root: Transform3D = actor[1]
	var size: float = SIZES[actor[0]]
	if shoulder or bend!=wave.bend:
		var arm := root*pivot(Vector3.BACK,lift*1.78,Vector3(.143,.681,-.017)*size)
		if shoulder: changed += move_joint(wave.limbs[1],arm)
		var hand := arm*pivot(Vector3.BACK,bend,Vector3(.167,.523,.02)*size)
		changed += move_joint(wave.limbs[2],hand)
	if not wave.valid or turn!=wave.turn:
		changed += move_joint(wave.limbs[3],root*pivot(Vector3.UP,turn,Vector3.UP*.699*size))
	wave.lift = lift
	wave.bend = bend
	wave.turn = turn
	wave.valid = true
	actor[3] = lift!=0. or turn!=0.
	return changed

func pass_train(engine: Vector3):
	if greeting>=0: stop_visit()
	for actor in actors:
		var dx: float = engine.x-position.x-actor[1].origin.x
		if engine.z< -4. and dx> -6. and dx<10.:
			var lift := smoothstep(4.,5.25,-engine.z)*smoothstep(-6.,-2.,dx)*(1.-smoothstep(5.,10.,dx))
			pose(actor,lift,-.65*lift*tanh(dx*.45),dx*2.1+actor[0])
		elif actor[3]: pose(actor,0.,0.,0.)

func visit(i: int):
	stop_visit()
	if i<0: return
	greeting = i
	elapsed = 0.
	set_process(true)

func stop_visit():
	for actor in actors:
		if actor[3]: pose(actor,0.,0.,0.)
	greeting = -1
	set_process(false)

func _process(delta):
	elapsed += delta
	if elapsed>=2.4:
		stop_visit()
		return

	for actor in actors:
		if actor[0]!=greeting and greeting!=GROUP: continue
		var t: float = elapsed-.09*actor[0] if greeting==GROUP else elapsed
		var lift := smoothstep(0.,.54,t)*(1.-smoothstep(1.82,2.4,elapsed))
		pose(actor,lift,-.18*lift,t*9.)

extends "res://players.gd"

# Each performance uses a single surface containing just the unlocked voices.
var mask := 0
var tune: AudioStream
var latency := 0.

func setup():
	position = Vector3(.85,.35,6.17)

func paint_shader() -> Shader:
	return preload("res://letter_band.gdshader")

func arrange(voices: int):
	if mask==voices: return
	mask = voices
	cast_head()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seats := Vector3.ZERO
	var count := 0
	for i in 3:
		if mask&(1<<i):
			player = i
			musician()
			seats[i] = count
			count += 1
	head.clear()
	tool.index()
	mesh = tool.commit()
	tool.clear()
	material_override.set_shader_parameter("seats",seats-Vector3.ONE*((count-1)*.5))

func sleeve(side: int) -> int:
	return 6 if player==1 and side<0 else 2

func grip(side: int) -> Vector3:
	if player==0: return super.grip(side)
	if player==1:
		return Vector3(-.079,.496,.266) if side<0 else Vector3(.193,.58,.196)
	return Vector3(.079*side,.729,.166)

func horn(skin: String):
	if player==0: super.horn(skin)
	elif player==1: guitar(skin)
	else: harmonica(skin)

func guitar(skin: String):
	var spruce := "e09a46"
	var rose := "491e13"
	var p := Vector3(-.073,.50,.191)
	var neck := Vector3(.956,.293,0)
	var up := Vector3(-.293,.956,0)
	var front := Vector3.BACK
	# Two bouts with dark sides, cream binding and a turned rosette.
	for i in 2:
		var center := p+neck*(-.082 if i==0 else .042)
		var r := .119 if i==0 else .091
		var z := .042+i*.001
		profile(center,front,[Vector2(-.042,0),Vector2(-.042,r),Vector2(z,r)],rose,20)
		profile(center,front,[Vector2(z,r),Vector2(z+.002,r-.007)],"ffe1a4",20)
		profile(center,front,[Vector2(z+.002,r-.007),Vector2(z+.002,0)],spruce,20)
	profile(p,front,[Vector2(.046,.049),Vector2(.046,.042)],rose,18)
	profile(p,front,[Vector2(.047,.038),Vector2(.047,0)],"1d1411",18)
	var nut := p+neck*.367
	rod(p+neck*.06,nut,.029,rose,8)
	rod(nut,nut+neck*.084,.034,rose,8)
	for i in 11:
		var at := p+neck*(.081+i*.026)+front*.029
		rod(at-up*.023,at+up*.023,.002,"ecdca5")
	for side in [-1,1]:
		for i in 3:
			oval(nut+neck*(.015+i*.025)+up*(side*.036),.009,.01,GOLD)
	var bridge := p-neck*.139+front*.049
	rod(bridge-up*.05,bridge+up*.05,.011,rose)
	for i in 6:
		var offset := up*((i-2.5)*.007)
		rod(bridge+offset+front*.011,nut+offset+front*.032,.0013,"ffd99e",4)
	for i in 3:
		var fingertip := grip(1)+neck*((i-1)*.019)
		rod(fingertip-up*.036,fingertip+front*.036,.01,skin)
	joint = 6
	for i in 3:
		var pick := grip(-1)+up*((i-1)*.017)
		rod(pick,pick+neck*.054-up*.013,.011,skin)

func harmonica(skin: String):
	var p := Vector3(0,.747,.147)
	for i in [-1,0,1]:
		var center: Vector3 = p+Vector3.UP*(i*.016)
		profile(center,Vector3.RIGHT,[Vector2(-.099,0),Vector2(-.099,.012),Vector2(.099,.012),Vector2(.099,0)],GOLD if i==0 else "c5d4d5",8,3.7)
	for i in 10:
		var slot := p+Vector3((i-4.5)*.017,0,.044)
		rod(slot-Vector3.RIGHT*.006,slot+Vector3.RIGHT*.006,.005,INK)
	for side in [-1,1]:
		for i in 3:
			var knuckle := Vector3((.061+i*.018)*side,.731,.195)
			rod(knuckle,knuckle+Vector3(-side*.007,.049,-.007),.01,skin)

# Half-second pulses in tests/letter_music.py. Hold through rests.
const KEYS := [3,3,0,0, 2,0,2,2, 3,0,2,2, 1,2,0,0, 3,0,3,3, 2,2,2,2, 0,2,1,2, 3,3,3,3]
const REEDS := [0,0,2,0, -1,-1,0,-1, -2,-2,0,-2, 1,1,3,1, 0,0,2,0, -1,-1,0,1, -2,-2,-1,-2, -2,-2,-2,-2]

func perform(seconds: float):
	beat = (seconds-.06)*2.
	var n := clampi(floori(beat),0,31)
	var before := maxi(0,n-1)
	var stroke := smoothstep(0.,.12,beat-n)
	material_override.set_shader_parameter("score",Vector4(beat,KEYS[before],KEYS[n],stroke))
	if mask&4:
		material_override.set_shader_parameter("slide",.017*lerpf(REEDS[before],REEDS[n],smoothstep(0.,.29,beat-n)))

func sync(music):
	if music.stream!=tune or not music.playing:
		# Rest on the platform without any more uniform updates.
		perform(16.1)
		tune = null
		return
	perform(maxf(0.,music.get_playback_position()+AudioServer.get_time_since_last_mix()-latency))

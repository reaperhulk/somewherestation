extends RefCounted

# Nine interchangeable bars and a cadence. Freeze the order at the
# first downbeat so the picture and sound always read the same dates.
const BAR := 2.
const CODA := 9
var order := []
var tune := AudioStreamWAV.new()
var active := -1

func _init(book, returning := false):
	var rides: Array = book.first_rides()
	if returning:
		rides.reverse()
		rides.resize(book.crossings.size())
	for train in rides: order.append(book.LINES.find(train))
	order.append(CODA)
	var master: AudioStreamWAV = load("res://audio/windows.wav")
	var data := master.data
	var stride := data.size()/(CODA+1)
	var pcm := PackedByteArray()
	for i in order: pcm.append_array(data.slice(i*stride,(i+1)*stride))
	tune.mix_rate = master.mix_rate
	tune.format = master.format
	tune.stereo = master.stereo
	tune.data = pcm

func light(seconds: float) -> Vector2:
	if seconds<0. or seconds>=BAR*order.size():
		active = -1
		return Vector2.ZERO
	var phase := fposmod(seconds,BAR)
	active = order[int(seconds/BAR)]
	var beat := fposmod(phase,.5)
	var strength := .53+.47*(1.-smoothstep(.045,.39,beat))
	if active==CODA: strength = .64+.36*smoothstep(.36,.64,phase)
	return Vector2(active,strength*smoothstep(0.,.045,phase)*(1.-smoothstep(1.65,2.,phase)))

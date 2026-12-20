extends RefCounted

const BAR := 1.5
const LENGTH := BAR*2.
const VOICES := ["Hammered strings","Flute","Reed"]
var order := []
var tune := AudioStreamWAV.new()

func _init(slips: Array):
	assert(slips.size()==6)
	for slip in slips: order.append(3*slip[1]+slip[2])
	# The final freight recipient leads the trio home.
	order.append(4*slips.back()[2])
	var source: AudioStreamWAV = load("res://audio/across_and_back.wav")
	assert(source.stereo and source.mix_rate==24000 and source.format==AudioStreamWAV.FORMAT_16_BITS)
	var data := source.data
	var stride := int(source.mix_rate*LENGTH)*4
	assert(data.size()==9*stride)
	var pcm := PackedByteArray()
	for section in order:
		pcm.append_array(data.slice(section*stride,(section+1)*stride))
	tune.mix_rate = source.mix_rate
	tune.format = source.format
	tune.stereo = true
	tune.data = pcm

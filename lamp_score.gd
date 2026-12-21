extends RefCounted

# Four seconds per scene. Build one continuous stereo stream so seeking
# after a pause or mute never has to restart the current player's phrase.
const TITLE := "Three Seats by Lamplight"
const VOICES := ["Guitar","Flute","Piano","Reed","Piano","Guitar","Cornet","Reed","Flute",
	"Guitar","Piano","Cornet","Flute"]
var order := []
var tune: AudioStreamWAV

static func arrangement(book, picks: Array) -> Array:
	if -1 in picks: return []
	var parts := []
	for town in book.night_order(): parts.append(picks[town])
	parts.append(12 if book.lamp_guest<0 else 9+book.lamp_guest/3)
	return parts

func _init(book, picks: Array):
	order = arrangement(book,picks)
	tune = music(order)

static func music(parts: Array) -> AudioStreamWAV:
	var result := AudioStreamWAV.new()
	var master: AudioStreamWAV = load("res://audio/three_seats.wav")
	var stride := master.mix_rate*4*4
	var data := master.data
	assert(master.stereo and master.format==AudioStreamWAV.FORMAT_16_BITS and data.size()==stride*VOICES.size())
	var pcm := PackedByteArray()
	for i in parts: pcm.append_array(data.slice(i*stride,(i+1)*stride))
	result.mix_rate = master.mix_rate
	result.format = master.format
	result.stereo = true
	result.data = pcm
	return result

func credit(scene: int) -> String:
	return TITLE+"    /    "+VOICES[order[scene]]

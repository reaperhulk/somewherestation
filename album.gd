extends RefCounted

const SCENE = ["Leaving the depot","Over the creek","Through the mountain"]
const SECONDS = [0.95,3.5,9.2]
const NOTES = [
	"Rosa pencils a name above every window. The porter’s dog gets two.",
	"Nell traces the bend of the creek with a fingertip. She knows just where to stitch the bridge.",
	"Julián holds the print against the light. “That’s where I first heard the whistle answer itself.”"
]
var selected := -1
var plates := ["","",""]

func count() -> int:
	return 3-plates.count("")

func develop(image: Image) -> bool:
	if selected not in range(3) or not image or image.is_empty():
		return false
	# Crop the center of wide Mac windows to the same proportions as the mount.
	var size := image.get_size()
	var unit := mini(size.x/16,size.y/9)
	if unit<1:
		return false
	var frame := Vector2i(16,9)*unit
	var print_image := image.get_region(Rect2i((size-frame)/2,frame))
	print_image.convert(Image.FORMAT_RGB8)
	if unit>60:
		print_image.resize(960,540,Image.INTERPOLATE_LANCZOS)
	var jpg := print_image.save_jpg_to_buffer(0.89)
	if jpg.is_empty():
		return false
	# One portable save, including when backing up a railway before restart.
	plates[selected] = Marshalls.raw_to_base64(jpg)
	selected = -1
	return true

func photo(slot: int) -> Image:
	var data: String = plates[slot]
	if data.is_empty() or data.length()>1048576 or not data.begins_with("/9j/"):
		return null
	var image := Image.new()
	if image.load_jpg_from_buffer(Marshalls.base64_to_raw(data))!=OK:
		return null
	return image if image.get_width()<=960 and image.get_width()*9==image.get_height()*16 else null

func restore(data: Variant):
	if not data is Array or data.size()!=2:
		return
	if data[0] is int and data[0] in range(3):
		selected = data[0]
	if data[1] is Array and data[1].size()==3:
		for i in 3:
			if data[1][i] is String:
				plates[i] = data[1][i]
				if not photo(i):
					plates[i] = ""

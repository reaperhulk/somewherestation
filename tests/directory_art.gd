extends SceneTree

# Regenerate from the game's 1280 x 720 campaign captures after tests/render.sh.
# Each row gives the shot, crop centre and width in a 310 x 174 contact sheet.
const SHOTS := [
	["lending-desk",149,115,161], ["wire-office",157,71,114],
	["gallery",147,83,212], ["framing",161,81,183],
	["hotel",159,65,183], ["mail-desk",161,87,130],
	["newsstand",153,85,158], ["north-row",154,91,232],
	["cider",159,91,151], ["concert",155,99,153],
	["garden",148,83,156], ["north-star",187,76,77],
	["signal-north",139,56,110], ["ticket-window",108,100,103],
	["quilt-ready",108,83,83], ["glass-door-day-1",155,84,92],
]

func _init():
	var atlas := Image.create_empty(400,960,false,Image.FORMAT_RGB8)
	for i in SHOTS.size():
		var shot: Array = SHOTS[i]
		var source := Image.load_from_file("build/"+shot[0]+".png")
		assert(source and source.get_size()==Vector2i(1280,720))
		var centre := Vector2i(Vector2(shot[1],shot[2])*1280/310)
		var size := Vector2i(Vector2(1,0.6)*shot[3]*1280/310)
		var detail := source.get_region(Rect2i(centre-size/2,size))
		detail.resize(200,120,Image.INTERPOLATE_LANCZOS)
		detail.convert(Image.FORMAT_RGB8)
		atlas.blit_rect(detail,Rect2i(0,0,200,120),Vector2i(i%2*200,i/2*120))
	assert(atlas.save_png("art/directory.png")==OK)
	quit()

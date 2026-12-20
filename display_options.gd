extends RefCounted

const SIZES := [Vector2i(960,540),Vector2i(1280,720),Vector2i(1600,900),Vector2i(1920,1080),Vector2i(2560,1440),Vector2i(3200,1800),Vector2i(3840,2160)]
const PERCENT := [0,50,67,75,85,100]
const FILTERS := ["Auto","SMAA","FXAA","2× MSAA","4× MSAA","Off"]
var smoothing := "Auto"
var percent := 0
var chosen := Vector2i.ZERO
var fullscreen := false

func filter_for(tier: int) -> String:
	if smoothing!="Auto": return smoothing
	return "4× MSAA" if tier==2 else "FXAA"

func apply_filter(view: Viewport, tier: int):
	var mode := filter_for(tier)
	# Use just one method. Release the old MSAA buffers before switching
	# to a screen-space filter, leaving scale and UI resolution alone.
	view.msaa_3d = Viewport.MSAA_4X if mode=="4× MSAA" else (Viewport.MSAA_2X if mode=="2× MSAA" else Viewport.MSAA_DISABLED)
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA if mode=="SMAA" else (Viewport.SCREEN_SPACE_AA_FXAA if mode=="FXAA" else Viewport.SCREEN_SPACE_AA_DISABLED)

func cycle_filter(game):
	smoothing = FILTERS[(FILTERS.find(smoothing)+1)%FILTERS.size()]
	apply_filter(game.get_viewport(),game.quality)
	game.save_options()
	refresh(game.desk)
	game.desk.filter_button.grab_focus()

func scale(tier: int) -> float:
	return percent*.01 if percent else [0.67,0.85,1.0][tier]

static func fits(size: Vector2i, area: Vector2i) -> bool:
	return size.x<=area.x and size.y<=area.y

static func next_size(current: Vector2i, area: Vector2i) -> Vector2i:
	for size in SIZES:
		if size.x>current.x and fits(size,area): return size
	return SIZES[0] if fits(SIZES[0],area) else Vector2i.ZERO

func resize(win: Window, size: Vector2i):
	var rect := DisplayServer.screen_get_usable_rect(win.current_screen)
	if size==Vector2i.ZERO or not fits(size,rect.size-Vector2i(16,56)): return
	chosen = size
	win.size = size
	win.position = rect.position+(rect.size-size)/2

func restore(prefs: ConfigFile, win: Window):
	var value = prefs.get_value("video","scale",0)
	if value is int and value in PERCENT: percent = value
	var mode = prefs.get_value("video","smoothing","Auto")
	smoothing = mode if mode is String and mode in FILTERS else "Auto"
	if DisplayServer.get_name()=="headless": return
	var size = prefs.get_value("video","window",Vector2i.ZERO)
	if size is Vector2i and size in SIZES and "--resolution" not in OS.get_cmdline_args():
		resize(win,size)
	if prefs.get_value("video","fullscreen",false)==true and "--windowed" not in OS.get_cmdline_args():
		fullscreen = true
		win.mode = Window.MODE_FULLSCREEN

func store(prefs: ConfigFile):
	prefs.set_value("video","scale",percent)
	prefs.set_value("video","smoothing",smoothing)
	prefs.set_value("video","window",chosen)
	prefs.set_value("video","fullscreen",fullscreen)

func toggle(game):
	var win: Window = game.get_window()
	fullscreen = win.mode not in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	win.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	game.save_options()
	if game.desk.page=="options": game.desk.open("options")

func cycle_size(game):
	var win: Window = game.get_window()
	if win.mode!=Window.MODE_WINDOWED: return
	var area := DisplayServer.screen_get_usable_rect(win.current_screen).size
	resize(win,next_size(win.size,area-Vector2i(16,56)))
	game.save_options()
	game.desk.open("options")
	game.desk.window_button.grab_focus()

func cycle_scale(game):
	percent = PERCENT[(PERCENT.find(percent)+1)%PERCENT.size()]
	game.get_viewport().scaling_3d_scale = scale(game.quality)
	game.scale_view()
	game.save_options()
	game.desk.scale_button.grab_focus()

func refresh(ui):
	var win: Window = ui.game.get_window()
	var size := win.size
	var rendered := Vector2i(Vector2(size)*scale(ui.game.quality))
	ui.window_button.disabled = win.mode!=Window.MODE_WINDOWED
	ui.window_button.text = "Window size    /    %d × %d"%[size.x,size.y]
	ui.mode_button.text = ("Leave fullscreen" if win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN] else "Enter fullscreen")+"    /    F11"
	var label := "%d%%"%percent if percent else "Auto"
	ui.scale_button.text = "3D scale    /    %s    ·    %d × %d"%[label,rendered.x,rendered.y]
	var prefix := "Auto · " if smoothing=="Auto" else ""
	ui.filter_button.text = "Anti-aliasing    /    "+prefix+filter_for(ui.game.quality)

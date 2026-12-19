extends RefCounted

# Each town draws once. The page number picks a row of the boxcar,
# and the chosen mark sends the book one or two stops around the valley.
const DRAWINGS := [
	["Marta draws the canyon from above. A little bell hangs from the top of the page.", "Marta leaves one white triangle in a wash of red cliffs. You can almost see it flutter."],
	["Elena paints a jug under the eaves. A drop of blue ink lands neatly inside.", "Elena’s tin rooster has flown down to breakfast. He’s pecking at the page number."],
	["Edith sets a pointing hand in the margin. It leads to a dog asleep in the fine print.", "Edith stamps a moon over the night train and lets the wet ink shine."],
	["Ben draws the view from his swing. Half the valley is upside down.", "A calf peers over the welcome sign. Tomás draws the other two on the back."],
	["Mrs. Reed copies a sum off a slate. The answer has four legs and a mane.", "A pupil folds the corner into a bird. Its wing lifts every time the book opens."],
	["Inés draws her tallest sunflower. The porter unfolds a second sheet to see the top.", "Inés presses a sweet pea between two pages. Its pink shadow stays behind."],
	["A girl conducts the band with a drumstick. Mr. Bell draws every hat in the air.", "A quail sings into the little cane whistle. Mr. Bell writes down the tune."],
	["Ramón draws a blue fish swimming upstream inside a pipe. Its tail sticks out of the tap.", "Ramón follows the painted arrows in blue pencil. His line ends in a fountain of dots."],
	["A patient draws his wooden train asleep in its flannel pocket. Even the smoke has curled up.", "A girl lays out three picture cards. Dr. Chen draws a track to join them."]
]
const BINDINGS := [
	"Edith binds the book in red cloth and sets the title in gold. The first copy goes to the depot.",
	"Inés stitches the spine with orchard twine. The depot copy smells faintly of apples.",
	"Dr. Chen ties the covers with a bandage. The depot copy opens flat on a child’s lap."
]
var pages := []
var packed := -1

func pack(s, town: int) -> bool:
	if not s.tags.finished(s) or town not in range(-1,3) or town in pages: return false
	packed = town
	return true

func route(s, town: int) -> int:
	var i := town*3+pages.size()
	return town*3+(town+1+s.tags.choices[i])%3

func rides(s, passenger: int, freight: int) -> bool:
	return packed>=0 and passenger==packed and s.district.pledge<0 and route(s,packed)%3==freight

func arrive(s) -> String:
	pages.append(packed)
	packed = -1
	return "Sketchbook    •    "+s.TOWNS[pages.back()]+(" bound the depot copy" if pages.size()==3 else " drew page %d"%pages.size())

func restore(s, data: Variant):
	if not s.tags.finished(s) or not data is Array or data.size() not in range(1,5): return
	var seen := []
	for town in data.slice(1):
		if not town is int or town not in range(3) or town in seen: return
		seen.append(town)
	if not data[0] is int or data[0] not in range(-1,3) or data[0] in seen: return
	pages = seen
	packed = data[0]

func picture(ui, town: int, row: int, caption: String):
	var index := town*3+row
	var pick: int = ui.s.tags.choices[index]
	var art := AtlasTexture.new()
	art.atlas = preload("res://art/freight_marks.svg")
	art.region = Rect2((town*2+pick)*160,row*100,160,100)
	art.filter_clip = true
	var line := HBoxContainer.new()
	ui.sheet.add_child(line)
	line.add_theme_constant_override("separation",16)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	var panel := TextureRect.new()
	panel.texture = art
	panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.custom_minimum_size = Vector2(128,80)
	line.add_child(panel)
	var text = ui.label(line,ui.s.TOWNS[town]+"    /    "+caption,18,ui.INK)
	text.custom_minimum_size.x = 460
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

func show_book(ui):
	var s = ui.s
	ui.heading("The traveling sketchbook    /    %d of 3"%pages.size())
	for row in pages.size():
		var town: int = pages[row]
		var i := town*3+row
		picture(ui,town,row,DRAWINGS[i][s.tags.choices[i]])
	if pages.size()==3:
		ui.copy(BINDINGS[pages.back()])
		ui.button(ui.sheet,"See the depot copy",ui.view.bind(ui.game.copy_view),ui.RED)
	elif packed>=0:
		var key := route(s,packed)
		picture(ui,packed,pages.size(),"The porter has packed a blank page for this town.")
		ui.copy("Passengers to "+s.TOWNS[packed]+"    •    Freight to "+s.TOWNS[key%3]+". The book waits through other trips and district jobs.")
		ui.button(ui.sheet,"Preview train",ui.preview_route.bind(key),ui.RED)
		ui.button(ui.sheet,"Unpack this page",ui.pack_page.bind(-1))
	else:
		ui.copy("Each town draws one page from a painting on the boxcar. The last town binds the book. Choose the passengers. Their painting gives you the freight address.")
		for town in 3:
			if town not in pages:
				ui.button(ui.sheet,"Pack for "+s.TOWNS[town]+"    /    Freight to "+s.TOWNS[route(s,town)%3],ui.pack_page.bind(town))
	ui.button(ui.sheet,"Back to the porter    /    Esc",ui.open.bind("porter_round"),ui.INK)

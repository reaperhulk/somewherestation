extends RefCounted

# Rebuild from the dated crate labels when the index opens. A story
# appears under both letters, but has just one place in this list.
const PER_PAGE := 6
var stories := []
var selected := 0

func _init(gifts, day: int):
	var recent := -1
	var folded := -1
	for i in 9:
		for j in gifts.neighbors(i):
			if i>j: continue
			var key: int = i*10+j
			var published := maxi(gifts.dates[i],gifts.dates[j])
			var reply: int = gifts.sent(i,j)
			if reply>=0 and gifts.replies[reply]==day:
				recent = key
			if gifts.edition in [key,j*10+i]: folded = key
			stories.append([published,key])
	stories.sort()
	stories.reverse()
	locate(recent if recent>=0 else folded)

func locate(key: int):
	if key<0: return
	for n in stories.size():
		if key==stories[n][1] or key%10*10+key/10==stories[n][1]:
			selected = n
			return

func turn(ui, index: int):
	selected = index
	ui.open("papers")

func build(ui):
	var s = ui.s
	var gifts = s.spares
	var page := selected/PER_PAGE
	var start := page*PER_PAGE
	var pages := ceili(float(stories.size())/PER_PAGE)
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Local news    /    The valley papers")
	ui.label(ui.sheet,"Stories    %d    •    Replies    %d    /    Page %d of %d"%[stories.size(),gifts.replies.size(),page+1,pages],17,ui.GREEN,true)
	if gifts.ready_to_print():
		ui.copy("Every letter is in. Choose a lead story for the home edition.")
	else:
		ui.copy("Send all nine gifts and get a reply to each story to print the home edition.")
	for n in range(start,mini(start+PER_PAGE,stories.size())):
		var key: int = stories[n][1]
		var i := key/10
		var j := key%10
		var town: String = s.TOWNS[gifts.route(i,gifts.choices[i])%3]
		var title: String = gifts.article(i,j)[0]
		var reply: int = gifts.sent(i,j)
		var status := "Send copies"
		var color = ui.GREEN
		if reply>=0:
			status = "%s replied on day %d"%[s.letters.WRITERS[reply/10],gifts.replies[reply]]
			color = ui.INK
		elif gifts.edition in [key,10*j+i]:
			status = "Folded for "+s.letters.WRITERS[gifts.edition/10]
			color = ui.RED
		elif gifts.edition>=0:
			status = "Unsent"
		var line := "%s    /    Day %d    •    %s    /    %s"%[title,stories[n][0],town,status]
		var link: Button = ui.button(ui.sheet,line,ui.read_pair.bind(key),color)
		link.alignment = HORIZONTAL_ALIGNMENT_LEFT
		link.custom_minimum_size.x = 715
	if page>0: ui.button(ui.sheet,"Previous page",turn.bind(ui,start-PER_PAGE))
	if page+1<pages: ui.button(ui.sheet,"Next page",turn.bind(ui,start+PER_PAGE))
	var footer := HBoxContainer.new()
	ui.sheet.add_child(footer)
	if gifts.ready_to_print():
		var title := "Choose the front page" if gifts.lead<0 else "Read the home edition"
		ui.button(footer,title,preview.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(footer,"Back to the register    /    Esc",ui.open.bind("register"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL

# A new column from the reader who answered the lead story. Each
# correspondent can have sent their offcuts to either of two towns.
const COLUMNS := [
	["I went back to measure the beans. Inés had to fetch a ladder. My little map is pinned to the very top rung.",
	"The ribbon at the ford is in my atlas now. The ink ran in the rain and made a second river beside the first."],
	["Our tin roof and the school rain gauge disagreed last night. The class measured half an inch. We heard at least a foot.",
	"I heard my roof play in the band on Saturday. When the rain came the conductor kept time with the tip of his umbrella."],
	["The sock mare has a new part. She brings the evening paper to the stage door and waits for somebody to read it to her.",
	"Dr. Chen sent a list of books for the low shelf. At the bottom, in a very small hand, someone added ‘one more about bears.’"],
	["I’ve cut another set for home. Ben beats me before breakfast and lets me win one game before the lamp goes out.",
	"My mare’s hoofprints came back on a bill for oats. I’ve pinned it up in the stable where she can see what she owes."],
	["The thimble disappeared from the pump shelf. This morning a pupil found it upside down on a mouse-sized snowman of clay.",
	"We measured the sled run in school shoes. Marta wants a second trial when all the children have their summer shoes on."],
	["Under the clinic awning a patient showed me how to mend a sack without a knot. I stayed till the shadow crossed the floor.",
	"The paper carriers brought my sacks home for patching. In the last one I found a nest of crumbs and a note asking for jam."],
	["We played the supper menu at rehearsal. The cook came running when we reached the pie. He thought we were ordering.",
	"The class sent back a page of bird calls. My cornet player played the first line and the rest came in through the window."],
	["Elena’s boy wrote down the tune of the store door. I can play it on the pipes here and make my dog look up.",
	"Ben showed me the low fountain. He filled my cup, his hat and both my boots before I could tell him it worked."],
	["Edith sent me a velvet square for the medicine spoons. Now I can put them away without waking the boy in the corner bed.",
	"The velvet cape came back with a button missing. The king had given it to the boy who pulls the curtain for a medal."]
]
var proof := 0

func preview(ui):
	var index := selected
	locate(ui.s.spares.lead)
	proof = selected
	selected = index
	ui.open("home_edition")

# A focused button consumes horizontal arrows before _unhandled_input.
func proof_key(event: InputEvent, ui, button: Button):
	if event is InputEventKey and event.pressed and event.keycode in [KEY_LEFT,KEY_RIGHT] and not (event.alt_pressed or event.is_command_or_control_pressed()):
		button.accept_event()
		if not event.echo: turn_lead(ui,-1 if event.keycode==KEY_LEFT else 1)

func turn_lead(ui, step: int):
	proof = posmod(proof+step,stories.size())
	ui.open("home_edition")

func print_lead(ui, key: int):
	var gifts = ui.s.spares
	var prior: int = gifts.lead
	if not gifts.choose_lead(key): return
	if not ui.game.store_progress():
		gifts.lead = prior
		return
	if ui.game.street and ui.game.street.press:
		var stand = ui.game.street.press
		stand.update_issues(ui.s.district.printed,gifts)
		if ui.guide.reading:
			ui.guide.select(9+stand.headline/15)
			if not ui.game.focus.is_equal_approx(stand.FOCUS):
				ui.game.focus = stand.to_global(stand.rack(stand.headline/15))
				ui.game.update_view()
	locate(key)
	ui.open("home_edition")

func front(ui):
	var gifts = ui.s.spares
	var pair: int = stories[proof][1]
	var key: int = gifts.sent(pair/10,pair%10)
	var writer := key/10
	var story: Array = gifts.article(writer,key%10)
	var town: String = ui.s.TOWNS[gifts.route(writer,gifts.choices[writer])%3]
	ui.sheet.add_theme_constant_override("separation",7)
	ui.heading("The Valley Papers")
	ui.label(ui.sheet,"%s    •    %s    /    %d letters"%["HOME EDITION" if gifts.lead==key else "PRINTER’S PROOF",town,stories.size()],17,ui.GREEN,true)
	ui.label(ui.sheet,story[0],23,ui.RED,true)
	ui.copy(story[1])
	ui.label(ui.sheet,"One more letter from "+ui.s.letters.WRITERS[writer],18,ui.GREEN,true)
	ui.copy(COLUMNS[writer][gifts.choices[writer]])
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	ui.button(row,"←    Previous lead",turn_lead.bind(ui,-1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.label(row,"   %d / %d   "%[proof+1,stories.size()],17,ui.INK).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ui.button(row,"Next lead    →",turn_lead.bind(ui,1)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if gifts.lead!=key:
		ui.button(ui.sheet,"Print this edition" if gifts.lead<0 else "Replace the front page",print_lead.bind(ui,key),ui.RED)
	else:
		if ui.game.street and ui.game.street.press and not ui.game.moving:
			ui.button(ui.sheet,"See your copy at the newsstand",ui.view.bind(ui.game.front_page_view),ui.RED)
		else:
			ui.copy("Your front page is in print. Look for it at the Gazette stand once built.")
	if ui.guide.reading: ui.button(ui.sheet,"Back to the stand    /    Esc",ui.close,ui.INK)
	else: ui.button(ui.sheet,"Back to the papers    /    Esc",ui.open.bind("papers"),ui.INK)

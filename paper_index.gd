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
	ui.copy("Choose a headline to read the story or send copies to both donors.")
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
	ui.button(ui.sheet,"Back to the register    /    Esc",ui.open.bind("register"),ui.INK)

extends RefCounted

# The coach takes a reader back to the scene of a story. The parcel
# carries that column to the next town, where a second reader replies.
const ROUTES := [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
# Each leg must call at both towns, even when the printed timetable
# assigned this fare to a single-stop service or the local.
const TRAINS := {1:"limited",3:"limited",2:"canyon",6:"canyon",5:"flyer",7:"flyer"}
const TITLES := ["A dollar press","In pear wood","The dog report"]
const READERS := ["The barber","Mrs. Reed","The night nurse"]
# Indexed by coach * 3 + freight, then by which story ran in the coach town.
const LETTERS := {
	1:["I put a mirror on the blackboard. Every child can now write Nico backwards. One can do it with either hand.",
		"Please send the picture of the sleeping barber. I should like the class to see what I see after lunch.",
		"Our sums came out to six dogs. Will the little one kindly stand still while we count again?"],
	2:["We tried the mirror on a tray of type. From the pillow the letters read quite straight. Send another tray.",
		"How much for a dozen of those quiet shaves? We have a ward of men who wake at the sound of a razor.",
		"We know the smallest dog. Both names are on our register. He has a bed under each."],
	3:["We put the school rule to a vote here. Five for, one against. The man against had already done his homework.",
		"I tried the stilts. One can see over the ferry shed from up there. I saw my hat coming back from the far bank.",
		"The fourth dog left his pail here on Tuesday. I put a note inside it. Kindly tell him to look under the ham."],
	5:["The children here would like a copy of that rule. Please print it large enough to read from the door.",
		"We could use those stilts to wash the high windows. Could the teacher come with them for the first window?",
		"Please ask the owner of the pail for his recipe. Our dog has taken to waiting beside the school train."],
	6:["I have ordered two hundred cards myself. The first says ‘Next’. I cannot think what to put on the others.",
		"Those are my boots, third pair from the left. I recognize the heel I paid to have mended last spring.",
		"The dog eats here at noon. I am enclosing his bill in case the clinic keeps accounts."],
	7:["The whole class has written to bed six. We have forty pupils. Five cards apiece will do nicely.",
		"Our class has drawn the other half of the passengers. Please line up the knees before you paste it down.",
		"We drew a clock with five breakfasts on it. Nobody has yet found room for lunch."]
}
const ENDINGS := [
	"The barber sewed the margins into his appointment book. He leaves a quarter hour between shaves for reading aloud.",
	"The barber hung the sheet facing his mirror. His customers read it over one shoulder and add news over the other.",
	"Mrs. Reed counted sixty-one copies and sixty-two readers. A small hand went up. “I was reading it twice.”",
	"Mrs. Reed gave the sheet its own desk. By Friday it had a slate, a lunch tin and perfect attendance.",
	"The nurse put the sheet on wheels. It makes the rounds after supper, stopping longest at bed six.",
	"The night nurse folded a little lamp shade. Three towns’ worth of handwriting lit up on the ceiling."
]
var room := preload("res://reading_room.gd").new()
var route := -1
var days := []

func key_at(index: int,choice: int) -> int:
	var towns: Array = ROUTES[choice]
	return towns[index]*3+towns[(index+1)%3]

func due(key: int) -> bool:
	return route>=0 and days.size()<3 and key_at(days.size(),route)==key

func column(proof,town: int) -> int:
	for i in 3:
		if proof.press.ticket(proof,i)/3==town: return i
	return -1

func restore(s,data: Variant):
	var proof = s.register.proof
	if proof.press.dates.size()!=3 or not data is Array or data.size()!=2: return
	if not data[0] is int or data[0]<0 or data[0]>=6: return
	if not data[1] is Array or data[1].size()>3 or not s.integers(data[1],data[1].size(),1): return
	var last: int = proof.press.dates.back()
	for i in data[1].size():
		var day: int = data[1][i]
		if day<=last or day>=s.day: return
		var key := key_at(i,data[0])
		for entry in s.register.entries:
			if entry.day==day and (entry.get("train")!=TRAINS[key] or entry.pair!=[key/3,key%3]): return
		last = day
	route = data[0]
	days = data[1].duplicate()

func deliver(s,train: String,notes: Array):
	if days.size()==3:
		room.deliver(s,train,notes)
		return
	var key: int = s.manifest[0]*3+s.manifest[1]
	if not due(key) or train!=TRAINS[key]: return
	days.append(s.day)
	notes.append("Copy No. 61    •    %s wrote back    /    Shift A, N, C"%READERS[key%3])

func pick(ui,choice: int):
	if ui.page!="copy_61" or days.size()==3 or (days and choice!=route): return
	if not ui.PassTrips.available(ui.s): return
	if route!=choice:
		var old := route
		route = choice
		if not ui.game.store_progress():
			route = old
			return
	var key := key_at(days.size(),route)
	ui.resume_pass(TRAINS[key],key)

func page(ui):
	var proof = ui.s.register.proof
	ui.heading("Copy No. 61    /    Letters to the editor")
	var ready: bool = ui.PassTrips.available(ui.s)
	if not ready and days.size()<3:
		ui.copy("Finish your photograph or donation to carry the next column.")
	if not days and ready:
		ui.copy("“I have room for three columns by hand, if I write small. Send my readers round the valley. Ask them to leave a little news in the margin.”    — Nico")
		ui.copy("Choose a circuit. Each train takes a reader to the town in the story and a column to the next town. The first departure sets the route.")
		for i in ROUTES.size():
			var towns: Array = ROUTES[i]
			var text := "%d    •    %s   →   %s   →   %s   →   %s"%[i+1,ui.s.TOWNS[towns[0]],ui.s.TOWNS[towns[1]],ui.s.TOWNS[towns[2]],ui.s.TOWNS[towns[0]]]
			ui.button(ui.sheet,text,pick.bind(ui,i),ui.RED if i==route else ui.GREEN)
	elif days:
		ui.sheet.add_theme_constant_override("separation",7)
		for i in days.size():
			var key := key_at(i,route)
			var story := column(proof,key/3)
			ui.label(ui.sheet,"DAY %d    /    %s    •    %s in %s on “%s”"%[days[i],ui.branch_jobs.TRAINS[TRAINS[key]],READERS[key%3],ui.s.TOWNS[key%3],TITLES[story]],16,ui.RED)
			ui.copy("“"+LETTERS[key][story]+"”")
			proof.press.rule(ui.sheet,ui.GREEN)
		if days.size()<3 and ready:
			var key := key_at(days.size(),route)
			ui.button(ui.sheet,"Carry “%s” from %s to %s    /    Return"%[TITLES[column(proof,key/3)],ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]],pick.bind(ui,route),ui.RED)
		elif days.size()==3:
			ui.label(ui.sheet,"THE SIXTY-FIRST COPY    /    "+ui.s.TOWNS[ROUTES[route][0]].to_upper(),19,ui.GREEN,true)
			ui.copy(ENDINGS[route])
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		ui.button(row,"See the letters at the ticket window",ui.view.bind(ui.game.replies_view)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if days.size()==3:
			ui.button(row,"The Reading Room    /    R",ui.open.bind("reading_room"),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"The Penny Whistle    /    Esc",ui.open.bind("press_run"),ui.INK)

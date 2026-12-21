extends RefCounted

# Six cards follow the class routes, then trace them back. Their drawings
# belong to the chosen books, so only the departure days need saving.
const FEE := 6
const SUBJECTS := [1,2,3,5,6,7]
const NAMES := {1:"knot",2:"boat",3:"pear",5:"wren",6:"clock",7:"map"}
const CARGO := {1:"a coil of line",2:"a bolt of sailcloth",3:"a fruit scale",5:"a nesting box",6:"a clock spring",7:"a brass compass"}
const REPLIES := {
	1:"The children tied the new line to the bell rope. Now the smallest child can ring it.",
	2:"Bed six has a new curtain. With the windows open it fills like a sail.",
	3:"The barber weighed his thumb. He intends to deduct it from every purchase.",
	5:"Two wrens inspected the box. One went inside and the other inspected the carpenter.",
	6:"The clock runs again. The barber has kept his old appointment with the sun.",
	7:"The needle pointed north all through arithmetic, even when Mrs. Reed turned the desk around."
}
const RETURN_MAIL := {
	1:"The bell rope broke above the knot. The class sent the knot back in a little box, still perfectly sound.",
	2:"The curtain came down today. The patient in bed six took it with him to make an awning for his cart.",
	3:"My smallest customer brought a pear to pay for a trim. We settled on half a haircut and both ears.",
	5:"There are four eggs in the box. We moved the visiting hours to suit the mother.",
	6:"I wound the clock backwards by mistake. For a whole minute I had a shop full of younger men.",
	7:"We used the compass to find the straight road home. Every child took the long one along the water."
}
const PUPILS := ["Alma","Jesse","Ruth"]
const LETTERS := {
	1:["I can tie my shoes in the dark now. I practiced under the seat while the train went through the cut.",
		"I taught the conductor the knot. He made me promise to come back and show him how to undo it."],
	2:["The wind filled my sleeve when I put my elbow out. For a little while I had the fastest boat in the valley.",
		"I folded a boat out of my ticket. The hole made by the conductor is just where the captain ought to look out."],
	3:["I brought two pears for the journey and ate one before we left. The other one held my place on the seat.",
		"I saved the seeds from both pears. How many orchards do you suppose I have in my pocket?"],
	5:["A wren rode on the fence beside us, one post at a time. I think it won the race.",
		"I tried the whistle when the engine stopped. A voice in the scrub finished the song for me."],
	6:["I counted the clicks between the bridge and the tank. I know how long a mile sounds now.",
		"I saw the station clock in the window glass. It was nearly time to leave in both directions."],
	7:["I drew the track on my map. The pencil jumped at the crossing so I made a little mountain there.",
		"On the way back I put a dot wherever somebody waved. The road home looks like a string of beads."]
}
var days := []

func note(room,index: int,coach: bool) -> String:
	var key := route(room,index)
	if coach: return LETTERS[picture(room,key/3)][int(index>=3)]
	var drawing := picture(room,key%3)
	return RETURN_MAIL[drawing] if index>=3 else REPLIES[drawing]

func browse(ui,index: int,reverse := false):
	if not days or ui.page not in ["picture_post","post_album"]: return
	ui.post_leaf = posmod(index,days.size())
	ui.post_reverse = reverse
	ui.game.desk_sound(ui.game.LEAF)
	ui.open("post_album")

func album(ui,room):
	var i: int = ui.post_leaf
	var key := route(room,i)
	ui.heading("Signed cards    /    %d of %d"%[i+1,days.size()])
	ui.label(ui.sheet,"%s    •    %s coach    /    %s freight"%[ui.branch_jobs.TRAINS[room.LINES[key]],ui.s.TOWNS[key/3],ui.s.TOWNS[key%3]],16,ui.GREEN,true)
	var leaf := preload("res://postcard.gd").new()
	ui.sheet.add_child(leaf)
	leaf.write(ui,self,room,i,ui.post_reverse)
	var links := HBoxContainer.new()
	ui.sheet.add_child(links)
	if days.size()>1:
		ui.button(links,"Previous   [",browse.bind(ui,i-1,ui.post_reverse)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.post_flip = ui.button(links,"Read reply   F" if ui.post_reverse else "Read pupil’s letter   F",browse.bind(ui,i,not ui.post_reverse),ui.RED)
	ui.post_flip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if days.size()>1:
		ui.button(links,"Next   ]",browse.bind(ui,i+1,ui.post_reverse)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(ui.sheet,"The Picture Post    /    Esc",ui.open.bind("picture_post"),ui.INK)

func route(room,index: int) -> int:
	if room.lessons.size()!=3: return -1
	var key: int = room.lessons[index%3][1]
	return key if index%6<3 else room.reverse_fare(key)

func today(room,day: int) -> int:
	if days.size()<6: return route(room,days.size())
	return route(room,maxi(0,day-days.back()-1))

func picture(room,town: int) -> int:
	for row in room.keeps:
		if row[1]/3==town: return room.kept(row[1])
	return -1

func deliver(room,s,entry: Dictionary,key: int):
	if days.size()>=6 or key!=today(room,s.day) or entry.train!=room.LINES[key]: return
	if s.day<=(room.lessons.back()[0] if not days else days.back()): return
	days.append(s.day)
	entry.notes.append("The Picture Post    •    Card %d of 6    /    "%days.size()+note(room,days.size()-1,false))

func restore(room,s,data: Variant):
	days.clear()
	if room.lessons.size()!=3 or not data is Array or data.size()>6 or not s.integers(data,data.size(),1): return
	var previous: int = room.lessons.back()[0]
	for i in data.size():
		if data[i]<=previous or data[i]>=s.day: return
		var key := route(room,i)
		for entry in s.register.entries:
			if entry.day==data[i] and (entry.pair!=[key/3,key%3] or entry.get("train")!=room.LINES[key]): return
		previous = data[i]
	days = data.duplicate()

func choose(ui,index: int):
	var room = ui.s.register.proof.press.copy_61.room
	if ui.page!="picture_post" or index not in range(6) or not ui.PassTrips.available(ui.s): return
	var key := today(room,ui.s.day)
	if key<0: return
	var guess: int = room.SCHOOL_FARES[index]
	if guess==key:
		ui.resume_pass(room.LINES[key],key,true)
		return
	var side := 1 if guess/3==key/3 else 0
	var town := key%3 if side else key/3
	ui.picture_focus = index
	ui.picture_hint = ("Coach correct. " if side else "")+"The %s belongs to %s."%[NAMES[picture(room,town)],ui.s.TOWNS[town]]
	ui.open("picture_post")

func page(ui,room):
	var key := today(room,ui.s.day)
	var daily := days.size()==6
	ui.heading("The Picture Post    /    "+("Daily run" if daily else "Card %d of 6"%(days.size()+1)))
	ui.sheet.add_theme_constant_override("separation",6)
	if days and (not daily or ui.s.day==days.back()+1):
		ui.copy(note(room,days.size()-1,false))
	if daily:
		ui.copy("All six cards came back signed. The post office now pays $6 extra for today’s pair. A new card goes up each morning.")
	else:
		ui.copy("Match the drawings to the towns that made them. Take a pupil home by coach and send a parcel to the other class.")
	var cards := HBoxContainer.new()
	ui.sheet.add_child(cards)
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation",26)
	for side in 2:
		var column := VBoxContainer.new()
		cards.add_child(column)
		var town := key/3 if side==0 else key%3
		var slot := SUBJECTS.find(picture(room,town))
		var label: Label = ui.label(column,"COACH" if side==0 else "FREIGHT",16,ui.RED,true)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var sheet := AtlasTexture.new()
		sheet.atlas = preload("res://art/homework.svg")
		sheet.region = Rect2(480*(slot%3),360*(slot/3),480,360)
		sheet.filter_clip = true
		var icon := TextureRect.new()
		icon.texture = sheet
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(168,126)
		icon.tooltip_text = NAMES[picture(room,town)].capitalize()
		column.add_child(icon)
	if ui.picture_hint: ui.copy(ui.picture_hint)
	if not ui.PassTrips.available(ui.s):
		ui.copy("Finish your photograph or donation before booking.")
	else:
		var grid := GridContainer.new()
		grid.columns = 2
		ui.sheet.add_child(grid)
		for i in 6:
			var pair: int = room.SCHOOL_FARES[i]
			var title := "%d   %s / %s"%[i+1,ui.s.TOWNS[pair/3],ui.s.TOWNS[pair%3]]
			var choice: Button = ui.button(grid,title,choose.bind(ui,i),ui.GREEN)
			choice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ui.picture_choices.append(choice)
	if days:
		var links := HBoxContainer.new()
		ui.sheet.add_child(links)
		ui.button(links,"Signed cards    /    A",browse.bind(ui,-1),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(links,"School by Rail    /    Esc",ui.open.bind("rail_school"),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		ui.button(ui.sheet,"School by Rail    /    Esc",ui.open.bind("rail_school"),ui.INK)

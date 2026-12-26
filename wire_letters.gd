extends RefCounted

const Returns = preload("res://feeder_returns.gd")
const WRITERS := ["Marta","Inés","Mr. Bell"]
const OPENING := [
	"The first night I hung the new lamp, every man on the list came to the window. Some had to sound out their names. Nobody hurried them.",
	"I opened the seed orders with a butter knife so I could save the envelopes. Now the beans are in the one marked ‘peaches’ and my little boy is quite sure we shall grow a tree.",
	"I put the conductors on the bill in the same size type as the leading lady. She made me promise they’d have to sing for it. You should have heard them."
]
const GROWTH := [
	["We still pass the hammer from hand to hand.", "Two of us can keep the fire while a third takes the rods down to your train.", "The shop turns out rods so fast we use the short ones for poker handles."],
	["I still walk the ditch myself to close the last gate.", "With enough hands to tend the ditch, I can send a set of gates along.", "There are gates on both banks now. I can hear them drop in pairs from the kitchen."],
	["I pulled the curtain myself, with the script between my teeth.", "The stage hands have spliced a spare set of ropes for the railway.", "The boys who rigged the new loft can change a whole mountain into a ballroom in the dark."]
]
var current := -1
var from_booth := false
var options := []

func read(ui,town: int,booth := false):
	if town not in ui.s.council.mail.delivered: return
	current = town
	from_booth = booth
	ui.open("wire_letter")

func turn(ui,direction: int):
	var towns: Array = ui.s.council.mail.delivered
	var i: int = towns[posmod(towns.find(current)+direction,towns.size())]
	if from_booth: ui.game.night_office.letters.show_letter(ui.game,i)
	read(ui,i,from_booth)

func back(ui):
	if from_booth: ui.close()
	else: ui.open("midnight_wire")

func key(ui,code: int):
	match code:
		KEY_ESCAPE: back(ui)
		KEY_LEFT: turn(ui,-1)
		KEY_RIGHT: turn(ui,1)
		KEY_1,KEY_2,KEY_3:
			var i := code-KEY_1
			if i<options.size(): drive(ui,options[i])

func drive(ui,maker: int):
	var m = ui.s.council.midnight
	if ui.page!="wire_letter" or maker not in options: return
	m.start(ui,current,m.next(current),maker)

func body(c) -> String:
	var text: String = OPENING[current]
	var count: int = c.built.count(current)
	text += "\n\n"+GROWTH[current][int(count>=2)+int(count>=4)]
	var groups := []
	var stops := []
	for i in 3:
		var junction := Returns.signer(c.mail.networks[current]>>10,i)
		if junction<0: continue
		groups.append(c.NAMES[i])
		stops.append(c.NAMES[junction])
	if groups:
		text += "\n\n"
		if groups.size()==2 and stops[0]==stops[1]:
			text += "Both parties signed at "+stops[0]+". The folks from "+groups[0]+" lent their pen to the ones from "+groups[1]+"."
		else:
			for i in groups.size(): text += "The "+groups[i]+" party signed at "+stops[i]+"."+(" " if i+1<groups.size() else "")
		text += " They offered to send their tools if the wire goes down."
	elif current==c.mail.delivered.front():
		text += "\n\nOurs was the first office to stay open at night. Even now people come in just to see the light."
	return text

func gold(n: int) -> String:
	return "Gold with 1 key" if n==1 else "Gold with %d keys"%n

func page(ui):
	var c = ui.s.council
	var m = c.midnight
	var n: int = m.visits.size()
	var towns: Array = c.mail.delivered
	ui.sheet.add_theme_constant_override("separation",6)
	ui.label(ui.sheet,"NIGHT POST     /     "+c.NAMES[current].to_upper()+"     •     1887",16,ui.RED,true)
	ui.heading(c.mail.JOBS[current])
	var note = ui.label(ui.sheet,"Dear Stationmaster,\n"+body(c),19,ui.INK,true)
	note.custom_minimum_size.x = 778
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui.label(ui.sheet,"Yours,    "+WRITERS[current],21,ui.GREEN,true).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	options.clear()
	if n>=3 and n<9 and m.available(c) and not ui.s.done&3:
		var watch := n/3
		var used: int = m.borrowed[watch]
		if used>=0:
			ui.copy("This watch’s loan went to "+c.NAMES[m.visits[used]]+".")
		elif m.next(current)<0:
			ui.copy("This lamp is lit. Turn to a town you still need to reach this watch.")
		else:
			var panel := preload("res://wire_panel.gd").new()
			panel.prepare(c,current,n)
			var normal: int = panel.mechanism
			ui.label(ui.sheet,"Next train to "+c.NAMES[current]+"    /    "+m.TOOLS[normal]+"    •    "+gold(panel.par),17,ui.RED,true)
			for maker in 3:
				if not m.offer(c,current,n,maker): continue
				panel.refit(maker)
				options.append(maker)
				var caption: String = "%d    Borrow "%options.size()+c.NAMES[maker]+" "+m.TOOLS[maker].to_lower()+"    •    "+gold(panel.par)
				ui.button(ui.sheet,caption,drive.bind(ui,maker),ui.GREEN).tooltip_text = m.RULES[maker]
			panel.free()
			ui.copy("Borrow to depart now. One loan per watch, spent when you send the message." if options else "No other tools here. Try another letter or take the usual train from Midnight wire.")
	elif n<3:
		ui.copy("On the second and third watches, two works let a town lend its own keys. Spring signers can lend theirs too.")
	var row := HBoxContainer.new()
	ui.sheet.add_child(row)
	if towns.size()>1:
		for d in [-1,1]:
			var town: int = towns[posmod(towns.find(current)+d,towns.size())]
			if d<0 and towns.size()==2: continue
			ui.button(row,("←    " if d<0 else "→    ")+c.NAMES[town],turn.bind(ui,d),ui.INK).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ui.button(row,"Esc    "+("Back to office" if from_booth else "Midnight wire"),back.bind(ui),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL

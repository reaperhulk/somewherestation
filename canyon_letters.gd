extends RefCounted

# Each column of the pigeonhole rack keeps four dated letters. The
# address belongs to the freight car. The return train carries the reply.
const TITLES := ["The bent key","A loaf on a string","The night edition"]
const VOICES := ["Cornet","Guitar","Harmonica"]
const AUTHORS := [["Mr. Bell","Ramón"],["Elena","Dr. Chen"],["The Diaz brothers","Edith"]]
const PACKETS := [
	["A bent key","A brass spring","A tracing","A velvet case"],
	["A yeast crock","A twist of sage","A bread tin","A blue ribbon"],
	["A pencil stub","A tray of type","A mine sketch","A bundle of papers"]
]
const LETTERS := [
	["Ramón, the smallest boy in the band has worn a hollow in this cornet key. His thumb fits it exactly. Can you save the hollow?",
	"Mr. Bell, I took the spring from a broken mantel clock. Give it a try. If he plays too fast, it may be the clock.",
	"Ramón, here’s the boy’s hand on a scrap of paper. He wants you to know he can reach all three keys now.",
	"Mr. Bell, I cut a case to fit the tracing. There’s an inch to spare at the fingertips. Tell him to take his time."],
	["Doctor, feed this starter a spoonful of flour every morning. We’ve kept it alive since the stage still came over the hill.",
	"Elena, try this sage in your next loaf. Our little oven runs hot. We ate the middle and hung the crust outside for the birds.",
	"Doctor, set this second tin under the first. Tie a string to the handle so the night nurse can pull it out without waking the cook.",
	"Elena, your loaf won first prize at our supper. We sent the ribbon down on the lift. We couldn’t spare a slice."],
	["Edith, the men on nights miss the paper. By the time we come up, the day shift has wrapped its lunch in the news.",
	"Brothers, spell out one headline in this tray and pack it tight. Remember the letters go backwards. I’ll do the rest.",
	"Edith, here is our sketch of the new gallery. We got the headline right on the third try. The first two are still good for a laugh.",
	"Brothers, the night edition is yours. I put the jokes on the outside so the cook can still wrap the sandwiches."]
]
var post := preload("res://hill_post.gd").new()
var orders := preload("res://trade_orders.gd").new()
var dates := [[],[],[]]
var selected := -1
var motif := []
const BANK = preload("res://audio/return_bells.wav")
const STRIDE := 16000*4

func restore_call(s, data: Variant):
	if total()>0 and s.integers(data,4,0) and data.max()<4: motif = data.duplicate()

# Four half-second, stereo 16-bit samples. Play the saved call over
# the first, fifth and final bars, where the band returns to G.
func bells(notes: Array, backing := false) -> AudioStreamWAV:
	var bank: AudioStreamWAV = BANK
	var raw := bank.data
	var phrase := PackedByteArray()
	for k in notes: phrase.append_array(raw.slice(k*STRIDE,(k+1)*STRIDE))
	var wav := AudioStreamWAV.new()
	wav.mix_rate = bank.mix_rate
	wav.stereo = true
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	if backing:
		var music := PackedByteArray()
		var rest := PackedByteArray()
		rest.resize(4*STRIDE)
		for bar in 8:
			music.append_array(phrase if bar in [0,4,7] else rest)
		wav.data = music
	else: wav.data = phrase
	return wav

func total() -> int:
	return dates[0].size()+dates[1].size()+dates[2].size()

static func destination(i: int, step: int) -> int:
	return 2*((step+int(i==1))%2)

func key(i: int) -> int:
	return 6-2*destination(i,dates[i].size())

func address(s, i: int, step: int) -> String:
	return PACKETS[i][step]+" to "+s.TOWNS[destination(i,step)]

func ready(s, i: int) -> bool:
	return i in range(3) and dates[i].size()<4 and s.level>=2 and s.stamps[2]>0 and (key(i)==6 or s.level>=3)

func matches(s) -> bool:
	return ready(s,selected) and s.manifest==[key(selected)/3,key(selected)%3]

func packet(s) -> int:
	if not matches(s) or s.district.pledge>=0 or s.album.selected>=0: return -1
	return selected*4+dates[selected].size()

# A sealed bag owns the compartment. A manual run can instead collect
# one compatible pouch on the move, against the fare already recorded.
const EMPTY := "Canyon Mail    •    Red Bluff and Silver Bend"

func pouches(s) -> Array:
	var result := []
	if selected>=0 or s.district.pledge>=0 or s.album.selected>=0: return result
	for i in 3:
		if ready(s,i) and s.manifest==[key(i)/3,key(i)%3]: result.append(i)
	return result

func catch_letter(s, i: int) -> bool:
	if selected>=0 or not ready(s,i) or s.register.entries.is_empty(): return false
	var trip: Dictionary = s.register.entries.front()
	if trip.train!="canyon" or trip.day!=s.day-1 or trip.pair!=[key(i)/3,key(i)%3]: return false
	var line: int = trip.notes.find(EMPTY)
	if line<0: return false
	trip.notes[line] = "Canyon Mail    •    "+address(s,i,dates[i].size())
	dates[i].append(trip.day)
	return true

func recent(s) -> int:
	if s.done&3 or s.register.entries.is_empty() or s.register.entries.front().train!="canyon": return -1
	for i in 3:
		if dates[i] and dates[i].back()==s.day-1: return i
	return -1

func stamp(s) -> String:
	if packet(s)<0: return "Red Bluff and Silver Bend"
	var label := address(s,selected,dates[selected].size())
	dates[selected].append(s.day)
	selected = -1
	return label

func restore(s, raw: Variant, seal: Variant):
	if s.level<2 or not s.stamps[2] or not raw is Array or raw.size()!=3: return
	var used := {}
	for i in 3:
		var column = raw[i]
		if not column is Array or column.size()>4: return
		var previous := 0
		for step in column.size():
			var day = column[step]
			if not day is int or day<=previous or day>=s.day or used.has(day): return
			var town := destination(i,step)
			if town==2 and s.level<3: return
			for row in s.register.entries:
				if row.day!=day: continue
				if row.pair!=[2-town,town] or ("Canyon Mail    •    "+address(s,i,step)) not in row.notes: return
			previous = day
			used[day] = true
	dates = raw.duplicate(true)
	if seal is int and ready(s,seal): selected = seal

func score() -> AudioStreamSynchronized:
	var tune := AudioStreamSynchronized.new()
	var parts := []
	for i in 3:
		if dates[i].size()==4: parts.append(i)
	if parts.is_empty(): return null
	tune.stream_count = parts.size()+int(not motif.is_empty())
	if motif:
		tune.set_sync_stream(parts.size(),bells(motif,true))
		tune.set_sync_stream_volume(parts.size(),linear_to_db(.34))
	for j in parts.size():
		tune.set_sync_stream(j,load("res://audio/letter_%d.ogg"%parts[j]))
		tune.set_sync_stream_volume(j,linear_to_db((.82 if motif else 1.)/sqrt(float(parts.size()))))
	return tune

func watch(game):
	var voices := 0
	for i in 3:
		if dates[i].size()==4: voices |= 1<<i
	if voices: game.play_letters(score(),voices)

func listen(game):
	var tune := score()
	if tune: game.porch_music.begin(game,tune)

func read(ui, i: int):
	ui.canyon_slot = i
	ui.open("canyon_letter")

func seal(ui, i: int):
	selected = i
	ui.game.sync_platform()
	ui.game.store_progress()
	ui.open("canyon_letter")

func book(ui, i: int, watch := false):
	preload("res://planner.gd").reserve_plan(ui,key(i),-1,false)
	if watch: ui.game.platform_view(2)
	else: ui.open("canyon_letter")

func fill(ui):
	ui.game.act(2)
	ui.open("canyon_letter")

func page(ui):
	ui.heading("The mailbag    /    %d of 12"%total())
	if total()==12:
		ui.copy("Edith sets all twelve letters in type on one long strip. It takes three music stands to hold the paper. The players read straight across.")
	else:
		ui.copy("Seal a letter for the Canyon Mail. Book freight to its address and passengers to the other town. Each fourth letter brings a musician to the station.")
	var voices := []
	for i in 3:
		var n: int = dates[i].size()
		if n==4: voices.append(VOICES[i])
		var status: String = VOICES[i] if n==4 else ui.s.TOWNS[destination(i,n)]
		if n==4: status += "    •    "+("Sign hung" if orders.dates[i] else "Sign order")
		if i==selected: status = "Sealed for "+status
		ui.button(ui.sheet,"%s    /    %d of 4    •    %s"%[TITLES[i],n,status],read.bind(ui,i))
	if voices.size():
		ui.label(ui.sheet,"A Letter in Three Hands",20,ui.GREEN,true)
		ui.copy("    •    ".join(voices))
		var player = ui.game.porch_music
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var play = ui.button(row,"Play the letter    /    16 seconds",listen.bind(ui.game),ui.RED)
		play.disabled = player.unavailable(ui.game)
		play.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ui.button(row,"Watch at the depot",watch.bind(ui.game)).disabled = play.disabled
		if ui.game.muted or not player.level: ui.copy("Turn on Sound and Station music to listen.")
		ui.button(ui.sheet,"Stop music",player.silence)
	ui.button(ui.sheet,"Canyon Mail",ui.open.bind("canyon"),ui.INK)

func compose(ui, i: int):
	var g = ui.game
	if g.moving or g.site_work or ui.page!="canyon_letter" or not dates[i]: return
	g.site_work = preload("res://return_call.gd").new()
	g.site_work.begin(g,i)

func drive_reply(ui, i: int):
	var s = ui.s
	if recent(s)!=i or not ready(s,i) or selected>=0 or s.album.selected>=0 or s.district.pledge>=0: return
	preload("res://planner.gd").reserve_plan(ui,key(i),-1,false)
	ui.game.drive()
	if ui.game.driver and ui.game.driver.second_town=="Silver Bend": ui.game.driver.choose(2)

func chapter(ui, i: int):
	var s = ui.s
	var n: int = dates[i].size()
	ui.heading(TITLES[i])
	for step in n:
		if selected==i and step<n-1:
			ui.copy("Day %d    •    %s    /    %s"%[dates[i][step],AUTHORS[i][step%2],PACKETS[i][step]])
		else:
			ui.label(ui.sheet,"Day %d    •    %s    /    %s"%[dates[i][step],AUTHORS[i][step%2],PACKETS[i][step]],17,ui.GREEN,true)
			ui.copy(LETTERS[i][step])
	if n==4:
		ui.copy(VOICES[i]+" now plays in A Letter in Three Hands.")
		var caption := "Visit the sign" if orders.dates[i] else "A sign for "+str(s.bluff_street.OWNERS[orders.LOTS[i]])
		ui.button(ui.sheet,caption+"    /    "+orders.SIGNS[i],ui.open.bind("trade_order"),ui.RED)
	else:
		ui.label(ui.sheet,address(s,i,n),20,ui.GREEN,true)
		ui.copy(LETTERS[i][n])
		if not ready(s,i): ui.copy("Build the Copper Hotel to carry Red Bluff passengers.")
		elif selected!=i:
			if selected>=0: ui.copy("This will put the sealed letter back in its slot.")
			var choices := HBoxContainer.new()
			ui.sheet.add_child(choices)
			ui.button(choices,"Seal the letter",seal.bind(ui,i),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if selected<0 and recent(s)==i and s.album.selected<0 and s.district.pledge<0:
				ui.button(choices,"Drive for the reply    /    Catch mail",drive_reply.bind(ui,i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			if s.album.selected>=0 or s.district.pledge>=0: ui.copy("Finish the photograph or donation first.")
			elif not matches(s):
				if s.done&3: ui.copy("Booking both fares replaces your current tickets.")
				var row := HBoxContainer.new()
				ui.sheet.add_child(row)
				ui.button(row,"Book both fares    /    "+s.TOWNS[key(i)/3]+" passengers",book.bind(ui,i),ui.RED).size_flags_horizontal = Control.SIZE_EXPAND_FILL
				if s.manifest[1]!=destination(i,n):
					ui.button(row,"Book and watch",book.bind(ui,i,true))
			elif s.done!=7: ui.button(ui.sheet,"Fill the tender",fill.bind(ui),ui.RED)
			else: ui.button(ui.sheet,"Send by Canyon Mail    /    +$%d"%s.quote(),ui.game.run_mail,ui.RED)
			ui.button(ui.sheet,"Put the letter back",seal.bind(ui,-1))
	if n:
		var performance := HBoxContainer.new()
		ui.sheet.add_child(performance)
		ui.button(performance,"Edit arrival bells" if motif else "Write an arrival call",compose.bind(ui,i)).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if n==4:
			var concert = ui.button(performance,"Watch at the depot",watch.bind(ui.game),ui.RED)
			concert.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			concert.disabled = ui.game.porch_music.unavailable(ui.game)
	ui.button(ui.sheet,"Mailbag",ui.open.bind("canyon_bag"),ui.INK)

extends RefCounted

# A bit for each town in timetable order. Signed dates distinguish
# through trains from split deliveries, but both earn the same music.
const MIXES := [
	preload("res://audio/town_1.ogg"), preload("res://audio/town_2.ogg"),
	preload("res://audio/town_3.ogg"), preload("res://audio/town_4.ogg"),
	preload("res://audio/town_5.ogg"), preload("res://audio/town_6.ogg"),
	preload("res://audio/town_7.ogg")
]
const NAMES := ["Harmonica","Flute","Hammered strings"]

func voices_on(s, day: int) -> int:
	var mask := 0
	if day<=0: return mask
	for i in 9:
		if absi(s.charter.dates[i])==day: mask |= 1<<(i/3)
	return mask

func departure(s) -> int:
	var mask := voices_on(s,s.day-1)
	if mask and s.stamps.min()==3: return 7
	return mask

func earned(s, mask: int) -> bool:
	if mask not in range(1,8): return false
	if s.stamps.min()==3: return true
	for town in 3:
		if mask==1<<town: return s.stamps[town]>0
	for date in s.charter.dates:
		if date and voices_on(s,absi(date))==mask: return true
	return false

func score(mask: int) -> AudioStreamOggVorbis:
	assert(mask in range(1,8))
	return MIXES[mask-1]

func replay(game, mask: int):
	if not earned(game.service,mask): return
	game.porch_music.begin(game,score(mask),2.)

func page(ui):
	var s = ui.s
	var player = ui.game.porch_music
	var blocked: bool = player.unavailable(ui.game)
	ui.heading("Nine Miles Home")
	ui.copy("Mr. Bell sent each town a part. On a local train, one stamp brings a melody with guitar. Two stamps bring a duet.")
	if blocked:
		ui.copy("The band is still playing." if ui.game.band.playing else "Turn on Sound and Station music in Settings to listen.")
	elif s.stamps.min()==3:
		ui.copy("All nine stamps. The players finally meet at the depot and discover they’ve been practicing the same ending.")
	else:
		ui.copy("To try a duet, send passengers to one town and freight to another. Swap towns next trip. Nine stamps open every arrangement.")
	for i in 3:
		var row := HBoxContainer.new()
		ui.sheet.add_child(row)
		var single := 1<<i
		var pair := 7-single
		var label: String = s.TOWNS[i]+"  /  "+NAMES[i]
		var duet: String = s.TOWNS[(i+1)%3]+" + "+s.TOWNS[(i+2)%3]
		for mask in [single,pair]:
			var button = ui.button(row,label if mask==single else duet,replay.bind(ui.game,mask))
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.disabled = blocked or not earned(s,mask)
	ui.button(ui.sheet,"All three towns    /    %d of 9 stamps"%(s.stamps[0]+s.stamps[1]+s.stamps[2]),replay.bind(ui.game,7),ui.RED).disabled = blocked or not earned(s,7)
	ui.button(ui.sheet,"Stop music",player.silence)
	ui.button(ui.sheet,"Back to the railway    /    Esc",ui.close,ui.INK)

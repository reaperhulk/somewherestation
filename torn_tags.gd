extends RefCounted

# One item per Juniper fare pair. The dog's first sponsor determines
# which tag he finds first. Advance only when the checked train runs.
const ITEMS := ["Seed book","Blue scarf","Song roll","Spectacles"]
const CLUES := [
	"A pupil left her seed book on the bench. The freight half of the tag is gone, but both halves bore the same town stamp.",
	"A blue scarf was wrapped round a case for the clinic. The passenger went to the other town.",
	"A cornet player left a roll of tunes. The freight clerk remembers using a different town stamp on the crate.",
	"A pair of spectacles fell off a case of bandages for the clinic. One town stamp went clean through both halves of the tag."
]
const STORIES := [
	"The pupil has pressed a peach leaf on every blank page. She opens the book and the whole class smells August.",
	"The orchard crew unravels the scarf’s loose end. Inside the hem they find the first row of stitches Inés ever made.",
	"The band plays the tune on the wrapper. Across the water a child answers on a whistle cut from an apple twig.",
	"Dr. Chen puts the glasses on. “Why, I can see every freckle on your nose.” The porter holds still for the count."
]
const ORDER := [0,2,3,1]
var dates := [0,0,0,0]
var checked := -1
var guess := -1

func total() -> int:
	return 4-dates.count(0)

func index(book, step: int) -> int:
	return (book.namesake()+ORDER[step])%4

func next_case(book) -> int:
	return index(book,total()) if book.pieces()==4 and total()<4 else -1

func note(i: int) -> String:
	return "Torn tags    •    "+ITEMS[i]+" returned"

func restore(s, data: Variant):
	var book = s.juniper
	if book.pieces()!=4 or not s.integers(data,5,0): return
	var days: Array = data.slice(0,4)
	if not book.valid_dates(s,days,book.badge.max()): return
	var last: int = book.badge.max()
	var count := 4-days.count(0)
	for step in count:
		var i := index(book,step)
		if days[i]<=last: return
		last = days[i]
		for row in s.register.entries:
			if row.day==last and (row.get("train","")!="halt" or note(i) not in row.notes): return
	if data[4] and (count==4 or data[4]!=index(book,count)+1): return
	dates = days
	checked = data[4]-1

func deliver(s, i: int, notes: Array):
	if i<0 or i!=checked or i!=next_case(s.juniper): return
	dates[i] = s.day
	checked = -1
	guess = -1
	notes.append(note(i))
	if total()==4: notes.append("Juniper Halt    •    Read the porter’s receipt")

func route(s, i: int) -> String:
	var key: int = s.juniper.KEYS[i]
	return s.TOWNS[key/3]+" passengers    /    "+s.TOWNS[key%3]+" freight"

func try_tag(ui, i: int):
	var s = ui.s
	var book = s.juniper
	if book.pieces()!=4 or total()==4: return
	if i!=next_case(book):
		guess = i
		ui.open("tags")
		return
	guess = -1
	checked = i
	if s.parcels.available(s): ticket(ui)
	else: ui.open("tags")
	ui.game.store_progress()

func ticket(ui):
	var s = ui.s
	if checked<0 or not s.parcels.available(s): return
	var key: int = s.juniper.KEYS[checked]
	ui.branch_jobs.choose(ui,{"key":key,"train":"halt","items":[s.juniper.work(checked)],
		"change":s.manifest[0] not in [-1,key/3] or s.manifest[1] not in [-1,key%3],
		"sender":"Juniper Halt","note":"The tag matches. Bring this train round to Juniper. The porter will wait if you take the local."})

func page(ui, previous: String):
	var s = ui.s
	var book = s.juniper
	if previous!="tags": guess = -1
	var dog: String = book.NAMES[book.namesake()]
	ui.sheet.add_theme_constant_override("separation",6)
	ui.heading("Torn tags    /    %d of 4 returned"%total())
	var i := next_case(book)
	if i<0 or ui.page=="tag_book":
		for step in total():
			var item := index(book,step)
			ui.copy("Day %d    /    %s    •    %s"%[dates[item],ITEMS[item],STORIES[item]])
		if total()==4:
			Counterfoil.new(ui,true)
			ui.copy("Four owners sign for their things. The pupils leave one line for %s. He signs it twice, once with each front paw."%dog)
			ui.button(ui.sheet,"See receipt on the back of Rosa’s print",ui.view.bind(ui.game.receipt_view))
			ui.button(ui.sheet,"Visit "+dog,ui.view.bind(ui.game.puppy_view),ui.RED)
		else: ui.button(ui.sheet,"Next tag",ui.open.bind("tags"))
	else:
		ui.copy("%s brings a torn luggage tag from the last coach. Match both halves to a train. A guess never changes your bookings."%dog)
		Counterfoil.new(ui)
		ui.copy(CLUES[i])
		if checked>=0:
			ui.copy("Checked    •    "+route(s,i))
			if s.parcels.available(s): ui.button(ui.sheet,"Preview train",ticket.bind(ui),ui.RED)
			else: ui.copy("Finish the donation or photograph first. The tag will keep.")
		else:
			if guess>=0:
				var anchor := "passenger" if i in [0,2] else "freight"
				var town: String = s.TOWNS[book.KEYS[i]/3 if i in [0,2] else book.KEYS[i]%3]
				ui.copy("Try again. The %s stamp reads %s. Are the two stamps alike?"%[anchor,town])
			for option in 4:
				ui.button(ui.sheet,route(s,option),try_tag.bind(ui,option),ui.RED if guess==option else ui.GREEN)
		if total(): ui.button(ui.sheet,"Read the returns",ui.open.bind("tag_book"))
	ui.button(ui.sheet,"Back to Juniper Halt    ·    Esc",ui.open.bind("halt"),ui.INK)

# These marks only draw while the paper is open. Keep the location
# names in the legend so neither ink color nor the icons are essential.
class Counterfoil extends Control:
	var face: Font
	var signed_copy: bool
	var ribbon: Color

	func _init(ui, receipt := false):
		face = ui.title_font
		signed_copy = receipt
		var book = ui.s.juniper
		ribbon = Color(book.RIBBONS[book.namesake()])
		custom_minimum_size.y = 39 if receipt else 70
		mouse_filter = MOUSE_FILTER_IGNORE
		ui.sheet.add_child(self)

	func _draw():
		if signed_copy:
			draw_string(face,Vector2(0,27),"The porter’s receipt",HORIZONTAL_ALIGNMENT_LEFT,-1,19,Color("1c423c"))
			draw_line(Vector2(240,31),Vector2(size.x,31),Color("aa7b4f"),1.)
			for j in 2:
				draw_set_transform(Vector2(size.x-114+j*61,20-j*3),-.22+j*.46)
				draw_circle(Vector2(0,4),9,ribbon,true,-1,true)
				for k in 4:
					draw_circle(Vector2((k-1.5)*8,absf(k-1.5)*5-14),3.6,ribbon,true,-1,true)
			return
		var w := (size.x-16.)*.5
		for j in 2:
			var ink := Color("204e46") if j==0 else Color("843d23")
			var paper := Color("d4dbb5") if j==0 else Color("efc290")
			draw_set_transform(Vector2(j*(w+16.),2))
			var edge := PackedVector2Array([Vector2(14,0),Vector2(w,0)])
			for k in 12: edge.append(Vector2(w-5*(k%2),k*5+5))
			edge.append_array(PackedVector2Array([Vector2(w,65),Vector2(14,65),Vector2(0,51),Vector2(0,14)]))
			draw_colored_polygon(edge,paper)
			edge.append(edge[0])
			draw_polyline(edge,ink,1.3,true)
			draw_circle(Vector2(18,32),8,ink,true,-1,true)
			draw_circle(Vector2(18,32),5,Color("f8e6bf"),true,-1,true)
			draw_dashed_line(Vector2(36,4),Vector2(36,61),ink,1.,4.)
			draw_string(face,Vector2(50,27),["Cottonwood","Silver Bend"][j],HORIZONTAL_ALIGNMENT_LEFT,-1,19,ink)
			draw_string(get_theme_default_font(),Vector2(50,50),["School and orchard","Band and clinic"][j],HORIZONTAL_ALIGNMENT_LEFT,-1,17,ink)

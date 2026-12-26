extends Control

var mail
var title_font: Font

static func page(ui):
	var c = ui.s.council
	var n: int = 3-c.mail.covers.count(-1)
	ui.heading("The clerk’s envelopes    /    %d of 3"%n)
	ui.copy("Keep one envelope per job. Book a through train from "+c.NAMES[c.outings.sponsor]+", then press K in the cab and match the clue to a town seal.")
	var album = new()
	album.mail = c.mail
	album.title_font = ui.title_font
	album.custom_minimum_size = Vector2(740,342)
	ui.sheet.add_child(album)
	ui.button(ui.sheet,"Esc    Back to autumn mail",ui.open.bind("autumn_mail"),ui.INK)

func _draw():
	var font := ThemeDB.fallback_font
	for i in 3:
		var town: int = mail.covers[i]
		var p := Vector2(0,114*i)
		draw_rect(Rect2(p,Vector2(size.x,108)),Color("263832"))
		draw_string(title_font,p+Vector2(192,32),mail.JOBS[i],0,-1,19,Color("f5cd85"))
		if town<0:
			draw_string(font,p+Vector2(192,69),"Waiting for a postmark",0,-1,17,Color("e4d8ba"))
			continue
		var sheet := p+Vector2(15,12)
		draw_rect(Rect2(sheet,Vector2(158,84)),Color("f9e6b8"))
		for x in [0,158]:
			draw_line(sheet+Vector2(x,0),sheet+Vector2(79,50),Color("ae8059"),2,true)
			draw_line(sheet+Vector2(x,84),sheet+Vector2(65 if x==0 else 93,42),Color("ae8059"),2,true)
		var center := sheet+Vector2(79,50)
		draw_circle(center,19,Color(preload("res://spring_windows.gd").RIBBON[town]))
		draw_circle(center,15,Color("ffdfa0"),false,1.5,true)
		draw_string(title_font,center+Vector2(-16,5),["RB","C","SB"][town],1,32,14,Color("ffecc6"))
		draw_string(font,p+Vector2(192,57),mail.NAMES[town]+"    •    1887",0,-1,16,Color("9cdecb"))
		draw_multiline_string(font,p+Vector2(192,80),preload("res://clerk_window.gd").LETTERS[i][town],0,size.x-208,16,2,Color("fff1cf"))

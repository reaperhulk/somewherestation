extends SceneTree
const Service = preload("res://service.gd")
const SLOT = "user://campaign-test.cfg"

func _init():
	assert(check_fair_flags())
	assert(check_lamp_score())
	assert(check_shadow_play())
	assert(check_little())
	assert(check_branch_jobs())
	assert(check_last_connections())
	assert(check_school_and_band())
	assert(check_players())
	assert(check_mailbag())
	assert(check_hill_post())
	assert(check_dock_chimes())
	assert(check_school_requests())
	assert(check_seed_reel())
	assert(check_exchange())
	assert(check_orchard())
	assert(check_bluff_street())
	var mixed = Service.new()
	assert(mixed.select(0,1) and mixed.select(1,2))
	assert(mixed.quote()==27)
	assert(mixed.dispatch()==0 and mixed.serve(2))
	assert(mixed.dispatch()==27 and mixed.stamps==[0,0,0])
	assert(mixed.improve())
	mixed.funds = 500
	assert(not mixed.improve())
	var s = Service.new()
	for trip in 9:
		var town := trip%3
		assert(s.select(0,(town+1)%3) and s.select(0,town))
		assert(s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.manifest==[town,-1])
		assert(s.select(1,town) and s.serve(2))
		var expected: int = s.quote()
		assert(preload("res://tests/lamp_routes.gd").send(s)==expected and s.done==0)
		assert(s.stamps[town]==1+trip/3)
		s.improve()
	assert(s.level==4 and s.day==10 and not s.celebrated)
	assert(s.charter.dates==[1,4,7,2,5,8,3,6,9])
	assert(s.charter.connections()==0 and s.charter.dedication==10)
	s.celebrated = true
	assert(s.save_game(SLOT,1)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.celebrated and s.stamps==[3,3,3])
	for task in 3:
		assert(s.serve(task))
	assert(s.dispatch()>0 and s.day==11)
	var legacy := ConfigFile.new()
	legacy.set_value("station","service",[6,41,2,5,0])
	assert(legacy.save(SLOT)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==0 and s.stamps==[1,1,1] and s.manifest==[2,-1])
	assert(s.serve(1) and s.dispatch()>0)
	legacy.set_value("station","manifest",[3,-1])
	assert(legacy.save(SLOT)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.day==1)
	assert(check_scales())
	assert(check_spares())
	assert(check_yard())
	assert(check_seats())
	assert(check_connections())
	assert(check_letters())
	check_planner()
	check_tomorrow()
	assert(fair_routes())
	assert(north_row())
	assert(gazette())
	assert(cider())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SLOT))
	assert(exhibitions())
	print("Campaign tests passed")
	quit()

func fair_routes() -> bool:
	var short = Service.new()
	short.level = 4
	short.celebrated = true
	short.fair.loads[0] = 2
	short.funds = 69
	assert(not short.build_venue(0) and short.funds==69)
	short.funds += 1
	assert(short.build_venue(0) and short.funds==0)
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		var s = Service.new()
		s.level = 4
		s.funds = 6
		s.celebrated = true
		s.stamps = [3,3,3]
		assert(not s.build_venue(order[0]))
		for trip in 8:
			var stage := int(trip/2)
			var people: int = order[(stage+2)%3]
			var freight: int = order[stage%3]
			assert(s.select(0,people))
			assert(s.save_game(SLOT,0)==OK)
			var saved = s.fair.pack()
			s = Service.new()
			assert(s.restore(SLOT)==0 and s.fair.pack()==saved)
			assert(s.manifest==[people,-1])
			assert(s.select(1,freight))
			if s.fair.built[2]:
				assert(s.done==7)
			else:
				assert(s.serve(2))
			assert(s.dispatch()>0)
			assert(s.stamps==[3,3,3])
			if stage>0:
				assert(s.fair.guests[people]==1+trip%2)
			if stage<3 and trip%2:
				var before := [s.fare(0,0),s.fare(1,0)]
				assert(s.build_venue(freight))
				assert(not s.build_venue(freight))
				for kind in 2:
					assert(s.fare(kind,0)==before[kind]+(6 if kind==freight else 0))
		assert(s.fair.ready() and s.fair.flags.count()==6)
		s.fair.opened = true
		assert(s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.fair.opened)
		assert(s.select(0,1) and s.select(1,2) and s.dispatch()>0)
		assert(s.fair.guests==[2,2,2] and s.fair.loads==[2,2,2])
	return true

func north_row() -> bool:
	# Start with an existing completed fair and no district key.
	var legacy := ConfigFile.new()
	assert(legacy.load(SLOT)==OK)
	legacy.erase_section_key("station","district")
	assert(legacy.save(SLOT)==OK)
	var s = Service.new()
	assert(s.restore(SLOT)==2 and s.fair.opened)
	assert(s.district.pledge==-1 and s.district.stage==[0,0,0])
	s.funds = 114
	assert(not s.fund(0) and not s.donate(0))
	s.funds = 435
	for site in [2,0,1]:
		assert(s.fund(site) and not s.fund(site))
	assert(s.funds==0 and not s.donate(3))
	assert(s.donate(0) and s.fare(1,0)==0)
	assert(s.donate(1) and s.fare(1,0)>0 and s.fare(0,2)==0)
	assert(s.select(0,1) and s.district.pledge==-1)
	assert(s.dispatch()>0 and s.district.stage==[1,1,1])
	for site in [2,1,0]:
		for step in 2:
			assert(s.donate(site))
			var job: Array = s.district.job(site)
			assert(s.select(1-job[0],0))
			var expected: int = s.fare(1-job[0],0)
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==1 and s.district.pledge==site)
			assert(s.quote()==expected and s.dispatch()==expected)
			assert(s.district.stage[site]==2+step and s.district.pledge==-1)
	for trip in 7:
		assert(s.donate(0) and s.manifest[0]==trip%3)
		assert(s.select(1,2) and s.dispatch()>0)
	assert(s.save_game(SLOT,0)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==0 and s.district.rides==7)
	assert(s.district.stage==[3,3,3])
	return true

func gazette() -> bool:
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	data.erase_section_key("station","editions")
	assert(data.save(SLOT)==OK)
	var s = Service.new()
	assert(s.restore(SLOT)==0 and s.district.stories()==0 and s.district.rides==7)
	assert(s.district.clippings.count()==0)
	assert(not s.district.clippings.send(s.district,0,0))
	assert(not s.donate(1,3))
	assert(s.donate(2,1) and s.manifest[0]==1)
	assert(s.select(1,0) and s.request(1,0)=="Red lanterns")
	assert(s.select(0,1) and s.request(1,0)!="Red lanterns")
	assert(s.dispatch()>0 and s.district.stories()==0)
	assert(s.donate(2,1) and s.select(1,2))
	assert(s.dispatch()>0 and s.district.stories()==0 and s.district.rides==8)
	for town in [1,2,0]:
		for site in [2,0,1]:
			assert(s.donate(site,town))
			var freight: int = s.district.assignment()
			assert(s.select(1,freight) and s.save_game(SLOT,2)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==2 and s.district.pledge==site)
			assert(s.manifest==[town,freight] and s.fare(0,town)==0)
			assert(s.request(1,freight)==s.district.LOADS[site][town])
			var price: int = s.quote()
			assert(price==s.fare(1,freight) and s.dispatch()==price)
			assert(s.district.published(site,town))
			var c = s.district.clippings
			var index: int = town*3+site
			assert(c.count()==s.district.stories()-1)
			for start in 3:
				assert(c.next_story(s.district,start)==index)
			for reader in range(-1,4):
				if reader!=c.OWNER[index]:
					assert(not c.send(s.district,index,reader))
			assert(c.send(s.district,index,c.OWNER[index]))
			assert(not c.send(s.district,index,c.OWNER[index]))
			assert(c.count()==s.district.stories())
			assert(c.next_story(s.district,town)==-1)
		var ordinary: int = 22+(6 if town==(s.day+1)%3 else 0)
		assert(s.fare(1,town)==ordinary+4)
		assert(s.donate(1,town) and s.district.assignment()==-1)
		assert(s.select(1,town) and s.dispatch()==ordinary+4)
	assert(s.save_game(SLOT,1)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.district.stories()==9)
	assert(s.district.clippings.count()==9)
	for bad in [512,-1,true,"9",[],null]:
		s.district.clippings.restore(s.district,bad)
		assert(s.district.clippings.count()==0)
	s.district.clippings.restore(s.district,511)
	assert(not s.mail_open and not s.furnish(0))
	assert(post(s))
	assert(s.restore(SLOT)==1 and s.replies==7 and s.mail_town==0)
	assert(check_workroom())
	assert(rooms(s))
	assert(data.load(SLOT)==OK)
	for bad in [[3,0],[-1,1],[1,8],[false,0],"mail",null]:
		data.set_value("station","mail",bad)
		assert(data.save(SLOT)==OK)
		assert(s.restore(SLOT)==1 and not s.mail_open and s.district.stories()==9)
	assert(data.load(SLOT)==OK)
	for bad in [[7,7,8],[7,7,null],true,[1]]:
		data.set_value("station","editions",bad)
		assert(data.save(SLOT)==OK)
		assert(s.restore(SLOT)==1 and s.district.stories()==0 and s.district.publishing())
		assert(s.district.clippings.count()==0)
	return true

func rooms(s) -> bool:
	s.funds = 169
	assert(not s.furnish(0) and not s.furnish(-1))
	s.funds = 380
	assert(s.furnish(0) and not s.furnish(0) and s.furnish(1) and s.funds==0)
	assert(s.hotel_preview(-1)==-1 and s.hotel_preview(2)==-1 and s.hotel_preview(3)==-1)
	assert(s.donate(1,0) and s.hotel_preview(0)==-1 and s.select(1,1) and s.dispatch()>0)
	assert(s.hotel.rooms==[1,1,0])
	assert(s.select(0,1) and s.select(0,0) and s.select(1,1) and s.dispatch()>0)
	assert(s.hotel.rooms==[2,1,0])
	assert(s.hotel_preview(0)==4 and s.hotel_preview(1)==4 and s.manifest==[-1,-1])
	assert(s.select(1,2) and s.hotel_preview(1)==5 and s.manifest==[-1,2])
	assert(s.select(1,1) and s.save_game(SLOT,1)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==1 and s.hotel.rooms==[2,1,0])
	assert(s.select(0,2) and s.hotel_preview(0)==7 and s.manifest==[2,1])
	assert(s.select(0,1) and s.dispatch()>0 and s.hotel.rooms==[3,2,0])
	assert(s.donate(0,0) and s.select(1,2) and s.dispatch()>0)
	assert(s.hotel.rooms==[3,2,0] and s.hotel.signatures()==0)
	for trip in 2:
		assert(s.select(0,0) and s.select(1,2))
		var fare: int = 22+(5 if s.day%3==0 else 0)+(12 if s.carries_mail(0) else 0)
		assert(s.fare(0,0)==fare+18)
		var price: int = s.quote()
		var funds: int = s.funds
		assert(s.dispatch()==price and s.funds==funds+price)
		assert(s.hotel.rooms==[1,3,0] and s.hotel.stays[0]==trip+1)
		assert(s.hotel.signatures()==1)
		assert(s.select(0,0) and s.select(1,1) and s.dispatch()>0)
		assert(s.select(0,2) and s.select(1,1) and s.dispatch()>0)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [true,[],[[1,2,4],[0,0,0]],[[0,1,1],[1,0,0]],[[1,1,1],[1,-1,1]],[[0,2,3],null]]:
		data.set_value("station","hotel",bad)
		assert(data.save(SLOT)==OK)
		assert(s.restore(SLOT)==1 and s.replies==7 and s.hotel.rooms==[0,0,0])
	return true

func post(s) -> bool:
	s.funds = s.MAIL_COST-1
	assert(not s.open_mail())
	s.funds += 1
	assert(s.open_mail() and not s.open_mail() and s.funds==0)
	assert(s.select(0,0) and s.select(1,2) and s.dispatch()>0)
	assert(s.mail_town==2 and s.replies==0)
	assert(s.donate(0,2) and s.select(1,0) and s.dispatch()>0)
	assert(s.mail_town==2 and s.replies==0)
	assert(s.select(0,2) and s.select(0,0) and s.select(1,1))
	assert(s.dispatch()>0 and s.mail_town==2 and s.replies==0)
	for town in [2,1,0,0]:
		assert(s.select(0,town) and s.save_game(SLOT,1)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==1 and s.carries_mail(town))
		assert(s.fare(0,town)==22+(5 if town==s.day%3 else 0)+12)
		assert(s.select(1,maxi(0,town-1)))
		var quote: int = s.quote()
		var cash: int = s.funds
		assert(s.dispatch()==quote and s.funds==cash+quote and s.replies & (1<<town))
	assert(s.replies_count()==3 and s.save_game(SLOT,1)==OK)
	assert(s.postmarks.mask==1 and check_marks(s))
	return true

func cider() -> bool:
	var legacy := ConfigFile.new()
	assert(legacy.load(SLOT)==OK)
	legacy.erase_section_key("station","recipes")
	assert(legacy.save(SLOT)==OK)
	var s = Service.new()
	assert(s.restore(SLOT)==1 and s.fair.recipes==0)
	assert(not s.fair.wants_recipe(-1))
	# A free outing with freight to the same town may print a story but
	# cannot double as a pair of paying bookings.
	assert(s.donate(0,2) and s.select(1,2))
	assert(s.dispatch()>0 and s.fair.recipes==0)
	assert(s.select(0,0) and s.select(1,0) and s.select(0,1))
	assert(s.dispatch()>0 and s.fair.recipes==0)
	for town in [1,2,0]:
		assert(s.fair.wants_recipe(town))
		assert(s.request(0,town)==s.fair.CIDER[town][1])
		assert(s.request(1,town)==s.fair.CIDER[town][2])
		assert(s.select(0,town) and s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.select(1,town))
		var price: int = s.quote()
		var before: int = s.funds
		assert(s.dispatch()==price and s.funds==before+price)
		assert(not s.fair.wants_recipe(town))
		var mask: int = s.fair.recipes
		assert(s.select(0,town) and s.select(1,town))
		assert(s.dispatch()>0 and s.fair.recipes==mask)
	assert(s.save_game(SLOT,0)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==0 and s.fair.recipes==7)
	assert(legacy.load(SLOT)==OK)
	assert(check_orders(s))
	for bad in [-1,8,"7",true]:
		legacy.set_value("station","recipes",bad)
		assert(legacy.save(SLOT)==OK)
		assert(s.restore(SLOT)==0 and s.fair.recipes==0 and s.fair.opened)
	return true

func exhibitions() -> bool:
	var s = Service.new()
	s.level = 4
	s.stamps.fill(3)
	s.celebrated = true
	s.fair.unpack([[2,2,2],[true,true,true],[2,2,2],true])
	s.district.stage = [3,3,3]
	s.district.rides = 9
	s.district.printed = [7,7,7]
	s.mail_open = true
	s.mail_town = 0
	s.replies = 7
	s.hotel.rooms = [1,1,1]
	s.hotel.stays = [1,1,1]
	s.funds = s.show.COST
	s.done = 4
	assert(not s.open_gallery() and not s.fund_line(0))
	for slot in 3:
		assert(s.plan_photo(slot) and s.album.develop(Image.create(160,90,false,Image.FORMAT_RGB8)))
	s.funds -= 1
	assert(not s.open_gallery())
	s.funds += 1
	assert(s.open_gallery() and s.funds==0)
	assert(s.donate(0,0) and s.select(1,1))
	assert(s.show_bonus(0,1)==0 and s.dispatch()>0 and s.show.leg==0)
	assert(s.select(1,2) and s.select(0,2) and s.dispatch()>0 and s.show.leg==0)
	for visit in 7:
		var route: Array = s.show.ROUTES[visit%6]
		for step in 3:
			var town: int = route[step]
			var next: int = route[(step+1)%3]
			assert(s.select(1,next) and s.select(0,town))
			var value := 20 if step<2 else (75 if visit<6 else 45)
			assert(s.show_bonus(town,next)==value)
			assert(s.save_game(SLOT,2)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==2 and s.show.leg==step and s.show.circuits==visit)
			var cost: int = s.fare(0,town)+s.fare(1,next)+value
			assert(s.dispatch()==cost and s.show.leg==(step+1)%3)
		assert(s.show.mounted()==7 and s.show.different()==mini(visit+1,6))
	assert(check_wire(s))
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [[],[6,1,0,0],[0,0,0,0],[-1,2,0,0],[0,3,1,1],[1,1,5,1],[-1,0,0,1],[false,2,0,0]]:
		data.set_value("station","exhibition",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(not s.show.funded and not s.wire.built() and s.album.count()==3)
	return true

func check_planner():
	for p in 3:
		for f in 3:
			var s = Service.new()
			s.day = 60
			s.level = 4
			s.celebrated = true
			s.fair.unpack([[2,2,2],[true,true,true],[2,2,2],true])
			s.mail_open = true
			s.mail_town = 1
			s.district.stage = [3,3,3]
			s.district.printed = [7,7,7]
			s.hotel.rooms = [s.hotel.VISITING,s.hotel.PACKED,s.hotel.READY]
			s.show.funded = true
			s.show.advance(0,1)
			assert(s.select(0,p) and s.serve(2))
			var price: int = s.pair_quote(p,f)
			assert(not s.book_pair(-1,f) and not s.book_pair(p,3))
			assert(s.manifest==[p,-1] and s.done==5)
			assert(s.book_pair(p,f) and s.quote()==price)
			assert(s.dispatch()==price and s.funds==price)
			assert(s.donate(1,2))
			assert(not s.book_pair(0,f) and s.district.pledge==1)
			assert(s.book_pair(2,f) and s.district.pledge==1)
			assert(s.manifest==[2,f] and s.quote()==s.fare(1,f))

func check_wire(s) -> bool:
	s.funds = 499
	assert(not s.fund_line(0))
	s.funds = 1500
	assert(not s.fund_line(-1) and not s.fund_line(3))
	for i in [1,2,0]:
		assert(s.fund_line(i) and not s.fund_line(i))
	assert(s.funds==0 and not s.wire.tap(0,"-"))
	assert(s.donate(0,1) and s.select(1,0) and s.dispatch()>0)
	assert(s.wire.stage==[1,1,1])
	for i in [2,1,0]:
		assert(s.book_pair(i,i) and s.dispatch()>0)
		assert(s.wire.stage[i]==s.wire.KEY)
		assert(not s.wire.tap(i,""))
		for mark in s.wire.CALL[i]:
			var prefix: String = s.wire.typed[i]
			assert(not s.wire.tap(i,"-" if mark=="." else "."))
			assert(s.wire.typed[i]==prefix and s.wire.tap(i,mark))
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==1)
		assert(s.wire.stage[i]==s.wire.PASSENGER)
		assert(s.book_pair(i,i) and s.wire_bonus(i,i)==0)
		var before: int = s.quote()
		assert(s.dispatch()==before and s.wire.stage[i]==s.wire.LIVE)
		assert(s.wire_bonus(i,i)==24 and s.wire_bonus(i,(i+1)%3)==0)
		assert(s.donate(0,i) and s.wire_bonus(i,i)==0)
		s.district.cancel()
	assert(s.wire.active()==3 and s.save_game(SLOT,2)==OK)
	assert(check_library(s))
	assert(check_almanac())
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [[],[[0,4,8],["","",""]],[[2,2,2],["-...","",""]],[[2,1,4],["","","-"]],[[2,2,2],["-","-",""]]]:
		data.set_value("station","telegraph",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(not s.wire.built() and s.show.finished==63)
	return true

func check_library(s) -> bool:
	s = Service.new()
	assert(not s.fund_library() and not s.library.pack(0))
	assert(s.restore(SLOT)==2 and not s.library.funded)
	s.funds = s.library.COST-1
	assert(not s.fund_library())
	s.funds += 1
	assert(s.fund_library() and s.funds==0 and not s.fund_library())
	assert(s.library.pack(0) and s.library.pack(-1) and not s.library.pack(3))
	assert(s.library.pack(1) and s.book_pair(1,0) and s.dispatch()>0)
	assert(not s.library.pack(1) and s.library.bonus(0)==30)
	assert(s.library.pack(2) and s.book_pair(2,0))
	assert(not s.library.sends(2,0) and s.dispatch()>0)
	assert(s.library.held==[1,-1,-1] and s.library.packed==2)
	assert(s.donate(0,0) and s.select(1,1) and s.dispatch()>0)
	assert(s.library.held==[1,-1,-1] and s.library.packed==2)
	assert(s.book_pair(0,0) and s.library.sends(0,0))
	var price: int = s.quote()
	assert(s.save_game(SLOT,2)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==2 and s.library.packed==2 and s.quote()==price)
	assert(s.dispatch()==price and s.library.held==[2,-1,-1])
	assert(s.library.read_before(0,1) and not s.library.read_before(0,2))
	assert(s.library.pack(1) and s.book_pair(0,2) and s.dispatch()>0)
	assert(s.library.held==[-1,-1,1] and s.library.count()==2)
	assert(s.library.pack(0) and s.book_pair(1,1) and s.dispatch()>0)
	assert(s.library.held==[-1,0,1] and s.library.count()==2)
	assert(s.library.pack(2) and s.book_pair(2,1) and s.dispatch()>0)
	assert(s.library.held==[-1,0,-1] and s.library.packed==2)
	assert(s.book_pair(1,0) and s.dispatch()>0 and s.library.bonus(0)==12)
	assert(s.save_game(SLOT,2)==OK)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [[],[[0,1,1],-1,0],[[0,1,2],1,0],[[0,2,3],-1,0],[[0,1,2],-1,512],[[-1,-1,-1],false,0]]:
		data.set_value("station","library",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(not s.library.funded and s.wire.active()==3)
	return true

# Walk all bindings in every page order. Every offered page must admit a
# complete set and no writer, block or pairing may be spent twice.
func bindings(book) -> int:
	var n: int = book.pages.size()
	if n==9:
		var keys: Array = book.pages.duplicate()
		keys.sort()
		assert(keys==range(9))
		return 1
	var count := 0
	for key in 9:
		var p := key/3
		var f := key%3
		if not book.accepts(p,f):
			continue
		for i in range(n-n%3,n):
			assert(book.pages[i]/3!=p and book.pages[i]%3!=f)
		assert(book.bonus(p,f,1)==(55 if n%3==2 else 28))
		book.pages.append(key)
		count += bindings(book)
		book.pages.pop_back()
	assert(count>0)
	return count

func check_almanac() -> bool:
	var s = Service.new()
	assert(s.restore(SLOT)==2 and not s.fund_almanac())
	s.library.funded = true
	s.library.seen = 511
	s.funds = s.almanac.COST-1
	assert(not s.fund_almanac())
	s.funds += 1
	assert(s.fund_almanac() and s.funds==0 and not s.fund_almanac())
	assert(bindings(s.almanac)==2592)
	assert(s.donate(0,0) and s.select(1,0) and s.print_bonus(0,0)==0)
	assert(s.dispatch()>0 and s.almanac.pages.is_empty())
	assert(s.register.entries[0].charges.Passengers==0)
	for key in [0,4,8,1,5,6,2,3,7]:
		if key==5:
			# After 0/4/8 and 1, key 3 would leave only key 8.
			assert(s.book_pair(1,0) and s.print_bonus(1,0)==0 and s.dispatch()>0)
			assert(s.almanac.pages==[0,4,8,1])
		assert(s.book_pair(key/3,key%3))
		var price: int = s.quote()
		assert(s.print_bonus(key/3,key%3)>0)
		assert(s.save_game(SLOT,2)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==2 and s.quote()==price)
		assert(s.dispatch()==price and s.almanac.pages.back()==key)
	assert(s.almanac.volumes()==3)
	assert(check_garden(s))
	for i in 9:
		var key: int = s.almanac.pages[s.day%9]
		assert(s.print_bonus(key/3,key%3)==18 and s.print_bonus(key/3,(key+1)%3)==0)
		assert(s.book_pair(key/3,key%3) and s.dispatch()>0 and s.almanac.pages.size()==9)
	assert(s.save_game(SLOT,2)==OK)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [false,[1,1],[8,6],[0,4,8,1,3],[0,4,8,4],[0,9],[0,false],range(10)]:
		data.set_value("station","almanac",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(not s.almanac.funded and s.almanac.pages.is_empty() and s.library.seen==511)
	return true

func check_garden(s) -> bool:
	var plot = s.garden
	s.funds = plot.COST-1
	assert(not s.fund_garden())
	s.funds += 1
	assert(s.fund_garden() and s.funds==0 and not s.fund_garden())
	for key in [1,5,6,7,2,3]:
		var seed: int = key/3
		var guest: int = key%3
		var water: int = 3-seed-guest
		assert(plot.can_sow(seed))
		assert(s.book_pair(guest,seed) and s.dispatch()>0 and plot.seed==seed and plot.helper<0)
		assert(s.book_pair(seed,water) and s.dispatch()>0 and plot.helper<0)
		assert(s.book_pair(guest,water) and s.dispatch()>0 and plot.helper==guest)
		assert(s.donate(0,seed) and s.select(1,water) and s.garden_pay(water)==0)
		assert(s.dispatch()>0 and plot.helper==guest and not plot.changed)
		assert(s.garden_pay(guest)==0 and s.garden_pay(water)==36)
		assert(s.book_pair(water,water))
		var before: int = s.quote()
		assert(s.save_game(SLOT,2)==OK)
		var data: Array = plot.pack()
		assert(s.restore(SLOT)==2 and s.garden.pack()==data and s.quote()==before)
		plot = s.garden
		assert(s.dispatch()==before and plot.history.back()==key)
		assert(s.register.entries[0].charges["Platform garden"]==36)
		assert(plot.pots()[seed]==key)
	assert(plot.resting and plot.action(0,0)=="")
	plot.resting = false
	assert(plot.deliver(0,0)!="" and plot.deliver(2,0)!="" and plot.deliver(2,1)!="")
	assert(plot.resting and plot.history.size()==6 and plot.history.back()==2)
	assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2)
	assert(s.garden.pack()==plot.pack())
	assert(check_stars(s))
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [false,[0],[[1,2],-1,-1,false],[[0],-1,-1,false],[[1,1],-1,-1,false],[[],0,0,false],[[],4,-1,false],[[],-1,0,false],[[],-1,-1,true]]:
		data.set_value("station","garden",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(not s.garden.funded and s.almanac.volumes()==3)
	return true

func check_signals(s) -> bool:
	var funds: int = s.funds
	s.funds = 119
	assert(not s.line.commission(s,1))
	s.funds = funds
	for site in [2,0,1]:
		var before: int = s.funds
		assert(s.line.commission(s,site) and s.funds==before-120)
		assert(not s.line.commission(s,0))
		assert(s.line.routes(s.day).size()==2)
		assert(s.book_pair(0,0) and s.dispatch()>0 and s.line.leg==0)
		var towns := []
		for leg in 3:
			var key: int = s.line.routes(s.day).back()
			var p := key/3
			var f := key%3
			assert(p not in towns and p!=f)
			towns.append(p)
			assert(s.line_pay(p,f)==[18,24,110][leg])
			if leg==1:
				assert(s.donate(0,1) and s.line_pay(p,f)==0 and s.select(1,1))
				assert(s.dispatch()>0 and s.line.leg==leg)
			assert(s.book_pair(p,f))
			var amount: int = s.quote()
			assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2)
			assert(s.line.site==site and s.line.leg==leg and key in s.line.routes(s.day))
			assert(s.dispatch()==amount and s.register.entries[0].charges["Signal line"]==[18,24,110][leg])
		assert(s.line.built[site] and not s.line.commission(s,site))
	var visits := []
	for i in 6:
		var key: int = s.line.routes(s.day)[0]
		assert(key not in visits and s.line_pay(key/3,key%3)==32)
		visits.append(key)
		assert(s.book_pair(key/3,key%3) and s.dispatch()>0)
	assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2)
	assert(s.line.count()==3 and s.register.entries[0].charges["Signal line"]==32)
	assert(check_lost(s))
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	var blank := [false,false,false]
	for bad in [false,[],[blank,0,0,1],[blank,-1,2,2],[blank,0,1,0],[blank,4,-1,0],[blank,1,false,1],[[true,false,false],0,-1,0]]:
		data.set_value("station","line",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(s.stars.count()==3 and s.line.site==-1 and s.line.count()==0)
	return true

func check_stars(s) -> bool:
	assert(not s.line.commission(s,0))
	assert(s.stars.chart==-1 and s.observation(1,1)<0)
	s.stars.chart = 0
	assert(s.observation(1,1)==3 and s.observation(0,2)<0)
	assert(s.letters.write(s,3,1))
	assert(s.donate(0,1) and s.select(1,1) and s.observation(1,1)<0)
	assert(s.dispatch()>0 and s.stars.marks==[0,0,0])
	assert(s.letters.draft==7 and not s.letters.dates[3])
	assert(s.book_pair(1,1) and s.dispatch()>0 and s.stars.options(s.day)==[2,4])
	assert(s.letters.dates[3]==1-s.day and s.letters.draft==-1)
	assert(s.book_pair(1,1) and s.dispatch()>0 and s.stars.marks[0]==8)
	for i in [1,0,2]:
		s.stars.chart = i
		while s.stars.marks[i]!=s.stars.full(i):
			var index: int = s.stars.options(s.day).back()
			var key: int = s.stars.ROUTES[i][index]
			assert(s.book_pair(key/3,key%3))
			var cash: int = s.quote()
			var old: Array = s.stars.marks.duplicate()
			assert(s.save_game(SLOT,2)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==2 and s.stars.chart==i and s.stars.marks==old)
			assert(s.dispatch()==cash and s.stars.marks[i]==(old[i]|(1<<index)))
			var complete: bool = s.stars.marks[i]==s.stars.full(i)
			assert(s.register.entries[0].charges["Star club"]==(80 if complete else 22))
		if i!=2: assert(s.stars.options(s.day).is_empty())
	assert(s.stars.count()==3)
	assert(check_signals(s))
	for i in 9:
		var key: int = s.stars.ROUTES[2][s.day%7]
		assert(s.book_pair(key/3,key%3) and s.dispatch()>0)
		assert(s.register.entries[0].charges["Star club"]==22 and s.stars.count()==3)
	assert(s.save_game(SLOT,2)==OK)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [false,[0],[0,[]],[3,[0,0,0]],[0,[128,0,0]],[1,[8,1,0]],[1,[9,4,0]],[2,[0,4,false]]]:
		data.set_value("station","stars",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(s.stars.chart==-1 and s.garden.history.size()==6)
	return true

func check_letters() -> bool:
	for kind in 2:
		var s = Service.new()
		assert(not s.letters.write(s,0,kind))
		for trip in 9:
			var town := trip%3
			assert(s.book_pair(town,town) and s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)>0)
			s.improve()
		s.celebrated = true
		for i in 9:
			var town := i/3
			var other := (town+1)%3
			var p := town if kind==0 else other
			var f := other if kind==0 else town
			var fare: int = s.pair_quote(p,f)
			assert(s.letters.write(s,i,kind) and not s.letters.write(s,i,1-kind))
			assert(s.pair_quote(p,f)==fare and s.letters.rides(s,p,f))
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.letters.draft==i*2+kind and s.letters.count()==i)
			assert(s.book_pair(f,p) and s.serve(2) and s.dispatch()>0)
			assert(s.letters.draft==i*2+kind and not s.letters.dates[i])
			var day: int = s.day
			assert(s.book_pair(p,f) and s.serve(2) and s.dispatch()>0)
			assert(s.letters.dates[i]==(day if kind==0 else -day))
			assert(s.letters.ANSWERS[i][kind] in s.register.entries[0].notes)
			assert(s.letters.draft<0 and not s.letters.write(s,i,kind))
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.charter.caption(s,3*town+2)[1]==s.letters.ANSWERS[i][kind])
		assert(s.letters.count()==9)
		var data := ConfigFile.new()
		assert(data.load(SLOT)==OK)
		for bad in [false,[1],[0,0,0,0,0,0,0,0,0,18],[1,0,0,0,0,0,0,0,0,-1],[10,10,0,0,0,0,0,0,0,-1],[10,0,0,0,0,0,0,0,0,0],[0,0,0,0,0,0,0,0,-s.day,-1]]:
			data.set_value("station","answers",bad)
			assert(data.save(SLOT)==OK and s.restore(SLOT)==1)
			assert(s.stamps==[3,3,3] and not s.letters.count() and s.letters.draft==-1)
	return true

func check_connections() -> bool:
	# Every orientation, request and next booking. Count stamps using
	# independent passenger and freight flags and compare the preview.
	for step in 3:
		for p in 3:
			for f in 3:
				if p==f: continue
				var first = Service.new()
				first.stamps.fill(step)
				assert(first.book_pair(p,f) and first.serve(2))
				var paid: int = first.quote()
				assert(first.dispatch()==paid and first.stamps.count(step)==3)
				assert(first.charter.waiting()==2 and first.charter.route(first,p)==f*3+p)
				assert(first.charter.route(first,f)==f*3+p)
				assert(first.request(0,p)==first.charter.LOCAL[0][p])
				assert(first.request(1,f)==first.charter.LOCAL[1][f])
				assert(first.request(1,p)==first.CARGO[p][step] and first.request(0,f)==first.PEOPLE[f][step])
				assert(first.save_game(SLOT,2)==OK)
				for key in 9:
					var s = Service.new()
					assert(s.restore(SLOT)==2 and s.charter.held==first.charter.held)
					assert(s.charter.freight_day(s,f*3+step)==1)
					var a: int = key/3
					var b: int = key%3
					var forecast: Array = s.charter.awards(s,a,b)
					assert(s.book_pair(a,b) and s.serve(2))
					assert(s.charter.held==first.charter.held)
					var price: int = s.quote()
					assert(s.dispatch()==price and s.register.total(0)==price)
					if a==f:
						assert(s.charter.margin(s,f*3+step)==s.charter.MARGINS[f*3+step][2])
						assert(s.charter.freight_day(s,f*3+step)==1)
					if b==p:
						assert(s.charter.margin(s,p*3+step)==s.charter.MARGINS[p*3+step][1])
						assert(s.charter.freight_day(s,p*3+step)==2)
					if a==b and a!=p and a!=f:
						assert(s.charter.margin(s,a*3+step)==s.charter.MARGINS[a*3+step][0])
						assert(s.charter.freight_day(s,a*3+step)==2)
					for i in 3:
						var people := p==i or a==i
						var goods := f==i or b==i
						assert(forecast.has(s.TOWNS[i])==(people and goods))
						assert(s.stamps[i]==step+int(people and goods))
						assert(s.charter.held[i]==(0 if people==goods else (1 if people else 2)))
	# A rolling three-town circuit can fulfill all nine requests without
	# taking the same passenger and freight route on any one day.
	var line = Service.new()
	for cycle in 3:
		for pair in [[1,2],[2,0],[0,1]]:
			assert(line.book_pair(pair[0],pair[1]) and line.serve(2) and preload("res://tests/lamp_routes.gd").send(line)>0)
			line.improve()
		assert(line.stamps.count(cycle+1)==3 and line.charter.waiting()==0)
	assert(line.level==4 and line.day==10)
	assert(line.charter.dates==[-3,-6,-9,-3,-6,-9,-2,-5,-8])
	assert(line.charter.connections()==9 and line.charter.dedication==10)
	var scenes: Array = line.charter.memories(line)
	assert(scenes[0][1]==line.charter.NIGHT[2][1] and "Connecting train" in scenes[0][0])
	var stories := {}
	for i in 9:
		var town := i/3
		for mode in [-1,0,1]:
			var original_day: int = line.charter.dates[i]
			line.charter.dates[i] = absi(original_day)*mode
			var shot: Array = line.charter.punch_story(line,i)
			assert(line.letters.WRITERS[i] in shot[0])
			assert(("Connecting train" in shot[0])==(mode<0))
			if mode==0:
				assert(shot[1]==line.LETTERS[town][i%3] and "Day" not in shot[0])
			else:
				assert(not stories.has(shot[1]))
				stories[shot[1]] = true
			line.charter.dates[i] = original_day
	assert(stories.size()==18)
	for i in 9:
		var day: int = line.seats.days[i]
		var early: int = line.charter.early_freight[i]
		line.seats.days[i] = 0
		line.charter.early_freight[i] = 0
		var legacy: Array = line.charter.punch_story(line,i)
		assert(legacy[0].ends_with("Connecting train") and legacy[1]==line.charter.PUNCHES[i][1])
		for first in 2:
			line.seats.days[i] = -line.charter.dates[i]-first
			var caption: Array = line.charter.punch_story(line,i)
			assert(caption[0].ends_with(["Freight first","Passengers first"][first]))
			assert(caption[1]==(line.charter.PASSENGERS_FIRST[i] if first else legacy[1]))
			stories[caption[1]] = true
		line.seats.days[i] = day
		line.charter.early_freight[i] = early
	assert(stories.size()==27)
	for variation in 64:
		var picks := [-1,-1,-1]
		for town in 3:
			var choice := (variation>>(2*town))&3
			if choice: picks[town] = 3*town+choice-1
		var program: Array = line.charter.memories(line,picks)
		for scene in 3:
			var index: int = picks[[2,0,1][scene]]
			assert(program[scene]==(scenes[scene] if index<0 else line.charter.punch_story(line,index)))
		assert(program[3]==scenes[3])
	assert(line.save_game(SLOT,2)==OK)
	var copy = Service.new()
	assert(copy.restore(SLOT)==2 and copy.charter.memories(copy)==scenes)
	var tales = copy.charter.tales
	assert(tales.printed==0 and not tales.publish([1,-1,7]))
	var saved_answers: Array = copy.seats.choices.duplicate()
	copy.seats.choices.fill(-1)
	var blank := [-1,-1,-1]
	assert(tales.suggest(copy,blank,26)==26)
	copy.seats.choices[0] = 1
	assert(tales.suggest(copy,blank,26)==0)
	assert(tales.suggest(copy,[1,-1,8],0)==11)
	copy.seats.choices.assign(saved_answers)
	assert(blank==[-1,-1,-1] and tales.printed==0)
	var titles := []
	var endings := []
	for n in 27:
		var trio: Array = tales.guests(n)
		assert(tales.number(trio)==n and trio[0] in range(3) and trio[1] in range(3,6) and trio[2] in range(6,9))
		assert(tales.match_ticket(trio,(n+9)%27)==n)
		var partial := [-1,trio[1],-1]
		var match_id: int = tales.match_ticket(partial,(n+4)%27)
		assert(tales.guests(match_id)[1]==trio[1] and tales.match_ticket(partial,n)==n)
		# Leave just this issue unprinted and test every subset of its stamps.
		var prior: int = tales.printed
		tales.printed = ((1<<27)-1) ^ (1<<n)
		for mask in 8:
			var stamps := [-1,-1,-1]
			for town in 3:
				if mask & (1<<town): stamps[town] = trio[town]
			assert(tales.suggest(copy,stamps,(n+1)%27)==n)
		assert(tales.suggest(copy,[(trio[0]+1)%3,-1,-1],n)==-1)
		tales.printed = prior
		assert(tales.publish(trio) and not tales.publish(trio) and tales.count()==n+1)
		var tale: Array = tales.TALES[n]
		var mask: int = tales.printed
		tales.printed = 0
		assert(tales.related(n)==-1)
		tales.printed = 1<<n
		for remaining in 2:
			var next_issue: int = tales.related(n)
			assert(next_issue>=0 and tales.TALES[next_issue][2]==tale[2])
			assert(tales.publish(tales.guests(next_issue)))
		assert(tales.related(n)==-1 and tales.count()==3)
		tales.printed = mask
		assert(tale[0] not in titles and tale[2] in trio)
		titles.append(tale[0])
		assert(tales.ending(copy,n)=="")
		for answer in 2:
			copy.seats.choices[tale[2]] = answer
			var last: String = tales.ending(copy,n)
			assert(last.length()>25 and last not in endings)
			endings.append(last)
		copy.seats.choices[tale[2]] = -1
	assert(tales.suggest(copy,blank,0)==-1)
	assert(tales.next(26,true)==0 and tales.next(0,false)==-1)
	assert(tales.inscription(copy)=="")
	var notes := []
	for writer in 9:
		var issues: Array = tales.issues(writer)
		assert(issues.size()==3 and tales.postscript(copy,writer)=="")
		for answer in 2:
			copy.seats.choices[writer] = answer
			var note: String = tales.postscript(copy,writer)
			assert(note.length()>60 and note not in notes)
			notes.append(note)
			for issue in issues:
				assert(tales.TALES[issue][2]==writer)
				tales.printed ^= 1<<issue
				assert(tales.postscript(copy,writer)=="")
				tales.printed |= 1<<issue
		copy.seats.choices[writer] = -1
	copy.seats.choices.fill(0)
	assert(tales.inscription(copy).contains("ticket"))
	copy.seats.choices[2] = 1
	assert(tales.inscription(copy).contains("timetables"))
	copy.seats.choices.fill(-1)
	assert(copy.save_game(SLOT,2)==OK and copy.restore(SLOT)==2)
	assert(copy.charter.tales.count()==27 and copy.charter.memories(copy)==scenes)
	for bad in [-1,1<<27,"7",false]:
		line.charter.tales.restore(line,bad)
		assert(line.charter.tales.printed==0)
	assert(copy.charter.dates==line.charter.dates and copy.charter.dedication==10)
	assert(copy.charter.early_freight==[2,5,8,0,0,0,1,4,7])
	var archive := ConfigFile.new()
	assert(archive.load(SLOT)==OK)
	archive.erase_section_key("station","early_freight")
	assert(archive.save(SLOT)==OK and copy.restore(SLOT)==2)
	assert(copy.charter.freight_day(copy,0)==0 and copy.charter.freight_day(copy,3)==3)
	assert(copy.charter.margin(copy,0)==line.charter.margin(line,0))
	for bad in [false,[1],["2",5,8,0,0,0,1,4,7],[3,2,6,1,1,1,2,9,10]]:
		archive.set_value("station","early_freight",bad)
		assert(archive.save(SLOT)==OK and copy.restore(SLOT)==2)
		assert(copy.charter.early_freight.count(0)==9 and copy.charter.dates==line.charter.dates)
	for bad in [false,[0],["1",0,0,0,0,0,0,0,0,10],[10,0,0,0,0,0,0,0,0,10],[3,2,0,0,0,0,0,0,0,10],[1,2,3,0,0,0,0,0,0,2]]:
		var broken := ConfigFile.new()
		assert(broken.load(SLOT)==OK)
		broken.set_value("station","charter_dates",bad)
		assert(broken.save(SLOT)==OK and copy.restore(SLOT)==2)
		assert(copy.charter.dates.count(0)==9 and copy.charter.dedication==0 and copy.level==4)
	var partial = Service.new()
	partial.stamps.fill(2)
	assert(partial.book_pair(2,1) and partial.serve(2) and partial.dispatch()>0)
	assert(partial.save_game(SLOT,2)==OK)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [false,[],[1,0,3],[1,true,2],[-1,0,0],[1,0,2,1]]:
		data.set_value("station","connections",bad)
		assert(data.save(SLOT)==OK and line.restore(SLOT)==2 and line.charter.waiting()==0)
	data.set_value("station","stamps",[3,2,2])
	data.set_value("station","connections",[1,0,0])
	assert(data.save(SLOT)==OK and line.restore(SLOT)==2 and line.charter.waiting()==0)
	assert(line.book_pair(0,0) and line.serve(2) and line.dispatch()>0 and line.stamps[0]==3)
	return true

func check_lost(s) -> bool:
	var overlap := false
	for i in 6:
		if s.lost.witness<0:
			var trip: int = s.line.routes(s.day)[0]
			assert(s.book_pair(trip/3,trip%3) and s.dispatch()>0)
		var p: int = s.lost.witness
		var f: int = s.lost.OWNERS[i]
		assert(p in range(3) and not s.lost.matched and s.lost.returned==i)
		for wrong in [(f+1)%3,(f+2)%3]:
			assert(not s.lost.identify(wrong))
		assert(s.return_pay(p,f)==0 and s.lost.identify(f) and not s.lost.identify(f))
		assert(s.donate(0,p) and s.select(1,f) and not s.return_pay(p,f))
		assert(s.dispatch()>0 and s.lost.matched)
		assert(s.book_pair((p+1)%3,f) and s.dispatch()>0 and s.lost.witness==p)
		if p!=f and not overlap:
			for wait in 6:
				if s.line_pay(p,f)>0:
					overlap = true
					break
				assert(s.book_pair((p+1)%3,p) and s.dispatch()>0)
		assert(s.book_pair(p,f))
		var amount: int = s.quote()
		var reward: int = s.lost.reward()
		var inspection: int = s.line_pay(p,f)
		assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2 and s.return_pay(p,f)==reward)
		assert(s.dispatch()==amount and s.register.total(0)==amount)
		var entry = s.register.entries[0]
		assert(entry.charges["Lost and found"]==(120 if i==5 else 48))
		assert(entry.charges.get("Signal line",0)==inspection)
		assert(s.lost.returned==i+1 and s.lost.witness==-1 and not s.lost.matched)
		assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2 and s.lost.returned==i+1)
	assert(overlap)
	assert(check_quilts(s))
	var route: int = s.line.routes(s.day)[0]
	assert(s.line_pay(route/3,route%3)==40)
	assert(s.book_pair(route/3,route%3) and s.dispatch()>0 and s.lost.witness<0)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [false,[],[7,-1,false],[3,3,false],[6,1,false],[1,-1,true],[0,0,1]]:
		data.set_value("station","lost",bad)
		assert(data.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(s.line.count()==3 and not s.lost.returned and s.lost.witness<0)
	return true

func check_quilts(s) -> bool:
	assert(s.save_game(SLOT,2)==OK)
	var work := SLOT+".quilts"
	assert(s.restore(SLOT)==2 and s.quilt.given==0 and s.quilt.turns.is_empty())
	var cash: int = s.funds
	s.funds = 179
	assert(not s.quilt.start(s))
	s.funds = cash
	for town in 3:
		assert(s.quilt.given==town)
		cash = s.funds
		assert(s.quilt.start(s) and not s.quilt.start(s) and s.funds==cash-180)
		assert(s.donate(0,0) and s.book_pair(0,1) and s.dispatch()>0 and s.quilt.count()==0)
		for key in [7,7,0,3,8,4,2,1,6,5]:
			var count: int = s.quilt.count()
			assert(s.book_pair(key/3,key%3) and s.dispatch()>0)
			assert(s.quilt.count()==count+int(count!=1 or key!=7))
			var before: Array = s.quilt.turns.duplicate()
			assert(s.save_game(work,2)==OK and s.restore(work)==2)
			assert(s.quilt.turns==before and s.quilt.given==town)
		assert(not s.quilt.ready())
		for i in 9:
			for turn in 4:
				if s.quilt.edges(i)==s.quilt.PATTERNS[town][i]: break
				s.quilt.rotate(i)
		assert(s.quilt.ready() and s.quilt.trail().size()==9)
		s.quilt.rotate(4)
		assert(not s.quilt.ready())
		for j in 3: s.quilt.rotate(4)
		assert(s.donate(0,town) and s.book_pair(town,town) and s.dispatch()>0)
		assert(s.quilt.ready() and s.quilt.given==town)
		assert(s.book_pair(town,town))
		var amount: int = s.quote()
		assert(s.save_game(work,2)==OK and s.restore(work)==2 and s.quilt.ready())
		assert(s.dispatch()==amount and s.register.entries[0].charges["Valley quilt"]==360)
		assert(s.save_game(work,2)==OK and s.restore(work)==2 and s.quilt.given==town+1)
		assert(s.wire_bonus(town,town)==36 and s.quilt.turns.is_empty())
	assert(not s.quilt.start(s))
	assert(check_glass(s,work+".glass"))
	var cfg := ConfigFile.new()
	assert(cfg.load(work)==OK)
	for invalid in [false,[4,[]],[-1,[]],[0,[1,0,2]],[0,[1,1,1,1,1,1,1,1,4]],[0,[true,0,0,0,0,0,0,0,0]]]:
		cfg.set_value("station","quilt",invalid)
		assert(cfg.save(work)==OK and s.restore(work)==2)
		assert(s.lost.returned==6 and s.quilt.turns.is_empty() and s.quilt.given==0)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(work))
	assert(s.restore(SLOT)==2)
	return true

func check_supper() -> bool:
	var endings := {}
	for first in 3:
		for last in 3:
			var route := [first]
			for town in 3:
				for j in 3-int(town==first)-int(town==last):
					route.append(town)
			route.append(last)
			var s = Service.new()
			for town in route:
				assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
			s.charter.tiles = 511
			s.seats.choices.fill(0)
			for a in 2:
				for b in 2:
					s.seats.choices[first*3] = a
					s.seats.choices[last*3+2] = b
					var line: String = s.charter.day_off(s)[3][1]
					assert(s.charter.TAKE_KEY[first][a] in line and s.charter.SEND_HOME[last][b] in line)
					assert(line.length()<98 and not endings.has(line))
					endings[line] = true
			s.seats.days[4] = 0
			assert("Nine hands" in s.charter.day_off(s)[3][1])
	# Silver Bend earns both the first and last stamp. Red Bluff
	# boards the first and last passengers while its freight travels separately.
	var split = Service.new()
	for pair in [[0,1],[2,2],[1,0],[0,0],[1,1],[2,2],[2,0],[1,1],[0,1],[1,2]]:
		assert(split.book_pair(pair[0],pair[1]) and split.serve(2) and split.dispatch()>0)
	assert(split.seats.days[0]==1 and split.seats.days[2]==9)
	assert(abs(split.charter.dates[6])==2 and abs(split.charter.dates[8])==10)
	split.seats.choices.fill(1)
	assert(split.charter.supper(split)==split.charter.TAKE_KEY[0][1]+" "+split.charter.SEND_HOME[0][1])
	return endings.size()==36

func check_sketchbook():
	var empty = Service.new()
	assert(not empty.sketchbook.pack(empty,0))
	for pick in 2:
		for first in 3:
			for step in [1,2]:
				var s = Service.new()
				for i in 9:
					assert(s.book_pair(i/3,i/3) and s.serve(2) and s.dispatch()>0)
					assert(s.tags.choose(s,i,pick))
				var book = s.sketchbook
				for bad in [[1,1],[-1,2,2],[2,3],[-1,"x"],[1.2],[-2],false]:
					book.restore(s,bad)
					assert(book.pages.is_empty() and book.packed==-1)
				for row in 3:
					var town: int = (first+step*row)%3
					assert(book.pack(s,town))
					assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
					assert(book.packed==town and book.pages.size()==row)
					assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
					book = s.sketchbook
					assert(book.packed==town and book.pages.size()==row)
					var freight := (town+1+pick)%3
					assert(book.route(s,town)==town*3+freight)
					assert(s.book_pair(town,freight) and s.serve(2))
					var fare: int = s.quote()
					assert(s.dispatch()==fare and book.pages[row]==town)
					assert(book.packed==-1 and not book.pack(s,town))
					assert("Sketchbook" in str(s.register.entries[0].notes))
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
				assert(s.sketchbook.pages==book.pages)

func check_shadow_play() -> bool:
	for mask in 8:
		var s = Service.new()
		for k in [1,3]:
			assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
		var show = s.register.theatre
		assert(show.invitation==2 and not show.started and show.job(s,0,1)=="")
		show.started = true
		var wanted := [mask&1,(mask>>1)&1,mask>>2]
		for leg in 6:
			var key: int = show.route(leg/2,wanted[leg/2],leg%2==1)
			var p := key/3
			var f := key%3
			s.district.pledge = 0
			assert(show.job(s,p,f)=="")
			s.district.pledge = -1
			assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
			assert(show.dates.size()==leg)
			var job: String = show.job(s,p,f)
			assert(job!="" and show.job(s,f,p)=="")
			var forecast = s.next_day(key)
			assert(forecast.register.theatre.dates.size()==leg+1 and show.dates.size()==leg)
			if leg%2==0: assert(forecast.register.theatre.job(forecast,f,p).begins_with("Bring back"))
			assert(s.book_pair(p,f) and s.serve(2))
			var fare: int = s.quote()
			assert(s.dispatch()==fare and job in s.register.entries[0].errands)
			assert("Shadow play" in str(s.register.entries[0].notes))
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==1)
			show = s.register.theatre
			assert(show.invitation==2 and show.dates.size()==leg+1 and show.dates.back()==s.day-1)
			assert(show.choices==wanted.slice(0,leg/2+1))
		assert(show.job(s,0,1)=="" and show.job(s,1,0)=="")
		var score := preload("res://shadow_stage.gd").score(show.choices)
		assert(score.stream_count==3)
		for i in 3:
			var stem := score.get_sync_stream(i)
			var voice: String = [["orchard","canyon"],["owl","rabbit"],["rain","wind"]][i][wanted[i]]
			assert(stem.resource_path=="res://audio/shadow_"+voice+".ogg")
			assert(absf(stem.get_length()-18.)<.01 and not stem.loop)
		show.restore(show.pack().slice(0,4),s.day,[])
		assert(show.bills=={mask:show.dates.back()} and show.on_stage()==wanted)
		if mask==0:
			for part in [0,1,0,2,0,1,0]:
				var original: int = show.current
				show.part_order = part
				for leg in 2:
					var k: int = show.order_route()
					var job: String = show.job(s,k/3,k%3)
					assert(job.begins_with("Bring back" if leg else "Send for"))
					s.district.pledge = 1
					assert(show.job(s,k/3,k%3)=="")
					s.district.pledge = -1
					var next = s.next_day(k).register.theatre
					assert(next.current==(original if not leg else original^(1<<part)))
					assert(show.current==original and show.bills.size()==next.bills.size()-leg)
					assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
					assert(job in s.register.entries[0].errands and show.bills==next.bills)
					assert(s.save_game(SLOT,1)==OK)
					s = Service.new()
					assert(s.restore(SLOT)==1)
					show = s.register.theatre
					assert(show.pack()==next.pack() and show.choices==wanted)
			assert(show.bills.size()==8 and show.part_order==-1)
			var bad: Array = show.pack().duplicate(true)
			bad[4][1] = show.dates.back()
			show.restore(bad,s.day,[])
			assert(show.bills.size()==1 and show.current==0)
		for broken in [[2,true,[3,3],[0]],[2,true,[4],[3]],[2,true,[3],[]],[2,false,[3],[0]],[2,true,[s.day],[1]]]:
			show.restore(broken,s.day,[])
			assert(not show.invitation and not show.started and show.choices.is_empty())
		show.restore([],s.day,[{"day":6,"errands":["a","b"]}])
		assert(show.invitation==6 and not show.started)
	return true

func check_errands():
	var board = preload("res://errand_trains.gd").new()
	var s = Service.new()
	assert(board.ranked(s).is_empty())
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0)
	var connections: Array = board.ranked(s)
	assert(connections.size()==5 and connections[0].key==3)
	assert(connections[0].jobs==["Red Bluff stamp","Cottonwood stamp"])
	assert(board.options(connections)=={"Red Bluff stamp":3,"Cottonwood stamp":3})
	board.wanted = ["Red Bluff stamp"]
	assert(board.options(connections)=={"Cottonwood stamp":1})
	board.wanted.append("Cottonwood stamp")
	assert(board.matching(connections)==[connections[0]])
	assert(board.options(connections).is_empty())
	board.wanted.clear()
	assert(s.book_pair(2,0) and board.ranked(s)[0].key==6)
	board.order = board.JOBS
	var by_jobs: Array = board.results(s,board.ranked(s))
	assert(by_jobs[0].key==3 and by_jobs[1].key==6)
	board.order = board.FARE
	var by_fare: Array = board.results(s,board.ranked(s))
	assert(by_fare.size()==5)
	for i in by_fare.size():
		var route = by_fare[i]
		assert(route.fare==s.pair_quote(route.key/3,route.key%3))
		if i: assert(by_fare[i-1].fare>=route.fare)
	board.order = board.BOOKED
	assert(s.manifest==[2,0] and s.day==2)
	s = Service.new()
	s.stamps.fill(3)
	s.tags.choices.fill(0)
	s.celebrated = true
	s.library.funded = true
	assert(s.library.pack(0) and s.letters.write(s,0,0) and s.sketchbook.pack(s,0))
	var shared: Array = board.ranked(s)
	assert(shared.size()==9 and shared[0].key==1 and shared[0].jobs.size()==3)
	for job in shared[0].jobs:
		board.wanted = [job]
		var counts: Dictionary = board.options(shared)
		for other in counts:
			board.wanted = [job,other]
			var matches: Array = board.matching(shared)
			assert(matches.size()==counts[other] and matches[0]==shared[0])
			assert(matches.all(func(row): return job in row.jobs and other in row.jobs))
	board.wanted.clear()
	var exclusive := [{"jobs":["one","two"]},{"jobs":["two","three"]}]
	board.wanted = ["one"]
	assert(board.options(exclusive)=={"two":1})
	board.wanted.append("three")
	assert(board.matching(exclusive).is_empty())
	board.wanted.clear()
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0)
	assert(s.register.entries[0].errands==shared[0].jobs)
	var restored = Service.new()
	assert(s.save_game(SLOT,1)==OK and restored.restore(SLOT)==1)
	assert(restored.register.entries[0].errands==shared[0].jobs)
	assert(s.sketchbook.pages==[0] and s.library.held[1]==0 and s.letters.draft==-1)
	assert(board.ranked(s).is_empty())
	assert(s.sketchbook.pack(s,1))
	s.district.pledge = 0
	assert(board.ranked(s).is_empty())

const HomeNote = preload("res://home_note.gd")

func check_tags():
	check_errands()
	check_sketchbook()
	var complete = Service.new()
	complete.stamps.fill(3)
	assert(not complete.tags.finished(complete))
	var notes := {}
	for i in 9:
		assert(HomeNote.message(complete,i)=="")
		assert(HomeNote.journey(complete,i)=="From the archives")
		for seat in 2:
			complete.seats.choices[i] = seat
			for mark in 2:
				complete.tags.choices[i] = mark
				var note := HomeNote.message(complete,i)
				assert(note.length()>60 and not notes.has(note))
				notes[note] = true
	assert(notes.size()==36 and HomeNote.total(complete)==9)
	assert("timetable" in HomeNote.binding(complete))
	for last in 3:
		complete.charter.dates = [1,2,3,4,5,6,7,8,9]
		complete.charter.dates[last*3+2] = -10
		assert(["Edith","Inés","Dr. Chen"][last] in HomeNote.binding(complete))
		complete.charter.dates[((last+1)%3)*3+2] = -10
		assert("two ribbons" in HomeNote.binding(complete))
	var stories := {}
	for mask in 512:
		for i in 9: complete.tags.choices[i] = (mask>>i)&1
		assert(complete.tags.finished(complete))
		var story := ""
		for town in 3: story += complete.tags.round_story(town)
		assert(not stories.has(story))
		stories[story] = true
	var s = Service.new()
	assert(s.book_pair(1,2) and s.serve(2) and s.dispatch()>0)
	assert(s.tags.aboard==6 and not s.tags.available(s,3))
	s.tags.restore(s,[0,1,0,1,0,1,2,1,"bad"])
	assert(s.tags.choices.count(-1)==9)
	assert(s.tags.choose(s,6,1) and s.save_game(SLOT,1)==OK)
	assert(s.restore(SLOT)==1 and s.tags.choices[6]==1 and s.tags.aboard==-1)
	assert(s.book_pair(1,2) and s.serve(2) and s.dispatch()>0)
	assert(s.tags.aboard==-1 and s.stamps==[0,0,0])
	assert(s.book_pair(2,1) and s.serve(2) and s.dispatch()>0)
	assert(s.tags.aboard==3 and s.tags.choices[6]==1 and s.stamps==[0,1,1])
	assert(not HomeNote.ready(s,6) and s.seats.choose(s,6,0))
	assert(s.seats.choose(s,3,1) and not HomeNote.ready(s,3) and s.tags.choose(s,3,0))
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	assert(HomeNote.journey(s,6)=="Freight on Day 1    •    Coach on Day 3")
	assert(HomeNote.journey(s,3)=="Coach on Day 1    •    Freight on Day 3")
	assert(HomeNote.message(s,6)==HomeNote.NOTES[6][1])
	assert(HomeNote.message(s,3)==HomeNote.NOTES[3][2])

func check_seats() -> bool:
	check_tags()
	assert(check_supper())
	var test = Service.new()
	var versions := {}
	test.charter.tiles = 511
	assert(test.charter.day_off(test).is_empty())
	for mask in 512:
		for i in 9:
			test.seats.choices[i] = (mask>>i)&1
		var story: Array = test.charter.day_off(test)
		assert(story.size()==4 and not versions.has(story))
		versions[story] = true
		for i in 9:
			assert(test.charter.RELIEF[i][test.seats.choices[i]] in story[i/3][1])
	for pick in 2:
		var s = Service.new()
		s.town_lamps = false # Replay the pre-lamp local charter.
		for i in 9:
			var town := i/3
			assert(not s.seats.choose(s,i,pick))
			assert(s.book_pair(town,town) and s.serve(2))
			var fare: int = s.quote()
			var cash: int = s.funds
			assert(s.dispatch()==fare and s.seats.aboard==i)
			assert(s.tags.aboard==i and s.tags.choose(s,i,pick) and not s.tags.choose(s,i,1-pick))
			assert(s.tags.TAGS[i][3+pick].length()>30)
			assert(s.seats.choose(s,i,pick) and not s.seats.choose(s,i,1-pick))
			assert("freight van" in s.seats.baggage(s,i))
			assert(HomeNote.journey(s,i)=="On the same train    /    Day %d"%(i+1))
			assert(s.funds==cash+fare and s.seats.days[i]==s.day-1)
			assert(s.charter.caption(s,town*3+2)[1]==s.seats.STORIES[i][2][pick])
		assert(s.save_game(SLOT,2)==OK)
		var copy = Service.new()
		assert(copy.restore(SLOT)==2 and copy.seats.choices==s.seats.choices and copy.seats.days==s.seats.days)
		assert(copy.tags.choices==s.tags.choices and copy.tags.choices.count(pick)==9)
		assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0 and s.seats.aboard==-1)
		copy.funds = 250
		for upgrade in 4:
			assert(copy.improve())
		assert(copy.charter.tiles==0)
		for damaged_mask in [-1,512,"bad",2.5]:
			copy.charter.restore_tiles(copy,damaged_mask)
			assert(copy.charter.tiles==0)
		var original: Array = copy.charter.memories(copy)
		assert(not s.charter.invite(s,0) and not copy.charter.invite(copy,9))
		for i in 9:
			assert(copy.charter.day_off(copy).is_empty())
			assert(copy.charter.invite(copy,i))
			assert(copy.charter.set_tile() and not copy.charter.set_tile())
			var scenes: Array = copy.charter.memories(copy)
			assert(scenes.slice(0,3)==original.slice(0,3))
			assert(copy.letters.WRITERS[i] in scenes[3][0] and scenes[3][1]==copy.charter.FIRST_LIGHT[i][pick])
			assert(copy.save_game(SLOT,2)==OK and copy.restore(SLOT)==2)
			assert(copy.charter.lamp_guest==i and copy.charter.memories(copy)==scenes)
			assert(copy.charter.tiles==(1<<(i+1))-1 and copy.charter.tile_count()==i+1)
		var holiday: Array = copy.charter.day_off(copy)
		assert(holiday[3][1]==copy.charter.TAKE_KEY[0][pick]+" "+copy.charter.SEND_HOME[2][pick])
		assert(copy.save_game(SLOT,2)==OK and copy.restore(SLOT)==2)
		assert(copy.charter.day_off(copy)==holiday)
		assert(copy.charter.invite(copy,-1) and copy.charter.memories(copy)==original)
		assert(not copy.charter.set_tile())
		copy.celebrated = true
		assert(not copy.seats.reunion(copy,1,-1))
		copy.district.pledge = 1
		assert(not copy.seats.reunion(copy,1,0))
		copy.district.pledge = -1
		for i in 9:
			assert(copy.book_pair(i/3,i%3) and copy.serve(2))
			var fare: int = copy.quote()
			var day: int = copy.day
			assert(copy.seats.reunion(copy,i/3,i%3))
			assert(copy.dispatch()==fare and copy.seats.aboard==i)
			assert(copy.seats.reunited[i]==day and not copy.seats.reunion(copy,i/3,i%3))
			assert(copy.letters.WRITERS[i] in copy.register.entries[0].notes[0])
			assert(copy.register.total(0)==fare and copy.register.valid(copy.register.entries[0],copy.day))
			assert(copy.seats.REUNIONS[i][1]!=copy.seats.REUNIONS[i][2])
		assert(copy.save_game(SLOT,2)==OK)
		assert(check_porter(copy,pick))
		assert(s.restore(SLOT)==2 and s.seats.reunited==copy.seats.reunited and s.seats.aboard==-1)
		assert(s.book_pair(2,1) and s.serve(2) and s.dispatch()>0 and s.seats.aboard==-1)
		assert(check_introductions(s))
		var old := ConfigFile.new()
		assert(old.load(SLOT)==OK)
		old.set_value("station","reunions",[10,10,9,4,-1,18.0,19,"bad",17])
		assert(old.save(SLOT)==OK and s.restore(SLOT)==2)
		assert(s.seats.reunited==[10,0,0,0,0,0,0,0,17])
		old.erase_section_key("station","reunions")
		assert(old.save(SLOT)==OK and s.restore(SLOT)==2 and s.seats.reunited.count(0)==9)
		assert(s.seats.reunion(s,0,0))
	var line = Service.new()
	assert(line.book_pair(0,1) and line.serve(2) and line.dispatch()>0)
	assert(line.seats.choose(line,0,1) and not line.seats.available(line,3))
	assert(line.book_pair(0,1) and line.serve(2) and line.dispatch()>0 and line.seats.aboard==-1)
	assert(line.save_game(SLOT,1)==OK)
	var resumed = Service.new()
	assert(resumed.restore(SLOT)==1 and resumed.seats.choices[0]==1)
	assert(resumed.book_pair(1,0) and resumed.serve(2) and resumed.dispatch()>0)
	assert(resumed.seats.days[0]==1 and resumed.seats.days[3]==3)
	assert(resumed.keepsakes.route(resumed,0)/3==1 and resumed.keepsakes.route(resumed,6)/3==0)
	assert(resumed.letters.write(resumed,0,0))
	assert(resumed.book_pair(0,0) and resumed.serve(2) and resumed.dispatch()>0)
	assert(resumed.charter.caption(resumed,2)[1]==resumed.letters.outcome(0))
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	var damaged: Array = data.get_value("station","seats")
	damaged[0] = 50
	damaged[3] = "invalid"
	damaged[10] = 1
	data.set_value("station","seats",damaged)
	assert(data.save(SLOT)==OK)
	var repaired = Service.new()
	assert(repaired.restore(SLOT)==1 and repaired.seats.choices.count(-1)==9)
	data.erase_section_key("station","seats")
	assert(data.save(SLOT)==OK and repaired.restore(SLOT)==1)
	assert(repaired.seats.choose(repaired,0,0) and "archives" in repaired.seats.baggage(repaired,0))
	return true

func check_scales() -> bool:
	var s = Service.new()
	var scales = s.scales
	assert(scales.next(s)==-1 and not scales.move(s,0,1))
	assert(s.book_pair(0,1) and s.serve(2) and s.dispatch()>0)
	assert(scales.next(s)==-1 and s.improve())
	assert(scales.next(s)==3 and not scales.available(s,0))
	assert(not scales.move(s,3,-1) and not scales.move(s,3,4))
	assert(scales.move(s,3,1) and scales.move(s,3,2) and scales.count()==1)
	assert(not scales.move(s,3,1) and scales.next(s,-1,true)==-1)
	assert(s.save_game(SLOT,1)==OK)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	data.set_value("station","scales",[5,0,0,5,false,0,-1,0,64])
	assert(data.save(SLOT)==OK and s.restore(SLOT)==1)
	assert(s.scales.rear==[3,3,3,5,3,3,3,3,3])
	assert(s.book_pair(1,0) and s.serve(2) and s.dispatch()>0)
	assert(s.scales.balanced(3) and s.scales.next(s,-1,true)==0)
	data.erase_section_key("station","scales")
	assert(data.save(SLOT)==OK and s.restore(SLOT)==1 and s.scales.count()==0)
	s.stamps = [3,3,3]
	s.charter.held = [0,0,0]
	s.scales.restore(s,[16,32,64,-1,false,3.3,18,"4",[]])
	assert(s.scales.rear.count(3)==9)
	for i in 9:
		var n: int = s.scales.POUNDS[i].size()
		assert(n==4+i%3)
		var solutions := []
		for mask in range(1<<n):
			s.scales.rear[i] = mask
			if s.scales.balanced(i):
				solutions.append(mask)
				continue
			for j in n:
				var prediction: Vector2i = s.scales.preview(i,j)
				assert(s.scales.rear[i]==mask)
				assert(s.scales.move(s,i,j) and s.scales.weights(i)==prediction)
				s.scales.rear[i] = mask
		assert(solutions.size()==2 and 3 not in solutions)
		assert((solutions[0]^solutions[1])==(1<<n)-1)
	return true

func check_glass(s, path: String) -> bool:
	var book = s.glassworks
	# Enumerate all possible designs, including alternatives to the sample.
	var totals := [0,0,0]
	for encoded in 19683:
		var value := encoded
		var design := []
		for i in 9:
			design.append(value%3)
			value /= 3
		if not book.fits(design): continue
		for shop in 3:
			if book.valid(design,shop): totals[shop] += 1
		var keys := []
		for i in 3:
			var key: int = design[i*3]*3+design[i*3+2]
			assert(key not in keys and key/3!=key%3)
			keys.append(key)
	assert(totals==[1,2,12])
	s.funds = book.COST-1
	assert(not book.start(s))
	s.funds = 1200
	for shop in 3:
		var cash: int = s.funds
		assert(s.glassworks.start(s) and not s.glassworks.start(s))
		assert(s.funds==cash-book.COST and not s.glassworks.approve())
		for i in 9:
			if i in book.FIXED[shop]:
				assert(not s.glassworks.change(i))
			for j in 2:
				if s.glassworks.draft[i]!=book.SEED[i]: assert(s.glassworks.change(i))
		assert(s.save_game(path,1)==OK and s.restore(path)==1)
		assert(s.glassworks.approve() and not s.glassworks.change(1))
		assert(s.donate(0,0) and s.book_pair(0,2) and s.dispatch()>0 and s.glassworks.delivered==0)
		for row in [0,0,2,1]:
			var key: int = s.glassworks.route(row)
			assert(s.book_pair(key/3,key%3))
			var fare: int = s.quote()
			assert(s.dispatch()==fare and s.register.valid(s.register.entries[0],s.day))
			assert(s.save_game(path,2)==OK and s.restore(path)==2)
			if row!=1: assert(s.glassworks.pending(key/3,key%3)<0)
		assert(s.glassworks.windows.size()==shop+1 and s.glassworks.draft.is_empty())
		for i in 9:
			assert(((int(s.glassworks.designs()[shop])>>(i*2))&3)==book.SEED[i])
	assert(not s.glassworks.start(s))
	var original: Array = s.glassworks.windows[0].duplicate()
	assert(s.glassworks.renew(s,0) and not s.glassworks.approve())
	for i in 9: assert(s.glassworks.change(i))
	assert(s.glassworks.approve())
	for row in 3:
		assert(s.glassworks.windows[0]==original)
		var pair: int = s.glassworks.route(row)
		assert(s.book_pair(pair/3,pair%3) and s.dispatch()>0)
		assert(s.save_game(path,2)==OK and s.restore(path)==2)
	assert(s.glassworks.windows.size()==3 and s.glassworks.windows[0]!=original)
	assert(check_makers(s,path))
	assert(s.glassworks.latest==0)
	assert(s.glassworks.replacement==-1 and not s.glassworks.renew(s,3))
	var cfg := ConfigFile.new()
	assert(cfg.load(path)==OK)
	cfg.erase_section_key("station","latest_door")
	assert(cfg.save(path)==OK and s.restore(path)==2 and s.glassworks.latest==2)
	cfg.set_value("station","latest_door",42)
	assert(cfg.save(path)==OK and s.restore(path)==2 and s.glassworks.latest==2)
	cfg.set_value("station","glassworks",[[book.SEED,[1]],[],-1,-1])
	assert(cfg.save(path)==OK and s.restore(path)==2 and s.glassworks.latest==0)
	assert(s.glassworks.windows==[book.SEED] and not s.makers.number)
	for invalid in [false,[[[1]],[],0,-1],[[],book.SEED,7,-1],[[],book.SEED,true,-1],[[],[0,1,2,1,2,0,2,0,0],3,-1],[[],book.SEED,0,2]]:
		cfg.set_value("station","glassworks",invalid)
		assert(cfg.save(path)==OK and s.restore(path)==2 and s.quilt.given==3)
		assert(s.glassworks.draft.is_empty() and s.glassworks.windows.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func check_porter(s, side: int) -> bool:
	var path := SLOT+".porter"
	assert(not s.keepsakes.request(s,-1) and not s.keepsakes.request(s,18))
	for i in 9:
		var slip := i*2+side
		var key: int = s.keepsakes.route(s,slip)
		assert(key/3==i/3 and key%3==(i/3+side+1)%3)
		assert(s.keepsakes.request(s,slip) and not s.keepsakes.request(s,slip^1))
		s.district.pledge = 0
		assert(not s.keepsakes.rides(s,key/3,key%3))
		s.district.pledge = -1
		assert(s.book_pair(key/3,(key+1)%3) and s.serve(2) and s.dispatch()>0)
		assert(s.save_game(path,2)==OK and s.restore(path)==2 and s.keepsakes.waiting==slip)
		assert(s.keepsakes.next_errand(s)==i)
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		var fare: int = s.quote()
		assert(s.dispatch()==fare and s.keepsakes.waiting==-1)
		assert(s.keepsakes.ADDRESSES[i][side][1] in s.register.entries[0].notes[0])
		assert(s.register.valid(s.register.entries[0],s.day))
		assert(s.save_game(path,2)==OK and s.restore(path)==2)
		assert(s.keepsakes.dates[i]==(s.day-1)*(1-2*side) and not s.keepsakes.request(s,slip^1))
	assert(0 not in s.keepsakes.dates)
	assert(not s.keepsakes.reserve(-1) and not s.keepsakes.reserve(9))
	for i in 9:
		var key: int = s.keepsakes.visit_key(i)
		assert(key/3==(i/3+1+side)%3 and key%3==i/3)
		assert(s.keepsakes.reserve(i) and not s.keepsakes.reserve((i+1)%9))
		s.district.pledge = 1
		assert(not s.keepsakes.rides(s,key/3,key%3))
		s.district.pledge = -1
		assert(s.book_pair(key%3,key/3) and s.serve(2) and s.dispatch()>0)
		assert(s.save_game(path,2)==OK and s.restore(path)==2 and s.keepsakes.ticket==i)
		assert(s.keepsakes.next_errand(s)==i)
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		var fare: int = s.quote()
		assert(s.dispatch()==fare and s.keepsakes.ticket==-1)
		assert(s.keepsakes.VISITS[i][side] in s.register.entries[0].notes[0])
		assert(s.register.valid(s.register.entries[0],s.day))
		assert(s.save_game(path,2)==OK and s.restore(path)==2)
		assert(s.keepsakes.visits[i]==s.day-1 and not s.keepsakes.reserve(i))
	assert(0 not in s.keepsakes.visits)
	assert(s.keepsakes.sunday_order()==range(9))
	s.keepsakes.visits.reverse()
	assert(s.keepsakes.sunday_order()==range(8,-1,-1))
	for i in 9:
		assert(s.keepsakes.SUNDAY[i][side]!=s.keepsakes.SUNDAY[i][1-side])
		assert(s.keepsakes.TOAST[i][side]!=s.keepsakes.TOAST[i][1-side])
	var bad := ConfigFile.new()
	assert(bad.load(path)==OK)
	bad.set_value("station","keepsakes",[19,-19,1,-1,true,3.5,"bad",s.day,-s.day,0])
	assert(bad.save(path)==OK and s.restore(path)==2)
	assert(s.keepsakes.sunday_order().is_empty())
	assert(s.keepsakes.visits.count(0)==9 and s.keepsakes.ticket==-1 and not s.keepsakes.reserve(0))
	assert(s.keepsakes.dates==[19,0,0,0,0,0,0,0,0] and s.keepsakes.waiting==-1)
	return true

func check_introductions(s) -> bool:
	var path := SLOT+".pairs"
	assert(not s.introductions.invite(s,9))
	for i in 9:
		var j: int = s.introductions.guest(i)
		var original: Array = s.seats.choices.duplicate()
		var scenes := {}
		var trains := {}
		for a in 2:
			for b in 2:
				s.seats.choices[i] = a
				s.seats.choices[j] = b
				scenes[s.introductions.scene(s,i)] = true
				trains[s.introductions.route(s,i)] = true
		assert(scenes.size()==4 and trains.size()==4)
		s.seats.choices = original
		assert(s.introductions.invite(s,i) and not s.introductions.invite(s,j))
		var key: int = s.introductions.route(s,i)
		s.district.pledge = 0
		assert(not s.introductions.rides(s,key/3,key%3))
		s.district.pledge = -1
		assert(s.book_pair(key/3,(key+1)%3) and s.serve(2) and s.dispatch()>0)
		assert(s.save_game(path,2)==OK and s.restore(path)==2 and s.introductions.invited==i)
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		var fare: int = s.quote()
		assert(s.dispatch()==fare and s.introductions.aboard==i and s.seats.aboard<0)
		assert(s.introductions.names(s,i) in s.register.entries[0].notes[0])
		assert(s.register.valid(s.register.entries[0],s.day))
		assert(s.save_game(path,2)==OK and s.restore(path)==2)
		assert(s.introductions.aboard==-1 and s.introductions.invited==-1)
		assert(s.introductions.dates[i]==s.day-1 and not s.introductions.invite(s,i))
	assert(0 not in s.introductions.dates)
	var book = s.introductions
	for ride in 3:
		var lines: Array = book.program(s,ride)
		assert(lines.size()==4 and lines[3][1]==book.HOME[ride])
		for town in 3:
			var i := 3*town+ride
			var original: Array = s.seats.choices.duplicate()
			var versions := {}
			for a in 2:
				for b in 2:
					s.seats.choices[i] = a
					s.seats.choices[book.guest(i)] = b
					versions[book.program(s,ride)[town][1]] = true
			assert(versions.size()==4)
			s.seats.choices = original
	for bad in [true,{},-1,8,"7",null]:
		book.restore_punches(bad)
		assert(book.punched==0)
	assert(not s.picnic.begin(s))
	book.punched = 7
	assert(check_picnics(s))
	assert(s.save_game(path,2)==OK and s.restore(path)==2 and s.introductions.punched==7)
	var cfg := ConfigFile.new()
	assert(cfg.load(path)==OK)
	cfg.set_value("station","introductions",[s.day-1,s.day-1,s.day,1,"x",0,0,0,0,0])
	assert(cfg.save(path)==OK and s.restore(path)==2)
	assert(s.introductions.invited<0 and s.introductions.dates.count(0)==8)
	assert(s.introductions.punched==0 and s.introductions.program(s,0).is_empty())
	cfg.erase_section_key("station","reunions")
	assert(cfg.save(path)==OK and s.restore(path)==2)
	assert(s.introductions.dates.count(0)==9 and not s.introductions.invite(s,0))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func check_picnics(s) -> bool:
	var path := SLOT+".picnic"
	var replays := {}
	assert(s.picnic.dates.is_empty())
	var library = preload("res://picnic.gd").new()
	library.dates = [11,12,13]
	var song_bits := 0
	for outing in 6:
		library.visits[0] += 1
		library.votes.fill(outing/3)
		for town in 3: song_bits |= 1<<library.lesson(town)
		library.songs = 0
		library.restore_songs(song_bits)
		assert(library.learned()==3*(outing+1))
		assert(library.songs==song_bits)
		library.restore_duets((1<<18)-1)
		assert(library.performed()==maxi(0,outing-2)*6)
	var arrangements := []
	var replies := []
	for slot in 18:
		var duet: String = library.medley(s,slot)
		assert(duet.length()==12 and duet not in arrangements)
		assert(duet.begins_with(library.CALLS[slot/2][slot%2]) and duet.ends_with(library.tune(s,slot^1)))
		arrangements.append(duet)
		assert(library.DUETS[slot/2][slot%2] not in replies)
		replies.append(library.DUETS[slot/2][slot%2])
		assert(not library.perform(slot))
	assert(not library.perform(-1) and not library.perform(18))
	for number in range(1,10):
		for ballot in [-1,0,1]:
			var visit = preload("res://picnic.gd").new()
			visit.visits[0] = number-1
			visit.dates = [1,2,0]
			visit.votes = [ballot,ballot,-1]
			for slot in 18:
				var first: int = visit.outing(slot)
				assert(first>=number and first<=number+3)
				assert((first-1)%3==slot/2%3)
				var now: bool = slot/2==visit.host(slot/6)
				var blocked: bool = visit.votes[slot/6]==1-slot%2
				assert((first==number)==(now and not blocked))
				assert(visit.can_play(slot)==(now and visit.votes[slot/6]==slot%2))
	var phrases := []
	for slot in 18:
		var phrase: String = s.picnic.tune(s,slot)
		assert(phrase.length()==7 and phrase not in phrases)
		for digit in phrase: assert(digit in "1234")
		phrases.append(phrase)
		s.seats.choices[slot/2] ^= 1
		assert(s.picnic.tune(s,slot)!=phrase)
		s.seats.choices[slot/2] ^= 1
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		assert(s.picnic.begin(s) and not s.picnic.begin(s))
		var round_no: int = s.picnic.number()
		var singing: bool = s.picnic.visits[order[-1]]>0
		var wanted: int = order[-1]*2+int(singing)
		assert(not s.picnic.mark(-1) and not s.picnic.mark(6) and not s.picnic.mark("1"))
		assert(s.picnic.mark(wanted)==(round_no>1))
		assert(s.picnic.votes==[-1,-1,-1] and not s.picnic.vote(0,1))
		assert(s.picnic.encore()=="" and s.picnic.homeward(s).is_empty())
		assert(s.save_game(path,2)==OK and s.restore(path)==2 and s.picnic.dates==[0,0,0])
		if round_no>1:
			assert(s.picnic.target==wanted and s.picnic.reachable())
			assert(s.picnic.next_guest()!=order[-1])
		assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
		assert(s.picnic.dates==[0,0,0] and s.picnic.aboard==-1)
		for town in order:
			var host: int = s.picnic.host(town)
			assert(host==town*3+(round_no-1)%3)
			var freight: int = s.picnic.freight(s,town)
			s.seats.choices[host] ^= 1
			assert(freight!=s.picnic.freight(s,town))
			s.seats.choices[host] ^= 1
			s.district.pledge = 0
			assert(not s.picnic.matches(s,town,freight))
			s.district.pledge = -1
			assert(s.picnic.matches(s,town,freight))
			assert(s.book_pair(town,freight) and s.serve(2))
			var fare: int = s.quote()
			assert(s.dispatch()==fare and not s.picnic.matches(s,town,freight))
			if round_no>1 and s.picnic.dates.count(0)==1:
				assert(s.picnic.next_guest()==order[-1])
			assert(s.picnic.aboard==town and not s.picnic.vote(town,2))
			var pick: int = int(singing)^int(town==1)
			assert(s.picnic.vote(town,pick) and not s.picnic.vote(town,1-pick))
			var lesson: int = s.picnic.lesson(town)
			assert(lesson==2*host+pick)
			s.picnic.songs |= 1<<lesson
			var saved: int = s.picnic.songs
			assert("Crew picnic" in s.register.entries[0].notes[0])
			assert(s.register.valid(s.register.entries[0],s.day))
			assert(s.save_game(path,2)==OK and s.restore(path)==2)
			assert(s.picnic.songs==saved)
			assert(s.picnic.dates[town]==s.day-1 and s.picnic.number()==round_no)
			assert(s.picnic.votes[town]==pick and s.picnic.aboard==-1)
			assert(s.picnic.finished()==(s.picnic.encore()!=""))
		assert(s.picnic.encore()==s.picnic.ENCORES[order[-1]][int(singing)])
		for mask in 8:
			var table = preload("res://picnic.gd").new()
			table.dates = s.picnic.dates.duplicate()
			table.visits = s.picnic.visits.duplicate()
			for guest in 3:
				assert(table.vote(guest,(mask>>guest)&1))
			var music := mask in [3,5,6,7]
			assert(table.encore()==table.ENCORES[order[-1]][int(music)])
			for slot in 6:
				table.target = slot
				assert(table.reachable()==(slot==table.souvenir()))
				assert(("Next picnic" in table.advice(s))==not table.reachable())
				assert(table.next_guest()== -1)
			var scenes: Array = table.homeward(s)
			for j in 3:
				var visitor: int = table.host(order[j])
				assert(s.letters.WRITERS[visitor] in scenes[j][0])
				assert(scenes[j][1]==table.RETURN_TRIP[visitor][(mask>>order[j])&1])
			assert(scenes[3][1]==table.GOODNIGHTS[order[-1]][int(music)])
		assert(s.picnic.finished() and s.picnic.dates.find(s.picnic.dates.max())==order[-1])
		assert(s.picnic.PLACES[order[-1]] in s.register.entries[0].notes[0])
		var slot: int = order[-1]*2+int(singing)
		replays[slot] = s.picnic.homeward(s)
		if round_no>1: assert(s.picnic.target==slot and "Ride" in s.picnic.advice(s))
		assert(s.picnic.punch() and not s.picnic.punch())
		assert(s.picnic.target== -1 and not s.picnic.mark(slot))
		assert(s.save_game(path,2)==OK and s.restore(path)==2)
		assert(s.picnic.collected()==round_no)
		for key in replays:
			assert(s.picnic.homeward(s,key)==replays[key])
	assert(s.picnic.visits==[2,2,2] and s.picnic.collected()==6)
	for invalid in [-1,1<<18,"7",true]:
		s.picnic.restore_duets(invalid)
		assert(s.picnic.duets==0)
	for slot in 18:
		assert(s.picnic.perform(slot)==s.picnic.paired(slot))
		assert(not s.picnic.perform(slot))
	var played: int = s.picnic.duets
	assert(played>0 and s.save_game(path,2)==OK and s.restore(path)==2)
	assert(s.picnic.duets==played)
	for invalid in [-1,1<<18,"7",true]:
		s.picnic.songs = 0
		s.picnic.restore_songs(invalid)
		assert(s.picnic.learned()==0)
	var damaged: Array = s.picnic.tickets.duplicate(true)
	damaged[0][1] = damaged[0][2]
	damaged[1][4] = 2
	damaged[2][0] = 99
	damaged[3] = false
	damaged[4] = ["zero"]
	var partial := ConfigFile.new()
	assert(partial.load(path)==OK)
	partial.set_value("station","homeward",damaged)
	assert(partial.save(path)==OK and s.restore(path)==2)
	assert(s.picnic.collected()==1 and s.picnic.homeward(s,5)==replays[5])
	var old := ConfigFile.new()
	assert(old.load(path)==OK)
	old.erase_section_key("station","homeward")
	old.erase_section_key("station","picnic_votes")
	assert(old.save(path)==OK and s.restore(path)==2 and s.picnic.votes==[-1,-1,-1])
	s.picnic.restore_votes(["0",false,2])
	assert(s.picnic.votes==[-1,-1,-1] and s.picnic.finished())
	var cfg := ConfigFile.new()
	assert(cfg.load(path)==OK)
	for bad in [[1,2],{},[1,1,0,0,0,0],[s.day,0,0,0,0,0],[s.day-1,s.day-1,0,0,0,0],[0,0,0,s.day,0,0],[0,0,0,0,0,"0"]]:
		cfg.set_value("station","picnic",bad)
		assert(cfg.save(path)==OK and s.restore(path)==2 and s.picnic.dates.is_empty())
		assert(s.introductions.punched==7)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func check_yard() -> bool:
	const Yard = preload("res://switching.gd")
	var s = Service.new()
	s.level = 1
	s.stamps = [3,3,3]
	s.scales.rear = [5,14,22,5,5,19,6,10,26]
	Yard.prepare()
	assert(Yard.guide.size()==900)
	for row in Yard.guide:
		var move: Vector3i = Yard.guide[row]
		if row==Yard.GOAL:
			assert(move.z==0)
			continue
		assert(Yard.possible(row,move.x,move.y))
		var after := Yard.transfer(row,move.x,move.y)
		assert(Yard.guide[after].z==move.z-1)
		for a in 3:
			for b in 3:
				if Yard.possible(row,a,b):
					var neighbor := Yard.transfer(row,a,b)
					assert(Yard.transfer(neighbor,b,a)==row)
					assert(absi(Yard.guide[neighbor].z-move.z)<=1)
	s.yard.start(Yard.RELAY)
	assert(s.yard.index==0)
	s.yard.start(Yard.TOUR)
	assert(s.yard.index==0)
	s.yard.start(Yard.EXTRA)
	assert(s.yard.index==0)
	s.yard.start(1)
	assert(s.yard.index==0 and not s.yard.move(1,1) and not s.yard.move(-1,0))
	for n in 9:
		s.yard.start(n)
		assert(s.yard.minimum_moves()==[3,4,5,7,8,10,11,13,15][n])
		for j in s.yard.minimum_moves():
			var step: Vector3i = s.yard.hint()
			assert(s.yard.move(step.x,step.y))
			var saved: Array = s.yard.pack().duplicate(true)
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.yard.pack()==saved)
			if j==0:
				assert(s.yard.undo() and s.yard.tracks==Yard.LISTS[n])
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
				assert(s.yard.redo() and s.yard.pack()==saved and not s.yard.redo())
		assert(s.yard.tracks==Yard.GOAL and s.yard.best[n]==s.yard.minimum_moves())
		assert(not s.yard.undo() and not s.yard.move(0,1))
	var classic := Yard.new()
	classic.restore(s.yard.pack().slice(0,5))
	assert(classic.best==s.yard.best and classic.index==8 and not classic.cleared)
	assert(Yard.extras.size()==838)
	var seen := {}
	var notes := {}
	for serial in Yard.extras.size():
		s.yard.start(Yard.EXTRA)
		var row: Array = s.yard.tracks
		assert(not seen.has(row) and row not in Yard.LISTS and s.yard.minimum_moves()>=5)
		seen[row] = true
		var target: int = s.yard.minimum_moves()
		for j in target:
			var hint: Vector3i = s.yard.hint()
			assert(s.yard.move(hint.x,hint.y))
			if serial==0 and j in [0,target-1]:
				var saved: Array = s.yard.pack().duplicate(true)
				assert(s.save_game(SLOT,2)==OK and s.restore(SLOT)==2 and s.yard.pack()==saved)
				if j==0:
					assert(s.yard.undo() and s.yard.tracks==row and s.yard.move(hint.x,hint.y))
		assert(s.yard.tracks==Yard.GOAL and s.yard.cleared==serial+1 and s.yard.perfect==serial+1)
		notes[s.yard.receipt()] = true
	assert(notes.size()==6 and Yard.extra_row(seen.size())==Yard.extra_row(0))
	for invalid in [[-1,0],[2,3],[false,1],[0,0]]:
		var broken: Array = s.yard.pack().slice(0,5)+invalid
		var fresh := Yard.new()
		fresh.restore(broken)
		assert(fresh.index==0 and not fresh.best[0])
	s.yard.start(Yard.EXTRA)
	var detour: Vector3i = s.yard.hint()
	assert(s.yard.move(detour.x,detour.y) and s.yard.move(detour.y,detour.x))
	for j in s.yard.minimum_moves():
		var step: Vector3i = s.yard.hint()
		assert(s.yard.move(step.x,step.y))
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	assert(s.yard.cleared==839 and s.yard.perfect==838 and s.yard.moves==s.yard.minimum_moves()+2)
	var old := Yard.new()
	old.restore(s.yard.pack().slice(0,7))
	assert(old.cleared==839 and old.perfect==838 and old.shows==0)
	for stop in 6:
		s.yard.start(Yard.TOUR)
		assert(s.yard.leg()==stop and s.yard.minimum_moves()==[12,12,12,13,13,15][stop])
		var route: Vector2i = Yard.LEGS[stop]
		var paths: Dictionary = s.yard.paths_for(stop)
		assert(paths.size()==900)
		for row in paths:
			if row==Yard.GOAL: continue
			var step: Vector3i = paths[row]
			assert(Yard.possible(row,step.x,step.y))
			var next := Yard.transfer(row,step.x,step.y)
			assert(paths[next].z==step.z-1)
			if next==Yard.GOAL: assert(Vector2i(step.x,step.y)==route)
			for a in 3:
				for b in 3:
					if not Yard.possible(row,a,b): continue
					var other := Yard.transfer(row,a,b)
					if other!=Yard.GOAL: assert(absi(paths[other].z-step.z)<=1)
		for j in s.yard.minimum_moves():
			var step: Vector3i = s.yard.hint()
			assert(s.yard.move(step.x,step.y))
			if j==0 or s.yard.tracks==Yard.GOAL:
				var saved: Array = s.yard.pack().duplicate(true)
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1 and s.yard.pack()==saved)
				if j==0:
					assert(s.yard.undo() and s.yard.tracks==s.yard.initial())
					assert(s.yard.move(step.x,step.y))
				else:
					saved[7] += 1
					var invalid := Yard.new()
					invalid.restore(saved)
					assert(invalid.index==0)
		assert(s.yard.shows==stop+1 and s.yard.receipt()==Yard.SLIDES[stop])
		assert(s.yard.pending(s,route.x,route.y)==stop)
		s.district.pledge = 0
		assert(s.yard.pending(s,route.x,route.y)==-1)
		s.district.pledge = -1
		assert(s.yard.pending(s,route.y,route.x)==-1)
		assert(s.book_pair(route.x,route.y) and s.serve(2))
		var today: int = s.day
		var quote: int = s.quote()
		assert(s.dispatch()==quote and s.yard.encores[stop]==today)
		assert(s.yard.pending(s,route.x,route.y)==-1)
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
		assert(s.yard.encores[stop]==today and s.register.total(0)==quote)
		assert(Yard.TITLES_ON_GLASS[stop] in s.register.entries[0].notes[0])
	assert(s.yard.encores.count(0)==0)
	var partial := Yard.new()
	partial.shows = 5
	partial.restore_encores([2,2,3.0,-1,8,1],8)
	assert(partial.encores==[2,0,0,0,0,0])
	assert(s.yard.cleared==839 and s.yard.perfect==838)
	s.yard.start(0)
	for i in 20:
		assert(s.yard.move(0,1) and s.yard.move(1,0))
	assert(s.yard.undo_stack.size()==32 and s.yard.undo())
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	assert(s.yard.moves==39 and s.yard.undo() and s.yard.tracks==Yard.LISTS[0])
	for j in 30: assert(s.yard.undo())
	assert(not s.yard.undo() and s.yard.redo_stack.size()==32)
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	for j in 32: assert(s.yard.redo())
	assert(not s.yard.redo() and s.yard.moves==40)
	assert(s.yard.undo() and not s.yard.move(1,1) and s.yard.redo_stack.size()==1)
	assert(s.yard.move(1,2) and not s.yard.redo())
	var history := {}
	for slot in [0,Yard.EXTRA,Yard.TOUR]:
		s.yard.start(slot)
		var step: Vector3i = s.yard.hint()
		assert(s.yard.move(step.x,step.y))
		history[slot] = s.yard.pack().duplicate(true)
	assert(s.yard.parked.size()==2)
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	assert(s.yard.parked.size()==2)
	for slot in [Yard.EXTRA,0,Yard.TOUR]:
		s.yard.start(slot)
		assert(s.yard.pack()==history[slot] and s.yard.undo())
		assert(s.yard.tracks==s.yard.initial() and not s.yard.moves)
	assert(s.yard.parked.size()==2 and s.yard.cleared==839 and s.yard.shows==6)
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	for slot in [0,Yard.EXTRA,Yard.TOUR]:
		s.yard.start(slot)
		assert(s.yard.redo() and s.yard.pack()==history[slot])
		s.yard.start(slot)
		assert(not s.yard.redo() and not s.yard.undo())
	assert(s.yard.parked.is_empty())
	var corrupt := Yard.new()
	for branch in [null,[Vector2i(0,7)],[true],[[0,1]]]:
		var broken_history: Array = history[0].duplicate(true)
		broken_history[9] = branch
		corrupt.restore(broken_history)
		assert(corrupt.moves==1 and not corrupt.redo() and corrupt.undo())
	s.yard.restore_parked({0:[Yard.GOAL,1,[]],1:["bad",1,[]],2:[Yard.LISTS[2],1,[Vector2i(7,1)]],Yard.TOUR:[],12:[]})
	assert(s.yard.parked.is_empty())
	var legacy := Yard.new()
	legacy.restore(s.yard.pack().slice(0,8))
	assert(legacy.shows==6 and legacy.relays==0)
	legacy.start(Yard.SHORT)
	assert(legacy.index!=Yard.SHORT)
	for lead in 3:
		Yard.relay_row(lead)
		var paths: Dictionary = Yard.relay_paths[lead]
		assert(paths.size()==120)
		for row in paths:
			for a in 3:
				for b in 3:
					if not Yard.possible(row,a,b): continue
					if lead not in [a,b]: continue
					var neighbor := Yard.transfer(row,a,b)
					assert(paths.has(neighbor) and absi(paths[row].z-paths[neighbor].z)<=1)
	var cycle: int = Yard.relay_lists[0].size()*3
	assert(cycle==246)
	var seen_relays := {}
	for number in cycle:
		s.yard.start(Yard.RELAY)
		var lead := number%3
		var key := [lead,s.yard.tracks]
		assert(not seen_relays.has(key))
		seen_relays[key] = true
		var shortest: int = s.yard.minimum_moves()
		assert(shortest>=7 and shortest<=12)
		for j in shortest:
			var step: Vector3i = s.yard.hint()
			assert(step.z==shortest-j and lead in [step.x,step.y])
			assert(not s.yard.move((lead+1)%3,(lead+2)%3))
			assert(s.yard.move(step.x,step.y))
			if j==0 and number<3:
				var state: Array = s.yard.pack().duplicate(true)
				s.yard.start(Yard.TOUR)
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
				s.yard.start(Yard.RELAY)
				assert(s.yard.pack()==state and s.yard.undo())
				assert(s.yard.redo() and s.yard.pack()==state)
		assert(s.yard.relays==number+1 and s.yard.minimum_moves()==shortest)
		assert(s.yard.receipt()==Yard.RELAY_NOTES[number%6])
		if number<6:
			var repair = s.yard.repairs
			var pair: Vector2i = repair.ROUTES[number]
			assert(repair.pending(s,pair.x,pair.y)==number)
			assert(repair.pending(s,pair.y,pair.x)==-1)
			s.district.pledge = 0
			assert(repair.pending(s,pair.x,pair.y)==-1)
			s.district.pledge = -1
			var board: Array = s.yard.pack().duplicate(true)
			assert(s.book_pair(pair.x,pair.y) and s.serve(2))
			var fare: int = s.quote()
			var delivery: int = s.day
			assert(s.dispatch()==fare and repair.dates[number]==delivery)
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.yard.repairs.dates==repair.dates and s.yard.pack()==board)
			assert(s.yard.repairs.pending(s,pair.x,pair.y)==-1)
			assert(s.register.entries[0].notes.any(func(note): return repair.JOBS[number] in note))
		var restored := Yard.new()
		restored.restore(s.yard.pack())
		assert(restored.pack()==s.yard.pack())
	assert(Yard.relay_row(cycle)==Yard.relay_row(0))
	assert(0 not in s.yard.repairs.dates)
	var damaged_crew = Yard.new().repairs
	damaged_crew.restore(6,10,[4,4,3,2,7,10])
	assert(damaged_crew.dates==[4,0,3,0,0,0])
	var early_crew = Yard.new().repairs
	early_crew.restore(4,10,[1,2,3,4,5,6])
	assert(early_crew.dates==[1,2,3,4,0,0])
	# The final relay goes through Silver Bend. A reversible move between
	# the other two tracks still cannot be part of its saved history.
	var bypass: Array = s.yard.pack().duplicate(true)
	bypass[4] = [Vector2i(0,1)]
	var rejected := Yard.new()
	rejected.restore(bypass)
	assert(rejected.index==0)
	var locked: Array = s.yard.pack().duplicate(true)
	locked[7] = 5
	rejected.restore(locked)
	assert(rejected.index==0)
	var bad: Array = s.yard.pack().duplicate(true)
	bad[2] = ["RRR","C","SS"]
	var clean := Yard.new()
	clean.restore(bad)
	assert(clean.moves==0 and not clean.best[0])
	var prior := Yard.new()
	prior.restore(s.yard.pack().slice(0,10))
	assert(prior.relays==cycle and prior.short_runs==0)
	var layouts := {}
	for n in 78:
		s.yard.start(Yard.SHORT)
		var limited := n%3
		assert(s.yard.short_track()==limited and Yard.short_paths[limited].size()==72)
		var key := [limited,s.yard.tracks]
		assert(not layouts.has(key))
		layouts[key] = true
		var shortest: int = s.yard.minimum_moves()
		assert(shortest in [7,8])
		for j in shortest:
			var hint: Vector3i = s.yard.hint()
			assert(hint.z==shortest-j and s.yard.move(hint.x,hint.y))
			assert(s.yard.tracks[limited].length()<=2)
			if j==1 and n<3:
				assert(s.yard.undo())
				var paused: Array = s.yard.pack().duplicate(true)
				s.yard.start(Yard.RELAY)
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
				s.yard.start(Yard.SHORT)
				assert(s.yard.pack()==paused and s.yard.redo())
		assert(s.yard.short_runs==n+1 and s.yard.short_track()==limited)
		assert(s.yard.receipt()==Yard.SHORT_NOTES[n%6])
		var complete := Yard.new()
		complete.restore(s.yard.pack())
		assert(complete.pack()==s.yard.pack())
	assert(Yard.short_row(78)==Yard.short_row(0))
	assert(check_lending(s))
	assert(check_loads(s))
	s.yard.start(Yard.SHORT)
	assert(s.yard.move(1,0) and not s.yard.move(2,0))
	var full: Array = s.yard.pack().duplicate(true)
	full[9] = [Vector2i(2,0)]
	var safe := Yard.new()
	safe.restore(full)
	assert(safe.index==Yard.SHORT and not safe.redo())
	full[4] = [Vector2i(2,0)]
	full[3] = 3
	var illegal := Yard.new()
	illegal.restore(full)
	assert(illegal.index==0)
	full[2] = Yard.transfer(full[2],2,0)
	full[4] = []
	illegal.restore(full)
	assert(illegal.index==0)
	s.scales.rear[0] = 3
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1 and s.yard.moves==0)
	return true

func check_lending(s) -> bool:
	const Shelf = preload("res://lending.gd")
	var early := Shelf.new()
	early.restore(2,[[1,1,0],[0,0,1],0,1])
	assert(early.pack()==[[1,-1,-1],[],-1,-1])
	assert(not early.reserve(3,0,1) and not early.reserve(4,0,2))
	assert(early.reserve(4,0,1) and early.route()==3)
	early.clear()
	assert(not early.reserve(6,-1,1) and not early.reserve(6,1,1))
	for mask in 8:
		var loan := Shelf.new()
		for town in 3:
			var host := (town+1+((mask>>town)&1))%3
			assert(not loan.reserve(town,town,host))
			assert(loan.reserve(town+1,town,host))
			assert(not loan.reserve(6,host,town))
			assert(loan.rides(s,town,host) and not loan.rides(s,host,town))
			loan.deliver(s)
		for last in 3:
			var copy := Shelf.new()
			copy.restore(6,loan.pack())
			for turn in [1,2,0]:
				var town: int = (turn+last)%3
				var other: int = copy.borrowers[town]
				assert(copy.reserve(6,town,other) and copy.rides(s,other,town))
				copy.deliver(s)
				assert(not copy.reserve(6,town,other))
			assert(copy.returned.back()==last)
	var before: Array = s.yard.pack().duplicate(true)
	for leg in 6:
		var town := leg%3
		var loan = s.yard.lending
		assert(loan.reserve(s.yard.short_runs,town,(town+1)%3))
		var key: int = loan.route()
		var task: String = loan.task()
		s.district.pledge = 0
		assert(not loan.rides(s,key/3,key%3))
		s.district.pledge = -1
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
		assert(s.yard.lending.pack()==loan.pack())
		if not leg:
			assert(s.book_pair(0,2) and s.serve(2) and s.dispatch()>0)
			assert(s.yard.lending.pack()==loan.pack())
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		var fare: int = s.quote()
		assert(s.dispatch()==fare and s.yard.lending.owner==-1)
		var after: Array = s.yard.lending.pack().duplicate(true)
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
		assert(s.yard.lending.pack()==after and s.yard.pack()==before)
		assert(s.register.entries[0].notes.any(func(note): return task in note))
	return s.yard.lending.returned==[0,1,2]

func check_makers(s,path: String) -> bool:
	s.funds = s.makers.FEE-1
	assert(not s.makers.begin(s))
	s.funds = 5000
	for year in 6:
		var cash: int = s.funds
		assert(s.makers.begin(s) and s.funds==cash-s.makers.FEE)
		assert(not s.makers.begin(s) and not s.makers.available(0,0))
		if year==0:
			assert(s.donate(0,0) and s.book_pair(0,2) and s.dispatch()>0)
			assert(s.makers.orders==[[],[],[]])
		for leg in 3:
			for f in 3:
				var p: int = f if leg==2 else (f+1+(leg if year<3 else 1-leg))%3
				var piece: int = year%3*6+f*2+int(year>=3)
				assert(s.makers.next_route(piece)==p*3+f)
				if leg: assert(s.makers.next_route(piece^1)==-1)
				assert(s.makers.available(p,f) and s.book_pair(p,f))
				var fare: int = s.quote()
				assert(s.dispatch()==fare and not s.makers.available(p,f))
				var row = s.register.entries[0]
				assert(s.register.valid(row,s.day))
				assert(row.charges.get("Makers’ market",0)==(96 if p==f else 0))
				assert(s.save_game(path,2)==OK and s.restore(path)==2)
				assert(s.makers.number==year+1 and s.makers.orders[f].size()==leg+1)
				assert(s.makers.count()==year*3+(f+1 if leg==2 else 0))
		assert(s.makers.opened()==3)
		for i in 18: assert(s.makers.next_route(i)==-1)
	assert(s.makers.catalog==(1<<18)-1)
	for bad in [[1,[[1,1],[],[]],0],[1,[[0],[],[]],0],[1,[[],[],[]],1],[2,[[],[],[]],0]]:
		var other = preload("res://makers.gd").new()
		other.restore(s,bad)
		assert(other.number==0)
	return true

func check_spares() -> bool:
	var headlines := {}
	for town in 3:
		var archive = preload("res://second_uses.gd").new()
		var labels := []
		for i in 9:
			if i/3==town: continue
			archive.choices[i] = posmod(town-i/3-1,3)
			assert(archive.neighbors(i).is_empty())
			archive.dates[i] = 10+i
			labels.push_front(i)
		for i in labels:
			var expected := labels.duplicate()
			expected.erase(i)
			assert(archive.neighbors(i)==expected)
			for j in expected:
				if j<i: continue
				var story: Array = archive.article(i,j)
				assert(story==archive.article(j,i) and not headlines.has(story[0]))
				assert(story[1].length()>70)
				headlines[story[0]] = true
				for reader in [i,j]:
					var other: int = i+j-reader
					var key: int = 10*reader+other
					var s = Service.new()
					s.day = 20
					s.level = 4
					s.stamps = [3,3,3]
					s.celebrated = true
					s.scales.rear = [5,14,22,5,5,19,6,10,26]
					s.spares.choices = archive.choices.duplicate()
					s.spares.dates = archive.dates.duplicate()
					assert(s.spares.fold(key) and not s.spares.fold(key))
					assert(s.spares.fold(-1) and s.spares.fold(key))
					assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
					assert(s.spares.edition==key and s.spares.headline()==story[0])
					s.district.pledge = 0
					assert(not s.spares.carries_paper(s,reader/3,other/3))
					s.district.pledge = -1
					assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
					assert(s.spares.edition==key and s.spares.replies.is_empty())
					assert(s.book_pair(reader/3,other/3) and s.serve(2))
					var revenue: int = s.quote()
					assert(s.dispatch()==revenue and s.spares.edition==-1)
					assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
					assert(s.spares.sent(i,j)==key and s.spares.sent(j,i)==key)
					for crate in [i,j]:
						var open: Array = s.spares.unanswered(crate)
						assert(open.size()==4 and s.spares.neighbors(crate).find(i+j-crate) not in open)
					assert(s.spares.replies[key]==s.day-1 and not s.spares.fold(10*other+reader))
					var note: String = s.register.entries[0].notes[0]
					assert(story[0] in note and s.spares.POSTSCRIPTS[reader][archive.choices[reader]] in note)
		# Ignore bad keys, replies before a gift arrived, duplicates and
		# an old pending clipping that was already answered in reverse.
		var first: int = labels[0]*10+labels[1]
		var reverse: int = labels[1]*10+labels[0]
		var early: int = labels[0]*10+labels[2]
		archive.restore_papers(25,{"replies":{first:20,reverse:21,early:10,99:22,"0":23},"edition":reverse})
		assert(archive.replies.size()==1 and archive.replies[first]==20 and archive.edition==-1)
	assert(headlines.size()==45)
	for pick in 2:
		var s = Service.new()
		s.day = 10
		s.stamps = [3,3,3]
		s.level = 4
		assert(not s.spares.pack(s,0,pick))
		s.celebrated = true
		assert(not s.spares.pack(s,0,pick))
		s.scales.rear = [5,14,22,5,5,19,6,10,26]
		for i in 9:
			var destination: int = s.spares.route(i,pick)%3
			assert(i in s.spares.requests(s,destination))
			assert(i not in s.spares.requests(s,i/3))
			assert(s.spares.pack(s,i,1-pick) and not s.spares.pack(s,(i+1)%9,pick))
			assert(s.spares.pack(s,i,-1) and s.spares.pack(s,i,pick))
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.spares.parcel==i and s.spares.choices[i]==pick)
			assert(s.spares.requests(s,destination).is_empty())
			var forecast: int = s.spares.delivered(destination)
			assert(forecast==i%3)
			var key: int = s.spares.route(i,pick)
			var f: int = key%3
			assert(f!=i/3 and not s.spares.rides(s,key/3,i/3))
			s.district.pledge = 0
			assert(not s.spares.rides(s,key/3,f))
			s.district.pledge = -1
			assert(s.book_pair(key/3,f) and s.serve(2))
			var quote: int = s.quote()
			var task: String = s.spares.task()
			assert(s.dispatch()==quote and s.spares.parcel==-1)
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(i not in s.spares.requests(s,destination))
			assert(s.spares.neighbors(i).size()==forecast)
			if forecast: assert(s.spares.news_count(forecast) in s.register.entries[0].notes[0])
			assert(s.spares.dates[i]==s.day-1 and s.spares.choices[i]==pick)
			assert(not s.spares.pack(s,i,1-pick) and task in s.register.entries[0].notes[0])
		assert(0 not in s.spares.dates)
		for i in 9:
			assert(s.spares.neighbors(i).size()==2)
			assert(s.spares.article(i,s.spares.neighbors(i)[0]).size()==2)
		var partial = preload("res://second_uses.gd").new()
		partial.restore(s,[1,1,1,0,0,1,2,false,0,10,10,0,0,19,"a",13,14,-1,2])
		assert(partial.dates.count(0)==8 and partial.parcel==2)
		# The article and reply survive beyond the seven-day register.
		assert(s.spares.fold(10))
		assert(s.book_pair(0,0) and s.serve(2) and s.dispatch()>0)
		var reply_day: int = s.day-1
		for trip in s.register.LIMIT:
			assert(s.book_pair(2,1) and s.serve(2) and s.dispatch()>0)
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
		assert(s.register.entries[-1].day>reply_day and s.spares.replies[10]==reply_day)
		var papers = preload("res://paper_index.gd").new(s.spares,s.day-1)
		assert(papers.stories.size()==9 and papers.selected==0)
		papers.locate(10)
		assert(papers.stories[papers.selected]==[s.spares.dates[1],1])
		assert(not s.spares.choose_lead(10))
		for story in papers.stories:
			var key: int = story[1]
			if key==1: continue
			assert(s.spares.fold(key))
			var trip: int = s.spares.paper_route()
			assert(s.book_pair(trip/3,trip%3) and s.serve(2) and s.dispatch()>0)
		assert(s.spares.ready_to_print() and s.spares.replies.size()==9)
		assert(not s.spares.choose_lead(1) and s.spares.choose_lead(10))
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1 and s.spares.lead==10)
		var bad := ConfigFile.new()
		assert(bad.load(SLOT)==OK)
		var data = bad.get_value("station","papers")
		data.replies.erase(2)
		bad.set_value("station","papers",data)
		assert(bad.save(SLOT)==OK and s.restore(SLOT)==1)
		assert(s.spares.lead==-1 and not s.spares.ready_to_print() and s.spares.replies.size()==8)
	return true

func check_platform_supper(s) -> bool:
	var table = s.supper
	for bad in [null,[],[0,7,-1,-1,-1,-1,-1,-1],[0,8,0,1,2,0,1,2],[1,0,false,0,1,2,0,1],[6,0,0,0,0,0,0,0]]:
		table.restore(s.cider,bad)
		assert(table.menu==-1)
	for i in 6:
		assert(table.begin(s.cider,i) and not table.begin(s.cider,i))
		var route: Array = table.ROUTES[i]
		assert(route.has(0) and route.has(1) and route.has(2))
		for p in 3:
			var f: int = route[p]
			assert(not table.matches(s,p,(f+1)%3))
			if i==0 and p==0:
				assert(s.donate(0,p) and s.book_pair(p,f) and s.dispatch()>0 and table.served==0)
			assert(table.matches(s,p,f) and s.book_pair(p,f))
			var quote: int = s.quote()
			assert(s.dispatch()==quote and not table.matches(s,p,f))
			assert(s.register.entries[0].notes.any(func(row): return "supper" in row.to_lower()))
			if p==0: assert(s.book_pair(p,f) and s.dispatch()>0 and table.served==1)
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			table = s.supper
			assert(table.menu==i and table.served==(1<<(p+1))-1)
		assert(not table.active() and table.guests[i]==2)
	assert(table.guests==[2,2,2,2,2,2])
	assert(table.begin(s.cider,0))
	for p in [2,1,0]:
		assert(s.book_pair(p,p) and s.dispatch()>0)
	assert(table.guests==[0,2,2,2,2,2] and table.gifts==5)
	assert(table.begin(s.cider,0))
	for p in [0,2,1]:
		assert(s.book_pair(p,p) and s.dispatch()>0)
	assert(table.guests==[1,2,2,2,2,2] and table.gifts==7)
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1 and s.supper.gifts==7)
	var legacy := [0,7,1,2,2,2,2,2]
	for data in [legacy,legacy+[true],legacy+[-1],legacy+[8],legacy+[0]]:
		table.restore(s.cider,data)
		assert(table.gifts==6 and table.guests==legacy.slice(2))
	assert(s.supper.begin(s.cider,1))
	assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
	assert(s.supper.gifts==7 and s.supper.active() and not s.supper.served)
	return true

func check_orders(s) -> bool:
	var book = s.cider
	assert(not s.supper.begin(book,0))
	assert(book.index==-1 and book.filled()==0 and not book.host(0))
	var seen := []
	for i in 6:
		assert(book.next(s) and book.index==i and book.sent==-1)
		assert(not book.next(s) and not book.seal())
		assert(not book.swap(-1,1) and not book.swap(1,1))
		var route: Array = book.ROUTES[i]
		assert(route not in seen)
		seen.append(route)
		for j in 3:
			if book.labels[j]!=route[j]:
				assert(book.swap(j,book.labels.find(route[j])))
				assert(s.save_game(SLOT,1)==OK)
				s = Service.new()
				assert(s.restore(SLOT)==1 and s.cider.labels==book.labels)
				book = s.cider
		assert(book.seal() and not book.swap(1,0))
		assert(s.donate(0,0) and s.book_pair(0,route[0]) and s.dispatch()>0)
		assert(book.sent==0 and not s.register.entries[0].charges.has("Cider order"))
		assert(s.book_pair(0,(route[0]+1)%3) and s.dispatch()>0 and book.sent==0)
		for j in [2,0,1]:
			assert(s.book_pair(j,route[j]))
			var charges := {}
			var quote: int = s.pair_quote(j,route[j],charges)
			assert(charges["Cider order"]==12 and s.quote()==quote)
			assert(s.dispatch()==quote and s.register.total(0)==quote)
			assert(s.register.entries[0].notes.any(func(note): return book.ORDERS[i][0] in note))
			assert(not book.rides(s,j,route[j]))
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==1 and s.cider.index==i and s.cider.sent==book.sent)
			book = s.cider
		assert(book.filled()==i+1 and book.sent==7)
	assert(not book.next(s) and seen.size()==6)
	assert(not book.host(-1) and not book.host(3))
	for bad in [null,[],[512,-1,-1,-1],[4,0,-3,2],[4,1,1,true],[4,3,2,1]]:
		book.restore_tastings(bad)
		assert(book.first==[-2,-2,-2] and book.count()==0)
	assert(not book.plan(-1) and not book.plan(9))
	assert(book.plan(0))
	book.deliver(0,0)
	assert(book.first[0]==0 and book.omit[0]==-1)
	book.restore_tastings([1,0,-2,-1])
	for bad in [null,[],[1,2],[0,0,3],[0,1,true],[0,1,-2]]:
		book.restore_plans(bad)
		assert(book.omit==[-1,-1,-1])
	book.restore_tastings([0,-2,-2,-2])
	for reverse in [false,true]:
		for skip in 3:
			var a := (skip+1)%3
			var b := (skip+2)%3
			if reverse:
				a = (skip+2)%3
				b = (skip+1)%3
			for town in 3:
				var target: int = town*3+skip
				if reverse:
					assert(not book.plan(target) and book.host(town))
				else:
					assert(book.plan(target) and not book.plan(target))
					assert(book.suggested(town,a) and book.suggested(town,b) and not book.suggested(town,skip))
				assert(not book.host(town))
				assert(s.donate(0,a) and s.book_pair(a,town) and s.dispatch()>0)
				assert(book.first[town]==book.EMPTY and not s.register.entries[0].charges.has("Cider order"))
				assert(s.book_pair(a,town) and book.rides(s,a,town))
				var pay: int = s.quote()
				assert(s.dispatch()==pay and s.register.entries[0].charges["Cider order"]==12)
				assert(book.first[town]==a and not book.rides(s,a,town))
				assert(s.book_pair(a,town) and s.dispatch()>0 and book.first[town]==a)
				assert(not s.register.entries[0].charges.has("Cider order"))
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.restore(SLOT)==1 and s.cider.first==[a,a,a] and s.cider.tasted==book.tasted)
			assert(s.cider.omit==([-1,-1,-1] if reverse else [skip,skip,skip]))
			book = s.cider
			for town in [2,0,1]:
				assert(s.book_pair(b,town) and book.rides(s,b,town))
				var pay: int = s.quote()
				assert(s.dispatch()==pay and s.register.entries[0].charges["Cider order"]==12)
				var blend: int = town*3+skip
				assert(book.tasted & (1<<blend) and book.first[town]==book.CLOSED and book.omit[town]==-1)
				assert(s.register.entries[0].notes.any(func(note): return book.BLENDS[blend][0] in note))
				assert(book.count(town)==(3 if reverse else skip+1))
		assert(book.count()==9 and book.filled()==6)
	assert(check_platform_supper(s))
	for bad in [null, [], [6,0,0,1,2],[0,8,1,0,2],[0,0,0,1,2],[1,-1,2,2,2],[0,0,true,0,2]]:
		book = preload("res://cider_orders.gd").new()
		book.restore(bad)
		assert(book.index==-1)
	return true

func check_marks(s) -> bool:
	var path := SLOT+".marks"
	var album = preload("res://postmarks.gd").new()
	for bad in [null,512,true,-1,"9",[]]:
		album.restore(bad)
		assert(album.mask==0)
	# Verify the suggested leg and distance against every possible next
	# bag, including collections that require a repeated route.
	var plans := []
	for mask in 512:
		album.mask = mask
		for town in 3:
			var plan: Vector2i = album.plan(town)
			assert(plan.y>=9-album.count())
			if mask==0: assert(plan.y==9)
			if mask==511: assert(plan==Vector2i(-1,0))
			plans.append(plan)
	for mask in 511:
		for town in 3:
			var plan: Vector2i = plans[mask*3+town]
			assert(plan.x/3==town)
			for dest in 3:
				var route := town*3+dest
				var next: Vector2i = plans[(mask|(1<<route))*3+dest]
				assert(plan.y<=next.y+1)
				if plan.x==route: assert(plan.y==next.y+1)
	assert(s.donate(0,0) and s.select(1,1) and s.dispatch()>0 and s.postmarks.mask==1)
	assert(s.book_pair(1,1) and s.dispatch()>0 and s.postmarks.mask==1)
	assert(s.book_pair(0,0) and s.dispatch()>0 and s.postmarks.mask==1)
	assert(not s.register.entries[0].notes.any(func(line): return "Postmark" in line))
	for i in 8:
		var key: int = s.postmarks.plan(s.mail_town).x
		assert(s.book_pair(key/3,key%3) and s.dispatch()>0)
		assert(s.register.entries[0].notes.any(func(line): return s.postmarks.CARDS[key][0] in line))
		assert(s.save_game(path,1)==OK and s.restore(path)==1)
		assert(s.postmarks.count()==i+2 and s.mail_town==key%3)
	assert(s.postmarks.mask==511)
	var visit_days := {}
	for i in [4,3,0,5,2,1]:
		s.postmarks.rounds.active = i
		for step in 3:
			var book = s.postmarks.rounds
			assert(book.active==i and book.dates[i].size()==step)
			var key: int = book.leg(i,step)
			if step==1:
				var detour: int = 3-s.mail_town-key%3
				assert(s.book_pair(s.mail_town,detour) and s.dispatch()>0)
				assert(book.dates[i].size()==step)
			if key/3!=s.mail_town:
				assert(book.next(i,s.mail_town)==s.mail_town*3+key/3)
				assert(s.book_pair(s.mail_town,key/3) and s.dispatch()>0)
				assert(book.dates[i].size()==step)
			assert(book.pending(s,key/3,key%3))
			assert(s.book_pair(key/3,key%3))
			var price: int = s.quote()
			var day: int = s.day
			assert(s.dispatch()==price and book.dates[i][step]==day)
			assert(book.note(i,step) in s.register.entries[0].notes)
			assert(not visit_days.has(day))
			visit_days[day] = true
			assert(s.save_game(path,1)==OK and s.restore(path)==1)
			assert(s.postmarks.rounds.dates==book.dates and s.postmarks.rounds.active==book.active)
		assert(s.postmarks.rounds.active==-1 and s.postmarks.rounds.stars() & (1<<i))
	assert(visit_days.size()==18 and s.postmarks.rounds.stars()==63)
	for bad in [null,[2],[-1,[],[],[],[],[],[s.day]],[-1,[4],[4],[],[],[],[]],[0,[1,2,3],[],[],[],[],[]],[-1,[s.day-1],[],[],[],[],[]]]:
		var rejected = preload("res://round_letters.gd").new()
		rejected.restore(s,bad)
		assert(rejected.active==-1 and rejected.dates==[[],[],[],[],[],[]])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return true

func check_workroom() -> bool:
	var path := SLOT+".work"
	var letters := {}
	for room in 3:
		for p in 3:
			var s = Service.new()
			assert(s.restore(SLOT)==1)
			s.funds = 900
			assert(s.furnish(room))
			var f: int = s.hotel.shipment(room)
			var i := 3*room+p
			for visit in 2:
				for route in [[room,f],[p,f]]:
					assert(s.select(0,route[0]) and s.select(1,route[1]) and s.dispatch()>0)
				assert(s.hotel.rooms[room]==s.hotel.PACKED)
				assert(s.hotel.making[room]==(-1 if visit==0 else i))
				if visit: assert(s.hotel.WORKS[i][0] in s.hotel.letter(room))
				if visit==0:
					assert(s.select(0,room) and s.select(1,f) and s.dispatch()>0)
			assert(s.donate(1,room) and s.select(1,f) and s.dispatch()>0)
			assert(s.hotel.making[room]==i and s.save_game(path,1)==OK)
			for home in 3:
				assert(s.restore(path)==1 and s.hotel.making[room]==i)
				assert(s.select(0,room) and s.select(1,home) and s.dispatch()>0)
				assert(s.hotel.homes[i]==home and s.hotel.finished(room)==1)
				var note: String = s.hotel.THANKS[i][s.hotel.homes[i]]
				assert(not note.is_empty() and not letters.has(note))
				letters[note] = true
				assert(s.hotel.making[room]==-1 and s.hotel.stays[room]==2)
				assert(s.save_game(path+".home",1)==OK and s.restore(path+".home")==1)
				assert(s.hotel.homes[i]==home)
				s.hotel.settle(room,f)
				s.hotel.settle(p,f)
				assert(s.hotel.making[room]==-1)
				s.hotel.settle(room,(home+1)%3)
				assert(s.hotel.homes[i]==home)
	assert(letters.size()==27)
	var inn = preload("res://hotel.gd").new()
	var pages := {}
	for room in 3:
		for a in 3:
			for b in 3:
				for c in 3:
					var guest = preload("res://hotel.gd").new()
					guest.stays[room] = 1
					guest.rooms[room] = guest.READY
					for i in 3:
						guest.settle(room,0)
						guest.settle(i,guest.shipment(room))
						assert(guest.last_page(room)==-1)
						var projected: int = guest.last_page(room,[a,b,c][i])
						assert(guest.last_page(room)==-1)
						var receipt: String = guest.settle(room,[a,b,c][i])
						assert(projected==guest.last_page(room))
						assert(("New guestbook page" in receipt)==(i==2))
					var expected := a if a==b or a==c else (b if b==c else 3)
					assert(guest.last_page(room)==expected)
					inn.stays[room] = 4
					inn.restore_work([guest.making,guest.homes])
					assert(inn.last_page(room)==expected)
					pages[inn.LAST_PAGES[room][expected]] = true
	assert(pages.size()==12)
	inn.homes = [-1,-1,-1,-1,-1,-1,-1,-1,-1]
	inn.rooms = [inn.PACKED,inn.VISITING,inn.READY]
	inn.stays = [1,1,1]
	var blank: Array = inn.homes.duplicate()
	for bad in [null,[],[null,blank],[[3,-1,-1],blank],[[0,-1,-1],[0]],[[true,-1,-1],blank],[[-1,4,-1],blank],[[0,-1,-1],[0,-1,-1,-1,-1,-1,-1,-1,-1]]]:
		inn.restore_work(bad)
		assert(inn.making==[-1,-1,-1] and inn.homes==blank)
	inn.restore_work([[2,-1,-1],blank])
	inn.settle(0,2)
	assert(inn.homes[2]==2 and inn.making==[-1,3,-1])
	for file in [path,path+".home"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	return true

func check_tomorrow():
	for key in 9:
		var line = Service.new()
		assert(line.book_pair(1,2) and line.serve(2) and line.dispatch()==27)
		assert(line.improve())
		var future = line.next_day(key)
		assert(line.day==2 and line.stamps==[0,0,0] and line.charter.held==[0,1,2])
		assert(line.manifest==[-1,-1] and line.register.entries.size()==1)
		assert(line.book_pair(key/3,key%3) and line.serve(2) and line.dispatch()>0)
		assert(future.day==line.day and future.funds==line.funds and future.level==line.level)
		assert(future.stamps==line.stamps and future.charter.held==line.charter.held)
		for route in 9:
			var p := route/3
			var f := route%3
			assert(future.pair_quote(p,f)==line.pair_quote(p,f))
			assert(future.request(0,p)==line.request(0,p) and future.request(1,f)==line.request(1,f))
			var actual = Service.new()
			assert(actual.book_pair(1,2) and actual.serve(2) and actual.dispatch()==27 and actual.improve())
			assert(actual.book_pair(key/3,key%3) and actual.serve(2) and actual.dispatch()>0)
			assert(actual.book_pair(p,f) and actual.serve(2) and actual.dispatch()==future.pair_quote(p,f))
			var awards: Array = future.charter.awards(future,p,f)
			for town in 3:
				assert(actual.stamps[town]==future.stamps[town]+int(actual.TOWNS[town] in awards))
	var s = Service.new()
	assert(s.book_pair(1,2))
	s.penciled = [2,7]
	assert(s.save_game(SLOT,1)==OK)
	var copy = Service.new()
	assert(copy.try_restore(SLOT)==1 and copy.reminder(1)==7)
	assert(not copy.planned_build())
	assert(copy.select(0,0) and copy.penciled.is_empty())
	s.penciled.append(0)
	assert(s.save_game(SLOT,1)==OK)
	assert(copy.try_restore(SLOT)==1 and copy.planned_build() and copy.reminder(1)==7)
	assert(copy.level==0 and copy.funds==0)
	assert(copy.select(0,0) and copy.penciled.is_empty())
	assert(s.serve(2) and s.dispatch()==27 and s.reminder()==7)
	assert(s.save_game(SLOT,2)==OK)
	assert(copy.try_restore(SLOT)==2 and copy.reminder()==7 and copy.done==0)
	assert(copy.planned_build() and copy.level==0 and copy.funds==27)
	assert(copy.improve() and copy.reminder()==7 and copy.pair_quote(2,1)==25)
	assert(not copy.planned_build() and copy.funds==11 and copy.penciled==[2,7])
	assert(copy.book_pair(0,0) and copy.serve(2) and copy.dispatch()>0 and copy.penciled.is_empty())
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	for bad in [[1,7],[2,9],[3,1],[4,0],[2,false],-1,"7"]:
		data.set_value("station","penciled",bad)
		assert(data.save(SLOT)==OK)
		assert(copy.try_restore(SLOT)==2 and copy.penciled.is_empty())

func check_bluff_street() -> bool:
	var s = Service.new()
	for i in 6:
		assert(s.book_pair(i%3,i%3) and s.serve(2) and s.dispatch()>0)
		if i in [0,2,5]: assert(s.improve())
	assert(s.level==3 and s.bluff_street.count()==0)
	for last in 5:
		var source = s
		for step in 5:
			var i := (last+1+step)%5
			var key: int = source.bluff_street.TRAINS[i]
			assert(source.book_pair(key/3,key%3) and source.serve(2))
			assert(source.bluff_street.pending(source)==i)
			var stamp: int = source.day
			var cash: int = source.funds+source.quote()
			assert(source.dispatch(true)>0)
			assert(source.funds==cash and source.bluff_street.dates[i]==stamp)
			assert(source.register.entries[0].notes[0].contains(source.bluff_street.SHOPS[i]))
			assert(source.save_game(SLOT,2)==OK)
			var next = Service.new()
			assert(next.try_restore(SLOT)==2 and next.bluff_street.dates==source.bluff_street.dates)
			assert(next.bluff_street.count()==step+1)
			source = next
		assert(source.bluff_street.dates.find(source.bluff_street.dates.max())==last)
		if last==4: assert(check_return_parcels(source))
		var dates: Array = source.bluff_street.dates.duplicate()
		assert(source.book_pair(0,0) and source.serve(2) and source.dispatch(true)>0)
		assert(source.bluff_street.dates==dates)
		s = Service.new()
		s.level = 3
		s.day = 7
		s.stamps = [2,2,2]
	var store = Service.new()
	store.level = 2
	store.day = 9
	for data in [[4,0,4,0,0],[0,0,0,7,0],[0,9,0,0,0],[3,0,0,0,0],["map",0,0,0,0]]:
		store.bluff_street.restore(store,data)
		assert(store.bluff_street.count()==0)
	store.bluff_street.restore(store,[4,6,7,0,0])
	assert(store.bluff_street.count()==3)
	return true

func check_return_parcels(s) -> bool:
	for i in 5:
		var key: int = s.bluff_street.TRAINS[i]
		var courier: int = s.parcels.COURIERS[i]
		for town in [2,1]:
			var sent: int = s.parcels.total()
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			assert(s.parcels.pickup(s)==i)
			s.district.pledge = 0
			assert(s.parcels.pickup(s)==-1)
			s.district.pledge = -1
			assert(s.dispatch()>0 and s.parcels.waiting()==-1)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var cash: int = s.funds+s.quote()
			assert(s.dispatch(true)>0 and s.funds==cash and s.parcels.waiting()==i)
			assert(s.save_game(SLOT,2)==OK)
			var copy = Service.new()
			assert(copy.try_restore(SLOT)==2 and copy.parcels.ledger==s.parcels.ledger)
			s = copy
			assert(s.book_pair(0,0) and s.serve(2) and s.dispatch(true)>0)
			assert(s.book_pair(3-courier,town) and s.serve(2) and s.dispatch()>0)
			if town==1:
				assert(s.book_pair(courier,2) and s.serve(2) and s.dispatch()>0)
			assert(s.parcels.waiting()==i and s.parcels.total()==sent)
			assert(s.book_pair(courier,town) and s.serve(2))
			var date: int = s.day
			assert(s.dispatch()>0 and s.parcels.stamp(i,town)==date)
			assert(s.parcels.total()==sent+1 and s.parcels.waiting()==-1)
			assert(s.register.entries[0].notes[0].contains(s.bluff_street.OWNERS[i]))
			assert(s.save_game(SLOT,2)==OK)
			var loaded = Service.new()
			assert(loaded.try_restore(SLOT)==2 and loaded.parcels.ledger==s.parcels.ledger)
			s = loaded
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(true)>0)
		assert(s.parcels.full(i) and s.parcels.waiting()==-1)
	assert(s.parcels.total()==10)
	assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0)
	assert(s.juniper.count()==0)
	for job in [3,1,0,2,3]:
		var route_id: int = s.juniper.KEYS[job]
		assert(s.book_pair(route_id/3,route_id%3) and s.serve(2))
		s.district.pledge = 0
		assert(s.juniper.booking(s)==-1)
		s.district.pledge = -1
		var stamp: int = s.juniper.dates[job] if s.juniper.dates[job] else s.day
		assert(s.juniper.booking(s)==job and s.dispatch(true)>0)
		assert(s.juniper.dates[job]==stamp)
		var resumed = Service.new()
		assert(s.save_game(SLOT,2)==OK and resumed.try_restore(SLOT)==2)
		assert(resumed.juniper.dates==s.juniper.dates)
		s = resumed
	assert(s.juniper.count()==4 and s.juniper.party()==1)
	var first_guest: int = s.juniper.guests[3]
	assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0 and s.juniper.party()==1)
	for guest in [2,0,3,1]:
		var invitation: int = s.juniper.KEYS[guest]
		assert(s.book_pair(invitation/3,invitation%3) and s.serve(2))
		assert(s.dispatch(true)>0)
		assert(s.juniper.guests[guest]==(first_guest if guest==3 else s.day-1))
		var copied = Service.new()
		assert(s.save_game(SLOT,1)==OK and copied.try_restore(SLOT)==1)
		assert(copied.juniper.guests==s.juniper.guests)
		s = copied
	assert(s.juniper.party()==4 and s.register.entries[0].notes.has("Rosa’s picnic portrait    •    6 → Juniper Halt"))
	assert(s.juniper.signatures()==0)
	assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0 and s.juniper.signatures()==0)
	var local_day: int = s.day-1
	var stamps := [0,0,0,0]
	for i in [1,3,1,0,2]:
		var key: int = s.juniper.KEYS[i]
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		if not stamps[i]: stamps[i] = s.day
		assert(s.dispatch(true)>0)
		assert(s.juniper.signed_on==stamps)
		var saved = Service.new()
		assert(s.save_game(SLOT,1)==OK and saved.try_restore(SLOT)==1)
		assert(saved.juniper.signed_on==stamps)
		s = saved
	for bad_dates in [[local_day,0,0,0],s.juniper.guests,[0,0,s.day,0],[0,stamps[1],stamps[1],0],[stamps[1],0,0,0]]:
		var invalid = preload("res://juniper.gd").new()
		invalid.guests = s.juniper.guests
		invalid.restore_print(s,bad_dates)
		assert(invalid.signatures()==0)
	for corrupt in [[],[first_guest,first_guest,0,0],[s.day,0,0,0],[s.juniper.dates[0],0,0,0]]:
		var partial = preload("res://juniper.gd").new()
		partial.restore(s,s.juniper.dates)
		partial.restore_guests(s,corrupt)
		assert(partial.count()==4 and partial.party()==0)
	for malformed in [[1],[1,0,0,0],[s.day,0,0,0],[s.day-1,s.day-1,0,0]]:
		var halt = preload("res://juniper.gd").new()
		halt.restore(s,malformed)
		assert(halt.count()==0)
	var start: int = s.bluff_street.dates.max()+1
	var valid := [0,start,start+1,1]
	for bad in [[0],[[0,start,0,1]],[[5,start,0,0]],[[0,start,start,2]],[[0,s.day,0,0]],
			[[0,start-1,0,0]],[valid,[0,start+2,start+3,1]],[[1,start,0,0],[2,start+2,0,0]],
			[valid,[0,start+2,start+3,2],[0,start+4,0,0]]]:
		var rejected = preload("res://bluff_parcels.gd").new()
		rejected.restore(s,bad)
		assert(rejected.ledger.is_empty())
	assert(s.juniper.badge.is_empty())
	for maker in 4:
		assert(s.save_game(SLOT,1)==OK)
		var trip = Service.new()
		assert(trip.try_restore(SLOT)==1 and trip.juniper.badge.is_empty())
		trip.juniper.badge = [0,0,0,0]
		var key: int = trip.juniper.KEYS[maker]
		assert(trip.book_pair(key/3,key%3) and trip.serve(2) and trip.dispatch()>0)
		assert(trip.juniper.namesake()==-1)
		var local: int = trip.day-1
		var fake := [0,0,0,0]
		fake[maker] = local
		var rejected = preload("res://juniper.gd").new()
		rejected.signed_on = trip.juniper.signed_on
		for bad in [fake,[local,local,0,0],[0,trip.day,0,0],stamps,[0]]:
			rejected.restore_badge(trip,bad)
			assert(rejected.badge.is_empty())
		for offset in [0,0,1,2,3]:
			var i: int = (maker+offset)%4
			var k: int = trip.juniper.KEYS[i]
			var day: int = trip.juniper.badge[i] if trip.juniper.badge[i] else trip.day
			assert(trip.book_pair(k/3,k%3) and trip.serve(2))
			var fare: int = trip.quote()
			assert(trip.dispatch(true)==fare)
			assert(trip.save_game(SLOT,1)==OK)
			trip = Service.new()
			assert(trip.try_restore(SLOT)==1)
			assert(trip.juniper.namesake()==maker and trip.juniper.badge[i]==day)
			assert(trip.juniper.pieces()==offset+1 and trip.juniper.work(i)=="")
		assert(check_torn_tags(trip,maker))
	return true

func check_torn_tags(trip, maker: int) -> bool:
	var first = trip.juniper.torn
	assert(first.next_case(trip.juniper)==maker)
	for step in 4:
		var i: int = (maker+[0,2,3,1][step])%4
		var key: int = trip.juniper.KEYS[i]
		var other: int = trip.juniper.KEYS[(i+1)%4]
		var tags = trip.juniper.torn
		assert(tags.next_case(trip.juniper)==i and tags.checked==-1)
		assert(trip.book_pair(key/3,key%3) and trip.serve(2) and trip.dispatch(true)>0)
		assert(tags.total()==step)
		tags.checked = i
		assert(trip.juniper.load_name(i)==tags.ITEMS[i])
		assert(trip.book_pair(other/3,other%3) and trip.serve(2) and trip.dispatch(true)>0)
		assert(trip.book_pair(key/3,key%3) and trip.serve(2) and trip.dispatch()>0)
		assert(tags.total()==step and tags.checked==i)
		var fake: Array = tags.dates.duplicate()
		fake[i] = trip.day-1
		for bad in [fake+[0],tags.dates+[(i+1)%4+1],tags.dates+[9],tags.dates,["",1,2,3,4]]:
			var rejected = preload("res://torn_tags.gd").new()
			rejected.restore(trip,bad)
			assert(rejected.total()==0 and rejected.checked==-1)
		assert(trip.save_game(SLOT,1)==OK)
		trip = Service.new()
		assert(trip.try_restore(SLOT)==1 and trip.juniper.torn.checked==i)
		assert(trip.book_pair(key/3,key%3) and trip.serve(2))
		var fare: int = trip.quote()
		assert(trip.dispatch(true)==fare and tags.note(i) in trip.register.entries[0].notes)
		assert(trip.save_game(SLOT,1)==OK)
		trip = Service.new()
		assert(trip.try_restore(SLOT)==1)
		assert(trip.juniper.torn.checked==-1 and trip.juniper.torn.total()==step+1)
		assert(trip.juniper.torn.dates[i]==trip.day-1)
	assert(trip.juniper.torn.next_case(trip.juniper)==-1)
	assert(check_calls(trip,maker,1))
	assert(check_calls(trip,maker,2))
	return true

func check_calls(source, maker: int, turn: int) -> bool:
	assert(source.save_game(SLOT,1)==OK)
	var trip = Service.new()
	assert(trip.try_restore(SLOT)==1)
	var plan := [maker,maker^turn,maker^3,maker^(3^turn)]
	for step in 4:
		var chapter = trip.juniper.calls
		assert(chapter.fits(plan[step]))
		chapter.order.append(plan[step])
		assert(not chapter.fits(plan[step]) and not chapter.fits(plan[step]^3))
		assert(trip.save_game(SLOT,1)==OK)
		trip = Service.new()
		assert(trip.try_restore(SLOT)==1 and trip.juniper.calls.order==plan.slice(0,step+1))
	var music = trip.juniper.calls.tune()
	assert(not music.loop and not music.shuffle and is_equal_approx(music.get_length(),4.))
	for step in 4:
		var chapter = trip.juniper.calls
		var i: int = plan[step]
		assert(chapter.pending()==i and music.get_list_stream(step)==chapter.CALLS[i])
		var key: int = trip.juniper.KEYS[i]
		var other: int = trip.juniper.KEYS[i^1]
		assert(trip.book_pair(other/3,other%3) and trip.serve(2) and trip.dispatch(true)>0)
		assert(trip.book_pair(key/3,key%3) and trip.serve(2) and trip.dispatch()>0)
		assert(chapter.days.size()==step)
		assert(trip.book_pair(key/3,key%3) and trip.serve(2) and trip.dispatch(true)>0)
		assert(chapter.note(i) in trip.register.entries[0].notes)
		assert(trip.save_game(SLOT,1)==OK)
		trip = Service.new()
		assert(trip.try_restore(SLOT)==1 and trip.juniper.calls.days.size()==step+1)
		assert(trip.juniper.calls.days.back()==trip.day-1)
	assert(trip.juniper.calls.pending()==-1)
	for bad in [[[1,2],[]],[[1,1],[]],[[4],[]],[plan,[trip.day]],[[0],[1]],[plan,[trip.day-2]],["x",[]],[plan,[1,2]]]:
		var rejected = preload("res://juniper_calls.gd").new()
		rejected.restore(trip,bad)
		assert(rejected.order.is_empty())
	return true

func check_orchard() -> bool:
	var s = Service.new()
	for visit in 3:
		assert(s.book_pair(1,1) and s.serve(2) and s.dispatch(false,visit==2)>0)
	assert(s.stamps[1]==3 and s.orchard.count()==0)
	for west in [false,true]:
		assert(s.book_pair(1,0) and s.serve(2) and s.dispatch(west)>0)
		assert(not s.orchard.count())
	for key in [7,4,4,1,5,3]:
		assert(s.book_pair(key/3,key%3) and s.serve(2))
		var expected: Array = s.orchard.picking(s)
		var previous: int = s.orchard.count()
		var day: int = s.day
		var revenue: int = s.quote()
		assert(s.dispatch(false,true)==revenue)
		assert(s.orchard.count()==previous+expected.size())
		for i in expected:
			assert(s.orchard.dates[i]==day and s.orchard.FRUIT[i] in s.register.entries[0].notes[0])
		assert(s.save_game(SLOT,1)==OK)
		var copy = Service.new()
		assert(copy.try_restore(SLOT)==1 and copy.orchard.dates==s.orchard.dates)
		assert(copy.orchard.order==s.orchard.order)
		s = copy
	assert(s.orchard.order==[5,2,3,1,4,0])
	var mix: Array = s.orchard.order.duplicate()
	mix.reverse()
	s.orchard.order = mix
	assert(s.save_game(SLOT,1)==OK and s.try_restore(SLOT)==1)
	assert(s.orchard.order==mix)
	var data := ConfigFile.new()
	assert(data.load(SLOT)==OK)
	data.set_value("station","apple_tune",[0,1,2,3,4,4])
	assert(data.save(SLOT)==OK and s.try_restore(SLOT)==1)
	assert(s.orchard.order==[5,2,3,1,4,0])
	for invalid in [[11,9,7,0,10,6],[11,9,7,7,10,3],[9,11,7,7,10,6],[],false]:
		data.set_value("station","orchard",invalid)
		assert(data.save(SLOT)==OK and s.try_restore(SLOT)==1)
		assert(s.orchard.count()==0 and s.orchard.order.is_empty())
	DirAccess.remove_absolute(SLOT)
	return true

func check_exchange() -> bool:
	for order in [[2,6,5,7],[7,5,6,2],[6,5,2,7]]:
		var s = Service.new()
		assert(s.book_pair(2,2) and s.serve(2) and s.dispatch()>0)
		assert(s.book_pair(0,2) and s.serve(2) and s.dispatch()>0)
		assert(s.exchange.dates.count(0)==4)
		s.concert = [0,2,2,1,1,0,1,0]
		for route in order:
			var slot: int = s.exchange.ROUTES.find(route)
			var today: int = s.day
			assert(s.book_pair(route/3,route%3) and s.serve(2))
			s.district.pledge = 0
			s.exchange.travel(s,[])
			s.district.pledge = -1
			assert(not s.exchange.dates[slot])
			var quote: int = s.quote()
			assert(s.dispatch()==quote and s.exchange.dates[slot]==today)
			assert("Silver Bend" in s.register.entries[0].notes[0])
			assert(s.save_game(SLOT,1)==OK)
			var copy = Service.new()
			assert(copy.try_restore(SLOT)==1 and copy.exchange.dates==s.exchange.dates)
			s = copy
			assert(s.book_pair(route/3,route%3) and s.serve(2) and s.dispatch()>0)
			assert(s.exchange.dates[slot]==today)
		assert(s.exchange.ready(0) and s.exchange.ready(1))
		var cfg := ConfigFile.new()
		assert(cfg.load(SLOT)==OK)
		for invalid in [false,[2,2,3,4],[0,0,0,s.day],[1,0,0,0],[-1,0,0,0],[0],["two",0,0,0]]:
			cfg.set_value("station","musicians",invalid)
			assert(cfg.save(SLOT)==OK and s.try_restore(SLOT)==1)
			assert(s.concert.size()==8 and s.exchange.dates.count(0)==4)
	return true

func check_little() -> bool:
	var versions := []
	for mode in 8:
		var s = Service.new()
		s.level = 3
		s.stamps = [3,3,3]
		s.day = 10
		for i in 3:
			var first := 1-((mode>>i)&1)
			for p in [first,first,1-first]:
				var n: int = s.little.dates.size()
				assert(s.book_pair(p,1-p) and s.serve(2) and s.dispatch()>0)
				assert(s.little.dates.size()==n)
				assert(s.book_pair(p,1-p) and s.serve(2))
				s.district.pledge = 0
				assert(s.little.ticket(s)=="")
				s.district.pledge = -1
				var price: int = s.quote()
				assert(s.dispatch(true,true)==price)
				assert(s.little.dates.size()==2*i+(1 if p==first else 2))
				assert(s.save_game(SLOT,1)==OK)
				var copy = Service.new()
				assert(copy.try_restore(SLOT)==1 and copy.little.dates==s.little.dates)
				s = copy
			assert(s.little.count()==i+1 and s.little.pattern(i)==2*i+((mode>>i)&1))
		var tune = s.little.score()
		assert(tune.get_length()==12. and not tune.data in versions)
		versions.append(tune.data)
		s.little.flips = 7
		assert(s.save_game(SLOT,1)==OK and s.try_restore(SLOT)==1 and s.little.flips==7)
		for i in 3: assert(s.little.pattern(i)==2*i+1-((mode>>i)&1))
		assert(s.book_pair(1,0) and s.serve(2) and s.dispatch(true,true)>0 and s.little.dates.size()==6)
	var cfg := ConfigFile.new()
	assert(cfg.load(SLOT)==OK)
	for raw in [[4,5],[5,-5],[5,-4],[-2,5],[0],[999],false,["4"],[4,-5,6,-7,8,-9,10]]:
		cfg.set_value("station","clockwork",raw)
		assert(cfg.save(SLOT)==OK)
		var s = Service.new()
		assert(s.try_restore(SLOT)==1 and s.little.dates.is_empty() and s.little.flips==0)
	return true

func check_school_requests() -> bool:
	var s = Service.new()
	s.level = 3
	s.stamps = [3,3,3]
	s.day = 10
	for i in 3:
		for p in [1,0]:
			assert(s.book_pair(p,1-p) and s.serve(2) and s.dispatch(true,true)>0)
	var book = s.little
	var requests = book.requests
	for i in [2,0,1]:
		var before: int = requests.count()
		book.flips = requests.PATTERNS[i]^1
		assert(s.book_pair(1,i) and s.serve(2) and requests.pending(s)<0)
		assert(s.dispatch(false,true)>0 and requests.count()==before)
		book.flips ^= 1
		assert(s.book_pair(1,(i+1)%3) and s.serve(2) and requests.pending(s)<0)
		assert(s.dispatch(false,true)>0 and requests.count()==before)
		assert(s.book_pair(1,i) and s.serve(2))
		s.district.pledge = 0
		assert(requests.pending(s)<0)
		s.district.pledge = -1
		assert(s.dispatch()>0 and requests.count()==before)
		if i==0:
			assert(s.book_pair(1,i) and s.serve(2) and s.dispatch(true,true)>0 and requests.count()==before)
		assert(s.book_pair(1,i) and s.serve(2) and requests.pending(s)==i)
		var day: int = s.day
		assert(s.dispatch(false,true)==s.register.total(0) and requests.days[i]==day)
		assert(requests.receipt(i) in s.register.entries[0].notes)
		assert(s.book_pair(1,i) and s.serve(2) and requests.pending(s)<0)
		assert(s.dispatch(false,true)>0 and requests.days[i]==day)
		assert(s.save_game(SLOT,1)==OK)
		var copy = Service.new()
		assert(copy.try_restore(SLOT)==1 and copy.little.requests.days==requests.days)
		assert(copy.little.requests.voices==requests.voices)
	assert(requests.voices==7)
	var unique := {}
	for mode in 8:
		book.flips = mode
		for voices in 8:
			requests.voices = voices
			var song = book.score()
			assert(song.get_length()==12. and song.stereo and song.mix_rate==24000)
			unique[hash(song.data)] = true
	assert(unique.size()==64)
	requests.voices = 2
	assert(s.save_game(SLOT,1)==OK and s.try_restore(SLOT)==1 and s.little.requests.voices==2)
	var cfg := ConfigFile.new()
	assert(cfg.load(SLOT)==OK)
	for raw in [false,[10,0,0],[16,16,0],[s.day,0,0],[0,"x",0],[0,0,s.day-1]]:
		cfg.set_value("station","school_visits",raw)
		assert(cfg.save(SLOT)==OK and s.try_restore(SLOT)==1)
		assert(s.little.count()==3 and not s.little.requests.count() and not s.little.requests.voices)
	return true

func check_dock_chimes() -> bool:
	for order in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,1,0],[2,0,1]]:
		var s = Service.new()
		for i in 6:
			assert(s.book_pair(i%3,i%3) and s.serve(2) and s.dispatch()>0)
			if i in [0,2,5]: assert(s.improve())
		assert(s.book_pair(2,0) and s.serve(2) and s.dispatch(true)>0)
		assert(s.bluff_street.dates[2]==7 and not s.bluff_street.pipes.count())
		assert(s.book_pair(1,0) and s.serve(2) and s.dispatch()>0)
		assert(not s.bluff_street.pipes.count())
		var expected := []
		for i in order:
			assert(s.book_pair(i,0) and s.serve(2))
			s.district.pledge = 0
			s.bluff_street.pipes.deliver(s,[])
			assert(not s.bluff_street.pipes.dates[i])
			s.district.pledge = -1
			var today: int = s.day
			assert(s.dispatch(true,i==1)>0)
			assert(s.bluff_street.pipes.dates[i]==today)
			expected.append(i)
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1 and s.bluff_street.pipes.tune()==expected)
			assert(s.book_pair(i,0) and s.serve(2) and s.dispatch(true)>0)
			assert(s.bluff_street.pipes.dates[i]==today)
			var score = s.bluff_street.pipes.recording()
			if expected.size()<3: assert(score==null)
			else:
				assert(score.resource_path=="res://audio/brass_%d%d%d.ogg"%order)
				assert(absf(score.get_length()-20.)<.01 and not score.loop)
		for bad in [false,[1,2],[7,0,0],[0,s.day,0],[8,0,0],[9,9,9],[0,-1,0],[9.,0,0]]:
			var restored = preload("res://dock_chimes.gd").new()
			restored.restore(s,bad)
			assert(not restored.count())
	DirAccess.remove_absolute(SLOT)
	return true

func work_sample(stage: int):
	var s = Service.new()
	s.day = 60
	if stage==0:
		s.charter.held = [1,2,0]
		return s
	s.level = 3
	s.stamps = [3,3,3]
	s.concert = [0,1,0,1,2,1,0,1]
	if stage>=2: s.bluff_street.dates = [4,5,6,7,8]
	if stage==3: s.parcels.ledger = [[0,15,0,0]]
	if stage>=4:
		for i in 5:
			for town in [1,2]:
				var day: int = 9+4*i+2*(town-1)
				s.parcels.ledger.append([i,day,day+1,town])
	if stage==6: s.juniper.guests = [34,35,36,37]
	if stage>=5:
		s.juniper.dates = [30,31,32,33]
		s.little.dates = [10,-11,12,-13,14,-15]
		s.little.flips = 5
	return s

func work_count(s) -> int:
	return (s.stamps[0]+s.stamps[1]+s.stamps[2]+s.bluff_street.count()+s.bluff_street.pipes.count()
		+s.parcels.total()+s.parcels.ledger.size()+s.juniper.count()+s.juniper.party()+s.juniper.signatures()
		+s.little.dates.size()+s.little.requests.count()+s.orchard.count()+s.packing.dates.size()+4-s.exchange.dates.count(0))

func check_branch_jobs() -> bool:
	var board = preload("res://branch_jobs.gd").new()
	var seen := {}
	var print_trip = work_sample(6)
	var book = print_trip.juniper
	for i in 4:
		var key: int = book.KEYS[i]
		print_trip.penciled = [print_trip.day,key]
		assert(book.print_ticket(print_trip)[0].signer==i)
		book.signed_on[i] = 42+i
		assert(book.print_ticket(print_trip).is_empty())
		book.signed_on[i] = 0
	print_trip.penciled = [print_trip.day,0]
	assert(book.print_ticket(print_trip).is_empty())
	print_trip.penciled = []
	assert(print_trip.book_pair(0,2) and book.print_ticket(print_trip).is_empty())
	for stage in 7:
		var sample = work_sample(stage)
		var rows = board.ranked(sample)
		assert(rows.size()>0 and sample.done==0 and sample.manifest==[-1,-1])
		for row in rows:
			var s = work_sample(stage)
			var before := work_count(s)
			assert(s.book_pair(row.key/3,row.key%3) and s.serve(2))
			var fare: int = s.quote()
			assert(s.dispatch(row.train in ["west","halt","limited"],row.train in ["east","limited"])==fare)
			assert(work_count(s)-before==row.items.size(),str(stage," ",row))
			seen[row.train] = true
	var garden = work_sample(1)
	garden.level = 4
	garden.celebrated = true
	assert(garden.book_pair(1,2) and garden.serve(2) and garden.dispatch(false,true)>0)
	assert(garden.book_pair(2,1) and garden.serve(2) and garden.dispatch(false,true,false,false,true)>0)
	assert(garden.seeds.dates.is_empty())
	for i in 4:
		var count := 0
		for row in board.ranked(garden):
			if row.train!="flyer": continue
			count += 1
			seen[row.train] = true
			assert(i<4 and row.key==garden.seeds.PAIRS[i])
			var before: int = work_count(garden)-garden.players.prep.count(0)
			assert(garden.book_pair(row.key/3,row.key%3) and garden.serve(2))
			var fare: int = garden.quote()
			assert(garden.dispatch(false,true,false,false,true)==fare)
			assert(garden.seeds.dates.size()==i+1)
			assert(work_count(garden)-garden.players.prep.count(0)-before+1==row.items.size())
		assert(count==1)
	for invalid in [[61],[62,62],[62,63,64,65,66],[62,63,64,garden.day]]:
		var exchange = preload("res://seed_exchange.gd").new()
		exchange.restore(garden,invalid)
		assert(exchange.dates.is_empty())
	for key in [7,5,7]:
		var offers := 0
		for row in board.ranked(garden):
			if row.train!="flyer": continue
			assert(garden.seeds.lamp_job(row.key) in row.items)
			offers += 1
		assert(offers==2)
		var today: int = garden.day
		assert(garden.book_pair(key/3,key%3) and garden.serve(2))
		var fare: int = garden.quote()
		assert(garden.dispatch(false,true,false,false,true)==fare)
		assert(garden.seeds.lamps.back()==(today if key==5 else -today))
	assert(not board.ranked(garden).any(func(row): return row.train=="flyer"))
	var first: int = absi(garden.seeds.lamps[0])
	for invalid in [[first-1],[first,first],[first,-first],[garden.day],[first,first+1,first+2,first+3],["27"],null]:
		var flowers = preload("res://seed_exchange.gd").new()
		flowers.dates = garden.seeds.dates
		flowers.restore_lamps(garden,invalid)
		assert(flowers.lamps.is_empty())
	var flats = work_sample(3)
	flats.orchard.dates = [30,31,32,32,33,34]
	flats.orchard.order = flats.orchard.harvest_order()
	for stage in 4:
		var offers := 0
		for row in board.ranked(flats):
			if row.train!="flats": continue
			offers += 1
			seen.flats = true
			assert(stage<3 and row.key==flats.packing.PAIRS[stage])
			assert(flats.packing.WORK[stage] in row.items)
			var before: int = work_count(flats)
			assert(flats.book_pair(row.key/3,row.key%3) and flats.serve(2))
			var fare: int = flats.quote()
			assert(flats.dispatch(false,true,false,true)==fare)
			assert(flats.packing.dates.size()==stage+1 and work_count(flats)-before==row.items.size())
		assert(offers==int(stage<3))
	for column in 3:
		var mail = work_sample(1)
		for step in 4:
			mail.mailbag.selected = column
			var rows = board.ranked(mail).filter(func(r): return r.train=="canyon")
			assert(rows.size()==1 and rows[0].key==mail.mailbag.key(column))
			var row = rows.front()
			assert(row.items[0]==mail.mailbag.address(mail,column,step) and not row.has("voice"))
			seen.canyon = true
			assert(mail.book_pair(row.key/3,row.key%3) and mail.serve(2))
			var fare: int = mail.quote()
			assert(mail.dispatch(true,false,true)==fare and mail.mailbag.total()==step+1)
			assert(mail.mailbag.selected==-1)
		assert(not board.ranked(mail).any(func(r): return r.train=="canyon"))
		var orders = mail.mailbag.orders
		var key: int = orders.KEYS[column]
		var sign_job: String = "Hang "+orders.SIGNS[column]
		var offer = board.ranked(mail).filter(func(r): return r.train=="west" and sign_job in r.items)
		assert(offer.size()==1 and offer[0].key==key)
		assert(mail.book_pair(key/3,key%3) and mail.serve(2) and mail.dispatch(true)>0)
		assert(orders.dates[column]==mail.day-1)
		assert(not board.ranked(mail).any(func(r): return sign_job in r.items))
	assert(seen.size()==board.TRAINS.size())
	var s = work_sample(2)
	s.select(0,2)
	var rows = board.ranked(s)
	assert(rows.front().key/3==2 and rows.back().change and s.manifest==[2,-1])
	s.album.selected = 0
	assert(board.ranked(s).is_empty())
	s.album.selected = -1
	s.district.pledge = 0
	assert(board.ranked(s).is_empty())
	return true

func check_players() -> bool:
	var s = Service.new()
	for i in 9:
		assert(s.book_pair(i%3,i%3) and s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4)
	var board = preload("res://branch_jobs.gd").new()
	assert(s.book_pair(2,0) and s.serve(2) and s.dispatch(true)>0)
	assert(s.players.prep==[0,0])
	s.celebrated = true
	assert(s.book_pair(2,0) and s.serve(2) and s.dispatch()>0)
	assert(s.players.prep==[0,0])
	for production in 7:
		var show := production%3
		assert(s.players.play()==show and s.players.prep==[0,0])
		for i in ([0,1,2] if production<3 else [1,0,3]):
			var key: int = s.players.KEYS[show][i] if i<2 else [1,3][i-2]
			var train: String = ["west","east","limited","limited"][i]
			var choices := 0
			for row in board.ranked(s):
				if row.key==key and row.train==train:
					assert(s.players.title(i) in row.items)
					choices += 1
			assert(choices==1)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var day: int = s.day
			var fare: int = s.quote()
			assert(s.dispatch(i!=1,i!=0)==fare)
			assert(s.players.note(show,i) in s.register.entries[0].notes)
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1)
			if i<2: assert(s.players.prep[i]==day)
			else:
				var index: int = 2*show+i-2
				assert(s.players.dates[index]==day)
				var score = s.players.recording(index)
				assert(score.resource_path=="res://audio/play_%d_%d.ogg"%[show,i-2])
				assert(absf(score.get_length()-39.)<.01 and not score.loop)
				var duet = s.players.recording(index,true)
				if production<3:
					assert(s.players.recording(index+1)==null and duet==null)
				else:
					assert(duet.resource_path=="res://audio/play_%d_2.ogg"%show)
					assert(s.players.recording(index-1,true)==duet)
					assert(absf(duet.get_length()-39.)<.01 and not duet.loop)
	assert(not s.players.dates.has(0))
	for bad in [false,[1,2],[-1,0,0,0,0,0,0,0],[0,0,0,0,0,0,15,15],[0,0,0,0,0,0,s.day-1,0],[0,0,0,0,0,0,0,s.day]]:
		var restored = preload("res://traveling_players.gd").new()
		restored.restore(s,bad)
		assert(not restored.prep.max() and not restored.dates.max())
	DirAccess.remove_absolute(SLOT)
	return true

func check_mailbag() -> bool:
	var s = Service.new()
	s.day = 12
	s.level = 3
	s.stamps = [3,3,3]
	s.mailbag.selected = 0
	assert(s.mailbag.score()==null)
	# A single-stop train, or the wrong through booking, leaves the seal intact.
	for mail in [false,true]:
		assert(s.book_pair(0 if mail else 2,2 if mail else 0) and s.serve(2))
		assert(s.dispatch(true,false,mail)>0 and s.mailbag.selected==0 and not s.mailbag.total())
	for i in [2,0,1]:
		for j in 4:
			assert(s.mailbag.ready(s,i))
			s.mailbag.selected = i
			var key: int = s.mailbag.key(i)
			assert(s.book_pair(key/3,key%3) and s.serve(2) and s.mailbag.matches(s))
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1 and s.mailbag.selected==i and s.mailbag.matches(s))
			var fare: int = s.quote()
			assert(s.dispatch(true,false,true)==fare)
			assert(s.mailbag.selected==-1 and s.mailbag.dates[i].size()==j+1)
			assert(s.mailbag.PACKETS[i][j] in s.register.entries[0].notes[0])
			var archive = s.mailbag.dates
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1 and s.mailbag.dates==archive)
		assert(not s.mailbag.ready(s,i))
		var tune = s.mailbag.score()
		assert(tune.stream_count==s.mailbag.total()/4 and absf(tune.get_length()-16.)<.01)
		for part in tune.stream_count:
			assert(not tune.get_sync_stream(part).loop)
	assert(s.mailbag.total()==12 and not s.mailbag.orders.mask())
	for i in [2,0,1]:
		var key: int = s.mailbag.orders.KEYS[i]
		for west in [false,true]:
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var day: int = s.day
			var fare: int = s.quote()
			assert(s.dispatch(west)==fare)
			assert(s.mailbag.orders.dates[i]==(day if west else 0))
			if west:
				assert(s.mailbag.orders.entry(i) in s.register.entries[0].notes)
				if i==2: assert(s.bluff_street.dates[3]==day)
				var dates = s.mailbag.orders.dates
				assert(s.save_game(SLOT,1)==OK)
				s = Service.new()
				assert(s.try_restore(SLOT)==1 and s.mailbag.orders.dates==dates)
	assert(s.mailbag.orders.mask()==7)
	for bad in [[s.day,0,0],[s.day-1,0,0],[0,false,1],[s.day-1,s.day-1,0],[0,0,6]]:
		var orders = preload("res://trade_orders.gd").new()
		orders.restore(s,bad)
		assert(not orders.mask())
	for bad in [false,[[],[]],[[false],[],[]],[[3,2],[],[]],[[1,2,3,4,5],[],[]],[[1],[1],[]],[[s.day],[],[]],[[s.day-1],[],[]]]:
		var test = preload("res://canyon_letters.gd").new()
		test.restore(s,bad,0)
		assert(test.total()==0 and test.selected==-1)
	DirAccess.remove_absolute(SLOT)
	return true

func check_hill_post() -> bool:
	var board = preload("res://branch_jobs.gd").new()
	for order in ["ppff","pfpf","pffp","fppf","fpfp","ffpp"]:
		var s = Service.new()
		s.day = 20
		s.level = 4
		s.stamps = [3,3,3]
		assert(s.book_pair(2,0) and s.serve(2) and s.dispatch(true,false,true)>0)
		assert(s.mailbag.post.dates.is_empty())
		s.celebrated = true
		assert(s.book_pair(0,2) and s.serve(2) and s.dispatch(true)>0)
		assert(s.mailbag.post.dates.is_empty())
		s.mailbag.selected = 0 if order[0]=="p" else 1
		var days := []
		for car in order:
			var p := 2 if car=="p" else 0
			var kind := int(p==0)
			var post = s.mailbag.post
			var offers = board.ranked(s).filter(func(r): return r.train=="canyon")
			assert(offers.size()==2-post.counts().count(2))
			var row = offers.filter(func(r): return r.key==(6 if p else 2)).front()
			assert(row.voice==post.VOICES[kind][post.counts()[kind]])
			assert(post.entry(kind,post.counts()[kind]) in row.items)
			days.append(s.day if p else -s.day)
			assert(s.book_pair(p,2-p) and s.serve(2))
			var fare: int = s.quote()
			assert(s.dispatch(true,false,true)==fare and s.mailbag.post.dates==days)
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1 and s.mailbag.post.dates==days and s.mailbag.total()==1)
			if s.mailbag.post.counts()[int(p==0)]==2:
				assert(s.book_pair(p,2-p) and s.serve(2) and s.dispatch(true,false,true)>0)
				assert(s.mailbag.post.dates==days)
		assert(s.mailbag.post.order()==order)
		assert(check_arroyo(s))
		var song = load(s.mailbag.post.recording())
		assert(song.resource_path=="res://audio/penny_"+order+".ogg" and not song.loop)
		assert(absf(song.get_length()-16.)<.01)
		assert(preload("res://post_cues.gd").STAMPS[order].size()==19)
		for bad in [[1,2,3],[1,-1],[2,1],["1"],[0],[s.day],[-s.day],[-days[0]]]:
			var copy = preload("res://hill_post.gd").new()
			copy.restore(s,bad)
			assert(copy.dates.is_empty())
	return true

func check_arroyo(s) -> bool:
	var office = s.mailbag.post
	var letters = office.letters
	assert(letters.choices==[-1,-1,-1])
	var day: int = s.day
	var cash: int = s.funds
	for invalid in [null,[],[0,1],[0,-2,1],[1,"1",1],[0,2,1]]:
		letters.restore(s,invalid)
		assert(letters.choices==[-1,-1,-1])
	for job in [2,0,1]:
		var pick := int(office.dates[job]<0)
		assert(letters.select(office,job,pick))
		assert(not letters.select(office,job,1-pick))
		assert(office.recording(letters.TAKES[2*job+pick])!="")
		assert(s.save_game(SLOT,1)==OK)
		var loaded = Service.new()
		assert(loaded.try_restore(SLOT)==1)
		assert(loaded.mailbag.post.letters.choices==letters.choices)
		assert(loaded.funds==cash and loaded.day==day)
	var early = Service.new()
	early.mailbag.post.letters.restore(early,letters.choices)
	assert(not early.mailbag.post.letters.select(early.mailbag.post,0,1))
	assert(early.mailbag.post.letters.choices==[-1,-1,-1])
	return true

func last_connection(shop: int, destination: int, waiting: bool, fruit: int, after: bool):
	var s = work_sample(4)
	s.celebrated = after
	if after: s.level = 4
	s.parcels.ledger = s.parcels.ledger.filter(func(row): return row[0]!=shop or row[3]!=destination)
	if waiting: s.parcels.ledger.append([shop,35,0,0])
	s.orchard.dates = [30,31,32,32,33,34]
	for i in 6:
		if s.orchard.TRAINS[i]==fruit: s.orchard.dates[i] = 0
	s.orchard.order = s.orchard.harvest_order()
	return s

func check_last_connections() -> bool:
	var board = preload("res://branch_jobs.gd").new()
	for shop in 5:
		for town in [1,2]:
			for waiting in [false,true]:
				for fruit in [1,3,4,5,7]:
					for after in [false,true]:
						var sample = last_connection(shop,town,waiting,fruit,after)
						var key: int = sample.parcels.COURIERS[shop]*3+town if waiting else sample.bluff_street.TRAINS[shop]
						var rows: Array = board.connections(sample)
						# A school satchel can finish Cottonwood’s orchard and the last parcel together.
						if waiting and town==1 and fruit==1: key = 1
						assert(rows.size()==(1 if key==fruit else 2))
						assert(sample.done==0 and sample.manifest==[-1,-1])
						assert(rows[0].key==key and rows[-1].key==fruit and rows[-1].has("flats"))
						assert(rows[0].has("juniper")==waiting and rows[0].has("collect")!=waiting)
						for row in rows:
							var s = last_connection(shop,town,waiting,fruit,after)
							assert(not row.change and s.book_pair(row.key/3,row.key%3) and s.serve(2))
							var fare: int = s.quote()
							assert(s.dispatch(row.train in ["west","limited","canyon"],row.train in ["east","flyer","limited"],row.train=="canyon",false,row.train=="flyer")==fare)
							assert((s.orchard.count()==6)==row.has("flats"))
							assert((s.parcels.total()==10)==row.has("juniper"))
							if row.has("collect"): assert(s.parcels.waiting()==shop)
	var held = last_connection(4,2,true,5,false)
	held.penciled = [held.day,8]
	assert(board.connections(held).is_empty())
	held.penciled = [held.day,5]
	assert(board.connections(held).size()==1)
	held.penciled.clear()
	held.select(1,1)
	assert(board.connections(held).is_empty() and held.manifest==[-1,1])
	held.select(1,2)
	assert(board.connections(held).size()==1 and held.manifest==[-1,2])
	held.album.selected = 1
	assert(board.connections(held).is_empty())
	held.album.selected = -1
	held.district.pledge = 0
	assert(board.connections(held).is_empty())
	return true

func check_seed_reel() -> bool:
	var board = preload("res://branch_jobs.gd").new()
	for first in 2:
		var s = Service.new()
		s.day = 22
		s.level = 4
		s.stamps = [3,3,3]
		s.celebrated = true
		assert(s.book_pair(1,2) and s.serve(2) and s.dispatch(false,true)>0)
		assert(s.seeds.reel.dates==[0,0,0])
		for key in s.seeds.PAIRS:
			assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch(false,true,false,false,true)>0)
		for mode in [[false,false,false],[true,true,false],[true,false,true]]:
			assert(s.book_pair(1,2) and s.serve(2) and s.dispatch(false,mode[0],false,mode[1],mode[2])>0)
		assert(s.book_pair(1,1) and s.serve(2) and s.dispatch(false,true)>0)
		assert(s.seeds.reel.dates==[0,0,0])
		var days := [0,0,0]
		for i in [first,1-first,2]:
			var reel = s.seeds.reel
			var offers = board.ranked(s).filter(func(row): return row.has("reel"))
			assert(offers.size()==(2 if i==first else 1))
			var row = offers.filter(func(r): return r.reel==i).front()
			assert(row.train=="east" and row.items[0]==reel.JOBS[i])
			assert(s.book_pair(row.key/3,row.key%3) and s.serve(2))
			days[i] = s.day
			var fare: int = s.quote()
			assert(s.dispatch(false,true)==fare and reel.entry(i) in s.register.entries[0].notes)
			assert(s.save_game(SLOT,1)==OK)
			s = Service.new()
			assert(s.try_restore(SLOT)==1 and s.seeds.reel.dates==days and s.seeds.reel.lead()==first)
		assert(not board.ranked(s).any(func(r): return r.has("reel")))
		for bad in [[1,0,0],[0,0,days[2]],[days[0],days[0],0],[days[1],days[0],days[2]],[0,s.day,0],null]:
			var copy = preload("res://seed_reel.gd").new()
			copy.restore(s,bad)
			assert(copy.dates==[0,0,0])
	DirAccess.remove_absolute(SLOT)
	return true

func check_school_and_band() -> bool:
	var board = preload("res://branch_jobs.gd").new()
	for school in 3:
		for band in 3:
			for p in range(-1,3):
				for f in range(-1,3):
					var s = Service.new()
					s.day = 5
					s.stamps[1] = 1
					s.charter.held = [0,school,band]
					if p>=0: s.select(0,p)
					if f>=0: s.select(1,f)
					var offers = board.school_and_band(s)
					var expected := []
					for key in [5,7]:
						if p not in [-1,key/3] or f not in [-1,key%3]: continue
						if [school,band] in [[0,0],[key%3,key/3]]: expected.append(key)
					assert(offers.map(func(row): return row.key)==expected)
					assert(s.charter.held==[0,school,band] and s.manifest==[p,f])
					for row in offers:
						assert(not row.change and row.train=="local")
						var future = s.next_day(row.key)
						if row.has("tomorrow"):
							assert(future.stamps==[0,1,0] and future.charter.waiting()==2)
							future = future.next_day(row.tomorrow)
						assert(future.stamps==[0,2,1] and not future.charter.waiting())
	for key in [5,7]:
		var s = Service.new()
		assert(s.book_pair(1,1) and s.serve(2) and s.dispatch()>0)
		assert(s.stamps==[0,1,0])
		s.penciled = [s.day,4]
		assert(board.school_and_band(s).is_empty())
		s.penciled = [s.day,key]
		var plans = board.school_and_band(s)
		assert(plans.size()==1 and plans.front().key==key)
		assert(s.book_pair(key/3,key%3))
		s.penciled = [s.day+1,4]
		assert(board.school_and_band(s).is_empty())
		s.penciled = [s.day+1,plans.front().tomorrow,s.level]
		assert(board.school_and_band(s).is_empty())
		s.penciled.pop_back()
		assert(board.school_and_band(s).size()==1)
		assert(s.serve(2) and s.dispatch()>0)
		assert(s.save_game(SLOT,1)==OK)
		var copy = Service.new()
		assert(copy.try_restore(SLOT)==1 and copy.reminder()==plans.front().tomorrow)
		var tickets = board.school_and_band(copy)
		assert(tickets.size()==1 and tickets.front().key==copy.reminder() and not tickets.front().has("tomorrow"))
		copy.album.selected = 0
		assert(board.school_and_band(copy).is_empty())
		copy.album.selected = -1
		copy.district.pledge = 0
		assert(board.school_and_band(copy).is_empty())
	DirAccess.remove_absolute(SLOT)
	return true

func check_loads(s) -> bool:
	const Yard = preload("res://switching.gd")
	var old := Yard.new()
	old.restore(s.yard.pack().slice(0,11))
	assert(old.short_runs==78 and not old.loads)
	old.short_runs = 5
	old.start(Yard.LONG_LOAD)
	assert(old.index!=Yard.LONG_LOAD)
	for town in 3:
		Yard.load_row(town)
		var paths: Dictionary = Yard.load_paths[town]
		assert(paths.size()==198 and Yard.load_lists[town].size()==140)
		for row in paths:
			assert(row.any(func(track): return track.contains(Yard.GOAL[town])))
			for a in 3:
				for b in 3:
					if not Yard.possible(row,a,b,-1,town): continue
					var after := Yard.transfer(row,a,b,town)
					assert(paths.has(after) and Yard.transfer(after,b,a,town)==row)
					assert(absi(paths[after].z-paths[row].z)<=1)
	var seen := {}
	for serial in 420:
		s.yard.start(Yard.LONG_LOAD)
		var key := str(serial%3)+str(s.yard.tracks)
		assert(not seen.has(key))
		seen[key] = true
		var length: int = s.yard.minimum_moves()
		assert(length>=7 and length<=12)
		if serial==0:
			var invalid: Array = s.yard.pack().duplicate(true)
			invalid[2] = ["SR","CSR","C"]
			invalid[3] = 44
			var rejected := Yard.new()
			rejected.restore(invalid)
			assert(rejected.index==0)
			invalid = s.yard.pack().duplicate(true)
			invalid[9] = [Vector2i(0,1)]
			rejected.restore(invalid)
			assert(rejected.index==Yard.LONG_LOAD and not rejected.redo())
		for step in length:
			var turn: Vector3i = s.yard.hint()
			assert(turn.z==length-step and s.yard.move(turn.x,turn.y))
			if step==0 and serial<3:
				assert(s.yard.undo())
				var saved: Array = s.yard.pack().duplicate(true)
				s.yard.start(Yard.SHORT)
				assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
				s.yard.start(Yard.LONG_LOAD)
				assert(s.yard.pack()==saved and s.yard.redo())
		assert(s.yard.tracks==Yard.GOAL and s.yard.loads==serial+1)
		assert(s.yard.receipt()==Yard.LOAD_NOTES[serial%6] and s.yard.minimum_moves()==length)
		var restored := Yard.new()
		restored.restore(s.yard.pack())
		assert(restored.pack()==s.yard.pack())
	assert(Yard.load_row(420)==Yard.load_row(0))
	assert(check_opening_days(s))
	return true

func check_atlas(s) -> bool:
	const Atlas = preload("res://sunday_atlas.gd")
	var seen := {}
	for serial in 36:
		var sheet := Atlas.new()
		sheet.number = serial
		assert(not seen.has(sheet.solution()))
		seen[sheet.solution()] = true
		var solutions := 0
		for left in Atlas.ORDERS:
			for right in Atlas.ORDERS:
				sheet.board = left+[right[0]+3,right[1]+3,right[2]+3]
				if sheet.solved(): solutions += 1
				for step in 4:
					if sheet.solved(): break
					sheet.swap_slot(sheet.hint())
				assert(sheet.solved() and sheet.board==sheet.solution())
		assert(solutions==1)
	for chapter in 3:
		var sheet = s.yard.openings.atlas
		assert(sheet.number==chapter and sheet.dates.is_empty() and not sheet.sealed)
		sheet.swap_slot(0)
		var draft: Array = sheet.pack()
		assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
		sheet = s.yard.openings.atlas
		assert(sheet.pack()==draft)
		sheet.board = sheet.solution()
		sheet.sealed = true
		for i in 3:
			var key: int = sheet.route(i)
			var before: Array = sheet.pack()
			s.district.pledge = 0
			assert(not sheet.rides(s,key/3,key%3))
			s.district.pledge = -1
			assert(s.book_pair((key/3+1)%3,key%3) and s.serve(2) and s.dispatch()>0)
			assert(sheet.pack()==before and sheet.dates.size()==i)
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var fare: int = s.quote()
			var task: String = sheet.task()
			assert(s.dispatch()==fare and sheet.dates.size()==i+1)
			assert(task in " ".join(s.register.entries[0].notes))
			var after: Array = sheet.pack()
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			sheet = s.yard.openings.atlas
			assert(sheet.pack()==after)
		var legacy := Atlas.new()
		legacy.restore(s,sheet.pack().slice(0,5))
		assert(legacy.bound()==chapter+1 and legacy.echoes==0)
		for score in [-1,4,true,1.5,"3",3]:
			var trial := Atlas.new()
			trial.restore(s,sheet.pack().slice(0,5)+[score])
			assert(trial.echoes==(3 if chapter>=1 and score is int and score==3 else 0))
		if chapter==1:
			var old := Atlas.new()
			old.restore(s,sheet.pack().slice(0,6))
			assert(old.displayed()==1)
			for selection in [null,2,-3,"1",true]:
				old.restore(s,sheet.pack().slice(0,6)+[selection])
				assert(old.favorite== -1 and old.displayed()==1)
			sheet.favorite = 0
			sheet.echoes = 2
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			sheet = s.yard.openings.atlas
			assert(sheet.echoes==2)
		if chapter==2: assert(sheet.echoes==2 and sheet.displayed()==0)
		for bad in [null,[],[0,[],true,[],0],[0,[0,0,1,3,4,5],false,[],0],[0,[0,1,2,3,4,5],true,[],0],[0,sheet.solution(),true,[s.day],0],[2,sheet.solution(),true,[1,2,3],0]]:
			var copy := Atlas.new()
			copy.restore(s,bad)
			assert(copy.pack()==Atlas.new().pack())
		sheet.advance()
	return true

func check_opening_days(s) -> bool:
	const Days = preload("res://opening_days.gd")
	var variants := {}
	var master: AudioStreamWAV = load("res://audio/west_wall.wav")
	var parts := master.data
	var stride := parts.size()/13
	var source := "user://opening-days.cfg"
	assert(s.save_game(source,1)==OK)
	for mask in 8:
		assert(s.restore(source)==1)
		for i in 6:
			var town := (i+mask)%3
			var guest := (town+1+((mask>>town)&1))%3
			var job := town+(3 if i>=3 else 0)
			var book = s.yard.openings
			assert(not book.reserve(job,town,guest))
			assert(not book.reserve(6,town,town))
			if i>=3: assert(not book.reserve(6,town,3-town-guest))
			assert(book.reserve(job+1,town,guest) and not book.reserve(6,1,0))
			var key: int = book.route()
			assert(key==(guest*3+town if i<3 else town*3+3-town-guest))
			s.district.pledge = 0
			assert(not book.rides(s,key/3,key%3))
			s.district.pledge = -1
			if not i:
				assert(s.book_pair(town,town) and s.serve(2) and s.dispatch()>0)
				assert(book.active==town and not book.pennants())
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.yard.openings.pack()==book.pack())
			var date: int = s.day
			var nameplate: String = book.task()
			assert(s.book_pair(key/3,key%3) and s.serve(2))
			var fare: int = s.quote()
			assert(s.dispatch()==fare and s.yard.openings.dates[job]==date)
			assert(nameplate in " ".join(s.register.entries[0].notes))
			var after: Array = s.yard.openings.pack()
			assert(s.save_game(SLOT,1)==OK and s.restore(SLOT)==1)
			assert(s.yard.openings.pack()==after and s.yard.openings.active<0)
			var pennant: int = (s.yard.openings.pennants()>>(3*town))&7
			assert(pennant==guest+1+(4 if i>=3 else 0))
		# Compare the arrangement against the recorded parts after reload.
		var song := preload("res://wall_polka.gd").new(s.yard.openings)
		var mix := song.tune.data
		assert(mix.size()==7*stride)
		for i in 7:
			var town := (i+mask)%3
			var job := 6 if i==6 else town+(3 if i>=3 else 0)
			assert(song.order[i]==job)
			var phrase := 12 if i==6 else job*2+((mask>>town)&1)
			assert(mix.slice(i*stride,(i+1)*stride)==parts.slice(phrase*stride,(phrase+1)*stride))
		assert(not variants.has(s.yard.openings.pennants()))
		variants[s.yard.openings.pennants()] = true
		assert(s.yard.openings.dates.find(s.yard.openings.dates.max())==3+(5+mask)%3)
	assert(check_atlas(s))
	for invalid in [null,[],[[],[],0,0],[[0,-1,-1],[1,0,0,0,0,0],-1,-1],[[1,-1,-1],[1,0,0,1,0,0],-1,-1],[[1,-1,-1],[0,0,0,1,0,0],-1,-1],[[1,-1,-1],[s.day,0,0,0,0,0],-1,-1]]:
		var copy := Days.new()
		copy.restore(s,invalid)
		assert(copy.pennants()==0 and copy.active<0)
	assert(s.restore(source)==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
	return true

func check_lamp_score() -> bool:
	var s = Service.new()
	var book = s.charter
	var music = preload("res://lamp_score.gd")
	assert(music.arrangement(book,[1,4,-1]).is_empty())
	var seen := {}
	for towns in [[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]:
		for i in 3: book.dates[3*towns[i]+2] = (i+7)*(-1 if i==1 else 1)
		for n in 27:
			var picks: Array = book.tales.guests(n)
			for guest in [-1,1,4,7]:
				book.lamp_guest = guest
				var order: Array = music.arrangement(book,picks)
				for i in 3: assert(order[i]==picks[towns[i]])
				assert(order[3]==(12 if guest<0 else 9+guest/3))
				seen[order] = true
	assert(seen.size()==648)
	book.dates = [2,4,9,1,5,-9,3,6,7]
	assert(book.night_order()==[2,1,0])
	book.dates.fill(0)
	assert(book.night_order()==[0,1,2])
	return true

func check_fair_flags() -> bool:
	var s = Service.new()
	for trip in 9:
		assert(s.book_pair(trip%3,trip%3) and s.serve(2) and preload("res://tests/lamp_routes.gd").send(s)>0)
		s.improve()
	assert(s.level==4 and s.fair.flags.count()==0)
	s.celebrated = true
	s.fair.unpack([[2,2,2],[true,true,true],[2,2,2],true])
	s.funds = 500
	assert(s.save_game(SLOT,2)==OK)
	var legacy := ConfigFile.new()
	assert(legacy.load(SLOT)==OK)
	legacy.erase_section_key("station","fair_flags")
	assert(legacy.save(SLOT)==OK)
	s = Service.new()
	assert(s.restore(SLOT)==2 and s.fair.flags.count()==0)
	assert(s.book_pair(0,0) and s.dispatch()>0 and s.fair.flags.count()==0)
	s.fair.flags.commission = 0
	assert(s.fund(0) and s.donate(0))
	assert(s.fair.flags.aboard(s,0,0)==-1 and s.fair.flags.openings(s,0,0).is_empty())
	assert(s.select(0,0) and s.dispatch()>0)
	assert(s.fair.flags.count()==0 and s.fair.flags.commission==0)
	assert(s.book_pair(1,0) and s.dispatch()>0 and s.fair.flags.commission==0)
	for i in 18:
		assert(s.fair.flags.eligible(s,i))
		s.fair.flags.commission = i
		assert(s.book_pair(i/6,i%3))
		assert(s.save_game(SLOT,1)==OK)
		s = Service.new()
		assert(s.restore(SLOT)==1 and s.fair.flags.commission==i and s.fair.flags.count()==i)
		var errands = preload("res://errand_trains.gd").new()
		var title: String = "Pennant · "+s.fair.flags.STORIES[i][0]
		errands.wanted = [title]
		var matches: Array = errands.matching(errands.ranked(s))
		assert(matches.size()==1 and matches[0].key==i/6*3+i%3)
		assert(s.fair.flags.aboard(s,i/6,i%3)==i)
		assert(i in s.fair.flags.openings(s,i/6,i%3))
		var quote: int = s.quote()
		assert(s.dispatch()==quote and s.fair.flags.dates[i]==s.day-1)
		assert(not s.fair.flags.eligible(s,i) and s.fair.flags.commission==-1)
	assert(s.save_game(SLOT,0)==OK)
	var resumed = Service.new()
	assert(resumed.restore(SLOT)==0 and resumed.fair.flags.dates==s.fair.flags.dates)
	for row in resumed.register.entries:
		var index: int = resumed.fair.flags.dates.find(row.day)
		assert(index>=0 and "Pennant · "+resumed.fair.flags.STORIES[index][0] in row.errands)
	for bad in [s.day, -1, "Day one", s.fair.flags.dates[1], 1]:
		var corrupt: Array = s.fair.flags.dates.duplicate()
		corrupt[0] = bad
		var flags = preload("res://fair_flags.gd").new()
		flags.restore(s,[corrupt,0])
		assert(flags.count()==0 and flags.commission==-1)
	return true

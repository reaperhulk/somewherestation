extends SceneTree

var game
var ui
var render := "--pictures" in OS.get_cmdline_user_args()

# A failed assertion can leave the suite awaiting a signal forever. Preserve
# the original error in the log and stop on the next main-loop iteration.
class StopOnError extends Logger:
	func _log_error(_function, _file, _line, _code, _rationale, _notify, kind, _traces):
		if kind!=Logger.ERROR_TYPE_WARNING:
			Engine.get_main_loop().call_deferred("quit",1)

var selected := {}
var written := {}
var captures := 0
var capture_frames := 0
const PAIRS := {
	"blend-tiles":["blend-pair"],
	"keeper-fold":["keeper-signal"],
	"keeper-blink":["keeper-waving","keeper-lowering"],
	"projected-engine":["projected-peach"]
}
# These frame boundaries also exercise layout, scrolling and picking.
const LAYOUT := ["scale-first","scale-preview","printing-day","register","market-register","market-notes","errand-week"]

const PROFILE_PREFIXES := [
	"post-plate-", "platform-drive-",
	"trestle-hoist", "trestle-built-",
	"cottonwood-", "evening-", "pinned-", "goods-door", "tag-", "balcony-art-", "windows-",
	"projected-", "makers-pottery", "coach-emblem", "coach-paint", "glass-door-", "keeper-",
	"clock-", "cloth-", "return-", "signal-", "porch-", "supply-", "plate-"
]
const PROFILE_VIEWS := [
	"excursion-empty","excursion-party","excursion-seat","excursion-eco","excursion-ultra",
	"extended-board", "clinic-tins-4", "school-tins-4",
	"flats-view", "flats-water", "packing-3",
	"postmark-guide", "postmark-seals", "freight-brands", "blend-pair", "blend-tiles",
	"main-street", "ramp-wheels", "coach-steps", "engineer", "cab-roof", "crew-wave", "fireman",
	"driving-wheels", "rods-moving", "stakes", "hand-press", "water-crane", "tender",
	"water-tower", "wind-pump", "wind-wheel", "lanterns", "rosa-boarding", "band-boarding",
	"copper-wire", "insulators", "book-cart", "garden", "lending-desk", "bound-copies", "postcard",
	"night-coach", "wire-office", "station", "pilot", "night", "gallery", "ticket-window",
	"ticket-office", "oil-lamp", "fair", "boarding", "pipes", "hotel", "north-row", "trestle",
	"creek", "trackside", "rail-joint", "east-tunnel", "newsstand", "concert", "cider"
]
const PROBES := [
	"cover", "baggage-cart", "leading-wheels", "valve-chest", "boiler-jacket", "east-stop-3", "stove-day"
]

func _init():
	OS.add_logger(StopOnError.new())
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="):
			var title := arg.trim_prefix("--view=")
			selected[title] = true
			for other in PAIRS.get(title,[]): selected[other] = true
	call_deferred("run")

func capture(title: String):
	if not render or (not selected.is_empty() and not selected.has(title) and title not in LAYOUT):
		return
	# Let the layout pass and the resulting draw finish. Keep the full
	# four-frame window for GPU counters, pixel probes and reference pairs.
	var profile := title in PROFILE_VIEWS
	for prefix in PROFILE_PREFIXES:
		if title.begins_with(prefix):
			profile = true
			break
	var probe := title in PROBES or title.begins_with("east-tunnel")
	var frames := 4 if profile or probe else 2
	captures += 1
	capture_frames += frames
	for i in frames:
		await RenderingServer.frame_post_draw
	if game.rounds:
		assert(root.get_visible_rect().encloses(game.rounds.get_global_rect()))
	elif game.works:
		assert(root.get_visible_rect().encloses(game.works.get_global_rect()))
	elif game.conductor:
		assert(root.get_visible_rect().encloses(game.conductor.get_global_rect()))
	elif ui.page=="projection":
		assert(root.get_visible_rect().encloses(game.projection.get_global_rect()))
	elif ui.page=="special":
		assert(root.get_visible_rect().encloses(game.special.get_global_rect()))
	elif ui.page=="cups":
		assert(root.get_visible_rect().encloses(ui.cups.get_global_rect()))
	elif ui.page=="creek_switch":
		assert(root.get_visible_rect().encloses(ui.switch_panel.get_global_rect()))
	elif ui.page=="cover":
		assert(root.get_visible_rect().encloses(ui.cover.column.get_global_rect()))
	elif ui.page!="":
		assert(root.get_visible_rect().encloses(ui.sheet.get_global_rect()))
	if profile:
		var calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
		# Split camera and directional shadow draws out of the global counter.
		# Keep the original fields first for the budget and gallery parsers.
		var camera_calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		var shadow_calls := root.get_render_info(Viewport.RENDER_INFO_TYPE_SHADOW,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
		print("TOWN %s calls=%d primitives=%d camera_calls=%d shadow_calls=%d"%[title,calls,primitives,camera_calls,shadow_calls])
	var image := root.get_texture().get_image()
	if title.begins_with("east-tunnel"):
		# Sunlit sandstone above the arch. A broken depth prepass can
		# black out just this mesh when the Eco preset disables SSAO.
		var lit := 0
		for x in range(42,55):
			for y in range(13,22):
				var pixel := image.get_pixel(image.get_width()*x/100,image.get_height()*y/100)
				if pixel.r>0.44 and pixel.r>pixel.b+0.13: lit += 1
		assert(lit>80,"Missing sandstone above tunnel in "+title)
	if title=="baggage-cart":
		# At the face of each raised plate, compare the keyhole with
		# the brass beside it. Both must stay visible under the awning.
		for point in [Vector3(-3.091,0.86666,6.042),Vector3(-2.592,0.81708,6.0085),Vector3(-3.106,1.0799,5.9915)]:
			var hole := image.get_pixelv(Vector2i(game.camera.unproject_position(point)))
			var brass := image.get_pixelv(Vector2i(game.camera.unproject_position(point+Vector3.RIGHT*0.018)))
			assert(brass.r>hole.r+0.18 and brass.r>brass.b+0.15,"Missing lock at %s"%point)
		# Both belts on the green case should stand out from the canvas.
		for x in [-0.13133,0.13133]:
			var front := Vector3(-2.592,0.745,5.9995)
			var strap := image.get_pixelv(Vector2i(game.camera.unproject_position(front+Vector3.RIGHT*x)))
			var canvas := image.get_pixelv(Vector2i(game.camera.unproject_position(front)))
			assert(strap.r>canvas.r+0.18 and canvas.g>canvas.r)
	if title=="leading-wheels":
		# The dark axle end is inset into the brass journal.
		var center := Vector3(-1.28,0.42,0.545)
		var samples := []
		for offset in [0.,0.041]:
			var at := Vector2i(game.camera.unproject_position(game.cars[0].transform*(center+Vector3.RIGHT*offset)))
			samples.append(image.get_pixelv(at))
		assert(samples[1].r>samples[0].r+0.18 and samples[1].g>samples[1].b,"Axle and hub %s"%[samples])
	if title=="valve-chest":
		# Four brass nuts surround the enamel panel above the cylinder.
		for x in [-0.179,0.179]:
			for y in [-0.086,0.05]:
				var nut := Vector3(-1.09+x,0.809+y,0.738)
				var at := Vector2i(game.camera.unproject_position(game.cars[0].transform*nut))
				var brass := image.get_pixelv(at)
				assert(brass.r>0.4 and brass.g>brass.b+0.08,"Missing chest nut at %s, got %s"%[at,brass])
		# The foot of the one is offset to the left of the seven.
		# Sample the stem, the top bar and the red field beside the stem.
		var marks := []
		for pixel in [Vector2(188,94),Vector2(377,43),Vector2(157,94)]:
			var local := Vector3(-1.09+(pixel.x-288.)*.286/576.,.791-(pixel.y-84.)*.0834/168.,.738)
			var pos := Vector2i(game.camera.unproject_position(game.cars[0].transform*local))
			marks.append(image.get_pixelv(pos))
		assert(minf(marks[0].g,marks[1].g)>marks[2].g+.14,"Check the gilt date %s"%[marks])
	if title=="boiler-jacket":
		# Sample the raised faces between the jacket bands.
		for i in 3:
			var plug := Vector3(-1.14+0.52*i,1.155,.443)
			var at := Vector2i(game.camera.unproject_position(game.cars[0].transform*plug))
			var brass := image.get_pixelv(at)
			assert(brass.r>0.4 and brass.r>brass.b+0.17,"Missing boiler plug %d at %s, got %s"%[i,at,brass])
	if title=="coach-paint-lamps":
		# Each opening has a central bar. Sample the two halves separately.
		for i in 10:
			for half in [0.32,0.68]:
				var point := Vector3((i+half-5.)*0.284,2.076,0.334)
				var at := Vector2i(game.camera.unproject_position(game.cars[2].transform*point))
				var lamp := image.get_pixelv(at)
				assert(lamp.r>0.7 and lamp.g>0.45 and lamp.r>lamp.b)
	if title=="blend-tiles":
		# The same camera frames both shots. The seven new glazes brighten
		# on arrival while the two designs at the ends remain lit.
		var pair := Image.load_from_file("build/blend-pair.png")
		for i in 9:
			var center := Vector2i(ui.guide.hook(6+i))
			var gain := 0.
			for x in range(-20,21,4):
				for y in range(-20,21,4):
					var at := center+Vector2i(x,y)
					gain += image.get_pixelv(at).get_luminance()-pair.get_pixelv(at).get_luminance()
			assert(absf(gain)<6. if i in [0,8] else gain>24.)
	if title=="keeper-signal":
		# Hold the grip and camera still. The cloth continues its
		# stroke, while the hoist remains attached to the staff.
		var flag: MeshInstance3D = game.scenery.platform.flag
		var pose: Vector2 = flag.get_instance_shader_parameter("stroke")
		assert(pose.y>0.9)
		flag.set_instance_shader_parameter("stroke",Vector2(pose.x+PI,pose.y))
		for frame in 4: await RenderingServer.frame_post_draw
		var reverse := root.get_texture().get_image()
		assert(reverse.save_png("build/keeper-fold.png")==OK)
		written["keeper-fold"] = true
		flag.set_instance_shader_parameter("stroke",pose)
		var center := Vector2i(game.camera.unproject_position(flag.transform*Vector3(0.16,-0.03,0)))
		var changed := 0
		for y in range(center.y-83,center.y+84,2):
			for x in range(center.x-45,center.x+46,2):
				var delta := image.get_pixel(x,y)-reverse.get_pixel(x,y)
				if absf(delta.r)+absf(delta.g)+absf(delta.b)>0.17: changed += 1
		assert(changed>300)
	if title=="keeper-blink":
		# Follow the eyelid across both eyes and verify that the portrait
		# returns to the open pose after the slower upward stroke.
		var paint: ShaderMaterial = game.scenery.platform.parts[game.scenery.HEAD].mesh.surface_get_material(0)
		var opened := Image.load_from_file("build/keeper-waving.png")
		var lowering := Image.load_from_file("build/keeper-lowering.png")
		paint.set_shader_parameter("blink_phase",0.25)
		for frame in 4: await RenderingServer.frame_post_draw
		var returned := root.get_texture().get_image()
		var face: Transform3D = game.scenery.platform.parts[game.scenery.HEAD].get_instance_transform(0)
		for side in [-1,1]:
			var eye := Vector2i(game.camera.unproject_position(face*Vector3(0.039*side,0.802,0.096)))
			var changes := [0,0,0]
			var poses := [lowering,image,returned]
			for x in range(eye.x-34,eye.x+34):
				for y in range(eye.y-21,eye.y+21):
					for j in 3:
						var d: Color = poses[j].get_pixel(x,y)-opened.get_pixel(x,y)
						if absf(d.r)+absf(d.g)+absf(d.b)>0.3: changes[j] += 1
			assert(changes[0]>100 and changes[1]>changes[0]+100 and changes[2]<25)
	if title=="postmark-guide":
		# Check the actual paper behind each hit target. Round-tripping the
		# same projection alone would miss a moved sash or shifted shader coordinates.
		var glass = game.scenery.glass
		glass.set_shader_parameter("postmarks",0)
		for frame in 4: await RenderingServer.frame_post_draw
		var bare := root.get_texture().get_image()
		glass.set_shader_parameter("postmarks",ui.s.postmarks.mask)
		for i in 10:
			var center := Vector2i(ui.guide.hook(i))
			var changed := 0
			for x in range(center.x-8,center.x+9):
				for y in range(center.y-8,center.y+9):
					var delta := image.get_pixel(x,y)-bare.get_pixel(x,y)
					if absf(delta.r)+absf(delta.g)+absf(delta.b)>0.22: changed += 1
			assert(changed>145,"Missing paper seal %d at %s (%d pixels)"%[i,center,changed])
	if title in ["supply-barrel","east-stop-3"]:
		# Compare the same patch of deck with the parked cart still
		# present. The uniforms alone cannot detect a missing shader branch.
		var cargo = game.cargo
		var center: Vector3 = cargo.actors[1][0] if not cargo.docked else Vector3(cargo.dock_x+cargo.BAYS[1],0.,3.76)
		center.y = cargo.Ramp.PLATFORM
		var scale := Vector2(image.get_size())/root.get_visible_rect().size
		var near := Vector2i(game.camera.unproject_position(center)*scale)
		cargo.boardwalk.set_shader_parameter("contact_weight",Vector3.ZERO)
		for frame in 4: await RenderingServer.frame_post_draw
		var unshaded := root.get_texture().get_image()
		cargo.sync_shade()
		var shaded := 0
		for x in range(near.x-95,near.x+95,4):
			for y in range(near.y-40,near.y+55,4):
				if unshaded.get_pixel(x,y).r-image.get_pixel(x,y).r>0.1: shaded += 1
		assert(shaded>50,"Only %d samples shaded under %s"%[shaded,title])
	if title=="stove-day":
		# Move only the smoke clock. The air immediately above the
		# opening should change while the masonry stays put.
		var mouth := Vector2i(game.camera.unproject_position(game.scenery.flues[0]))
		var time: float = game.mechanism.smoke.clock
		game.woodsmoke.set_shader_parameter("clock",time+1.1)
		for frame in 4: await RenderingServer.frame_post_draw
		var later := root.get_texture().get_image()
		game.woodsmoke.set_shader_parameter("clock",time)
		var changed := 0
		for x in range(mouth.x-55,mouth.x+80,2):
			for y in range(mouth.y-178,mouth.y-25,2):
				if absf(later.get_pixel(x,y).b-image.get_pixel(x,y).b)>0.025: changed += 1
		assert(changed>75)
	if title=="projected-engine":
		# Both dusk pictures use the same lens. A buried screen can change
		# the caption but cannot change the picture in the middle of the bay.
		var peach := Image.load_from_file("build/projected-peach.png")
		var changed := 0
		for x in range(520,760,6):
			for y in range(190,430,6):
				var delta := image.get_pixel(x,y)-peach.get_pixel(x,y)
				if absf(delta.r)+absf(delta.g)+absf(delta.b)>0.24: changed += 1
		assert(changed>250)
	assert(image.save_png("build/"+title+".png")==OK)
	written[title] = true

func press(title: String):
	for node in ui.sheet.find_children("*","Button",true,false):
		if node.text.begins_with(title):
			assert(not node.disabled)
			node.pressed.emit()
			return
	assert(false,"No such control "+title)

func projects_key():
	var shortcut := InputEventKey.new()
	shortcut.keycode = KEY_J
	shortcut.pressed = true
	game._unhandled_input(shortcut)

func check_directory(count: int, opening := ""):
	assert(ui.page=="projects")
	var first: Button = root.gui_get_focus_owner()
	var grid := first.get_parent()
	var cards := grid.get_children().filter(func(child): return child is Button)
	assert(grid.get_child_count()==count+count%2)
	if count%2:
		assert(grid.get_child(-1).get_child(0).text=="Next opening")
		assert(opening in grid.get_child(-1).get_child(1).text)
	var back: Button = ui.sheet.get_child(-1)
	assert(cards.size()==count and cards[0]==first)
	assert(back.get_node(back.focus_next)==first and first.get_node(first.focus_previous)==back)
	for i in count:
		var card: Button = cards[i]
		assert(card.icon is AtlasTexture and card.icon.atlas==first.icon.atlas)
		assert(card.get_node(card.focus_next)==(cards[i+1] if i+1<count else back))
		assert(card.get_node(card.focus_neighbor_bottom)==(cards[i+2] if i+2<count else back))
		assert(card.get_node(card.focus_neighbor_right)==(cards[i+1] if i%2==0 and i+1<count else card))
		if render:
			assert(card.size.x>300 and card.size.y>=82)
	assert(back.get_node(back.focus_previous)==cards[-1])

func check_brush():
	# The dummy renderer does not retain instance buffers. Compare each
	# visible prefix and the full restored buffer under software Vulkan.
	var grove = game.scenery.flora
	var batch: MultiMesh = grove.multimesh
	grove.configure(2)
	var full := batch.buffer
	var canopy: int = grove.canopy_count
	var stride := full.size()/batch.instance_count
	assert(stride==16)
	var leaves := full.slice(full.size()-stride*canopy)
	for tier in [1,0,2,0,1,2]:
		grove.cutaway(true)
		grove.configure(tier)
		var count := batch.visible_instance_count
		# Valley tests pin the scatter count. Verify the fraction kept by
		# each preset here, including the canopy strip at reduced density.
		assert(count==int((batch.instance_count-canopy)*[.48,.82,1.][tier]))
		assert(batch.buffer.slice(0,count*stride)==full.slice(0,count*stride))
		grove.cutaway(false)
		assert(batch.visible_instance_count==count+canopy)
		assert(batch.buffer.slice(count*stride,(count+canopy)*stride)==leaves)
	assert(batch.buffer==full)
	grove.configure(game.quality)

func check_signs(model, rows: Array, boards: Array):
	# The headless renderer does not retain instance buffers.
	if not render:
		return
	var found := []
	var decks := []
	var fronts := 0
	var siding := []
	var chimneys := 0
	var luggage := []
	var leaves := []
	var straps := []
	var panels := 0
	var trim := 0
	var limbs := 0
	var beams := 0
	var scales := 0
	var canvas := []
	for node in model.get_children():
		if not node is MultiMeshInstance3D or not node.multimesh.mesh is BoxMesh:
			continue
		var batch: MultiMesh = node.multimesh
		if not batch.use_custom_data or batch.mesh.material.shader!=model.FINISH:
			continue
		for i in batch.instance_count:
			var data := batch.get_instance_custom_data(i)
			var id := roundi(data.r)
			if id==model.DECKING:
				decks.append(roundi(data.a))
			if model==game.scenery and batch==model.mail_batch and i==model.before_boardwalk:
				assert(id==model.DECKING)
				var deck := batch.get_instance_transform(i)
				assert((deck*Vector3(0.5,0.5,0.5)).is_equal_approx(Vector3(5,0.34,6.35)))
				assert((deck*Vector3(-0.5,-0.5,-0.5)).is_equal_approx(Vector3(-5,0,2.95)))
			if id==model.CLAPBOARD:
				assert(is_equal_approx(batch.get_instance_transform(i).origin.x,model.SHOP_X[fronts]))
				fronts += 1
			elif id==model.BRICK:
				chimneys += 1
			elif id==model.CANVAS:
				var width := batch.get_instance_transform(i).basis.x.length()
				assert(is_equal_approx(width,3.74 if data.a==17 else 2.34))
				canvas.append(roundi(data.a))
			elif id==model.GAUGE:
				scales += 1
				assert(model==game.scenery and batch==model.mail_batch)
				assert(i+3==model.crane.gauge)
			elif id==model.EDGE_BEAM:
				beams += 1
				var beam := batch.get_instance_transform(i)
				assert(is_equal_approx(beam.basis.x.length(),10.0))
				for j in 16:
					var post := batch.get_instance_transform(i-16+j)
					assert(is_equal_approx(post.origin.x,beam.origin.x-4.7+0.625*j))
					assert(post.origin.y+post.basis.y.length()*0.5>beam.origin.y-beam.basis.y.length()*0.5)
			elif id==model.DEPOT_SIDING:
				assert(model==game.scenery or model==game.street)
				siding.append(roundi(data.a))
			elif id==model.PORCH_TRIM:
				assert(model==game.scenery and i>=model.depot_batches[batch])
				trim += 1
			elif id==model.BAY_PANEL:
				assert(model==game.scenery and i>=model.depot_batches[batch])
				panels += 1
			elif id==preload("res://flora.gd").BARK:
				assert(model==game.scenery and i>=model.depot_batches[batch])
				limbs += 1
			elif id in [model.GOODS_LEAF,model.GOODS_STRAP]:
				assert(model==game.scenery and batch==model.sleepers)
				if id==model.GOODS_LEAF: leaves.append(roundi(data.a))
				else: straps.append(roundi(data.a))
			elif id in [50,51]:
				luggage.append(id)
			elif id==model.BOOT:
				# The wooden boots share the sign batch. Their soles sit
				# close to the platform, with room to stand on a coach step.
				var sole := batch.get_instance_transform(i)
				assert(sole.basis.z.length()<.25 and sole.basis.y.length()<.11)
			elif id>=model.SIGN:
				assert(batch.mesh.material.get_shader_parameter("signs")==preload("res://art/signs.png"))
				found.append(4+id-model.TICKETS if id>=model.TICKETS else id-model.SIGN)
				if model==game.scenery:
					assert(i>=model.depot_batches[batch])
	assert(leaves==([-1,1] if model==game.scenery else []))
	assert(straps==([-1,-1,1,1] if model==game.scenery else []))
	assert(luggage==([50,51,50,51,50,51] if model==game.scenery else []))
	assert(panels==(6 if model==game.scenery else 0))
	assert(trim==(17 if model==game.scenery else 0))
	assert(limbs==(24 if model==game.scenery else 0))
	assert(beams==(1 if model==game.scenery else 0))
	assert(scales==(1 if model==game.scenery else 0))
	assert(siding==([1,0] if model==game.scenery else [-1,0,-1,0,-1,0]))
	assert(fronts==(3 if model==game.street else 0))
	assert(chimneys==(3 if model==game.street else 1))
	var expected := [17,17] if model==game.street else []
	for stall in boards.count(16):
		expected.append_array([13,13])
	assert(canvas==expected)
	assert(found==rows and decks==boards)

func check_crew():
	var crew = game.cars[0].crew
	var engine = game.cars[0]
	var joinery := [0,0,0]
	var frame_mesh: MultiMesh = crew.parts[0]
	for j in frame_mesh.instance_count:
		var trim := frame_mesh.get_instance_custom_data(j)
		if trim.r!=engine.CAB_JOINERY: continue
		joinery[int(trim.a)-1] += 1
		if trim.a!=1: continue
		var upright := frame_mesh.get_instance_transform(j)
		var half_height := upright.basis.y.length()*.5
		assert(is_equal_approx(upright.origin.y-half_height,engine.SILL+engine.RAIL_HEIGHT*.5))
		assert(is_equal_approx(upright.origin.y+half_height,engine.LINTEL-engine.RAIL_HEIGHT*.5))
		assert(absf(upright.origin.x-crew.ELBOW.x)>.0565+upright.basis.x.length()*.5)
	assert(joinery==[6,4,2])
	var faces: MultiMesh = crew.parts[crew.HEAD]
	assert(faces.instance_count==2 and crew.parts.size()==3)
	var details := []
	for shape in [0,1]:
		var mesh: MultiMesh = crew.parts[shape]
		for j in mesh.instance_count:
			var tag := mesh.get_instance_custom_data(j)
			if tag.r==29: details.append(int(tag.a))
	for detail in [crew.KERCHIEF,crew.FOLD,crew.BADGE,crew.CUFF]:
		assert(details.count(detail)==2)
	var raised := [false,false]
	for step in 121:
		var t := step/60.
		crew.salute(t/14.)
		for i in 2:
			var face := faces.get_instance_transform(i)
			var mirror := Vector3(1,1,i*2-1)
			assert((face*(Vector3.UP*0.779)).is_equal_approx(crew.CENTER*mirror))
			assert(face.basis.z.x<0 and face.basis.z.z*mirror.z>0)
			var badge: Array = crew.heads[i].back()
			var shield: Transform3D = crew.parts[badge[0]].get_instance_transform(badge[1])
			assert(shield.origin.is_equal_approx(face*Vector3(0,0.899,0.123)))
			var link: Array = crew.arms[i][crew.HAND]
			var hand: Transform3D = crew.parts[link[0]].get_instance_transform(link[1])
			assert(absf(hand.origin.distance_to(crew.ELBOW*mirror)-0.203)<0.0001)
			# Check both ends of each finger through the full sweep. The
			# outer edge of the brass sill is at 0.5775 from the centre.
			assert(crew.fingers[i].size()==4)
			for digit in crew.fingers[i]+[crew.arms[i].back()]:
				var mesh: MultiMesh = crew.parts[digit[0]]
				var pose := mesh.get_instance_transform(digit[1])
				assert(mesh.get_instance_custom_data(digit[1]).a==crew.DIGIT)
				var joint := pose*(Vector3.DOWN*.5)
				var tip := pose*(Vector3.UP*.58) # Includes the rounded cap.
				assert(joint.distance_to(hand.origin)<.034)
				assert(minf(absf(joint.z),absf(tip.z))-.013>.5775)
				if digit==crew.arms[i].back():
					if step==60: assert(tip.x<hand.origin.x)
					continue
				var bend := pose.basis.y.normalized().dot(hand.basis.y.normalized())
				if step==0: assert(bend<.65)
				if step==60: assert(bend>.98)
			if hand.origin.y>1.47:
				raised[i] = true
			if step==24:
				assert(raised[0] and not raised[1])
	assert(raised==[true,true])
	crew.salute(0.3)
	var parked: float = crew.last
	crew.salute(0.83)
	assert(crew.last==parked)
	crew.salute(0.)

func check_signal_arm():
	var k = game.scenery.platform
	var prior := Vector3.ZERO
	var highest := 0.
	var bend := 0.
	for step in 161:
		k.set_time(1,step/400.)
		var upper: Transform3D = k.parts[1].get_instance_transform(k.sleeve)
		var lower: Transform3D = k.parts[1].get_instance_transform(k.forearm)
		var glove: Transform3D = k.parts[2].get_instance_transform(k.glove)
		var pole: Transform3D = k.parts[0].get_instance_transform(k.staff)
		var elbow: Vector3 = 2.*upper.origin-k.SHOULDER
		assert(is_equal_approx(elbow.distance_to(k.SHOULDER),k.UPPER))
		assert((lower.origin+lower.basis.y.normalized()*(k.LOWER/2.-0.022)).is_equal_approx(elbow))
		assert(is_equal_approx(elbow.distance_to(glove.origin),k.LOWER))
		assert(glove.origin.is_equal_approx(pole.origin-pole.basis.y.normalized()*k.STAFF_CENTER.y))
		assert(glove.basis.y.normalized().is_equal_approx(pole.basis.y.normalized()))
		var grip := Transform3D(pole.basis.orthonormalized(),glove.origin)
		assert(k.flag.transform.is_equal_approx(grip.translated_local(k.HOIST)))
		if step: assert(prior.distance_to(glove.origin)<0.065)
		prior = glove.origin
		highest = maxf(highest,prior.y)
		bend = maxf(bend,upper.basis.y.angle_to(lower.basis.y))
	assert(highest>1.24 and prior.y<0.78 and bend>0.64)
	k.set_time(1,0.)

func check_rods():
	# Read the actual instance transforms. Headless has no instance buffers.
	var drive = game.mechanism
	var initial: float = drive.phase
	for step in 64:
		drive.phase = TAU*step/64
		drive.pose()
		for end in [drive.PER_SIDE,drive.PARTS]:
			var side := 1 if end==drive.PARTS else -1
			for axle in 2:
				var wheel: Transform3D = drive.drivers.multimesh.get_instance_transform(axle+(2 if side>0 else 0))
				assert(is_equal_approx(wheel.basis.determinant(),1.0))
				assert(wheel.basis.z.is_equal_approx(Vector3.BACK*side))
				assert(is_equal_approx(wheel.origin.x,drive.DRIVERS[axle]))
				# The crank runs on the wide spoke, opposite the counterweight.
				var stud: Transform3D = drive.gear.get_instance_transform(end-6+axle)
				var arm: Vector3 = wheel*Vector3(drive.THROW,0,0.041)
				assert(arm.distance_to(stud.origin-stud.basis.z*side*0.5)<0.0001)
				var tip := absf(stud.origin.z)+stud.basis.z.length()*0.5
				var rod: Transform3D = drive.gear.get_instance_transform(end-3)
				var coupling: Transform3D = drive.gear.get_instance_transform(end-4)
				assert(tip>absf(coupling.origin.z)+coupling.basis.z.length()*0.5)
				if axle==0:
					assert(tip<absf(rod.origin.z)-rod.basis.z.length()*0.5)
				else:
					assert(tip>absf(rod.origin.z)+rod.basis.z.length()*0.5)
			var pin: Vector3 = drive.gear.get_instance_transform(end-5).origin
			var main: Transform3D = drive.gear.get_instance_transform(end-3)
			var joint: Vector3 = drive.gear.get_instance_transform(end-2).origin
			var piston: Transform3D = drive.gear.get_instance_transform(end-1)
			assert(is_equal_approx(main.basis.x.length(),drive.ROD))
			var rear := main.origin+main.basis.x*0.5
			var front := main.origin-main.basis.x*0.5
			assert(Vector2(rear.x,rear.y).distance_to(Vector2(pin.x,pin.y))<0.0001)
			assert(Vector2(front.x,front.y).distance_to(Vector2(joint.x,0.6))<0.0001)
			assert(is_equal_approx(joint.y,piston.origin.y))
			assert(is_equal_approx(piston.origin.x+piston.basis.x.x*0.5,joint.x))
			# The shaft stays inside the cylinder even at full extension.
			var shaft_tip: float = piston.origin.x-piston.basis.x.x*0.5
			var back: float = drive.BORE.x+drive.BARREL.y*0.5
			assert(is_equal_approx(piston.origin.z,side*drive.BORE.z))
			assert(is_equal_approx(piston.origin.y,drive.BORE.y))
			assert(shaft_tip<back-0.01 and shaft_tip>back-drive.BARREL.y)
			var half_width: float = drive.gear.get_instance_transform(end-2).basis.x.length()*0.5
			assert(joint.x-half_width>back)
			var guide_end: Vector3 = drive.GUIDE+drive.GUIDE_SIZE*.5
			var guide_start: Vector3 = drive.GUIDE-drive.GUIDE_SIZE*.5
			# The bar can swing above the crosshead. Separate it in Z,
			# and keep the leading crank clear of the guide tip in X.
			assert(guide_end.z<absf(main.origin.z)-main.basis.z.length()*.5)
			var lead: Transform3D = drive.gear.get_instance_transform(end-6)
			assert(lead.origin.x-lead.basis.x.length()*.5>guide_end.x)
			assert(joint.x-half_width<guide_end.x and joint.x+half_width>guide_start.x)
			assert(guide_start.y>joint.y+.065 and guide_start.y<joint.y+.066)
	drive.phase = initial
	drive.pose()

func check_landing(car) -> bool:
	var boxes: MultiMesh = car.boxes
	var initial: bool = car.truck_detail
	assert(car.landing_start-car.truck_start==64)
	var frames: Array[Transform3D] = []
	if render:
		for i in range(car.truck_start,car.landing_start):
			frames.append(boxes.get_instance_transform(i))
	for sample in [[10.,true],[22.,true],[26.,false],[22.,false]]:
		car.fit_trucks(sample[0],1000.)
		var near_view: bool = sample[1]
		assert(car.truck_detail==near_view)
		var closed: int = car.landing_start if near_view else car.truck_start
		assert(boxes.visible_instance_count==closed)
		for amount in [0.25,1.0,0.5,0.0]:
			car.slide(amount)
			assert(boxes.visible_instance_count==(boxes.instance_count if amount else closed))
			if not render: continue
			for j in frames.size():
				assert(boxes.get_instance_transform(car.truck_start+j).is_equal_approx(frames[j]))
			for i in car.sliders.size():
				var index: int = car.slide_start+i
				var expected: Transform3D = car.sliders[i]
				if index<car.truck_start:
					expected.origin.x += car.slide_width*amount
				else:
					index += car.landing_start-car.truck_start
					expected.origin.z += 0.95*(1.0-amount)
				assert(boxes.get_instance_transform(index).is_equal_approx(expected))
	car.fit_trucks(10. if initial else 30.,1000.)
	return true

func check_clerestory():
	var car = game.cars[2]
	game.platform_view(0)
	game.focus = car.transform*Vector3(0.0,1.82,0.07)
	game.distance = 3.94
	game.pitch = 0.27
	game.yaw = car.rotation.y+PI+0.48
	game.update_view()
	await capture("coach-paint-roof")
	game.pitch = 0.094
	game.yaw = car.rotation.y-0.31
	var light: float = game.evening
	game.evening = 1.
	game.lighting()
	game.update_view()
	await capture("coach-paint-lamps")
	game.evening = light
	game.lighting()
	game.reset_view()
	game.update_view()

func check_boxcar():
	var car = game.cars[3]
	assert(car.boxes.mesh.material.get_shader_parameter("signs")==preload("res://art/boxcar.svg"))
	assert(car.truck_start-car.slide_start==14)
	game.platform_view(1)
	game.focus = car.transform*Vector3(0.0,1.18,-0.51)
	game.pitch = 0.13
	game.yaw = car.rotation.y+PI+0.19
	game.distance = 3.76
	game.update_view()
	await capture("supply-car-closed")
	car.slide(1.0)
	await capture("supply-car-open")
	car.slide(0.0)
	game.focus = car.transform*Vector3(0.0,1.18,0.51)
	game.yaw = car.rotation.y+0.18
	game.update_view()
	await capture("supply-car-far")
	game.focus = car.transform*Vector3(0.0,1.56,0.0)
	game.pitch = 0.48
	game.yaw = car.rotation.y+0.82
	game.distance = 4.52
	game.update_view()
	ui.controls.hide()
	await capture("supply-car-roof")
	ui.controls.show()
	game.reset_view()
	game.update_view()

func check_headlamp():
	ui.views.pressed.emit()
	press("Headlamp")
	assert(game.follow and game.lamp_mode and game.pilot_mode)
	var book = preload("res://view_book.gd").new()
	book.slots[0] = book.snapshot(game)
	assert(book.valid(book.slots[0]) and book.caption(book.slots[0]).begins_with("Headlamp"))
	var start: float = game.journey
	var light: float = game.evening
	var phase: float = game.mechanism.phase
	var beat: int = game.mechanism.last_beat
	ui.views.pressed.emit()
	press("Pilot beam")
	assert(game.lamp_mode and game.link_mode and game.follow)
	book.slots[1] = book.snapshot(game)
	assert(book.valid(book.slots[1]) and book.caption(book.slots[1]).begins_with("Pilot beam"))
	await capture("pilot-beam-ride")
	case_key(KEY_9,true)
	assert(game.lamp_mode and not game.link_mode)
	case_key(KEY_9,true)
	assert(game.link_mode)
	game.reset_view()
	assert(not game.link_mode)
	book.recall(1,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var engine: Transform3D = game.cars[0].transform
		assert(game.link_mode and game.focus.is_equal_approx(engine*game.PILOT_FOCUS))
		for point in [Vector3(-2.23,.245,0),Vector3(-1.866,.906,0),Vector3(-1.81,.281,.69),Vector3(-1.81,.281,-.69)]:
			assert(game.camera.is_position_in_frustum(engine*point))
	game.journey = start
	case_key(KEY_7,true)
	assert(game.dome_mode and game.follow and game.pilot_mode and not game.lamp_mode)
	book.slots[2] = book.snapshot(game)
	assert(book.valid(book.slots[2]) and book.caption(book.slots[2]).begins_with("Domes"))
	await capture("dome-ride")
	game.reset_view()
	assert(not game.dome_mode)
	book.restore(book.slots.duplicate(true))
	book.recall(2,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var engine: Transform3D = game.cars[0].transform
		assert(game.dome_mode and game.focus.is_equal_approx(engine*game.DOME_FOCUS))
		for x in [-.45,.145]:
			for y in [1.66,2.06]:
				assert(game.camera.is_position_in_frustum(engine*Vector3(x,y,0)))
	game.journey = start
	ui.views.pressed.emit()
	press("Whistle")
	assert(game.valve_mode)
	book.slots[2] = book.snapshot(game)
	assert(book.valid(book.slots[2]) and book.caption(book.slots[2]).begins_with("Whistle"))
	await capture("valve-ride")
	game.reset_view()
	assert(not game.valve_mode)
	book.restore(book.slots.duplicate(true))
	book.recall(2,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var engine: Transform3D = game.cars[0].transform
		assert(game.valve_mode and game.focus.is_equal_approx(engine*game.VALVE_FOCUS))
		for point in [Vector3(.145,2.408,0.),Vector3(.330,1.96,.182)]:
			assert(game.camera.is_position_in_frustum(engine*point))
	game.journey = start
	case_key(KEY_7,true)
	assert(game.stack_mode and not game.valve_mode)
	book.slots[2] = book.snapshot(game)
	assert(book.valid(book.slots[2]) and book.caption(book.slots[2]).begins_with("Stack"))
	game.reset_view()
	assert(not game.stack_mode)
	book.restore(book.slots.duplicate(true))
	book.recall(2,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var engine: Transform3D = game.cars[0].transform
		assert(game.stack_mode and game.focus.is_equal_approx(engine*game.STACK_FOCUS))
		for point in [Vector3(-1.18,2.247,0.),Vector3(-1.18,1.66,0.)]:
			assert(game.camera.is_position_in_frustum(engine*point))
	game.journey = start
	ui.views.pressed.emit()
	press("Bell")
	assert(game.bell_mode and not game.stack_mode)
	book.slots[2] = book.snapshot(game)
	assert(book.valid(book.slots[2]) and book.caption(book.slots[2]).begins_with("Bell"))
	game.reset_view()
	assert(not game.bell_mode)
	book.restore(book.slots.duplicate(true))
	book.recall(2,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var engine: Transform3D = game.cars[0].transform
		assert(game.bell_mode and game.focus.is_equal_approx(engine*game.BELL_FOCUS))
		for point in [Vector3(-.81,1.877,0.),Vector3(-.97,1.751,0.),Vector3(-.65,1.751,0.)]:
			assert(game.camera.is_position_in_frustum(engine*point))
	game.journey = start
	case_key(KEY_7,true)
	assert(game.dome_mode and not game.valve_mode and not game.stack_mode and not game.bell_mode)
	case_key(KEY_7,true)
	assert(game.valve_mode)
	ui.views.pressed.emit()
	press("Tender")
	assert(not game.dome_mode)
	assert(game.tender_mode and game.follow and not game.lamp_mode)
	book.slots[1] = book.snapshot(game)
	assert(book.valid(book.slots[1]) and book.caption(book.slots[1]).begins_with("Tender"))
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var car: Node3D = game.cars[1]
		assert(game.focus.is_equal_approx(car.transform*Vector3(-.08,1.23,0)))
		assert(game.camera.is_position_in_frustum(car.transform*game.scenery.crane.HATCH))
		assert(absf(angle_difference(game.camera.rotation.y,car.rotation.y+game.yaw))<.001)
	game.journey = start
	game.reset_view()
	assert(not game.tender_mode)
	book.restore(book.slots.duplicate(true))
	book.recall(1,game)
	assert(game.tender_mode)
	case_key(KEY_W,true)
	assert(game.underframe_view and game.tender_mode)
	if render: assert(game.cars[1].bunker.trucks)
	book.slots[2] = book.snapshot(game)
	assert(book.valid(book.slots[2]) and book.caption(book.slots[2]).begins_with("Tender trucks"))
	ui.controls.hide()
	game.update_view()
	await capture("tender-trucks")
	ui.controls.show()
	case_key(KEY_W,true)
	assert(game.tender_mode and not game.underframe_view)
	book.recall(2,game)
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var tank: Node3D = game.cars[1]
		assert(game.underframe_view and game.focus.is_equal_approx(tank.transform*Vector3(0,.85,.37)))
		for x in game.Model.TENDER_AXLES:
			assert(game.camera.is_position_in_frustum(tank.transform*Vector3(x,.38,.55)))
	game.journey = start
	book.recall(0,game)
	assert(not game.underframe_view)
	assert(game.lamp_mode and not game.tender_mode)
	await capture("headlamp-ride")
	game.evening = 1.
	game.lighting()
	for step in 25:
		game.journey = step/25.
		game.update_view()
		var lamp: Vector3 = game.cars[0].transform*game.cars[0].metalwork.GLASS
		assert(game.camera.is_position_in_frustum(lamp))
		assert(game.focus.distance_to(lamp)<.12)
		if step==3: await capture("headlamp-dusk")
	game.journey = start
	game.evening = light
	game.lighting()
	game.reset_view()
	assert(not game.lamp_mode)
	book.recall(0,game)
	game.mechanism.phase = phase
	game.mechanism.last_beat = beat
	game.mechanism.pose()
	assert(game.lamp_mode and game.focus.distance_to(game.cars[0].transform*game.cars[0].metalwork.GLASS)<.12)
	case_key(KEY_N)
	assert(game.running_gear and not game.lamp_mode)
	game.engine_view()
	game.update_view()

func run():
	if "--opening-only" in OS.get_cmdline_user_args():
		await check_first_office()
		# Match the length of the portrait pass on software Vulkan.
		# A two-frame screenshot wait alone can stall driver teardown.
		if render:
			while Engine.get_frames_drawn()<34: await RenderingServer.frame_post_draw
		print("Opening tests passed")
		quit()
		return
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	assert(not game.persist)
	for car in [game.cars[2],game.cars[3]]:
		assert(check_landing(car))
	ui = game.desk
	await check_boxcar()
	await check_clerestory()
	ui.cover.show_cover()
	assert(root.gui_get_focus_owner()==ui.cover.drive_button)
	await capture("cover")
	ui.cover.start_button.pressed.emit()
	assert(ui.controls.visible and ui.page=="")
	ui.open("welcome")
	assert(ui.actions[0].focus_mode==Control.FOCUS_NONE)
	assert(root.gui_get_focus_owner().text=="Open the station")
	await capture("guide")
	press("Practice two trains")
	assert(ui.page=="practice" and ui.planner.selected==5)
	assert(root.gui_get_focus_owner()==ui.planner.cells[5])
	assert(ui.planner.confirm.text.ends_with("+$27"))
	await capture("practice-first")
	var old_confirm: Button = ui.planner.confirm
	press("Send practice train")
	old_confirm.pressed.emit()
	assert(ui.practice.day==2 and ui.practice.charter.held==[0,1,2])
	assert(ui.planner.selected==7 and "Stamp for Cottonwood" in ui.planner.notes.text)
	await capture("practice-second")
	press("Send practice train")
	assert(ui.page=="practice_receipt" and ui.practice.stamps==[0,1,1])
	await capture("practice-receipt")
	press("Review these trips")
	assert(ui.page=="practice_plan" and root.gui_get_focus_owner().text.begins_with("Back to practice"))
	await capture("practice-plan")
	case_key(KEY_ESCAPE)
	assert(ui.page=="practice_receipt" and root.gui_get_focus_owner().text.begins_with("Review these trips"))
	assert(ui.s.done==0 and ui.s.penciled.is_empty() and ui.s.register.entries.is_empty())
	press("Change train 2")
	assert(ui.practice.day==2 and ui.practice.funds==27 and ui.practice.charter.held==[0,1,2])
	assert(root.gui_get_focus_owner()==ui.planner.cells[7])
	ui.planner.cells[6].grab_focus()
	assert("$48    •    2 stamps" in ui.planner.comparison.text)
	assert(ui.planner.comparison.text.ends_with("$54    •    1 stamp"))
	await capture("practice-compare")
	press("Send practice train")
	assert(ui.practice.funds==54 and ui.practice.stamps==[0,0,1])
	assert(ui.practice.charter.held==[2,1,0] and ui.prior_receipt==null)
	press("Change train 2")
	assert(root.gui_get_focus_owner()==ui.planner.cells[6])
	ui.planner.cells[5].grab_focus()
	assert(ui.planner.comparison.text.ends_with("$43    •    0 stamps"))
	press("Send practice train")
	assert(ui.practice.register.entries[1].pair==[1,2] and ui.practice.funds==43)
	press("Review these trips")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(item): return "$43 without building" in item.text))
	press("Back to practice")
	press("Try again")
	for i in 2:
		ui.planner.cells[5].grab_focus()
		press("Send practice train")
	assert(ui.practice.stamps==[0,0,0] and ui.practice.charter.held==[0,1,2])
	press("Try again")
	for i in 2:
		ui.planner.cells[0].grab_focus()
		press("Send practice train")
	assert(ui.practice.stamps==[2,0,0])
	press("Change train 2")
	assert(ui.practice.stamps==[1,0,0] and ui.planner.selected==0)
	assert(ui.planner.comparison.text.ends_with("$38    •    2 stamps"))
	press("Send practice train")
	press("Back to guide")
	assert(root.gui_get_focus_owner().text=="Practice two trains")
	press("Practice two trains")
	case_key(KEY_ESCAPE)
	assert(ui.page=="welcome" and ui.practice==null and ui.preview_cell==-1)
	assert(ui.s.day==1 and ui.s.funds==0 and ui.s.done==0 and ui.s.register.entries.is_empty())
	press("Open the station")
	assert(ui.actions[0].focus_mode==Control.FOCUS_ALL)
	assert(not ui.plan_button.visible and not ui.books_button.visible)
	assert(not ui.log_button.visible)
	projects_key()
	assert(ui.page=="")
	await capture("station")
	if render:
		check_brush()
		check_signal_arm()
		check_rods()
		check_crew()
	ui.views.pressed.emit()
	press("Ride with")
	assert(game.follow)
	await check_headlamp()
	ui.views.pressed.emit()
	press("No. 7 close-up")
	assert(game.follow and is_equal_approx(game.distance,6.6))
	ui.controls.hide()
	game.update_view()
	await capture("pilot")
	if render:
		game.follow = false
		game.focus = game.cars[0].transform*Vector3(-1.79,0.72,0.)
		game.yaw = game.cars[0].rotation.y-1.25
		game.pitch = 0.08
		game.distance = 2.05
		game.update_view()
		await capture("pilot-beam")
		game.focus = game.cars[0].transform*Vector3(-1.68,1.495,0.)
		game.yaw = game.cars[0].rotation.y-1.48
		game.pitch = 0.05
		game.distance = 1.77
		game.update_view()
		await capture("headlamp")
		game.focus = game.cars[0].transform*Vector3(-1.31,1.805,0.)
		game.yaw = game.cars[0].rotation.y-0.44
		game.pitch = 0.08
		game.distance = 2.25
		game.update_view()
		await capture("spark-arrestor")
		game.focus = game.cars[0].transform*Vector3(-0.54,1.2,0.33)
		game.yaw = game.cars[0].rotation.y-0.19
		game.distance = 2.96
		game.update_view()
		await capture("boiler-jacket")
		game.focus = game.cars[0].transform*Vector3(-1.09,0.74,0.69)
		game.yaw = game.cars[0].rotation.y-0.58
		game.distance = 1.47
		game.update_view()
		await capture("valve-chest")
		game.focus = game.cars[0].transform*Vector3(-1.04,0.54,0.5)
		game.yaw = game.cars[0].rotation.y-0.27
		game.pitch = 0.14
		game.distance = 2.42
		game.update_view()
		await capture("leading-wheels")
		var bell = game.engine_bell
		game.focus = game.cars[0].transform*bell.PIN
		game.yaw = game.cars[0].rotation.y-0.29
		game.distance = 1.34
		game.pitch = 0.09
		game.update_view()
		case_key(KEY_X,true)
		for swing in 2:
			bell.advance(0.24 if swing==0 else 0.48,false)
			var pose: Vector4 = bell.casting.get_instance_shader_parameter("bell_pose")
			assert(pose.y*pose.w<0. and (pose.y>0.)==(swing==0))
			await capture("engine-bell-%d"%swing)
		bell.advance(1.,false)
		assert(bell.casting.get_instance_shader_parameter("bell_pose")==Vector4(1,0,1,0))
		var pipe = game.cars[0].metalwork
		game.focus = game.cars[0].transform*(pipe.WHISTLE+Vector3.UP*.033)
		game.yaw = game.cars[0].rotation.y-.46
		game.pitch = .115
		game.distance = 1.62
		game.update_view()
		await capture("whistle-rest")
		case_key(KEY_X)
		game.advance_steam(.14)
		assert(pipe.get_instance_shader_parameter("valve_pose").y>.31)
		await capture("whistle-first")
		case_key(KEY_X)
		game.advance_steam(.18)
		assert(pipe.get_instance_shader_parameter("valve_pose")==Vector2.RIGHT)
		await capture("whistle-gap")
		game.advance_steam(.21)
		assert(pipe.get_instance_shader_parameter("valve_pose").y>.31)
		await capture("whistle-second")
		game.advance_steam(.61)
		assert(pipe.get_instance_shader_parameter("valve_pose")==Vector2.RIGHT)
		game.number_seven()
	case_key(KEY_N)
	assert(game.running_gear and game.follow)
	await capture("driving-wheels")
	var zoom := InputEventMagnifyGesture.new()
	zoom.factor = 1.4
	game._unhandled_input(zoom)
	assert(game.distance==3.5)
	case_key(KEY_N)
	assert(game.cab_view and game.follow and not game.running_gear)
	await capture("engineer")
	if render:
		game.pitch = 0.59
		game.yaw = -0.83
		game.distance = 3.95
		game.update_view()
		await capture("cab-roof")
		game.reset_view()
		game.focus = game.cars[1].transform*Vector3(0,1.07,0)
		game.pitch = 0.11
		game.yaw = game.cars[1].rotation.y+0.12
		game.distance = 3.78
		game.update_view()
		await capture("valley-railway")
		game.beside_cab()
	zoom.factor = 3
	game._unhandled_input(zoom)
	assert(game.distance==0.95)
	game.update_view()
	await capture("engineer-cap")
	var original: Transform3D = game.camera.global_transform
	case_key(KEY_N,true)
	assert(game.fireman_view and game.follow and game.distance==0.95)
	assert(game.focus.is_equal_approx(game.cars[0].transform*Vector3(0.935,1.431,-0.551)))
	await capture("fireman-cap")
	case_key(KEY_N,true)
	assert(not game.fireman_view and game.camera.global_transform.is_equal_approx(original))
	case_key(KEY_N)
	assert(game.pilot_mode and not game.running_gear and not game.cab_view)
	ui.views.pressed.emit()
	press("Driving wheels")
	assert(game.running_gear)
	game.update_view()
	assert(game.focus.is_equal_approx(game.cars[0].transform*Vector3(0.27,0.68,0.49)))
	game.depot_view()
	game.depot_view()
	game.depot_view()
	assert(game.focus==game.OFFICE_FOCUS)
	await capture("ticket-office")
	var room: Texture2D = game.scenery.glass.get_shader_parameter("sorting_room")
	assert(room.get_size()==Vector2(512,1024) and room.get_image().has_mipmaps())
	case_key(KEY_D,true)
	assert(game.focus==game.SORTING_FOCUS and not game.follow)
	await capture("mail-slots")
	case_key(KEY_T,true)
	assert(not game.town.visible and not game.scenery.cut_open)
	await capture("goods-door")
	game.evening = 1.0
	game.lighting()
	await capture("goods-door-dusk")
	game.evening = 0.0
	game.lighting()
	ui.controls.show()
	ui.views.pressed.emit()
	press("Creek trestle")
	assert(not game.follow and game.focus.x < -11)
	ui.views.pressed.emit()
	press("Creek trestle")
	assert(game.focus==game.CREEK)
	ui.views.pressed.emit()
	press("Creek trestle")
	assert(game.focus==game.APPROACH)
	ui.controls.hide()
	await capture("trackside")
	zoom.factor = 4.25/1.6
	game._unhandled_input(zoom)
	game.orbit(Vector2(0,42))
	game.update_view()
	assert(is_equal_approx(game.distance,1.6))
	await capture("rail-joint")
	case_key(KEY_8,true)
	var splice: Vector3 = game.focus
	assert(game.pitch>.5 and not game.follow and is_equal_approx(game.distance,.96))
	assert(game.camera.is_position_in_frustum(splice))
	await capture("rail-seat")
	ui.controls.show()
	ui.views.pressed.emit()
	press("Rail joint")
	assert(game.focus.is_equal_approx(splice) and game.pitch<.3)
	ui.controls.hide()
	await capture("rail-bolts")
	case_key(KEY_8,true)
	assert(game.focus.is_equal_approx(splice) and game.pitch>.5)
	ui.controls.show()
	game.cycle_bridge()
	assert(game.focus==game.TRESTLE)
	ui.views.pressed.emit()
	press("East tunnel")
	assert(game.tunnel.visible and game.focus.x>11)
	ui.controls.hide()
	game.update_view()
	await capture("sandstone-arch")
	ui.controls.show()
	ui.views.pressed.emit()
	press("Whole railway")
	assert(not game.follow and ui.page=="")
	ui.choose(4)
	press("Letters")
	assert("survey stakes" in ui.sheet.get_child(3).text)
	assert("Awaiting" in ui.sheet.get_child(5).text)
	press("Back to Main Street")
	press("Back")
	ui.controls.hide()
	game.update_view()
	await capture("diorama")
	game.clock_view()
	await capture("clock-parked")
	game.clock_view()
	assert(game.focus==game.KEEPER_FOCUS)
	await capture("keeper-waiting")
	case_key(KEY_C)
	assert(game.focus==game.BAGGAGE_FOCUS and game.street_mode and not game.scenery.cut_open)
	assert(not game.cars[0].visible and game.view_book.snapshot(game)[0]==8)
	var baggage_slot: Array = game.view_book.snapshot(game)
	assert(game.view_book.valid(baggage_slot) and game.view_book.caption(baggage_slot).begins_with("Baggage cart"))
	game.zoom_by(3.0)
	game.zoom_by(1.0/3.0)
	assert(is_equal_approx(game.distance,baggage_slot[4]))
	await capture("baggage-cart")
	game.orbit(Vector2(160,20))
	game.update_view()
	await capture("trunk-ends")
	case_key(KEY_C)
	assert(game.focus==game.scenery.platform.FACE and game.cars[0].visible)
	case_key(KEY_C,true)
	assert(game.focus==game.view_book.WICK_FOCUS)
	var wick: Array = game.view_book.snapshot(game)
	assert(game.view_book.valid(wick) and game.view_book.caption(wick).begins_with("Platform lantern"))
	await capture("wick-day")
	game.reset_view()
	game.update_view()
	if render:
		game.focus = Vector3(-4.5,2.4,-9.36)
		game.yaw = -0.21
		game.pitch = 0.19
		game.distance = 12.6
		game.update_view()
		await capture("sandstone")
		game.reset_view()
		ui.controls.show()
		ui.views.pressed.emit()
		press("Depot")
		ui.controls.hide()
		game.update_view()
		await capture("express")
		game.reset_view()
	ui.controls.show()
	game.update_view()
	game.service.town_lamps = false # Replay the pre-lamp local charter.
	game.service.store_orders = false # Keep the original income and number of trips needed to fund North Row.
	for trip in 9:
		var town := trip%3
		if trip==1:
			ui.log_button.pressed.emit()
			await capture("first-receipt")
			press("Conductor’s pass")
			assert(ui.pass_book.selected==0 and ui.pass_book.key>=0)
			ui.pass_book.cells[8].grab_focus()
			assert(ui.pass_book.key<0 and "apples" in ui.pass_book.note.text)
			press("Back to the register")
			assert(ui.logbook.chosen==0 and ui.logbook.days.size()==1)
			press("Back to the train")
			var shortcut := InputEventKey.new()
			shortcut.pressed = true
			shortcut.keycode = KEY_R
			game._unhandled_input(shortcut)
			assert(ui.page=="planner" and ui.planner.cells.size()==9)
			var cell: Button = ui.planner.cells[4]
			cell.grab_focus()
			assert(ui.planner.selected==4 and "Stamp for Cottonwood" in ui.planner.notes.text)
			assert(cell.get_node(cell.focus_next)==ui.planner.confirm)
			assert(cell.get_node(cell.focus_neighbor_left)==ui.planner.cells[3])
			assert(cell.get_node(cell.focus_neighbor_bottom)==ui.planner.cells[7])
			assert(game.service.manifest==[-1,-1])
			await capture("planner")
			case_key(KEY_F)
			assert(ui.page=="compare" and ui.fare_book.left==4 and ui.fare_book.options.size()==8)
			var alt: int = ui.fare_book.right
			case_key(KEY_A)
			assert(ui.fare_book.right!=alt)
			case_key(KEY_D)
			assert(ui.fare_book.right==alt)
			await capture("compare-charter")
			press("Jobs")
			assert(ui.fare_book.rows.has(["Stamp for Cottonwood","Yes","—"]))
			press("Preview alternative")
			assert(ui.planner.selected==alt and root.gui_get_focus_owner()==ui.planner.cells[alt])
			assert(game.service.manifest==[-1,-1])
			ui.planner.cells[4].grab_focus()
			press("Station projects")
			press("Back to the planner")
			assert(ui.planner.selected==4 and root.gui_get_focus_owner()==ui.planner.cells[4])
			press("Back to the train")
			assert(game.service.manifest==[-1,-1])
		for i in 2:
			ui.actions[i].pressed.emit()
			if trip==0 and i==0:
				var key := InputEventKey.new()
				key.keycode = KEY_P
				key.pressed = true
				var focused := root.gui_get_focus_owner()
				game._unhandled_input(key)
				assert(ui.page=="passengers" and game.platform_mode and root.gui_get_focus_owner()==focused)
				assert(game.distance==3.7 and game.focus.x<1 and game.platform_light.visible)
				press("Return to layout")
				assert(not game.platform_mode)
			if trip==0 and i==1:
				await capture("freight")
				press("Watch loading")
				assert(game.platform_mode and ui.page=="freight" and game.focus.x>3.5)
			press(game.service.TOWNS[town])
		assert(game.party.visible and game.cargo.visible)
		var style := ["stakes","timber","paper","tin","desk","pipe","press","trees","medicine"][trip] as String
		assert(game.cargo.packing==style)
		assert(game.loading[0].request==game.service.PEOPLE[town][trip/3])
		assert(game.loading[1].request==game.service.CARGO[town][trip/3])
		if trip==0:
			assert(game.platform_mode)
			game._process(0.94)
			assert(game.cars[2].slide_amount==1 and game.cars[3].slide_amount==1)
			await capture("stakes")
			game.platform_view()
			await capture("boarding")
			game.platform_view(0)
			await capture("surveyors")
			assert(game.loading[0].elapsed>0)
			ui.open("menu")
			var before: float = game.loading[0].elapsed
			game._process(1)
			assert(game.loading[0].elapsed==before)
			press("Resume")
			var ankle: Vector3
			if render:
				ankle = game.party.batches[0].get_instance_transform(0).origin
				# The free hand of the last passenger rises above the hat brim.
				var last = game.party.actors[2]
				var face: Transform3D = game.party.batches[game.party.HEAD].get_instance_transform(2)
				var neck := Vector3.UP*0.699
				var fixed_neck: Vector3 = last[0]+neck*last[1]
				assert((face*neck).distance_to(fixed_neck)<0.001)
				var wrist: int = last[2].filter(func(item): return item[0]==2 and item[3]==-2)[0][1]
				assert(game.party.batches[2].get_instance_transform(wrist).origin.y>last[0].y+0.88*last[1])
			ui.reserve(0,2)
			assert(game.party.kit=="cornet")
			if render:
				assert(ankle.is_equal_approx(game.party.batches[0].get_instance_transform(0).origin))
			ui.reserve(0,town)
			assert(game.party.kit=="staff" and game.party.get_child_count()==4)
			assert(game.loading[0].elapsed==before)
			var wheel: Transform3D
			if render:
				wheel = game.cargo.batches[1].get_instance_transform(0)
			ui.reserve(1,2)
			if render:
				assert(wheel.is_equal_approx(game.cargo.batches[1].get_instance_transform(0)))
			assert(game.cargo.packing=="paper" and game.loading[1].elapsed==before)
			game._process(0.76)
			ui.reserve(1,town)
			assert(game.cargo.packing=="stakes" and game.loading[1].elapsed>1.6)
			if render:
				# Repacking must not teleport the first bundle back outside.
				assert(game.cargo.batches[0].get_instance_transform(0).origin.y>0.8)
			game._process(1.64)
			assert(not game.party.visible and not game.cargo.visible)
		elif trip==1:
			game._process(0.5)
			assert(game.party.visible and game.cargo.visible)
		elif trip==6:
			game.platform_view(1)
			game._process(0.74)
			await capture("hand-press")
		elif trip in [2,5,7,8]:
			game.platform_view()
			game._process(0.94)
			if style=="pipe":
				assert(game.cargo.batches[1].instance_count==56)
			elif style=="trees":
				assert(game.cargo.batches[1].visible_instance_count==8)
				assert(game.cargo.batches[2].instance_count==30)
			elif style=="medicine":
				assert(game.cargo.get_child_count()==3)
				assert(game.cargo.get_children().filter(func(node): return node.visible).size()==2)
			if trip==2:
				game.platform_view(0)
				assert(game.party.kit=="cornet")
			if trip==8:
				game.platform_view(0)
				assert(game.party.kit=="medical")
				await capture("nurses")
				game.platform_view()
			await capture({2:"band-boarding",5:"pipes",7:"saplings",8:"medical-supplies"}[trip])
			if trip==2 and render:
				# Look along the treads as the last musician climbs aboard.
				ui.controls.hide()
				game._process(1.20)
				game.focus = game.cars[2].transform*Vector3(-1.14,0.96,-0.95)
				game.yaw = PI+0.99
				game.pitch = 0.11
				game.distance = 2.52
				game.update_view()
				await capture("coach-steps")
				game._process(0.238)
				game.focus = game.cars[2].transform*Vector3(-1.24,1.12,-0.77)
				game.yaw = PI+1.04
				game.pitch = 0.22
				game.distance = 1.7
				game.update_view()
				await capture("grab-rail")
				ui.controls.show()
				game.platform_view(0)
		if trip==0:
			ui.views.pressed.emit()
			press("Water crane")
			assert(game.focus==game.SPOUT)
		ui.actions[2].pressed.emit()
		if trip==0:
			game._process(0.91)
			var crane = game.scenery.crane
			assert(crane.flow==1 and not ui.actions[3].disabled)
			if render:
				var jet: Transform3D = game.scenery.platform.parts[1].get_instance_transform(crane.jet)
				assert((jet.origin-jet.basis.y*0.5).is_equal_approx(crane.landing))
			ui.controls.hide()
			game.update_view()
			await capture("water-crane")
			if render:
				game.tender_view()
				await capture("tender")
				game.reset_view()
				game.focus = game.SPOUT
			game.water_view()
			await capture("water-tower")
			if render:
				var needle: Transform3D = game.scenery.platform.parts[0].get_instance_transform(crane.gauge)
				assert(is_equal_approx(needle.origin.y,crane.TANK.y+(crane.level-0.5)*1.32))
				game.focus = crane.TANK
				game.pitch = 0.08
				game.distance = 4.3
				game.yaw = 0.67
				game.update_view()
				await capture("tank-gauge")
				game.focus = game.TANK
			game.water_view()
			await capture("wind-pump")
			game.water_view()
			await capture("wind-wheel")
			ui.controls.show()
			game.reset_view()
		assert(not ui.actions[3].disabled)
		var glazing: ShaderMaterial = game.cars[2].boxes.mesh.material
		var booked: Vector4 = glazing.get_shader_parameter("profiles")
		assert(booked==game.party.profiles(game.service.PEOPLE[town][trip/3]))
		ui.actions[3].pressed.emit()
		assert(game.moving and game.scenery.crane.elapsed<0 and game.scenery.crane.level==0.5)
		assert(glazing.get_shader_parameter("profiles")==booked)
		if render and trip in [0,2,4,8]:
			var daylight: float = game.evening
			game.evening = 1.
			game.lighting()
			ui.controls.hide()
			game.painted_view()
			await capture("windows-"+["survey","band","school","clinic"][[0,2,4,8].find(trip)])
			game.reset_view()
			ui.controls.show()
			game.evening = daylight
			game.lighting()
			game.update_view()
		var seats = game.service.seats
		var seat: int = (trip%3)*3+trip/3
		assert(seats.aboard==seat and not ui.actions[0].disabled)
		if trip==0:
			await capture("seat-invitation")
		assert(game.service.tags.aboard==seat and not ui.actions[1].disabled)
		case_key(KEY_2)
		assert(ui.page=="freight_tag" and ui.tag_index==seat)
		game._process(1.)
		assert(game.journey==0.)
		if trip==0: await capture("tag-stakes")
		var slip_text: Array = game.service.tags.TAGS[seat]
		press(slip_text[1+trip%2])
		assert(ui.sheet.get_children().any(func(child): return child is Label and child.text==slip_text[3+trip%2]))
		if trip==0: await capture("tag-bell")
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and game.moving)
		var plaques = game.freight_marks
		assert(plaques.get_parent()==game.cars[3] and plaques.marks==game.service.tags.choices)
		assert(plaques.mesh.get_surface_count()==1 and plaques.mesh.get_faces().size()==6*(trip+1))
		assert(not plaques.cast_shadow and plaques.PRINT.get_image().has_mipmaps())
		var plaque_mesh: Mesh = plaques.mesh
		game.paint_boxcar()
		assert(plaques.mesh==plaque_mesh)
		var ticket_key := InputEventKey.new()
		ticket_key.keycode = KEY_1
		ticket_key.pressed = true
		game._unhandled_input(ticket_key)
		assert(ui.page=="seat" and ui.seat_index==seat)
		game._process(3.4)
		assert(game.journey==0.0)
		await capture("seat-%d"%seat)
		press(seats.STORIES[seat][1][trip%2])
		assert(seats.choices[seat]==trip%2 and ui.page=="seat")
		if trip==0:
			await capture("seat-choice")
		press("A note from ")
		assert(ui.page=="home_note" and game.journey==0.)
		assert(ui.note_return=="seat")
		if trip==0: await capture("note-marta")
		if trip==8: await capture("note-clinic")
		case_key(KEY_ESCAPE)
		assert(ui.page=="seat" and root.gui_get_focus_owner().text.begins_with("A note from "))
		ticket_key.keycode = KEY_ESCAPE
		game._unhandled_input(ticket_key)
		assert(ui.page=="" and game.moving)
		ui.actions[0].pressed.emit()
		assert(ui.page=="seat" and root.gui_get_focus_owner().text.begins_with("Back to the train"))
		press("Back to the train")
		case_key(KEY_2)
		press("A note from ")
		assert(ui.page=="home_note" and ui.note_return=="freight_tag")
		press("Back to the freight tag")
		assert(ui.page=="freight_tag" and root.gui_get_focus_owner().text.begins_with("A note from "))
		case_key(KEY_ESCAPE)
		assert(not game.party.visible and not game.cargo.visible and not game.platform_mode)
		for car in [game.cars[2],game.cars[3]]:
			assert(car.slide_amount==0)
			if render:
				assert(car.boxes.get_instance_transform(car.slide_start).is_equal_approx(car.sliders[0]))
		ui.open("menu")
		game._process(1)
		assert(game.journey==0)
		press("Resume")
		if render and trip==0:
			ui.controls.hide()
			game.engine_view()
			game.pitch = 0.19
			game.distance = 8.2
			game.yaw = -0.37
			for step in 34:
				game._process(1.0/30)
			await capture("cylinder-steam")
			game.number_seven()
			game.cycle_engine()
			await capture("rods-moving")
			game.cycle_engine()
			await capture("crew-wave")
			game.bridge_view()
			for step in 71:
				game._process(1.0/30)
			await capture("trestle")
			game.cycle_bridge()
			await capture("creek")
			# The inside of the bend gives a clear view of the second crew member.
			game.engine_view()
			game.distance = 6.25
			game.yaw = PI+0.37
			game.pitch = 0.16
			game.update_view()
			await capture("fireman")
			game.reset_view()
			# Clear the last car and catch the flag before the signal drops.
			game.depot_view()
			game.depot_view()
			game._process(0.7)
			var keeper = game.scenery.platform
			var hand: Vector3 = keeper.parts[2].get_instance_transform(keeper.glove).origin
			assert(hand.y>keeper.SHOULDER.y)
			var head: Transform3D = keeper.parts[game.scenery.HEAD].get_instance_transform(0)
			assert(head.basis.z.x< -0.3)
			if render:
				var face: Transform3D = keeper.parts[1].get_instance_transform(keeper.bezel)
				assert(keeper.parts[1].get_instance_custom_data(keeper.bezel).r==keeper.DIAL)
				assert((face*(Vector3.UP*.5)).is_equal_approx(keeper.FACE+Vector3.BACK*.019))
				assert((face*(Vector3.BACK*.4)).y<keeper.FACE.y)
			var minutes: Transform3D = keeper.parts[0].get_instance_transform(keeper.hands)
			assert(minutes.basis.y.normalized().x>0.92)
			await capture("ticket-window")
			game.clock_view()
			await capture("clock-day")
			game.clock_view()
			assert(game.focus==game.KEEPER_FOCUS)
			if render:
				var enamel: ShaderMaterial = keeper.parts[game.scenery.HEAD].mesh.surface_get_material(0)
				enamel.set_shader_parameter("blink_phase",0.)
				await capture("keeper-waving")
				enamel.set_shader_parameter("blink_phase",0.04)
				await capture("keeper-lowering")
				enamel.set_shader_parameter("blink_phase",0.086)
				await capture("keeper-blink")
				enamel.set_shader_parameter("blink_phase",-1.)
				game.focus = Vector3(-1.2,1.24,6.15)
				game.distance = 1.41
				game.pitch = 0.07
				game.yaw = 0.08
				game.update_view()
				await capture("keeper-signal")
			game.focus = Vector3(-0.6,1.15,4.9)
			game.distance = 11.5
			game.yaw = -0.58
			game.pitch = 0.29
			game.sunset = true
			game._process(2.8)
			assert(keeper.parts[2].get_instance_transform(keeper.glove).origin.y<keeper.SHOULDER.y)
			await capture("lamplight")
			for i in 3:
				game.depot_view()
			assert(game.focus==game.OFFICE_FOCUS and game.evening==1.0)
			await capture("oil-lamp")
			ui.views.pressed.emit()
			press("Oil lamp")
			assert(game.focus==game.SORTING_FOCUS and game.evening==1.)
			await capture("lamp-chimney")
			game.orbit(Vector2(-33,7))
			game.zoom_by(0.87)
			game.update_view()
			await capture("lamp-orbit")
			game.depot_view()
			game.depot_view()
			assert(game.focus==game.CLOCK_FOCUS and game.evening==1.)
			await capture("ticket-window-dusk")
			game.clock_view()
			await capture("clock-dusk")
			game.clock_view()
			assert(game.focus==game.KEEPER_FOCUS)
			await capture("keeper-dusk")
			ui.views.pressed.emit()
			press("Platform lantern")
			assert(game.focus==game.view_book.WICK_FOCUS and game.evening==1.)
			await capture("wick-dusk")
			game.reset_view()
			ui.controls.show()
		elif trip==2:
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = KEY_C
			key.meta_pressed = true
			game._unhandled_input(key)
			assert(game.focus!=game.scenery.platform.FACE)
			key.meta_pressed = false
			game._unhandled_input(key)
			game.ambience.mix_at(0,true)
			assert(game.near_clock())
			game._process(6.99)
			assert(not game.chime.playing)
			game._process(0.02)
			assert(game.chime.playing and game.chime.pitch_scale==1.5)
		else:
			game._process(7)
			assert(is_equal_approx(game.scenery.crane.level,0.75))
		if render and trip==1:
			ui.controls.hide()
			game.tunnel_view()
			game._process(2.2)
			assert(game.cars[0].position.z>2 and game.cars[0].position.z<2.2)
			var tier: int = game.quality
			assert(tier==1)
			await capture("east-tunnel")
			for mode in [0,2]:
				game.quality = mode
				game.configure()
				await capture("east-tunnel-eco" if mode==0 else "east-tunnel-ultra")
			game.quality = tier
			game.configure()
			game.reset_view()
			ui.controls.show()
			game._process(4.9)
		else:
			game._process(7.1)
		if trip==2:
			assert(game.chime.remaining==11 and game.chime.pitch_scale==1.0)
			game.chime.advance(2)
			assert(game.chime.remaining==10)
			game.cycle_ambience()
			assert(not game.chime.playing and game.chime.remaining==0)
			game.ambience.level = 1
			game.reset_view()
		assert(not game.moving and game.party.visible and game.cargo.visible)
		assert(game.scenery.crane.level==1.)
		if trip==8:
			case_key(KEY_Y,true)
			assert(ui.page=="tag_album" and game.service.tags.finished(game.service))
			await capture("tags-complete")
			press("Passenger notes    /    9 of 9")
			await capture("notes-complete")
			press("See the notes by the water tower")
			var bundle = game.scenery.note_bundle
			assert(bundle.style==2 and bundle.multimesh.instance_count==4)
			assert(ui.guide.at_bundle() and ui.guide.visible)
			assert(ui.guide.slot(ui.guide.hook(0))==0 and ui.guide.slot(ui.guide.hook(0,.14))==-1)
			var dates: Array = game.service.charter.dates.duplicate()
			for finish in 5:
				game.service.charter.dates = [1,2,3,4,5,6,7,8,9]
				if finish<3: game.service.charter.dates[3*finish+2] = 10
				elif finish==3:
					game.service.charter.dates[2] = -9
					game.service.charter.dates[8] = -9
				else: game.service.charter.dates.fill(0)
				game.refresh()
				assert(bundle.style==finish)
				await capture("bundle-"+["print","blossom","tin","ribbons","timetable"][finish])
			game.service.charter.dates = dates
			game.refresh()
			game.scenery.cutaway(true)
			assert(not bundle.visible)
			game.scenery.cutaway(false)
			click_hook(0)
			assert(ui.page=="note_index" and ui.notes_from_barrel)
			press("Marta")
			case_key(KEY_ESCAPE)
			press("Back to the water tower")
			assert(ui.page=="" and ui.guide.visible)
			case_key(KEY_ENTER)
			assert(ui.page=="note_index")
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.visible)
			game.reset_view()
			game.update_view()
			case_key(KEY_Y,true)
			press("Passenger notes")
			assert(not ui.notes_from_barrel)
			for i in 9:
				press(game.service.letters.WRITERS[i]+"\nRead note")
				assert(ui.page=="home_note" and ui.tag_index==i and ui.note_return=="note_index")
				case_key(KEY_ESCAPE)
				assert(ui.page=="note_index" and root.gui_get_focus_owner().text.begins_with(game.service.letters.WRITERS[i]))
			case_key(KEY_ESCAPE)
			assert(ui.page=="tag_album" and root.gui_get_focus_owner().text.begins_with("Passenger notes"))
			press("The porter’s last round")
			await capture("tags-round")
			press("The traveling sketchbook")
			await capture("sketchbook-start")
			press("Pack for Cottonwood")
			var book = game.service.sketchbook
			assert(book.packed==1)
			await capture("sketchbook-packed")
			ui.open("notes")
			press("Errands by train")
			assert("Sketchbook page 1" in str(ui.notes.trains.ranked(game.service)))
			case_key(KEY_ESCAPE)
			assert(ui.page=="notes" and root.gui_get_focus_owner().text.begins_with("Errands by train"))
			ui.open("sketchbook")
			press("Preview train")
			assert(ui.page=="planner" and ui.planner.selected==book.route(game.service,1))
			assert("Sketchbook" in ui.planner.notes.text)
			assert(game.service.manifest==[-1,-1])
			ui.open("sketchbook")
			press("Unpack this page")
			assert(book.packed==-1)
			for artist in [2,0,1]:
				press("Pack for "+game.service.TOWNS[artist])
				if artist==1: await capture("sketchbook-last")
				book.arrive(game.service)
				ui.open("sketchbook")
			game.refresh()
			assert(game.scenery.depot_copy.multimesh.instance_count==6)
			await capture("sketchbook-bound")
			press("See the depot copy")
			assert(ui.guide.at_copy() and ui.guide.visible)
			await capture("copy-orchard")
			for row in 3:
				assert(ui.guide.slot(ui.guide.hook(row))==row)
				assert(ui.guide.slot(ui.guide.hook(row,.06))==-1)
				click_hook(row)
				assert(ui.page=="freight_tag" and ui.tag_index==book.pages[row]*3+row)
				press("Back to the depot copy")
				assert(ui.guide.selected==row)
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==0)
			case_key(KEY_ENTER)
			assert(ui.page=="freight_tag" and ui.tag_index==6)
			case_key(KEY_ESCAPE)
			assert(ui.guide.at_copy())
			for last in [0,2]:
				book.pages = [(last+1)%3,(last+2)%3,last]
				game.refresh()
				assert(game.scenery.depot_copy.tiles.z/2==last)
				await capture("copy-cloth" if last==0 else "copy-clinic")
			book.pages.clear()
			game.reset_view()
			game.update_view()
			game.refresh()
			assert(game.scenery.depot_copy==null)
			ui.open("sketchbook")
			case_key(KEY_ESCAPE)
			assert(ui.page=="porter_round")
			case_key(KEY_ESCAPE)
			assert(root.gui_get_focus_owner().text=="The porter’s last round")
			press("See the boxcar paintings")
			assert(ui.page=="" and game.focus.is_equal_approx(game.freight_marks.global_transform*game.freight_marks.CENTER))
			# The boxcar remembers the Silver Bend tag opened from the cover.
			assert(ui.guide.at_marks() and ui.guide.visible and ui.guide.selected==6)
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==0)
			case_key(KEY_RIGHT)
			case_key(KEY_DOWN)
			assert(ui.guide.selected==4)
			await capture("boxcar-select")
			case_key(KEY_ENTER)
			assert(ui.page=="freight_tag" and ui.tag_index==4)
			press("Back to the boxcar")
			assert(ui.guide.visible and ui.guide.selected==4)
			for i in 9:
				assert(ui.guide.slot(ui.guide.hook(i))==i)
				assert(ui.guide.slot(ui.guide.hook(i,0.092))==-1)
				click_hook(i)
				assert(ui.page=="freight_tag" and ui.tag_index==i)
				case_key(KEY_ESCAPE)
				assert(ui.guide.visible and ui.guide.selected==i)
			game.yaw += 0.9
			game.update_view()
			assert(not ui.guide.visible)
			game.marks_view()
			ui.controls.hide()
			var saved_light: float = game.evening
			for light in [0.,1.]:
				game.evening = light
				game.lighting()
				game.update_view()
				await capture("boxcar-paint" if light==0. else "boxcar-dusk")
			game.evening = saved_light
			game.lighting()
			ui.controls.show()
			game.reset_view()
			game.update_view()
		if game.service.ready_to_build():
			ui.actions[4].pressed.emit()
			if game.service.level in [2,3]:
				var stage: int = game.service.level
				var tickets: Array = game.service.manifest.duplicate()
				var cash: int = game.service.funds
				press("Railway growth")
				assert(ui.page=="rail_growth")
				if stage==3: await capture("growth-west")
				var kind := 1 if stage==2 else 0
				var candidate: int = game.Bluff.suggest(game.service,kind)
				assert(candidate in range(9) and (candidate%3==0 if kind else candidate/3==0))
				press("%s / %s"%[game.service.TOWNS[candidate/3],game.service.TOWNS[candidate%3]])
				assert(ui.page=="planner" and ui.planner.selected==candidate)
				assert(game.service.manifest==tickets and game.service.funds==cash)
				case_key(KEY_ESCAPE)
				assert(ui.page=="rail_growth")
				case_key(KEY_ESCAPE)
				assert(ui.page=="town")
			if trip==8:
				await capture("town")
				press("Letters")
				for route in 3:
					assert(ui.letter_route==route)
					for index in 3:
						assert(ui.sheet.get_child(3+2*index).text==game.service.LETTERS[route][index])
					if route==1:
						await capture("letters")
					press("Next town")
				press("Back to Main Street")
			press("Build")
			if game.service.level in [1,2]:
				game.street_view()
				for i in game.service.level:
					game.cycle_street()
					assert(game.porch==i)
				game.cycle_street()
				assert(game.porch==-1 and game.focus==game.STREET_CENTER)
				game.reset_view()
				game.update_view()
		if trip==0:
			if render:
				ui.controls.hide()
				game.sunset = true
				game._process(3.0)
				game.focus = Vector3(-6.4,2.24,3.26)
				game.yaw = -0.44
				game.pitch = 0.17
				game.distance = 8.8
				game.update_view()
				await capture("cottonwoods")
				game.sunset = false
				game.reset_view()
				game._process(3.0)
				ui.controls.show()
			ui.choose(1)
			await capture("scale-entry")
			press("Freight scales")
			assert(ui.scale_index==0 and ui.page=="scales")
			await capture("scale-first")
			press("2   /")
			assert(root.gui_get_focus_owner().text.begins_with("2   /"))
			var car = ui.sheet.get_children().filter(func(node): return node.get_script()==preload("res://scale_car.gd"))[0]
			car.keys[2].grab_focus()
			assert(car.selected==2 and car.caption.text.ends_with("Balanced!"))
			assert(game.service.scales.rear[0]==1)
			await capture("scale-preview")
			if render:
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.position = car.boxes[2].get_center()
				click.pressed = true
				car._gui_input(click)
				click.position = car.boxes[1].get_center()
				click.pressed = false
				car._gui_input(click)
				assert(game.service.scales.rear[0]==1)
				click.position = car.boxes[2].get_center()
				click.pressed = true
				car._gui_input(click)
				click.pressed = false
				car._gui_input(click)
			else:
				press("3   /")
			assert(game.street.brands.count==1)
			await capture("scale-label")
			press("Back to freight")
			assert(ui.page=="freight" and game.service.manifest==[-1,-1])
			press("Back")
	assert(ui.page=="finale" and game.service.level==4)
	assert(game.lamps.size()==6 and game.lamps[5].visible)
	check_signs(game.scenery,[0,4,5,6],[80,12,12,9])
	check_signs(game.street,[1,2,3],[23,23,23])
	await capture("dedication")
	var punch := InputEventMouseButton.new()
	punch.pressed = true
	punch.button_index = MOUSE_BUTTON_LEFT
	punch.position = ui.dedication_ticket.stamp_rect(1).get_center()
	ui.dedication_ticket._gui_input(punch)
	case_key(KEY_N)
	assert(ui.night_picks[0]==1 and -1 not in ui.night_picks)
	assert(ui.before_fill==[1,-1,-1] and ui.tale_button.text.begins_with("Preview tale"))
	await capture("ticket-fill")
	press("Preview tale")
	case_key(KEY_ESCAPE)
	assert(ui.page=="finale" and ui.before_fill==[1,-1,-1])
	punch.position = ui.dedication_ticket.fill_rect().get_center()
	ui.dedication_ticket._gui_input(punch)
	assert(ui.night_picks==[1,-1,-1] and ui.before_fill.is_empty())
	assert(game.service.charter.tales.printed==0)
	case_key(KEY_5)
	ui.dedication_ticket._gui_input(punch)
	assert(ui.night_picks.slice(0,2)==[1,4] and ui.night_picks[2]>=6)
	case_key(KEY_N)
	assert(ui.night_picks==[1,4,-1])
	case_key(KEY_9)
	case_key(KEY_8)
	assert(ui.night_picks==[1,4,7])
	await capture("punch-ticket")
	var ticket = ui.dedication_ticket
	case_key(KEY_F)
	assert(ticket.reverse and ticket.entry==7)
	case_key(KEY_3)
	assert(ticket.entry==2 and ui.night_picks==[1,4,7])
	await capture("ticket-back")
	case_key(KEY_P)
	assert(ui.night_picks==[2,4,7])
	punch.position = ticket.tab_rect(1).get_center()
	ticket._gui_input(punch)
	punch.position = ticket.mark_rect().get_center()
	ticket._gui_input(punch)
	assert(ui.night_picks==[1,4,7] and ticket.entry==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="finale" and not ticket.reverse)
	punch.position = ticket.turn_rect().get_center()
	ticket._gui_input(punch)
	assert(ticket.reverse)
	case_key(KEY_F)
	assert(not ticket.reverse)
	case_key(KEY_I)
	assert(ui.page=="tale_index" and ui.tale_index==13)
	var middle: Button = root.gui_get_focus_owner()
	assert(middle.text.begins_with("14   A lesson in blue"))
	assert(middle.get_node(middle.focus_neighbor_left).text.begins_with("13 "))
	assert(middle.get_node(middle.focus_neighbor_bottom).text.begins_with("17 "))
	await capture("tale-index")
	middle.get_node(middle.focus_neighbor_left).grab_focus()
	case_key(KEY_P)
	assert(ui.page=="postscripts" and ui.tale_index==12 and ui.night_picks==[1,4,7])
	assert(root.gui_get_focus_owner().text.begins_with("13 "))
	case_key(KEY_ESCAPE)
	assert(ui.page=="tale_index" and root.gui_get_focus_owner().text.begins_with("13 "))
	case_key(KEY_ESCAPE)
	assert(ui.night_picks==[1,4,7] and root.gui_get_focus_owner().text.begins_with("Index"))
	press("Preview tale")
	assert(ui.tale_index==13)
	await capture("tale-preview")
	press("Next tale")
	assert(ui.tale_index==14)
	case_key(KEY_ESCAPE)
	assert(ui.night_picks==[1,4,7] and root.gui_get_focus_owner()==ui.tale_button)
	game.night_train(game.service.charter.DAY_OFF)
	assert(not game.special)
	press("Light the first lamp")
	await capture("lamp-guests")
	press("Marta    /")
	assert(ui.page=="finale" and game.service.charter.lamp_guest==0)
	assert(root.gui_get_focus_owner().text.ends_with("Marta"))
	await capture("lamp-ticket")
	press("Light the first lamp")
	assert(root.gui_get_focus_owner().text.begins_with("Marta"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="finale" and not game.service.celebrated)
	var charter_cash: int = game.service.funds
	var receipts: Array = game.service.register.entries.duplicate(true)
	press("Ride the night train")
	assert(game.special and not game.moving and not game.cargo.visible)
	assert(game.special.score.order==[1,4,7,9])
	assert(game.band.stream==game.special.score.tune and game.band.stream.get_length()==16.)
	for town in 3:
		assert(game.special.lines[town]==game.service.charter.punch_story(game.service,town*3+1))
	assert(game.special.lines[3][1]==game.service.charter.FIRST_LIGHT[0][0])
	assert(game.scenery.mail_batch.mesh.material.get_shader_parameter("contact_weight")==Vector3.ZERO)
	assert(game.lamps[0].light_energy==0 and game.lamps[1].light_energy==0)
	assert(not game.scenery.goods_light.visible)
	var night_glass: ShaderMaterial = game.cars[2].boxes.mesh.material
	assert(game.special.coach_opening and night_glass.get_shader_parameter("profiles")==Vector4(3,7,0,5))
	game._process(0.65)
	await capture("windows-dedication")
	game._process(1.55)
	assert(game.focus.is_equal_approx(game.cars[2].transform*Vector3(0,1.13,0.53)))
	await capture("dedication-departure")
	game._process(10.8)
	assert(game.lamps[0].light_energy>1 and game.lamps[1].light_energy==0)
	await capture("first-light")
	var frozen := [game.journey,game.camera.transform,game.evening,game.special.elapsed]
	case_key(KEY_SPACE)
	assert(game.special.reading and game.special.history.get_child_count()==7)
	assert(game.special.history.get_child(0).text.ends_with("Guitar"))
	assert(game.special.history.get_child(2).text==game.special.lines[0][1])
	game._process(32.)
	assert(frozen==[game.journey,game.camera.transform,game.evening,game.special.elapsed])
	assert(game.lamps[1].light_energy==0 and not game.band.playing)
	await capture("ride-paused")
	game.special.pause_button.pressed.emit()
	assert(not game.special.reading and not game.special.history.visible)
	await capture("ride-resumed")
	game.special.pause_button.pressed.emit()
	case_key(KEY_ESCAPE)
	assert(not game.special and game.lamps[1].light_energy>1 and ui.page=="finale")
	assert(not game.service.charter.tiles and not game.scenery.tiles)
	var tales = game.service.charter.tales
	assert(tales.printed==0)
	press("Ride the night train")
	game._process(16.1)
	assert(tales.count()==1 and game.service.charter.tiles==1)
	assert(ui.page=="tales")
	assert(ui.tale_index==13 and tales.ending(game.service,13)==tales.TALES[13][4])
	await capture("tale-printed")
	press("Tale index")
	assert(root.gui_get_focus_owner().text.begins_with("14•"))
	press("27   Fine print")
	assert(ui.tale_index==26 and ui.night_picks==[1,4,7])
	case_key(KEY_I)
	assert(root.gui_get_focus_owner().text.begins_with("27 "))
	press("14•")
	press("Next unprinted tale")
	assert(ui.tale_index==14)
	press("Next printed tale")
	press("Choose these stamps")
	assert(root.gui_get_focus_owner().text.begins_with("Ride the night train"))
	assert(ui.night_picks==[1,4,7])
	assert(not night_glass.get_shader_parameter("occupied"))
	case_key(KEY_2)
	case_key(KEY_5)
	case_key(KEY_8)
	assert(ui.night_picks==[-1,-1,-1])
	press("Ride the night train")
	assert(not game.special.score and game.band.stream==preload("res://audio/fair.wav"))
	assert(not game.special.coach_opening and night_glass.get_shader_parameter("profiles")==Vector4(0,1,2,5))
	var ride_key := InputEventKey.new()
	ride_key.pressed = true
	ride_key.keycode = KEY_4
	game._unhandled_input(ride_key)
	for shot in 4:
		game._process(2.0 if shot==0 else 4.0)
		assert(game.special.scene==shot and ui.page=="special")
		if shot==3: assert(game.special.letter.text==game.service.charter.FIRST_LIGHT[0][0])
		await capture(["special-engine","special-valley","special-tunnel","special-home"][shot])
	game._process(2.1)
	assert(ui.page=="finale" and not game.special and game.journey==0)
	assert(game.service.register.entries==receipts and game.service.funds==charter_cash)
	assert(not game.service.celebrated and game.service.day==10 and game.party.visible)
	case_key(KEY_6)
	press("Keep running")
	assert(game.service.celebrated and ui.night_picks==[-1,-1,-1])
	await capture("night")
	assert(game.service.charter.tiles==1 and game.scenery.tiles.mask==1)
	ui.open("finale")
	press("Visit the ticket counter    /    1 of 9")
	assert(game.focus==game.Tiles.FOCUS and ui.page=="")
	assert(ui.guide.visible and ui.guide.selected==1)
	await capture("first-tile")
	game.yaw += 0.23
	game.distance = 1.76
	game.update_view()
	for i in 9:
		assert(ui.guide.slot(ui.guide.hook(i))==i)
	assert(ui.guide.slot(ui.guide.hook(4,0.10))==-1)
	case_key(KEY_LEFT)
	case_key(KEY_ENTER)
	assert(ui.page=="tile" and ui.guide.selected==0)
	await capture("tile-story")
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.page=="")
	click_hook(1)
	assert(ui.page=="tile" and ui.guide.selected==1)
	await capture("tile-invitation")
	press("Invite Elena")
	assert(ui.page=="finale" and game.service.charter.lamp_guest==1)
	assert(root.gui_get_focus_owner().text.begins_with("Ride the night train"))
	for i in range(1,9):
		if i>1:
			press("Light the first lamp")
			press(game.service.letters.WRITERS[i]+"    /")
		press("Ride the night train")
		game._process(16.1)
		assert(game.scenery.tiles.mask==(1<<(i+1))-1)
	press("Light the first lamp")
	await capture("tile-guests")
	press("Marta    /")
	await capture("tile-ticket")
	var holiday := [game.evening,game.service.day,game.service.funds,game.service.charter.tiles,game.service.charter.lamp_guest]
	press("The stationmaster’s day off")
	assert(game.special.day_off and not game.special.first_light and not ui.guide.visible)
	assert(game.band.stream==preload("res://audio/day_off.ogg") and not game.band.stream.loop)
	assert(is_equal_approx(game.band.stream.get_length(),16.))
	game._process(2.)
	await capture("day-off-counter")
	game._process(4.)
	await capture("day-off-crossing")
	case_key(KEY_SPACE)
	game._process(17.)
	assert(game.special.elapsed==6. and not game.band.playing)
	case_key(KEY_ESCAPE)
	assert(ui.page=="finale" and game.evening==holiday[0] and not game.special)
	press("The stationmaster’s day off")
	game._process(10.)
	await capture("day-off-bend")
	game._process(4.6)
	assert(game.special.letter.text==game.service.charter.supper(game.service))
	assert("Nine hands" not in game.special.letter.text)
	await capture("day-off-home")
	case_key(KEY_SPACE)
	await capture("evening-shift")
	case_key(KEY_SPACE)
	game._process(1.5)
	assert(ui.page=="finale" and not game.special and not game.follow)
	assert(holiday==[game.evening,game.service.day,game.service.funds,game.service.charter.tiles,game.service.charter.lamp_guest])
	assert(game.service.register.entries==receipts and game.service.introductions.punched==0)
	press("Visit the ticket counter    /    9 of 9")
	await capture("counter-tiles")
	case_key(KEY_LEFT)
	assert(ui.guide.selected==8)
	case_key(KEY_KP_ENTER)
	press("Back to the counter")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	case_key(KEY_H)
	game.update_view()
	assert(not ui.guide.visible)
	case_key(KEY_H)
	game.update_view()
	game.reset_view()
	case_key(KEY_G)
	press("Window seat    /    Dr. Chen")
	assert(ui.first_ride and ui.seat_index==8)
	press("Plan a reunion")
	assert(not ui.first_ride and ui.page=="seat")
	case_key(KEY_ESCAPE)
	assert(ui.page=="register" and ui.logbook.chosen==0)
	case_key(KEY_G)
	await check_scales()
	ui.read_letter(6)
	press("Window seat")
	await capture("reunion-ticket")
	press("Preview reunion")
	assert(ui.planner.selected==6 and "Reunion with Mr. Bell" in ui.planner.notes.text)
	await capture("reunion-plan")
	case_key(KEY_W)
	assert(ui.page=="passenger_book" and root.gui_get_focus_owner().text.begins_with("Marta"))
	await capture("passenger-book")
	press("Mr. Bell")
	assert(ui.page=="seat" and ui.seat_index==6)
	case_key(KEY_ESCAPE)
	assert(ui.page=="passenger_book" and root.gui_get_focus_owner().text.begins_with("Mr. Bell"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="planner" and ui.planner.selected==6)
	press("Passenger book")
	press("Elena")
	press("Preview reunion")
	assert(ui.planner.selected==1 and game.service.manifest==[-1,-1])
	press("Back to the train")
	assert(game.service.manifest==[-1,-1])
	ui.controls.hide()
	game.street_view()
	assert(game.street.smoke.multimesh.instance_count==3 and not game.scenery.smoke.visible)
	assert(game.street.smoke.multimesh.mesh==game.scenery.smoke.multimesh.mesh)
	await capture("main-street")
	game.reset_view()
	if render:
		game.focus = Vector3(-2.67,2.21,4.65)
		game.distance = 4.7
		game.pitch = 0.67
		game.yaw = -0.45
		game.update_view()
		await capture("depot-tin")
	game.focus = game.scenery.flues[0]+Vector3(0.12,0.57,0)
	game.distance = 5.4
	game.pitch = 0.18
	game.yaw = -0.45
	game.update_view()
	var prior_light: float = game.evening
	for light in [0.,1.]:
		game.evening = light
		game.lighting()
		game.advance_steam(0.75)
		assert(is_equal_approx(game.woodsmoke.get_shader_parameter("clock"),game.mechanism.smoke.clock))
		await capture("stove-day" if light==0. else "stove-dusk")
	game.evening = prior_light
	game.lighting()
	game.street_view()
	ui.controls.show()
	ui.views.pressed.emit()
	press("Goods entrance")
	assert(not game.street.is_visible_in_tree() and game.street.visible)
	assert(not game.street_mode and game.cars[0].visible and not game.scenery.cut_open)
	assert(not game.street.smoke.is_visible_in_tree() and game.scenery.smoke.is_visible_in_tree())
	await capture("goods-door-town")
	game.pan(Vector2(25,3))
	game.orbit(Vector2(-32,8))
	game.zoom_by(0.55)
	game.update_view()
	var shot: Array = game.view_book.snapshot(game)
	assert(shot[0]==10 and game.view_book.valid(shot) and game.distance<6)
	var saved: Array = game.view_book.slots.duplicate(true)
	game.view_book.slots[0] = shot
	game.view_book.restore(game.view_book.slots.duplicate(true))
	case_key(KEY_HOME)
	assert(game.street.is_visible_in_tree())
	ui.controls.hide()
	case_key(KEY_7)
	assert(not game.town.visible and game.view_book.snapshot(game)==shot)
	game.view_book.slots = saved
	case_key(KEY_P)
	assert(game.platform_mode and game.street.is_visible_in_tree())
	case_key(KEY_T,true)
	assert(not game.platform_mode and not game.town.visible)
	case_key(KEY_T)
	assert(game.street_mode and game.town.visible and game.focus==game.STREET_CENTER)
	var town_key := InputEventKey.new()
	town_key.pressed = true
	town_key.keycode = KEY_T
	for i in 3:
		game._unhandled_input(town_key)
		assert(game.porch==i and is_equal_approx(game.focus.x,game.Model.SHOP_X[i]))
		assert(game.street.visiting==i and not game.street.lamp)
		game.street.advance(1.28)
		await capture(["porch-freight","porch-store","porch-hotel"][i])
		if i==1:
			game.window_view(i)
			for light in [0.,1.]:
				game.evening = light
				game.lighting()
				await capture("shelves-day" if light==0. else "shelves-dusk")
			game.evening = prior_light
			game.lighting()
	game._unhandled_input(town_key)
	assert(game.porch==-1 and game.focus==game.STREET_CENTER)
	assert(game.street_mode and not game.cars[0].visible)
	game.reset_view()
	game.update_view()
	assert(not game.street_mode and game.cars[0].visible)
	ui.controls.show()
	for trip in 8:
		if trip==1:
			ui.open("planner")
			press("Passenger book")
			press("Mr. Bell")
			press("Pass it on")
			press("Preview train")
			assert(ui.planner.selected==6 and "Pass it on" in ui.planner.notes.text)
			await capture("porter-route")
			ui.close()
		elif trip==2:
			ui.open("planner")
			press("Passenger book")
			press("Mr. Bell")
			press("Read the reply")
			await capture("porter-reply")
			press("View the porter")
			assert(ui.guide.visible and ui.guide.at_line() and game.scenery.porter_line.guests==[6])
			await capture("porter-first")
			case_key(KEY_LEFT)
			assert(ui.guide.selected==0)
			click_hook(0)
			assert(ui.page=="keepsake" and ui.seat_index==6 and ui.guide.reading)
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.visible)
			game.reset_view()
			game.update_view()
		var freight := int(trip/2)%3
		var people := (freight+2)%3
		for kind in 2:
			ui.choose(kind)
			if trip==2 and kind==0:
				await capture("guests")
			press(game.service.TOWNS[people if kind==0 else freight])
		if trip<6:
			var load_name: String = ["printshop","type","mill","barrel","timber","band"][trip]
			assert(game.cargo.packing==load_name)
			assert(game.cargo.get_child_count()==3)
			var pieces := 0
			for item in game.cargo.actors:
				pieces += item[2].size()
			assert(pieces<=94)
			game.platform_view(1)
			game._process(0.74)
			await capture("supply-"+load_name)
			if load_name=="barrel":
				if render:
					ui.controls.hide()
					game.focus = (game.cargo.actors[0][0]+game.cargo.actors[1][0])*0.5+Vector3.UP*0.21
					game.yaw = 0.67
					game.pitch = 1.04
					game.distance = 1.68
					game.update_view()
					await capture("cooperage")
					ui.controls.show()
					game.platform_view(1)
				game._process(0.24)
				ui.controls.hide()
				game.focus = game.cars[3].transform*Vector3(-0.93,0.88,-0.96)
				game.yaw = PI-1.18
				game.pitch = 0.115
				game.distance = 1.98
				game.update_view()
				await capture("ramp-wheels")
				ui.controls.show()
				game.platform_view(1)
		ui.choose(2)
		ui.choose(3)
		assert(game.moving)
		if trip==0:
			assert(game.service.seats.aboard==6 and "Reunion" in ui.actions[0].text)
			assert("Reunion with Mr. Bell" in game.service.register.entries[0].notes[0])
			case_key(KEY_1)
			assert(ui.seat_index==6 and ui.page=="seat")
			await capture("reunion-cornet")
			press("Remember the first ride")
			assert(ui.first_ride)
			press("Return to the reunion")
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and game.moving)
		elif trip==1:
			assert(game.service.seats.aboard<0)
			assert(ui.s.keepsakes.dates[6]==ui.s.day-1 and ui.s.keepsakes.waiting==-1)
		game._process(14.1)
		if trip==0:
			case_key(KEY_G)
			await capture("log-reunion")
			press("Reunion    /    Mr. Bell")
			assert(ui.page=="seat" and not ui.first_ride and ui.seat_index==6)
			press("Pass it on")
			await capture("porter-score")
			press("Schoolhouse")
			assert(ui.s.keepsakes.waiting==13)
			press("Take back")
			press("Gazette")
			assert(ui.s.keepsakes.waiting==12)
			assert(ui.notes.collect(ui).any(func(entry): return entry[0]=="With the porter    /    First solo"))
			await capture("porter-address")
			case_key(KEY_ESCAPE)
			assert(ui.page=="seat")
			press("Remember the first ride")
			press("Back to the register")
			assert(ui.logbook.chosen==0 and root.gui_get_focus_owner()==ui.logbook.days[0])
			case_key(KEY_G)
			assert(game.service.yard.encores[2]==game.service.day-1)
			assert(game.service.spares.dates[5]==game.service.day-1)
			ui.spare_slip(5)
			await capture("spare-letter")
			var before = game.service.scales.rear[8]
			game.service.scales.rear[8] = 3
			press("More requests")
			assert(ui.page=="requests")
			await capture("town-requests")
			press("Weigh    /    Line")
			assert(ui.page=="scales" and ui.scale_index==8)
			game.service.scales.rear[8] = before
			ui.spare_slip(5)
			press("More requests")
			case_key(KEY_ESCAPE)
			assert(ui.page=="spares" and root.gui_get_focus_owner().text.begins_with("More requests"))
			press("More requests")
			press("Build a sled")
			assert(ui.scale_index==4 and root.gui_get_focus_owner().text.begins_with("Red Bluff"))
			assert(game.service.spares.parcel==-1)
			await capture("town-compare")
			press("Red Bluff    /    Build")
			await capture("town-packed")
			press("Preview delivery")
			assert(ui.planner.selected==3 and "1 new story" in ui.planner.notes.text)
			await capture("town-preview")
			ui.spare_slip(4)
			press("Unpack")
			ui.spare_slip(5)
			press("View delivery tag")
			assert(ui.guide.visible and ui.guide.selected==5 and game.street.brands.tags==1)
			for label in 9: assert(ui.guide.slot(ui.guide.hook(label))==label)
			await capture("tag-guide")
			game.orbit(Vector2(38,8))
			game.zoom_by(0.91)
			game.update_view()
			for label in 9: assert(ui.guide.slot(ui.guide.hook(label))==label)
			game.crate_view(5)
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==8)
			case_key(KEY_DOWN)
			assert(ui.guide.selected==6)
			case_key(KEY_UP)
			case_key(KEY_LEFT)
			case_key(KEY_ENTER)
			assert(ui.page=="spares" and ui.scale_index==5)
			press("View delivery tag")
			click_hook(3)
			assert(ui.page=="spares" and ui.scale_index==3)
			ui.close()
			ui.controls.hide()
			game.update_view()
			await capture("tag-first")
			var spare = game.service.spares
			var old_dates = spare.dates
			var picks = spare.choices
			spare.dates = [1,2,3,4,5,6,7,8,9]
			spare.choices = [0,1,0,1,0,1,0,1,0]
			game.street.mark_crates(game.service)
			var labels: Mesh = game.street.brands.mesh
			assert(labels.get_surface_count()==1 and labels.get_faces().size()==189+20*6)
			assert(game.street.brands.tags==9 and labels.surface_get_array_len(0)==117+20*4)
			var coords: PackedVector2Array = labels.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			for label in 9:
				var receiving: int = spare.route(label,spare.choices[label])%3
				var plate: Vector2 = coords[label*13+4]*game.Model.Labels.PRINT.get_size()
				assert(floori(plate.x/256)==label/3 and floori((plate.y-768)/64)==label%3)
				assert(game.service.scales.weights(label).x==[70,160,460,150,100,100,18,340,250][label])
				for j in range(8,13): assert(floori(coords[label*13+j].x*3)==receiving)
			await capture("tag-stack")
			ui.spare_slip(5)
			await capture("local-letter")
			press("Local news")
			assert(ui.page=="local_news" and ui.local_index==0)
			await capture("local-paper")
			press("Ask Dr. Chen")
			assert(spare.edition==85 and spare.paper_route()==7)
			await capture("paper-folded")
			press("Preview copies")
			assert(ui.planner.selected==7 and spare.headline() in ui.planner.notes.text)
			ui.open("notes")
			press("Local news")
			assert(ui.local_index==1 and ui.scale_index==8)
			press("Take back copies")
			press("Ask Inés")
			assert(spare.edition==58 and spare.paper_route()==5)
			spare.send_paper(game.service)
			game.street.mark_crates(game.service)
			assert(game.street.brands.replies==1 and spare.unanswered(5)==[1,2])
			var mail_uv: PackedVector2Array = game.street.brands.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
			var sealed := 0
			for k in range(117,mail_uv.size(),4):
				if mail_uv[k].x*768>96: sealed += 1
			assert(sealed==2)
			ui.close()
			ui.controls.show()
			game.crate_view(5)
			game.update_view()
			await capture("tag-replies")
			case_key(KEY_U)
			assert(ui.page=="local_news" and ui.guide.reading and ui.local_index==1 and ui.scale_index==5)
			await capture("crate-news")
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.visible and ui.guide.selected==5)
			ui.controls.hide()
			ui.spare_slip(5)
			press("Unanswered")
			assert(ui.local_index==1 and not ui.guide.reading)
			case_key(KEY_ESCAPE)
			assert(ui.page=="spares")
			ui.spare_slip(5)
			press("Local news")
			await capture("paper-answer")
			press("Next clipping")
			assert(ui.local_index==1)
			case_key(KEY_ESCAPE)
			assert(ui.page=="spares" and ui.scale_index==5)
			press("Local news")
			press("Other letter")
			assert(ui.page=="spares" and ui.scale_index==8)
			ui.close()
			# Six gifts in Red Bluff and three in Cottonwood fill three pages.
			spare.choices = [0,0,0,1,1,1,0,0,0]
			spare.replies[58] = game.service.day-1
			assert(spare.fold(87))
			ui.open("register")
			await capture("paper-register")
			press("Local news")
			assert(ui.papers.stories.size()==18 and ui.papers.selected==2)
			assert(root.gui_get_focus_owner().text.begins_with("Correction in blue"))
			await capture("paper-index")
			press("Correction in blue")
			assert(ui.page=="local_news" and ui.scale_index==5)
			case_key(KEY_ESCAPE)
			assert(ui.page=="papers" and ui.papers.selected==2)
			press("Next page")
			assert(ui.papers.selected==6)
			await capture("paper-middle")
			press("Next page")
			assert(ui.papers.selected==12)
			press("An extra inch")
			assert(ui.scale_index==0 and ui.page=="local_news")
			press("Folded")
			assert(ui.scale_index==8 and ui.papers.selected==0)
			press("Take back copies")
			press("Back to the papers")
			assert(ui.papers.selected==0)
			case_key(KEY_ESCAPE)
			assert(ui.page=="register" and root.gui_get_focus_owner()==ui.logbook.press)
			ui.close()
			var board = game.scenery.replies
			assert(board.keys==[58])
			ui.controls.show()
			case_key(KEY_T,true)
			ui.views.pressed.emit()
			press("Pinned replies")
			assert(ui.guide.at_replies() and ui.guide.visible)
			await capture("pinned-first")
			case_key(KEY_ENTER)
			assert(ui.page=="local_news" and ui.guide.reading and ui.scale_index==5)
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.visible)
			for i in 9:
				for j in spare.neighbors(i):
					if i<j and spare.sent(i,j)<0: spare.replies[10*i+j] = 10+spare.replies.size()
			var real_day = game.service.day
			game.service.day = 28
			game.refresh()
			assert(board.keys.size()==18 and board.multimesh.instance_count==18)
			game.street.mark_crates(game.service)
			assert(game.street.brands.mesh.get_faces().size()==189+36*6)
			for label in 9: assert(spare.unanswered(label).is_empty())
			for i in 18: assert(ui.guide.slot(ui.guide.hook(i))==i)
			await capture("pinned-full")
			assert(ui.notes.collect(ui).any(func(entry): return entry[0].begins_with("Choose the front page")))
			ui.open("register")
			press("Local news")
			var original_story: int = ui.papers.selected
			press("Choose the front page")
			assert(ui.page=="home_edition" and spare.lead==-1)
			case_key(KEY_LEFT)
			assert(ui.papers.proof==posmod(original_story-1,18))
			await capture("edition-proof")
			case_key(KEY_ESCAPE)
			assert(ui.page=="papers" and ui.papers.selected==original_story and spare.lead==-1)
			press("Choose the front page")
			press("Next lead")
			press("Print this edition")
			var printed_story: int = spare.lead
			assert(spare.replies.has(printed_story))
			await capture("edition-front")
			for down in [true,false]:
				var proof_key := InputEventKey.new()
				proof_key.keycode = KEY_RIGHT
				proof_key.pressed = down
				root.push_input(proof_key)
				await process_frame
			assert(ui.papers.proof==posmod(original_story+2,18))
			press("Replace the front page")
			assert(spare.lead!=printed_story and not ui.notes.collect(ui).any(func(entry): return entry[0].begins_with("Choose the front page")))
			var chosen_story: int = ui.papers.proof
			press("Back to the papers")
			press("Read the home edition")
			assert(ui.papers.proof==chosen_story)
			ui.close()
			spare.lead = -1
			case_key(KEY_LEFT)
			assert(ui.guide.selected==17)
			case_key(KEY_UP)
			assert(ui.guide.selected==11)
			case_key(KEY_DOWN)
			assert(ui.guide.selected==17)
			game.orbit(Vector2(29,4))
			game.update_view()
			for i in 18: assert(ui.guide.slot(ui.guide.hook(i))==i)
			await capture("pinned-guided")
			click_hook(0)
			assert(ui.page=="local_news" and ui.scale_index==5)
			press("Back to the doors")
			case_key(KEY_H)
			game.evening = 0.
			game.lighting()
			game.update_view()
			await capture("pinned-all")
			game.evening = 1.
			game.lighting()
			case_key(KEY_P)
			assert(not board.visible)
			game.service.day = real_day
			spare.replies.clear()
			game.refresh()
			spare.dates = old_dates
			spare.choices = picks
			game.street.mark_crates(game.service)
			game.reset_view()
			ui.controls.show()
			game.update_view()
			ui.open_scales()
			press("Lantern show")
			for step in 3: case_key(KEY_RIGHT)
			var concert = game.projection
			assert(concert.current==2 and concert.score.playing)
			assert(absf(concert.score.stream.get_length()-16.)<0.05)
			await capture("lantern-score")
			case_key(KEY_M)
			assert(game.muted and not concert.score.playing)
			case_key(KEY_R)
			assert(game.muted and not concert.score.playing)
			case_key(KEY_M)
			assert(not game.muted and concert.score.playing)
			case_key(KEY_R)
			assert(concert.score.playing and game.projection==concert)
			case_key(KEY_RIGHT)
			assert(not concert.score.playing and concert.score.stream==null)
			case_key(KEY_P)
			assert(concert.running and concert.current==0 and concert.duration()==8.)
			concert._process(7.7)
			case_key(KEY_SPACE)
			assert(concert.held and concert.lamp.get_shader_parameter("iris")<0.5)
			await capture("lantern-iris")
			concert._process(5.)
			assert(concert.current==0)
			case_key(KEY_P)
			concert._process(0.31)
			assert(concert.current==1)
			concert._process(8.)
			assert(concert.current==2 and concert.duration()==16. and concert.score.playing)
			concert._process(4.)
			case_key(KEY_P)
			assert(concert.score.stream_paused)
			case_key(KEY_M)
			assert(game.muted and not concert.score.playing)
			case_key(KEY_M)
			assert(concert.score.stream_paused and not game.muted)
			await capture("lantern-pause")
			case_key(KEY_SPACE)
			assert(not concert.score.stream_paused)
			concert._process(12.)
			assert(concert.current==3 and not concert.score.playing)
			for i in 3: concert._process(8.)
			assert(not concert.running and concert.current==5 and "The end" in concert.title.text)
			assert(concert.lamp.get_shader_parameter("iris")==1.)
			await capture("lantern-end")
			case_key(KEY_P)
			case_key(KEY_B)
			assert(not concert.running and concert.current==0)
			case_key(KEY_P)
			case_key(KEY_LEFT)
			assert(not concert.running and concert.current==5)
			var dates = concert.yard.encores
			concert.yard.encores = [1,2,3,4,5,6]
			case_key(KEY_P)
			for plate in 6:
				assert(concert.current==plate and concert.score.playing)
				assert(concert.score.stream.resource_path.ends_with(concert.TRACKS[plate]+".ogg"))
				assert(absf(concert.score.stream.get_length()-16.)<0.05)
				concert._process(16.)
			assert(not concert.running and not concert.score.playing and concert.current==5)
			concert.yard.encores = dates
			case_key(KEY_P)
			case_key(KEY_ESCAPE)
			ui.close()
			ui.read_letter(6)
			press("Window seat")
			press("Next reunion")
			assert(ui.seat_index==7)
			press("Back to the letter")
			assert(ui.letter_index==7 and ui.letter_route==2)
			ui.close()
		if trip>=6:
			assert(game.service.done==4 and ui.actions[2].disabled)
			game._process(0.86)
			assert(game.scenery.crane.flow==1)
		if trip%2==1 and trip<6:
			ui.choose(4)
			if trip==3:
				await capture("fair-board")
			press(game.service.TOWNS[freight])
			assert(game.service.fair.built[freight] and game.lamps.size()==6)
	assert(game.service.fair.ready() and game.service.done==4)
	ui.choose(4)
	press("Open the fair")
	assert(game.service.fair.opened)
	assert(game.band.playing and game.band.stream.get_length()>13)
	var trio = game.street.musicians
	assert(trio.mesh.get_surface_count()==1)
	game.sync_concert()
	assert(trio.beat>=0)
	game.toggle_sound()
	assert(not game.band.playing)
	game.sync_concert()
	assert(trio.beat==-1)
	# Give the dummy audio mixer time to release the stopped WAV playback.
	await create_timer(1.0).timeout
	game.toggle_sound()
	await capture("festival")
	var choices: Array = game.service.seats.choices.duplicate()
	for solo in 2:
		game.service.seats.choices[6] = -1
		ui.open("festival")
		press("Help the soloist")
		assert(ui.page=="seat" and ui.seat_index==6)
		press(game.service.seats.STORIES[6][1][solo])
		press("Back to the fair")
		assert(ui.page=="festival")
		if solo==1: await capture("encore")
		press("Encore")
		assert(game.band.stream==game.ENCORES[solo] and game.band.playing)
		game.sync_concert()
		assert(trio.arrangement==solo)
		game.band.stop()
		trio.conduct(.65,solo)
		if solo==0: await capture("soloist")
	game.service.seats.choices = choices
	ui.open("festival")
	press("Watch the band")
	assert(game.band.stream==preload("res://audio/fair.wav"))
	assert(ui.page=="" and game.street_mode and game.distance<5)
	game.sync_concert()
	assert(game.band.playing and trio.beat>=0)
	game.reset_view()
	game.update_view()
	game.sync_concert()
	assert(trio.beat==-1)
	game.concert()
	game.band.stop()
	trio.conduct(1.75)
	assert(is_equal_approx(trio.beat,1.75*112/60))
	ui.controls.hide()
	game.update_view()
	await capture("concert")
	if render:
		game.distance = 1.73
		game.yaw = .33
		game.update_view()
		assert(not trio.small)
		trio.material_override.set_shader_parameter("blink_phase",.25)
		await capture("cornets")
		trio.conduct(-1)
		await capture("band-rest")
		game.focus = Vector3(3.01,.94,1.75)
		game.distance = .83
		game.pitch = .16
		game.yaw = -.89
		game.update_view()
		trio.conduct(.3*60./112.)
		await capture("valve-grip")
		game.focus += Vector3(.61,-.085,0.)
		game.yaw = -.58
		game.update_view()
		trio.conduct(6.2*60./112.)
		await capture("bass-grip")
		trio.material_override.set_shader_parameter("blink_phase",-1.)
	trio.conduct(-1)
	game.street_view()
	game.update_view()
	check_signs(game.street,[1,2,3],[23,23,23,16,16,16])
	await capture("fair")
	game.cycle_street()
	game.cycle_street()
	assert(game.porch==1 and not trio.visible and not game.street.press.visible)
	assert(not game.street.fair_batches.is_empty())
	for batch in game.street.fair_batches:
		assert(batch.visible_instance_count==game.street.fair_batches[batch])
	var fair_light: float = game.evening
	game.evening = 0.0
	game.lighting()
	await capture("porch-day")
	game.evening = fair_light
	game.lighting()
	game.street_view()
	assert(trio.visible and game.street.press.visible)
	for batch in game.street.fair_batches:
		assert(batch.visible_instance_count==-1)
	ui.controls.show()
	var s = game.service
	var d = s.district
	projects_key()
	await capture("fair-projects")
	check_directory(3,"Gazette")
	press("Back to the planner")
	press("Back to the train")
	for site in 3:
		while s.funds<d.COST[site]:
			ui.reserve(0,s.day%3)
			ui.reserve(1,(s.day+1)%3)
			ui.choose(3)
			assert(game.moving)
			game._process(14.1)
		ui.choose(4)
		press("Fund "+d.NAMES[site])
		if site==1:
			await capture("commission")
		for stage in 2:
			if stage==1:
				ui.choose(4)
			press("Donate    /    "+d.NAMES[site])
			var job: Array = d.job(site)
			assert(s.fare(job[0],job[1])==0)
			if site==0 and stage==0:
				ui.plan_button.pressed.emit()
				assert(ui.planner.cells.keys()==[0,3,6])
				ui.planner.cells[0].pressed.emit()
				press("Book this trip")
				assert(d.pledge==site and s.manifest==[0,0])
			else:
				ui.reserve(1-job[0],site)
			if stage==0 and site!=1:
				await check_north_load("slates" if site==0 else "lenses")
			var before: int = s.funds
			var fare: int = s.quote()
			ui.choose(3)
			assert(game.moving and s.funds==before+fare)
			game._process(14.1)
			assert(d.stage[site]==stage+2)
	assert(d.stage==[3,3,3] and game.lamps.size()==6)
	ui.choose(4)
	press("Visit North Row")
	ui.controls.hide()
	game.update_view()
	await capture("north-row")
	ui.controls.show()
	ui.choose(4)
	await capture("outings")
	press("Donate    /    Schoolhouse")
	ui.reserve(1,1)
	ui.choose(3)
	assert(d.rides==1 and not game.construction)
	game._process(14.1)
	# Choose each town explicitly, including trips outside today's rotation.
	assert(d.stories()==0)
	var stall = game.street.press
	assert(stall.editions==[0,0,0])
	var empty_print: Mesh = stall.mesh
	for town in 3:
		ui.choose(4)
		press("Gazette")
		if town>0:
			press("Next edition")
		assert(ui.edition==town)
		for site in 3:
			if town==1 and site==1:
				press("Back to North Row")
				press("Gazette")
				assert(root.gui_get_focus_owner().text.begins_with("Book"))
				await capture("gazette")
			press("Book    /    "+d.OUTINGS[site])
			assert(s.manifest[0]==town and s.fare(0,town)==0)
			var freight: int = d.assignment()
			if town==1 and site==1:
				ui.plan_button.pressed.emit()
				assert(ui.planner.cells.keys()==[3,4,5])
				assert(ui.planner.selected==3+freight and "Story" in ui.planner.cells[3+freight].text)
				ui.planner.cells[3+freight].grab_focus()
				assert("Gazette story" in ui.planner.notes.text)
				await capture("pledge-plan")
				press("Compare")
				assert(ui.fare_book.options.size()==2 and ui.fare_book.rows.has(["Passengers","$0","$0"]))
				for key in ui.fare_book.options: assert(key/3==1)
				await capture("compare-pledge")
				case_key(KEY_ESCAPE)
				assert(ui.planner.selected==3+freight and s.manifest[0]==1)
				press("Back to the train")
			ui.choose(1)
			if town==1 and site==1:
				await capture("shipment")
			press(s.TOWNS[freight])
			assert("Ready for the Gazette" in ui.instruction.text)
			var supplies := [["ink","paper","paper"],["knives","hives","peaches"],["paper","lantern","spring"]]
			assert(game.cargo.packing==supplies[site][town])
			if site==1 and town==2:
				await check_produce("peaches")
			if (site==1 and town<2) or (site==2 and town>0):
				await check_north_load(supplies[site][town])
			ui.choose(3)
			assert(game.moving and d.published(site,town))
			assert(stall.editions!=d.printed)
			game._process(14.1)
			assert(game.street.press==stall and stall.editions==d.printed)
			assert(stall.mesh.get_surface_count()==1 and stall.mesh!=empty_print)
			if town==0 and site==0:
				ui.choose(4)
				press("Gazette")
				press("Visit the newsstand")
				assert(game.street_mode and not game.cars[0].visible)
				ui.controls.hide()
				game.update_view()
				await capture("first-issue")
				ui.controls.show()
				game.update_view()
				assert(ui.guide.visible and ui.guide.stand_items()==[9,10,11,0])
				assert(ui.guide.slot(ui.guide.hook(1))==-1)
				case_key(KEY_LEFT)
				assert(ui.guide.selected==0)
				case_key(KEY_ENTER)
				assert(ui.page=="clipping" and ui.guide.reading and ui.clipping_site==0)
				case_key(KEY_ESCAPE)
				assert(ui.page=="" and ui.guide.visible and ui.guide.selected==0)
				game.reset_view()
				game.update_view()
			ui.choose(4)
			press("Gazette")
			var index := town*3+site
			var c = d.clippings
			assert(root.gui_get_focus_owner().text=="Clip    /    "+c.HEADLINES[index])
			press("Clip    /    "+c.HEADLINES[index])
			assert(ui.page=="clipping" and ui.clipping_site==site)
			var reader: int = c.OWNER[index]
			if index==0:
				await capture("clipping")
				press(c.READERS[(reader+1)%3])
				assert(ui.missed_reader==1 and c.count()==0)
				await capture("clipping-retry")
				case_key(KEY_ESCAPE)
				assert(ui.page=="gazette" and root.gui_get_focus_owner().text.begins_with("Clip"))
				press("Clip")
			press(c.READERS[reader])
			assert(c.count()==index+1 and ui.page=="clipping")
			if index==0:
				await capture("clipping-reply")
			if index==8:
				press("Read the extra edition")
				assert(ui.page=="extra")
				await capture("extra-edition")
				case_key(KEY_ESCAPE)
				assert(root.gui_get_focus_owner().text.begins_with("Extra edition"))
			else:
				press("Back to ")
			press("Reply    /    "+c.HEADLINES[index])
			assert(ui.page=="clipping" and ui.clipping_site==site)
			case_key(KEY_ESCAPE)
			assert(ui.page=="gazette" and root.gui_get_focus_owner().text.ends_with(c.HEADLINES[index]))
		press("Back to North Row")
		press("Back")
	assert(d.rides==10 and d.stories()==9)
	ui.choose(4)
	press("Gazette")
	await capture("edition")
	press("Visit the newsstand")
	ui.controls.hide()
	game.update_view()
	await capture("newsstand")
	ui.controls.show()
	game.update_view()
	assert(ui.guide.visible and ui.guide.stand_items().size()==13)
	for item in 13: assert(ui.guide.slot(ui.guide.hook(item))==item)
	click_hook(12)
	assert(ui.page=="extra" and ui.guide.reading)
	press("Back to the stand")
	assert(ui.guide.selected==12)
	await capture("rack-volume")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	case_key(KEY_DOWN)
	assert(ui.guide.selected==1)
	case_key(KEY_UP)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==3)
	await capture("rack-card")
	game.orbit(Vector2(48,16))
	game.update_view()
	for item in 13: assert(ui.guide.slot(ui.guide.hook(item))==item)
	click_hook(7)
	assert(ui.page=="clipping" and ui.edition==2 and ui.clipping_site==1)
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.guide.selected==7)
	click_hook(11)
	assert(ui.page=="gazette" and ui.edition==2)
	press("Back to the stand")
	assert(ui.guide.visible and ui.guide.selected==11)
	game.build_shop(4)
	assert(game.street.press.editions==[7,7,7])
	await check_front_page()
	assert(s.fair.recipes==0)
	for town in [2,0,1]:
		for kind in [1,0]:
			ui.choose(kind)
			press(s.TOWNS[town])
		if town!=1:
			await check_produce("chiles" if town==0 else "pears")
		assert(s.fair.CIDER[town][0] in ui.instruction.text)
		ui.choose(3)
		assert(game.construction)
		game._process(14.1)
		assert(not s.fair.wants_recipe(town))
	ui.choose(4)
	press("Valley fair and letters")
	await capture("fair-visits")
	press("Letters from the valley")
	press("Dedication ticket")
	assert(game.service.charter.dedication==10)
	press("Ride the night train")
	game._process(3.2)
	ride_key.keycode = KEY_ESCAPE
	game._unhandled_input(ride_key)
	assert(ui.page=="finale" and s.celebrated and not game.special)
	press("Back to letters")
	press("Back to Main Street")
	press("Valley fair and letters")
	press("Inés’s cider recipes")
	await capture("recipes")
	press("Cider orders")
	press("Take the first order")
	press("Check and seal")
	assert(s.cider.sent==-1 and not ui.cider_message.is_empty())
	await capture("order-clues")
	press("Chile from")
	press("Honey from")
	assert(s.cider.labels==[1,0,2])
	press("Check and seal")
	assert(s.cider.sent==0 and ui.notes.collect(ui).any(func(entry): return "Printers’ supper" in entry[0]))
	await capture("order-deliveries")
	press("Preview Chile")
	assert(ui.planner.selected==1 and "Chile cider +$12" in ui.planner.notes.text and s.manifest==[-1,-1])
	await capture("order-plan")
	press("Back to the train")
	s.cider = preload("res://cider_orders.gd").new()
	ui.open("orders")
	case_key(KEY_ESCAPE)
	assert(ui.page=="cider")
	press("Visit the cider stall")
	assert(game.street.cider_steam.emitting)
	ui.controls.hide()
	game.update_view()
	await capture("cider")
	s.cider.restore([5,7,0,1,2])
	game.reset_view()
	game.update_view()
	ui.open("orders")
	press("Cider tastings")
	await capture("tastings")
	press("Red Bluff")
	press("Open a tasting")
	assert(s.cider.first==[-1,-2,-2] and s.cider.omit==[-1,-1,-1])
	case_key(KEY_ESCAPE)
	press("Silver Bend")
	await capture("bottle-plans")
	var before_plan: Array = s.manifest.duplicate()
	press("Plan Chile + Honey")
	assert(s.cider.omit==[-1,-1,2] and s.manifest==before_plan)
	await capture("bottle-start")
	press("Preview Pear")
	assert("Changes blend" in ui.planner.notes.text)
	press("Back to the train")
	ui.open("pitcher")
	press("Preview Chile")
	assert(ui.planner.selected==2 and "Next Honey" in ui.planner.notes.text)
	press("Back to the train")
	assert(s.cider.first==[-1,-2,-1])
	assert(ui.notes.collect(ui).any(func(entry): return "Cider tastings" in entry[0]))
	s.cider.deliver(0,2)
	var reminders: Array = ui.notes.collect(ui).filter(func(entry): return entry[0].begins_with("Bottle 9"))
	assert(reminders.size()==1 and reminders[0][0].ends_with("Honey"))
	reminders[0][1].call()
	assert(ui.page=="pitcher" and ui.tasting_town==2)
	assert(root.gui_get_focus_owner().text.begins_with("Preview Honey"))
	await capture("pitcher")
	press("Preview Honey")
	assert(ui.planner.selected==5 and "Honey cider +$12" in ui.planner.notes.text and "Finish bottle 9" in ui.planner.notes.text)
	press("Back to the train")
	s.cider.deliver(1,2)
	ui.open("pitcher")
	press("Second whistle")
	await capture("tasting-story")
	case_key(KEY_ESCAPE)
	assert(ui.page=="pitcher" and root.gui_get_focus_owner().text.begins_with("Second whistle"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="tastings" and root.gui_get_focus_owner().text.begins_with("Silver Bend"))
	press("Cottonwood")
	press("Plan Honey + Pear")
	assert(root.gui_get_focus_owner().text.begins_with("Preview Honey"))
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="orders")
	ui.close()
	s.cider.restore_tastings([0,-2,-2,-2])
	game.build_shop(4)
	game.cider_view()
	await capture("cider-tags")
	ui.controls.show()
	game.update_view()
	assert(ui.guide.visible and ui.guide.selected==5)
	await capture("cider-guide")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	case_key(KEY_ENTER)
	assert(ui.page=="cider_story")
	await capture("cider-story")
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.page=="")
	game.orbit(Vector2(38,8))
	game.zoom_by(0.93)
	game.update_view()
	for j in 6:
		var center: Vector3 = game.street.to_global(game.Model.cider_label(j))
		for k in [-1,0,1]:
			assert(ui.guide.slot(game.camera.unproject_position(center+Vector3(0.089*k,-0.035,0.009)))==j)
		assert(ui.guide.slot(ui.guide.hook(j,0.12))==-1)
		click_hook(j)
		assert(ui.page=="cider_story" and ui.guide.selected==j)
		press("Back to the cider stall")
		assert(ui.guide.visible)
	await check_blend_tiles()
	s.cider.restore([2,-1,1,2,0])
	game.build_shop(4)
	game.cider_view()
	assert(ui.guide.selected==1 and ui.guide.slot(ui.guide.hook(2))==-1)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	case_key(KEY_LEFT)
	case_key(KEY_ENTER)
	assert(ui.page=="cider_story" and ui.guide.selected==1)
	press("Back to the cider stall")
	assert(s.cider.index==2 and s.cider.labels==[1,2,0] and s.cider.sent==-1)
	ui.controls.hide()
	game.update_view()
	assert(not ui.guide.visible)
	s.cider = preload("res://cider_orders.gd").new()
	game.street_view()
	game.cycle_street()
	assert(not game.street.cider_steam.emitting)
	game.build_shop(4)
	assert(not game.street.press.visible)
	game.cider_view()
	game.update_view()
	assert(game.street.cider_steam.emitting)
	ui.controls.show()
	game.reset_view()
	game.update_view()
	assert(not game.street.cider_steam.emitting)
	ui.choose(4)
	await capture("mail-town")
	projects_key()
	await capture("mail-projects")
	# Returning from Town focuses North Row. Start the traversal at the mail desk.
	ui.sheet.find_child("mail",true,false).grab_focus()
	check_directory(5,"Copper Hotel")
	press("Railway mail")
	assert(s.funds>=s.MAIL_COST)
	press("Build the mail desk")
	assert(s.mail_open and game.scenery.mail_level==1)
	press("Visit the mail desk")
	assert(not game.cars[0].visible)
	for i in 4:
		ui.choose(0)
		if i==1:
			await capture("postage")
		press(s.TOWNS[i%3])
		ui.reserve(1,(i+1)%3)
		ui.choose(3)
		assert(game.scenery.mail_level==maxi(i,1))
		game._process(14.1)
		assert(game.scenery.mail_level==i+1)
	assert(s.replies==7)
	ui.choose(4)
	press("Railway mail")
	await capture("mail")
	press("Postmark album")
	assert(ui.page=="postmarks" and s.postmarks.mask==0)
	var planned: int = ui.postmark
	assert(planned/3==s.mail_town)
	await capture("postmarks")
	press("Needs bag")
	assert(ui.page=="postcard")
	case_key(KEY_ESCAPE)
	press("Preview    /")
	assert(ui.planner.selected==planned and "New postmark" in ui.planner.notes.text)
	press("Back to the train")
	s.postmarks.mask = 511
	game.scenery.show_mail(3,511)
	ui.open("postmarks")
	await capture("postmarks-full")
	press("Read card")
	await capture("postmark-card")
	press("Back to the album")
	press("See the seals")
	assert(game.focus==game.SORTING_FOCUS and game.scenery.glass.get_shader_parameter("postmarks")==511)
	assert(ui.guide.visible and ui.guide.selected==0)
	for i in 10:
		assert(ui.guide.slot(ui.guide.hook(i))==i)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==9)
	case_key(KEY_ENTER)
	assert(ui.page=="postmarks")
	press("See the seals")
	click_hook(5)
	assert(ui.page=="postcard" and ui.postmark==5)
	press("Back to the seals")
	assert(ui.page=="" and ui.guide.visible and ui.guide.selected==5)
	await capture("postmark-guide")
	ui.controls.hide()
	game.update_view()
	assert(not ui.guide.visible)
	await capture("postmark-seals")
	ui.controls.show()
	s.postmarks.mask = (1<<2)|(1<<7)
	game.scenery.show_mail(3,s.postmarks.mask)
	game.yaw = -1.8
	game.distance = 1.85
	game.update_view()
	assert(ui.guide.selected==2)
	for i in 10:
		assert(ui.guide.slot(ui.guide.hook(i))==(i if i in [2,7] else -1))
	case_key(KEY_LEFT)
	case_key(KEY_ENTER)
	assert(ui.page=="postcard" and ui.postmark==7)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and ui.guide.visible)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==2)
	game.sorting_view()
	s.postmarks.mask = 0
	game.scenery.show_mail(3)
	ui.guide.sync()
	assert(not ui.guide.visible)
	ui.open("postmarks")
	case_key(KEY_ESCAPE)
	press("Visit the mail desk")
	ui.controls.hide()
	game.update_view()
	await capture("mail-desk")
	game.street_view()
	assert(game.scenery.mail_batch.visible_instance_count==game.scenery.before_boardwalk)
	game.reset_view()
	assert(game.scenery.mail_batch.visible_instance_count==game.scenery.mail_batch.instance_count)
	ui.controls.show()
	game.update_view()
	await check_hotel()
	await check_album()
	await check_exhibition()
	await check_wire()
	await check_library()
	await check_almanac()
	ui.views.pressed.emit()
	await capture("views")
	var stop: Button = root.gui_get_focus_owner()
	for expected in ["Favorite views","Valley postcard","Ticket counter","Depot","Station clock"]:
		stop = stop.get_node(stop.focus_next)
		assert(stop.text.begins_with(expected))
	press("Station clock")
	assert(game.focus==game.scenery.platform.FACE)
	ui.views.pressed.emit()
	press("Stationmaster")
	assert(game.focus==game.KEEPER_FOCUS)
	ui.views.pressed.emit()
	press("Favorite views")
	await capture("favorites-empty")
	press("Save here    /    7")
	assert(root.gui_get_focus_owner().text.begins_with("Return    /    7"))
	press("Return    /    7")
	assert(ui.page=="" and game.focus==game.KEEPER_FOCUS)
	game.window_view(1)
	case_key(KEY_V)
	press("Favorite views")
	press("Save here    /    8")
	case_key(KEY_ESCAPE)
	assert(root.gui_get_focus_owner().text.begins_with("Favorite views"))
	press("Ride with")
	case_key(KEY_N)
	case_key(KEY_N)
	case_key(KEY_N)
	assert(game.cab_view)
	case_key(KEY_V)
	press("Fireman")
	assert(game.fireman_view)
	case_key(KEY_V)
	press("Favorite views")
	press("Save here    /    9")
	await capture("favorites")
	press("Return    /    8")
	assert(game.street_mode and game.porch==1 and not game.follow)
	case_key(KEY_H)
	case_key(KEY_9)
	assert(game.follow and game.cab_view and game.fireman_view and not game.street_mode and game.porch<0)
	case_key(KEY_7)
	assert(not game.follow and game.focus==game.KEEPER_FOCUS)
	case_key(KEY_H)
	game.reset_view()
	ui.views.pressed.emit()
	press("Back")
	ui.open("menu")
	press("New railway")
	assert(root.gui_get_focus_owner().text=="Back")
	press("Back")
	press("Settings")
	assert(ui.page=="options")
	await capture("settings")
	assert(ui.filter_button.text.ends_with("Auto · FXAA"))
	for pair in [[0,2],[0,1],[1,0],[2,0],[0,0],[0,1]]:
		press("Anti-aliasing")
		assert(root.msaa_3d==pair[0] and root.screen_space_aa==pair[1])
		assert(root.gui_get_focus_owner()==ui.filter_button and game.quality==1)
		assert(is_equal_approx(root.scaling_3d_scale,.85))
	assert(game.display.smoothing=="Auto")
	for scale in [50,67,75,85,100,0]:
		press("3D scale")
		assert(game.display.percent==scale and root.gui_get_focus_owner()==ui.scale_button)
		assert(is_equal_approx(root.scaling_3d_scale,scale*.01 if scale else .85))
	assert(game.display.next_size(Vector2i(1280,720),Vector2i(1900,1000))==Vector2i(1600,900))
	assert(game.display.next_size(Vector2i(1920,1080),Vector2i(1920,1040))==Vector2i(960,540))
	press("Station music")
	assert(game.porch_music.level==2)
	press("Ambience")
	assert(game.ambience.level==2 and not game.ambience.enabled)
	press("Sound")
	assert(game.muted and not game.band.playing)
	# The album starts a new WAV late in the run. Allow the dummy mixer to drain
	# after muting it, just as we do after the festival.
	if not render:
		await create_timer(1.0).timeout
	press("Graphics")
	assert(game.quality==2 and is_equal_approx(root.scaling_3d_scale,1.))
	assert(ui.filter_button.text.ends_with("Auto · 4× MSAA") and root.msaa_3d==Viewport.MSAA_4X)
	press("Back")
	assert(ui.page=="menu" and root.gui_get_focus_owner().text=="Settings")
	await capture("menu")
	press("Station notes")
	await capture("station-notes")
	assert(not ui.notes.collect(ui).any(func(entry): return entry[0].begins_with("Switching yard")))
	press("Copper Hotel    /    Indigo cloth for Nell")
	assert(ui.page=="guest" and ui.guest_page==2)
	ui.close()
	ui.open("menu")
	press("Station notes")
	case_key(KEY_ESCAPE)
	assert(ui.page=="menu" and root.gui_get_focus_owner().text=="Station notes")
	press("Resume")
	assert(ui.page=="")
	ui.cover.show_cover()
	assert(ui.cover.start_button.text=="Continue railway")
	assert("9 of 9 pages" in ui.cover.message.text)
	await capture("resume")
	await check_garden()
	await check_stars()
	await check_signals()
	await check_lost()
	await check_sewing()
	await check_market_register()
	ui.read_letter(6)
	press("Window seat")
	assert(game.service.seats.reunited.count(0)==0)
	await capture("reunion-complete")
	for i in 9:
		press("Next keepsake")
		assert(ui.seat_index==(7+i)%9)
		await capture("keepsake-%d"%ui.seat_index)
	press("Back to the letter")
	assert(ui.letter_index==6 and ui.letter_route==2)
	ui.close()
	await check_carriage()
	await check_busy_planner()
	await check_porter_line()
	await check_first_office()
	await check_connections()
	await check_cider_cart()
	await check_west_invitations()
	await check_round_letters()
	await check_opening_days()
	await check_red_bluff()
	await check_town_tunes()
	await check_east_notes()
	await check_cottonwood()
	await check_east()
	await check_orchard()
	await check_star_relay()
	await check_departures()
	await check_charter_lines()
	await check_bend()
	await check_limited()
	await check_canyon()
	await check_mail_jobs()
	await check_hill_post()
	await check_mailbag()
	await check_bend_notes()
	await check_map()
	await check_final_connections()
	await check_school_and_band()
	await check_flyer()
	await check_seed_reel()
	await check_counter()
	await check_branch_jobs()
	await check_shadow_play()
	await check_players()
	await check_pipes()
	for title in selected:
		assert(written.has(title),"No capture for view '%s'"%title)
	if render: print("Gallery    •    %d captures    •    %d initial draw waits (was %d)"%[captures,capture_frames,4*captures])
	print("Desk tests passed")
	quit()

func check_front_page():
	var s = game.service
	var prior = s.spares
	var gifts := preload("res://second_uses.gd").new()
	s.spares = gifts
	gifts.dates = [1,2,3,4,5,6,7,8,9]
	gifts.choices = [0,1,0,1,0,1,0,1,0]
	for i in 9:
		for j in gifts.neighbors(i):
			if i>j: gifts.replies[10*i+j] = gifts.replies.size()+10
	assert(gifts.choose_lead(85))
	game.build_shop(4)
	var stand = game.street.press
	assert(stand.headline==11 and stand.writer==8)
	assert(stand.mesh.get_surface_count()==1 and stand.mesh.get_faces().size()==36*3)
	var saved: Mesh = stand.mesh
	stand.update_issues(s.district.printed,gifts)
	assert(stand.mesh==saved)
	ui.home_edition()
	press("See your copy")
	assert(game.street_mode and game.distance==1.04 and game.view_book.valid(game.view_book.snapshot(game)))
	ui.controls.hide()
	game.update_view()
	await capture("printed-lead")
	ui.controls.show()
	game.update_view()
	assert(ui.guide.visible and ui.guide.stand_items()==[9])
	await capture("rack-home")
	click_hook(9)
	assert(ui.page=="home_edition" and ui.guide.reading)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and ui.guide.selected==9 and ui.guide.visible)
	case_key(KEY_ENTER)
	assert(ui.page=="home_edition")
	ui.papers.locate(20)
	ui.papers.proof = ui.papers.selected
	ui.open("home_edition")
	press("Replace the front page")
	assert(stand.headline==16 and stand.writer==2 and stand.mesh!=saved)
	press("Back to the stand")
	assert(ui.guide.visible and ui.guide.selected==10 and ui.guide.stand_items()==[10])
	ui.controls.hide()
	game.update_view()
	await capture("printed-revision")
	s.spares = prior
	ui.controls.show()
	stand.update_issues(s.district.printed,prior)
	assert(stand.headline==-1 and stand.mesh.get_faces().size()==28*3)
	game.press_view()

func check_scales():
	var key := InputEventKey.new()
	key.pressed = true
	key.keycode = KEY_Y
	key.meta_pressed = true
	game._unhandled_input(key)
	assert(ui.page=="")
	key.meta_pressed = false
	game._unhandled_input(key)
	assert(ui.page=="scales" and ui.scale_index==1 and game.street.brands.count==1)
	var scales = game.service.scales
	var before: int = game.service.funds
	# Keep eight weigh slips open to exercise the second sheet.
	var original: Array = scales.rear.duplicate()
	for i in range(1,9):
		assert(scales.move(game.service,i,0) and not scales.balanced(i))
	ui.open("menu")
	press("Station notes")
	press("Next page")
	assert(ui.notes.page==1)
	await capture("notes-second")
	press("Previous page")
	assert(ui.notes.page==0)
	press("Next page")
	press("Freight scales    /    "+game.service.CARGO[2][2])
	assert(ui.page=="scales" and ui.scale_index==8)
	scales.rear = original
	ui.next_slip(1)
	for i in range(1,9):
		assert(i==ui.scale_index)
		if i==2:
			await capture("scale-press")
		var target: int = [5,14,22,5,5,19,6,10,26][i]
		for j in scales.POUNDS[i].size():
			if (scales.rear[i]^target)&(1<<j):
				press("%d   /"%(j+1))
		assert(scales.balanced(i) and game.street.brands.count==i+1)
		if i!=8:
			press("Next shipment")
	assert(game.service.funds==before and game.service.manifest==[-1,-1])
	assert(game.street.brands.mesh.get_faces().size()==108)
	assert(not game.street.toy)
	await capture("scale-complete")
	press("Second uses")
	assert(ui.page=="spares" and ui.scale_index==8)
	await capture("spare-offer")
	press("Red Bluff    /    Line")
	press("Unpack")
	for step in 6: press("Next label")
	assert(ui.scale_index==5)
	press("Red Bluff    /    Carry")
	await capture("spare-packed")
	ui.close()
	ui.open("menu")
	press("Station notes")
	press("Second use    /")
	assert(ui.page=="spares" and ui.scale_index==5)
	press("Next label")
	press("Packed    /")
	assert(ui.scale_index==5)
	press("Preview delivery")
	assert(ui.planner.selected==6 and "Carry the morning papers" in ui.planner.notes.text)
	await capture("spare-train")
	press("Back to the train")
	assert(game.service.manifest==[-1,-1])
	ui.open_scales()
	press("Second uses")
	case_key(KEY_ESCAPE)
	assert(root.gui_get_focus_owner().text.begins_with("Second uses"))
	press("Switching yard")
	var yard = game.service.yard
	assert(ui.page=="yard" and yard.index==0)
	await capture("yard-first")
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = Vector2(220,180)
	for item in ui.sheet.get_children():
		if item.get_script()==preload("res://siding_card.gd"):
			item._gui_input(click)
			break
	assert(ui.siding==2)
	case_key(KEY_3)
	assert(ui.siding==-1 and yard.moves==0)
	case_key(KEY_1)
	assert(ui.siding==0)
	await capture("yard-lift")
	case_key(KEY_2)
	assert(yard.moves==1)
	ui.close()
	ui.open("menu")
	press("Station notes")
	press("Switching yard")
	assert(ui.page=="yard" and yard.moves==1)
	press("Undo")
	assert(yard.tracks==yard.LISTS[0] and yard.moves==0)
	press("Show a move")
	assert(ui.yard_tip==Vector2i(2,1) and yard.moves==0)
	await capture("yard-hint")
	case_key(KEY_H)
	assert(ui.yard_tip.x==-1 and ui.siding==-1)
	case_key(KEY_H)
	assert(root.gui_get_focus_owner().text.begins_with("3"))
	root.gui_get_focus_owner().pressed.emit()
	assert(ui.siding==2 and ui.yard_tip.y==1 and root.gui_get_focus_owner().text.begins_with("2"))
	await capture("yard-landing")
	root.gui_get_focus_owner().pressed.emit()
	assert(yard.moves==1 and ui.yard_tip.x==-1 and ui.siding==-1)
	var undo_move := InputEventKey.new()
	undo_move.pressed = true
	undo_move.keycode = KEY_Z
	undo_move.command_or_control_autoremap = true
	game._unhandled_input(undo_move)
	assert(yard.tracks==yard.LISTS[0] and yard.moves==0)
	await capture("yard-redo")
	undo_move.shift_pressed = true
	game._unhandled_input(undo_move)
	assert(yard.moves==1 and yard.redo_stack.is_empty())
	press("Undo")
	press("Redo")
	assert(yard.moves==1)
	press("Undo")
	for n in 9:
		assert(yard.index==n)
		if n==8: await capture("yard-last")
		for j in yard.minimum_moves():
			var step: Vector3i = yard.hint()
			case_key([KEY_1,KEY_2,KEY_3][step.x])
			case_key([KEY_1,KEY_2,KEY_3][step.y])
		assert(yard.tracks==yard.GOAL and yard.best[n]==yard.minimum_moves())
		assert(game.street.toy.pieces==1+(n+1)/3)
		if n in [0,2,5,8]:
			if n==0:
				case_key(KEY_H)
				assert(ui.yard_tip.x==-1)
				await capture("yard-done")
			press("Visit the toy train")
			assert(ui.page=="" and game.porch==0 and game.street_mode)
			ui.controls.hide()
			game.update_view()
			await capture("yard-toy-%d"%n)
			game.reset_view()
			game.update_view()
			ui.controls.show()
			ui.open_scales()
			press("Switching yard")
		if n==8:
			await capture("yard-complete")
			press("Extra work")
			assert(yard.index==yard.EXTRA and yard.cleared==0)
			await capture("yard-extra")
			var first: Vector3i = yard.hint()
			ui.pick_siding(first.x)
			ui.pick_siding(first.y)
			case_key(KEY_ESCAPE)
			press("Switching yard")
			assert(yard.moves==1 and ui.notes.collect(ui).any(func(entry): return "Extra No. 1" in entry[0]))
			press("Undo")
			press("Show a move")
			for j in yard.minimum_moves():
				var hint: Vector3i = yard.hint()
				ui.pick_siding(hint.x)
				ui.pick_siding(hint.y)
			assert(yard.cleared==1 and yard.perfect==1)
			await capture("yard-receipt")
			press("Next extra")
			assert(yard.tracks!=yard.extra_row(0))
			press("Nine lists")
			press("Extra work")
			assert(yard.tracks==yard.extra_row(1))
			var toy = game.street.toy
			assert(toy.badges==1 and toy.brass)
			for serial in range(2,7):
				var prior: Mesh = toy.mesh
				for j in yard.minimum_moves():
					var hint: Vector3i = yard.hint()
					ui.pick_siding(hint.x)
					ui.pick_siding(hint.y)
				assert(yard.cleared==serial and toy.badges==[1,2,2,2,3][serial-2])
				assert((prior!=toy.mesh)==(serial in [3,6]))
				if serial<6: press("Next extra")
			assert(toy.mesh.get_surface_count()==1 and toy.mesh.get_faces().size()<1208*3)
			press("Visit the toy train")
			ui.controls.hide()
			game.update_view()
			await capture("yard-emblems")
			game.reset_view()
			game.update_view()
			ui.controls.show()
			ui.open_scales()
			press("Switching yard")
			await capture("lantern-invite")
			press("Lantern tour")
			assert(yard.index==yard.TOUR and yard.minimum_moves()==12)
			await capture("lantern-order")
			for j in yard.guide[yard.tracks].z:
				var step: Vector3i = yard.guide[yard.tracks]
				ui.pick_siding(step.x)
				ui.pick_siding(step.y)
			assert("last" in ui.yard_note and yard.moves==8 and ui.siding== -1)
			await capture("lantern-detour")
			var detour: Array = yard.pack().duplicate(true)
			press("Extra work")
			assert(yard.index==yard.EXTRA and yard.parked.has(yard.TOUR))
			ui.close()
			ui.open("menu")
			press("Station notes")
			while not ui.sheet.get_children().any(func(item): return item is Button and item.text.begins_with("Resume    /    Lantern tour")):
				var prior: int = ui.notes.page
				press("Next page")
				assert(ui.notes.page>prior)
			await capture("yard-paused")
			press("Resume    /    Lantern tour")
			assert(ui.page=="yard" and yard.pack()==detour and yard.parked.is_empty())
			assert(ui.yard_note.begins_with("Resumed"))
			await capture("yard-resumed")
			press("Reset list")
			for stop in 6:
				press("Show a move")
				for j in yard.minimum_moves():
					var step: Vector3i = yard.hint()
					ui.pick_siding(step.x)
					ui.pick_siding(step.y)
				assert(yard.shows==stop+1 and yard.receipt()==yard.SLIDES[stop])
				if stop==0:
					press("Lantern show")
					case_key(KEY_RIGHT)
					assert(game.projection.current==0 and game.projection.count==1)
					case_key(KEY_P)
					assert(not game.projection.running)
					await capture("projected-peach")
					case_key(KEY_ESCAPE)
					assert(ui.page=="yard" and game.projection==null)
					assert(root.gui_get_focus_owner().text.begins_with("Lantern show"))
				if stop<5:
					await capture("lantern-slide-%d"%stop)
					press("Next stop")
			await capture("lantern-home")
			var saved_view = game.camera.transform
			var light_before = game.evening
			var state = yard.pack().duplicate(true)
			press("Lantern show")
			assert(game.projection.current==5 and game.projection.count==6)
			assert(root.get_camera_3d()==game.projection.lens and game.evening==1.)
			await capture("projected-engine")
			case_key(KEY_RIGHT)
			assert(game.projection.current==0)
			case_key(KEY_SPACE)
			assert(game.projection.current==1)
			case_key(KEY_L)
			assert(game.evening==0.)
			await capture("projected-trout")
			case_key(KEY_LEFT)
			assert(game.projection.current==0)
			case_key(KEY_ESCAPE)
			assert(root.get_camera_3d()==game.camera and game.camera.transform==saved_view)
			assert(game.evening==light_before and yard.pack()==state)
			press("Relay yard")
			assert(yard.index==yard.RELAY)
			press("Show a move")
			await capture("relay-yard")
			for j in yard.minimum_moves():
				var step: Vector3i = yard.hint()
				case_key(KEY_1+step.x)
				case_key(KEY_1+step.y)
			assert(yard.relays==1 and yard.receipt()==yard.RELAY_NOTES[0])
			await capture("relay-done")
			press("Switch crew")
			await capture("switch-orders")
			case_key(KEY_ESCAPE)
			assert(ui.page=="yard" and root.gui_get_focus_owner().text.begins_with("Switch crew"))
			press("Switch crew")
			press("Switch points")
			assert(ui.page=="planner" and ui.planner.selected==3 and "Switch points" in ui.planner.notes.text)
			await capture("switch-plan")
			press("Back to the train")
			ui.open_yard()
			assert(toy.relays==1)
			press("Visit the toy train")
			case_key(KEY_LEFT)
			assert(ui.guide.selected==2)
			case_key(KEY_ENTER)
			assert(ui.page=="signal_report")
			await capture("toy-locked")
			case_key(KEY_ESCAPE)
			case_key(KEY_RIGHT)
			case_key(KEY_ENTER)
			assert(ui.page=="planner" and ui.planner.selected==3)
			case_key(KEY_ESCAPE)
			assert(ui.guide.visible and ui.guide.selected==0)
			game.reset_view()
			ui.open_yard()
			for number in range(1,7):
				press("Next relay")
				assert(yard.relay_number()==number)
				var prior: Mesh = toy.mesh
				for j in yard.minimum_moves():
					var step: Vector3i = yard.hint()
					ui.pick_siding(step.x)
					ui.pick_siding(step.y)
				assert(toy.relays==mini(6,number+1))
				assert((prior==toy.mesh)==(number==6))
				if number in [2,5]:
					press("Visit the toy train")
					ui.controls.hide()
					game.update_view()
					await capture("relay-paint" if number==2 else "relay-gold")
					game.reset_view()
					game.update_view()
					ui.controls.show()
					ui.open_scales()
					press("Switching yard")
			assert(toy.mesh.get_surface_count()==1 and toy.mesh.get_faces().size()<1208*3)
			var repairs = yard.repairs
			repairs.dates = [1,2,3,0,0,0]
			press("Switch crew")
			await capture("switch-tests")
			case_key(KEY_ESCAPE)
			for last in 3:
				repairs.dates = [1,2,3,4,5,6]
				repairs.dates[3+last] = 7
				press("Switch crew")
				assert(ui.sheet.get_children().any(func(item): return item is Label and item.text==repairs.LAST[last]))
				if last==2: await capture("switch-complete")
				case_key(KEY_ESCAPE)
			for signal_mask in [7,23,63]:
				for bit in 6: repairs.dates[bit] = bit+1 if signal_mask & (1<<bit) else 0
				game.street.display_train(yard)
				assert(toy.signals==signal_mask and toy.mesh.get_surface_count()==1 and toy.mesh.get_faces().size()<1460*3)
				var painted: Mesh = toy.mesh
				game.street.display_train(yard)
				assert(toy.mesh==painted)
				press("Switch crew")
				press("See the toy signals")
				assert(ui.page=="" and game.street_mode)
				ui.controls.hide()
				await capture("toy-signals-%d"%signal_mask)
				ui.controls.show()
				game.update_view()
				await check_semaphores(toy,repairs,signal_mask)
				game.reset_view()
				game.update_view()
				ui.controls.show()
				ui.open_scales()
				press("Switching yard")
			repairs.dates.fill(0)
			game.street.display_train(yard)
			assert(toy.signals==0)
			press("Short siding")
			assert(yard.short_track()==0)
			case_key(KEY_2)
			case_key(KEY_1)
			case_key(KEY_3)
			case_key(KEY_1)
			assert(yard.moves==1 and ui.yard_note.contains("two cars"))
			await capture("short-full")
			press("Reset list")
			case_key(KEY_H)
			await capture("short-hint")
			for j in yard.minimum_moves():
				var step: Vector3i = yard.hint()
				ui.pick_siding(step.x)
				ui.pick_siding(step.y)
			assert(yard.short_runs==1 and yard.short_track()==0)
			await capture("short-done")
			var s = game.service
			var tickets: Array = s.manifest.duplicate()
			press("Lending shelf")
			await capture("lending-first")
			press("Lend to Cottonwood")
			assert(yard.lending.route()==1 and s.manifest==tickets)
			press("Remove tag")
			assert(yard.lending.owner==-1)
			press("Lend to Silver Bend")
			assert("Lend telescope" in ui.notes.trains.errands(s,0,2))
			press("Preview train")
			assert(ui.page=="planner" and ui.planner.selected==2 and "Lend telescope" in ui.planner.notes.text)
			assert(s.manifest==tickets)
			await capture("lending-plan")
			press("Back to the train")
			ui.open_yard()
			press("Lending shelf")
			press("Remove tag")
			case_key(KEY_ESCAPE)
			assert(ui.page=="yard" and root.gui_get_focus_owner().text.begins_with("Lending shelf"))
			assert(ui.notes.collect(ui).any(func(entry): return entry[0]==yard.lending.title()))
			var first_short: Array = yard.pack().duplicate(true)
			for run in 5:
				yard.start(yard.SHORT)
				for j in yard.minimum_moves():
					var hop: Vector3i = yard.hint()
					assert(yard.move(hop.x,hop.y))
			assert(yard.short_runs==6)
			yard.lending.borrowers = [1,2,0]
			ui.open("notes")
			ui.open("lending")
			await capture("lending-away")
			press("Bring home the beehive")
			assert(yard.lending.route()==7)
			await capture("lending-tag")
			press("Remove tag")
			yard.lending.returned = [1,2,0]
			ui.open("lending")
			await capture("lending-home")
			case_key(KEY_ESCAPE)
			assert(ui.page=="notes")
			await check_miniatures(yard)
			await check_loads(yard)
			yard.restore(first_short)
			game.street.display_train(yard)
			yard.lending = preload("res://lending.gd").new()
			ui.open_yard()
			press("Next short siding")
			assert(yard.short_track()==1)
			press("Relay yard")
			assert(ui.notes.collect(ui).any(func(entry): return entry[0]==repairs.title()))
			press("Lantern tour")
			assert(yard.tracks==yard.extra_row(26))
			case_key(KEY_ESCAPE)
			press("Switching yard")
			press("Extra work")
			assert(yard.cleared==6 and yard.perfect==6 and yard.tracks==yard.extra_row(6))
			press("Nine lists")
			break
		press("Next list")
		await process_frame
	assert(yard.index==0 and 0 not in yard.best)
	game.build_shop(game.service.level)
	assert(game.street.toy.pieces==4 and game.street.toy.badges==3 and game.street.toy.brass and game.street.toy.relays==6)
	case_key(KEY_1)
	case_key(KEY_2)
	press("Reset list")
	assert(yard.moves==0 and yard.best[0]==3)
	case_key(KEY_ESCAPE)
	assert(ui.page=="scales" and root.gui_get_focus_owner().text.begins_with("Switching yard"))
	assert(game.service.funds==before and game.service.manifest==[-1,-1])
	game.street_view()
	press("Lantern show")
	assert(not game.scenery.cut_open)
	case_key(KEY_ESCAPE)
	assert(ui.page=="scales" and game.scenery.cut_open)
	assert(root.gui_get_focus_owner().text.begins_with("Lantern show"))
	press("Lantern show")
	case_key(KEY_R)
	assert(game.projection==null and ui.page=="planner" and ui.planner.selected==3)
	assert("Music for Last show" in ui.planner.notes.text)
	await capture("lantern-plan")
	press("Back to the train")
	assert(game.service.manifest==[-1,-1] and game.service.funds==before)
	ui.open_scales()
	press("Visit the crates")
	assert(ui.page=="" and game.porch==0 and game.street_mode)
	ui.controls.hide()
	game.update_view()
	await capture("freight-brands")
	game.reset_view()
	game.update_view()
	ui.controls.show()

func check_hotel():
	var s = game.service
	var inn = s.hotel
	ui.choose(4)
	await capture("hotel-town")
	press("Copper Hotel")
	await capture("rooms")
	press("Furnish    /    Red Bluff")
	press("Furnish    /    Cottonwood")
	assert(inn.rooms==[1,1,0])
	press("Red Bluff")
	await capture("rosa-card")
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	game._unhandled_input(escape)
	assert(ui.page=="hotel" and root.gui_get_focus_owner().text.begins_with("Red Bluff"))
	press("Back to North Row")
	press("Back")
	var route := [[0,1],[1,1],[0,2],[2,0],[1,0],[2,0],[0,1],[1,2],[2,0]]
	for i in route.size():
		if i==1:
			ui.choose(4)
			press("Copper Hotel")
			press("Red Bluff")
			await capture("glass-request")
			press("Preview this trip")
			assert(ui.planner.selected==4 and "Welcome Julián" in ui.planner.notes.text)
			assert(s.manifest==[-1,-1])
			press("Back to the train")
		if i==3:
			ui.choose(4)
			press("Copper Hotel")
			press("Furnish    /    Silver Bend")
			press("Silver Bend")
			await capture("nell-card")
			press("Back to the hotel")
			press("Back to North Row")
			press("Back")
		if i==2:
			ui.choose(4)
			press("Copper Hotel")
			press("Red Bluff")
			await capture("rosa-home")
			press("Preview this trip")
			assert(ui.planner.selected==2 and s.manifest==[-1,-1])
			press("Book this trip")
			assert(s.manifest==route[i] and game.party.guest==0)
		else:
			for kind in 2:
				ui.choose(kind)
				if i==1 and kind==1:
					await capture("glass-plates")
				press(s.TOWNS[route[i][kind]])
		if i in [0,1,3]:
			var visitor: int = route[i][0]
			assert(game.party.guest==visitor and game.party.kit==["camera","violin","quilt"][visitor])
			game.platform_view(0)
			game._process(0.92)
			ui.controls.hide()
			game.update_view()
			await capture(["rosa-boarding","julian-boarding","nell-boarding"][visitor])
			if visitor!=1 and render:
				game._process(1.46 if visitor==0 else 1.16)
				game.focus = game.cars[2].transform*Vector3(-1.14,1.03,-.90)
				game.yaw = PI+1.13
				game.pitch = .09
				game.distance = 2.35
				game.update_view()
				var actor: Array = game.party.actors[2]
				var fabric: Color = game.party.batches[1].get_instance_custom_data(actor[3])
				var band: Color = game.party.batches[1].get_instance_custom_data(actor[4])
				assert(fabric.r==57 and band.r==58 and fabric.b>.3)
				assert(Vector3(fabric.g,fabric.b,fabric.a)==Vector3(band.g,band.b,band.a))
				await capture("rosa-sill" if visitor==0 else "nell-steps")
			ui.controls.show()
			game.reset_view()
			game.update_view()
		var old = game.street
		ui.choose(3)
		assert(game.construction and game.street==old)
		game._process(14.1)
		assert(not game.construction and game.street!=old)
		if i==1:
			assert(inn.rooms==[3,2,0])
			ui.choose(4)
			press("Copper Hotel")
			await capture("stays")
			press("Cottonwood")
			await capture("julian-card")
			press("Back to the hotel")
			assert(root.gui_get_focus_owner().text.begins_with("Cottonwood"))
			press("Visit the balcony")
			assert(game.street_mode and game.focus.y>3)
			ui.controls.hide()
			game.update_view()
			await capture("guests-balcony")
			ui.controls.show()
		if i==5:
			assert(inn.stays==[1,1,1] and inn.signatures()==3)
			ui.choose(4)
			press("Copper Hotel")
			press("Read the guestbook")
			await capture("guestbook")
			for room in 3:
				press(inn.GUEST[room])
				assert(ui.sheet.get_child(2).text==inn.ARRIVAL[room])
				assert(ui.sheet.get_child(3).text==inn.DEPARTURE[room])
				assert(ui.sheet.get_child(4).text==inn.ENTRY[room])
				if room==0:
					await capture("photograph")
				press("Back to the guestbook")
			press("Back to the hotel")
			press("Back to North Row")
			press("Back")
	assert(inn.rooms==[2,2,2] and inn.signatures()==3)
	ui.meet_guest(0)
	await capture("repeat-guest")
	press("Workroom")
	await capture("workroom")
	case_key(KEY_ESCAPE)
	assert(ui.page=="guest" and ui.guest_page==0)
	press("Workroom")
	press("The pear thief")
	assert(ui.planner.selected==4 and "Make The pear thief" in ui.planner.notes.text)
	press("Back to the train")
	inn.rooms[0] = inn.PACKED
	inn.making[0] = 1
	ui.meet_guest(0)
	await capture("packed-work")
	press("Workroom")
	await capture("send-work")
	press("Send to Silver Bend")
	assert(ui.planner.selected==2 and "The pear thief to Silver Bend" in ui.planner.notes.text)
	press("Back to the train")
	assert(s.guestbook_preview(0,2)=="")
	inn.stays[0] = 3
	inn.homes[0] = 0
	inn.homes[2] = 1
	var original_manifest: Array = s.manifest.duplicate()
	assert(s.guestbook_preview(-1,2)=="" and s.guestbook_preview(0,-1)=="")
	assert(s.guestbook_preview(1,2)=="")
	ui.meet_guest(0)
	press("Workroom")
	await capture("guestbook-destinations")
	press("Send to Silver Bend    /    Guestbook · All three towns")
	var booking_y := -1.0
	for f in 3:
		ui.planner.preview(ui,f)
		for frame in 3: await process_frame
		if f==0: booking_y = ui.planner.confirm.global_position.y
		assert(ui.planner.confirm.global_position.y==booking_y)
		assert(("Guestbook · "+[s.TOWNS[0],s.TOWNS[1],"All three towns"][f]) in ui.planner.notes.text)
	await capture("guestbook-plan")
	press("Back to the train")
	assert(s.manifest==original_manifest and inn.homes[1]==-1)
	s.manifest = [0,2]
	ui.choose(1)
	await capture("guestbook-freight")
	press("Back")
	ui.choose(0)
	await capture("guestbook-passengers")
	press("Back")
	s.manifest = original_manifest
	inn.homes.fill(-1)
	inn.making[0] = -1
	inn.rooms[0] = inn.VISITING
	assert(not game.street.keepsakes)
	inn.stays.fill(4)
	inn.homes = [0,2,1,1,0,2,2,1,0]
	ui.open("guestbook")
	for room in 3:
		press(inn.GUEST[room])
		assert("All three towns" in ui.sheet.get_child(5).text)
		assert(inn.LAST_PAGES[room][3] in ui.sheet.get_child(6).text)
		if room==2: await capture("last-guestbook-page")
		press("Back to the guestbook")
	ui.close()
	game.build_shop(4)
	var display = game.street.keepsakes
	assert(display.mesh.get_faces().size()==9*12 and display.visibility_range_end==10)
	assert(display.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var faces: MultiMesh
	for child in game.street.get_children():
		if child is MultiMeshInstance3D and child.multimesh.mesh==game.street.part_mesh(game.Model.HEAD):
			assert(not faces and child.visibility_range_end==14 and child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			faces = child.multimesh
	var vendors := int(s.fair.built[0])+int(s.fair.built[1])
	assert(faces and faces.instance_count==6+vendors)
	# Only a real renderer retains the transforms. The fair cutaway must
	# leave both the clerks and the three balcony guests in the prefix.
	if render:
		for i in faces.instance_count:
			var feet := faces.get_instance_transform(i).origin
			if i<3: assert(feet.z<0 and feet.y<1)
			elif i<6: assert(feet.y>2)
			else: assert(feet.z>0)
	for room in 3:
		ui.meet_guest(room)
		press("Workroom")
		if room==0: await capture("completed-work")
		press("See the balcony pictures")
		assert(game.street_mode and game.focus.x==game.Model.Keepsakes.box(room).x)
		assert(ui.guide.visible and ui.guide.selected==room*3)
		for item in range(3*room,3*room+3):
			assert(ui.guide.slot(ui.guide.hook(item,-0.055))==item)
			assert(ui.guide.slot(ui.guide.hook(item,0.09))==-1)
			click_hook(item)
			assert(ui.page=="souvenir" and ui.guide.selected==item)
			assert(ui.sheet.get_child(5).text.contains(inn.THANKS[item][inn.homes[item]]))
			if item==1: await capture("balcony-letter")
			if room==1:
				var source: AudioStreamPlayer = ui.fiddle
				assert(not source.playing and not source.stream.loop)
				assert(source.stream.resource_path.ends_with("fiddle_%d_%d.ogg"%[item%3,inn.homes[item]]))
				game.start_waltz()
				press("Listen")
				assert(not game.band.playing)
				assert(source.playing and ui.listen_button.text.begins_with("Stop"))
				if item==4: await capture("balcony-fiddle")
				case_key(KEY_M)
				assert(game.muted and not source.playing)
				case_key(KEY_L)
				assert(not source.playing)
				press("Unmute")
				assert(not game.muted and not source.playing)
				case_key(KEY_L)
				assert(source.playing)
				press("Stop")
				assert(not source.playing)
				case_key(KEY_L)
				case_key(KEY_ESCAPE)
				assert(not source.playing and not ui.fiddle and ui.guide.visible)
				continue
			assert(not ui.fiddle)
			case_key(KEY_ESCAPE)
			assert(ui.guide.visible and ui.page=="" and ui.guide.selected==item)
		case_key(KEY_RIGHT)
		assert(ui.guide.selected==(room+1)%3*3 and ui.guide.picture_room()==(room+1)%3)
		case_key(KEY_LEFT)
		assert(ui.guide.selected==room*3+2 and ui.guide.picture_room()==room)
		if room==0:
			await capture("balcony-guide")
			case_key(KEY_ENTER)
			press("Back to the balcony")
		ui.controls.hide()
		game.update_view()
		await capture("balcony-art-"+str(room))
		ui.controls.show()
	inn.homes = [-1,2,-1,-1,-1,-1,0,-1,-1]
	game.build_shop(4)
	game.keepsake_view(0)
	assert(ui.guide.selected==1 and ui.guide.slot(ui.guide.hook(0))==-1)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==6)
	game.distance = 2.25
	game.yaw = -0.2
	game.update_view()
	assert(ui.guide.slot(ui.guide.hook(6))==6)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==1)
	inn.homes.fill(-1)
	inn.stays.fill(1)
	game.build_shop(4)
	assert(not game.street.keepsakes)
	game.hotel_view()
	ui.controls.hide()
	game.update_view()
	await capture("hotel")
	ui.controls.show()
	game.reset_view()
	game.update_view()

func check_album():
	var book = game.service.album
	var key := InputEventKey.new()
	key.pressed = true
	for i in 4:
		var slot := i%3
		ui.choose(4)
		press("Copper Hotel")
		if i==0:
			await capture("hotel-camera")
		press("Rosa’s camera")
		if i==0:
			await capture("camera")
			press(book.SCENE[2])
			ui.choose(4)
			press("Copper Hotel")
			press("Rosa’s camera")
			press("Cancel next shot")
			assert(book.selected==-1)
			ui.open("album")
		if i==3:
			press("Play the valley waltz")
			assert(game.band.playing)
			await capture("album")
		press(book.SCENE[slot])
		if i==3:
			await capture("print")
			press("Retake next trip")
		assert(ui.page=="" and book.selected==slot)
		ui.reserve(0,slot)
		ui.reserve(1,slot)
		ui.choose(3)
		game._process(15.0)
		assert(game.moving and game.darkroom.visible and game.darkroom.mask.visible and not ui.controls.visible)
		var initial_zoom: float = game.distance
		var initial_yaw: float = game.yaw
		case_key(KEY_RIGHT)
		case_key(KEY_EQUAL)
		assert(game.yaw!=initial_yaw and game.distance<initial_zoom)
		case_key(KEY_R)
		assert(is_equal_approx(game.yaw,initial_yaw) and is_equal_approx(game.distance,initial_zoom))
		var frozen: float = game.journey
		var clock: float = game.mechanism.smoke.clock
		game._process(0.2)
		assert(game.mechanism.smoke.clock==clock)
		assert(game.journey==frozen and is_equal_approx(frozen*14,book.SECONDS[slot]))
		var previous: String = book.plates[slot]
		if i==3:
			key.keycode = KEY_ESCAPE
			game._unhandled_input(key)
			assert(book.plates[slot]==previous and book.count()==3)
		else:
			key.keycode = KEY_R
			game._unhandled_input(key)
			if i==2:
				key.keycode = KEY_L
				game._unhandled_input(key)
				assert(game.evening==1)
			if render:
				await capture(["shutter","framing","evening-plate"][slot])
				assert(root.get_visible_rect().encloses(game.darkroom.get_global_rect()))
				key.keycode = KEY_ENTER
				game._unhandled_input(key)
				assert(game.darkroom.exposing and not game.darkroom.mask.visible)
				await RenderingServer.frame_post_draw
				await process_frame
			else:
				game.darkroom.develop(Image.create(1152,720,false,Image.FORMAT_RGB8))
			assert(book.count()==i+1 and book.photo(slot).get_size()==Vector2i(960,540))
			assert(game.service.register.entries[0].notes.back().begins_with("Photograph"))
		assert(ui.controls.visible and not game.darkroom.visible and book.selected==-1)
		game._process(14.1)
		assert(not game.moving)
	# Round-trip all three prints together, using the rendered photographs in CI.
	var restored = preload("res://service.gd").new()
	var path := "user://album-test.cfg"
	assert(game.service.save_game(path,1)==OK)
	assert(restored.restore(path)==1 and restored.album.plates==book.plates)
	assert(restored.plan_photo(1))
	var retake := Image.create(320,180,false,Image.FORMAT_RGB8)
	retake.fill(Color("bb6536"))
	assert(restored.album.develop(retake))
	for i in 3:
		assert((restored.album.plates[i]==book.plates[i])==(i!=1))

func check_exhibition():
	var s = game.service
	var tour = s.show
	var funds: int = s.funds
	assert(funds>=tour.COST and game.gallery==null)
	ui.choose(4)
	press("Copper Hotel")
	press("Traveling exhibition")
	await capture("gallery-plan")
	press("Build the gallery")
	assert(s.funds==funds-tour.COST and not s.open_gallery())
	assert(game.gallery and not game.gallery.visible)
	press("Back to the train")
	var atlas
	for i in 4:
		var passenger: int = [2,0,0,1][i]
		var freight: int = [0,2,1,2][i]
		var extra: int = [20,0,20,75][i]
		if i==3:
			ui.plan_button.pressed.emit()
			assert(ui.planner.selected==passenger*3+freight and "Exhibition +$75" in ui.planner.notes.text)
			await capture("tour-plan")
			press("Book this trip")
			assert(s.manifest==[passenger,freight] and not game.moving)
		else:
			ui.choose(0)
			press(s.TOWNS[passenger])
			ui.choose(1)
			if i==2:
				await capture("gallery-freight")
			press(s.TOWNS[freight])
		assert(s.quote()==s.fare(0,passenger)+s.fare(1,freight)+extra)
		var before: int = s.funds
		var price: int = s.quote()
		var installed: int = game.gallery.mounted
		ui.choose(3)
		assert(s.funds==before+price and game.gallery.mounted==installed)
		game._process(14.1)
		assert(game.gallery.mounted==[4,4,5,7][i])
		assert(game.gallery.multimesh.visible_instance_count==[1,1,2,3][i])
		if i==0:
			atlas = game.gallery.atlas
			assert(tour.leg==1 and tour.route==4)
			ui.choose(4)
			press("Copper Hotel")
			press("Traveling exhibition")
			await capture("gallery-route")
			press("Visit the gallery")
			ui.controls.hide()
			game.update_view()
			await capture("first-frame")
			ui.controls.show()
		assert(atlas==game.gallery.atlas)
	assert(tour.circuits==1 and tour.different()==1 and tour.leg==0)
	ui.choose(4)
	press("Copper Hotel")
	press("Traveling exhibition")
	await capture("exhibition")
	press("Route book")
	await capture("route-book")
	press("Back to the exhibition")
	press("Visit the gallery")
	ui.controls.hide()
	game.update_view()
	assert(game.gallery.ribbons==16)
	await capture("gallery")
	ui.controls.show()
	game.reset_view()
	for route in tour.ROUTES:
		if route==tour.ROUTES[4]:
			continue
		for step in 3:
			ui.reserve(0,route[step])
			ui.reserve(1,route[(step+1)%3])
			ui.choose(3)
			game._process(14.1)
	assert(game.gallery.ribbons==63 and tour.different()==6)
	ui.plan_button.pressed.emit()
	assert("Repeat" in ui.planner.cells[1].text)
	press("Station projects")
	await capture("projects")
	check_directory(9,"traveling library")
	press("Traveling exhibition")
	assert(ui.page=="exhibition")
	press("Back to the train")
	assert(game.gallery.atlas==atlas)
	ui.choose(4)
	press("Copper Hotel")
	press("Traveling exhibition")
	press("Route book")
	await capture("ribbons")
	press("Back to the exhibition")
	press("Visit the gallery")
	ui.controls.hide()
	game.update_view()
	game.sunset = true
	game._process(3)
	await capture("gallery-night")
	ui.controls.show()
	game.reset_view()
	game.sunset = false
	game._process(3)
	# A retake replaces one panel on the existing material.
	var first = game.gallery.copies.duplicate()
	var book = preload("res://album.gd").new()
	book.restore([1,s.album.plates.duplicate()])
	assert(book.develop(Image.create(320,180,false,Image.FORMAT_RGB8)))
	game.gallery.hang(book,7)
	assert(game.gallery.copies[0]==first[0] and game.gallery.copies[1]!=first[1] and game.gallery.copies[2]==first[2])
	assert(game.gallery.atlas==atlas)
	game.gallery.hang(s.album,7)

func check_wire():
	var s = game.service
	var wire = s.wire
	var funds: int = s.funds
	ui.plan_button.pressed.emit()
	press("Station projects")
	press("Telegraph")
	await capture("wire-plan")
	for town in [2,0,1]:
		press("Connect "+s.TOWNS[town])
	assert(wire.stage==[1,1,1] and s.funds==funds-wire.COST*3)
	press("Plan a trip")
	for i in 4:
		var p := maxi(0,i-1)
		var f := mini(i,2)
		assert("Telegraph" in ui.planner.cells[p*3+f].text)
		ui.planner.cells[p*3+f].grab_focus()
		if i==1:
			await capture("wire-pair")
		press("Book this trip")
		if i<3:
			assert(game.cargo.packing==["sounder","glass","copper"][i])
			game.platform_view(1)
			game._process(0.83)
			await capture(["brass-sounder","insulators","copper-wire"][i])
		if i>0:
			assert(game.loading[0].request.begins_with(wire.OPERATOR[i-1]))
		ui.choose(3)
		assert(game.moving and wire.active()==i and not game.platform_light.visible)
		game._process(14.1)
		ui.plan_button.pressed.emit()
		projects_key()
		if i<3:
			assert("Test  ·  "+s.TOWNS[i] in root.gui_get_focus_owner().text)
		press("Telegraph")
		if i==3:
			break
		assert(wire.stage[i]==wire.KEY)
		press("Test the line    /    "+s.TOWNS[i])
		if i==0:
			press("Short tap")
			assert("Try" in ui.key_feedback.text and wire.typed[0]=="")
		for mark in wire.CALL[i]:
			if i==0:
				var tap := InputEventKey.new()
				tap.keycode = KEY_PERIOD if mark=="." else KEY_MINUS
				tap.pressed = true
				game._unhandled_input(tap)
				if wire.typed[i]=="-.":
					await capture("sounder")
			else:
				press("Short tap" if mark=="." else "Long tap")
		assert(ui.page=="wire" and wire.stage[i]==wire.PASSENGER)
		press("Plan a trip")
	await capture("wire-finale")
	press("Visit the telegraph office")
	ui.controls.hide()
	game.update_view()
	await capture("wire-office")
	game.cycle_street()
	game.cycle_street()
	assert(game.porch==0)
	var pole: Vector3 = preload("res://wire_office.gd").POSTS[3]
	var camera: Vector3 = game.camera.position
	assert(Vector2(camera.x-pole.x,camera.z-pole.z).length()>1.0)
	await capture("porch-telegraph")
	assert(game.street.brands.count==9)
	game.crate_view()
	await capture("labels-telegraph")
	ui.controls.show()
	game.reset_view()
	ui.plan_button.pressed.emit()
	press("Station projects")
	press("Telegraph")
	press("Follow the wires")
	ui.controls.hide()
	game.update_view()
	await capture("poles")
	ui.controls.show()
	game.reset_view()
	ui.plan_button.pressed.emit()
	ui.planner.cells[4].grab_focus()
	assert("Telegraph +$24" in ui.planner.notes.text)
	press("Book this trip")
	if render:
		ui.views.pressed.emit()
		press("Valley postcard")
		ui.controls.hide()
		game.sunset = true
		game._process(3.0)
		await capture("postcard")
		game.number_seven()
		await capture("sunset")
		game.reset_view()
		game.focus = game.cars[2].position + Vector3.UP*1.25
		game.distance = 6.0
		game.pitch = 0.14
		game.yaw = game.cars[2].rotation.y-0.35
		game.update_view()
		await capture("night-coach")
		game.painted_view()
		await capture("passenger-windows")
		game.reset_view()
		game.sunset = false
		game._process(3)
		ui.controls.show()
		game.update_view()
	var before: int = s.funds
	var price: int = s.fare(0,1)+s.fare(1,1)+wire.BONUS
	ui.choose(3)
	assert(s.funds==before+price)
	game._process(14.1)

func check_library():
	var s = game.service
	var books = s.library
	ui.plan_button.pressed.emit()
	press("Station projects")
	await capture("late-projects")
	check_directory(10)
	assert("Lending desk" in root.gui_get_focus_owner().text)
	press("Traveling library")
	await capture("library-plan")
	press("Build the lending desk")
	assert(books.funded)
	for i in 10:
		var p := maxi(0,i-1)/3
		var f := mini(i/3,2)
		if i<9:
			press("Pack "+books.TITLES[i%3])
		if i==1:
			await capture("library")
			press("Desert Stars")
			assert(ui.planner.selected==0)
		else:
			press("Plan a trip")
		ui.planner.cells[p*3+f].grab_focus()
		if i==1:
			projects_key()
			assert("Packed  ·  The Orchard" in root.gui_get_focus_owner().text)
			press("Copper Hotel")
			assert(ui.page=="hotel")
			projects_key()
			assert(root.gui_get_focus_owner().name=="hotel")
			var resume := InputEventKey.new()
			resume.keycode = KEY_R
			resume.pressed = true
			game._unhandled_input(resume)
			assert(ui.page=="planner" and ui.planner.selected==0)
			assert("Exchange" in ui.planner.cells[0].text and "Reading +$30" in ui.planner.notes.text)
			await capture("exchange")
		var price: int = s.pair_quote(p,f)
		var before: int = s.funds
		press("Book this trip")
		assert(game.cargo.parcel==books.packed)
		if i==1:
			game.platform_view(1)
			game._process(0.83)
			await capture("book-cart")
		ui.choose(3)
		assert(game.moving and s.funds==before+price and books.count()==i)
		assert(not ui.books_button.visible)
		game._process(14.1)
		assert(ui.books_button.visible)
		if i==0:
			var key := InputEventKey.new()
			key.pressed = true
			key.keycode = KEY_K
			game._unhandled_input(key)
		else:
			ui.books_button.pressed.emit()
		assert(ui.page=="library")
	assert(books.seen==511 and books.held==[-1,-1,-1])
	await capture("library-finale")
	press("Readers’ telegrams")
	await capture("readers")
	for town in 3:
		assert(ui.reader_town==town)
		press("Next town")
	press("Back to the library")
	press("Visit the lending desk")
	ui.controls.hide()
	game.update_view()
	await capture("lending-desk")
	ui.controls.show()
	game.reset_view()
	game.update_view()

func check_almanac():
	var s = game.service
	var book = s.almanac
	ui.books_button.pressed.emit()
	press("Children’s almanac")
	await capture("ink")
	assert(s.funds>=book.COST)
	press("Buy paper and ink")
	assert(book.funded and book.pages.is_empty())
	await capture("almanac")
	var sequence := [0,4,8,1,5,6,2,3,7]
	for i in 9:
		if i==5:
			await capture("binding")
			var used: Array = ui.sheet.find_children("*","Label",true,false).filter(func(item): return "p. " in item.text)
			assert(used.size()==4)
		var key: int = sequence[i]
		press("Plan a trip")
		ui.planner.cells[key].grab_focus()
		assert(book.caption(key/3,key%3) in ui.planner.notes.text)
		assert(("Bind" if i%3==2 else "Print") in ui.planner.cells[key].text)
		if i==4:
			assert(s.print_bonus(1,0)==0)
			await capture("print-plan")
		var price: int = s.pair_quote(key/3,key%3)
		var funds: int = s.funds
		press("Book this trip")
		assert(s.quote()==price and book.pages.size()==i)
		ui.choose(3)
		assert(s.funds==funds+price and book.pages==sequence.slice(0,i+1))
		assert(game.moving and (i%3!=2 or game.construction))
		game._process(14.1)
		ui.books_button.pressed.emit()
		press("Children’s almanac")
	assert(book.volumes()==3)
	await capture("dedication-page")
	press("Read from the beginning")
	for i in 9:
		assert(ui.leaf==i and ui.page=="leaf")
		if i<3:
			await capture(["night-train","pear-tree","crossing"][i])
		press("First page" if i==8 else "Next page")
	assert(ui.leaf==0)
	press("Back to the almanac")
	press("Visit the bound copies")
	ui.controls.hide()
	game.update_view()
	await capture("bound-copies")
	ui.controls.show()
	game.reset_view()
	game.update_view()
	ui.plan_button.pressed.emit()
	var order: int = sequence[s.day%9]
	assert("Reprint" in ui.planner.cells[order].text)
	ui.planner.cells[order].grab_focus()
	press("Book this trip")
	ui.choose(3)
	assert("Reprinted" in s.last_report and book.pages==sequence)
	game._process(14.1)

func check_busy_planner():
	# Recreate a trip where both hotel bookings, a photo stop, a recipe,
	# mail, an exchange and printing all compete for space on the sheet.
	game.service.line = preload("res://signal_line.gd").new()
	game.service.stars = preload("res://stars.gd").new()
	game.service.garden = preload("res://garden.gd").new()
	var s = game.service
	s.seats.reunited[4] = 0
	s.fair.recipes = 0
	s.hotel.rooms = [s.hotel.VISITING,s.hotel.PACKED,s.hotel.READY]
	s.album.selected = 0
	s.mail_town = 1
	s.show.leg = 1
	s.show.route = 0
	s.library.held = [-1,0,1]
	s.library.packed = 2
	s.almanac.pages.clear()
	ui.reserve(0,1)
	assert(s.request(0,1)=="Orchard keepers" and game.party.guest==1 and game.party.kit=="violin")
	assert(s.select(1,1))
	var shelves: Array = s.library.held
	s.library.held = [-1,-1,-1]
	ui.open("notes")
	await capture("errand-notes")
	press("Errands by train")
	var routes: Array = ui.notes.trains.ranked(s)
	assert(routes.size()==9 and routes[0].key==4 and not routes[0].change)
	assert(routes.slice(1).all(func(item): return item.change))
	assert("Julián home" in routes[0].jobs and "Glass plates for Rosa" in routes[0].jobs)
	assert("Library parcel" in routes[0].jobs)
	await capture("errand-first")
	var finder = ui.notes.trains
	press("Next trains")
	press("Highest fare")
	var sorted: Array = finder.results(s,routes)
	assert(finder.page==0 and finder.order==finder.FARE)
	assert(root.gui_get_focus_owner().get_meta("train")==sorted[0].key)
	await capture("errand-fare")
	press("Next trains")
	root.gui_get_focus_owner().pressed.emit()
	assert(ui.planner.selected==sorted[3].key)
	case_key(KEY_ESCAPE)
	assert(finder.page==1 and finder.order==finder.FARE)
	assert(root.gui_get_focus_owner().get_meta("train")==sorted[3].key)
	press("Most jobs")
	assert(finder.page==0 and finder.order==finder.JOBS and s.manifest==[1,1])
	press("Find by errand")
	assert(ui.page=="errand_pick")
	await capture("errand-pick")
	press("Julián home")
	assert(finder.matching(routes).size()==3)
	press("Highest fare")
	assert(finder.wanted==["Julián home"] and finder.order==finder.FARE)
	press("Booked first")
	assert(root.gui_get_focus_owner().get_meta("train")==4)
	press("Add an errand")
	await capture("errand-add")
	press("Glass plates")
	assert(finder.matching(routes)==[routes[0]])
	assert(root.gui_get_focus_owner().get_meta("train")==4)
	await capture("errand-pair")
	root.gui_get_focus_owner().pressed.emit()
	assert(ui.page=="planner" and ui.planner.selected==4)
	var labels: Dictionary = ui.planner.errand_labels
	assert(labels.size()==2 and labels.values().all(func(label): return label.text.begins_with("On this train")))
	ui.planner.cells[3].grab_focus()
	assert(labels["Julián home"].text.begins_with("On this train") and labels["Glass plates for Rosa"].text.begins_with("Left behind"))
	await capture("errand-missed")
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	ui.planner.cells[0].grab_focus()
	assert(labels.values().all(func(label): return label.text.begins_with("Left behind")))
	case_key(KEY_ESCAPE)
	assert(ui.page=="errands" and root.gui_get_focus_owner().get_meta("train")==4 and s.manifest==[1,1])
	press("Change errand")
	assert(ui.page=="errand_pick" and root.gui_get_focus_owner().text.begins_with("Glass plates"))
	case_key(KEY_ESCAPE)
	assert(finder.wanted==["Julián home"])
	case_key(KEY_ESCAPE)
	assert(ui.page=="errand_pick" and root.gui_get_focus_owner().text.begins_with("Julián home"))
	press("Back to trains")
	assert(ui.page=="errands" and finder.wanted.is_empty())
	press("Next trains")
	await capture("errand-middle")
	press("Next trains")
	assert(ui.notes.trains.page==2)
	press("Previous trains")
	assert(ui.notes.trains.page==1)
	var other: int = routes[3].key
	root.gui_get_focus_owner().pressed.emit()
	assert(ui.page=="planner" and ui.planner.selected==other and s.manifest==[1,1])
	press("Back to errands")
	assert(finder.page==1 and root.gui_get_focus_owner().get_meta("train")==other)
	press("Highest fare")
	press("Station notes")
	press("Errands by train")
	assert(finder.order==finder.BOOKED and finder.page==0)
	ui.close()
	s.library.held = shelves
	ui.open("planner")
	assert(ui.planner.selected==4 and "Glass plates" in ui.planner.notes.text)
	assert("Reading" in ui.planner.notes.text and "Photo stop" in ui.planner.notes.text)
	await capture("printing-day")
	case_key(KEY_F)
	var fares = ui.fare_book
	assert(fares.left==4 and fares.totals[0]==s.quote())
	for key in 8:
		for i in 2:
			var total := 0
			for row in fares.rows:
				total += int(row[1+i].trim_prefix("$"))
			assert(total==fares.totals[i])
		case_key(KEY_D)
	await capture("compare-fares")
	case_key(KEY_J)
	assert(fares.jobs and fares.pages>=2)
	assert(fares.rows.has(["Photo stop","Yes","Yes"]))
	await capture("compare-work")
	press("Next page")
	assert(fares.leaf==1)
	await capture("compare-next")
	case_key(KEY_N)
	assert(fares.leaf==2%fares.pages)
	case_key(KEY_ESCAPE)
	assert(ui.planner.selected==4 and s.manifest==[1,1] and ui.fare_book==null)
	await process_frame
	await process_frame
	# The headless viewport can be square. Enforce the 720p window even there.
	var paper: Control = ui.sheet.get_parent()
	var bounds := paper.get_global_rect()
	assert(bounds.size.y<=720 and root.get_visible_rect().encloses(bounds))
	for key in 9:
		ui.planner.cells[key].grab_focus()
		await process_frame
		await process_frame
		assert(paper.get_global_rect()==bounds)
	press("Back to the train")
	ui.choose(1)
	assert(ui.sheet.find_children("*","Label",true,false).any(func(item): return "The pear tree" in item.text))
	await capture("freight-late")
	press("Freight scales")
	assert(ui.page=="scales" and s.scales.count()==9)
	var leave := InputEventKey.new()
	leave.pressed = true
	leave.keycode = KEY_ESCAPE
	game._unhandled_input(leave)
	assert(ui.page=="freight" and s.manifest==[1,1])
	press("Back")
	var payment: int = s.quote()
	var cash: int = s.funds
	ui.choose(3)
	assert(game.moving and not ui.log_button.visible)
	game._process(1.1)
	assert(game.darkroom.visible)
	game.darkroom.develop(Image.create(320,180,false,Image.FORMAT_RGB8))
	game._process(14.1)
	assert(not game.moving and s.funds==cash+payment and ui.log_button.visible)
	var entries: Array = s.register.entries
	assert(entries.size()==7 and s.register.total(0)==payment)
	var recent: Dictionary = entries[0]
	assert(recent.pair==[1,1] and recent.loads==["Orchard keepers","Wildflower honey"])
	assert(recent.charges.has_all(["Telegraph","Library reading","Children’s almanac","Postage","Hotel departure","Gazette freight"]))
	var delivery := " ".join(recent.notes)
	for part in ["Honey cider","Julián","Rosa","Reading","River Songs","Printed","Photograph","Mail delivered"]:
		assert(part in delivery)
	ui.log_button.pressed.emit()
	await capture("register")
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	assert(ui.logbook.chosen==0)
	var dates: Array = s.register.leaves.duplicate()
	s.register.leaves.fill(0)
	press("Cab notebook")
	assert(ui.cab_leaf==4 and ui.page=="notebook")
	await capture("cab-notebook")
	assert(ui.notes.collect(ui).any(func(entry): return "Reply today    •    A green flag" in entry[0]))
	press("Cab index")
	assert(ui.page=="cab_index" and root.gui_get_focus_owner().text.begins_with("A green flag"))
	await capture("cab-index")
	press("Two shadows")
	assert(ui.cab_leaf==1 and ui.page=="notebook")
	case_key(KEY_ESCAPE)
	assert(ui.page=="cab_index" and root.gui_get_focus_owner().text.begins_with("Two shadows"))
	press("A green flag")
	press("Preview the reply")
	assert(ui.planner.selected==4 and "Cab notebook" in ui.planner.notes.text and s.manifest==[-1,-1])
	await capture("cab-planner")
	case_key(KEY_C)
	assert(ui.page=="cab_index")
	case_key(KEY_ESCAPE)
	assert(ui.page=="planner" and ui.planner.selected==4)
	press("Cab index")
	press("Preview    /    Reply today")
	assert(ui.planner.selected==4 and s.manifest==[-1,-1])
	press("Back to the train")
	s.register.leaves[4] = s.day-1
	ui.log_button.pressed.emit()
	press("Cab notebook")
	await capture("cab-reply")
	press("Next page")
	assert(ui.cab_leaf==5 and root.gui_get_focus_owner().text=="Next page")
	for i in 9: s.register.leaves[i] = s.day-9+i
	press("Next page")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(item): return "back cover" in item.text))
	await capture("cab-inscription")
	assert(not ui.notes.collect(ui).any(func(entry): return "Cab index" in entry[0]))
	press("Cab index")
	await capture("cab-complete")
	var saved_pips: Array = s.register.pips.duplicate()
	s.register.pips = [0,0]
	game.refresh()
	assert(game.scenery.pips.pip_mask==0)
	press("Windfall")
	press("Two apple pips")
	assert(ui.page=="pips")
	await capture("two-pips")
	case_key(KEY_ESCAPE)
	assert(ui.page=="notebook" and ui.cab_leaf==3)
	press("Two apple pips")
	press("Preview    /    Silver Bend")
	assert(ui.planner.selected==7 and "Windfall" in ui.planner.notes.text and s.manifest==[-1,-1])
	s.register.pips = [s.day-2,s.day-1]
	game.refresh()
	assert(game.scenery.pips.pip_mask==3)
	var seedlings: Mesh = game.scenery.pips.mesh
	game.refresh()
	assert(game.scenery.pips.mesh==seedlings)
	ui.open("pips")
	await capture("pips-grown")
	press("Visit the water crane")
	assert(game.street_mode and game.scenery.pips.visible and not game.scenery.cut_open)
	assert(game.garden_contact.y==1. and game.garden_contact.z==0.)
	await capture("pip-pots")
	game.reset_view()
	game.update_view()
	s.register.pips = saved_pips
	game.refresh()
	ui.open("register")
	press("Cab notebook")
	press("Cab index")
	press("Back to the register")
	press("Cab notebook")
	assert(ui.cab_leaf==8)
	press("Previous page")
	press("Previous page")
	case_key(KEY_ESCAPE)
	assert(ui.page=="register" and root.gui_get_focus_owner()==ui.logbook.notebook)
	s.register.leaves = dates.duplicate()
	ui.logbook.days[1].grab_focus()
	assert(ui.logbook.chosen==1)
	press("Preview these destinations")
	assert(ui.planner.selected==entries[1].pair[0]*3+entries[1].pair[1] and s.manifest==[-1,-1])
	press("Back to the train")
	assert(s.donate(0,0))
	game.refresh()
	ui.log_button.pressed.emit()
	assert(ui.logbook.preview.disabled)
	for i in 9: s.register.leaves[i] = s.day-9+i
	s.register.leaves[4] = 0
	press("Cab notebook")
	press("Cab index")
	assert(s.register.suggestion(s)==-1)
	await capture("cab-pledge")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(item): return "donated booking" in item.text))
	case_key(KEY_ESCAPE)
	s.register.leaves[1] = 0
	assert(s.register.suggestion(s)==1)
	s.register.leaves = dates
	press("Back to the train")
	assert(s.district.pledge==0)

func check_garden():
	game.quality = 1
	game.configure()
	ui.cover.enter_station()
	var s = game.service
	var plot = s.garden
	projects_key()
	await capture("garden-project")
	press("Platform garden")
	await capture("seed-packets")
	assert(s.funds>=plot.COST)
	press("Buy three pots")
	assert(plot.funded and game.scenery.pots.visible)
	game.platform_view()
	assert(not game.scenery.pots.visible)
	game.reset_view()
	assert(game.scenery.pots.visible)
	for key in [1,3,6,2,5,7]:
		var seed: int = key/3
		var guest: int = key%3
		var water: int = 3-seed-guest
		for step in 3:
			if key==1 and step==1:
				await capture("gardeners")
			press(["Sow "+plot.SEEDS[seed].to_lower(),plot.BLOOMS[key],"Water"][step])
			var cell: int = ui.planner.selected
			assert(["Sow","Tend","Water"][step] in ui.planner.cells[cell].text)
			if step==2:
				assert(cell%3==water and plot.BLOOMS[key] in ui.planner.notes.text)
				if key==1: await capture("garden-plan")
			var amount: int = s.pair_quote(cell/3,cell%3)
			press("Book this trip")
			assert(s.quote()==amount)
			ui.choose(3)
			assert(game.planting and game.moving)
			game._process(14.1)
			assert(not game.planting and not game.moving)
			projects_key()
			press("Platform garden")
		assert(plot.pots()[seed]==key)
		if key==6 or key==7:
			if key==7:
				await capture("garden-finale")
				press("Garden letters")
				for i in 6:
					assert(ui.flower_page==(5+i)%6)
					if i==0: await capture("garden-letter")
					press("Next letter")
				press("Back to the garden")
			press("Visit the pots")
			ui.controls.hide()
			game.update_view()
			assert(game.scenery.pots.visible and game.scenery.pots.mesh.get_surface_count()==1)
			assert(game.scenery.pots.mesh.get_faces().size()/3<2400)
			await capture("garden" if key==6 else "second-bloom")
			ui.controls.show()
			game.reset_view()
			game.update_view()
			projects_key()
			press("Platform garden")
	assert(plot.resting)
	press("Plant again")
	assert(not plot.resting)
	press("Back to the almanac")
	press("Back to the library")
	press("Back to the train")

func check_stars():
	var s = game.service
	var club = s.stars
	projects_key()
	await capture("star-projects")
	press("Marta’s star club")
	await capture("star-invitation")
	for i in 3:
		if i>0: press("Choose a chart")
		press(club.TITLES[i])
		assert(club.chart==i and ui.page=="stars")
		for j in club.NAMES[i].size():
			var which: int = club.options(s.day)[0]
			var key: int = club.ROUTES[i][which]
			if i==0 and j==2: await capture("dipper")
			if i==0 and j==2 and render:
				var plate = ui.sheet.get_child(2)
				var click := InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = true
				click.position = plate.POINTS[i][which]+(plate.size-plate.custom_minimum_size)*0.5
				assert(plate.star_at(click.position)==which and plate.star_at(Vector2.ZERO)==-1)
				plate._gui_input(click)
			else:
				press(club.NAMES[i][which])
			assert(ui.planner.selected==key and s.manifest==[-1,-1])
			assert("Star club" in ui.planner.cells[key].text and club.NAMES[i][which] in ui.planner.notes.text)
			if i==1 and j==0: await capture("star-plan")
			press("Book this trip")
			var quote: int = s.quote()
			ui.choose(3)
			assert(s.register.total(0)==quote and s.register.entries[0].charges.has("Star club"))
			game._process(14.1)
			projects_key()
			press("Marta’s star club")
		assert(club.count()==i+1 and game.scenery.lamps==i+1)
		await capture(["north-star","cassiopeia","orion"][i])
	press("Visit the lanterns")
	assert(game.camera.position.z<7.0 and game.camera.position.z>6.3)
	var zoom := InputEventMagnifyGesture.new()
	zoom.factor = 1.1
	game._unhandled_input(zoom)
	assert(game.distance<1.39)
	game.lantern_view()
	ui.controls.hide()
	game.sunset = false
	game._process(3.0)
	assert(not game.camera.get_cull_mask_value(game.Model.PRINT_LAYER))
	for face in [game.street.press,game.street.brands]:
		assert(face.layers==1<<(game.Model.PRINT_LAYER-1))
		assert(game.Model.PRINT_BOUNDS.encloses(face.global_transform*face.get_aabb()))
	await capture("lantern-day")
	game.sunset = true
	game._process(3.0)
	ui.controls.hide()
	await capture("lanterns")
	game.street_view()
	assert(game.camera.get_cull_mask_value(game.Model.PRINT_LAYER))
	ui.controls.show()
	game.reset_view()
	game.platform_view()
	game.reset_view()
	for batch in game.scenery.lamp_batches:
		assert(batch.visible_instance_count==batch.instance_count)
	game.sunset = false
	game._process(3.0)
	projects_key()
	press("Marta’s star club")
	press("Night class")
	press("Book this trip")
	ui.choose(3)
	assert(s.register.entries[0].charges["Star club"]==22)
	game._process(14.1)

func check_signals():
	var s = game.service
	projects_key()
	await capture("signal-projects")
	press("Signal line")
	await capture("signal-offer")
	for site in 3:
		press("Start "+s.line.SITES[site])
		for leg in 3:
			var key: int = s.line.routes(s.day).front()
			if site==1 and leg==0: await capture("signal-circuit")
			press(s.TOWNS[key/3]+" passengers")
			assert(ui.planner.selected==key and "Signals" in ui.planner.cells[key].text)
			assert(s.line.task() in ui.planner.notes.text)
			if site==1 and leg==1: await capture("signal-plan")
			press("Book this trip")
			ui.choose(3)
			assert(game.moving and game.semaphores.posts.size()==site)
			game._process(14.1)
			projects_key()
			press("Signal line")
		assert(game.semaphores.posts.size()==site+1)
		assert(game.semaphores.multimesh.instance_count==(site+1)*23)
		press("Watch "+s.line.SITES[site])
		ui.controls.hide()
		game.update_view()
		await capture(["signal-creek","signal-north","signal-east"][site])
		ui.controls.show()
		projects_key()
		press("Signal line")
	await capture("signal-inspection")
	var key: int = s.line.routes(s.day)[0]
	press(s.TOWNS[key/3]+" passengers")
	press("Book this trip")
	ui.choose(3)
	assert(s.register.entries[0].charges["Signal line"]==32)
	game.signal_view(1)
	ui.controls.hide()
	for frame in 140:
		game._process(0.1)
		if frame==51:
			assert(game.semaphores.angles[1]>0.8)
			await capture("signal-clear")
		if frame==70: assert(game.semaphores.angles[1]==0)
	game._process(0.2)
	assert(not game.moving and game.semaphores.angles[0]>0.8)
	ui.controls.show()

func check_porter_line():
	ui.close()
	ui.controls.show()
	var line = game.scenery.porter_line
	ui.s.keepsakes.dates = [122,-132,112,119,127,-111,11,130,-114]
	game.refresh()
	check_line_mesh(line)
	game.porter_view(6)
	assert(ui.guide.visible and ui.guide.selected==0)
	await capture("porter-line")
	case_key(KEY_LEFT)
	assert(ui.guide.selected==8)
	case_key(KEY_ENTER)
	assert(ui.page=="keepsake" and ui.seat_index==1)
	press("Reserve a seat")
	assert(ui.s.keepsakes.ticket==1)
	assert(ui.s.district.pledge>=0)
	ui.close()
	ui.open("menu")
	press("Station notes")
	await capture("porter-notes")
	press("Porter’s ticket    /    Silver Bend")
	assert(ui.page=="keepsake" and ui.seat_index==1 and not ui.guide.reading)
	assert(ui.s.district.pledge>=0 and ui.s.keepsakes.ticket==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="seat" and not ui.first_ride)
	case_key(KEY_ESCAPE)
	assert(ui.page=="passenger_book" and "Reserved" in root.gui_get_focus_owner().text)
	ui.s.district.pledge = -1
	ui.open("passenger_book")
	assert("Reserved" in root.gui_get_focus_owner().text)
	await capture("porter-book")
	press(ui.s.letters.WRITERS[1])
	press("Read the reply")
	await capture("porter-ticket")
	press("Preview train")
	assert(ui.planner.selected==6 and "Porter’s visit" in ui.planner.notes.text)
	ui.close()
	game.porter_view(1)
	case_key(KEY_ENTER)
	press("Return his ticket")
	assert(ui.s.keepsakes.ticket==-1)
	assert(ui.notes.collect(ui).any(func(entry): return entry[0]=="Porter’s visit    /    The pass"))
	press("Back to the line")
	game.orbit(Vector2(37,7))
	game.zoom_by(0.96)
	game.update_view()
	for j in 9:
		assert(ui.guide.slot(ui.guide.hook(j))==j)
	click_hook(3)
	assert(ui.page=="keepsake" and ui.seat_index==8)
	case_key(KEY_ESCAPE)
	ui.controls.hide()
	game.evening = 1.
	game.lighting()
	game.update_view()
	await capture("porter-dusk")
	ui.s.keepsakes.visits = [133,134,135,136,137,138,139,140,141]
	game.refresh()
	assert(ui.s.keepsakes.next_errand(ui.s)==-1)
	assert(line.punched==9 and line.mesh.get_faces().size()==180*3)
	await capture("porter-stubs")
	ui.controls.show()
	ui.guide.sync()
	click_hook(8)
	assert(ui.seat_index==1 and ui.page=="keepsake")
	await capture("porter-home")
	var day: int = ui.s.day
	press("The porter’s Sunday")
	assert(ui.page=="sunday" and ui.sunday_page==0 and ui.guide.reading)
	await capture("porter-sunday")
	press("Set the table")
	assert(ui.sunday_page==1)
	await capture("porter-table")
	press("Meet the last train")
	assert(ui.sunday_page==2 and ui.sheet.get_child(-3).text==ui.s.keepsakes.TOAST[8][ui.s.seats.choices[8]])
	await capture("porter-toast")
	press("Previous page")
	assert(ui.sunday_page==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="keepsake" and ui.seat_index==1 and ui.guide.reading and day==ui.s.day)
	case_key(KEY_ESCAPE)
	game.platform_view()
	assert(not line.visible)
	game.reset_view()
	assert(line.visible)

func check_line_mesh(line):
	assert(line.guests==[6,5,2,8,3,0,4,7,1])
	assert(line.mesh.get_surface_count()==1 and line.mesh.get_faces().size()==126*3)
	var before: Mesh = line.mesh
	game.refresh()
	assert(before==line.mesh)

func check_first_office():
	if game: game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	case_key(KEY_5)
	assert(ui.page=="town")
	press("Preview train    /    +$27")
	assert(ui.page=="planner" and ui.planner.selected==5 and s.manifest==[-1,-1])
	press("Book this trip")
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert("First train    +$27" in ui.instruction.text and "2 open waybills" in ui.instruction.text)
	await capture("office-return")
	case_key(KEY_5)
	await capture("office-budget")
	press("Build Freight office")
	assert(s.level==1 and s.funds==11 and ui.page=="")
	case_key(KEY_5)
	await capture("store-route")
	press("Railway growth")
	assert(ui.page=="rail_growth" and game.Bluff.suggest(s,1)==-1)
	await capture("growth-store")
	case_key(KEY_ESCAPE)
	assert(ui.page=="town")
	press("Railway growth")
	press("Preview next train")
	assert(ui.page=="planner" and ui.planner.selected==7 and s.manifest==[-1,-1])
	press("Railway growth")
	assert(ui.page=="rail_growth")
	case_key(KEY_ESCAPE)
	press("Preview train    /    +$25    •    2 stamps")
	assert(ui.page=="planner" and ui.planner.selected==7)
	assert(s.manifest==[-1,-1] and s.funds==11 and s.charter.held==[0,1,2])
	case_key(KEY_ESCAPE)
	ui.reserve(0,0)
	case_key(KEY_5)
	press("Preview train")
	assert(ui.page=="planner" and ui.planner.selected/3==0 and s.manifest==[0,-1])
	case_key(KEY_ESCAPE)
	game.silence_train()

func check_connections():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	game.service.town_lamps = false # Replay the pre-lamp local charter.
	game.service.store_orders = false # Keep the original income and number of trips needed to fund North Row.
	ui.choose(0)
	press("Cottonwood")
	ui.choose(1)
	await capture("split-fares")
	press("Silver Bend")
	ui.choose(2)
	assert("needs freight" in ui.instruction.text and "needs passengers" in ui.instruction.text)
	assert("Swap towns" in ui.instruction.text)
	await capture("split-departure")
	ui.choose(3)
	game._process(14.1)
	assert(s.charter.held==[0,1,2] and s.stamps==[0,0,0])
	assert("2 open waybills" in ui.instruction.text)
	ui.open("notes")
	press("Freight tags")
	assert(ui.page=="tag_album" and root.gui_get_focus_owner().text.begins_with("Sheet music"))
	await capture("tags-open")
	press("Passenger notes    /    0 of 9")
	assert(root.gui_get_focus_owner().text=="Mr. Bell\nMark tag")
	await capture("notes-split")
	press("Mr. Bell")
	assert(ui.page=="freight_tag" and ui.tag_index==6)
	press("Back to passenger notes")
	press("Tomás")
	assert(ui.page=="seat" and ui.seat_index==3)
	case_key(KEY_ESCAPE)
	assert(root.gui_get_focus_owner().text=="Tomás\nWindow seat")
	press("Mrs. Reed")
	assert(ui.page=="planner" and ui.planner.selected==7 and s.manifest==[-1,-1])
	case_key(KEY_ESCAPE)
	case_key(KEY_Y,true)
	var music: Button = root.gui_get_focus_owner()
	assert(music.get_node(music.focus_neighbor_bottom).text.begins_with("Water pipes"))
	press("Water pipes")
	assert(ui.page=="tag_due")
	await capture("tags-due")
	case_key(KEY_ESCAPE)
	assert(root.gui_get_focus_owner().text.begins_with("Water pipes"))
	press("Sheet music")
	assert(ui.page=="freight_tag" and ui.tag_index==6)
	press("Back to freight tags")
	assert(root.gui_get_focus_owner().text.begins_with("Sheet music"))
	press("Sheet music")
	press("Preview connection")
	assert(ui.page=="planner" and ui.planner.selected==7)
	case_key(KEY_ESCAPE)
	case_key(KEY_Y,true)
	press("Fence posts")
	assert(ui.page=="planner" and ui.planner.selected==7 and s.manifest==[-1,-1])
	case_key(KEY_ESCAPE)
	case_key(KEY_G)
	assert(ui.logbook.swap.visible and "+$21" in ui.logbook.swap.text)
	assert(ui.logbook.preview.get_node(ui.logbook.preview.focus_next)==ui.logbook.swap)
	await capture("swap-towns")
	press("Preview swap")
	assert(ui.planner.selected==7 and s.manifest==[-1,-1])
	case_key(KEY_ESCAPE)
	case_key(KEY_G)
	press("Window seat    /    Tomás")
	assert(ui.page=="seat" and ui.seat_index==3 and s.seats.choices[3]==-1)
	case_key(KEY_ESCAPE)
	case_key(KEY_G)
	ui.cover.show_cover()
	assert("2 open waybills" in ui.cover.message.text)
	await capture("connection-resume")
	ui.cover.notes_button.pressed.emit()
	await capture("connection-notes")
	press("Cottonwood    /")
	assert(ui.page=="waybill" and ui.waybill_town==1 and not ui.cover.visible)
	ui.close()
	ui.choose(4)
	await capture("connections")
	press("Waybills")
	assert(ui.waybill_town==1 and ui.sheet.get_child(2).held==1)
	assert(ui.sheet.get_child(2).arrivals==[1,0])
	assert(ui.sheet.get_child(4).text=="Mr. Bell’s brass band → Silver Bend    •    Fence posts → Cottonwood")
	await capture("ranch-hands")
	press("Window seat")
	assert(ui.seat_index==3 and "To follow" in s.seats.baggage(s,3))
	await capture("seat-connection")
	press("Offer a palmful")
	press("Back to the waybill")
	assert(ui.page=="waybill" and ui.waybill_town==1)
	press("Next town")
	assert(ui.waybill_town==2 and ui.sheet.get_child(2).held==2)
	assert(ui.sheet.get_child(2).arrivals==[0,1])
	assert("Fence posts → Cottonwood" in ui.sheet.get_child(4).text)
	await capture("sheet-music")
	press("Freight tag")
	press("A spare drumstick")
	await capture("tag-waiting")
	case_key(KEY_ESCAPE)
	assert(ui.page=="waybill" and ui.waybill_town==2 and root.gui_get_focus_owner().text.begins_with("Freight tag"))
	ui.close()
	case_key(KEY_Y,true)
	press("See the boxcar paintings")
	case_key(KEY_RIGHT)
	case_key(KEY_UP)
	assert(ui.guide.selected==6 and ui.guide.slot(ui.guide.hook(0))==-1)
	await capture("boxcar-single")
	click_hook(6)
	assert(ui.page=="freight_tag" and ui.tag_index==6)
	await capture("boxcar-read")
	game.reset_view()
	game.update_view()
	press("Preview connection")
	assert(ui.planner.selected==7 and "2 stamps" in ui.planner.cells[7].text)
	assert(s.manifest==[-1,-1] and s.charter.held==[0,1,2])
	assert(ui.planner.connections.size()==2)
	assert("Fence posts" in ui.planner.connections[1].tooltip_text)
	assert("Mr. Bell" in ui.planner.connections[2].tooltip_text)
	ui.planner.cells[0].grab_focus()
	case_key(KEY_1)
	assert(ui.planner.selected==0)
	ui.planner.connections[2].pressed.emit()
	assert(ui.planner.selected==6 and "Stamp for Silver Bend" in ui.planner.notes.text)
	await capture("return-split")
	case_key(KEY_2)
	assert(root.gui_get_focus_owner()==ui.planner.cells[7])
	ui.planner.cells[0].grab_focus()
	ui.planner.connections[1].pressed.emit()
	assert(ui.planner.selected==1 and "Stamp for Cottonwood" in ui.planner.notes.text)
	case_key(KEY_3)
	assert(ui.planner.selected==7 and s.manifest==[-1,-1] and s.charter.held==[0,1,2])
	await capture("return-fares")
	ui.planner.cells[0].grab_focus()
	case_key(KEY_T)
	assert(ui.page=="tomorrow" and ui.planner.first==0)
	assert(ui.planner.forecast.stamps==[1,0,0] and ui.planner.selected==7)
	assert("3 stamps" in ui.planner.notes.text and "Stamp for Cottonwood" in ui.planner.notes.text)
	assert(ui.planner.forecast.charter.held==[0,1,2])
	await capture("tomorrow-stamps")
	ui.planner.cells[0].grab_focus()
	assert(s.PEOPLE[0][1] in ui.planner.people.text and s.CARGO[0][1] in ui.planner.goods.text)
	case_key(KEY_2)
	case_key(KEY_3)
	assert(ui.planner.selected==7)
	case_key(KEY_ESCAPE)
	assert(ui.page=="planner" and ui.planner.selected==0 and s.penciled.is_empty())
	assert(s.manifest==[-1,-1] and s.stamps==[0,0,0] and s.day==2 and s.funds==27)
	ui.planner.cells[7].grab_focus()
	press("Plan tomorrow")
	ui.planner.cells[4].grab_focus()
	assert(ui.planner.forecast.stamps==[0,1,1])
	assert(s.PEOPLE[1][1] in ui.planner.people.text and "3 stamps" in ui.planner.notes.text)
	assert(root.gui_get_focus_owner().get_node(root.gui_get_focus_owner().focus_next)==ui.planner.confirm)
	await capture("tomorrow-fares")
	assert("$70 left" in ui.planner.proposal.text)
	var initial: String = ui.planner.cells[4].text
	case_key(KEY_B)
	assert(ui.planner.selected==4 and ui.planner.forecast.level==1)
	assert(ui.planner.cells[4].text.begins_with("$26") and "$58 left" in ui.planner.proposal.text)
	assert("$47" in ui.planner.notes.text and s.funds==27 and s.level==0 and s.penciled.is_empty())
	assert(root.gui_get_focus_owner()==ui.planner.cells[4])
	assert(ui.planner.confirm.get_node(ui.planner.confirm.focus_next)==ui.planner.construction)
	await capture("tomorrow-build")
	press("Defer Freight office")
	assert(ui.planner.cells[4].text==initial and ui.planner.forecast.level==0)
	press("Include Freight office")
	press("Book today")
	assert(s.reminder(1)==4 and s.done==3 and s.planned_build())
	case_key(KEY_R)
	assert("Tomorrow" in ui.planner.notes.text)
	case_key(KEY_T)
	assert(ui.planner.selected==4 and ui.planner.forecast.level==1)
	case_key(KEY_ESCAPE)
	press("Keep bookings")
	assert(s.manifest==[2,1] and s.charter.waiting()==2)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.charter.waiting()==0 and s.stamps==[0,1,1])
	assert(s.done==0 and s.manifest==[-1,-1] and s.reminder()==4)
	case_key(KEY_Y,true)
	press("Passenger notes")
	press("Tomás")
	press("Ben’s gate")
	press("Back to passenger notes")
	assert(root.gui_get_focus_owner().text=="Tomás\nRead note")
	press("Tomás")
	await capture("note-connection")
	press("Back to passenger notes")
	press("Mr. Bell")
	press("Hum the first two bars")
	press("Back to passenger notes")
	assert(root.gui_get_focus_owner().text=="Mr. Bell\nRead note")
	await capture("notes-linked")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(s.done==0 and s.manifest==[-1,-1] and s.reminder()==4)
	assert("Penciled in" in ui.instruction.text)
	await capture("penciled-arrival")
	case_key(KEY_R)
	assert(ui.planner.selected==4 and "Penciled in" in ui.planner.notes.text)
	assert("Freight office" in ui.planner.notes.text and s.funds==48 and s.level==0)
	await capture("penciled-review")
	case_key(KEY_B)
	assert(ui.page=="estimate" and root.gui_get_focus_owner().text.begins_with("Back to fares"))
	await capture("estimate-office")
	case_key(KEY_ESCAPE)
	assert(ui.planner.selected==4 and s.planned_build() and s.funds==48)
	press("Building estimate")
	press("Build Freight office now")
	assert(ui.page=="planner" and ui.planner.selected==4 and s.reminder()==4)
	assert(not s.planned_build() and s.level==1 and s.funds==32 and s.done==0)
	assert(ui.planner.cells[4].text.begins_with("$26"))
	case_key(KEY_B)
	await capture("estimate-store")
	press("Red Bluff")
	assert(ui.planner.selected==0 and root.gui_get_focus_owner()==ui.planner.cells[0])
	assert(s.manifest==[-1,-1] and s.reminder()==4)
	case_key(KEY_B)
	assert("Ready after this train" in ui.sheet.get_child(-2).text)
	press("Back to fares")
	press("Erase note")
	assert(ui.page=="planner" and s.penciled.is_empty() and s.done==0 and s.manifest==[-1,-1])
	assert("Penciled in" not in ui.planner.notes.text)
	case_key(KEY_ESCAPE)
	assert("Waiting at" in s.seats.baggage(s,6) and "To follow" in s.seats.baggage(s,3))
	ui.log_button.pressed.emit()
	assert(s.LETTERS[1][0] in s.register.entries[0].notes and s.LETTERS[2][0] in s.register.entries[0].notes)
	await capture("two-stamps")
	assert(ui.logbook.traveler==6)
	ui.logbook.days[1].grab_focus()
	assert(ui.logbook.traveler==3 and not ui.logbook.swap.visible)
	assert(ui.logbook.preview.get_node(ui.logbook.preview.focus_next)==ui.logbook.passenger)
	await capture("log-split")
	press("Window seat    /    Tomás")
	assert(ui.page=="seat" and ui.seat_index==3 and s.seats.choices[3]==0)
	press("Back to the register")
	assert(ui.logbook.chosen==1 and root.gui_get_focus_owner()==ui.logbook.days[1])
	press("Back to the train")
	projects_key()
	press("Waybills")
	assert(ui.sheet.get_child(2).held==0)
	press("Next town")
	assert(ui.sheet.get_child(2).tickets[0]==s.PEOPLE[1][1])
	press("Back to Main Street")
	press("Back")
	ui.choose(4)
	press("Letters from the valley")
	assert(ui.letter_route==1)
	press("No. 1")
	assert(ui.page=="answer" and ui.letter_index==3)
	await capture("calf-letter")
	press("Window seat")
	assert(ui.seat_index==3 and s.seats.choices[3]==0)
	press("Back to the letter")
	assert(ui.page=="answer" and ui.letter_index==3)
	press("Ask Ben")
	assert(s.letters.draft==6 and s.manifest==[-1,-1])
	press("Take back")
	assert(s.letters.draft==-1)
	press("Send a second latch")
	await capture("calf-reply")
	press("Back to letters")
	press("Next town")
	press("No. 1")
	assert(ui.letter_index==6)
	press("Read the waiting reply")
	assert(ui.letter_index==3)
	press("Preview train")
	assert(ui.planner.selected==4 and "Reply to Tomás" in ui.planner.notes.text)
	assert(s.manifest==[-1,-1])
	await capture("reply-plan")
	press("Back to the train")
	# Exercise muted replay too. This last ride ends in the same frame as quit,
	# before the dummy mixer could release a newly started waltz.
	game.toggle_sound()
	assert(game.muted)
	# Finish a charter with both kinds of stamp. Revisit the ticket after
	# boarding the next service and leave early with its fares untouched.
	for town in [0,0,1,2,0,1,2]:
		case_key(KEY_R)
		ui.planner.cells[4*town].grab_focus()
		case_key(KEY_T)
		var estimate = ui.planner.forecast
		var before: int = estimate.pair_quote(2,1)
		var available: bool = estimate.ready_to_build() and s.level<3
		assert((ui.planner.construction!=null)==available)
		case_key(KEY_B)
		assert(estimate.level==s.level+int(available))
		assert(estimate.pair_quote(2,1)==before+4*int(available))
		case_key(KEY_ESCAPE)
		case_key(KEY_ESCAPE)
		assert(s.penciled.is_empty() and s.done==0)
		assert(s.book_pair(town,town) and s.serve(2))
		game.act(3)
		game._process(14.1)
		if s.day==6:
			game.pin_view()
			assert(ui.guide.visible and s.stamps[2]==1)
			for i in 9:
				assert(ui.guide.slot(ui.guide.hook(i))==i)
			game.distance = 1.58
			game.yaw += 0.19
			game.update_view()
			for i in 9:
				assert(ui.guide.slot(ui.guide.hook(i))==i)
			game.pin_view()
			click_hook(8)
			assert(ui.page=="waybill" and ui.waybill_town==2)
			await capture("pin-waybill")
			press("Back to the pin case")
			assert(ui.guide.visible)
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==0)
			case_key(KEY_ENTER)
			assert(ui.page=="answer" and ui.letter_index==0)
			press("Invite a guide")
			assert(s.letters.draft==0)
			press("Take back")
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.visible and s.letters.draft==-1)
			case_key(KEY_LEFT)
			await capture("pin-gap")
			game.reset_view()
			game.update_view()
			assert(not ui.guide.visible)
		if s.ready_to_build():
			case_key(KEY_R)
			case_key(KEY_B)
			assert(ui.page=="estimate")
			if s.level==3: await capture("estimate-lamps")
			press("Build ")
			if s.level<4: case_key(KEY_ESCAPE)
	assert(s.level==4 and s.charter.connections()==2 and ui.page=="finale")
	assert(s.letters.dates[3]==-5 and s.letters.draft<0)
	await capture("transfer-ticket")
	case_key(KEY_F)
	case_key(KEY_7)
	assert(s.charter.freight_day(s,6)==1 and s.seats.days[6]==2)
	await capture("ticket-freight")
	case_key(KEY_4)
	assert(s.charter.freight_day(s,3)==2 and s.seats.days[3]==1)
	await capture("ticket-passengers")
	case_key(KEY_F)
	press("Keep running")
	await check_lamp_players()
	ui.reserve(0,1)
	ui.reserve(1,2)
	ui.choose(2)
	game._process(0.72)
	assert(game.scenery.crane.flow>0)
	var receipt := [s.day,s.funds,s.quote(),s.done,s.manifest.duplicate(),s.register.entries.duplicate(true)]
	ui.choose(4)
	press("Letters from the valley")
	assert(ui.letter_route==0)
	press("Next town")
	press("No. 1")
	await capture("calf-home")
	press("Visit the pin case")
	var display = game.scenery.pins
	assert(display.count==1 and game.focus==display.FOCUS and display.visible)
	assert(ui.guide.visible and ui.guide.selected==3)
	await capture("first-pin")
	click_hook(3)
	assert(ui.page=="answer" and ui.letter_index==3)
	press("Back to the pin case")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==4)
	await capture("pin-question")
	case_key(KEY_H)
	game.update_view()
	assert(not ui.guide.visible)
	case_key(KEY_H)
	game.update_view()
	assert(ui.guide.visible)
	game.platform_view()
	assert(not display.visible)
	game.reset_view()
	assert(display.visible)
	for step in 4:
		game.depot_view()
	assert(game.focus==display.FOCUS)
	game.reset_view()
	ui.choose(4)
	press("Letters from the valley")
	press("Dedication ticket")
	press("Ride the night train")
	assert(game.special.lines[1][1]==s.letters.outcome(3))
	game._process(5.0)
	await capture("reply-night")
	assert(game.scenery.crane.flow==0 and not game.cargo.visible)
	assert(not game.band.playing)
	game._process(3.4)
	game.special.finish()
	assert(receipt==[s.day,s.funds,s.quote(),s.done,s.manifest,s.register.entries])
	press("Lantern tales")
	press("Choose these stamps")
	assert(ui.night_picks==[0,3,6])
	press("Ride the night train")
	assert(game.special.lines.has(s.charter.punch_story(s,3)) and game.special.lines.has(s.charter.punch_story(s,6)))
	assert("Passengers first" in s.charter.punch_story(s,3)[0] and "Freight first" in s.charter.punch_story(s,6)[0])
	game._process(12.)
	case_key(KEY_SPACE)
	await capture("night-connections")
	case_key(KEY_SPACE)
	game._process(4.1)
	assert(ui.page=="tales")
	press("Next tale")
	press("Choose these stamps")
	press("Ride the night train")
	game._process(16.1)
	assert(ui.page=="tales")
	assert(ui.tale_index==1 and s.charter.tales.count()==2)
	press("Next printed tale")
	press("Choose these stamps")
	press("Read tale")
	await capture("tale-unfinished")
	press("Postscripts")
	assert(ui.page=="postscripts" and ui.tale_index==0)
	await capture("postscript-open")
	press("Next    /")
	assert(ui.tale_index==11)
	press("Previous    /")
	press("01   A pass")
	assert(ui.page=="tales" and ui.tale_index==0)
	case_key(KEY_I)
	assert(root.gui_get_focus_owner().text.begins_with("01?"))
	await capture("tale-index-partial")
	press("See the papers")
	var volume = game.scenery.evening_book
	assert(ui.page=="" and ui.guide.visible and ui.guide.at_book())
	assert(volume.editions==2 and volume.binding<0 and volume.multimesh.instance_count==3)
	assert(ui.guide.slot(Vector2.ZERO)==-1)
	await capture("evening-papers")
	click_hook(0)
	assert(ui.page=="tale_index")
	press("01?")
	press("Choose these stamps")
	press("Read tale")
	press("Finish the story")
	assert(ui.seat_index==0 and ui.page=="seat")
	press("Trace the skyline")
	case_key(KEY_ESCAPE)
	assert(ui.page=="tales" and ui.night_picks==[0,3,6])
	assert(s.charter.tales.ending(s,0)==s.charter.tales.TALES[0][3])
	case_key(KEY_I)
	assert(root.gui_get_focus_owner().text.begins_with("01•"))
	case_key(KEY_ESCAPE)
	var answers: Array = s.seats.choices.duplicate()
	var editions: int = s.charter.tales.printed
	s.seats.choices.fill(0)
	s.charter.tales.printed = (1<<27)-1
	press("Index    /    I")
	await capture("tale-index-bound")
	press("Postscripts")
	await capture("postscript-letter")
	for writer in 9:
		assert(ui.page=="postscripts")
		assert(s.charter.tales.TALES[ui.tale_index][2]==writer)
		press("Next    /")
	case_key(KEY_I)
	assert(ui.page=="tale_index" and ui.tale_index==0)
	press("See the bound book")
	assert(volume.binding==0 and volume.multimesh.instance_count==14 and volume.letters==511)
	assert(volume.editions==27 and ui.guide.visible)
	await capture("evening-bound")
	for slot in range(1,10):
		assert(ui.guide.slot(ui.guide.hook(slot))==slot)
		case_key(KEY_DOWN)
		assert(ui.guide.selected==slot)
	await capture("evening-envelope")
	case_key(KEY_ENTER)
	assert(ui.page=="postscripts" and s.charter.tales.TALES[ui.tale_index][2]==8)
	case_key(KEY_ESCAPE)
	press("See the bound book")
	assert(ui.guide.selected==0)
	click_hook(5)
	assert(ui.page=="postscripts" and s.charter.tales.TALES[ui.tale_index][2]==4)
	case_key(KEY_ESCAPE)
	press("See the bound book")
	# A seat answer can add a tab to an existing stack at the same height.
	s.charter.tales.printed = s.charter.tales.required[7]
	s.seats.choices[7] = -1
	game.refresh()
	assert(volume.letters==0 and volume.multimesh.instance_count==3)
	s.seats.choices[7] = 0
	game.refresh()
	assert(volume.letters==128 and volume.multimesh.instance_count==4)
	assert(volume.step(0,-1)==8 and volume.step(8,1)==0)
	assert(ui.guide.slot(ui.guide.hook(8))==8 and ui.guide.slot(ui.guide.hook(7))==-1)
	await capture("evening-first-letter")
	s.charter.tales.printed = (1<<27)-1
	game.refresh()
	game.platform_view()
	assert(not volume.visible)
	game.reset_view()
	assert(volume.visible)
	s.seats.choices[2] = 1
	game.refresh()
	game.evening_view()
	assert(volume.binding==1)
	var prior: float = game.evening
	game.evening = 1.
	game.lighting()
	await capture("evening-gold")
	game.evening = prior
	game.lighting()
	case_key(KEY_ENTER)
	assert(ui.page=="tale_index")
	case_key(KEY_ESCAPE)
	s.seats.choices = answers
	s.charter.tales.printed = editions
	ui.open("finale")
	press("Light the first lamp")
	press("Tomás    /")
	press("Ride the night train")
	game._process(16.1)
	press("Visit the ticket counter")
	assert(s.seats.choices[8]==-1)
	click_hook(8)
	await capture("tile-question")
	press(s.seats.STORIES[8][1][1])
	assert(ui.page=="tile" and s.seats.choices[8]==1 and s.charter.tiles==8)
	press("Invite Dr. Chen")
	assert(s.charter.lamp_guest==8)
	press("Back to letters")
	press("Back to Main Street")
	press("Back")
	game.reset_view()
	for step in 5: game.depot_view()
	assert(game.focus==game.Tiles.FOCUS)
	game.depot_view()
	assert(game.focus==game.EveningBook.FOCUS and ui.guide.visible and volume.editions==2)
	assert(receipt==[s.day,s.funds,s.quote(),s.done,s.manifest,s.register.entries])
	game.reset_view()
	ui.choose(3)
	assert(game.moving and s.day==receipt[0]+1 and s.funds==receipt[1]+receipt[2])
	# Compare both sets of enamel work on the same ticket window.
	game._process(16.)
	for kind in [1,-1]:
		for slot in 9:
			if slot!=3:
				s.letters.dates[slot] = kind*(slot+2)
		s.letters.dates[3] = kind*5
		display.mount(s.letters)
		game.pin_view()
		assert(display.mesh.get_surface_count()==1 and display.count==9)
		await capture("coach-pins" if kind==1 else "freight-pins")

func case_key(code: Key, shift := false):
	var event := InputEventKey.new()
	event.shift_pressed = shift
	event.keycode = code
	event.pressed = true
	game._unhandled_input(event)

func click_hook(index: int):
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = ui.guide.hook(index)
	for down in [true,false]:
		event.pressed = down
		game._unhandled_input(event)

func check_lost():
	var s = game.service
	assert(s.lost.witness>=0)
	projects_key()
	await capture("lost-projects")
	for i in 6:
		press("Lost and found")
		if i:
			press("Preview inspection")
			press("Book this trip")
			ui.choose(3)
			game._process(14.1)
			projects_key()
			press("Lost and found")
		assert(s.lost.witness>=0 and not s.lost.matched)
		var owner: int = s.lost.OWNERS[i]
		var before := [s.funds,s.day,s.manifest.duplicate()]
		press(s.lost.CLAIMS[i][(owner+1)%3])
		assert(not s.lost.matched and ui.clue_open)
		await capture("property-%d"%i)
		press(s.lost.CLAIMS[i][owner])
		assert(s.lost.matched and before==[s.funds,s.day,s.manifest])
		if i==0: await capture("parcel-matched")
		if i==0:
			press("Preview return")
			assert(ui.planner.selected==s.lost.route())
			ui.close()
			projects_key()
			press("Lost and found")
		var prior_focus: Vector3 = game.focus
		press("Watch loading")
		assert(ui.planner.watch_return and game.focus==prior_focus)
		assert(ui.planner.selected==s.lost.route() and "Return " in ui.planner.notes.text)
		if i==0:
			case_key(KEY_F)
			case_key(KEY_ESCAPE)
			assert(ui.planner.watch_return and ui.planner.selected==s.lost.route())
			await capture("parcel-plan")
		press("Book this trip")
		assert(game.cargo.belonging==i and game.cargo.actors.size()==3 and game.platform_mode)
		var boards: ShaderMaterial = game.scenery.mail_batch.mesh.material
		assert(boards.get_shader_parameter("contact_weight")==Vector3.ONE)
		game._process(0.76)
		await capture("return-cart-%d"%i)
		ui.reserve(0,(s.lost.witness+1)%3)
		assert(game.cargo.belonging==-1 and game.cargo.actors.size()==2)
		assert(boards.get_shader_parameter("contact_weight").z==0.)
		ui.reserve(0,s.lost.witness)
		assert(game.cargo.belonging==i and game.cargo.actors.size()==3)
		game._process(1.36)
		assert(boards.get_shader_parameter("contact_weight")==Vector3.BACK)
		var footprint: Vector4 = boards.get_shader_parameter("cart_c")
		assert(footprint.x>3.2 and footprint.x<3.7 and absf(footprint.w)>0.1)
		if i==0:
			ui.controls.hide()
			game.update_view()
			await capture("return-swivels")
			ui.controls.show()
		game._process(0.57)
		assert(game.focus.x>4 and game.focus.y>1.0)
		if i==0: await capture("return-ramp")
		game._process(1.0)
		assert(not game.cargo.visible and game.loading[1].finished)
		assert(boards.get_shader_parameter("contact_weight")==Vector3.ZERO)
		ui.choose(3)
		assert(not game.cargo.visible and not game.watching_return)
		assert(s.lost.returned==i+1 and s.register.entries[0].charges.has("Lost and found"))
		game._process(14.1)
		projects_key()
	press("Lost and found")
	await capture("shelf-clear")
	press("Thank-you notes")
	assert(ui.memory==5)
	await capture("parcel-home")
	press("Next note")
	assert(ui.memory==0)
	press("Back to lost")
	press("Station projects")
	press("Back")
	press("Back to the train")

func check_market_register():
	# A Cottonwood market day coincides with the Silver Bend freight market,
	# Mizar, a reprint, a signal inspection and the return of the lunch pail.
	var slot := "user://test-register-market-%d.cfg"%OS.get_process_id()
	var s = preload("res://service.gd").new()
	assert(game.service.save_game(slot,1)==OK and s.restore(slot)==1)
	s.day = 211
	s.cider.restore([3,0,1,2,0])
	s.almanac.pages = [0,4,8,1,5,6,2,3,7]
	s.stars.chart = 0
	s.lost.returned = 0
	s.lost.witness = 1
	assert(s.lost.identify(2))
	s.library.held = [-1,0,-1]
	s.library.packed = 1
	s.hotel.rooms[1] = s.hotel.PACKED
	s.show.leg = 0
	s.show.route = -1
	s.mail_town = 1
	s.garden.resting = false
	s.garden.seed = 0
	s.garden.helper = 1
	assert(s.book_pair(1,2))
	var amount: int = s.quote()
	assert(s.dispatch()==amount)
	var row: Dictionary = s.register.entries[0].duplicate(true)
	assert(row.charges.size()==15 and amount==289 and row.charges["Cider order"]==12)
	var extra: Dictionary = row.duplicate(true)
	extra.charges["Reading room"] = 8
	assert(s.register.valid(extra,s.day))
	extra.charges.erase("Reading room")
	extra.charges["Unexpected charge"] = 1
	assert(not s.register.valid(extra,s.day))
	assert(s.save_game(slot,1)==OK and s.restore(slot)==1)
	assert(s.register.entries[0]==row and s.register.total(0)==amount)
	assert(s.register.entries.slice(1)==game.service.register.entries.slice(0,6))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	var entries: Array = game.service.register.entries
	var old: Dictionary = entries[0]
	entries[0] = row
	ui.log_button.pressed.emit()
	var book = ui.logbook
	await capture("market-register")
	if render:
		var bar: VScrollBar = book.scroll.get_v_scroll_bar()
		assert(bar.visible and bar.max_value>bar.page and book.paging.text.contains("More below"))
		var bounds: Rect2 = ui.sheet.get_parent().get_global_rect()
		assert(root.get_visible_rect().encloses(bounds))
		var key := InputEventKey.new()
		key.pressed = true
		key.keycode = KEY_PAGEDOWN
		root.push_input(key)
		await capture("market-notes")
		assert(book.scroll.scroll_vertical>0 and book.paging.text.contains("Page Up"))
		var last: Label = book.body.get_child(1).get_child(-1)
		assert(last.text==row.notes.back() and book.scroll.get_global_rect().encloses(last.get_global_rect()))
		assert(ui.sheet.get_parent().get_global_rect()==bounds)
		key.keycode = KEY_HOME
		root.push_input(key)
		assert(book.scroll.scroll_vertical==0)
		var wheel := InputEventMouseButton.new()
		wheel.position = book.scroll.get_global_rect().get_center()
		wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
		wheel.pressed = true
		root.push_input(wheel,true)
		assert(book.scroll.scroll_vertical>0)
		wheel.pressed = false
		root.push_input(wheel,true)
		key.keycode = KEY_PAGEUP
		root.push_input(key)
		assert(book.scroll.scroll_vertical==0)
		var pan := InputEventPanGesture.new()
		pan.position = wheel.position
		pan.delta = Vector2(0,2)
		root.push_input(pan,true)
		assert(book.scroll.scroll_vertical>0)
		key.keycode = KEY_END
		root.push_input(key)
		assert(is_equal_approx(bar.value,bar.max_value-bar.page))
		# Exercise several pages of wrapped lines at the restore limits.
		var long_row: Dictionary = row.duplicate(true)
		long_row.loads[1] = "W".repeat(64)
		long_row.notes.clear()
		for i in s.register.MAX_NOTES:
			long_row.notes.append("W".repeat(220))
		assert(s.register.valid(long_row,s.day))
		book.days[1].grab_focus()
		entries[0] = long_row
		book.days[0].grab_focus()
		for i in 5: await process_frame
		assert(ui.sheet.get_parent().get_global_rect()==bounds)
		assert(book.scroll.scroll_vertical==0 and bar.max_value>bar.page*3)
		assert(book.body.size.x<=book.scroll.size.x)
		root.push_input(key)
		await process_frame
		await process_frame
		last = book.body.get_child(1).get_child(-1)
		assert(book.scroll.get_global_rect().encloses(last.get_global_rect()))
	book.days[1].grab_focus()
	assert(book.chosen==1 and book.scroll.scroll_vertical==0)
	assert("Cider order" in row.errands)
	book.week_button.pressed.emit()
	await capture("errand-week")
	if render: assert(root.get_visible_rect().encloses(ui.sheet.get_parent().get_global_rect()))
	case_key(KEY_ESCAPE)
	assert(ui.page=="register" and ui.logbook.chosen==1)
	ui.logbook.week_button.pressed.emit()
	press("Day 211")
	assert(ui.logbook.chosen==0 and root.gui_get_focus_owner()==ui.logbook.days[0])
	press("Back to the train")
	entries[0] = old

func check_sewing():
	var s = game.service
	var slot := "user://test-sewing-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	projects_key()
	var first: Button = root.gui_get_focus_owner()
	assert(first.name=="quilts" and first.get_node(first.focus_neighbor_bottom).name=="stars")
	assert(first.get_node(first.focus_neighbor_right).name=="lost")
	await capture("quilt-projects")
	press("Valley quilts")
	await capture("quilt-offer")
	for town in 3:
		press("Start "+s.quilt.NAMES[town])
		assert(ui.sewing.cells.size()==9 and root.gui_get_focus_owner()==ui.sewing.cells[0])
		if town==0:
			await capture("quilt-blank")
			for key in [KEY_RIGHT,KEY_DOWN]:
				for down in [true,false]:
					var arrow := InputEventKey.new()
					arrow.keycode = key
					arrow.pressed = down
					root.push_input(arrow)
					await process_frame
			assert(root.gui_get_focus_owner()==ui.sewing.cells[4])
		for i in 9:
			ui.sewing.cells[i].grab_focus()
			ui.sewing.cells[i].pressed.emit()
			assert(ui.planner.selected==i and "New quilt square" in ui.planner.notes.text)
			if town==0 and i==4: await capture("quilt-plan")
			press("Book this trip")
			ui.choose(3)
			game._process(14.1)
			assert(s.quilt.count()==i+1 and "Quilt square" in s.register.entries[0].notes.back())
			projects_key()
			press("Valley quilts")
			if town==0 and i==4: await capture("quilt-half")
		if town==0: await capture("quilt-turn")
		for i in 9:
			for turn in 4:
				if s.quilt.edges(i)==s.quilt.PATTERNS[town][i]: break
				ui.sewing.cells[i].pressed.emit()
				assert(root.gui_get_focus_owner()==ui.sewing.cells[i])
		assert(s.quilt.ready())
		await capture(["quilt-ready","quilt-ladder","quilt-bend"][town])
		press("Preview delivery")
		assert(ui.planner.selected==town*4 and "Deliver quilt +$360" in ui.planner.notes.text)
		press("Book this trip")
		ui.choose(3)
		game._process(14.1)
		projects_key()
		press("Valley quilts")
		assert(s.quilt.given==town+1 and ui.sewing.cells.is_empty())
		await capture("quilt-letter-%d"%town)
		assert(game.street.quilts.size()==town+1)
		var display: MeshInstance3D = game.street.quilts[town]
		assert(display.mesh==game.street.quilts[0].mesh)
		assert(display.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()==18*8*6)
		assert(display.get_instance_shader_parameter("pattern")==float(town))
		press(["Visit the schoolhouse","Visit the hotel porch","Visit the bandstand"][town])
		assert(game.street_mode and ui.page=="" and game.focus.distance_to(display.position)<0.15)
		ui.controls.hide()
		game.update_view()
		await capture("cloth-day-%d"%town)
		game.toggle_dusk()
		game._process(2.4)
		await capture("cloth-dusk-%d"%town)
		game.toggle_dusk()
		game._process(2.4)
		game.street_view()
		game.cycle_street()
		assert(display.visible==(town!=2))
		game.reset_view()
		assert(display.visible)
		ui.controls.show()
		projects_key()
		press("Valley quilts")
	press("View Sunset Crossing")
	assert(ui.sewing.sample==0)
	press("View Orchard Ladder")
	assert(ui.sewing.sample==1)
	press("Back to the quilting circle")
	projects_key()
	await check_glass()
	press("Back to the planner")
	press("Back to the train")
	assert(s.restore(slot)==1)
	game.refresh()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))

func check_glass():
	var s = game.service
	var g = s.glassworks
	var patterns := [g.SEED,[2,1,0,1,0,2,0,2,1],[1,0,2,2,1,0,0,2,1]]
	await capture("glass-projects")
	press("Stained glass")
	await capture("glass-offer")
	for shop in 3:
		var cash: int = s.funds
		press("Design for")
		assert(s.funds==cash-g.COST and ui.glazier.cells.size()==9)
		assert(root.gui_get_focus_owner()==ui.glazier.cells[0])
		if shop==0:
			ui.glazier.cells[0].pressed.emit()
			assert("Fixed" in ui.glazier.detail.text)
			await capture("glass-blank")
		for i in 9:
			for turn in 2:
				if g.draft[i]==patterns[shop][i]: break
				ui.glazier.cells[i].pressed.emit()
				assert(root.gui_get_focus_owner()==ui.glazier.cells[i])
		assert(g.draft==patterns[shop] and g.fits(g.draft))
		await capture("glass-design-%d"%shop)
		press("Approve design")
		for row in [2,0,1]:
			var key: int = g.route(row)
			if shop==0 and row==0: await capture("glass-order")
			press(g.ROWS[row]+"    /")
			assert(ui.planner.selected==key and "row of glass" in ui.planner.notes.text)
			if shop==0 and row==2: await capture("glass-plan")
			press("Book this trip")
			assert("Stained glass" in ui.instruction.text)
			ui.choose(3)
			assert(game.moving and "glass" in " ".join(s.register.entries[0].notes))
			game._process(14.1)
			projects_key()
			press("Stained glass")
		assert(g.windows[shop]==patterns[shop])
		assert(game.street.glass.get_shader_parameter("designs")==g.designs())
		await capture("glass-letter-%d"%shop)
		press("Visit the "+g.SHOPS[shop])
		assert(game.street_mode and game.porch==shop)
		ui.controls.hide()
		game.update_view()
		await capture("glass-door-day-%d"%shop)
		game.toggle_dusk()
		game._process(2.5)
		await capture("glass-door-dusk-%d"%shop)
		game.toggle_dusk()
		game._process(2.5)
		game.reset_view()
		ui.controls.show()
		projects_key()
		press("Stained glass")
	press("View Freight office")
	press("Redesign this window")
	assert(g.replacement==0 and not g.ready())
	await capture("glass-redesign")
	for i in 9:
		ui.glazier.cells[i].pressed.emit()
	press("Approve design")
	var old: Vector3 = game.street.glass.get_shader_parameter("designs")
	for row in 3:
		press(g.ROWS[row]+"    /")
		press("Book this trip")
		ui.choose(3)
		assert(game.street.glass.get_shader_parameter("designs")==old)
		game._process(14.1)
		projects_key()
		press("Stained glass")
	assert(game.street.glass.get_shader_parameter("designs")==g.designs() and old!=g.designs())
	assert(g.latest==0)
	press("Visit the Freight office")
	assert(game.porch==0)
	ui.controls.hide()
	game.update_view()
	await capture("glass-remade")
	game.reset_view()
	ui.controls.show()
	projects_key()

	await capture("makers-projects")
	press("Makers’ market")
	await capture("makers-offer")
	press("Open market")
	for leg in 3:
		for f in 3:
			var p: int = f if leg==2 else (f+1+leg)%3
			press(s.TOWNS[f])
			if f==0 and leg==0: await capture("makers-first")
			if f==0 and leg==2: await capture("makers-ready")
			press("Preview    /    "+s.TOWNS[p])
			if f==0 and leg==0: await capture("makers-plan")
			press("Book this trip")
			ui.choose(3)
			game._process(14.1)
			projects_key()
			press("Makers’ market")
	assert(s.makers.opened()==3 and s.makers.count()==3)
	await capture("makers-complete")
	assert(game.street.pottery.catalog==s.makers.catalog)
	var original = game.street.pottery.mesh
	game.street.display_pottery(s.makers.catalog)
	assert(original==game.street.pottery.mesh)
	press("Visit the pottery")
	assert(game.porch==1 and game.street_mode)
	ui.controls.hide()
	await capture("makers-pottery")
	game.toggle_dusk()
	game._process(2.5)
	await capture("makers-pottery-dusk")
	game.toggle_dusk()
	game._process(2.5)
	game.reset_view()
	ui.controls.show()
	projects_key()
	press("Makers’ market")
	press("Catalog")
	await capture("makers-catalog")
	press("✓    Applewood grater")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(item): return "curl of apple" in item.text))
	await capture("makers-story")
	case_key(KEY_ESCAPE)
	assert(ui.page=="catalog" and root.gui_get_focus_owner().text.contains("grater"))
	press("Tin lunch box")
	assert(not ui.sheet.find_children("*","Label",true,false).any(func(item): return "gloves" in item.text))
	press("Back to the catalog")
	press("Next page")
	press("Back to the market")
	press("Open market")
	assert(s.makers.number==2 and not s.makers.opened())
	press("Catalog")
	press("Brass compass case")
	await capture("makers-recipe")
	press("Preview    /    Brass")
	assert(ui.page=="planner" and ui.planner.selected==6)
	assert(s.makers.orders==[[],[],[]])
	projects_key()

func check_carriage():
	var s = game.service
	var pairs = s.introductions
	ui.open("planner")
	press("Passenger book")
	assert(ui.page=="pairs" and pairs.invited==-1)
	press("Reunion keepsakes")
	assert(ui.page=="passenger_book")
	await capture("passenger-keepsakes")
	press("Shared carriages")
	press(pairs.names(s,3))
	assert(ui.page=="carriage" and ui.seat_index==3)
	press("Invite both")
	case_key(KEY_ESCAPE)
	assert(ui.page=="pairs" and root.gui_get_focus_owner().text.begins_with(pairs.names(s,3)))
	await capture("passenger-pairs")
	case_key(KEY_ESCAPE)
	case_key(KEY_W)
	assert("Invited" in root.gui_get_focus_owner().text)
	press(pairs.names(s,3))
	press("Withdraw invitation")
	press("Back to the passenger book")
	press("Back to the planner")
	assert(ui.page=="planner" and pairs.invited==-1)
	ui.close()
	var slot := "user://carriage-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	for i in 9:
		ui.read_letter(i)
		press("Window seat")
		press("Shared carriage")
		assert(ui.seat_index==i and ui.page=="carriage")
		if i==0: await capture("carriage-offer")
		press("Invite both")
		if i==0:
			press("Withdraw invitation")
			assert(pairs.invited==-1)
			press("Invite both")
			press("Next pair")
			assert(ui.letter_index==1)
			press("Waiting")
			assert(ui.seat_index==0 and ui.letter_index==0)
			await capture("carriage-waiting")
		press("Preview their train")
		assert(ui.planner.selected==pairs.route(s,i) and pairs.names(s,i) in ui.planner.notes.text)
		if i==0: await capture("carriage-plan")
		ui.planner.book(ui)
		if not (s.done&4): ui.choose(2)
		ui.choose(3)
		assert(game.moving and pairs.aboard==i and "Shared carriage" in ui.actions[0].text)
		ui.choose(0)
		assert(ui.page=="carriage" and ui.seat_return=="")
		await capture("carriage-%d"%i)
		press("Back to the train")
		game._process(14.1)
		assert(game.coach_panels.stories==(1<<(i+1))-1)
		if i==8:
			case_key(KEY_G)
			for j in 7:
				ui.logbook.days[j].grab_focus()
				if j==4: await capture("log-carriage")
				press("Shared carriage    /    "+pairs.names(s,i-j))
				assert(ui.page=="carriage" and ui.seat_index==i-j)
				if j%2: press("Back to the register")
				else: case_key(KEY_ESCAPE)
				assert(ui.logbook.chosen==j and root.gui_get_focus_owner()==ui.logbook.days[j])
			case_key(KEY_G)
		if i in [0,4,8]:
			ui.read_letter(i)
			press("Window seat")
			press("Shared carriage")
			press("View coach emblem")
			assert(ui.page=="" and not game.moving)
			ui.controls.hide()
			await capture("coach-emblem-%d"%i)
			ui.controls.show()
			game.reset_view()
		if i==0:
			ui.read_letter(0)
			press("Freight tag")
			assert(ui.page=="freight_tag" and ui.tag_index==0)
			press("Back to the letter")
			assert(ui.page=="answer" and root.gui_get_focus_owner().text=="Freight tag")
			press("Window seat")
			press("Shared carriage")
			press("Valley specials")
			await capture("specials-waiting")
			game.night_train(0)
			assert(not game.special)
			press("Meet")
			assert(ui.page=="carriage" and ui.seat_index==3)
			ui.close()
	assert(s.book_pair(1,2))
	game.refresh()
	ui.read_letter(8)
	press("Window seat")
	press("Shared carriage")
	press("Next pair")
	assert(ui.seat_index==0 and ui.letter_index==0)
	await capture("carriage-archive")
	press("Valley specials")
	await capture("specials")
	var previous := [s.day,s.funds,s.manifest.duplicate(),s.quote(),s.done,s.register.entries.duplicate(true),game.evening]
	for ride in 3:
		press("Ride    /    "+pairs.RIDES[ride])
		assert(game.special and game.special.ride==ride and game.cab_view)
		game._process(1.)
		case_key(KEY_SPACE)
		assert(game.special.history.get_child_count()==1)
		game._process(20.)
		case_key(KEY_ESCAPE)
		assert(not game.special and ui.page=="specials" and pairs.punched==(1<<ride)-1)
		assert(root.gui_get_focus_owner().text.begins_with("Ride    /    "+pairs.RIDES[ride]))
		press("Ride    /    "+pairs.RIDES[ride])
		for shot in 4:
			game._process(2. if shot==0 else 4.)
			assert(game.special.scene==shot and game.special.letter.text==pairs.program(s,ride)[shot][1])
			if ride==shot or shot==3:
				await capture("valley-%d-%d"%[ride,shot])
		game._process(2.1)
		assert(ui.page=="specials" and pairs.punched==(2<<ride)-1)
		assert(previous==[s.day,s.funds,s.manifest,s.quote(),s.done,s.register.entries,game.evening])
	await capture("specials-complete")
	press("Crew picnic")
	await capture("picnic-invite")
	case_key(KEY_ESCAPE)
	assert(ui.page=="specials" and root.gui_get_focus_owner().text.begins_with("Crew picnic"))
	press("Crew picnic")
	press("Invite the crew")
	await capture("picnic-plan")
	case_key(KEY_ESCAPE)
	press("Replay")
	game._process(17.)
	assert(pairs.punched==7)
	case_key(KEY_ESCAPE)
	assert(ui.page=="carriage")
	press("Back to the keepsake")
	press("Back to the letter")
	ui.open("letters")
	press("Dedication ticket")
	press("Valley specials")
	press("Back to the ticket")
	assert(ui.page=="finale")
	ui.close()
	for town in [2,0,1]:
		case_key(KEY_I)
		assert(ui.page=="picnic")
		press("Preview    /    "+s.TOWNS[town])
		var key: int = town*3+s.picnic.freight(s,town)
		assert(ui.planner.selected==key and "Picnic" in ui.planner.notes.text)
		if town==2:
			case_key(KEY_I)
			case_key(KEY_ESCAPE)
			assert(ui.page=="planner" and ui.planner.selected==key)
			await capture("picnic-grid")
		ui.planner.book(ui)
		if not (s.done&4): ui.choose(2)
		ui.choose(3)
		assert(game.moving and s.picnic.dates[town]==s.day-1)
		assert("Picnic guest" in ui.actions[0].text and not ui.actions[0].disabled)
		if town!=0:
			case_key(KEY_1)
			assert(ui.page=="picnic_guest" and ui.picnic_town==town)
			if town==2: await capture("picnic-guest")
			press("Music    /")
			assert(s.picnic.votes[town]==1)
			if town==2:
				await capture("picnic-music")
				press("Play the mandolin")
				var lute = ui.mandolin
				assert(ui.page=="mandolin" and lute.slot==13 and lute.melody.length()==7)
				lute.set_process(false)
				case_key(KEY_L)
				assert(lute.playing==1)
				for beat in 7: lute._process(0.9)
				assert(lute.playing==-1 and lute.cursor==0)
				game._process(1.0)
				assert(game.moving and game.journey==0.)
				case_key(KEY_3)
				case_key(KEY_1)
				assert(lute.cursor==1 and s.picnic.songs==0)
				await capture("mandolin")
				for k in range(1,7):
					var note := int(lute.melody[k])-1
					if k==1: lute.strings[note].pressed.emit()
					else: case_key(KEY_1+note)
				assert(lute.cursor==7 and s.picnic.songs==1<<13)
				await capture("mandolin-complete")
				case_key(KEY_ESCAPE)
				assert(ui.page=="picnic_guest" and ui.mandolin==null)
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and game.moving)
		case_key(KEY_I)
		assert(ui.page=="")
		game._process(14.1)
		if town==2:
			s.district.pledge = 0
			case_key(KEY_I)
			press("Sit with Mr. Bell")
			case_key(KEY_ESCAPE)
			assert(root.gui_get_focus_owner().text.begins_with("Sit with Mr. Bell"))
			case_key(KEY_ESCAPE)
			s.district.pledge = -1
	case_key(KEY_I)
	assert(s.picnic.visits==[0,1,0] and ui.page=="picnic")
	assert(s.picnic.encore()=="")
	press("Songbook")
	assert(ui.page=="songbook" and ui.song_slot==7)
	assert(root.gui_get_focus_owner().name=="Tune7")
	await capture("songbook")
	case_key(KEY_D)
	assert(ui.page=="duets" and root.gui_get_focus_owner().name=="Duet12")
	ui.sheet.find_child("Duet13",true,false).pressed.emit()
	assert(ui.page=="songbook" and root.gui_get_focus_owner().name=="Tune12")
	press("Learn")
	assert(ui.page=="mandolin" and ui.mandolin.slot==7)
	for digit in ui.mandolin.melody: case_key(KEY_1+int(digit)-1)
	assert(s.picnic.learned()==2)
	press("Next tune")
	assert(ui.mandolin.slot==13)
	case_key(KEY_ESCAPE)
	assert(ui.page=="songbook" and root.gui_get_focus_owner().name=="Tune13")
	press("Vote")
	assert(ui.page=="picnic_guest" and ui.picnic_town==0)
	press("Game    /")
	assert(s.picnic.encore()==s.picnic.ENCORES[1][1])
	await capture("picnic-ballot")
	press("Play the mandolin")
	assert(ui.mandolin.slot==0)
	press("Next tune")
	assert(ui.mandolin.slot==7)
	press("Next tune")
	assert(ui.mandolin.slot==13)
	press("Next tune")
	assert(ui.mandolin.slot==0)
	var muted: bool = game.muted
	if not muted: case_key(KEY_M)
	assert(game.muted)
	for digit in ui.mandolin.melody: case_key(KEY_1+int(digit)-1)
	assert(ui.mandolin.voices.all(func(voice): return not voice.playing))
	assert(s.picnic.learned()==3 and s.picnic.votes[0]==0)
	if not muted: case_key(KEY_M)
	assert(game.muted==muted)
	press("Back to the guest")
	case_key(KEY_ESCAPE)
	assert(ui.page=="picnic" and root.gui_get_focus_owner().text.begins_with("Sit with Marta"))
	assert(ui.notes.collect(ui).any(func(entry): return entry[0].begins_with("Homeward special")))
	await capture("picnic-orchard")
	var orchard: Array = s.picnic.homeward(s)
	var picnic_state := [s.day,s.funds,s.manifest.duplicate(),s.done,s.register.entries.duplicate(true),game.evening]
	press("Homeward special")
	assert(game.special.homeward and game.band.stream==game.special.PICNIC_SCORES[1])
	game._process(1.0)
	case_key(KEY_SPACE)
	game._process(21.)
	assert(game.special.reading and game.special.scene==0)
	case_key(KEY_ESCAPE)
	assert(s.picnic.collected()==0)
	assert(ui.page=="picnic" and root.gui_get_focus_owner().text.begins_with("Homeward special"))
	press("Homeward special")
	for shot in 4:
		game._process(2. if shot==0 else 4.)
		assert(game.special.letter.text==s.picnic.homeward(s)[shot][1])
		await capture("homeward-%d"%shot)
	game._process(2.1)
	assert(not game.special and ui.page=="picnic" and pairs.punched==7)
	assert(picnic_state==[s.day,s.funds,s.manifest,s.done,s.register.entries,game.evening])
	assert(game.coach_panels.places==2 and game.coach_panels.mesh.get_faces().size()==120)
	press("View painted coach")
	assert(ui.page=="" and game.coach_panels.get_parent()==game.cars[2])
	await capture("coach-paint-first")
	case_key(KEY_I)
	press("Invite the next three")
	assert(s.picnic.host(0)==1 and s.picnic.dates==[0,0,0])
	assert(s.picnic.collected()==1)
	case_key(KEY_ESCAPE)
	case_key(KEY_I,true)
	assert(ui.page=="songbook" and ui.picnic_return=="")
	press("Play")
	assert(ui.mandolin.slot==0)
	case_key(KEY_D)
	assert(not ui.mandolin.duet and "Learn both" in ui.mandolin.message.text)
	var solos: int = s.picnic.songs
	s.picnic.songs |= 2
	var paired = ui.mandolin
	paired.set_process(false)
	case_key(KEY_D)
	assert(paired.duet and paired.melody.length()==12 and paired.playing==1)
	for beat in 12: paired._process(.9)
	assert(paired.playing==-1 and paired.cursor==0)
	if not game.muted: case_key(KEY_M)
	case_key(KEY_1)
	case_key(KEY_4)
	assert(paired.cursor==1 and s.picnic.duets==0)
	await capture("picnic-duet")
	for digit in paired.melody.substr(1): case_key(KEY_1+int(digit)-1)
	assert(paired.voices.all(func(voice): return not voice.playing))
	assert(s.picnic.duets==1 and paired.message.text==s.picnic.DUETS[0][0])
	await capture("duet-ending")
	case_key(KEY_ESCAPE)
	assert(ui.page=="songbook" and root.gui_get_focus_owner().name=="Tune0")
	press("Duets")
	assert(ui.page=="duets" and root.gui_get_focus_owner().name=="Duet1")
	await capture("duet-book")
	press("Ready")
	assert(ui.mandolin.duet and ui.mandolin.slot==1 and ui.mandolin.from_duets)
	press("Next duet")
	assert(ui.mandolin.slot==0 and ui.mandolin.duet)
	case_key(KEY_ESCAPE)
	assert(ui.page=="duets" and root.gui_get_focus_owner().name=="Duet0")
	assert(ui.sheet.find_children("*","Label",true,false).any(func(node): return s.picnic.DUETS[0][0] in node.text))
	await capture("duet-memory")
	ui.sheet.find_child("Duet1",true,false).grab_focus()
	case_key(KEY_ESCAPE)
	assert(ui.page=="songbook" and root.gui_get_focus_owner().name=="Tune1")
	press("Duets")
	press("Replay")
	assert(ui.mandolin.duet and ui.mandolin.slot==0)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	press("Play")
	paired = ui.mandolin
	paired.set_process(false)
	case_key(KEY_D)
	press("Back to solo")
	assert(not paired.duet and paired.melody.length()==7)
	press("Next tune")
	assert(paired.slot==1)
	case_key(KEY_M)
	press("Play duet")
	assert(paired.voices.size()==7 and paired.voices[5].stream==paired.GUITAR[1])
	assert(paired.voices[5].playing and paired.voices[5].max_polyphony==2)
	case_key(KEY_M)
	assert(paired.voices.all(func(voice): return not voice.playing))
	case_key(KEY_M)
	for digit in paired.melody: case_key(KEY_1+int(digit)-1)
	assert(s.picnic.duets==3 and paired.message.text==s.picnic.DUETS[0][1])
	if muted: case_key(KEY_M)
	s.picnic.songs = solos
	s.picnic.duets = 0
	paired.load_tune(0)
	press("Back to the songbook")
	assert(root.gui_get_focus_owner().name=="Tune0")
	press("Picnic 4")
	assert(s.picnic.votes==[-1,-1,-1] and ui.page=="songbook")
	await capture("songbook-next")
	var prior_pair: Array = s.manifest.duplicate()
	press("Preview")
	assert(ui.page=="planner" and ui.planner.selected==s.picnic.freight(s,0))
	assert(s.manifest==prior_pair)
	case_key(KEY_I,true)
	assert(ui.picnic_return=="planner")
	case_key(KEY_ESCAPE)
	assert(ui.page=="picnic" and root.gui_get_focus_owner()==ui.song_button)
	case_key(KEY_ESCAPE)
	assert(ui.page=="planner")
	press("Back to the train")
	case_key(KEY_I)
	press("Ticket album")
	press("Mark    /    Skipping game")
	assert(s.picnic.target==0 and root.gui_get_focus_owner().text.begins_with("Unmark"))
	await capture("ticket-mark")
	press("Unmark")
	assert(s.picnic.target== -1)
	press("Mark    /    Skipping game")
	press("Ride    /    Singing round")
	assert(game.special.lines==orchard and game.band.stream==game.special.PICNIC_SCORES[1])
	case_key(KEY_ESCAPE)
	assert(ui.page=="tickets" and root.gui_get_focus_owner().text.ends_with("Picnic 1"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="picnic" and root.gui_get_focus_owner().text.begins_with("Ticket album"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="")
	assert(s.picnic.target==0 and s.picnic.next_guest()==1)
	assert(ui.notes.collect(ui).any(func(entry): return "Bring Elena Ortega last" in entry[0]))
	ui.open("planner")
	assert(ui.planner.selected==3+s.picnic.freight(s,1))
	assert("Save for last" in ui.planner.cells[s.picnic.freight(s,0)].text)
	await capture("ticket-route")
	ui.close()
	for last in [0,2]:
		for step in [1,2,0]:
			var town: int = (last+step)%3
			if last==0 and step==0:
				ui.open("planner")
				assert(ui.planner.selected==s.picnic.freight(s,0))
				assert("Last guest" in ui.planner.cells[ui.planner.selected].text)
				ui.close()
			assert(s.book_pair(town,s.picnic.freight(s,town)))
			if not (s.done&4): assert(s.serve(2))
			assert(s.dispatch()>0)
		game.refresh()
		case_key(KEY_I)
		for town in 3:
			press("Sit with "+s.letters.WRITERS[s.picnic.host(town)])
			if last==0 and town==1: await capture("ticket-vote")
			press("Game    /")
			press("Back to the picnic")
		assert(s.picnic.encore()==s.picnic.ENCORES[last][0])
		await capture("picnic-ledge" if last==0 else "picnic-river")
		if last==0:
			press("Homeward special")
			assert(game.band.stream==game.special.PICNIC_SCORES[0] and s.picnic.target==0)
			game._process(16.1)
			assert(s.picnic.target== -1 and not s.picnic.tickets[0].is_empty())
			press("Invite the next three")
		case_key(KEY_ESCAPE)
	assert(s.picnic.visits==[1,1,1])
	case_key(KEY_I)
	press("Ticket album")
	await capture("homeward-tickets")
	assert(s.picnic.collected()==2)
	press("Ride    /    Singing round")
	assert(game.special.lines==orchard and game.band.stream==game.special.PICNIC_SCORES[1])
	game._process(16.1)
	assert(ui.page=="tickets" and s.picnic.collected()==2 and s.picnic.votes==[0,0,0])
	press("Back to the picnic")
	press("View painted coach")
	var panels = game.coach_panels
	assert(panels.places==7 and panels.mesh.get_surface_count()==1)
	assert(panels.mesh.get_faces().size()==144 and not panels.cast_shadow)
	var paint: Mesh = panels.mesh
	game.refresh()
	assert(paint==panels.mesh)
	ui.controls.hide()
	game.sunset = false
	game._process(3.)
	await capture("coach-paint-day")
	game.sunset = true
	game._process(3.)
	await capture("coach-paint-dusk")
	game.sunset = false
	game._process(3.)
	game.platform_view(0)
	game.cars[2].slide(1.)
	game.focus = game.cars[2].transform*Vector3(0.14,1.16,-0.51)
	game.yaw = game.cars[2].rotation.y+PI
	game.distance = 3.62
	game.pitch = 0.25
	game.update_view()
	await capture("coach-paint-door")
	game.cars[2].slide(0.)
	game.reset_view()
	ui.controls.show()
	assert(s.restore(slot)==1)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(slot))
	game.refresh()
	assert(not game.coach_panels)

func check_blend_tiles():
	var c = game.service.cider
	c.restore_tastings([257,-2,-2,-2])
	game.street.display_blends(c.tasted)
	game.cider_view()
	case_key(KEY_DOWN)
	assert(ui.guide.selected==6)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==14)
	click_hook(14)
	assert(ui.page=="blend" and ui.tasting_blend==8)
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.guide.selected==14)
	case_key(KEY_UP)
	assert(ui.guide.selected==0)
	ui.open("tastings")
	press("See the bottles at the mercantile")
	assert(game.focus==game.Model.STORE_WINDOW and game.porch==1 and game.view_book.valid(game.view_book.snapshot(game)))
	assert(game.street.glass.get_shader_parameter("bottles")==257)
	var saved: Array = game.view_book.slots[0]
	game.view_book.slots[0] = game.view_book.snapshot(game)
	game.reset_view()
	game.view_book.recall(0,game)
	game.view_book.slots[0] = saved
	assert(game.focus==game.Model.STORE_WINDOW and game.porch==1)
	assert(ui.guide.visible and ui.guide.selected==0)
	await capture("bottles-pair")
	case_key(KEY_UP)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==8)
	case_key(KEY_ENTER)
	assert(ui.page=="blend" and ui.tasting_blend==8 and ui.guide.reading)
	press("Back to the window")
	case_key(KEY_RIGHT)
	case_key(KEY_UP)
	assert(ui.guide.selected==3)
	await capture("bottle-gap")
	case_key(KEY_ENTER)
	assert(ui.page=="pitcher" and root.gui_get_focus_owner().text.ends_with("Bottle 4"))
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.guide.selected==3 and c.first==[-2,-2,-2])
	click_hook(5)
	assert(root.gui_get_focus_owner().text.ends_with("Bottle 6"))
	press("Plan Chile + Honey")
	assert(c.omit==[-1,2,-1])
	press("Back to the window")
	click_hook(4)
	assert(ui.page=="pitcher" and c.omit==[-1,2,-1])
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.guide.selected==4)
	c.restore_tastings([257,-2,-2,-2])
	ui.open("tastings")
	press("Visit the painted tiles")
	assert(ui.guide.visible and ui.guide.selected==6)
	for i in 9:
		assert(ui.guide.slot(ui.guide.hook(6+i))==(6+i if i in [0,8] else -1))
	await capture("blend-pair")
	case_key(KEY_RIGHT)
	case_key(KEY_ENTER)
	assert(ui.page=="blend" and ui.tasting_town==2)
	press("Back to the stall")
	c.restore_tastings([511,-2,-2,-2])
	game.street.display_blends(c.tasted)
	game.blend_view()
	await capture("blend-tiles")
	game.build_shop(4)
	assert(game.street.tile_glaze.get_shader_parameter("blends")==511)
	assert(game.street.glass.get_shader_parameter("bottles")==511)
	game.bottle_view()
	await capture("bottles-full")
	game.orbit(Vector2(27,9))
	game.zoom_by(0.96)
	game.update_view()
	for i in 9:
		assert(ui.guide.slot(ui.guide.hook(i))==i)
		assert(ui.guide.slot(ui.guide.hook(i,0.12))==-1)
		click_hook(i)
		assert(ui.page=="blend" and ui.tasting_blend==i and ui.tasting_town==i/3)
		case_key(KEY_ESCAPE)
		assert(ui.guide.visible and ui.guide.selected==i)
	await capture("bottles-angle")
	ui.open("tastings")
	press("Platform supper")
	await capture("supper-menus")
	press("The honey train")
	assert(ui.page=="supper" and game.service.supper.menu<0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="menus" and root.gui_get_focus_owner().text.begins_with("The honey train"))
	press("The honey train")
	press("Set the table")
	await capture("supper-table")
	press("See the table")
	var setting = game.scenery.supper_table
	assert(setting.visible and setting.mesh.get_surface_count()==1 and game.focus==setting.FOCUS)
	assert(ui.guide.visible and ui.guide.selected==0)
	await capture("supper-empty")
	case_key(KEY_LEFT)
	assert(ui.guide.selected==2)
	case_key(KEY_ENTER)
	assert(ui.page=="planner" and ui.planner.selected==8)
	case_key(KEY_ESCAPE)
	assert(ui.guide.visible and ui.guide.selected==2)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	game.orbit(Vector2(32,7))
	game.zoom_by(.95)
	game.update_view()
	for p in 3:
		click_hook(p)
		assert(ui.page=="planner" and ui.planner.selected==[1,3,8][p])
		case_key(KEY_ESCAPE)
		assert(ui.guide.visible and ui.guide.selected==p)
	assert(ui.guide.slot(Vector2.ZERO)==-1)
	ui.platform_supper()
	press("Preview Red Bluff")
	assert(ui.planner.selected==1 and "Honey cakes" in ui.planner.notes.text)
	press("Back to the train")
	var table = game.service.supper
	for p in [2,0,1]:
		var previous = setting.mesh
		table.deliver(p)
		game.refresh()
		assert(setting.mesh.get_faces().size()>previous.get_faces().size())
		var current = setting.mesh
		game.refresh()
		assert(current==setting.mesh)
		if p==2:
			game.supper_view()
			await capture("supper-first")
			click_hook(2)
			assert(ui.page=="supper")
			case_key(KEY_ESCAPE)
			assert(ui.guide.visible and ui.guide.selected==2)
			var pledge = game.service.district.pledge
			game.service.district.pledge = 0
			click_hook(0)
			assert(ui.page=="supper")
			case_key(KEY_ESCAPE)
			game.service.district.pledge = pledge
	var note: Array = ui.notes.collect(ui).filter(func(entry): return entry[0].begins_with("Platform supper"))
	assert(note.size()==1)
	note[0][1].call()
	assert(ui.page=="supper" and ui.sheet.get_children().any(func(child): return child is Label and child.text==table.LAST[1]))
	await capture("supper-story")
	press("See the table")
	await capture("supper-full")
	assert(table.gifts==2)
	for last in [0,2]:
		assert(table.begin(c,2))
		for offset in [1,2,3]: table.deliver((last+offset)%3)
		game.refresh()
	assert(table.gifts==7)
	ui.platform_supper()
	assert(ui.sheet.get_children().any(func(child): return child is Label and child.text==table.CODA))
	await capture("supper-gifts")
	press("See the table")
	await capture("supper-keepsakes")
	for p in 3:
		var cork: Vector3 = setting.to_global(setting.bottle_base(p)+Vector3.UP*.26)
		assert(ui.guide.slot(game.camera.unproject_position(cork))==p)
		click_hook(p)
		assert(ui.page=="supper" and ui.supper_choice==table.menu)
		case_key(KEY_ESCAPE)
		assert(ui.guide.visible and ui.guide.selected==p)
	game.scenery.cutaway(true)
	assert(not setting.visible)
	game.scenery.cutaway(false)
	assert(setting.visible)
	ui.platform_supper()
	press("All menus")
	case_key(KEY_ESCAPE)
	assert(ui.page=="tastings" and root.gui_get_focus_owner().text=="Platform supper")
	ui.close()
	game.service.supper = preload("res://supper.gd").new()
	game.refresh()
	assert(not game.scenery.supper_table)
	game.blend_view()
	game.orbit(Vector2(31,3))
	game.zoom_by(0.94)
	game.update_view()
	for i in 9:
		click_hook(6+i)
		assert(ui.page=="blend" and ui.tasting_town==i/3 and ui.tasting_blend==i)
		case_key(KEY_ESCAPE)
		assert(ui.guide.visible and ui.guide.selected==6+i)
	c.restore_tastings([0,-2,-2,-2])

func check_cider_cart():
	var s = game.service
	game.reset_view()
	s.celebrated = true
	s.cider.restore([0,0,1,0,2])
	ui.reserve(1,1)
	game.platform_view(1)
	game._process(0.74)
	assert(game.cargo.cider==-1)
	var clock: float = game.loading[1].elapsed
	var lead: Transform3D = game.cargo.batches[0].get_instance_transform(0)
	for flavor in 3:
		var town: int = s.cider.labels[flavor]
		ui.reserve(0,flavor)
		if flavor: ui.reserve(1,town)
		assert(game.cargo.cider==flavor*3+town and game.loading[1].elapsed==clock)
		if flavor==0: assert(game.cargo.batches[0].get_instance_transform(0).is_equal_approx(lead))
		var boxes: MultiMesh = game.cargo.batches[0]
		assert(boxes.mesh.material.get_shader_parameter("signs")==game.Model.Labels.PRINT)
		# The dummy renderer returns default colors for custom data.
		if render:
			var labels := 0
			for j in boxes.visible_instance_count:
				var tag := boxes.get_instance_custom_data(j)
				if tag.r==game.cargo.ADDRESS:
					assert(tag.a==town)
					labels += 1
			assert(labels==1)
		game.focus = Vector3(3.32,0.88,5.58)
		game.distance = 1.85
		game.pitch = 0.18
		game.yaw = PI+0.22
		game.update_view()
		await capture("supply-cider-"+str(flavor))
		ui.reserve(0,(flavor+1)%3)
		assert(game.cargo.cider==-1 and game.loading[1].elapsed==clock)

func check_produce(style: String):
	assert(game.cargo.packing==style and game.cargo.actors.size()==2)
	for item in game.cargo.actors:
		assert(item[2].size()<=47)
	game.platform_view(1)
	game._process(0.74)
	assert(game.cargo.visible and game.loading[1].elapsed>0)
	game.focus = Vector3(3.79,0.87,5.93)
	game.distance = 2.55
	game.pitch = 0.64
	game.update_view()
	await capture("supply-"+style)

func check_north_load(style: String):
	assert(game.cargo.packing==style and game.cargo.actors.size()==2)
	var pieces := 0
	for item in game.cargo.actors:
		pieces+=item[2].size()
	assert(pieces<=94 and game.cargo.get_child_count()==3)
	assert(game.cargo.get_children().filter(func(node): return node.visible).size()==2)
	game.platform_view(1)
	game._process(0.74)
	assert(game.cargo.visible and game.loading[1].elapsed>0)
	await capture("supply-"+style)

func check_semaphores(toy, repairs, mask: int):
	assert(ui.guide.visible and ui.guide.at_toy())
	for town in 3:
		var pivot: Vector3 = toy.to_global(toy.car(town)+toy.PIVOT)
		assert(ui.guide.slot(game.camera.unproject_position(pivot))==town)
		assert(ui.guide.slot(ui.guide.hook(town))==town)
		if town==1 and mask==23: await capture("toy-choose")
		click_hook(town)
		if repairs.dates[town+3]:
			assert(ui.page=="signal_report")
			if town==1 and mask==23: await capture("toy-report")
		else:
			assert(ui.page=="planner" and ui.planner.selected==[1,5,6][town])
		case_key(KEY_ESCAPE)
		assert(ui.guide.visible and ui.guide.selected==town and ui.s.manifest==[-1,-1])
	if mask==7:
		ui.s.district.pledge = 0
		case_key(KEY_ENTER)
		assert(ui.page=="signal_report")
		case_key(KEY_ESCAPE)
		ui.s.district.pledge = -1

func check_miniatures(yard):
	for mask in [1,2,4,3,5,6,7]:
		yard.lending.returned = [1,2,0].filter(func(i): return mask & (1<<i))
		game.street.display_loans(yard.lending)
		var shelf = game.street.loans
		assert(shelf.mask==mask and shelf.mesh.get_surface_count()==1)
		var existing: Mesh = shelf.mesh
		game.street.display_loans(yard.lending)
		assert(existing==shelf.mesh and existing.get_faces().size()<=1100*3)
		ui.open("lending")
		press("See the miniatures")
		assert(ui.guide.at_loans() and ui.guide.visible and ui.guide.selected==yard.lending.returned.back())
		for i in 3:
			assert(ui.guide.slot(ui.guide.hook(i))==(i if mask & (1<<i) else -1))
		if mask==5:
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==2)
			case_key(KEY_LEFT)
			assert(ui.guide.selected==0)
			await capture("loan-pair")
		if mask==7:
			ui.controls.hide()
			game.update_view()
			await capture("loan-display")
			ui.controls.show()
			game.update_view()
			for i in 3:
				if i==0: case_key(KEY_ENTER)
				else: click_hook(i)
				assert(ui.page=="loan_story" and ui.guide.selected==i)
				if i==0: await capture("loan-story")
				case_key(KEY_ESCAPE)
				assert(ui.guide.visible and ui.guide.selected==i)
		game.reset_view()
		game.update_view()

func check_west_invitations():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var street = s.bluff_street
	assert(street.invitation(s)<0 and street.latest(1)<0)
	for town in 3:
		ui.reserve(0,town)
		ui.reserve(1,town)
		ui.choose(2)
		ui.choose(3)
		game._process(14.1)
		if town==0: game.act(4)
	case_key(KEY_5)
	press("Build General store")
	assert(s.level==2 and game.bluff and "Invitation" in ui.west_button.text)
	s.penciled = [s.day,6]
	assert(street.invitation(s)==2)
	s.penciled = [s.day,1]
	assert(street.invitation(s)<0)
	s.penciled.clear()
	s.album.selected = 0
	assert(street.invitation(s)<0)
	s.album.selected = -1
	for i in 5:
		if i==3:
			assert(street.invitation(s)<0)
			for town in [1,2]:
				ui.reserve(0,town)
				ui.reserve(1,town)
				ui.choose(2)
				ui.choose(3)
				game._process(14.1)
			case_key(KEY_5)
			press("Build Copper Hotel")
			assert(s.level==3)
		if i==1: ui.reserve(0,1)
		assert(street.invitation(s)==i)
		var original: Array = s.manifest.duplicate()
		var balance: int = s.funds
		case_key(KEY_6)
		if i==0: await capture("west-invite")
		press("Invitation from "+street.OWNERS[i])
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==street.TRAINS[i])
		assert(not ui.branch_jobs.selected.change)
		if i==0: await capture("west-marta")
		if i==3: await capture("west-edith")
		case_key(KEY_ESCAPE)
		assert(ui.page=="west" and s.manifest==original and s.funds==balance)
		assert(root.gui_get_focus_owner().text.begins_with("Invitation from"))
		press("Invitation from")
		press("Book both fares")
		assert(s.done==3 and not game.moving)
		press("Fill the tender")
		assert(s.done==7 and street.pending(s)==i and root.gui_get_focus_owner().text=="Red Bluff line")
		var fare: int = s.quote()
		game.record_train = true
		press("Depart")
		game.record_train = false
		var music = game.porch_music
		var waltz = music.stream
		assert(music.playing and waltz is AudioStreamSynchronized and waltz.stream_count==2)
		assert(waltz.get_sync_stream(0)==music.WEST[[0,1,1,1,2][i]])
		assert(waltz.get_sync_stream(1).resource_path=="res://audio/door_%d.ogg"%i)
		assert(is_equal_approx(waltz.get_length(),26.) and not waltz.get_sync_stream(1).loop)
		music.silence()
		game.silence_train()
		assert(game.westbound() and game.moving and s.funds==balance+fare)
		assert(game.bluff.car==(3 if i<3 else 2))
		game._process(game.bluff.duration+.1)
		assert(game.bluff.opened==i+1 and street.latest(s.day)==i and "New letter" in ui.west_button.text)
		case_key(KEY_6)
		assert(root.gui_get_focus_owner().text.begins_with("Read "+street.OWNERS[i]))
		if i==0: await capture("west-return")
		press("Read "+street.OWNERS[i])
		assert(ui.page=="bluff_letter" and ui.bluff_shop==i)
		if i==2: await capture("west-whistle")
		press("Five Doors West")
		assert(music.playing and music.stream.get_sync_stream(1)==waltz.get_sync_stream(1))
		press("Stop music")
		assert(not music.playing)
		ui.close()
		var file := "user://invites-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var saved = preload("res://service.gd").new()
		assert(saved.restore(file)==1 and saved.bluff_street.latest(saved.day)==i)
	assert(street.invitation(s)<0)
	street.read(ui,0)
	press("Five Doors West")
	assert(game.porch_music.stream.get_sync_stream(0)==game.porch_music.WEST[0])
	press("Stop music")
	ui.close()
	game.silence_train()
	await create_timer(.25).timeout

func check_lamp_players():
	var quiet: bool = game.muted
	game.muted = false
	case_key(KEY_L,true)
	var music = game.porch_music
	var light = music.light
	press("Play from the start")
	var clock = music.get_stream_playback()
	assert(clock and light.buttons.size()==5)
	await capture("last-light-quintet")
	# Turn new players on before removing any old ones so every solo
	# can be reached without ever silencing the last instrument.
	for mask in range(1,32):
		for wanted in [true,false]:
			for i in 5:
				if bool(mask & (1<<i))==wanted and light.enabled[i]!=wanted:
					case_key(KEY_1+i)
		assert(music.get_stream_playback()==clock and music.playing)
		var voices: int = light.enabled.count(true)
		for i in 5:
			var audible := bool(mask & (1<<i))
			var gain: float = light.GAIN[i]+linear_to_db(1./sqrt(float(voices))) if audible else -100.
			assert(is_equal_approx(light.get_sync_stream_volume(i),gain))
			assert(light.buttons[i].disabled==(audible and voices==1))
	press("Stop music")
	case_key(KEY_ESCAPE)
	game.muted = quiet

func check_round_letters():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.celebrated = true
	s.stamps = [3,3,3]
	s.level = 4
	s.day = 40
	s.mail_open = true
	s.mail_town = 1
	s.replies = 7
	s.postmarks.mask = 511
	game.build_shop(4)
	game.scenery.show_mail(3,511)
	game.refresh()
	var letters = s.postmarks.rounds
	case_key(KEY_D,true)
	case_key(KEY_LEFT)
	case_key(KEY_ENTER)
	assert(ui.page=="postmarks")
	press("Round-robin letters")
	await capture("round-index")
	press("Edith    /    The spare key")
	press("Put in the mailbag")
	assert(letters.active==0)
	await capture("round-transfer")
	press("Preview the bag transfer")
	assert(ui.planner.selected==3 and "Move the bag" in ui.planner.notes.text)
	press("Book this trip")
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.mail_town==0 and letters.dates[0].is_empty())
	for leg in 3:
		ui.open("postmarks")
		press("Round-robin letters")
		assert(root.gui_get_focus_owner().text.begins_with("Edith    /    The spare key"))
		if leg==1:
			press("Inés    /    The first frost")
			press("Switch to this letter")
			assert(letters.active==3 and letters.dates[0].size()==1)
			case_key(KEY_ESCAPE)
			press("Edith    /    The spare key")
			press("Switch to this letter")
		else: press("Edith    /    The spare key")
		if leg==2: await capture("round-letter")
		press("Preview the next train")
		assert(ui.planner.selected==letters.leg(0,leg) and "The spare key" in ui.planner.notes.text)
		if leg==1: await capture("round-plan")
		press("Book this trip")
		ui.choose(2)
		ui.choose(3)
		assert(game.moving and letters.dates[0].size()==leg+1)
		assert(game.scenery.glass.get_shader_parameter("round_letters")==0)
		game._process(14.1)
	assert(letters.active==-1 and letters.stars()==1 and s.mail_town==0)
	assert(game.scenery.glass.get_shader_parameter("round_letters")==1)
	case_key(KEY_O)
	assert(ui.page=="round_letter" and ui.round_page==0)
	await capture("round-finish")
	press("Play Post Office Nocturne")
	assert(game.focus==ui.guide.seal_center(9))
	assert(game.nocturne.order==[0,6] and game.nocturne.tune.get_length()==6.)
	assert(game.porch_music.playing and game.porch_music.stream==game.nocturne.tune)
	case_key(KEY_SPACE)
	assert(not game.nocturne and not game.porch_music.playing)
	assert(game.scenery.glass.get_shader_parameter("nocturne")==Vector2.ZERO)
	case_key(KEY_SPACE)
	assert(game.nocturne)
	game.reset_view()
	game._process(.01)
	assert(not game.nocturne and not game.porch_music.playing)
	case_key(KEY_O)
	press("Visit the gold seal")
	assert(game.focus==ui.guide.seal_center(9) and not game.nocturne)
	var order := [4,3,0,5,2,1]
	for n in 6:
		var d := 1+n*3
		letters.dates[order[n]] = [d,d+1,d+2]
	game.scenery.show_mail(3,511,letters.stars())
	ui.controls.hide()
	game.update_view()
	await capture("round-gold")
	ui.controls.show()
	game.toggle_dusk()
	game._process(2.5)
	case_key(KEY_SPACE)
	var song = game.nocturne
	order.append(6)
	assert(song.order==order and song.tune.get_length()==21.)
	var score: AudioStreamWAV = load("res://audio/nocturne.wav")
	var master := score.data
	var stride := master.size()/7
	var data: PackedByteArray = song.tune.data
	for n in 7:
		var i: int = order[n]
		assert(data.slice(n*stride,(n+1)*stride)==master.slice(i*stride,(i+1)*stride))
		assert(song.light(n*3.)==Vector2(i,0.))
		var glow: Vector2 = song.light(n*3.+.08)
		assert(glow.x==i and glow.y>=.79)
		if n==1 or n==6:
			game.scenery.glass.set_shader_parameter("nocturne",glow)
			ui.update()
			assert(("Home together" if n==6 else "The first frost") in ui.instruction.text)
			await capture("round-coda" if n==6 else "round-song")
	assert(song.light(21.)==Vector2.ZERO)
	game.toggle_sound()
	game._process(.01)
	assert(not game.nocturne and not game.porch_music.playing)
	case_key(KEY_SPACE)
	assert(not game.nocturne)
	for frame in 4: await process_frame

# Reconstruct the two running surfaces at either end of the throw.
# The selected tongue is closed, while the opposite one is clear of
# the wheel. The stock rail carries the tread ahead of both tips.
func tread_supported(surface: TriangleMesh, frame: Transform3D, side: float) -> bool:
	for radius in [.39,.40,.415,.43]:
		var p := frame*Vector3(radius*side,0,0)
		var hit := surface.intersect_segment(p+Vector3.UP*.3,p)
		if hit and is_equal_approx(hit.position.y,.18): return true
	return false

func check_points(game):
	var line = game.bluff
	var stand = line.stand
	for west in [false,true]:
		var faces := PackedVector3Array()
		var tips := PackedVector3Array()
		for tr in [game.scenery.track,line.track]:
			var arrays = tr.mesh.surface_get_arrays(0)
			var pos: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			var shift: float = (float(west)-float(tr==line.track))*stand.STROKE
			var first := INF
			var tip := Vector3.ZERO
			for j in pos.size():
				if uv[j].x<8.: continue
				var w := floorf(uv[j].x/8.)/3.
				pos[j] += stand.basis.x*shift*w
				if uv[j].y<first and fmod(uv[j].x,8.)==(5. if tr==line.track else 4.):
					first = uv[j].y
					tip = pos[j]
			assert(first<INF)
			tips.append(tip)
			for idx in arrays[Mesh.ARRAY_INDEX]: faces.append(pos[idx])
		var surface := TriangleMesh.new()
		assert(surface.create_from_faces(faces))
		for i in 2:
			# Probe the adjacent stock rail at the tip and in the open gap.
			var outward: Vector3 = stand.basis.x*(2*i-1)
			for d in [.001,.025]:
				var p: Vector3 = tips[i]+outward*d
				var hit := surface.intersect_segment(p+Vector3.UP*.03,p-Vector3.UP*.03)
				var closed: bool = west==bool(i)
				if d==.025: assert(hit.is_empty()!=closed)
				if d==.001: assert(hit.is_empty(),"tip clearance %d"%i)
		var path: Curve3D = line.section if west else game.path
		var start: float = 0. if west else line.departure
		for step in 301:
			var frame := path.sample_baked_with_rotation(start+.01*step)
			for side in [-1.,1.]:
				assert(tread_supported(surface,frame,side),"No tread support on %s at %d side %d"%[west,step,side])

func check_red_bluff():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	assert(not game.bluff and not ui.west_button.visible)
	var player = game.porch_music
	var light = player.light
	assert(is_equal_approx(light.get_length(),32.))
	for i in 5:
		var part = light.get_sync_stream(i)
		assert(is_equal_approx(part.get_length(),32.) and not part.loop)
	case_key(KEY_V)
	press("Last Light")
	assert(ui.page=="last_light" and light.buttons[1].disabled and light.buttons[2].disabled)
	assert(light.buttons[3].disabled and light.buttons[4].disabled)
	await capture("last-light-solo")
	press("Play from the start")
	assert(player.playing and player.stream==light and light.get_sync_stream_volume(1)< -90.)
	case_key(KEY_2)
	assert(light.get_sync_stream_volume(1)< -90.)
	press("Stop music")
	assert(not player.playing)
	case_key(KEY_ESCAPE)
	for i in 3:
		ui.reserve(0,i)
		ui.reserve(1,i)
		ui.choose(2)
		ui.choose(3)
		game._process(14.1)
		if i==0:
			assert(game.survey and not game.bluff)
			player.begin(game,light)
			var clock = player.get_stream_playback()
			assert(light.get_sync_stream_volume(3)< -90.)
			game.act(4)
			assert(s.level==1 and player.get_stream_playback()==clock)
			assert(light.get_sync_stream_volume(3)> -10.)
			player.silence()
			case_key(KEY_L,true)
			assert(not light.buttons[3].disabled and light.buttons[4].disabled)
			case_key(KEY_4)
			assert(light.buttons[0].disabled and light.get_sync_stream_volume(3)< -90.)
			case_key(KEY_ESCAPE)
	game.act(4)
	assert(s.level==2 and game.bluff and ui.west_button.visible and not game.survey)
	case_key(KEY_L,true)
	assert(ui.page=="last_light" and not light.buttons[1].disabled and light.buttons[2].disabled)
	press("Play from the start")
	var playback = player.get_stream_playback()
	case_key(KEY_1)
	assert(light.get_sync_stream_volume(0)< -90. and light.buttons[1].disabled)
	case_key(KEY_2)
	assert(light.get_sync_stream_volume(1)> -10.)
	press("1    Guitar")
	assert(player.get_stream_playback()==playback and light.get_sync_stream_volume(0)> -10.)
	press("Listen at dusk")
	assert(game.sunset and ui.page=="" and player.get_stream_playback()==playback)
	player.silence()
	playback = null
	player.advance(game,89.)
	assert(not player.playing)
	player.advance(game,1.)
	assert(player.playing and player.stream==light)
	game.toggle_sound()
	assert(not player.playing)
	game.toggle_sound()
	game.toggle_dusk()
	game.reset_view()
	game.update_view()
	var branch = game.bluff
	assert(branch.duration>26.4 and branch.duration<26.6)
	assert(branch.route.get_baked_length()>game.path.get_baked_length()*1.65)
	assert(branch.rail.timber.count(1)>0)
	assert(branch.track.mesh.get_faces().size()/3<1600)
	# The dummy renderer does not retain instance transforms. Read back
	# both sets of rail seats on the actual rendered sleepers.
	if render:
		var counts := [0,0]
		for slot in game.scenery.tie_indices:
			var timber: Transform3D = game.scenery.sleepers.get_instance_transform(slot)
			var spread := timber.basis.x.length()-1.15
			if spread<=.001: continue
			var center := timber.origin-Vector3.UP*.075
			var across := timber.basis.x.normalized()*spread*.5
			assert((center+across).distance_to(game.path.get_closest_point(center+across))<.001)
			assert((center-across).distance_to(branch.section.get_closest_point(center-across))<.001)
			counts[int(center.z<0)] += 1
		assert(counts==[16,16])
		for side in [1,-1]:
			game.focus = Vector3(-9.3,.15,5.17*side)
			game.distance = 6.9
			game.yaw = -.37 if side==1 else -2.77
			game.pitch = 1.26
			game.update_view()
			await capture("creek-fan" if side==1 else "creek-merge")
		game.reset_view()
		game.update_view()
	var surface := TriangleMesh.new()
	check_points(game)
	assert(surface.create_from_faces(branch.track.mesh.get_faces()+game.scenery.track.mesh.get_faces()))
	for i in range(1,600):
		var station: float = branch.section.get_baked_length()*i/600.
		var frame: Transform3D = branch.section.sample_baked_with_rotation(station)
		for side in [-1,1]:
			# At the switch the wheel bears on the stock rail, the thin
			# blade or both. Elsewhere the full head covers the gauge line.
			if station<1.2:
				assert(tread_supported(surface,frame,side))
				continue
			var p: Vector3 = frame*Vector3(.38*side,0,0)
			var hit := surface.intersect_segment(p+Vector3.UP*.3,p)
			assert(not hit.is_empty() and is_equal_approx(hit.position.y,.18))
	for i in branch.rail.positions.size():
		var joint: Vector3 = branch.rail.positions[i]
		var at: float = branch.route.get_closest_offset(joint)
		assert(branch.route.sample_baked(at).distance_to(joint-Vector3.UP*.18)<.002)
	var original: Vector3 = game.focus
	case_key(KEY_6)
	press("Work the creek switch")
	assert(ui.page=="creek_switch" and not ui.controls.visible and ui.switch_panel.send.disabled)
	await capture("creek-local")
	case_key(KEY_SPACE)
	assert(ui.switch_panel.detail)
	await capture("points-local")
	case_key(KEY_2)
	game._process(.24)
	assert(is_equal_approx(branch.stand.amount,.5))
	if render:
		var a: Vector2 = game.scenery.track.get_instance_shader_parameter("throw_step")
		var b: Vector2 = branch.track.get_instance_shader_parameter("throw_step")
		assert(a.is_equal_approx(-b) and is_equal_approx(6.*a.length(),branch.stand.STROKE))
	game._process(.3)
	assert(branch.stand.amount==1.)
	await capture("points-west")
	ui.switch_panel.inspect.pressed.emit()
	assert(not ui.switch_panel.detail)
	await capture("creek-west")
	case_key(KEY_ENTER)
	assert(not game.moving and s.day==4)
	case_key(KEY_ESCAPE)
	assert(ui.page=="west" and ui.controls.visible and game.focus==original and not branch.stand.west)
	ui.close()
	game._process(.5)
	assert(branch.stand.amount==0.)
	for car in [3,2]:
		ui.reserve(0,0)
		ui.reserve(1,1)
		ui.choose(2)
		if car==3:
			assert(not branch.eligible(s))
			ui.reserve(1,0)
		assert(branch.eligible(s))
		s.album.selected = 0
		assert(not branch.eligible(s))
		s.album.selected = -1
		case_key(KEY_6)
		assert(ui.page=="west")
		if car==3:
			await capture("west-ticket")
			press("Visit Red Bluff")
			await capture("west-dock")
			if render:
				game.distance = 7.
				game.pitch = .14
				game.yaw = .26
				game.update_view()
				await capture("west-doors")
				game.distance = 10.
				game.pitch = .24
				game.yaw = -1.03
				game.evening = 1.
				game.lighting()
				game.update_view()
				await capture("west-sash")
				game.evening = 0.
				game.lighting()
				game.west_view()
			ui.west_button.pressed.emit()
			press("See the whole railway")
			await capture("west-layout")
			ui.west_button.pressed.emit()
		var day: int = s.day
		var funds: int = s.funds+s.quote()
		press("Run west")
		assert(game.moving and game.westbound() and game.follow and branch.car==car)
		assert(s.day==day+1 and s.funds==funds)
		game._process(branch.arrival+.1)
		var parked: Vector3 = game.cars[car].position
		assert(parked.distance_to(Vector3(-23.7,0,5.45))<.06)
		if car==2:
			assert(branch.open and game.party.visible and branch.porch_light.visible)
			game._process(.54)
			assert(game.cars[2].slide_amount==1.)
			await capture("west-steps")
			case_key(KEY_F)
			game.update_view()
			assert(not branch.open and branch.station_sign.visible and not branch.porch_light.visible)
			case_key(KEY_F)
			game.update_view()
			assert(branch.open)
			game._process(.78)
			await capture("west-landing")
			game.sunset = true
			game.evening = 1.
			game.lighting()
			game._process(1.48)
			assert(game.loading[0].landed>2.85)
			if render: assert(not game.cars[2].boxes.mesh.material.get_shader_parameter("occupied"))
		else:
			assert(branch.open and not game.party.visible and game.cars[2].slide_amount==0.)
			assert(game.cargo.visible and game.cargo.rolling and game.cargo.docked)
			assert(game.cargo.boardwalk==branch.deck and game.cargo.actors.size()==2)
			game._process(.66)
			assert(game.cars[3].slide_amount==1.)
			await capture("west-ramp")
			game._process(1.)
			await capture("west-second-cart")
			game._process(1.14)
			assert(game.cargo.weights.is_equal_approx(Vector3(1,1,0)))
		assert(game.cars[car].position==parked)
		await capture("west-freight-stop" if car==3 else "west-coach-stop")
		game._process(4.)
		assert(not branch.open and branch.station_sign.visible and game.cars[2].slide_amount==0.)
		assert(game.party.visible==(car==2) and game.cargo.visible==(car==3))
		assert(game.cars[3].slide_amount==0.)
		assert(game.cars[0].position.x< -16.)
		game._process(branch.duration-branch.arrival-6.8)
		assert(not game.moving and not game.westbound() and s.day==day+1 and s.funds==funds)
		assert(game.cars[0].position.distance_to(game.path.sample_baked(game.PARKED,true))<.001)
		assert(game.loading[0].landed<0 and not game.loading[0].needs_reset and game.party.visible)
		assert(not game.cargo.docked and game.cargo.boardwalk==game.scenery.mail_batch.mesh.material)
		assert(game.cargo.visible and not game.cargo.rolling and game.loading[1].landed<0.)
		if car==3:
			for i in [1,2]:
				ui.reserve(0,i)
				ui.reserve(1,i)
				ui.choose(2)
				ui.choose(3)
				game._process(14.1)
				assert(not game.moving)
			game.act(4)
			assert(s.level==3)
	case_key(KEY_L,true)
	assert(not light.buttons[2].disabled and light.buttons[4].disabled)
	press("Play from the start")
	case_key(KEY_2)
	await capture("last-light-trio")
	case_key(KEY_2)
	assert(light.get_sync_stream_volume(2)> -10.)
	press("Stop music")
	case_key(KEY_ESCAPE)
	assert(s.bluff_street.dates==[4,0,0,7,0] and branch.opened==2)
	case_key(KEY_6)
	press("Bluff Street")
	await capture("bluff-book")
	press("Feed store")
	assert(ui.page=="planner" and ui.planner.selected==3)
	ui.close()
	for i in [1,2,4]:
		var pair: int = s.bluff_street.TRAINS[i]
		ui.reserve(0,pair/3)
		ui.reserve(1,pair%3)
		ui.choose(2)
		case_key(KEY_6)
		press("Bluff Street")
		press(s.bluff_street.SHOPS[i])
		assert(ui.page=="west")
		var before: int = branch.opened
		press("Run west")
		assert(branch.opened==before and s.bluff_street.count()==before+1)
		game._process(branch.arrival+.2)
		assert(branch.opened==before+1)
		assert(branch.sash.get_shader_parameter("dusk")==game.evening)
		assert(branch.neighbors.actors.size()==branch.opened)
		if branch.opened==5:
			for shop in 5:
				assert(s.bluff_street.opening_count(shop)==[1,3,4,2,5][shop])
			var greeted := {}
			for step in 75:
				game._process(.2)
				for owner in branch.neighbors.actors:
					if owner[3]:
						assert(game.cars[0].position.z< -4.)
						greeted[owner[0]] = true
			assert(greeted.size()==5)
			for owner in branch.neighbors.actors: assert(not owner[3])
		game._process(branch.duration)
		assert(not game.moving)
	case_key(KEY_6)
	press("Bluff Street")
	await capture("bluff-full")
	press("Reading room")
	assert(ui.page=="bluff_letter" and ui.bluff_shop==3)
	case_key(KEY_ESCAPE)
	assert(ui.page=="bluff_book")
	press("Walk Bluff Street")
	assert(not branch.ridge.visible)
	await capture("bluff-street")
	var goods := 0
	for batch in branch.shops.get_children():
		if batch is MultiMeshInstance3D and batch.multimesh.mesh is ArrayMesh:
			assert(batch.visibility_range_end==branch.WINDOW_RANGE)
			assert(batch.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
			goods += batch.multimesh.instance_count
	assert(goods==26)
	var daylight: float = game.evening
	game.evening = 1.
	game.lighting()
	assert(branch.sash.get_shader_parameter("dusk")==1.)
	await capture("bluff-dusk")
	game.evening = daylight
	game.lighting()
	assert(branch.sash.get_shader_parameter("dusk")==daylight)
	for i in 5:
		case_key(KEY_6)
		press("Bluff Street")
		press(s.bluff_street.SHOPS[i])
		assert(ui.page=="bluff_letter" and ui.bluff_shop==i)
		press("Visit the ")
		assert(ui.page=="" and is_equal_approx(game.focus.x,branch.lot(i)))
		assert(not branch.ridge.visible)
		var owners = branch.neighbors
		assert(owners.is_processing() and owners.greeting==i)
		owners.set_process(false)
		var wrist: Array
		for piece in owners.actors[i][2]:
			if piece[0]==2 and piece[3]==2: wrist = piece
		var hands: MultiMesh = owners.batches[2]
		var rest := hands.get_instance_transform(wrist[1])
		owners._process(.78)
		assert(owners.actors[i][3])
		if render: assert(hands.get_instance_transform(wrist[1]).origin.y>rest.origin.y+.44)
		await capture("bluff-shop-%d"%i)
		owners._process(1.7)
		assert(owners.greeting<0 and not owners.actors[i][3])
		assert(hands.get_instance_transform(wrist[1]).is_equal_approx(rest))
	game.whole_line()
	assert(branch.ridge.visible)
	await capture("bluff-layout")
	case_key(KEY_6)
	press("Return parcels")
	await capture("parcel-senders")
	press("Bread rolls")
	assert(ui.page=="planner" and ui.planner.selected==2)
	ui.close()
	for i in [4,0,1,2,3]:
		for town in [1,2]:
			var key: int = s.bluff_street.TRAINS[i]
			ui.reserve(0,key/3)
			ui.reserve(1,key%3)
			ui.choose(2)
			case_key(KEY_6)
			press("Collect ")
			press(s.parcels.GOODS[i])
			press("Run west")
			game._process(branch.duration+.1)
			assert(s.parcels.waiting()==i)
			case_key(KEY_6)
			press(s.parcels.GOODS[i])
			if i==4 and town==1: await capture("parcel-connection")
			press("Inspect the sorting tray")
			var tray = game.scenery.parcel_tray
			assert(tray.sender==i and tray.slots.size()==s.parcels.total()+1)
			assert(ui.guide.visible and ui.guide.at_tray() and ui.guide.selected==10)
			assert(ui.guide.slot(ui.guide.hook(10))==10)
			if town==1 and i in [0,4]: await capture("tray-parcel-%d"%i)
			click_hook(10)
			assert(ui.page=="parcels")
			press(s.TOWNS[town]+" freight")
			var courier: int = s.parcels.COURIERS[i]
			assert(ui.page=="planner" and ui.planner.selected==courier*3+town)
			ui.close()
			ui.reserve(0,courier)
			ui.reserve(1,town)
			ui.choose(2)
			case_key(KEY_6)
			press(s.parcels.GOODS[i])
			press(s.TOWNS[town]+"    /    Ready")
			game.record_train = true
			ui.choose(3)
			game.record_train = false
			var music = game.porch_music
			var tune: int = 2 if s.parcels.total()==10 else town-1
			assert(music.playing and music.stream==music.LOCAL[tune] and not music.stream.loop)
			assert(music.volume_db==-19. and is_equal_approx(music.stream.get_length(),14.))
			music.silence()
			game._process(14.1)
			assert(s.parcels.stamp(i,town)==s.day-1)
			assert(tray.sender==-1 and i+5*(town-1) in tray.slots)
	case_key(KEY_6)
	press("Return parcels")
	assert(s.parcels.total()==10)
	await capture("parcel-book")
	press("Bread rolls")
	assert(ui.page=="bluff_letter" and ui.bluff_shop==4)
	await capture("parcel-replies")
	press("Return parcels")
	case_key(KEY_ESCAPE)
	assert(ui.page=="west")

	press("Return parcels")
	press("Inspect the sorting tray")
	var box = game.scenery.parcel_tray
	assert(box.finished and box.slots.size()==11 and box.used==41)
	for i in 11: assert(ui.guide.slot(ui.guide.hook(i))==i)
	await capture("tray-finished")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==0)
	case_key(KEY_DOWN)
	assert(ui.guide.selected==5)
	case_key(KEY_ENTER)
	assert(ui.page=="parcel_reply")
	await capture("tray-letter")
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and ui.guide.visible and ui.guide.selected==5)
	game.yaw += .22
	game.update_view()
	click_hook(9)
	assert(ui.page=="parcel_reply" and ui.guide.selected==9)
	press("Back to the sorting tray")
	click_hook(10)
	assert(ui.page=="parcels")
	press("Play the music")
	assert(ui.page=="parcel_music")
	await capture("ten-letters")
	for i in 3:
		press(game.porch_music.TITLES[i])
		assert(game.porch_music.playing and game.porch_music.stream==game.porch_music.LOCAL[i])
	press("Stop music")
	assert(not game.porch_music.playing)
	game.toggle_sound()
	game.porch_music.delivery(game)
	assert(not game.porch_music.playing)
	game.toggle_sound()
	game.porch_music.level = 0
	game.porch_music.delivery(game)
	assert(not game.porch_music.playing)
	game.porch_music.level = 1
	case_key(KEY_ESCAPE)
	assert(ui.page=="parcels")
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and ui.guide.at_tray())
	game.platform_view()
	assert(not box.visible and not ui.guide.visible)
	game.tray_view()
	assert(box.visible and ui.guide.visible)
	case_key(KEY_6)
	await capture("creek-book")
	ui.close()
	for west in [true,false]:
		ui.reserve(0,0 if west else 1)
		ui.reserve(1,0 if west else 2)
		ui.choose(2)
		var before: int = s.day
		var expected: int = s.funds+s.quote()
		case_key(KEY_6)
		press("Work the creek switch")
		case_key(KEY_RIGHT)
		assert(ui.switch_panel.send.disabled!=west)
		if not west: case_key(KEY_LEFT)
		game._process(.5)
		if west: case_key(KEY_ENTER)
		else: ui.switch_panel.send.pressed.emit()
		assert(game.moving and game.westbound()==west and not game.follow and ui.controls.visible)
		assert(s.day==before+1 and s.funds==expected)
		if west:
			game._process(1.35)
			await capture("creek-passing")
			game._process(.42)
			game.beside_cab(true)
			await capture("creek-cab")
		game._process(branch.duration)
		game._process(.5)
		assert(not game.moving and branch.stand.amount==0. and s.day==before+1)
	# Resume from a booked train with no loading animation in flight.
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	var booked := [game.loading[0].request,game.loading[1].request,game.cargo.packing]
	var ticket := "user://bluff-dock-%d.cfg"%OS.get_process_id()
	assert(s.save_game(ticket,1)==OK)
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	assert(game.service.restore(ticket)==1)
	DirAccess.remove_absolute(ticket)
	game.build_shop(game.service.level)
	game.refresh()
	assert(game.loading[0].finished and game.loading[1].finished)
	assert([game.loading[0].request,game.loading[1].request,game.cargo.packing]==booked)
	assert(game.cargo.rolling and not game.cargo.visible)
	game.run_west()
	assert(game.westbound() and game.bluff.car==3)
	case_key(KEY_A)
	assert(ui.ride_map.visible and ui.ride_map.names==["Red Bluff","Somewhere"])
	case_key(KEY_A)
	game._process(game.bluff.arrival+1.)
	assert(game.cargo.visible and game.cargo.docked)
	game._process(game.bluff.duration)
	assert(not game.cargo.docked and not game.cargo.rolling and not game.moving)
	s = game.service
	branch = game.bluff
	assert(branch.halt_count==0)
	case_key(KEY_6)
	press("Juniper Halt")
	press("Visit the halt")
	await capture("halt-first")
	case_key(KEY_6)
	press("Juniper Halt")
	press("Painted bench")
	assert(ui.page=="halt_note")
	press("Preview both fares")
	assert(ui.page=="planner" and ui.planner.selected==4)
	ui.close()
	for i in 4:
		var pair_id: int = s.juniper.KEYS[i]
		ui.reserve(0,pair_id/3)
		ui.reserve(1,pair_id%3)
		ui.choose(2)
		var halt_day: int = s.day
		var balance: int = s.funds+s.quote()
		case_key(KEY_6)
		press("Juniper Halt")
		if not i: await capture("halt-plan")
		game.record_train = true
		press("Run to Juniper")
		game.record_train = false
		var tune_player = game.porch_music
		assert(tune_player.playing and tune_player.stream==tune_player.JUNIPER)
		assert(is_equal_approx(tune_player.stream.get_length(),26.) and not tune_player.stream.loop)
		assert(absf(branch.arrival-8.74)<.1)
		await process_frame
		await create_timer(.06).timeout
		tune_player.silence()
		assert(game.westbound() and branch.juniper and branch.halt_count==i)
		game._process(branch.arrival+.1)
		assert(game.cars[2].position.distance_to(Vector3(-33.5,0,0))<.06)
		assert(branch.halt_count==i+1 and not game.cargo.visible)
		assert(branch.halt_model.lanterns.size()==(2 if i==3 else 0))
		if i>=2: assert(branch.halt_model.minute==game.scenery.platform.minute)
		if i==3: await capture("halt-ride")
		game._process(branch.duration)
		assert(not game.moving and not branch.active and not branch.juniper)
		assert(s.day==halt_day+1 and s.funds==balance and s.juniper.dates[i]==halt_day)
	game.halt_view()
	game.sunset = true
	game.evening = 1.
	game.lighting()
	await capture("halt-full")
	game.sunset = false
	game.evening = 0.
	game.lighting()
	for guest in [2,0,3,1]:
		var ticket_id: int = s.juniper.KEYS[guest]
		var previous_count: int = s.juniper.party()
		ui.reserve(0,ticket_id/3)
		ui.reserve(1,ticket_id%3)
		ui.choose(2)
		case_key(KEY_6)
		press("Juniper Halt")
		if not previous_count: await capture("picnic-invitations")
		press(s.juniper.WORK[guest])
		press("Run to Juniper")
		assert(s.juniper.party()==previous_count+1 and branch.visitors==previous_count)
		await check_greeting(s.juniper.GUESTS[guest],"greeting-"+str(guest))
		assert(branch.visitors==previous_count+1 and branch.party.actors.size()==branch.visitors)
		assert(branch.party.actors.back()[3])
		assert(ui.ride_map.visible and ui.ride_map.names==["Juniper Halt","Somewhere"])
		assert(ui.ride_map.loads[0]==s.juniper.DISHES[guest])
		case_key(KEY_A)
		game.engine_view()
		game.update_view()
		if branch.visitors==4: await capture("picnic-arrival")
		game._process(branch.duration)
		assert(not game.moving and branch.party.greeting<0)
		case_key(KEY_6)
		press("Juniper Halt")
		press(s.juniper.WORK[guest])
		if guest==1: await capture("picnic-story")
		press("Visit "+s.juniper.GUESTS[guest])
		assert(branch.party.greeting==guest)
		branch.party._process(.75)
		await capture("picnic-guest-%d"%guest)
		branch.party._process(2.)
	case_key(KEY_6)
	press("Juniper Halt")
	press("Rosa’s picnic portrait")
	assert(game.porch_music.playing and game.porch_music.stream==game.porch_music.JUNIPER)
	var gathering = branch.party
	assert(gathering.tail>=0 and gathering.greeting==gathering.GROUP)
	gathering._process(.83)
	gathering.set_process(false)
	for guest in gathering.actors: assert(guest[3])
	await capture("picnic-portrait")
	gathering.stop_visit()
	for guest in gathering.actors: assert(not guest[3])
	# The personal visits and pose are transient. Restore only the guests.
	assert(s.save_game(ticket,1)==OK)
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	assert(game.service.restore(ticket)==1)
	DirAccess.remove_absolute(ticket)
	game.build_shop(game.service.level)
	game.refresh()
	assert(game.bluff.visitors==4 and game.bluff.party.greeting<0)
	assert(game.bluff.party.tail>=0 and not game.bluff.party.is_processing())
	game.porch_music.level = 0
	case_key(KEY_6)
	press("Juniper Halt")
	press("Rosa’s picnic portrait")
	assert(not game.porch_music.playing)
	game.bluff.party.stop_visit()
	game.sunset = true
	game.evening = 1.
	game.lighting()
	await capture("picnic-dusk")
	var halt = game.bluff.halt_model
	assert(halt.minute==game.scenery.platform.minute_for(game.service.day,0.))
	assert(halt.lanterns.size()==2)
	for lantern in halt.lanterns:
		assert(lantern.visible and lantern.light_energy>0. and not lantern.shadow_enabled)
		assert(lantern.distance_fade_enabled and lantern.spot_range<3.2)
	case_key(KEY_6)
	press("Juniper Halt")
	press("Station clock")
	await capture("juniper-clock-note")
	press("Inspect the clock")
	assert(game.focus.is_equal_approx(game.western_clock()))
	await capture("juniper-clock-dusk")
	game.sunset = false
	game.evening = 0.
	game.lighting()
	for lantern in halt.lanterns: assert(not lantern.visible)
	game.ambience.mix_at(0.,true)
	ui.reserve(0,1)
	ui.reserve(1,1)
	ui.choose(2)
	ui.choose(3)
	assert(game.moving and game.near_clock())
	game._process(7.01)
	assert(halt.minute==game.scenery.platform.minute and halt.minute%60==30)
	assert(game.chime.playing and game.chime.pitch_scale==1.5 and game.chime.position==game.western_clock())
	game._process(1.2)
	assert(halt.minute%60==35)
	await capture("juniper-clock-star")
	game._process(5.9)
	assert(not game.moving and halt.minute%60==0 and halt.minute==game.scenery.platform.minute)
	assert(game.chime.playing and game.chime.pitch_scale==1.)
	game.clock_view()
	assert(game.nearby_dial()==game.scenery.platform.FACE)
	ui.reserve(0,1)
	ui.reserve(1,1)
	ui.choose(2)
	ui.choose(3)
	game._process(7.01)
	assert(game.chime.playing and game.chime.position==game.scenery.platform.FACE)
	game._process(7.1)
	assert(not game.moving)
	assert(not game.bluff.portrait)
	var book = game.service.juniper
	var print_node
	for i in [2,0,3,1]:
		var pair: int = book.KEYS[i]
		var jobs: Array = ui.branch_jobs.ranked(game.service).filter(func(row): return row.train=="halt")
		assert(jobs.size()==4-book.signatures())
		var task: String = book.work(i)
		if i==2:
			case_key(KEY_R)
			ui.planner.preview(ui,pair)
			assert(task in ui.planner.notes.text and "Juniper" in ui.planner.cells[pair].text)
			await capture("sign-plan")
			case_key(KEY_ESCAPE)
			ui.reserve(0,pair/3)
			case_key(KEY_A)
			assert(book.print_ticket(game.service)[0].signer==i)
			await capture("sign-map")
			press("Juniper Halt    /    Bring")
			assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==pair)
			await capture("sign-ticket")
			press("Book both fares")
			press("Fill the tender")
			press("Depart    •    Juniper Halt")
		else:
			ui.reserve(0,pair/3)
			ui.reserve(1,pair%3)
			ui.choose(2)
			case_key(KEY_4,true)
			assert(ui.page=="departures")
			if i==1:
				var board = root.gui_get_focus_owner().get_parent().get_parent().get_parent()
				board.buttons.halt.grab_focus()
				assert(board.selected=="halt")
				await capture("sign-board")
			press("Juniper Halt")
		assert(game.moving and game.bluff.halt_load==book.GUESTS[i]+" signs")
		case_key(KEY_A,true)
		assert(ui.ride_map.signing and ui.ride_map.loads[0]==game.bluff.halt_load)
		game._process(game.bluff.arrival-.5)
		assert(ui.ride_map.shot==-1 and game.follow)
		assert(game.bluff.signatures==book.signatures()-1)
		game._process(.8)
		assert(not game.follow and game.distance<3.1)
		assert(game.bluff.signatures==book.signatures())
		if not print_node: print_node = game.bluff.portrait
		assert(print_node==game.bluff.portrait and book.GUESTS[i] in print_node.ink.text)
		assert(ui.ride_map.shot==0 and game.bluff.halt_load in ui.ride_map.detail.text)
		if i==1: await capture("sign-arrival")
		if i==2: await capture("sign-frame")
		game._process(game.bluff.duration)
		case_key(KEY_6)
		press("Juniper Halt")
		if i==1: await capture("print-book")
		press("See print")
		assert(game.focus.is_equal_approx(print_node.global_position + Vector3.UP*.065))
		if i==2: await capture("print-first")
	assert(book.print_ticket(game.service).is_empty())
	assert(ui.branch_jobs.ranked(game.service).all(func(row): return row.train!="halt"))
	assert(print_node.ink.text=="Inez   ·   Lila   ·   Will   ·   Ben")
	assert(print_node.albumen.get_shader_parameter("paw"))
	await capture("print-signed")
	game.halt_view()
	await capture("print-platform")
	case_key(KEY_6)
	press("Juniper Halt")
	press("Station clock")
	await capture("print-story")
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	await check_badge()
	# Drain the last clock strikes and the ambient streams before teardown.
	game.toggle_sound()
	for frame in 4: await process_frame

func check_greeting(who: String, picture: String):
	case_key(KEY_A,true)
	var trip = ui.ride_map
	game._process(game.bluff.arrival-.1)
	assert(trip.touring and game.follow and trip.shot==-1)
	assert(trip.platform.text=="Watch "+who and trip._get_tooltip(trip.stops[0])==trip.platform.text)
	game._process(1.)
	assert(trip.shot==0 and not game.follow and trip.detail.text.begins_with(who+" waves"))
	assert(game.cars[2].to_local(game.camera.position).z>.58)
	if picture: await capture(picture)

func check_badge():
	var book = game.service.juniper
	case_key(KEY_6)
	press("Juniper Halt")
	await capture("pup-halt")
	press("Fifth signature")
	await capture("pup-invite")
	press("Hire the porter")
	await capture("pup-choice")
	press("Ben    /")
	case_key(KEY_ESCAPE)
	assert(ui.page=="badge" and root.gui_get_focus_owner().text.begins_with("Ben"))
	assert(book.namesake()==-1 and game.service.manifest==[-1,-1])
	for i in [2,1,3,0]:
		press(book.GUESTS[i]+"    /")
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==book.KEYS[i])
		if i==2: await capture("pup-ticket")
		press("Book both fares")
		press("Fill the tender")
		press("Depart    •    Juniper Halt")
		assert(game.moving and game.bluff.halt_load==book.PIECES[i])
		assert(book.namesake()==2 and book.badge[i]==game.service.day-1)
		await check_greeting("Tick","porter-arrival" if i==0 else "")
		assert(game.bluff.ribbon==2 and game.bluff.badged==(i==0))
		game._process(2.6)
		assert(game.follow and ui.ride_map.shot==-1 and ui.ride_map.platform.text=="Watch Somewhere")
		case_key(KEY_A)
		assert(not ui.ride_map.visible and not ui.ride_map.touring)
		game._process(game.bluff.duration)
		case_key(KEY_6)
		press("Juniper Halt")
		press("Fifth signature")
		await capture("pup-story-"+str(i))
	press("Visit Tick")
	assert(game.distance<1.2 and game.bluff.party.is_processing())
	ui.controls.hide()
	var porter = game.bluff.party
	assert(porter.close and game.at_puppy() and "Space to call Tick" in ui.instruction.text)
	assert(porter.head_rest.size()==10 and porter.paw_rest.size()==2)
	assert(porter.batches[2].mesh.get_faces().size()<=288*3)
	porter.stop_visit()
	await capture("pup-day")
	case_key(KEY_SPACE)
	assert(porter.greeting==porter.CALL and porter.is_processing())
	porter.set_process(false)
	porter._process(.74)
	if render:
		var batch: MultiMesh = porter.batches[2]
		var skull: Transform3D = batch.get_instance_transform(porter.skull)
		var turn: Transform3D = skull*porter.head_rest[0].affine_inverse()
		assert((turn*porter.NECK).is_equal_approx(porter.NECK))
		assert(batch.get_instance_transform(porter.paw+1).origin.y>.09)
		assert(batch.get_instance_transform(porter.skull+2).is_equal_approx(turn*porter.head_rest[2]))
	await capture("pup-call")
	porter._process(2.)
	assert(porter.greeting==-1 and not porter.is_processing())
	if render:
		for i in porter.head_rest.size():
			assert(porter.batches[2].get_instance_transform(porter.skull+i).is_equal_approx(porter.head_rest[i]))
	case_key(KEY_U)
	assert(ui.page=="badge")
	ui.close()
	game.evening = 1.
	game.lighting()
	await capture("pup-dusk")
	game.halt_view()
	assert(not game.bluff.party.close and not game.at_puppy())
	ui.controls.show()

	await check_torn_tags()

func check_torn_tags():
	var s = game.service
	var book = s.juniper
	var tags = book.torn
	game.evening = 0.
	game.lighting()
	for n in 4:
		case_key(KEY_6)
		press("Juniper Halt")
		press("Torn tags")
		var i: int = tags.next_case(book)
		assert(tags.total()==n and tags.checked==-1)
		if n:
			press("Read the returns")
			assert(ui.page=="tag_book")
			press("Next tag")
		if n==0: await capture("torn-clue")
		var wrong: String = tags.route(s,(i+1)%4)
		press(wrong)
		assert(ui.page=="tags" and root.gui_get_focus_owner().text==wrong)
		assert(s.manifest==[-1,-1] and tags.checked==-1)
		if n==1: await capture("torn-hint")
		press(tags.route(s,i))
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==book.KEYS[i])
		assert(s.manifest==[-1,-1] and tags.checked==i)
		case_key(KEY_ESCAPE)
		assert(ui.page=="tags")
		if n==2: await capture("torn-checked")
		press("Preview train")
		press("Book both fares")
		press("Fill the tender")
		press("Depart    •    Juniper Halt")
		assert(game.moving and game.bluff.halt_load==tags.ITEMS[i])
		assert(tags.total()==n+1 and tags.checked==-1)
		assert(not game.bluff.portrait.receipt)
		game._process(game.bluff.arrival+.5)
		assert(is_instance_valid(game.bluff.portrait.receipt)==(n==3))
		game._process(game.bluff.duration)
	case_key(KEY_6)
	press("Juniper Halt")
	press("Torn tags")
	await capture("torn-receipt")
	press("See receipt")
	assert(game.print_side()==-1 and "U for Torn tags" in ui.instruction.text)
	var paper = game.bluff.portrait.receipt
	assert(paper.mesh.get_surface_count()==1 and paper.visibility_range_end==7.)
	assert(paper.mesh.get_aabb().size.x<.9 and paper.mesh.get_aabb().size.y<.9)
	game.refresh()
	assert(paper==game.bluff.portrait.receipt)
	await capture("torn-frame")
	case_key(KEY_U)
	assert(ui.page=="tags")
	press("See receipt")
	case_key(KEY_SPACE)
	assert(game.print_side()==1 and not paper.visible and game.bluff.portrait.photo.visible)
	case_key(KEY_SPACE)
	assert(game.print_side()==-1 and paper.visible and not game.bluff.portrait.photo.visible)
	case_key(KEY_U)
	press("Visit "+book.NAMES[book.namesake()])
	assert(game.at_puppy())
	game.halt_view()
	await check_calls()

func check_calls():
	var book = game.service.juniper
	var calls = book.calls
	case_key(KEY_6)
	press("Juniper Halt")
	press("The last call")
	press("Inez")
	press("Ben")
	assert(calls.hint and calls.order==[2])
	await capture("call-square")
	press("Undo last part")
	assert(calls.order.is_empty())
	for i in [2,0,1,3]: press(book.GUESTS[i])
	assert(calls.order==[2,0,1,3])
	press("Play the tune")
	await capture("call-score")
	for step in 4:
		var i: int = calls.pending()
		press("Preview train")
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==book.KEYS[i])
		case_key(KEY_ESCAPE)
		assert(ui.page=="calls")
		press("Preview train")
		press("Book both fares")
		press("Fill the tender")
		press("Depart    •    Juniper Halt")
		assert(game.moving and game.bluff.halt_load==calls.VOICES[i])
		assert(calls.days.size()==step+1)
		game._process(game.bluff.arrival+.5)
		game._process(game.bluff.duration)
		case_key(KEY_6)
		press("Juniper Halt")
		press("The last call")
		if step==1: await capture("call-part")
	assert(calls.pending()==-1)
	await capture("call-finale")
	press("Read the verses")
	assert(ui.page=="call_book")
	await capture("call-book")
	case_key(KEY_ESCAPE)
	assert(ui.page=="calls")
	case_key(KEY_ESCAPE)
	assert(ui.page=="halt")
	press("The last call")
	press("Watch at Juniper")
	var party = game.bluff.party
	assert(game.at_concert() and "Space to replay" in ui.instruction.text)
	assert(party.greeting==party.CONCERT and party.is_processing())
	party.set_process(false)
	for start in 4:
		for direction in [1,2]:
			var order := [start,start^direction,start^3,start^(3^direction)]
			party.perform(order)
			party.set_process(false)
			for k in 4:
				party.concert(k+.47)
				for actor in party.actors:
					assert(actor[3]==(actor[0]==order[k]))
				if not render: continue
				var snout: Vector3 = party.batches[2].get_instance_transform(party.skull+2).origin
				assert((snout.x-party.head_rest[2].origin.x)*party.SPOTS[order[k]]>0.)
				assert(party.batches[2].get_instance_transform(party.paw+1).origin.y>.08)
			party._process(4.4)
			assert(party.greeting<0 and not party.is_processing())
			for actor in party.actors: assert(not actor[3])
			if render: assert(party.batches[2].get_instance_transform(party.paw).is_equal_approx(party.paw_rest[0]))
	var muted: bool = game.muted
	game.muted = true
	case_key(KEY_SPACE)
	assert(party.parts==calls.order and party.greeting==party.CONCERT)
	party.set_process(false)
	party.concert(.47)
	await capture("call-platform")
	game.muted = muted
	case_key(KEY_U)
	assert(ui.page=="calls" and party.greeting<0 and not party.is_processing())
	press("Visit "+book.NAMES[book.namesake()])
	assert(game.at_puppy() and not game.at_concert())
	game.halt_view()

func check_town_tunes():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var music = game.porch_music
	var book = music.towns
	case_key(KEY_V)
	press("Town tunes")
	assert(ui.page=="town_tunes" and not book.earned(s,1))
	await capture("town-tunes-first")
	case_key(KEY_ESCAPE)
	assert(ui.page=="")
	# Through service, two connecting trains, the other six stamps,
	# then a regular train. Only the stamp days should cue a tune.
	for ride in [[0,0,1],[1,2,0],[2,1,6],[1,1,2],[0,0,1],[2,2,4],[0,0,1],[1,1,2],[2,2,7],[0,0,0]]:
		ui.reserve(0,ride[0])
		ui.reserve(1,ride[1])
		ui.choose(2)
		game.record_train = true
		ui.choose(3)
		game.record_train = false
		var mask: int = ride[2]
		assert(game.moving and book.departure(s)==mask)
		assert(music.playing==(mask!=0))
		if mask:
			assert(music.stream==book.score(mask) and music.volume_db==-19.)
			assert(is_equal_approx(music.stream.get_length(),14.))
			# Let the dummy mixer start each stream before stopping it.
			await process_frame
			await create_timer(.06).timeout
			music.silence()
		game._process(14.1)
		if mask==6:
			var ticket := "user://tunes-%d.cfg"%OS.get_process_id()
			assert(s.save_game(ticket,1)==OK)
			var copy = preload("res://service.gd").new()
			assert(copy.try_restore(ticket)==1)
			DirAccess.remove_absolute(ticket)
			assert(book.earned(copy,6) and not book.earned(copy,3) and not book.earned(copy,7))
			case_key(KEY_V)
			press("Town tunes")
			await capture("town-tunes-duet")
			press("Cottonwood + Silver Bend")
			assert(music.playing and music.stream==book.score(6))
			await process_frame
			await create_timer(.06).timeout
			press("Stop music")
			case_key(KEY_ESCAPE)
	assert(s.stamps==[3,3,3])
	case_key(KEY_V)
	press("Town tunes")
	await capture("town-tunes-full")
	for mask in range(1,8):
		assert(book.earned(s,mask))
		var score = book.score(mask)
		assert(score.resource_path=="res://audio/town_%d.ogg"%mask)
		assert(not score.loop and is_equal_approx(score.get_length(),14.))
	press("All three towns")
	assert(music.playing and music.stream==book.score(7))
	await process_frame
	await create_timer(.06).timeout
	press("Stop music")
	music.level = 0
	book.replay(game,1)
	assert(not music.playing)
	case_key(KEY_ESCAPE)
	game.toggle_sound()
	# Allow the audio mixer to release the overlapping test departures.
	await process_frame
	await create_timer(.25).timeout

func check_east_notes():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.penciled = [s.day,2]
	assert(game.East.invitation(s).is_empty())
	s.penciled = [s.day,7]
	assert(game.East.invitation(s).key==7)
	s.penciled.clear()
	s.album.selected = 0
	assert(game.East.invitation(s).is_empty())
	s.album.selected = -1
	# The posts arrive ahead of Tomás. The pupils arrive ahead of the desks.
	for i in 5:
		if i==0: ui.reserve(0,0)
		if i==2: ui.reserve(1,2)
		var before: Array = s.manifest.duplicate()
		var stage: int = s.stamps[1]
		var held: int = s.charter.held[1]
		assert(stage==i/2 and held==[0,2,0,1,0][i])
		if i==0:
			case_key(KEY_V)
			press("East line")
		else: case_key(KEY_E,true)
		assert(ui.page=="east")
		if i==3: await capture("east-desks")
		press("Note from "+game.East.SENDERS[stage])
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.note==game.East.NOTES[stage][held])
		if i==1: await capture("east-tomas")
		if i==3: await capture("east-reed")
		if i==4: await capture("east-ines")
		case_key(KEY_ESCAPE)
		assert(ui.page=="east" and s.manifest==before)
		press("Note from")
		press("Book both fares")
		for kind in 2: assert(before[kind]<0 or before[kind]==s.manifest[kind])
		press("Fill the tender")
		assert(root.gui_get_focus_owner().text=="East line")
		var balance: int = s.funds+s.quote()
		press("Depart")
		assert(game.moving and s.funds==balance)
		if i==4: assert(game.east.active and game.east.arrangement==2)
		game._process(27. if i==4 else 14.1)
		assert(not game.moving and (game.east!=null)==(i>=3))
	assert(s.stamps[1]==3 and game.East.invitation(s).is_empty())
	await create_timer(.25).timeout

func check_cottonwood():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	assert(not game.cottonwood)
	for ride in [[1,0,0,1],[0,1,1,0],[2,1,1,2],[1,2,2,0],[1,1,3,0]]:
		var before: int = game.cottonwood.stage if game.cottonwood else -1
		ui.reserve(0,ride[0])
		ui.reserve(1,ride[1])
		ui.choose(2)
		ui.choose(3)
		assert(game.moving)
		assert((game.cottonwood.stage if game.cottonwood else -1)==before)
		game._process(14.1)
		assert(game.cottonwood and game.cottonwood.stage==ride[2] and game.cottonwood.waiting==ride[3])
		case_key(KEY_V)
		press("Cottonwood")
		assert(game.focus.x>20 and ui.page=="")
		await capture("cottonwood-%d-%d"%[ride[2],ride[3]])
		var ticket := "user://east-%d.cfg"%OS.get_process_id()
		assert(game.service.save_game(ticket,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(ticket)==1)
		DirAccess.remove_absolute(ticket)
		var lots = game.cottonwood.plots
		game.cottonwood.settle(copy,0.)
		assert(lots==game.cottonwood.plots)
		var rebuilt = game.Cottonwood.new()
		rebuilt.settle(copy,0.)
		for shape in lots.batches:
			assert(rebuilt.plots.batches[shape].instance_count==lots.batches[shape].instance_count)
		rebuilt.free()
	game.evening = 1.
	game.sunset = true
	game.lighting()
	await capture("cottonwood-dusk")
	var shot = game.view_book.snapshot(game)
	assert(game.view_book.valid(shot) and "Cottonwood" in game.view_book.caption(shot))
	for tier in [0,1,2,1]:
		game.quality = tier
		game.configure()
		assert(game.cottonwood.brush.multimesh.visible_instance_count>=150)
	game.toggle_sound()
	await create_timer(.25).timeout

	# Check the complementary halves of each waybill, including unplanted trees.
	var s = game.service
	for stage in 3:
		s.stamps[1] = stage
		s.charter.held[1] = s.charter.PEOPLE if stage==1 else s.charter.GOODS
		game.cottonwood.settle(s,0.)
		assert(game.cottonwood.stage==stage and game.cottonwood.waiting==s.charter.held[1])

func check_east():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var stock := []
	for car in game.cars: stock.append(car.transform)
	for i in 2:
		ui.reserve(0,1)
		ui.reserve(1,1)
		ui.choose(2)
		assert(not game.east and not game.East.eligible(s))
		ui.choose(3)
		game._process(14.1)
		if not i:
			case_key(KEY_E,true)
			assert(ui.page=="east")
			press("Visit Cottonwood")
	var line = game.east
	assert(line and not game.bluff and absf(line.duration-26.5)<.1)
	case_key(KEY_HOME)
	assert(game.focus.x==10. and game.distance==game.board_distance() and game.distance>=65.)
	await capture("east-layout")
	assert(line.rail.timber.count(1)>0 and line.route.get_baked_length()>105.)
	var crossings := 0
	for i in line.track.trestles.size():
		if i and line.track.trestles[i] and not line.track.trestles[i-1]: crossings += 1
	assert(crossings==2)
	for x in [19.9,23.7,27.5]:
		assert(game.cottonwood.elevation(x,7.7)<0.)
	for i in 300:
		var p: Vector3 = line.section.sample_baked(line.section.get_baked_length()*i/300.)
		if p.x>=16.: assert(game.cottonwood.elevation(p.x,p.z)<.02)
	# The longer tunnel and the two old mesas would intersect this roadbed.
	for node in [game.tunnel,game.scenery.mesas]:
		for p in node.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if p.y>2.5: continue
			var ground := Vector3(p.x,0.,p.z)
			assert(ground.distance_to(line.section.get_closest_point(ground))>1.25)
	for pair in [[1,0,2],[2,1,3]]:
		ui.reserve(0,pair[0])
		ui.reserve(1,pair[1])
		ui.choose(2)
		assert(game.East.eligible(s))
		s.album.selected = 0
		assert(not game.East.eligible(s))
		s.album.selected = -1
		var balance: int = s.funds+s.quote()
		if pair[2]==2:
			case_key(KEY_V)
			await capture("east-views")
			press("East line")
			await capture("east-booking")
			press("Listen to the class")
			await capture("school-music")
			for i in 3:
				press(game.porch_music.SCHOOL_TITLES[i])
				assert(game.porch_music.playing and game.porch_music.stream.resource_path==game.porch_music.SCHOOL[i])
				assert(not game.porch_music.stream.loop and is_equal_approx(game.porch_music.stream.get_length(),26.))
				if i==0: game.porch_music.play(7.)
				await create_timer(.12).timeout
				assert(game.porch_music.get_playback_position()>=6.9)
			press("Stop music")
			assert(not game.porch_music.playing)
			case_key(KEY_ESCAPE)
			assert(s.done==7 and s.manifest==[1,0] and not game.moving)
			press("Listen to the class")
			press("Both cars")
			press("Visit the schoolhouse")
			var shot = game.view_book.snapshot(game)
			assert(ui.page=="" and game.view_book.valid(shot) and "schoolhouse" in game.view_book.caption(shot))
			assert(game.porch_music.playing and s.manifest==[1,0])
			await capture("schoolhouse")
			game.yaw = 2.54
			game.update_view()
			await capture("schoolhouse-rear")
			game.porch_music.silence()
			case_key(KEY_E,true)
			press("Listen to the class")
			press("Watch the players")
			assert(game.porch_music.playing and game.porch_music.stream.resource_path==game.porch_music.SCHOOL[2])
			assert("School musicians" in game.view_book.caption(game.view_book.snapshot(game)))
			var model = game.cottonwood.plots
			var players = model.players
			game._process(.02)
			assert(players.active)
			players.perform(model,1,3.46)
			assert(players.breath==1. and players.pick==0.)
			players.perform(model,0,3.75)
			assert(players.breath==0. and players.pick>.9)
			players.perform(model,2,3.85)
			assert(players.breath>.88 and players.breath<.9 and players.pick<-.9)
			await capture("school-duet")
			game.yaw = .93
			game.update_view()
			players.perform(model,2,18.3)
			assert(players.breath==0. and players.pick==0.)
			await capture("school-rest")
			game.reset_view()
			game.update_view()
			game._process(.02)
			assert(not players.active)
			game.players_view()
			game._process(.02)
			assert(players.active)
			game.porch_music.silence()
			game._process(.02)
			assert(not players.active)
			for shape in players.counts:
				assert(model.batches[shape].visible_instance_count==players.counts[shape])
			if render: # The headless dummy renderer does not retain transforms.
				for arm in players.arms:
					assert(model.batches[1].get_instance_transform(arm[0]).is_equal_approx(arm[1]))
					assert(model.batches[2].get_instance_transform(arm[2]).is_equal_approx(arm[3]))
			case_key(KEY_E,true)
		else:
			case_key(KEY_E,true)
		assert(ui.page=="east")
		game.record_train = true
		press("Run east")
		game.record_train = false
		assert(game.branch_line()==line and game.moving and game.follow and line.car==pair[2])
		case_key(KEY_A)
		assert(ui.ride_map.visible and ui.ride_map.names==["Cottonwood","Somewhere"])
		case_key(KEY_A)
		assert(s.funds==balance and game.porch_music.stream.resource_path==game.porch_music.SCHOOL[pair[2]-2] and game.porch_music.playing)
		assert(is_equal_approx(game.porch_music.stream.get_length(),26.) and not game.porch_music.stream.loop)
		await process_frame
		await create_timer(.08).timeout
		game.porch_music.silence()
		game._process(14.2)
		if pair[2]==2: await capture("east-crossing")
		game._process(line.arrival+.1-14.2)
		assert(line.unloading(game.journey) and game.cars[line.car].position.distance_to(line.STOP)<.12)
		assert(game.cottonwood.stage==(2 if pair[2]==2 else 3))
		var parked: Transform3D = game.cars[0].transform
		var seq = game.loading[line.car-2]
		assert(seq.group.visible and seq.landed>=0. and line.landing_light.visible)
		game._process(.62)
		assert(seq.car.slide_amount==1.)
		await capture("east-steps" if line.car==2 else "east-ramp")
		case_key(KEY_F)
		game.update_view()
		assert(not line.landing_light.visible and seq.group.visible)
		case_key(KEY_F)
		game.update_view()
		assert(line.landing_light.visible and seq.car.slide_amount==1.)
		game._process(.81)
		await capture("east-landing" if line.car==2 else "east-carts")
		game._process(1.27)
		if line.car==2:
			assert(game.party.actors.size()==3 and not game.cargo.visible)
			assert(seq.joints[0].origin.distance_to(Vector3(22.56,.34,3.75))<.01)
		else:
			assert(game.cargo.docked and game.cargo.boardwalk==line.deck)
			assert(game.cargo.weights.is_equal_approx(Vector3(1,1,0)))
			assert(game.cargo.dock_x==line.STOP.x)
		await capture("east-stop-%d"%pair[2])
		if line.car==3:
			game.sunset = true
			game.evening = 1.
			game.lighting()
			await capture("east-dusk")
		assert(game.cars[0].transform.is_equal_approx(parked))
		game._process(.4)
		assert(not line.unloading(game.journey) and not line.landing_light.visible and ui.actions[3].text=="Returning")
		game._process(line.duration-line.arrival-3.)
		assert(not game.moving and not game.branch_line())
		assert(seq.landed<0. and seq.car.slide_amount==0. and not game.cargo.docked)
		assert(game.cargo.boardwalk==game.scenery.mail_batch.mesh.material)
		for i in stock.size():
			assert(stock[i].origin.distance_to(game.cars[i].position)<.001)
	game.toggle_sound()
	await create_timer(.25).timeout

func check_orchard():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	for i in 3:
		ui.reserve(0,1)
		ui.reserve(1,1)
		ui.choose(2)
		ui.choose(3)
		game._process(14.1)
	case_key(KEY_E,true)
	press("Orchard songbook")
	await capture("orchard-first")
	press("Winesap")
	assert(ui.page=="planner" and ui.planner.selected==3)
	ui.close()
	var book = s.orchard
	s.penciled = [s.day,0]
	assert(book.crew_train(ui).is_empty())
	s.penciled = [s.day,1]
	assert(book.crew_train(ui).key==1)
	s.penciled.clear()
	s.album.selected = 0
	assert(book.crew_train(ui).is_empty())
	s.album.selected = -1
	for key in [3,4,7,5,1]:
		if key==3: ui.reserve(1,0)
		if key==7: ui.reserve(0,2)
		if key==5: ui.reserve(1,2)
		var before: int = book.count()
		var original: Array = s.manifest.duplicate()
		case_key(KEY_E,true)
		press("Orchard songbook")
		press("Cider Flats bridge")
		if not before: await capture("bridge-survey")
		press("Bring ")
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==key)
		assert(book.WORK[before] in ui.branch_jobs.selected.items)
		if key==4:
			assert(book.WORK[before+1] in ui.branch_jobs.selected.items)
			await capture("bridge-ticket")
		case_key(KEY_ESCAPE)
		assert(ui.page=="crossing" and s.manifest==original)
		press("Bring ")
		press("Book both fares")
		press("Fill the tender")
		var pending: Array = book.picking(s)
		if key==4:
			ui.close()
			case_key(KEY_E,true)
			await capture("orchard-through")
			press("Run east")
		else: press("Depart")
		assert(game.east.active)
		assert(book.count()==before+pending.size() and game.cottonwood.picked==before)
		game._process(game.east.arrival+.1)
		assert(game.cottonwood.picked==book.count())
		assert(game.cottonwood.crossing==mini(5,book.count()))
		game._process(game.east.duration)
		assert(game.cottonwood.crossing==book.count())
		assert(not game.moving and (game.flats!=null)==(book.count()==6))
		case_key(KEY_E,true)
		press("Orchard songbook")
		press("Cider Flats bridge")
		if book.count()==5: await capture("bridge-report")
		if key==4:
			press("Read field notes")
			assert(ui.field_index==3)
			press("Earlier entry")
			assert(ui.field_index==2)
			await capture("bridge-notes")
			press("Hear Russet")
			assert(game.porch_music.playing and game.porch_music.stream.data==book.score(2).data)
			game.porch_music.silence()
			press("Later entry")
			press("Hear Maiden Blush")
			assert(game.porch_music.stream.data==book.score(3).data)
			game.porch_music.silence()
			case_key(KEY_ESCAPE)
			assert(ui.page=="crossing")
		press("Visit the crossing")
		assert(game.focus==game.view_book.WORKS_FOCUS and game.view_book.valid(game.view_book.snapshot(game)))
		await capture("flats-crossing-%d"%book.count())
		if key==4:
			case_key(KEY_E,true)
			press("Orchard songbook")
			await capture("orchard-middle")
			press("Visit the orchard")
			await capture("orchard-crates")
	assert(book.order==[0,2,3,5,4,1])
	case_key(KEY_E,true)
	press("Orchard songbook")
	await capture("orchard-full")
	press("1    Winesap")
	await capture("orchard-letter")
	press("Hear phrase")
	var player = game.porch_music
	assert(player.playing and is_equal_approx(player.stream.get_length(),3.6))
	await create_timer(.08).timeout
	player.silence()
	press("Move to the end")
	assert(book.order==[2,3,5,4,1,0])
	press("Play tune")
	assert(player.playing and is_equal_approx(player.stream.get_length(),25.2))
	var mixed: PackedByteArray = player.stream.data
	var solo: PackedByteArray = book.score(2).data
	assert(mixed.slice(0,solo.size())==solo)
	await create_timer(.08).timeout
	press("Stop music")
	press("Harvest dance")
	assert(ui.page=="" and player.playing and game.dance.order==book.order)
	var dance = game.dance
	assert(dance.actors.size()==4 and dance.tune.data==mixed)
	await create_timer(.08).timeout
	game._process(.08)
	assert(dance.figure_index==2)
	for i in 7:
		dance.perform((i+.33)*3.6)
		assert(dance.active_mark==i)
		if render:
			for j in 6:
				var mark: Transform3D = dance.batches[0].get_instance_transform(dance.front+j)
				assert((mark.origin.y>0.)==(i==j))
		assert(dance.figure_index==(book.order[i] if i<6 else 6))
		if i==0: await capture("harvest-spin")
		if i==1: await capture("harvest-circle")
		if i==6: await capture("harvest-bow")
		if render:
			for actor in dance.actors:
				var face: Transform3D = dance.batches[dance.HEAD].get_instance_transform(actor[0])
				assert(absf(face.origin.x)<1.55 and absf(face.origin.z)<.56)
	if render:
		# Every figure must resolve to the same stance before the next one.
		dance.perform(0.)
		var stance := []
		for batch in dance.batches.values():
			for j in batch.instance_count: stance.append(batch.get_instance_transform(j))
		for i in range(1,8):
			dance.perform(i*3.6)
			var k := 0
			for batch in dance.batches.values():
				for j in batch.instance_count:
					if batch!=dance.batches[0] or j not in range(dance.front,dance.front+6):
						assert(batch.get_instance_transform(j).is_equal_approx(stance[k]))
					k += 1
	game.toggle_sound()
	game._process(.1)
	assert(not player.playing and not dance.tune)
	game.toggle_sound()
	case_key(KEY_E,true)
	press("Orchard songbook")
	press("Harvest dance")
	assert(game.dance and player.playing)
	game.reset_view()
	assert(not game.dance and not player.playing)
	case_key(KEY_E,true)
	press("Orchard songbook")
	press("Harvest order")
	assert(book.order==[0,2,3,5,4,1])
	press("1    Winesap")
	press("Visit this tree")
	await capture("orchard-tree")
	game.orchard_view()
	await capture("orchard-picking")
	ui.reserve(0,1)
	ui.reserve(1,1)
	ui.choose(2)
	case_key(KEY_E,true)
	await capture("orchard-ride")
	game.record_train = true
	press("Run with your harvest tune")
	game.record_train = false
	assert(game.east.active and game.east.harvest and player.playing)
	assert(player.stream.data==book.score().data)
	await create_timer(.08).timeout
	game.toggle_sound()
	game._process(game.east.duration+.1)
	assert(not game.moving and book.count()==6)
	game.toggle_sound()
	var flats = game.flats
	assert(flats and absf(flats.extension-32.)<.01 and absf(flats.duration-36.6)<.05)
	assert(absf(flats.rail.length-flats.route.get_baked_length())<.01)
	assert(absf(flats.local_offset(flats.rail.length,game.PARKED)-game.path.get_baked_length())<.01)
	var park: Transform3D = game.cars[0].transform
	assert(s.packing.dates.is_empty() and not flats.counter)
	case_key(KEY_HOME)
	check_overview()
	await capture("orchard-board")
	game.reset_view()
	for trip in [[0,1,"flats_goods"],[1,0,"flats"],[1,1,"flats_pair"]]:
		var freight: bool = trip[1]==1
		case_key(KEY_E,true)
		press("Packing house")
		for spot in ["Wagon doors","Loading dock"]:
			press(spot)
			var view = game.view_book.snapshot(game)
			assert(ui.page=="" and game.view_book.valid(view) and game.view_book.caption(view).begins_with(spot))
			if spot=="Wagon doors": assert((game.yaw> -1.)==(flats.stage>=2))
			case_key(KEY_E,true)
			press("Packing house")
		if not flats.stage:
			ui.open("orchard")
			press("Cider Flats bridge")
			press("Packing house")
			assert(ui.page=="packing")
			await capture("packing-request")
			press("Plan the train")
			assert(ui.page=="planner" and ui.planner.selected==trip[0]*3+trip[1])
			press("Book this trip")
			ui.choose(2)
			case_key(KEY_E,true)
		else:
			press("Cider Flats ticket")
			assert(ui.page=="job_ticket" and ui.branch_jobs.selected.train=="flats")
			case_key(KEY_ESCAPE)
			assert(ui.page=="packing" and not s.done)
			if flats.stage==1:
				ui.close()
				case_key(KEY_A)
				press("Town work")
				var jobs = ui.branch_jobs
				var index: int = jobs.ranked(s).find_custom(func(row): return row.train=="flats")
				assert(index>=0)
				for step in range(index/jobs.PER_PAGE): press("Next trains")
				await capture("flats-work")
				press("Cider Flats")
			else: press("Cider Flats ticket")
			assert(ui.branch_jobs.selected.key==trip[0]*3+trip[1])
			await capture("flats-ticket-%d"%flats.stage)
			press("Book both fares")
			press("Fill the tender")
			assert(s.done==7 and not game.moving)
		assert(s.manifest==[trip[0],trip[1]])
		if trip[0]==0:
			await capture("flats-book")
			press("Visit the water stop")
			assert(flats.distant.mesh.get_surface_count()==1 and flats.distant.mesh.get_faces().size()<=1500)
			var center: Vector3 = flats.tower.transform*flats.crane.TANK
			var depth: float = (game.camera.position-center).dot(game.camera.basis.z)-3.
			for pair in [[22.,true],[25.,true],[29.,false],[25.,false]]:
				flats.fit_tower(game.camera,depth*pair[0])
				assert(flats.wide==pair[1] and flats.distant.visible==pair[1] and flats.tower.visible!=pair[1])
			flats.fit_tower(game.camera,game.pixels_at_unit_depth)
			await capture("flats-view")
			case_key(KEY_E,true)
		var before: int = s.day
		var stage: int = flats.stage
		if not stage: press("Packing house")
		assert(s.packing.ready(s))
		game.record_train = true
		press("Via Cider Flats" if not stage else "Depart")
		game.record_train = false
		assert(s.packing.dates.back()==before and flats.stage==stage)
		assert(game.branch_line()==flats and flats.stand.west and s.day==before+1)
		var past := 0.
		for frame in 801:
			var d: float = flats.mileage(frame/800.)
			assert(d>=past-.001 and d-past<.4)
			past = d
		assert(player.stream.resource_path=="res://audio/%s.ogg"%trip[2])
		assert(player.playing and absf(player.stream.get_length()-36.6)<.02)
		await create_timer(.12).timeout
		player.silence()
		game._process(flats.refill+1.4)
		assert(flats.stage==stage+1 and flats.counter)
		flats.fit_tower(game.camera,1.)
		assert(not flats.wide and flats.tower.visible)
		var hatch: Vector3 = game.cars[1].transform*flats.crane.HATCH
		assert(hatch.distance_to(flats.tower.transform*flats.crane.landing)<.001)
		assert(flats.crane.flow==1. and game.loading[flats.car-2].landed<0.)
		if trip[0]==0: await capture("flats-water")
		case_key(KEY_A)
		var chart = ui.ride_map
		assert(chart.names==["Cider Flats","Cottonwood","Somewhere"] and chart.next==0)
		if trip[0]==0: await capture("flats-map")
		game._process(flats.arrival-flats.refill)
		assert(chart.next==1 and flats.crane.flow==0. and game.east.landing_light.visible)
		assert(game.cars[flats.car].slide_amount==1. and game.loading[flats.car-2].landed>0.)
		if trip[0]!=trip[1]: await capture("flats-goods" if freight else "flats-coach")
		game._process(flats.duration)
		assert(not game.moving and not game.east.active and not flats.active and not flats.stand.west)
		assert(game.cars[0].transform.is_equal_approx(park))
		case_key(KEY_E,true)
		press("Packing house")
		if stage==2: await capture("packing-stories")
		press("Day %d    /"%before)
		assert(ui.page=="packing_story" and ui.packing_index==stage)
		press("Hear ")
		assert(player.playing and player.stream.resource_path=="res://audio/%s.ogg"%trip[2])
		if stage==1: await capture("flats-song")
		press("Stop music")
		assert(not player.playing and not s.done)
		case_key(KEY_ESCAPE)
		assert(ui.page=="packing")
		press("Visit the counter")
		await capture("packing-%d"%flats.stage)
		var ticket := "user://packing-%d.cfg"%OS.get_process_id()
		assert(s.save_game(ticket,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(ticket)==1 and copy.packing.dates==s.packing.dates)
		if stage==0:
			assert(copy.book_pair(1,0) and copy.serve(2) and copy.packing.ready(copy))
			assert(copy.dispatch(false,true) and copy.packing.dates==s.packing.dates)
			assert(copy.book_pair(1,1) and copy.serve(2) and not copy.packing.ready(copy))
			assert(copy.dispatch(false,true,false,true) and copy.packing.dates==s.packing.dates)
		DirAccess.remove_absolute(ticket)
		game.reset_view()
	assert(flats.stage==3 and not s.packing.ready(s))
	for bad in [[1],[s.day],[s.packing.dates[0],s.packing.dates[0]],["day"]]:
		var check = preload("res://packing_house.gd").new()
		check.restore(s,bad)
		assert(check.dates.is_empty())
	game.counter_view_flats()
	var slot = game.view_book.snapshot(game)
	assert(game.view_book.valid(slot) and game.view_book.caption(slot).begins_with("Cider Flats"))
	case_key(KEY_E,true)
	press("Packing house")
	press("Three tin cups")
	var cups = ui.cups
	var spoon = flats.spoon
	var boxes = flats.counter.batches
	assert(ui.page=="cups" and not ui.controls.visible)
	for i in 3:
		cups.advance(.4501)
		assert(cups.last==i and cups.voices[i].playing)
		var tip = boxes[2].get_instance_transform(spoon.bowl).origin
		if render: assert(tip.distance_to(Vector3(.02+.27*i,.855,.326))<.002)
		if i==0: await capture("cups-call")
	case_key(KEY_M)
	assert(game.muted and not cups.voices[2].playing)
	case_key(KEY_L)
	assert(cups.cursor==0)
	for i in 3:
		cups.advance(3.)
		assert(cups.sequence=="" and cups.lesson==i)
		if i==0:
			case_key(KEY_3)
			assert(cups.answer==0 and not cups.voices[2].playing)
			case_key(KEY_M)
		for note in cups.CALLS[i]:
			if i==2:
				var tap := InputEventMouseButton.new()
				tap.button_index = MOUSE_BUTTON_LEFT
				tap.pressed = true
				var center := Vector3(.02+.27*(int(note)-1),.754,.4)
				tap.position = game.camera.unproject_position(flats.counter.global_position+center)
				game._unhandled_input(tap)
			else: case_key(KEY_1+int(note)-1)
			if i==1 and cups.answer==2: await capture("cups-answer")
		assert(s.packing.verses==i+1)
		if i==0:
			case_key(KEY_ESCAPE)
			assert(ui.page=="packing" and ui.controls.visible and game.focus==slot[1])
			press("Three tin cups")
			cups = ui.cups
	assert(cups.song.playing and absf(cups.song.stream.get_length()-12.)<.02)
	var ticket_path := "user://cups-%d.cfg"%OS.get_process_id()
	assert(s.save_game(ticket_path,1)==OK)
	var restored = preload("res://service.gd").new()
	assert(restored.try_restore(ticket_path)==1 and restored.packing.verses==3)
	DirAccess.remove_absolute(ticket_path)
	case_key(KEY_M)
	assert(not cups.song.playing)
	cups.advance(12.)
	case_key(KEY_M)
	case_key(KEY_2)
	assert(cups.voices[1].playing and cups.sequence.is_empty())
	case_key(KEY_L)
	assert(cups.song.playing)
	case_key(KEY_ESCAPE)
	assert(ui.cups==null and ui.page=="packing" and not cups.song.playing)
	assert(boxes[1].get_instance_transform(spoon.sleeve).is_equal_approx(spoon.home[0]))
	case_key(KEY_ESCAPE)
	assert(ui.page=="east")
	ui.close()
	await create_timer(.25).timeout

	# Two orchard varieties share a route. Carry just the requested one.
	s.celebrated = true
	s.register.leaves[3] = 6
	s.register.pips = [7,8]
	s.album.selected = -1
	game.refresh()
	ui.open("pips")
	press("Keeper’s basket")
	press("Ask for Winesap")
	press("Ask for Russet")
	press("Cancel Russet")
	assert(s.basket.request==-1)
	var dance_order: Array = book.order.duplicate()
	for i in [3,2]:
		press("Ask for "+book.FRUIT[i])
		assert(s.basket.request==i)
		if i==3: await capture("basket-request")
		press("Preview")
		assert(ui.planner.selected==4 and "Bring "+book.FRUIT[i] in ui.planner.notes.text)
		press("Book this trip")
		if s.done!=7: ui.choose(2)
		ui.open("basket")
		press("Run east")
		assert(game.east.active and s.basket.request==-1 and s.basket.fruit.back()==i)
		game._process(game.east.duration+.1)
		assert(game.scenery.pips.packed_fruit==s.basket.fruit)
		ui.open("basket")
	assert(s.basket.fruit==[3,2] and book.order==dance_order)
	press("Play basket tune")
	var answer: AudioStreamWAV = load("res://audio/basket.wav")
	assert(answer.format==AudioStreamWAV.FORMAT_16_BITS and answer.stereo and answer.mix_rate==player.stream.mix_rate)
	assert(player.playing and player.stream.data==book.score(3).data+book.score(2).data+answer.data)
	assert(is_equal_approx(player.stream.get_length(),10.8))
	press("Stop music")
	press("1    Maiden Blush")
	assert(ui.page=="basket_note" and ui.tree_index==3)
	case_key(KEY_ESCAPE)
	assert(ui.page=="basket")
	await capture("basket-tune")
	press("Visit basket")
	assert(game.garden_contact.y==1. and game.garden_contact.z==1.)
	await capture("keeper-apples")
	game.distance = 32.
	game.update_view()
	assert(game.garden_contact==Vector3.ZERO)

func check_departures():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	assert(not ui.routes_button.visible)
	s.level = 1
	s.day = 5
	s.stamps = [1,2,1]
	s.funds = 42
	s.charter.held = [0,2,1]
	game.build_shop(1)
	game.refresh()
	ui.reserve(0,1)
	ui.reserve(1,2)
	case_key(KEY_4,true)
	assert(ui.page=="" and not game.moving and not ui.routes_button.visible)
	ui.choose(2)
	assert(ui.routes_button.visible)
	s.album.selected = 0
	ui.update()
	assert(not ui.routes_button.visible)
	case_key(KEY_4,true)
	assert(not game.moving and ui.page=="")
	s.album.selected = -1
	ui.update()
	await capture("route-choice")
	case_key(KEY_4,true)
	assert(ui.page=="departures" and root.gui_get_focus_owner().text=="Local")
	assert(ui.branch_jobs.stops(s,false).keys()==["local","bend","east"])
	var first_board = root.gui_get_focus_owner().get_parent().get_parent().get_parent()
	assert(first_board.get_script()==ui.DepartureMap and first_board.selected=="local")
	assert(first_board.links.size()==3 and first_board.routes.local==first_board.routes.bend)
	first_board.links[1].grab_focus()
	assert(first_board.selected=="bend" and first_board.schedule.bend[0][2]=="Freight")
	await capture("departures")
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and s.done==7 and s.manifest==[1,2] and s.funds==42)
	ui.routes_button.pressed.emit()
	var fare: int = s.quote()
	press("Schoolhouse Run")
	assert(game.moving and game.east.active and not ui.routes_button.visible)
	assert(s.day==6 and s.funds==42+fare and s.stamps==[1,3,2])
	game._process(30.)
	assert(not game.moving)
	s.day = 40
	s.level = 4
	s.celebrated = true
	s.stamps = [3,3,3]
	s.bluff_street.dates = [3,4,5,6,7]
	s.orchard.dates = [30,31,32,32,33,34]
	for i in 10:
		s.parcels.ledger.append([i/2,8+2*i,9+2*i,1+i%2])
	game.build_shop(4)
	game.refresh()
	ui.reserve(0,1)
	ui.reserve(1,2)
	ui.choose(2)
	assert(ui.branch_jobs.stops(s,true).keys()==["local","bend","east","halt","flyer","flats"])
	case_key(KEY_4,true)
	var rows := {}
	for offer in ui.branch_jobs.ranked(s,ui.branch_jobs.stops(s,true)): rows[offer.train] = offer.items
	assert(rows.flyer.has("Send the seed tins") and rows.halt.has("Build the tin roof"))
	assert(not rows.has("local"))
	if render: assert(root.get_visible_rect().encloses(ui.routes_button.get_global_rect()))
	var full_board = root.gui_get_focus_owner().get_parent().get_parent().get_parent()
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(2,1)
	full_board.links[4].gui_input.emit(motion)
	assert(full_board.selected=="flyer" and root.gui_get_focus_owner()==full_board.links[4])
	assert(full_board.schedule.flyer[0][2]=="Freight" and full_board.schedule.flyer[1][2]=="Coach")
	assert(not game.flyer and not game.moving and s.manifest==[1,2])
	await capture("departures-full")
	press("Keep my tickets")
	ui.reserve(1,0)
	assert(ui.branch_jobs.stops(s,true).keys()==["local","west","east","flats","limited"])
	ui.reserve(0,2)
	assert(ui.branch_jobs.stops(s,true).keys()==["local","bend","west","canyon"])
	case_key(KEY_4,true)
	press("Canyon Mail")
	assert(game.moving and game.canyon.active and s.day==41)
	game._process(32.)
	ui.reserve(0,2)
	ui.reserve(1,0)
	ui.choose(2)
	case_key(KEY_4)
	assert(game.moving and not game.branch_line() and s.day==42)

	game._process(15.)
	assert(s.register.punches=={"east":5,"canyon":40,"local":41})
	case_key(KEY_G)
	ui.logbook.days[1].grab_focus()
	assert("Canyon Mail" in ui.logbook.title.text)
	await capture("log-canyon")
	press("Conductor’s pass")
	assert(ui.pass_book.selected==5 and "whistle" in ui.pass_book.note.text)
	await capture("pass-start")
	press("Inspect the paper pass")
	var counter = game.scenery.counter
	assert(ui.page=="" and ui.guide.at_pass() and ui.guide.selected==5)
	assert(counter.punched==37 and counter.mesh.get_surface_count()==1)
	var punched: Mesh = counter.mesh
	game.refresh()
	assert(counter.mesh==punched and not counter.cast_shadow)
	await capture("paper-pass")
	case_key(KEY_U)
	assert(not counter.reverse)
	var player = game.porch_music
	case_key(KEY_SPACE)
	assert(counter.song and player.playing and counter.song.order==[2,5,0,9])
	assert(is_equal_approx(player.stream.get_length(),8.))
	case_key(KEY_SPACE)
	assert(not counter.song and not player.playing)
	player.level = 0
	case_key(KEY_SPACE)
	assert(not counter.song)
	player.level = 1
	for i in 9: assert(ui.guide.slot(ui.guide.hook(i))==i)
	case_key(KEY_DOWN)
	assert(ui.guide.selected==8)
	case_key(KEY_ENTER)
	assert(ui.page=="route_pass" and ui.pass_book.selected==8)
	case_key(KEY_ESCAPE)
	assert(ui.page=="" and ui.guide.visible)
	game.zoom_by(.6)
	game.orbit(Vector2(30,-9))
	game.update_view()
	for i in 9: assert(ui.guide.slot(ui.guide.hook(i))==i)
	var saved: Array = game.view_book.snapshot(game)
	assert(game.view_book.valid(saved) and game.view_book.caption(saved).begins_with("Conductor’s pass"))
	click_hook(4)
	assert(ui.pass_book.selected==4)
	press("Back to the counter")
	case_key(KEY_P,true)
	assert(ui.guide.at_counter() and ui.guide.slot(ui.guide.hook(3))==3)
	await capture("pass-sill")
	click_hook(3)
	assert(ui.guide.at_pass())
	case_key(KEY_G)
	ui.logbook.days[1].grab_focus()
	press("Conductor’s pass")
	case_key(KEY_ESCAPE)
	assert(ui.logbook.chosen==1 and root.gui_get_focus_owner()==ui.logbook.route_pass)
	for train in ["bend","west","limited","flyer","halt","flats"]:
		press("Conductor’s pass")
		var i: int = s.register.LINES.find(train)
		ui.pass_book.cells[i].grab_focus()
		var k: int = ui.pass_book.key
		assert(k>=0)
		press("Preview tickets")
		assert(ui.page=="planner" and ui.planner.selected==k and s.manifest==[-1,-1])
		press("Book this trip")
		ui.choose(2)
		case_key(KEY_4,true)
		press(ui.branch_jobs.TRAINS[train])
		assert(s.register.entries[0].train==train and s.register.punches[train]==s.day-1)
		game._process(45.)
		assert(not game.moving)
		case_key(KEY_G)
	assert(s.register.entries.size()==7 and s.register.punches.size()==9)
	press("Conductor’s pass")
	assert(ui.pass_book.selected==8 and s.register.punches.east==5)
	await capture("pass-full")
	press("Play Nine Little Windows")
	var song = counter.song
	assert(song and player.stream==song.tune and player.playing and ui.guide.at_pass())
	assert(song.order==[2,5,0,1,3,4,6,7,8,9] and is_equal_approx(song.tune.get_length(),20.))
	var source: AudioStreamWAV = load("res://audio/windows.wav")
	assert(source.format==AudioStreamWAV.FORMAT_16_BITS and source.stereo and source.mix_rate==24000)
	var pcm := source.data
	var performed: PackedByteArray = song.tune.data
	var stride := pcm.size()/10
	for bar in 10:
		var index: int = song.order[bar]
		assert(performed.slice(bar*stride,(bar+1)*stride)==pcm.slice(index*stride,(index+1)*stride))
		assert(song.light(2.*bar+(.68 if bar==9 else .51)).is_equal_approx(Vector2(index,1.)))
	assert(song.light(20.)==Vector2.ZERO)
	game.evening = 1.
	game.lighting()
	for t in [2.52,18.68]:
		counter.paint.set_shader_parameter("music",song.light(t))
		ui.guide.queue_redraw()
		await capture("window-canyon" if t<3 else "window-chord")
	case_key(KEY_M)
	game._process(.01)
	assert(game.muted and not player.playing and not counter.song and counter.paint.get_shader_parameter("music")==Vector2.ZERO)
	case_key(KEY_M)
	case_key(KEY_SPACE)
	assert(player.playing)
	game.counter_view()
	game._process(.01)
	assert(not counter.song and not player.playing)
	game.pass_view(8)
	assert(counter.punched==511)
	ui.controls.hide()
	game.zoom_by(.8)
	game.update_view()
	await capture("paper-complete")
	ui.controls.show()
	game.update_view()
	var full_mesh: Mesh = counter.mesh
	case_key(KEY_U)
	assert(counter.reverse and not counter.returned and counter.mesh==full_mesh)
	assert(counter.face_slot(8)==6)
	case_key(KEY_SPACE)
	assert(not counter.song)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==7)
	case_key(KEY_UP)
	assert(ui.guide.selected==4)
	await capture("pass-blank-back")
	case_key(KEY_U)
	assert(not counter.reverse)
	var path := "user://route_pass_test.cfg"
	assert(s.save_game(path,0)==OK)
	var loaded = preload("res://service.gd").new()
	assert(loaded.restore(path)==0 and loaded.register.punches==s.register.punches)
	assert(loaded.register.entries==s.register.entries)

	assert(loaded.register.crossings.is_empty())
	var home := ["flats","halt","flyer","limited","west","bend","local","canyon","east"]
	game.reset_view()
	game.evening = 0.
	game.lighting()
	game.update_view()
	for leg in 10:
		var train: String = home[maxi(0,leg-1)]
		assert(s.register.homeward()==train)
		case_key(KEY_G)
		press("Conductor’s pass")
		press("Turn over")
		var pass_page = ui.pass_book
		assert(pass_page.back and root.gui_get_focus_owner()==pass_page.cells[s.register.LINES.find(train)])
		if leg==0:
			await capture("second-start")
			pass_page.cells[0].grab_focus()
			assert("Next up is Cider Flats" in pass_page.note.text)
			train = "local"
		if leg==5:
			await capture("second-half")
			press("Inspect the paper pass")
			assert(counter.reverse and counter.returned==464 and counter.mesh==full_mesh)
			assert(ui.guide.selected==3)
			for i in 9: assert(ui.guide.slot(ui.guide.hook(i))==i)
			await capture("pass-four")
			case_key(KEY_SPACE)
			assert(counter.song.order==[8,7,6,4,9])
			counter.paint.set_shader_parameter("music",counter.song.light(8.7))
			ui.guide.queue_redraw()
			await capture("pass-four-light")
			case_key(KEY_U)
			assert(not counter.song and not counter.reverse)
			case_key(KEY_U)
			click_hook(3)
			pass_page = ui.pass_book
			assert(pass_page.back and pass_page.selected==3)
			press("First journeys")
			assert(not pass_page.back and "footprints" in pass_page.note.text)
			press("Turn over")
		var k: int = pass_page.key
		assert(k>=0)
		press("Preview tickets")
		assert(ui.planner.selected==k)
		press("Book this trip")
		if s.done!=7: ui.choose(2)
		case_key(KEY_4,true)
		var board = root.gui_get_focus_owner().get_parent().get_parent().get_parent()
		for button in board.links:
			if button.text==ui.branch_jobs.TRAINS[train]: button.grab_focus()
		assert(board.selected==train)
		assert((board.history[train]=="Next return stamp")==(leg>0))
		var stops: Array = board.schedule[train]
		if leg==1: await capture("second-board")
		if train=="limited":
			var samples := 0
			var vertices := 0
			for curve in board.tracks:
				var points: PackedVector2Array = board.tracks[curve]
				samples += curve.get_baked_points().size()
				vertices += points.size()
				for p in curve.get_baked_points():
					var at: Vector2 = board.project(p)
					var near := false
					for i in range(1,points.size()):
						if at.distance_to(Geometry2D.get_closest_point_to_segment(at,points[i-1],points[i]))<.301:
							near = true
							break
					assert(near)
			assert(vertices<samples/5)
			await capture("limited-board")
		if train=="canyon": await capture("mail-board")
		press(ui.branch_jobs.TRAINS[train])
		if train=="local":
			assert(stops.size()==1 and is_equal_approx(stops[0][3],14.))
		else:
			ui.ride_map.open()
			assert(ui.ride_map.names.size()==stops.size())
			var count: int = game.branch_line().route.get_baked_points().size()
			assert(ui.ride_map.points.size()<count/3)
			print("Trip map ",train," ",count," -> ",ui.ride_map.points.size())
			for n in stops.size():
				assert(stops[n][1]==ui.ride_map.names[n])
				assert(absf(stops[n][3]-ui.ride_map.times[n])<.05,"%s %s %s"%[train,stops,ui.ride_map.times])
			ui.ride_map.hide()
		assert(s.register.crossings.size()==leg and s.register.entries[0].train==train)
		if leg:
			assert(s.register.crossings[-1]==s.day-1)
			assert(s.register.entries[0].notes.any(func(line): return "Second crossings" in line))
		if leg in [4,9]:
			assert(s.save_game(path,0)==OK and loaded.restore(path)==0)
			assert(loaded.register.crossings==s.register.crossings and loaded.register.homeward()==s.register.homeward())
			assert(loaded.register.entries==s.register.entries)
		if leg>0: await check_tour(train)
		game._process(45.)
		assert(not ui.ride_map.touring and not ui.ride_map.visible)
	assert(s.register.homeward()=="")
	case_key(KEY_G)
	press("Conductor’s pass")
	press("Turn over")
	for i in 9:
		ui.pass_book.cells[i].grab_focus()
		assert(ui.pass_book.AGAIN[s.register.LINES[i]] in ui.pass_book.note.text)
	ui.pass_book.cells[5].grab_focus()
	await capture("second-home")
	press("Play the return journey")
	assert(counter.song.order==[8,7,6,4,3,1,0,5,2,9])
	assert(counter.reverse and counter.returned==511 and counter.mesh==full_mesh)
	# Headless play skips every rendered frame between starting the new
	# WAV and freeing the station. Let the dummy mixer handle both edges.
	await create_timer(.15).timeout
	case_key(KEY_SPACE)
	assert(not player.playing)
	await create_timer(.15).timeout
	ui.controls.hide()
	game.zoom_by(.8)
	game.update_view()
	await capture("pass-nine")
	ui.controls.show()
	game.update_view()
	for i in 9:
		click_hook(i)
		assert(ui.pass_book.back and ui.pass_book.selected==i and ui.pass_book.AGAIN[s.register.LINES[i]] in ui.pass_book.note.text)
		case_key(KEY_ESCAPE)
		assert(ui.page=="" and counter.reverse)
	for corrupt in [null,{},[47],[48,48],[48,49,"50"],[48,58],[48,false]]:
		loaded.register.restore_crossings(corrupt,58)
		assert(loaded.register.crossings.size()<=2)
		if corrupt is Array and corrupt.size()>1:
			assert(loaded.register.crossings.size()==(2 if corrupt[1] is int and corrupt[1]==49 else 1))
		else: assert(loaded.register.crossings.is_empty())
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func check_charter_lines():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.level = 1
	s.day = 4
	s.funds = 60
	s.stamps = [1,1,0]
	s.charter.held = [0,1,2]
	game.refresh()
	ui.preview_route(7)
	var inset = ui.planner.inset
	assert(inset.routes==[inset.PLANNED,inset.NEW,inset.NEW])
	await capture("charter-lines")
	case_key(KEY_T)
	ui.planner.cells[0].grab_focus()
	inset = ui.planner.inset
	assert(inset.two_days and inset.routes==[inset.PLANNED,inset.NEW,inset.NEW])
	case_key(KEY_B)
	inset = ui.planner.inset
	assert(inset.routes==[inset.NEW,inset.NEW,inset.NEW] and inset.captions[0]=="Freight only")
	await capture("charter-store")
	case_key(KEY_B)
	assert(ui.planner.inset.routes[0]==inset.PLANNED)
	case_key(KEY_ESCAPE)
	ui.planner.cells[0].grab_focus()
	assert(not ui.planner.inset.two_days and ui.planner.inset.routes==[0,0,0])
	assert(s.funds==60 and s.level==1 and s.stamps==[1,1,0] and s.charter.held==[0,1,2])
	assert(s.penciled.is_empty() and s.manifest==[-1,-1])

func check_bend():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	assert(not game.bend_stop)
	for ride in [[2,0,0,1],[0,2,1,0],[0,2,1,2],[2,1,2,0],[2,1,2,1],[1,2,3,0]]:
		ui.reserve(0,ride[0])
		ui.reserve(1,ride[1])
		ui.choose(2)
		var line = game.bend_stop
		var quote: int = s.quote()
		var funds: int = s.funds
		if not line or not line.stage:
			ui.choose(3)
			game._process(14.1)
		else:
			var prior: int = line.stage
			assert(game.Bend.eligible(s))
			s.album.selected = 0
			assert(not game.Bend.eligible(s))
			s.album.selected = -1
			case_key(KEY_B,true)
			if ride[3]==2: await capture("silver-ticket")
			game.record_train = true
			press("Stop at Silver Bend")
			game.record_train = false
			assert(game.porch_music.playing)
			if ride[2]==3:
				assert(game.porch_music.stream.resource_path==game.porch_music.CLINIC)
			else: assert(game.porch_music.stream==game.porch_music.BEND)
			# The simulated stop skips 17 seconds in a few milliseconds. Let
			# the audio thread mix the departure before the next train.
			await create_timer(.15).timeout
			assert(game.moving and game.branch_line()==line and line.stage==prior)
			game._process(line.arrival+.15)
			assert(line.stage==ride[2] and line.car==(3 if ride[1]==2 else 2))
			assert(game.cars[line.car].position.distance_to(line.STOP)<.01)
			assert(ui.actions[3].text.begins_with("Silver Bend"))
			case_key(KEY_A)
			assert(ui.ride_map.visible and ui.ride_map.names==["Silver Bend","Somewhere"])
			case_key(KEY_A)
			if ride[2]==2 and not ride[3]: await capture("silver-stop")
			var seq = game.loading[line.car-2]
			assert(seq.group.visible and seq.landed>0. and seq.car.outer_amount>0.)
			var kind := "freight" if line.car==3 else "party"
			var sample: bool = ride[2]==2 and not ride[3] or ride[2]==3
			game._process(.82)
			assert(seq.car.outer_amount==1. and line.lift.height==line.lift.LOW)
			assert(line.lift.span==0. and seq.car.slide_amount==0.)
			if render:
				for index in seq.car.outer_panel:
					var panel: Transform3D = seq.car.outer_panel[index]
					assert(seq.car.boxes.get_instance_transform(index).origin.x>panel.origin.x+.6)
			if sample: await capture("lift-"+kind+"-door")
			game._process(.93)
			if sample:
				await capture("lift-"+kind+"-deck")
				case_key(KEY_A)
				ui.ride_map.platform.pressed.emit()
				assert(not game.follow and game.focus==ui.ride_map.LIFT)
				assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Silver Bend lift"))
				await capture("trip-lift-"+kind)
				ui.ride_map.engine.pressed.emit()
				case_key(KEY_A)
			game._process(.91)
			assert(seq.car.outer_amount==0. and line.lift.height>1. and line.lift.height<2.)
			if sample: await capture("lift-"+kind+"-climb")
			game._process(.73)
			assert(line.lift.height==line.lift.HIGH and line.lift.span==1.)
			if sample: await capture("lift-"+kind+"-top")
			game._process(1.52)
			if sample: await capture("lift-"+kind+"-square")
			game._process(17.)
			assert(not game.moving and not game.branch_line())
			game.porch_music.silence()
			game.silence_train()
			await create_timer(.25).timeout
			assert(seq.landed<0. and line.lift.span==0. and line.lift.height==line.lift.LOW and not game.cargo.docked)
		assert(s.funds==funds+quote)
		line = game.bend_stop
		assert(line.stage==ride[2] and line.waiting==ride[3])
		case_key(KEY_V)
		press("Silver Bend")
		press("Visit the square")
		assert(game.focus.z< -11. and game.view_book.valid(game.view_book.snapshot(game)))
		await capture("silver-%d-%d"%[ride[2],ride[3]])
		if line.town.fountain:
			case_key(KEY_B,true)
			game.ambience.mix_at(0.,true)
			press("Visit the fountain")
			var water = game.ambience.fountain
			assert(water.stream.loop and water.playing==(line.stage>=2))
			game.ambience.spring_at(line.stage,Vector3.ZERO)
			assert(not water.playing)
			game.ambience.spring_at(line.stage,game.camera.position)
			assert(water.playing==(line.stage>=2))
			game.ambience.mix_at(0.,false)
			assert(not water.playing)
			assert(ui.page=="" and game.view_book.valid(game.view_book.snapshot(game)))
			assert(game.focus.distance_to(line.town.fountain.position)<1.)
			if ride[2]==1: await capture("fountain-pipes")
			elif ride[2]==2 and not ride[3]: await capture("fountain-water")
		var slot := "user://bend-%d.cfg"%OS.get_process_id()
		assert(s.save_game(slot,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(slot)==1)
		DirAccess.remove_absolute(slot)
		var square = line.town
		line.settle(copy,0.)
		assert(line.town==square and line.stage==ride[2] and line.waiting==ride[3])
	game.whole_line()
	await capture("silver-layout")
	assert(game.Bend.quiet_train(s,2,2) and not game.Bend.quiet_train(s,1,2))
	case_key(KEY_B,true)
	press("Window Light at the clinic")
	assert(game.focus==game.view_book.CLINIC_FOCUS and game.view_book.valid(game.view_book.snapshot(game)))
	assert(game.porch_music.playing and game.porch_music.stream.resource_path==game.porch_music.CLINIC)
	assert(absf(game.porch_music.stream.get_length()-17.)<.01)
	game.bend_stop.sync(game)
	assert(not game.bend_stop.performing)
	await capture("clinic-light")
	case_key(KEY_B,true)
	press("Watch The Fountain Steps")
	var steps = game.bend_stop
	assert(ui.page=="" and game.porch_music.playing and game.porch_music.stream==game.porch_music.BEND)
	assert(game.view_book.valid(game.view_book.snapshot(game)))
	assert(absf(game.porch_music.stream.get_length()-17.)<.01)
	steps.sync(game)
	assert(steps.performing)
	for sample in [[1.,2,"steps-call"],[7.5,0,"steps-bell"],[8.29,0,""],[10.4,5,"steps-reply"],[15.4,7,"steps-trio"]]:
		steps.phrase(sample[0])
		for i in 3:
			assert((steps.town.angles[i]<0.)==bool(sample[1]&(1<<i)))
		if sample[2]!="": await capture(sample[2])
	case_key(KEY_B,true)
	press("Stop music")
	steps.sync(game)
	assert(not steps.performing and steps.town.angles==[0.,0.,0.])
	press("Watch The Fountain Steps")
	steps.sync(game)
	case_key(KEY_B,true)
	press("Lead the band")
	var band = game.conductor
	assert(band and ui.page=="conduct" and game.porch_music.playing and not steps.performing)
	await create_timer(.22).timeout
	assert(game.porch_music.get_playback_position()>0.)
	case_key(KEY_3)
	band.cue(.5)
	var square = game.bend_stop.town
	assert(not game.scenery.visible and not game.bend_stop.lift.visible)
	assert(game.sun.directional_shadow_max_distance<=12 and square.inlays.size()==8)
	await capture("echo-call")
	band.cue(2.)
	case_key(KEY_1)
	assert(band.score.get_sync_stream_volume(3)==-3. and band.parts.slice(0,2)==[2,0])
	await capture("echo-answer")
	for j in range(1,8):
		band.cue(3.*j+1.8)
		assert(band.score.get_sync_stream_volume(band.parts[j]+1)==-3.)
	case_key(KEY_L)
	game.advance_light(3.)
	assert(game.sunset and square.lantern.visible and is_equal_approx(square.lantern.light_energy,1.26))
	await capture("echo-dusk")
	band.light.pressed.emit()
	game.advance_light(3.)
	assert(not game.sunset and square.lantern.visible and is_equal_approx(square.lantern.light_energy,.59))
	assert(square.lantern.distance_fade_enabled and not square.lantern.shadow_enabled)
	game.porch_music.silence()
	game._process(.1)
	assert(band.done and s.concert==band.parts)
	await capture("echo-finale")
	var saved := "user://cornet-%d.cfg"%OS.get_process_id()
	assert(s.save_game(saved,1)==OK)
	var restored = preload("res://service.gd").new()
	assert(restored.try_restore(saved)==1 and restored.concert==band.parts)
	DirAccess.remove_absolute(saved)
	case_key(KEY_1)
	await create_timer(.2).timeout
	assert(not band.done and game.porch_music.playing and band.parts==s.concert)
	case_key(KEY_2)
	case_key(KEY_ESCAPE)
	assert(game.scenery.visible and game.bend_stop.lift.visible and game.focus==game.BEND_CENTER)
	assert(game.shadow_range==game.ShadowRange.TOWN and game.sun.directional_shadow_max_distance==30)
	if render:
		for i in 8:
			var expected: Transform3D = square.inlays[i][1]
			expected.origin.y += (s.concert[i]-1)*.034
			var actual: Transform3D = square.batches[5].get_instance_transform(square.inlays[i][0])
			assert(actual.is_equal_approx(expected))
	assert(not game.conductor and not game.porch_music.playing and ui.page=="bend" and s.concert[0]==2)
	press("Guest musicians")
	await capture("guest-trains")
	press("Band to Red Bluff")
	assert(ui.page=="planner" and ui.planner.selected==2)
	press("Book this trip")
	assert(s.manifest==[0,2])
	for key in [2,7,5,6]:
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		game.refresh()
		case_key(KEY_B,true)
		press("Guest musicians")
		if key==2:
			press("Band to Red Bluff")
			assert(ui.page=="guest_ticket")
			await capture("guest-letter")
			press("Preview the other train")
			assert(ui.planner.selected==6)
		if key==5:
			press("Lead the band")
			assert(game.conductor.tracks==[-1,4] and game.bend_stop.town.visitors==[-1,3])
			case_key(KEY_4)
			case_key(KEY_5)
			assert(game.conductor.playing==[true,false])
			await create_timer(.22).timeout
			case_key(KEY_ESCAPE)
		if key!=6: ui.close()
	await capture("guest-complete")
	press("Lead the band")
	band = game.conductor
	assert(band.score.stream_count==6 and band.tracks==[4,5])
	for i in [4,5]: assert(is_equal_approx(band.score.get_sync_stream(i).get_length(),24.))
	await create_timer(.25).timeout
	case_key(KEY_4)
	assert(band.score.get_sync_stream_volume(4)==-100. and band.score.get_sync_stream_volume(5)==-12.)
	assert(game.bend_stop.town.visitors==[3,4] and game.bend_stop.town.angles[3]>.9)
	band.guests[0].pressed.emit()
	assert(band.score.get_sync_stream_volume(4)==-10.)
	band.cue(14.)
	await capture("guest-ensemble")
	case_key(KEY_ESCAPE)
	game.toggle_sound()
	await create_timer(.25).timeout

func check_limited():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 10
	s.level = 2
	s.stamps = [3,3,3]
	s.funds = 200
	game.build_shop(2)
	game.refresh()
	var stock := []
	for car in game.cars: stock.append(car.transform)
	for p in [1,0]:
		if p==0:
			game.act(4)
			assert(s.level==3)
		ui.reserve(0,p)
		ui.reserve(1,1-p)
		assert(not game.Through.eligible(s))
		ui.choose(2)
		s.album.selected = 0
		assert(not game.Through.eligible(s))
		s.album.selected = -1
		assert(game.Through.eligible(s))
		if p==1: case_key(KEY_6)
		else: case_key(KEY_E,true)
		press("Valley Limited")
		assert(ui.page=="limited")
		press("Music of the Limited")
		assert(ui.page=="limited_music")
		assert(not game.Through.collected(s.little.dates,0))
		assert(game.Through.collected(s.little.dates,1)==(p==0))
		assert(not game.Through.collected(s.little.dates,2))
		if not p:
			press("The Valley Limited")
			assert(game.porch_music.playing)
			press("Stop music")
			assert(not game.porch_music.playing)
		case_key(KEY_ESCAPE)
		assert(ui.page=="limited")
		await capture("limited-ticket-%d"%p)
		var funds: int = s.funds+s.quote()
		var day: int = s.day
		game.record_train = true
		press("Run through")
		game.record_train = false
		var line = game.through
		assert(line and game.branch_line()==line and line.active and game.moving and game.follow)
		assert(s.day==day+1 and s.funds==funds and s.register.entries[0].day==day)
		assert("Valley Limited" in s.register.entries[0].notes[0])
		assert(s.orchard.dates[1-p]==day and s.bluff_street.dates[1 if p else 3]==day)
		assert(absf(line.duration-39.)<.1 and line.route.get_baked_length()>148.)
		assert(absf(line.rail.length-line.route.get_baked_length())<.002)
		assert(line.west.car==2+p and line.east.car==3-p)
		assert(game.porch_music.playing and game.porch_music.stream.resource_path==("res://audio/limited.ogg" if p else "res://audio/brass_wire.ogg"))
		await create_timer(.18).timeout
		game.porch_music.silence()
		var last := 0.
		var mileage := 0.
		for j in range(1,781):
			var d: float = line.mileage(j/780.)
			var local: float = line.local_offset(d,game.PARKED)
			assert(d>=mileage-.0001 and d-mileage<.36 and local>=last-.001 and local-last<.36)
			mileage = d
			last = local
		assert(absf(last-game.path.get_baked_length())<.002)
		for point in line.rail.positions:
			var ground: Vector3 = point-Vector3.UP*.18
			assert(line.route.get_closest_point(ground).distance_to(ground)<.02)
		game._process(line.arrival+1.3)
		var first = game.loading[p]
		var next = game.loading[1-p]
		assert(first.group.visible and first.car.slide_amount==1. and next.landed<0.)
		assert(absf(first.car.position.x+23.7)<.03 and ui.actions[3].text.begins_with("Red Bluff"))
		assert(not game.bluff.shops.visible)
		await capture("limited-west-%d"%p)
		case_key(KEY_A)
		var chart = ui.ride_map
		assert(chart.visible and ui.page=="" and chart.names==["Red Bluff","Cottonwood","Somewhere"])
		assert(chart.heading.text=="At Red Bluff" and chart.loads[0]==("Freight" if p else "Passengers"))
		assert(chart.pin.distance_to(chart.project(game.cars[0].position))<.01)
		assert(chart.stops[0].distance_to(chart.project(first.car.position))<.1)
		chart.platform.pressed.emit()
		assert(not game.follow and game.focus==chart.WEST and game.bluff.open)
		await capture("trip-west" if p else "trip-west-party")
		game.pan(Vector2(24,0))
		game.zoom_by(.55)
		game.update_view()
		assert(game.bluff.open and game.distance<4.1)
		game.zoom_by(4.)
		game.update_view()
		assert(not game.bluff.open)
		chart.platform.pressed.emit()
		chart.engine.pressed.emit()
		assert(game.follow)
		game._process(2.)
		assert(first.car.slide_amount==0. and ui.actions[3].text=="To Cottonwood")
		game._process(line.duration*.5-line.arrival-3.3)
		assert(game.path.get_closest_point(game.cars[0].position).distance_to(game.cars[0].position)<.01)
		assert(not game.bend_stop.lift.visible and game.bluff.shops.visible)
		assert(chart.next==1 and chart.heading.text=="Next   •   Cottonwood")
		if p: await capture("trip-cut")
		ui.map_button.pressed.emit()
		assert(not chart.visible)
		if p: await capture("limited-cut")
		case_key(KEY_F)
		game.update_view()
		assert(game.bend_stop.lift.visible)
		case_key(KEY_F)
		game.update_view()
		var file := "user://limited-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(file)==1 and restored.day==day+1 and restored.funds==funds)
		assert(restored.orchard.dates==s.orchard.dates and restored.bluff_street.dates==s.bluff_street.dates)
		assert(restored.register.entries[0].notes==s.register.entries[0].notes)
		DirAccess.remove_absolute(file)
		game._process(line.second+1.3-line.duration*.5)
		assert(next.group.visible and next.car.slide_amount==1. and game.east.landing_light.visible)
		assert(absf(next.car.position.x-23.7)<.03 and ui.actions[3].text.begins_with("Cottonwood"))
		await capture("limited-east-%d"%p)
		case_key(KEY_A)
		assert(chart.next==1 and chart.stops[1].distance_to(chart.project(next.car.position))<.1)
		assert(chart.loads[1]==("Passengers" if p else "Freight"))
		chart.platform.pressed.emit()
		assert(not game.follow and game.focus==chart.EAST and game.east.landing_light.visible)
		await capture("trip-east-party" if p else "trip-east")
		game._process(2.)
		assert(chart.next==2 and chart.loads[2]=="Homeward")
		assert(not game.east.landing_light.visible)
		chart.platform.pressed.emit()
		assert(game.focus==chart.HOME)
		if p:
			game._process(line.duration-line.second-4.3)
			await capture("trip-home")
		game._process(1.1 if p else line.duration-line.second-3.2)
		assert(not chart.visible and ui.map_button.text=="Map · A")
		assert(not game.moving and not game.branch_line() and not game.east.landing_light.visible)
		assert(not game.cargo.docked and not game.bluff.stand.west and first.landed<0. and next.landed<0.)
		for i in stock.size(): assert(stock[i].origin.distance_to(game.cars[i].position)<.001)
		assert(restored.little.dates==s.little.dates)
	assert(s.little.dates==[10,-11] and game.music_box.cars==1)
	case_key(KEY_E,true)
	press("Valley Limited")
	press("The Little Limited")
	await capture("little-first")
	press("The coach")
	assert(ui.page=="clockwork")
	press("Red Bluff passengers")
	assert(ui.page=="planner" and ui.planner.selected==1)
	ui.close()
	for p in [0,1,1,0]:
		assert(s.book_pair(p,1-p) and s.serve(2) and s.dispatch(true,true)>0)
		game.refresh()
		assert(game.music_box.cars==s.little.count())
	case_key(KEY_6)
	press("Valley Limited")
	press("Music of the Limited")
	await capture("limited-music")
	var before := [s.funds,s.day,s.little.dates.duplicate(),s.manifest.duplicate()]
	for tune in ["Brass Wire","The Valley Limited","Two Tickets"]:
		press(tune)
		assert(game.porch_music.playing and absf(game.porch_music.stream.get_length()-39.)<.01)
	assert(game.porch_music.stream.resource_path=="res://audio/two_tickets.ogg")
	assert(before==[s.funds,s.day,s.little.dates,s.manifest])
	press("Stop music")
	press("Valley Limited")
	press("The Little Limited")
	await capture("little-book")
	press("The boxcar")
	await capture("little-last")
	press("Change to")
	assert(ui.page=="little" and s.little.flips==4)
	press("Wind the key")
	await create_timer(.22).timeout
	game.music_box.sync(game.porch_music)
	assert(game.porch_music.playing and game.music_box.melody==game.porch_music.stream)
	game.music_box.spin(0.)
	await capture("little-start")
	game.music_box.spin(1.45)
	await capture("little-side")
	game.evening = 1.
	game.lighting()
	await capture("little-night")
	game.toggle_sound()
	game.music_box.sync(game.porch_music)
	assert(game.music_box.melody==null and game.music_box.train.rotation.y==0.)
	await create_timer(.25).timeout
	case_key(KEY_6)
	press("Valley Limited")
	press("The Little Limited")
	press("The request book")
	await capture("school-book")
	press("Nell")
	assert(ui.page=="school_note" and not s.little.requests.matches(s.little,2))
	await capture("school-clues")
	game.toggle_sound()
	press("The engine")
	assert(s.little.requests.matches(s.little,2))
	press("Hear the tune")
	assert(ui.page=="school_note" and game.porch_music.playing and game.porch_music.stream.get_length()==12.)
	await create_timer(.15).timeout
	game.toggle_sound()
	await capture("school-match")
	press("Cottonwood passengers")
	assert(ui.page=="planner" and ui.planner.selected==5)
	ui.close()
	ui.reserve(0,1)
	ui.reserve(1,2)
	ui.choose(2)
	case_key(KEY_E,true)
	await capture("school-ride")
	press("Run east")
	assert(game.moving and s.little.requests.voices==4)
	game._process(26.6)
	assert(not game.moving)
	case_key(KEY_6)
	press("Valley Limited")
	press("The Little Limited")
	press("The request book")
	press("Nell")
	await capture("school-letter")
	press("Rest the mandolin")
	assert(ui.page=="school_book" and s.little.requests.voices==0)
	assert(root.gui_get_focus_owner().text.begins_with("Nell"))
	press("Nell")
	press("Bring back")
	assert(s.little.requests.voices==4)
	case_key(KEY_ESCAPE)
	assert(ui.page=="little")
	ui.close()

func check_bend_notes():
	var plan = preload("res://service.gd").new()
	for stage in range(1,4):
		plan.stamps[2] = stage
		for held in range(3 if stage==2 else 1):
			plan.charter.held[2] = held
			for p in 3:
				for f in 3:
					var ready: bool = stage>=2 and (p==2 or held==1) and (f==2 or held==2)
					assert(preload("res://silver_bend.gd").quiet_train(plan,p,f)==ready)
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	s.penciled = [s.day,4]
	assert(game.Bend.invitation(s).is_empty())
	s.penciled = [s.day,5]
	assert(game.Bend.invitation(s).key==5)
	s.penciled.clear()
	s.album.selected = 0
	assert(game.Bend.invitation(s).is_empty())
	s.album.selected = -1
	s.district.pledge = 0
	assert(game.Bend.invitation(s).is_empty())
	s.district.pledge = -1
	case_key(KEY_A)
	press("Note from Tomás")
	assert(ui.branch_jobs.selected.key==4)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas" and not s.done)
	ui.close()
	for i in 5:
		if i==0: ui.reserve(0,1)
		if i==2: ui.reserve(1,0)
		var stage: int = s.stamps[2]
		var held: int = s.charter.held[2]
		assert(stage==i/2 and held==[0,2,0,1,0][i])
		var before: Array = s.manifest.duplicate()
		if stage: case_key(KEY_B,true)
		else: case_key(KEY_A)
		var sender: String = game.Bend.SENDERS[stage]
		press("Note from "+sender)
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.note==game.Bend.NOTES[stage][held])
		if i==1: await capture("bend-bell")
		if i==3: await capture("bend-pipes")
		if i==4:
			assert("Window Light" in ui.branch_jobs.selected.hint)
			await capture("bend-chen")
		case_key(KEY_ESCAPE)
		assert(ui.page==("bend" if stage else "atlas") and s.manifest==before)
		press("Note from "+sender)
		press("Book both fares")
		for kind in 2: assert(before[kind]<0 or before[kind]==s.manifest[kind])
		press("Fill the tender")
		assert(root.gui_get_focus_owner().text==("Silver Bend" if stage else "Railway map"))
		var total: int = s.funds+s.quote()
		press("Depart")
		assert(game.moving and s.funds==total)
		assert((game.branch_line()!=null)==(stage>0))
		game._process(17.1 if stage else 14.1)
		assert(not game.moving and game.bend_stop.stage==s.stamps[2])
	assert(s.stamps[2]==3 and game.Bend.invitation(s).is_empty())
	await create_timer(.25).timeout

func check_tour(train: String):
	var chart = ui.ride_map
	var today: int = ui.s.day
	var funds: int = ui.s.funds
	case_key(KEY_A,true)
	assert(chart.visible and chart.touring and chart.shot==-1 and game.follow)
	if train=="local":
		game.orbit(Vector2(8.,4.))
		assert(not chart.touring)
		chart.scenic.pressed.emit()
		game.zoom_by(.95)
		assert(not chart.touring)
		case_key(KEY_A,true)
		game.pan(Vector2(8,0))
		assert(not chart.touring)
		case_key(KEY_A,true)
		case_key(KEY_A)
		assert(not chart.touring and not chart.visible)
		case_key(KEY_A,true)
	var elapsed := 0.
	for i in chart.times.size():
		var at: float = chart.times[i]
		var home: bool = i==chart.times.size()-1
		var moment := at-1. if home else at+(.1 if chart.local else 1.2)
		game._process(moment-elapsed)
		elapsed = moment
		assert(chart.touring and chart.shot==i and not game.follow)
		if home:
			assert(game.focus==chart.HOME)
		elif train=="local" and i==0:
			assert(game.focus==game.TRESTLE)
			ui.open("menu")
			var held: float = game.journey
			game._process(4.)
			assert(chart.touring and chart.shot==0 and game.journey==held)
			press("Resume")
			case_key(KEY_H)
		elif train=="local" and i==1:
			assert(not ui.controls.visible)
			case_key(KEY_H)
			chart.engine.pressed.emit()
			assert(not chart.touring and game.follow)
			chart.scenic.pressed.emit()
			assert(chart.shot==1 and not game.follow)
			await capture("scenic-curve")
		elif train=="limited":
			assert(game.focus==(chart.WEST if i==0 else chart.EAST))
			if i==1: await capture("scenic-delivery")
			chart.platform.pressed.emit()
			assert(not chart.touring)
			case_key(KEY_A,true)
			assert(chart.shot==i)
		assert(game.moving and ui.s.day==today and ui.s.funds==funds)

func check_lookouts():
	var inset = ui.ride_map
	assert(inset.visible and inset.local and ui.map_button.text=="Trip · A")
	assert(inset.names==["Trestle","North curve","Tunnel","Somewhere"])
	assert(inset.points.size()<game.path.get_baked_points().size()/3)
	print("Trip map local ",game.path.get_baked_points().size()," -> ",inset.points.size())
	var elapsed := 0.
	var cash: int = ui.s.funds
	var day: int = ui.s.day
	for i in 3:
		assert(inset.next==i and inset.stop_at(inset.stops[i])==i)
		var at: float = inset.times[i]
		inset.platform.pressed.emit()
		assert(not game.follow)
		game._process(at-elapsed)
		assert(inset.marker.position.distance_to(inset.stops[i])<.15)
		assert(inset.pin.is_equal_approx(inset.marker.position))
		assert(inset.next==i and inset.heading.text=="Passing "+inset.names[i] and "Depart" not in inset.detail.text)
		await capture(["local-bridge","local-bend","local-tunnel"][i])
		inset.engine.pressed.emit()
		assert(game.follow)
		game._process(.82)
		elapsed = at+.82
		assert(inset.next==i+1)
		if i==0:
			case_key(KEY_A)
			assert(not inset.visible)
			ui.map_button.pressed.emit()
			assert(inset.visible and inset.next==1)
	for down in [true,false]:
		var event := InputEventMouseButton.new()
		event.pressed = down
		event.button_index = MOUSE_BUTTON_LEFT
		if render:
			event.position = inset.get_global_transform_with_canvas()*inset.stops[0]
			root.push_input(event,true)
		else:
			event.position = inset.stops[0]
			inset._gui_input(event)
	assert(game.focus==game.TRESTLE and inset.next==3)
	inset.platform.pressed.emit()
	assert(game.focus==inset.HOME and ui.s.day==day and ui.s.funds==cash)
	game._process(14.1-elapsed)
	game.reset_view()
	game.update_view()

func check_map():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	case_key(KEY_A)
	assert(ui.page=="" and not ui.map_button.visible)
	ui.reserve(0,0)
	ui.reserve(1,0)
	ui.choose(2)
	ui.choose(3)
	case_key(KEY_A)
	assert(game.moving and ui.page=="" and ui.map_button.visible)
	await check_lookouts()
	assert(not game.moving and not ui.ride_map.visible and ui.map_button.visible)
	ui.map_button.pressed.emit()
	assert(ui.page=="atlas")
	await capture("survey-map")
	press("Cottonwood")
	assert(ui.page=="planner" and ui.planner.selected==4 and not s.done)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas")
	press("Silver Bend")
	assert(ui.page=="planner" and ui.planner.selected==8)
	case_key(KEY_ESCAPE)
	press("Red Bluff")
	assert(ui.page=="town")
	case_key(KEY_ESCAPE)
	case_key(KEY_A)
	assert(ui.page=="")
	s.day = 46
	s.level = 4
	s.stamps = [3,3,3]
	s.wire.stage.fill(s.wire.LIVE)
	s.funds = 12780
	s.little.dates = [10,-11,12,-13,-14,15]
	s.concert = [0,1,0,1,2,1,0,1]
	game.build_shop(4)
	game.refresh()
	for i in [0,2,1]:
		for j in [0,2,1]:
			assert(s.book_pair(i,j))
			if not s.done&4: assert(s.serve(2))
			game.refresh()
			case_key(KEY_A)
			assert(ui.page=="atlas")
			var chart = ui.sheet.get_child(2)
			assert(chart.runnable==[0 in [i,j],1 in [i,j],2 in [i,j]])
			assert(chart.laid==[true,true,true])
			for b in chart.links:
				assert(b.position.x>=0 and b.position.y>=0 and b.position.x+b.size.x<=700)
			case_key(KEY_A)
			assert(not game.moving and s.manifest==[i,j] and s.day==46)
	s.album.selected = 0
	case_key(KEY_A)
	assert(not ui.sheet.get_child(2).runnable.has(true))
	ui.close()
	s.album.selected = -1
	await capture("map-header")
	if render: assert(root.get_visible_rect().encloses(ui.menu.get_global_rect()))
	case_key(KEY_A)
	await capture("full-map")
	press("Valley Limited")
	assert(ui.page=="limited")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas")
	s.bluff_street.dates = [3,4,5,6,7]
	for shop in 5:
		for town in [1,2]:
			var day: int = 8+4*shop+2*(town-1)
			s.parcels.ledger.append([shop,day,day+1,town])
	press("Music of the valley")
	assert(ui.page=="atlas_music")
	await capture("music-map")
	press("Music of the Limited")
	assert(ui.page=="limited_music")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music")
	for item in ui.sheet.find_children("*","Button",true,false):
		if item.text.begins_with("The request book"): item.grab_focus()
	press("The request book")
	assert(ui.page=="school_book")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music" and root.gui_get_focus_owner().text.begins_with("The request book"))
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas")
	for title in ["Red Bluff","Silver Bend","Cottonwood"]:
		press(title)
		assert(ui.page in ["west","east","bend"])
		case_key(KEY_ESCAPE)
		assert(ui.page=="atlas")
	press("See the whole railway")
	assert(ui.page=="" and game.distance==game.board_distance() and game.distance>=84. and not game.moving)
	case_key(KEY_A)
	press("Cider Flats")
	assert(ui.page=="orchard")
	case_key(KEY_ESCAPE)
	press("Juniper Halt")
	assert(ui.page=="halt")
	ui.close()
	s.orchard.dates = [4,5,6,6,7,8]
	s.orchard.order = [0,1,2,3,4,5]
	s.packing.dates = [9,10,11]
	game.refresh()
	case_key(KEY_A)
	var extended = ui.sheet.get_child(2)
	assert(extended.built==[true,true] and extended.available==[true,true])
	for link in extended.links:
		assert(Rect2(Vector2.ZERO,extended.custom_minimum_size).encloses(link.get_rect()))
	await capture("extended-map")
	press("Cider Flats")
	assert(ui.page=="east")
	case_key(KEY_ESCAPE)
	press("Packing house")
	assert(ui.page=="packing")
	case_key(KEY_ESCAPE)
	press("Music of the valley")
	await capture("extended-music")
	press("Three tin cups")
	assert(ui.page=="packing")
	ui.close()
	case_key(KEY_HOME)
	await capture("extended-board")
	assert((root.mesh_lod_threshold>0.)==(game.pixels_at_unit_depth<=game.distance*16.))
	# Even on Eco, close camera and shadow passes use full-detail rims.
	game.fit_rings(10.)
	assert(root.mesh_lod_threshold==0.)
	game.pixels_at_unit_depth = 1600.
	game.fit_rings(100.)
	assert(root.mesh_lod_threshold==1.)
	game.pixels_at_unit_depth = 1601.
	game.fit_rings(100.)
	assert(root.mesh_lod_threshold==0.)
	game.scale_view()
	assert((root.mesh_lod_threshold>0.)==(game.pixels_at_unit_depth<=game.distance*16.))
	assert(game.distance>84 and game.view_book.valid(game.view_book.snapshot(game)))
	assert(game.sun.directional_shadow_max_distance>game.distance)
	check_overview()
	game.zoom_by(.9)
	var zoomed: float = game.distance
	game.scale_view()
	assert(game.distance==zoomed)
	s.album.selected = 1
	case_key(KEY_A)
	assert(ui.sheet.get_child(2).available==[false,false])
	ui.close()

func check_overview():
	var frame := root.get_visible_rect()
	for x in [(-36. if game.bluff else -16.),52.]:
		for z in [-11.,11.]:
			for y in [-2.2,3.]:
				var edge: Vector2 = game.camera.unproject_position(Vector3(x,y,z))
				assert(frame.encloses(Rect2(edge,Vector2.ONE)),str(edge))

func check_counter():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	var counter = game.scenery.counter
	case_key(KEY_P,true)
	assert(ui.guide.visible and ui.guide.at_counter() and ui.guide.selected==0)
	assert(counter.pair==Vector2i(-1,-1))
	await capture("counter-empty")
	for i in 3: assert(ui.guide.slot(ui.guide.hook(i))==i)
	click_hook(0)
	assert(ui.page=="passengers")
	press("Red Bluff")
	assert(counter.pair==Vector2i(0,-1))
	case_key(KEY_RIGHT)
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==2)
	case_key(KEY_ENTER)
	assert(ui.page=="freight")
	press("Silver Bend")
	assert(counter.pair==Vector2i(0,2))
	await capture("counter-pair")
	game.record_train = true
	click_hook(1)
	game.record_train = false
	assert(s.done==7 and counter.remaining>0. and counter.paint.get_shader_parameter("press")>0.)
	assert(game.desk_voices.any(func(voice): return voice.playing and voice.stream==counter.RING))
	assert(not game.moving and s.day==1)
	game._process(.33)
	assert(counter.remaining==0. and counter.paint.get_shader_parameter("press")==0.)
	game.evening = 1.
	game.lighting()
	await capture("counter-bell")
	game.orbit(Vector2(-24,8))
	game.update_view()
	click_hook(2)
	assert(ui.page=="freight")
	press("Cottonwood")
	assert(s.manifest==[0,1] and counter.pair==Vector2i(0,1))
	case_key(KEY_P)
	assert(not counter.visible and game.platform_mode)
	case_key(KEY_V)
	press("Ticket counter")
	assert(counter.visible and not game.platform_mode and ui.guide.selected==1)
	assert(game.view_book.caption(game.view_book.snapshot(game)).begins_with("Ticket counter"))
	ui.choose(3)
	assert(game.moving and counter.pair==Vector2i(-1,-1) and not ui.guide.visible)
	game.toggle_sound()
	await create_timer(.25).timeout

func check_pipes():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 10
	s.level = 3
	s.stamps = [3,3,3]
	s.funds = 200
	s.bluff_street.dates = [4,5,6,7,8]
	game.build_shop(3)
	game.refresh()
	var street = s.bluff_street
	case_key(KEY_6)
	press("Bluff Street")
	press("The dock chimes")
	await capture("pipes-book")
	press("Middle pipe")
	assert(ui.page=="planner" and ui.planner.selected==3)
	ui.close()
	var delivered := []
	for town in [1,2,0]:
		assert(s.book_pair(town,0) and s.serve(2))
		game.refresh()
		case_key(KEY_6)
		press("Bluff Street")
		press("The dock chimes")
		press(street.pipes.NAMES[town])
		press("Run west")
		var line = game.bluff
		assert(game.moving and (not line.rack or line.rack.order==delivered))
		game._process(line.arrival+.01)
		delivered.append(town)
		var rack = line.rack
		assert(rack.order==delivered and rack.elapsed==0.)
		game.record_train = true
		game._process(.12)
		game.record_train = false
		# One simulated trip can start and mute a WAV in the very same
		# frame. Let the dummy mixer consume the start before testing M.
		await process_frame
		await create_timer(.08).timeout
		assert(rack.cursor==1 and rack.voices[1].playing)
		var slot: int = rack.pivots[1]
		if render: assert(rack.batches[1].get_instance_transform(slot)!=rack.resting[slot])
		game.toggle_sound()
		assert(not rack.voices[1].playing)
		game.toggle_sound()
		game._process(line.duration)
		assert(not game.moving and rack.elapsed<0.)
		if render: assert(rack.batches[1].get_instance_transform(slot).is_equal_approx(rack.resting[slot]))
		case_key(KEY_6)
		press("Bluff Street")
		press("The dock chimes")
		press(street.pipes.NAMES[town])
		assert(ui.page=="pipe_letter")
		if not town: await capture("pipes-letter")
		case_key(KEY_ESCAPE)
		assert(ui.page=="pipes")
		press("Visit the chimes")
		assert(ui.page=="" and line.open and game.focus.distance_to(rack.CENTER)<.2)
		game._process(.12)
		if town==1: await capture("pipes-first")
		if not town:
			assert(rack.strokes==[1,2,0,2,0,1])
			await capture("pipes-full")
			game.toggle_dusk()
			game._process(2.36)
			await capture("pipes-night")
		case_key(KEY_HOME)
		assert(not line.open)
		game._process(5.)
	await process_frame
	case_key(KEY_A)
	press("Music of the valley")
	press("Dock chimes")
	await capture("brass-song")
	press("Play Brass at Sundown")
	var band = game.porch_music
	var player = game.bluff.rack
	assert(ui.page=="" and band.playing and player.score==band.stream and not s.done)
	assert(player.strokes==[1,2,0,2,0,1,0,2,1,1,2,0])
	await create_timer(.15).timeout
	band.seek(10.03)
	await create_timer(.12).timeout
	game._process(.01)
	assert(player.cursor>=7 and not player.voices[0].playing)
	game.toggle_sound()
	game._process(.01)
	assert(not band.playing and not player.score and not player.swinging and player.elapsed<0.)
	game.toggle_sound()
	# Drain the final stopped playback before the suite exits.
	await create_timer(.25).timeout

func check_branch_jobs():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.level = 3
	s.day = 18
	s.stamps = [3,3,3]
	s.bluff_street.dates = [4,5,6,7,8]
	s.concert = [0,1,0,1,2,1,0,1]
	s.funds = 200
	game.build_shop(3)
	game.refresh()
	case_key(KEY_A)
	press("Town work")
	assert(ui.page=="branch_jobs" and ui.branch_jobs.page==0)
	await capture("town-work")
	press("Next trains")
	assert(ui.branch_jobs.page==1)
	await capture("town-work-more")
	press("Previous trains")
	press("Valley Limited")
	assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==3)
	assert(ui.branch_jobs.selected.items.size()==4 and not s.done)
	await capture("work-ticket")
	case_key(KEY_ESCAPE)
	assert(ui.page=="branch_jobs" and root.gui_get_focus_owner().text.begins_with("Valley Limited"))
	press("Valley Limited")
	press("Book both fares")
	assert(ui.page=="job_ticket" and s.manifest==[1,0] and s.done==3 and not game.moving)
	press("Fill the tender")
	assert(s.done==7 and ui.page=="job_ticket" and root.gui_get_focus_owner().text=="Town work")
	await capture("work-ready")
	var cash: int = s.funds+s.quote()
	press("Depart")
	assert(ui.page=="" and game.moving and game.branch_line()==game.through)
	assert(s.funds==cash and s.day==19 and s.bluff_street.pipes.dates[1]==18)
	assert(s.orchard.dates[0]==18 and s.little.dates==[18] and s.parcels.waiting()==1)
	game._process(game.through.duration+.1)
	case_key(KEY_A)
	press("Music of the valley")
	press("Town work")
	press("Next trains")
	assert(ui.branch_jobs.page==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music")
	press("Town work")
	press("Valley Limited")
	assert(ui.branch_jobs.selected.key==1)
	case_key(KEY_ESCAPE)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music" and not s.done)
	ui.close()

func check_shadow_play():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	for k in [1,3]:
		assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
	game.refresh()
	ui.open("register")
	press("Errands")
	press("An hour to spare")
	await capture("shadow-invite")
	press("Help the crew")
	press("The orchard")
	assert(ui.page=="planner" and ui.planner.selected==1)
	case_key(KEY_ESCAPE)
	assert(ui.page=="shadow_play" and s.manifest==[-1,-1])
	for leg in 6:
		var show = s.register.theatre
		var key: int = show.route(leg/2,[1,1,0][leg/2],leg%2==1)
		assert(show.choices.size()==(leg+1)/2)
		if leg==2: await capture("shadow-courier")
		if leg==5: await capture("shadow-rain")
		ui.close()
		assert(s.book_pair(key/3,key%3) and s.serve(2) and s.dispatch()>0)
		game.refresh()
		ui.open("register")
		press("Errands")
		press("An hour to spare")
	assert(s.register.theatre.choices==[1,1,0])
	await capture("shadow-play")
	var music = game.porch_music
	press("Play Come Home Early")
	assert(music.playing and music.stream is AudioStreamSynchronized)
	assert(music.stream.get_sync_stream(1).resource_path.ends_with("shadow_rabbit.ogg"))
	await create_timer(.18).timeout
	press("Stop Come Home Early")
	assert(not music.playing and music.stream==music.porch)
	press("Play Come Home Early")
	await create_timer(.18).timeout
	case_key(KEY_M)
	assert(game.muted and not music.playing and music.stream==music.porch)
	assert(root.gui_get_focus_owner().text=="Visit the window")
	case_key(KEY_M)
	assert(not game.muted and not music.playing)
	press("Play Come Home Early")
	await create_timer(.18).timeout
	case_key(KEY_ESCAPE)
	assert(music.stream==music.porch and not music.playing)
	assert(ui.page=="errand_week" and root.gui_get_focus_owner().text.begins_with("An hour"))
	press("An hour to spare")
	press("Visit the window")
	assert(game.at_theatre() and not game.town.visible)
	var theatre = game.scenery.theatre
	assert(theatre.picks==[1,1,0] and theatre.mesh.get_surface_count()==1)
	game.scenery.cutaway(true)
	assert(not theatre.visible)
	game.scenery.cutaway(false)
	assert(theatre.visible)
	await capture("theatre-window")
	case_key(KEY_SPACE)
	assert(music.playing and theatre.tune==music.stream)
	await create_timer(.21).timeout
	theatre.sync(game)
	assert(theatre.paint.get_shader_parameter("music")>=0.)
	case_key(KEY_U)
	assert(ui.page=="shadow_play" and not music.playing and theatre.tune==null)
	ui.close()
	game.reset_view()
	case_key(KEY_T,true)
	assert(not game.at_theatre())
	case_key(KEY_T,true)
	assert(game.at_theatre())
	game.evening = 1.
	game.lighting()
	await capture("theatre-lamps")
	case_key(KEY_U)
	press("Playbills")
	await capture("paper-bills")
	var show = s.register.theatre
	assert(show.current==3 and show.bills.size()==1)
	press("Make    /    The wind")
	press("Set aside")
	assert(show.part_order==-1 and s.manifest==[-1,-1])
	for part in [2,1,0,1,2,1,0]:
		var target: int = show.current^(1<<part)
		var pattern: Array = show.cast_for(target)
		press("Make    /    "+show.NAMES[2*part+pattern[part]])
		for leg in 2:
			var k: int = show.order_route()
			assert(ui.notes.collect(ui).any(func(item): return item[0].begins_with("Shadow play")))
			press("Bring back" if leg else "Send for")
			assert(ui.page=="planner" and ui.planner.selected==k)
			if leg: press("Back to playbills")
			else: case_key(KEY_ESCAPE)
			assert(ui.page=="paper_bills" and s.manifest==[-1,-1])
			ui.close()
			assert(s.book_pair(k/3,k%3) and s.serve(2) and s.dispatch()>0)
			game.refresh()
			assert(theatre.picks==show.on_stage() and (theatre.picks==pattern)==bool(leg))
			ui.open("shadow_play")
			press("Playbills")
			if not leg and target==7: await capture("paper-wind")
		assert(show.current==target and show.bills[target]==s.day-1)
		assert(theatre.paint.get_shader_parameter("stars")==show.bills.size())
	await capture("paper-season")
	press("A muddy paw")
	assert(theatre.picks==[1,1,0] and show.current==3 and ui.page=="shadow_play")
	assert(theatre.paint.get_shader_parameter("stars")==8)
	press("Playbills")
	press("Leaves aloft")
	assert(theatre.picks==[0,0,1] and show.choices==[1,1,0])
	press("Play Come Home Early")
	assert(music.stream.get_sync_stream(2).resource_path.ends_with("shadow_wind.ogg"))
	await create_timer(.18).timeout
	press("Stop Come Home Early")
	press("Visit the window")
	await capture("paper-window")

func check_players():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 22
	s.level = 4
	s.celebrated = true
	s.stamps = [3,3,3]
	game.build_shop(4)
	game.refresh()
	for i in 3:
		case_key(KEY_A)
		press("Town work")
		if not i:
			press("Next trains")
			await capture("players-board")
		press("The players")
		assert(ui.page=="playbill")
		if i==0: await capture("players-first")
		if i==2: await capture("players-premiere")
		var job: String = ["Teach the rain song","Sew the river","Premiere for Cottonwood"][i]
		press(job)
		assert(ui.page=="job_ticket")
		case_key(KEY_ESCAPE)
		assert(ui.page=="playbill")
		press(job)
		press("Book both fares")
		press("Fill the tender")
		assert(root.gui_get_focus_owner().text=="The players")
		game.record_train = i==2
		press("Depart")
		game.record_train = false
		if i==2:
			assert(game.porch_music.playing and game.porch_music.stream==s.players.recording(1))
			await create_timer(.18).timeout
			game.porch_music.silence()
		assert(game.moving and s.day==23+i)
		game._process(game.branch_line().duration+.1)
	assert(s.players.dates[1]==24 and s.players.play()==1)
	case_key(KEY_A)
	press("Town work")
	press("The players")
	press("Audience letters")
	press("A River of Blue")
	assert(ui.page=="review" and ui.review_index==1)
	await capture("players-letter")
	var music = game.porch_music
	press("Hear the last verse")
	await create_timer(.18).timeout
	assert(music.stream==s.players.recording(1) and music.playing and music.get_playback_position()>=25.)
	press("Stop music")
	assert(not music.playing)
	press("Play the score")
	await create_timer(.18).timeout
	assert(music.playing and music.get_playback_position()<10.)
	case_key(KEY_M)
	assert(game.muted and not music.playing and ui.page=="review")
	await capture("players-muted")
	case_key(KEY_M)
	assert(not game.muted and not music.playing)
	assert(s.day==25 and s.players.dates[1]==24)
	await create_timer(.2).timeout
	for target in ["reviews","playbill","branch_jobs","atlas"]:
		case_key(KEY_ESCAPE)
		assert(ui.page==target)
	ui.close()
	assert(game.playbill and game.playbill.tickets==[1])
	assert(game.playbill.mesh.get_surface_count()==1 and game.playbill.mesh.get_faces().size()/3==150)
	s.players.read(ui,1)
	press("Visit the hotel playbill")
	assert(ui.page=="" and ui.guide.available() and ui.guide.selected==1)
	await capture("bill-river")
	assert(ui.guide.slot(ui.guide.hook(0))==-1)
	case_key(KEY_LEFT)
	assert(ui.guide.selected==1)
	click_hook(1)
	assert(ui.page=="review" and ui.review_index==1)
	ui.close()
	s.day = 49
	s.players.dates = [33,24,27,36,30,39]
	game.refresh()
	assert(game.playbill.show_index==2 and game.playbill.tickets==[0,1])
	game.playbill_view(4)
	await capture("bill-spur")
	case_key(KEY_RIGHT)
	assert(ui.guide.selected==1)
	case_key(KEY_ENTER)
	assert(ui.page=="review" and ui.review_index==5)
	await capture("players-duet")
	press("Play the duet")
	await create_timer(.18).timeout
	assert(music.playing and music.stream==s.players.recording(4,true) and music.get_playback_position()<10.)
	press("Duet last verse")
	await create_timer(.18).timeout
	assert(music.playing and music.get_playback_position()>=25.)
	press("Stop music")
	assert(not music.playing)
	ui.close()
	game.evening = 1.
	game.lighting()
	game.playbill_view(3)
	await capture("bill-owl")
	game.orbit(Vector2(-18,3))
	game.zoom_by(.95)
	game.update_view()
	click_hook(0)
	assert(ui.page=="review" and ui.review_index==2)
	ui.close()
	case_key(KEY_HOME)
	assert(not ui.guide.available())
	# A repeat performance for an audience with both letters uses
	# the two-town arrangement, even though just one coach is booked.
	s.players.prep = [47,48]
	assert(s.players.play()==0)
	ui.open("playbill")
	await capture("players-return")
	press("Encore for Red Bluff    /    Duet")
	press("Book both fares")
	press("Fill the tender")
	game.record_train = true
	press("Depart")
	game.record_train = false
	assert(game.moving and s.players.dates[0]==49)
	assert(music.playing and music.stream==s.players.recording(0,true))
	await create_timer(.18).timeout
	music.silence()
	game._process(game.branch_line().duration+.1)
	await create_timer(.2).timeout

func check_canyon():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 10
	s.level = 2
	s.stamps = [3,0,1]
	s.funds = 200
	game.build_shop(2)
	game.refresh()
	assert(game.bluff and game.bend_stop and not game.east)
	for i in 2:
		if i:
			s.stamps = [3,3,3]
			game.act(4)
			assert(s.level==3)
		ui.reserve(0,2-2*i)
		ui.reserve(1,2*i)
		assert(not game.Through.mail_ready(s))
		ui.choose(2)
		s.album.selected = 0
		game.run_mail()
		assert(not game.moving)
		s.album.selected = -1
		if i: case_key(KEY_B,true)
		else: case_key(KEY_6)
		press("Canyon Mail")
		assert(ui.page=="canyon" and game.Through.mail_ready(s))
		ui.close()
		case_key(KEY_A)
		await capture("canyon-map-%d"%i)
		press("Canyon Mail")
		await capture("canyon-ticket-%d"%i)
		var day: int = s.day
		var funds: int = s.funds+s.quote()
		press("Listen to Two Postmarks")
		assert(game.porch_music.playing and absf(game.porch_music.stream.get_length()-29.5)<.01)
		press("Stop music")
		game.record_train = true
		press("Run the Mail")
		game.record_train = false
		assert(game.porch_music.playing and game.porch_music.stream.resource_path=="res://audio/postmarks.ogg")
		await create_timer(.2).timeout
		game.porch_music.silence()
		var line = game.canyon
		assert(line.arrival>5.7 and line.arrival<7.1 and line.second>19.8 and line.second<21.2)
		var north = game.bend_stop
		assert(game.branch_line()==line and line.active and game.follow)
		assert(line.route==game.bluff.route and line.rail==game.bluff.rail)
		assert(absf(line.duration-29.5)<.1)
		assert(s.day==day+1 and s.funds==funds and s.bluff_street.dates[2+i*2]==day)
		assert("Canyon Mail" in s.register.entries[0].notes[0] and s.little.dates.is_empty())
		var last := 0.
		for frame in 601:
			var d: float = line.mileage(frame/600.)
			assert(d>=last-.001 and d-last<.41)
			last = d
		assert(absf(line.local_offset(last,game.PARKED)-game.path.get_baked_length())<.01)
		game._process(line.arrival+1.3)
		var first = game.loading[1-i]
		var next = game.loading[i]
		assert(first.car.slide_amount==1. and next.landed<0. and game.bluff.open)
		assert(absf(first.car.position.x+23.7)<.03 and ui.actions[3].text.begins_with("Red Bluff"))
		case_key(KEY_A)
		var chart = ui.ride_map
		assert(chart.names==["Red Bluff","Silver Bend","Somewhere"] and chart.next==0)
		assert(chart.stops[0].distance_to(chart.project(first.car.position))<.1)
		await capture("canyon-west-%d"%i)
		game._process(2.)
		assert(chart.next==1 and ui.actions[3].text=="To Silver Bend")
		var file := "user://canyon-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var restored = preload("res://service.gd").new()
		assert(restored.try_restore(file)==1 and restored.day==day+1 and restored.funds==funds)
		assert(restored.register.entries[0].notes==s.register.entries[0].notes)
		assert(restored.bluff_street.dates==s.bluff_street.dates)
		DirAccess.remove_absolute(file)
		game._process(line.second-line.arrival-2.)
		assert(next.car.position.distance_to(north.STOP)<.02)
		assert(next.car.outer_amount==1. and next.car.slide_amount==0. and not game.bluff.open)
		assert(chart.next==1 and chart.stops[1].distance_to(chart.project(next.car.position))<.1)
		assert(ui.actions[3].text.begins_with("Silver Bend"))
		chart.platform.pressed.emit()
		assert(game.focus==chart.LIFT)
		await capture("canyon-lift-%d"%i)
		chart.engine.pressed.emit()
		case_key(KEY_A)
		game._process(2.3)
		assert(north.lift.height==north.lift.HIGH and north.lift.span==1.)
		await capture("canyon-top-%d"%i)
		game._process(line.duration)
		assert(not game.moving and not game.branch_line() and not game.westbound() and not north.active)
		assert(north.lift.height==north.lift.LOW and next.car.outer_amount==0.)
		assert(first.landed<0. and next.landed<0. and not game.cargo.docked)

func check_mailbag():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 18
	s.level = 3
	s.stamps = [3,3,3]
	game.build_shop(3)
	game.refresh()
	case_key(KEY_A)
	press("Canyon Mail")
	press("Mailbag")
	await capture("bag-first")
	press("The bent key")
	press("Seal the letter")
	case_key(KEY_ESCAPE)
	assert(ui.page=="canyon_bag" and s.mailbag.selected==0)
	press("The night edition")
	press("Seal the letter")
	assert(s.mailbag.selected==2)
	press("Put the letter back")
	assert(s.mailbag.selected==-1)
	case_key(KEY_ESCAPE)
	press("The bent key")
	for step in 4:
		if step==3:
			ui.reserve(0,1)
			s.mailbag.read(ui,0)
		press("Seal the letter")
		if step==3: await capture("bag-change")
		if step==0:
			press("Book and watch")
			assert(game.watching_return and ui.page=="")
			game._process(.38)
			await capture("mail-cart")
			game._process(2.32)
			await capture("mail-runner")
			s.mailbag.read(ui,0)
		else:
			press("Book both fares")
		assert(game.cargo.packet==step and game.cargo.actors.size()==3)
		assert(ui.page=="canyon_letter" and s.mailbag.matches(s))
		press("Fill the tender")
		if step==3: await capture("bag-ready")
		press("Send by Canyon Mail")
		assert(game.moving and s.mailbag.dates[0][step]==18+step and s.mailbag.selected==-1)
		assert(game.cargo.packet==step)
		game._process((game.canyon.arrival if step%2==0 else game.canyon.second)+2.87)
		assert(game.cargo.visible and game.cargo.docked and game.cargo.actors.size()==3)
		case_key(KEY_A)
		assert(ui.ride_map.loads[step%2]==s.mailbag.PACKETS[0][step])
		if step==0: await capture("mail-dock")
		if step==1: await capture("mail-lift")
		game._process(game.canyon.duration+.1)
		case_key(KEY_A)
		press("Canyon Mail")
		press("Mailbag")
		press("The bent key")
	await capture("bag-replies")
	case_key(KEY_ESCAPE)
	press("Play the letter")
	await create_timer(.18).timeout
	assert(game.porch_music.playing and game.porch_music.stream.stream_count==1)
	press("Stop music")
	press("Watch at the depot")
	assert(game.letter_band.mask==1)
	game.letter_band.perform(.86)
	await capture("letter-solo")
	game.reset_view()
	game._process(.01)
	assert(not game.letter_band.visible)
	game.porch_music.silence()
	s.mailbag.read(ui,2)
	press("Seal the letter")
	press("Book both fares")
	press("Fill the tender")
	assert(game.cargo.packet==8)
	game.run_west()
	assert(game.moving and game.cargo.packet==-1 and s.mailbag.selected==2)
	game._process(game.bluff.duration+.1)
	s.mailbag.selected = -1
	s.mailbag.dates[1] = [8,9,10,11]
	s.mailbag.dates[2] = [12,13,14,15]
	ui.open("canyon_bag")
	press("Play the letter")
	await create_timer(.18).timeout
	assert(game.porch_music.playing and game.porch_music.stream.stream_count==3)
	await capture("bag-trio")
	game.scenery.show_mail(3)
	press("Watch at the depot")
	var musicians = game.letter_band
	assert(ui.page=="" and musicians.mask==7 and musicians.tune==game.porch_music.stream)
	game._process(.01)
	assert(musicians.visible and musicians.mesh.get_surface_count()==1)
	var shared: Mesh = musicians.mesh
	musicians.perform(2.23)
	await capture("letter-stage")
	case_key(KEY_A)
	game.porch_music.silence()
	game._process(.01)
	assert(musicians.visible and not musicians.tune and musicians.beat>32.)
	ui.open("canyon_bag")
	press("Watch at the depot")
	assert(musicians.mesh==shared and musicians.visible)
	ui.open("canyon_bag")
	case_key(KEY_M)
	assert(game.muted and not game.porch_music.playing and ui.page=="canyon_bag")
	case_key(KEY_M)
	assert(not game.muted and not game.porch_music.playing)
	press("Play the letter")
	press("Stop music")
	case_key(KEY_ESCAPE)
	assert(ui.page=="canyon" and not game.porch_music.playing)
	var orders = s.mailbag.orders
	for i in 3:
		s.mailbag.read(ui,i)
		press("A sign for")
		if i==0:
			await capture("order-new")
			case_key(KEY_ESCAPE)
			assert(ui.page=="canyon_letter")
			press("A sign for")
		press("Book the sign train")
		press("Fill the tender")
		var before: int = orders.mask()
		press("Run west")
		assert(game.moving and orders.mask()==(before | (1<<i)))
		assert(game.cargo.rolling and game.cargo.lines.size()==game.cargo.actors.size())
		assert(not game.bluff.signs if i==0 else game.bluff.signs.mask==before)
		game._process(game.bluff.arrival+.5)
		assert(game.bluff.signs.mask==orders.mask() and not game.bluff.signs.is_visible_in_tree())
		game._process(game.bluff.duration)
		assert(game.bluff.signs.is_visible_in_tree() and game.bluff.signs.mesh.get_surface_count()==1)
	for i in 3:
		s.mailbag.read(ui,i)
		press("Visit the sign")
		if i==1: await capture("order-done")
		press("Visit the sign")
		assert(game.focus==game.bluff.signs.anchor(i))
		await capture("trade-sign-%d"%i)
	s.mailbag.read(ui,2)
	press("Visit the sign")
	press("See all three signs")
	await capture("trade-street")
	await create_timer(.22).timeout

func check_flyer():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 22
	s.level = 4
	s.stamps = [3,3,3]
	s.funds = 200
	game.build_shop(4)
	game.refresh()
	for i in 4:
		case_key(KEY_A)
		if not i:
			assert(not s.seeds.ready(s))
			ui.close()
			s.celebrated = true
			case_key(KEY_A)
			await capture("flyer-map")
		press("Orchard Flyer")
		if not i: await capture("flyer-note")
		if i==2: await capture("flyer-visitor")
		if i==1:
			press("Sun on the Wall")
			assert(game.porch_music.stream.resource_path=="res://audio/sun_wall.ogg")
			press("Stop music")
		press("Plan    /")
		press("Book this trip")
		case_key(KEY_A)
		press("Orchard Flyer")
		press("Fill the tender")
		assert(s.seeds.ready(s))
		if i==1: await capture("flyer-sun")
		var song_title: String = ["A Pocketful of Seeds","Sun on the Wall","A Pocketful of Seeds","Rattle of the Pods"][i]
		assert(ui.sheet.find_children("*","Button",true,false).any(func(b): return b.text.begins_with("Run the Flyer") and b.text.ends_with(song_title)))
		s.album.selected = 0
		game.run_flyer()
		assert(not game.moving)
		s.album.selected = -1
		game.record_train = true
		press("Run the Flyer")
		var line = game.flyer
		game.record_train = false
		assert(game.porch_music.playing)
		if i==3:
			assert(game.porch_music.stream==s.seeds.score() and s.seeds.parts==15)
		else:
			var expected := "sun_wall" if i==1 else "flyer"
			assert(game.porch_music.stream.resource_path=="res://audio/%s.ogg"%expected and not s.seeds.quartet)
			assert(absf(game.porch_music.stream.get_length()-29.5)<.01)
		assert(line.arrival>7.45 and line.arrival<8.6 and line.second>21. and line.second<22.5)
		await create_timer(.16).timeout
		game.porch_music.silence()
		assert(game.moving and game.branch_line()==line and line.rail==game.east.rail)
		assert(s.seeds.dates.size()==i+1 and s.seeds.dates[i]==22+i)
		assert(game.cargo.seed_job==i and game.party.seed_job==i)
		assert(game.party.actors.size()==3 and game.party.get_child_count()==4)
		assert(game.party.actors[0][1]==(.79 if i%2 else 1.02))
		case_key(KEY_A)
		assert(ui.ride_map.loads[1-i%2]==("Luis" if i%2 else "Silas"))
		assert(ui.ride_map.loads[i%2]==preload("res://seed_tray.gd").LOADS[i])
		case_key(KEY_A)
		var last := 0.
		for frame in 601:
			var d: float = line.mileage(frame/600.)
			assert(d>=last-.001 and d-last<.41)
			last = d
		game._process(line.arrival+1.3)
		var first = game.loading[1-i%2]
		var next = game.loading[i%2]
		assert(first.car.position.distance_to(game.bend_stop.STOP)<.02)
		assert(first.car.outer_amount==1. and next.landed<0.)
		if i%2==0:
			assert(game.focus.is_equal_approx(game.cargo.lead_center))
			await capture("seed-cargo-%d"%i)
		if i==1: await capture("flyer-lift")
		if i%2:
			game._process(.44)
			if i==1: await capture("garden-rider-low")
			game._process(.73)
			await capture("garden-rider-%d"%i)
			game._process(.57)
			if i==3: await capture("garden-rider-high")
		game._process(line.second-line.arrival-(1.74 if i%2 else 0.))
		assert(next.car.position.distance_to(game.east.STOP)<.06)
		assert(next.car.slide_amount==1. and first.car.outer_amount==0.)
		if i==0: await capture("flyer-school")
		if i%2:
			game._process(.57)
			assert(game.focus.is_equal_approx(game.cargo.lead_center))
			await capture("seed-cargo-%d"%i)
		else:
			game._process(1.04)
			await capture("garden-rider-%d"%i)
		game._process(line.duration)
		assert(not game.moving and not game.branch_line() and not game.bend_stop.active and not game.east.active)
		assert(game.cargo.seed_job==-1 and game.party.seed_job==-1)
		var file := "user://seeds-%d.cfg"%OS.get_process_id()
		assert(s.save_game(file,1)==OK)
		var copy = preload("res://service.gd").new()
		assert(copy.try_restore(file)==1 and copy.seeds.dates==s.seeds.dates)
		for clinic in [true,false]:
			var town = game.bend_stop if clinic else game.cottonwood
			var bench = town.bench
			assert(bench.stage==i+1 and bench.mesh.get_surface_count()==1)
			var saved = bench.mesh
			assert(saved.surface_get_array_index_len(0)<12000 and bench.visibility_range_end==21.)
			town.settle(copy,0.)
			assert(bench.mesh==saved)
			var replica = town.Bench.new()
			replica.settle(town,copy.seeds.dates.size(),clinic)
			assert(replica.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]==saved.surface_get_arrays(0)[Mesh.ARRAY_VERTEX])
			replica.free()
			case_key(KEY_A)
			press("Orchard Flyer")
			if i==3 and clinic: await capture("flyer-visits")
			press("Clinic garden" if clinic else "School garden")
			assert(ui.page=="" and game.focus.distance_to(bench.position)<1.)
			await capture(("clinic-tins-" if clinic else "school-tins-")+str(i+1))
		DirAccess.remove_absolute(file)
	case_key(KEY_A)
	press("Orchard Flyer")
	press("Harvest quartet")
	var tune = s.seeds.score()
	press("Play the harvest tune")
	assert(game.porch_music.playing and game.porch_music.stream==tune)
	var clock = game.porch_music.get_stream_playback()
	for i in 4:
		assert(absf(tune.get_sync_stream(i).get_length()-29.5)<.01)
		case_key(KEY_1+i)
	assert(s.seeds.parts==8 and tune.buttons[3].disabled)
	press("2    Clinic cornet")
	assert(s.seeds.parts==10 and game.porch_music.get_stream_playback()==clock)
	for i in 4:
		assert(tune.get_sync_stream_volume(i)==(0. if i%2 else -100.))
	await capture("harvest-quartet")
	var slot := "user://quartet-%d.cfg"%OS.get_process_id()
	assert(s.save_game(slot,1)==OK)
	var restored = preload("res://service.gd").new()
	assert(restored.try_restore(slot)==1 and restored.seeds.parts==10)
	DirAccess.remove_absolute(slot)
	for bad in [0,-1,16,4.5,"8",null]:
		var invalid = preload("res://seed_exchange.gd").new()
		invalid.restore(s,s.seeds.dates,bad)
		assert(invalid.parts==15 and invalid.dates.size()==4)
	case_key(KEY_M)
	assert(game.muted and not game.porch_music.playing)
	await capture("harvest-muted")
	case_key(KEY_M)
	press("Sun on the Wall")
	assert(game.porch_music.playing and game.porch_music.stream.resource_path=="res://audio/sun_wall.ogg")
	assert(s.seeds.parts==10)
	press("A Pocketful of Seeds")
	assert(game.porch_music.playing and game.porch_music.stream.resource_path=="res://audio/flyer.ogg")
	press("Stop music")
	assert(not game.porch_music.playing)
	case_key(KEY_ESCAPE)
	assert(ui.page=="flyer")
	press("Seed exchange letters")
	await capture("flyer-letters")
	case_key(KEY_ESCAPE)
	assert(ui.page=="flyer")
	ui.close()
	case_key(KEY_A)
	press("Music of the valley")
	press("Harvest quartet")
	assert(ui.page=="harvest")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music")
	ui.close()
	# After the final harvest both pairings are regular paid services.
	ui.reserve(0,1)
	ui.reserve(1,2)
	case_key(KEY_A)
	press("Orchard Flyer")
	await capture("harvest-return")
	press("Fill the tender")
	game.record_train = true
	game.run_flyer()
	game.record_train = false
	assert(game.porch_music.stream==tune and tune.get_sync_stream_volume(2)==-100.)
	game.porch_music.silence()
	assert(game.moving and game.party.seed_job==-1 and game.cargo.seed_job==-1 and s.seeds.dates.size()==4)
	game._process(game.flyer.duration+.1)
	game.silence_train()
	await create_timer(.25).timeout
	for i in 3:
		if i:
			ui.reserve(0,2 if i==1 else 1)
			ui.reserve(1,1 if i==1 else 2)
			case_key(KEY_A)
			press("Orchard Flyer")
			press("Fill the tender")
			press("Run the Flyer")
			game._process(game.flyer.duration+.1)
			game.silence_train()
		assert(s.seeds.lamps.size()==i+1 and game.street_flowers.planted==s.seeds.lamps)
		assert(game.street_flowers.mesh.get_surface_count()==1)
		case_key(KEY_A)
		press("Orchard Flyer")
		press("Main Street flowers")
		if i==2: await capture("street-seeds")
		press("Day %d    /    Visit"%absi(s.seeds.lamps[i]))
		assert(game.porch==i and game.street_mode)
		var street = game.street
		assert(street.visiting==i and street.lamp)
		var pieces: Array = street.actors[i][1]
		assert(pieces.size()>=9)
		var count: int = street.get_child_count()
		if render:
			for piece in pieces:
				assert(street.batches[piece[0]].get_instance_transform(piece[1]).is_equal_approx(piece[2].translated(street.actors[i][0])))
		street.advance(1.28)
		if render:
			for piece in pieces:
				var moved: Transform3D = street.batches[piece[0]].get_instance_transform(piece[1])
				assert(not moved.is_equal_approx(piece[2].translated(street.actors[i][0])))
		await capture("street-lamp-%d"%i)
		street.advance(2.)
		assert(street.visiting==-1 and street.get_child_count()==count)
		if render:
			for piece in pieces:
				assert(street.batches[piece[0]].get_instance_transform(piece[1]).is_equal_approx(piece[2].translated(street.actors[i][0])))
	assert(s.seeds.lamps==[26,-27,28])
	assert(s.save_game(slot,1)==OK)
	var spring = preload("res://service.gd").new()
	assert(spring.try_restore(slot)==1 and spring.seeds.lamps==s.seeds.lamps and spring.seeds.parts==10)
	DirAccess.remove_absolute(slot)
	game.reset_view()

func check_hill_post():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 31
	s.level = 4
	s.celebrated = true
	s.stamps = [3,3,3]
	game.build_shop(4)
	game.refresh()
	for i in 4:
		case_key(KEY_B,true)
		press("Canyon Mail")
		press("Hill post office")
		if i==0:
			await capture("hill-ticket")
			case_key(KEY_ESCAPE)
			assert(ui.page=="canyon")
			press("Hill post office")
		press("Book Silver Bend "+("freight" if i in [0,2] else "passengers"))
		press("Fill the tender")
		assert(ui.page=="hill_post" and game.Through.mail_ready(s))
		press("Run the Mail")
		var line = game.canyon
		assert(game.moving and s.mailbag.post.dates.size()==i+1)
		game._process(line.second-.2)
		assert(game.bend_stop.post_days.size()==i)
		assert(not game.bend_stop.tram if i==0 else game.bend_stop.tram.progress==i)
		game._process(.4)
		assert(game.bend_stop.post_days==s.mailbag.post.dates and game.bend_stop.post)
		game._process(line.duration)
		case_key(KEY_A)
		var atlas = ui.sheet.get_child(2)
		assert(atlas.arroyo==i+1)
		var stop: Button = atlas.links.back()
		assert(stop.text.begins_with("Arroyo tram"))
		stop.grab_focus()
		await capture("tram-map-%d"%i)
		press("Arroyo tram")
		assert(ui.page==("arroyo_letters" if i==3 else "hill_post"))
		case_key(KEY_ESCAPE)
		assert(ui.page=="atlas" and root.gui_get_focus_owner().text.begins_with("Arroyo tram"))
		if i==3:
			press("Music of the valley")
			press("Arroyo tram")
			assert(game.focus==game.bend_stop.tram.FOCUS)
			game._process(17.)
			game.porch_music.silence()
		else: ui.close()
		case_key(KEY_B,true)
		press("Canyon Mail")
		press("Hill post office")
		if i==3: await capture("hill-letters")
		var crossing = game.bend_stop.tram
		assert(crossing.progress==i+1 and is_instance_valid(crossing.cart)==(i==3))
		var ledger := [s.day,s.funds,s.manifest.duplicate(),s.done]
		press(["Arroyo landing","Arroyo trestle","Arroyo rails","Send the mail tram"][i])
		assert(game.focus==crossing.FOCUS and ui.page=="")
		var snap = game.view_book.snapshot(game)
		assert(game.view_book.valid(snap) and game.view_book.caption(snap).begins_with("Arroyo tram"))
		if i==3:
			assert(game.porch_music.stream.resource_path==s.mailbag.post.recording())
			game._process(3.8)
			assert(crossing.cart.position.is_equal_approx((crossing.HERE+crossing.THERE)*.5))
		await capture("arroyo-%d"%i)
		if i==3:
			game._process(3.6)
			assert(crossing.cart.position.is_equal_approx(crossing.THERE))
			assert(crossing.cart.batches[0].visible_instance_count==-1)
			game._process(1.)
			if render:
				var shelf: Transform3D = crossing.cart.batches[0].get_instance_transform(crossing.outgoing)
				assert(shelf.origin.z<-.55 and shelf.origin.y>.37)
			game._process(.5)
			assert(crossing.cart.batches[0].visible_instance_count==crossing.outgoing)
			game._process(8.)
			assert(crossing.cart.position==crossing.HERE and crossing.elapsed<0.)
			assert(crossing.cart.batches[0].visible_instance_count==-1)
			game.porch_music.silence()
		assert(ledger==[s.day,s.funds,s.manifest,s.done])
		case_key(KEY_B,true)
		press("Canyon Mail")
		press("Hill post office")
		press("Visit the post office")
		assert(ui.page=="" and game.focus==s.mailbag.post.FOCUS and game.view_book.valid(game.view_book.snapshot(game)))
		if i in [0,3]: await capture("hill-counter-%d"%i)
	var counter = game.bend_stop.post
	case_key(KEY_B,true)
	press("Canyon Mail")
	press("Hill post office")
	press("Play A Penny a Page")
	assert(ui.page=="" and game.focus==s.mailbag.post.STAMP and game.porch_music.playing)
	assert(game.view_book.valid(game.view_book.snapshot(game)))
	assert(game.porch_music.stream.resource_path=="res://audio/penny_fpfp.ogg")
	assert(counter.moving_parts.size()==6 and counter.hits.size()==19)
	for hit in counter.hits:
		counter.stamp_at(hit-.075)
		assert(counter.angle<-.48)
		counter.stamp_at(hit)
		assert(counter.angle==0.)
		if render:
			for piece in counter.moving_parts:
				assert(counter.batches[piece[0]].get_instance_transform(piece[1]).is_equal_approx(piece[2]))
	counter.stamp_at(.325)
	await capture("hill-stamp")
	counter.stamp_at(.4)
	await capture("hill-strike")
	counter.stamp_at(1.825)
	assert(counter.angle<-.48)
	case_key(KEY_B,true)
	press("Canyon Mail")
	press("Hill post office")
	press("Stop music")
	game.bend_stop.sync(game)
	assert(not game.porch_music.playing and counter.angle==0.)
	ui.close()

	var office = s.mailbag.post
	var original: Array = office.dates.duplicate()
	var day: int = s.day
	var funds: int = s.funds
	case_key(KEY_A)
	press("Music of the valley")
	for item in ui.sheet.find_children("*","Button",true,false):
		if item.text=="A Penny a Page": item.grab_focus()
	press("A Penny a Page")
	assert(ui.page=="penny" and root.gui_get_focus_owner().text.begins_with("Your deliveries"))
	assert(root.gui_get_focus_owner().button_pressed and not game.porch_music.playing)
	await capture("penny-book")
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas_music" and root.gui_get_focus_owner().text=="A Penny a Page")
	press("A Penny a Page")
	var takes := []
	for item in ui.sheet.find_children("*","Button",true,false):
		if not item.has_meta("take"): continue
		var take: String = item.get_meta("take")
		assert(office.voices(take) in item.text and take not in takes)
		takes.append(take)
		item.button_pressed = true
		item.pressed.emit()
		assert(game.porch_music.playing and game.porch_music.stream.resource_path==office.recording(take))
		assert(counter.hits==office.TAKES[take] and counter.track_path==office.recording(take))
	assert(takes.size()==6 and takes.front()==office.order())
	await capture("penny-choice")
	press("Watch Lucía")
	assert(game.focus==office.STAMP and ui.page=="" and counter.track_path==office.recording(takes.back()))
	assert(game.porch_music.stream.resource_path==counter.track_path)
	assert(s.day==day and s.funds==funds and office.dates==original)
	case_key(KEY_B,true)
	press("Canyon Mail")
	press("Hill post office")
	press("Play A Penny a Page")
	assert(counter.track_path==office.recording() and counter.hits==office.TAKES[office.order()])
	game.porch_music.silence()
	game.muted = true
	case_key(KEY_A)
	press("Music of the valley")
	press("A Penny a Page")
	for item in ui.sheet.find_children("*","Button",true,false):
		if item.has_meta("take") or item.text=="Watch Lucía": assert(item.disabled)
	ui.close()
	game.muted = false

	await check_arroyo_letters()

func check_arroyo_letters():
	var office = game.service.mailbag.post
	var letters = office.letters
	var tram = game.bend_stop.tram
	ui.reserve(0,1)
	ui.reserve(1,0)
	var ledger := [ui.s.day,ui.s.funds,ui.s.manifest.duplicate(),ui.s.done]
	for i in [3,0,4]:
		case_key(KEY_B,true)
		press("Canyon Mail")
		press("Hill post office")
		press("Return mail")
		if i==3:
			assert(root.gui_get_focus_owner().text==letters.GOODS[0])
			await capture("arroyo-requests")
			case_key(KEY_ESCAPE)
			assert(ui.page=="hill_post")
			press("Return mail")
		press(letters.GOODS[i])
		assert(ui.page=="" and tram.parcel==i and letters.choices[i/2]==i%2)
		assert(game.bend_stop.gifts.shown==letters.choices)
		if i!=4: assert(letters.recording()==game.porch_music.CLINIC)
		assert(game.porch_music.stream.resource_path==office.recording(letters.TAKES[i]))
		var outbound: Array = tram.freight.duplicate()
		game._process(3.8)
		assert(tram.cart.position.is_equal_approx((tram.HERE+tram.THERE)*.5))
		game._process(4.4)
		if i==3: await capture("arroyo-exchange")
		game._process(4.4)
		assert(tram.freight!=outbound and tram.cart.batches[0].visible_instance_count==-1)
		assert(tram.cart.position.is_equal_approx((tram.HERE+tram.THERE)*.5))
		assert(tram.riding and game.focus==tram.cart.position+tram.LOOK)
		var snap = game.view_book.snapshot(game)
		assert(game.view_book.valid(snap) and game.view_book.caption(snap).begins_with("Arroyo tram"))
		await capture("arroyo-reply-%d"%i)
		game._process(4.)
		assert(tram.cart.position==tram.HERE and tram.elapsed<0.)
		game.porch_music.silence()
		assert(ledger==[ui.s.day,ui.s.funds,ui.s.manifest,ui.s.done])
	ui.open("arroyo_letters")
	await capture("arroyo-replies")
	game.muted = true
	press("Replay    /    Red calico")
	assert(tram.parcel==3 and not game.porch_music.playing)
	game.reset_view()
	var depot: Vector3 = game.focus
	game._process(4.)
	assert(not tram.riding and game.focus==depot)
	game._process(14.)
	assert(tram.elapsed<0. and tram.freight!=tram.bundles)
	tram.send()
	assert(tram.parcel==-1 and tram.freight==tram.bundles)
	ui.open("arroyo_letters")
	press("Visit the clinic")
	assert(not game.porch_music.playing)
	var gifts = game.bend_stop.gifts
	assert(gifts.shown==[0,1,0] and gifts.mesh.get_surface_count()==1)
	var saved = gifts.mesh
	game.refresh()
	assert(saved==gifts.mesh and game.view_book.caption(game.view_book.snapshot(game)).begins_with("Clinic gifts"))
	await capture("clinic-gifts")
	game.muted = false
	case_key(KEY_A)
	press("Music of the valley")
	await capture("clinic-map")
	press("Clinic gifts")
	assert(game.focus==game.view_book.GIFTS_FOCUS)
	assert(game.porch_music.playing and game.porch_music.stream.resource_path=="res://audio/good_nights_010.ogg")
	game.porch_music.silence()
	assert(ledger==[ui.s.day,ui.s.funds,ui.s.manifest,ui.s.done])

func check_final_connections():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.level = 3
	s.day = 46
	s.stamps = [3,3,3]
	s.bluff_street.dates = [3,4,5,6,7]
	s.orchard.dates = [30,31,32,32,0,34]
	s.orchard.order = s.orchard.harvest_order()
	for i in 9:
		s.parcels.ledger.append([i/2,8+2*i,9+2*i,1+i%2])
	game.build_shop(3)
	game.refresh()
	case_key(KEY_A)
	assert(not game.flats and not game.bluff.halt_model)
	await capture("last-connections")
	press("Collect the last parcel")
	assert(ui.branch_jobs.selected.key==2 and ui.branch_jobs.selected.train=="west")
	press("Book both fares")
	press("Fill the tender")
	press("Depart")
	assert(game.moving and game.westbound())
	game._process(game.bluff.duration+.1)
	assert(s.parcels.waiting()==4 and s.day==47)
	case_key(KEY_A)
	var title := "Open Juniper Halt and Cider Flats"
	for item in ui.sheet.find_children("*","Button",true,false):
		if item.text==title: item.grab_focus()
	await capture("both-stops")
	press(title)
	assert(ui.page=="job_ticket" and ui.branch_jobs.selected.key==5)
	assert(ui.branch_jobs.selected.train=="east" and s.done==0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas" and root.gui_get_focus_owner().text==title and s.done==0)
	press(title)
	press("Book both fares")
	press("Fill the tender")
	await capture("both-ticket")
	var cash: int = s.funds+s.quote()
	press("Depart")
	assert(game.branch_line()==game.east and s.funds==cash)
	game._process(game.east.duration+.1)
	assert(not game.moving and game.flats and game.bluff.halt_model and s.day==48)
	case_key(KEY_A)
	assert(ui.sheet.get_child(2).built==[true,true] and ui.branch_jobs.connections(s).is_empty())
	await capture("both-open")
	ui.close()

func check_mail_jobs():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 31
	s.level = 4
	s.celebrated = true
	s.stamps = [3,3,3]
	s.mailbag.selected = 0
	game.build_shop(4)
	game.refresh()
	for i in 2:
		assert(s.select(0,i*2))
		case_key(KEY_A)
		press("Town work")
		if i: await capture("mail-work")
		press("Canyon Mail")
		assert(ui.branch_jobs.selected.key==2+4*i and not ui.branch_jobs.selected.change)
		await capture("mail-work-%d"%i)
		case_key(KEY_ESCAPE)
		assert(ui.page=="branch_jobs" and root.gui_get_focus_owner().text.begins_with("Canyon Mail"))
		press("Canyon Mail")
		press("Book both fares")
		press("Fill the tender")
		var fare: int = s.quote()
		var funds: int = s.funds
		press("Depart")
		assert(game.moving and s.funds==funds+fare and s.mailbag.total()==i)
		assert(s.mailbag.selected==-i and s.mailbag.post.order()==["f","fp"][i])
		game._process(game.canyon.duration+.1)
	assert(s.bluff_street.dates[4]==31 and s.bluff_street.dates[2]==32)

func check_seed_reel():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.day = 26
	s.level = 4
	s.stamps = [3,3,3]
	s.celebrated = true
	s.seeds.dates = [22,23,24,25]
	game.build_shop(4)
	game.refresh()
	var reel = s.seeds.reel
	var town = game.cottonwood
	var shapes: Array = town.plots.batches.keys()
	var heads: int = town.plots.batches[town.HEAD].instance_count
	for job in [1,0,2,3]:
		case_key(KEY_E,true)
		press("Listen to the class")
		if job==1: await capture("reel-class")
		press("The Seed Tin Reel")
		if job==3: break
		if job==1:
			await capture("reel-first")
			case_key(KEY_ESCAPE)
			assert(ui.page=="school_music")
			press("The Seed Tin Reel")
		press(reel.JOBS[job])
		assert(ui.page=="job_ticket" and ui.branch_jobs.selected.reel==job)
		if job==2: await capture("reel-ticket")
		case_key(KEY_ESCAPE)
		assert(ui.page=="reel")
		press(reel.JOBS[job])
		press("Book both fares")
		press("Fill the tender")
		game.record_train = true
		press("Depart")
		game.record_train = false
		assert(game.moving and game.branch_line()==game.east and reel.dates[job]==s.day-1)
		if job==2: assert(game.porch_music.stream.resource_path==reel.TRACKS[1])
		game.porch_music.silence()
		game._process(game.east.arrival-.1)
		assert(not town.recital[job])
		game._process(.2)
		assert(town.recital==reel.dates and town.plots.batches.keys()==shapes)
		var extra: int = [2,1,4][job]
		assert(town.plots.batches[town.HEAD].instance_count==heads+extra)
		var stage = town.plots
		game._process(game.east.duration+.1)
		assert(town.plots==stage)
	await capture("reel-program")
	press("Watch the reel")
	assert(ui.page=="" and game.porch_music.playing and game.porch_music.stream.resource_path==reel.TRACKS[1])
	assert(s.day==29 and game.distance==4.13 and game.porch_music.school_edition()==2)
	game._process(.02)
	var model = game.cottonwood.plots
	assert(model.players.active)
	model.players.perform(model,2,3.85)
	var guests = model.players.guests
	for lead in 2:
		for seconds in [3.85,8.3,14.5,19.2,22.6]:
			guests.perform(model,lead,seconds)
			var voice: int = lead if seconds in [3.85,14.5] else 1-lead
			assert(guests.angles[voice]==(.91 if seconds==19.2 else 0.))
			assert(guests.angles[1-voice]==.91)
			if render and seconds!=19.2:
				for piece in guests.parts[voice]:
					assert(model.batches[piece[0]].get_instance_transform(piece[1]).is_equal_approx(piece[2]))
	guests.perform(model,1,3.85)
	await capture("reel-porch")
	guests.perform(model,1,8.3)
	await capture("reel-flute")
	game.porch_music.silence()
	model.players.sync(model,game.porch_music,game.camera)
	assert(guests.angles==[.91,.91] and not model.players.active)

func check_school_and_band():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	ui.reserve(0,1)
	ui.reserve(1,1)
	ui.choose(2)
	ui.choose(3)
	game._process(14.1)
	assert(s.stamps==[0,1,0] and not game.east and not game.bend_stop)
	case_key(KEY_A)
	await capture("two-lines")
	press("Two lines    /    Pupils")
	assert(ui.branch_jobs.selected.key==5)
	case_key(KEY_ESCAPE)
	assert(ui.page=="atlas" and not s.done and s.penciled.is_empty())
	press("Two lines    /    Band")
	await capture("two-days")
	press("Book today and pencil")
	assert(s.manifest==[2,1] and s.reminder(1)==5)
	press("Fill the tender")
	var cash: int = s.funds+s.quote()
	press("Depart")
	game._process(14.1)
	assert(s.reminder()==5 and s.funds==cash and not game.east and game.bend_stop.stage==0 and game.bend_stop.waiting==1 and game.cottonwood.waiting==2)
	case_key(KEY_A)
	await capture("two-ready")
	press("Open Cottonwood and Silver Bend")
	await capture("two-invitation")
	press("Book both fares")
	assert(s.manifest==[1,2])
	press("Fill the tender")
	cash += s.quote()
	press("Depart")
	game._process(14.1)
	assert(s.funds==cash and s.day==4 and s.stamps==[0,2,1] and s.penciled.is_empty())
	assert(game.east and game.bend_stop and game.cottonwood.stage==2 and game.bend_stop.stage==1)
	case_key(KEY_A)
	assert(ui.sheet.get_child(2).laid==[false,true,true])
	await capture("two-open")
	var view: Array = game.view_book.snapshot(game)
	var saved: Array = [s.funds,s.day,s.manifest.duplicate(),s.done,s.charter.dates.duplicate()]
	press("Two First Bells")
	var visit = game.special
	assert(visit and ui.page=="special" and visit.music.playing)
	assert(absf(visit.music.stream.get_length()-16.)<.01)
	game._process(.47)
	assert(game.cottonwood.plots.bell_angle>.4)
	await capture("bells-school")
	case_key(KEY_SPACE)
	game._process(4.)
	assert(visit.reading and visit.elapsed==.47 and not visit.music.playing)
	case_key(KEY_SPACE)
	game._process(4.)
	assert(visit.scene==1 and game.bend_stop.performing and game.cottonwood.plots.bell_angle==0.)
	await capture("bells-brass")
	game._process(4.16)
	assert(visit.scene==2 and game.cottonwood.plots.players.active and not game.bend_stop.performing)
	await capture("bells-pupils")
	game._process(4.)
	assert(visit.scene==3 and not game.cottonwood.plots.players.active)
	await capture("bells-valley")
	game._process(4.)
	assert(not game.special and ui.page=="atlas" and root.gui_get_focus_owner().text.begins_with("Two First Bells"))
	assert(game.view_book.snapshot(game)==view)
	press("Music of the valley")
	game.muted = true
	press("Two First Bells")
	game._process(.47)
	assert(not game.special.music.playing)
	case_key(KEY_ESCAPE)
	assert(not game.special and game.cottonwood.plots.bell_angle==0. and ui.page=="atlas_music")
	game.muted = false
	assert(saved==[s.funds,s.day,s.manifest,s.done,s.charter.dates])
	ui.close()

func check_star_relay():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.celebrated = true
	s.level = 4
	s.stamps = [3,3,3]
	s.day = 47
	s.register.leaves[6] = 13
	game.refresh()
	assert(ui.notes.collect(ui).any(func(entry): return "Tender stars" in entry[0]))
	ui.open("cab_index")
	press("A borrowed star")
	press("Tender stars")
	case_key(KEY_ESCAPE)
	assert(ui.cab_leaf==6 and ui.page=="notebook" and ui.reading_index)
	press("Tender stars")
	await capture("relay-start")
	press("Cottonwood  →  Red Bluff")
	press("Change the first train")
	assert(s.relay.first==-1)
	press("Red Bluff  →  Cottonwood")
	var bunker = game.cars[1].bunker
	for key in [1,5,6]:
		assert(s.relay.GLASS[key/3]+" tender star" in ui.notes.trains.errands(s,key/3,key%3))
		press("Preview    /")
		assert(ui.planner.selected==key and "Tender star" in ui.planner.notes.text)
		assert(s.manifest==[-1,-1])
		press("Book this trip")
		if s.done!=7: ui.choose(2)
		var before: Vector3 = bunker.colors
		ui.choose(3)
		assert(game.moving and bunker.colors==before)
		game._process(14.1)
		assert(bunker.colors==s.relay.inlays() and bunker.colors!=before)
		ui.open("relay")
		if key==1:
			await capture("relay-route")
			press("Play Mirror Waltz")
			assert(ui.page=="" and game.tender_mode and game.porch_music.playing)
			assert(is_equal_approx(s.relay.performance.get_length(),8.))
			ui.open("relay")
			press("Stop music")
			assert(not game.porch_music.playing and not s.relay.performance)
			game.reset_view()
			ui.open("relay")
	assert(not ui.notes.collect(ui).any(func(entry): return "Tender stars" in entry[0]))
	assert(bunker.colors==Vector3(1,2,3))
	await capture("relay-finish")
	press("Rotate colors")
	press("Reverse direction")
	assert(bunker.colors==Vector3(2,1,3))
	press("Play Mirror Waltz")
	var player = game.porch_music
	var master: AudioStreamWAV = load("res://audio/mirror.wav")
	assert(master.format==AudioStreamWAV.FORMAT_16_BITS and master.stereo and master.mix_rate==24000)
	assert(player.playing and player.stream==s.relay.performance and is_equal_approx(player.stream.get_length(),16.))
	var pcm := master.data
	var n := pcm.size()/4
	assert(player.stream.data==pcm.slice(n,n*2)+pcm.slice(0,n)+pcm.slice(n*2))
	ui.controls.hide()
	game.update_view()
	for i in 4:
		var glint: Vector3 = s.relay.shine(i*4.+.69,3)
		assert(glint.is_equal_approx([Vector3.RIGHT,Vector3.UP,Vector3.BACK,Vector3.ONE][i]))
		bunker.illuminate(glint)
		if i==3: await capture("relay-waltz")
	assert(s.relay.shine(16.,3)==Vector3.ZERO)
	game.toggle_sound()
	game._process(.01)
	assert(not player.playing and not s.relay.performance and bunker.glint==Vector3.ZERO)
	ui.open("relay")
	# A muted station still allows a silent ride.
	ui.controls.show()
	press("Ride beside the tender")
	assert(game.tender_mode and not game.scenery.cut_open)
	ui.controls.hide()
	game.update_view()
	await capture("relay-tender")
	game.yaw = -PI+.31
	game.update_view()
	assert(game.scenery.cut_open)
	await capture("relay-reverse")
	game.engine_view()
	assert(not game.scenery.cut_open)

func check_loads(yard):
	ui.open_yard()
	press("Long loads")
	assert(yard.coupled()==0)
	case_key(KEY_1)
	case_key(KEY_2)
	assert(ui.siding==0 and "two open spaces" in ui.yard_note and yard.moves==0)
	await capture("loads-full")
	case_key(KEY_H)
	assert(ui.yard_tip==Vector2i(0,2))
	await capture("loads-hint")
	case_key(KEY_1)
	await capture("loads-lift")
	case_key(KEY_3)
	assert(yard.tracks==["S","CS","CRR"] and yard.moves==1)
	press("Undo")
	press("Short siding")
	assert(yard.parked.has(yard.LONG_LOAD))
	press("Long loads")
	press("Redo")
	assert(yard.moves==1 and yard.tracks[2]=="CRR")
	for n in 7:
		if n>0: press("Next long load")
		assert(yard.coupled()==n%3)
		var prior: Mesh = game.street.toy.mesh
		if n==1: await capture("loads-pipe")
		if n==2: await capture("loads-mast")
		for j in yard.hint().z:
			var step: Vector3i = yard.hint()
			ui.pick_siding(step.x)
			ui.pick_siding(step.y)
		assert(yard.loads==n+1 and yard.moves==yard.minimum_moves())
		var toy = game.street.toy
		assert(toy.loads==mini(n+1,6) and (toy.mesh==prior)==(n>=6))
		assert(toy.mesh.get_surface_count()==1)
		if n==0: await capture("loads-done")
		if n==5:
			press("Visit the toy train")
			ui.controls.hide()
			game.update_view()
			await capture("loads-toy")
			game.reset_view()
			game.update_view()
			ui.controls.show()
			ui.open_yard()
	press("Short siding")
	# Return to a completed board so the next short siding is available.
	for j in yard.hint().z:
		var step: Vector3i = yard.hint()
		ui.pick_siding(step.x)
		ui.pick_siding(step.y)

func check_opening_days():
	game.free()
	game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	game.set_process(false)
	ui = game.desk
	var s = game.service
	s.level = 1
	s.day = 40
	s.stamps = [3,3,3]
	s.scales.rear = [5,14,22,5,5,19,6,10,26]
	var yard = s.yard
	yard.best = [3,4,5,7,8,10,11,13,15]
	yard.cleared = 6
	yard.perfect = 1
	yard.shows = 6
	yard.repairs.dates = [1,2,3,4,5,6]
	yard.relays = 6
	yard.short_runs = 6
	yard.loads = 5
	yard.start(yard.LONG_LOAD)
	for i in yard.minimum_moves():
		var step: Vector3i = yard.hint()
		assert(yard.move(step.x,step.y))
	game.build_shop(1)
	game.refresh()
	ui.open_yard()
	var days = yard.openings
	assert(not game.street.posters)
	press("Opening days")
	assert(ui.opening_town==2 and ui.opening_return=="yard")
	press("Edith    /")
	assert(days.active==2 and days.invite==0)
	press("Set aside")
	assert(days.active<0)
	case_key(KEY_ESCAPE)
	assert(ui.page=="yard" and root.gui_get_focus_owner().text.begins_with("Opening days"))
	press("Opening days")
	for i in 6:
		var town := i%3
		press(s.TOWNS[town])
		if i==0: await capture("opening-invite")
		press(days.OFFERS[town][0] if i<3 else days.GIFTS[town][0])
		var key: int = days.route()
		var text: String = days.task()
		assert(text in ui.notes.trains.errands(s,key/3,key%3))
		if i==3: await capture("opening-gift")
		press("Preview train")
		assert(ui.planner.selected==key and text in ui.planner.notes.text)
		if i==0: await capture("opening-plan")
		press("Book this trip")
		if not (s.done&4): ui.choose(2)
		ui.choose(3)
		assert(game.moving and game.street.toy.flags==days.pennants())
		game._process(14.1)
		assert(days.dates[i]==40+i)
		var wall = game.street.posters
		assert(wall.flags==days.pennants() and wall.towns.size()==mini(i+1,3))
		assert(wall.mesh.get_faces().size()==wall.towns.size()*6)
		var original = wall.mesh
		game.street.display_train(yard)
		assert(wall.mesh==original)
		ui.open("notes")
		assert(ui.notes.collect(ui).any(func(item): return item[0]==days.title()))
		days.read(ui,town)
		if i==0: await capture("opening-school")
		if i in [0,5]:
			if i==0: press("West wall")
			else: press("West Wall Polka")
			if i==0: case_key(KEY_SPACE)
			var song = game.polka
			assert(song and game.porch_music.stream==song.tune and game.porch_music.playing)
			assert(song.tune.get_length()==(8. if i==0 else 28.))
			assert(song.order==([0,6] if i==0 else [0,1,2,3,4,5,6]))
			assert(song.light(0.)==Vector2.ZERO)
			assert(song.light(.09).y>.95)
			assert(song.captions[0]=="Schoolhouse    •    Flute")
			if i==5:
				assert(song.captions[3]=="Apple seeds    •    Cornet")
				for n in [3,6]:
					var light: Vector2 = song.light(n*4.+.08)
					assert(light.x==n and light.y>.95)
					wall.material_override.set_shader_parameter("phrase",light)
					ui.update()
					assert(song.captions[n] in ui.instruction.text)
					await capture("wall-reply" if n==3 else "wall-trio")
			assert(song.light(song.tune.get_length())==Vector2.ZERO)
			case_key(KEY_SPACE)
			assert(not game.polka and not game.porch_music.playing)
			assert(wall.material_override.get_shader_parameter("phrase")==Vector2.ZERO)
			if i==0:
				game.toggle_sound()
				case_key(KEY_SPACE)
				assert(not game.polka)
				game.toggle_sound()
				case_key(KEY_SPACE)
				assert(game.polka)
				game.reset_view()
				game._process(.01)
				assert(not game.polka and not game.porch_music.playing)
				game.poster_view()
			game.update_view()
			assert(ui.guide.at_posters() and ui.guide.selected==town)
			for spot in 3:
				var hit: int = ui.guide.slot(ui.guide.hook(spot))
				assert(hit==(spot if spot in wall.towns else -1))
				var slip: int = ui.guide.slot(ui.guide.hook(spot,-.32))
				assert(slip==(spot if days.dates[spot+3] else -1))
			if i==5:
				await capture("opening-wall")
				game.build_shop(1)
				game.update_view()
				assert(game.street.posters.flags==days.pennants() and game.street.posters.towns==[0,1,2])
			case_key(KEY_RIGHT)
			assert(ui.guide.selected==0)
			case_key(KEY_ENTER)
			assert(ui.page=="openings" and ui.opening_town==0)
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.at_posters())
			case_key(KEY_SPACE)
			assert(game.polka)
			click_hook(town)
			assert(not game.polka and not game.porch_music.playing)
			assert(ui.page=="openings" and ui.opening_town==town)
			if i==0:
				case_key(KEY_ESCAPE)
				game.reset_view()
				game.update_view()
				ui.open("notes")
				days.read(ui,town)
		if i==2 or i==5:
			if i==5: await capture("opening-end")
			press("See the pennants")
			ui.controls.hide()
			game.update_view()
			await capture("opening-gold" if i==5 else "opening-flags")
			ui.controls.show()
			game.update_view()
			case_key(KEY_RIGHT)
			case_key(KEY_U)
			assert(ui.page=="openings" and ui.opening_town==1)
			case_key(KEY_ESCAPE)
			assert(ui.page=="" and ui.guide.at_toy())
			game.reset_view()
			game.update_view()
			ui.open("notes")
			days.read(ui,town)
	press("Sunday atlas")
	var atlas = days.atlas
	assert(ui.page=="class_map" and ui.sunday_cells.size()==6)
	await capture("sunday-puzzle")
	ui.sunday_cells[4].pressed.emit()
	assert(root.gui_get_focus_owner()==ui.sunday_cells[4])
	var draft: Array = atlas.board.duplicate()
	case_key(KEY_ESCAPE)
	assert(ui.page=="openings" and root.gui_get_focus_owner().text.begins_with("Sunday atlas"))
	press("Sunday atlas")
	assert(atlas.board==draft)
	for step in 4:
		if atlas.solved(): break
		press("Help me swap")
	assert(atlas.solved())
	await capture("sunday-solved")
	press("Print timetable")
	assert(atlas.sealed)
	await capture("sunday-trains")
	for i in 3:
		var key: int = atlas.route(i)
		var task: String = atlas.task()
		assert(task in ui.notes.trains.errands(s,key/3,key%3))
		press("Preview train")
		assert(ui.planner.selected==key and task in ui.planner.notes.text)
		if i==0: await capture("sunday-plan")
		press("Book this trip")
		if not (s.done&4): ui.choose(2)
		ui.choose(3)
		assert(game.moving)
		game._process(14.1)
		assert(atlas.dates.size()==i+1)
		ui.open("notes")
		assert(ui.notes.collect(ui).any(func(item): return item[0]==atlas.title()))
		ui.open("class_map")
	await capture("sunday-finish")
	press("Draw another sheet")
	assert(atlas.number==1 and not atlas.sealed and atlas.dates.is_empty())
	var bottom: Button = ui.sunday_cells[5]
	assert(bottom.get_node(bottom.focus_neighbor_bottom).text=="Help me swap one pair")
	await capture("sunday-second")
	press("Bound maps")
	assert(ui.page=="class_book" and ui.class_leaf==0 and atlas.bound()==1)
	await capture("sunday-book")
	assert(game.cottonwood.board.leaf==0)
	press("Hang by the school")
	assert(game.at_board() and "bound maps" in ui.instruction.text)
	var frame_mesh: Mesh = game.cottonwood.board.mesh
	assert(frame_mesh.get_surface_count()==1)
	var bounds: AABB = game.cottonwood.board.global_transform*frame_mesh.get_aabb()
	assert(bounds.position.z>1.45 and bounds.end.z<2.26 and bounds.end.x<22.25)
	assert(bounds.position.y< -.012 and bounds.end.y<1.6)
	ui.controls.hide()
	game.update_view()
	await capture("school-shade")
	ui.controls.show()
	game.update_view()
	case_key(KEY_U)
	assert(ui.page=="class_book" and ui.class_leaf==0)
	game.reset_view()
	game.update_view()
	assert("bound maps" not in ui.instruction.text)
	case_key(KEY_ESCAPE)
	assert(ui.page=="class_map" and root.gui_get_focus_owner().text=="Bound maps")
	for step in 4:
		if atlas.solved(): break
		press("Help me swap")
	press("Print timetable")
	for i in 3:
		press("Preview train")
		press("Book this trip")
		if not (s.done&4): ui.choose(2)
		ui.choose(3)
		game._process(14.1)
		ui.open("class_map")
	assert(atlas.bound()==2)
	press("Bound maps")
	assert(ui.class_leaf==1 and game.cottonwood.board.leaf==0)
	press("Hang by the school")
	assert(game.at_board() and game.cottonwood.board.leaf==1 and game.cottonwood.board.mesh==frame_mesh)
	assert(game.camera.is_position_in_frustum(game.cottonwood.board.FOCUS))
	case_key(KEY_U)
	assert(ui.class_leaf==1)
	game.reset_view()
	game.update_view()
	var map = ui.sheet.get_children().filter(func(node): return node.get_script()==preload("res://sound_map.gd")).front()
	var silent: bool = game.muted
	game.muted = true
	game.record_train = true
	press("Bees")
	assert(map.lit==1 and not map.voice.playing)
	for round_index in 3:
		var route: Array = map.WALKS[round_index]
		press("Listen")
		if round_index==0:
			map.set_process(false)
			await capture("three-walks")
			map.set_process(true)
		for step in route:
			assert(map.playing and map.lit==map.stops[step] and not map.voice.playing)
			press("Chain")
			assert(map.lit==map.stops[step])
			map._process(map.BEAT)
		assert(map.answering and map.lit==-1)
		press(map.SOUNDS[(map.stops[route[0]]+1)%3])
		assert(map.cursor==0 and atlas.echoes==round_index)
		for step in route: press(map.SOUNDS[map.stops[step]])
		assert(not map.answering and atlas.echoes==round_index+1)
		if round_index==0:
			press("Shade")
			press("Sounds")
			map = ui.sheet.get_children().filter(func(node): return node.get_script()==preload("res://sound_map.gd")).front()
			assert(map.walk==1)
	game.muted = false
	press("Listen")
	assert(map.voice.playing and map.walk==0)
	await create_timer(.15).timeout
	ui.close()
	assert(not map.voice.playing and not map.is_processing())
	game.record_train = false
	game.muted = silent
	game.toggle_sound()
	for frame in 4: await process_frame

func freight_counters() -> Array:
	for frame in 4: await RenderingServer.frame_post_draw
	var row := []
	for pass_type in [Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_TYPE_SHADOW]:
		for metric in [Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME]:
			row.append(root.get_render_info(pass_type,metric))
	return row

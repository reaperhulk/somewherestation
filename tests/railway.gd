extends SceneTree

# Runtime integration check. Use -- --integration to isolate the scene from player data.
func _init():
	call_deferred("check_trip")

func check_trip():
	var game = preload("res://station.tscn").instantiate()
	root.add_child(game)
	assert(not game.persist)
	assert(check_roof())
	assert(check_bay())
	assert(check_freight_bay(game))
	assert(check_goods_doors())
	assert(check_stage())
	assert(check_halt_frame())
	assert(check_wave(game))
	assert(check_cuffs())
	assert(check_steps(game))
	assert(check_hems(game))
	assert(check_contacts(game))
	assert(check_rack(game))
	assert(check_driver_detail(game))
	assert(check_planter_detail())
	assert(check_stones(game))
	assert(check_linkage(game))
	assert(check_hoist())
	game.set_process(false)
	var key := InputEventKey.new()
	key.pressed = true
	assert(game.tabletop.get_shader_parameter("scenery")==0.0)
	key.keycode = KEY_W
	key.shift_pressed = true
	game._unhandled_input(key)
	assert(game.follow and game.tender_mode)
	game.zoom_by(1.5)
	game.zoom_by(.5)
	assert(game.distance<3.)
	key.shift_pressed = false
	game._unhandled_input(key)
	assert(not game.tender_mode)
	assert(game.focus==game.SPOUT)
	game._unhandled_input(key)
	assert(game.focus==game.TANK)
	for target in [game.MILL,game.SAILS,game.SPOUT]:
		game._unhandled_input(key)
		assert(game.focus==target)
	assert(check_pump(game.scenery.pump))
	assert(check_cab_light(game))
	game.beside_cab(true)
	assert(game.scenery.cut_open)
	game.switch_crew()
	assert(not game.scenery.cut_open)
	game.switch_crew()
	assert(game.scenery.cut_open)
	game.zoom_by(.5)
	game.update_view()
	assert(not game.scenery.cut_open)
	game.zoom_by(2.)
	game.update_view()
	assert(game.scenery.cut_open)
	game.engine_view()
	assert(not game.scenery.cut_open)
	game.reset_view()
	game.update_view()
	assert(check_lanterns(game))
	game.reset_view()
	game.update_view()
	key.keycode = KEY_S
	key.meta_pressed = true
	game._unhandled_input(key)
	assert(game.tabletop.get_shader_parameter("scenery")==0.0)
	key.meta_pressed = false
	game._unhandled_input(key)
	assert(game.tabletop.get_shader_parameter("scenery")==1.0)
	assert(not game.follow and not game.street_mode and game.distance==16.3)
	key.keycode = KEY_D
	game._unhandled_input(key)
	assert(game.distance==10.8 and not game.follow)
	game._unhandled_input(key)
	assert(game.distance==5.9 and not game.follow)
	game._unhandled_input(key)
	assert(game.focus==game.OFFICE_FOCUS and game.distance==4.65)
	assert(game.camera.position.z<6.35)
	game._unhandled_input(key)
	assert(game.distance==10.8)
	var depot = game.scenery.depot_batches
	assert(not depot.is_empty())
	check_depot(game.scenery)
	key.keycode = KEY_P
	game._unhandled_input(key)
	assert(game.platform_mode and not game.street_mode and game.party.visible)
	var orbit := InputEventMouseMotion.new()
	orbit.button_mask = MOUSE_BUTTON_MASK_LEFT
	orbit.relative = Vector2(20,4)
	var heading: float = game.yaw
	game._unhandled_input(orbit)
	assert(game.yaw!=heading and game.platform_mode and game.platform_light.visible)
	var zoom := InputEventMagnifyGesture.new()
	zoom.factor = 2.0
	game._unhandled_input(zoom)
	game._unhandled_input(orbit)
	assert(game.distance==3.5 and game.platform_mode and game.platform_light.visible)
	for batch in depot:
		assert(batch.visible_instance_count==depot[batch] and depot[batch]<batch.instance_count)
	game._unhandled_input(key)
	assert(not game.platform_mode)
	check_depot(game.scenery)
	key.keycode = KEY_H
	game._unhandled_input(key)
	assert(not game.desk.controls.visible)
	var saved_yaw: float = game.yaw
	var saved_focus: Vector3 = game.focus
	var saved_distance: float = game.distance
	key.keycode = KEY_RIGHT
	game._unhandled_input(key)
	assert(game.yaw<saved_yaw and game.focus==saved_focus)
	key.shift_pressed = true
	game._unhandled_input(key)
	assert(game.focus!=saved_focus)
	var shifted: Vector3 = game.focus
	orbit.shift_pressed = true
	orbit.relative = Vector2(-16,0)
	game._unhandled_input(orbit)
	assert(game.focus.is_equal_approx(saved_focus) and shifted!=game.focus)
	orbit.shift_pressed = false
	key.shift_pressed = false
	key.keycode = KEY_EQUAL
	key.meta_pressed = true
	game._unhandled_input(key)
	assert(game.distance==saved_distance)
	key.meta_pressed = false
	game._unhandled_input(key)
	assert(game.distance<saved_distance)
	key.keycode = KEY_MINUS
	game._unhandled_input(key)
	assert(is_equal_approx(game.distance,saved_distance))
	key.keycode = KEY_ESCAPE
	game._unhandled_input(key)
	assert(game.desk.controls.visible and game.desk.page=="")
	var pinch := InputEventMagnifyGesture.new()
	pinch.factor = 2.0
	var start: float = game.distance
	game._unhandled_input(pinch)
	assert(game.distance==start/2.0)
	var drag := InputEventPanGesture.new()
	drag.delta = Vector2(10000,0)
	game._unhandled_input(drag)
	assert(abs(game.focus.x)==16)
	game.reset_view()
	check_clearance(game)
	check_mail_clearance()
	assert(game.cars[0].metalwork.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var metal = game.cars[0].metalwork
	var casting: Mesh = metal.casting
	assert(casting.get_surface_count()==1)
	var brass := casting.get_faces()
	var stack := 25*16
	var rivets := 16*4
	var domes := 2*16*19
	var bell_faces := 20*33+8*6+2*(8*13+12*5+6*5)+18
	var distant_faces := 8*11+4*6+2*5*3+18
	var fittings := stack+rivets+domes+bell_faces
	var band := 0
	var roof := fittings+12*18+20*19
	var pipes := roof+222
	var far: PackedVector3Array = metal.distant.get_faces()
	var far_bell := 19*12+2*10*19
	var far_roof := far_bell+distant_faces+12*6+12*19
	assert(far.size()==(far_roof+222+42+8*5+54)*3 and metal.distant.get_surface_count()==1)
	assert(distant_faces<=160)
	# The bell swings about the cross pin. Check both meshes against
	# the boiler crown, the posts and the two neighbouring fittings.
	for casting_mesh in [casting,metal.distant]:
		var data: Array = casting_mesh.surface_get_arrays(0)
		var count := 0
		for i in data[Mesh.ARRAY_VERTEX].size():
			var tag: float = data[Mesh.ARRAY_COLOR][i].a
			if tag>.51: continue
			var v: Vector3 = data[Mesh.ARRAY_VERTEX][i]
			assert(absf(v.z)<=.111)
			var pivot: Vector3 = game.engine_bell.PIN
			for step in range(-8,9):
				var angle: float = game.engine_bell.SWING if tag>.25 else -game.engine_bell.LAG
				var point := pivot+(v-pivot).rotated(Vector3.BACK,angle*step/8.)
				assert(point.y>1.657 and point.x>-.995 and point.x<-.625)
			count += 1
		assert(count>40)
	assert(far.slice(far_roof*3,(far_roof+222)*3)==brass.slice(roof*3,pipes*3))
	for i in range(0,far.size(),3):
		assert(Plane(far[i],far[i+1],far[i+2]).normal.is_normalized())
		if i>=(far_bell+distant_faces)*3 and i<(far_bell+distant_faces+12*6)*3:
			assert(is_equal_approx(far[i].x,-1.62))
	assert(metal.distant.surface_get_material(0)==casting.surface_get_material(0))
	assert(casting.surface_get_material(0).get_shader_parameter("badge")==preload("res://art/round_seven.svg"))
	for shell in [casting,metal.distant]:
		var surface: Array = shell.surface_get_arrays(0)
		var tags: PackedColorArray = surface[Mesh.ARRAY_COLOR]
		var marked := 0
		# One shared row per brass crown. Only the close red barrels
		# should carry the lining tag, clear of the swinging bell.
		var joins := 0
		var jacket := 0
		var enamel := 0
		var screen := 0
		for i in tags.size():
			var p: Vector3 = surface[Mesh.ARRAY_VERTEX][i]
			if absf(tags[i].a-metal.STACK_MESH)<.005:
				var radius := Vector2(p.x+1.18,p.z).length()
				assert(is_equal_approx(p.y,2.208) and p.y<preload("res://plume.gd").STACK.y)
				assert(radius<.00001 or is_equal_approx(radius,.141))
				assert(surface[Mesh.ARRAY_NORMAL][i].y>.999)
				screen += 1
			var axis := Vector3(-.45 if p.x<-.1525 else .145,1.876,0.)
			if is_equal_approx(p.y,1.992):
				var n: Vector3 = surface[Mesh.ARRAY_NORMAL][i]
				assert(n.dot((p-axis).normalized())>.999)
				joins += 1
			if absf(tags[i].a-metal.JACKET)<.005:
				var offset: Vector3 = p-metal.PUMP
				assert(is_equal_approx(Vector2(offset.x,offset.z).length(),.089))
				assert(is_equal_approx(offset.y,.323) or is_equal_approx(offset.y,.468))
				jacket += 1
			if absf(tags[i].a-metal.DOME_ENAMEL)<.005:
				assert(is_equal_approx(p.y,1.711) or is_equal_approx(p.y,1.873))
				assert(is_equal_approx(Vector2(p.x-axis.x,p.z).length(),.161))
				enamel += 1
		assert(screen==(17 if shell==casting else 0))
		assert(joins==(32 if shell==casting else 20))
		assert(enamel==(64 if shell==casting else 0))
		assert(jacket==(24 if shell==casting else 0))
		var crown_indices := 0
		var lid_indices := 0
		for index in surface[Mesh.ARRAY_INDEX]:
			if absf(tags[index].a-metal.CAB_TIN)<.002:
				var pos: Vector3 = surface[Mesh.ARRAY_VERTEX][index]
				if pos.y>2.1:
					assert(is_equal_approx(pos.y,2.146) and absf(pos.x-1.)<.268 and absf(pos.z)<.193)
					lid_indices += 1
				else:
					assert(absf(pos.x-1.)<.666 and absf(pos.z)<=.625)
					assert(is_equal_approx(pos.y,metal.crown(pos.z).y))
					crown_indices += 1
			if absf(tags[index].a-metal.NUMBER_FACE)>.005: continue
			var local: Vector3 = surface[Mesh.ARRAY_VERTEX][index]-Vector3(-1.649,1.19,0)
			assert(absf(local.x)<.0001 and local.length()<.0851)
			marked += 1
		assert(crown_indices==48)
		assert(lid_indices==6)
		assert(marked==3*(20 if shell==casting else 12))
	var per_side := 136+48+60+96
	var bezel := pipes+2*per_side
	var runners := bezel+24*18+8*18
	var strip := 14+6*18
	var link_start := runners+2*strip
	var pipe_start := link_start+120+8*11
	var guide_start := pipe_start+290+80
	var hood_start := guide_start+72
	var rail_start := hood_start+12*9
	var per_rail := 42+4*72+3*30
	var pump_start := rail_start+2*per_rail
	# Check the hood against the maximum radius of the stack band.
	for hood in [brass.slice(hood_start*3,rail_start*3),far.slice(-(54+40)*3,-54*3)]:
		for point in hood:
			assert(point.x < -1.18-.298-.016 and point.y>1.95 and point.y<2.062)
	# Sweep the steel arm and end cap past the crown and the fixed fairlead.
	var arm := brass.slice((pipe_start+290+42)*3,(guide_start-8)*3)
	var pin: Vector3 = metal.VALVE_PIN
	var travel := INF
	for step in 34:
		var rotation := Basis(Vector3.BACK,.01*step)
		var eye: Vector3 = pin+rotation*(metal.VALVE_EYE-pin)
		var cord: Vector3 = metal.GUIDE-eye
		assert(cord.length()<travel and cord.x>.04)
		# The .006 radius cord clears the .011 radius lip .005 ahead of the guide.
		assert(.005*absf(cord.y)+.006*cord.length()<.011*cord.x)
		travel = cord.length()
		for point in arm:
			var pos := pin+rotation*(point-pin)
			assert(pos.x<.325)
			if pos.y<2.042:
				var crown := lerpf(.185,.147,clampf(inverse_lerp(1.922,1.992,pos.y),0.,1.))
				assert(Vector2(pos.x-pin.x,pos.z).length()>crown)
	var pump_body := 12*65
	var nuts := 6*18
	var compressor := pump_body+nuts+48+24+48+72+36+60
	var covers := pump_start+compressor
	var per_cover := 12*9+6*3+8*6*3
	assert(brass.size()/3==covers+2*per_cover)
	for bank in 2:
		var cover_start := covers+bank*per_cover
		var cover_center: Vector3 = metal.BORE*Vector3(1,1,2*bank-1)+Vector3.LEFT*metal.BARREL.y*.5
		var cover_heads := 0
		for v in brass.slice(cover_start*3,(cover_start+per_cover)*3):
			var offset: Vector3 = v-cover_center
			assert(offset.x<=.00001 and offset.x>=-.0261)
			var face_offset := Vector2(offset.y,offset.z)
			if face_offset.length()<.05: continue
			var slot := posmod(roundi(face_offset.angle()*8/TAU),8)
			assert(face_offset.distance_to(Vector2.from_angle(slot*TAU/8)*.38*metal.BARREL.x)<.0111)
			assert(face_offset.length()<metal.BARREL.x*.5*cos(PI/12))
			cover_heads |= 1<<slot
		assert(cover_heads==255)
	# Every head must fit on the flat flange, outside the central oil cup.
	var head_start := pump_start+pump_body
	for v in brass.slice(head_start*3,(head_start+nuts)*3):
		var offset: Vector3 = v-metal.PUMP
		var radius := Vector2(offset.x,offset.z).length()
		assert(radius>.056 and radius<.102*cos(PI/12))
		assert(is_equal_approx(offset.y,.491) or is_equal_approx(offset.y,.502))
	# The collar stays between the gland faces even at maximum lift.
	var collar := head_start+nuts
	for v in brass.slice(collar*3,(collar+48)*3):
		var offset: Vector3 = v-metal.PUMP
		assert(offset.y>.245 and offset.y+.035<.309)
		assert(Vector2(offset.x,offset.z).length()<.076-.012)
	# Both casts sit on the running board and fit inside the valve chest width.
	for points in [far.slice(-54*3),brass.slice(pump_start*3,covers*3)]:
		var bounds := AABB(points[0],Vector3.ZERO)
		for v in points: bounds = bounds.expand(v)
		assert(is_equal_approx(bounds.position.y,.966) and bounds.end.y>1.49)
		assert(bounds.end.z<.738 and bounds.position.z>.32)
		assert(bounds.position.x > -1.4 and bounds.end.x<.53)
	# The end of the air line must enter the cab front, inside its side wall.
	var joint := AABB(brass[covers*3-1],Vector3.ZERO)
	for point in brass.slice((covers-36)*3,covers*3):
		if point.x>.50: joint = joint.expand(point)
	var socket := joint.get_center()
	assert(socket.x>.50 and socket.z<.525 and socket.y>1.22)
	var seam := {}
	var screws := 0
	var peak := 0.
	var eaves := 0
	var bolts := PackedInt32Array()
	bolts.resize(12)
	for i in range(0,brass.size(),3):
		var triangle := Plane(brass[i],brass[i+1],brass[i+2])
		assert(triangle.normal.is_normalized())
		for j in 3:
			var v := brass[i+j]
			assert(v.is_finite())
			if i>=stack*3 and i<(stack+rivets)*3:
				var offset := v-Vector3(-1.18,2.07,0.)
				assert(absf(offset.y)<0.02 and triangle.normal.dot(offset)>0.)
				offset.y = 0.
				assert(offset.length()>0.29 and offset.length()<0.302)
				band |= 1<<posmod(floori(Vector2(offset.x,offset.z).angle()*16/TAU),16)
			elif i>=pump_start*3:
				if i<head_start*3:
					assert(Vector2(v.x-metal.PUMP.x,v.z-metal.PUMP.z).length()<.107)
			elif i>=rail_start*3:
				var outward := v.z*(-1 if i<(rail_start+per_rail)*3 else 1)
				assert(outward>.35 and outward<.45)
				if v.y>1.3:
					assert(v.y>1.405 and v.y<1.46)
					assert(outward<metal.PUMP.z-.106)
				else:
					assert(absf(v.y-1.155)<.029 and outward>.408)
			elif i>=hood_start*3:
				assert(Vector2(v.x+1.59,v.z).length()<=.0941)
			elif i>=(pipe_start+290)*3:
				assert(v.x>.115 and v.x<.34 and v.y>1.93 and v.y<2.14 and v.z>0. and v.z<.21)
			elif i>=pipe_start*3:
				assert(Vector2(v.x-metal.WHISTLE.x,v.z).length()<.077)
				assert(v.y>=2.038 and v.y<=2.409)
			elif i>=link_start*3:
				if i<(link_start+120)*3:
					# The link clears the slats, the lower lip and the rails.
					assert(v.y>.78 and v.y<.81 and absf(v.z)<.053)
					assert(v.x> -2.07 and v.x< -1.917)
					if v.x> -1.921: assert(absf(v.z)>.025)
				else:
					assert(v.y>.851 and v.y<.907 and absf(v.z)<.03 and absf(v.x+1.866)<.03)
			elif i>=runners*3:
				var side := -1 if i<(runners+strip)*3 else 1
				assert(v.y>=.242 and v.y<=.319 and v.z*side>=0. and absf(v.z)<.70)
				var face := Vector3(-.657,0,side*.377).normalized()
				var depth := face.dot(v-Vector3(-2.18,.281,0))
				assert(depth>.015 and depth<.055)
				if v.z==0.:
					if side<0: seam[v] = false
					else:
						assert(seam.has(v))
						seam[v] = true
			elif i>=bezel*3:
				var offset: Vector3 = v-metal.GLASS
				var radial := Vector2(offset.z,offset.y)
				assert(offset.x>=-.0111 and offset.x<=.0341)
				assert(radial.length()>=.1179 and radial.length()<=.1661)
				if i>=(bezel+24*18)*3:
					var slot := posmod(floori(radial.angle()*8/TAU),8)
					var center := Vector2.from_angle((slot+.5)*TAU/8)*.139
					assert(radial.distance_to(center)<.0071 and offset.x<=-.0049)
					screws |= 1<<slot
			elif i>=pipes*3:
				var side := -1 if i<(pipes+per_side)*3 else 1
				assert(v.y>0.60+game.mechanism.RADIUS and v.y<1.284)
				assert(v.z*side>0.38 and v.z*side<0.54)
				assert(v.x>=-.80 and v.x<=.511)
			elif i>=roof*3:
				assert(v.x>=0.334 and v.x<=1.666 and absf(v.z)<0.64)
				assert(v.y>=1.897 and v.y<2.15)
				peak = maxf(peak,v.y)
				if absf(v.z)>0.63: eaves |= 1 if v.z<0 else 2
			elif i>=(fittings+12*18)*3:
				var radius := Vector2(v.z,v.y-1.19).length()
				assert(radius<=0.353 and v.x>=-1.656 and v.x<=-1.559)
				if radius<0.085: assert(is_equal_approx(v.x,-1.649))
				if radius>0.246 and radius<0.318: assert(is_equal_approx(v.x,-1.598))
			elif v.x< -1.59:
				var radial := Vector2(v.z,v.y-1.19)
				var slot := posmod(roundi(radial.angle()*12/TAU),12)
				var center := Vector2.from_angle(slot*TAU/12)*0.28
				assert(radial.distance_to(center)<0.0241 and v.x>=-1.621)
				bolts[slot] += 1
			else:
				assert(v.y<2.28 and v.y>1.5 and absf(v.z)<0.3)
	assert(seam.size()==6 and not false in seam.values())
	assert(band==0xffff and screws==0xff)
	assert(eaves==3 and is_equal_approx(peak,2.146))
	for count in bolts: assert(count==18*3)
	var cylinders := 0
	var lamps := 0
	var engine = preload("res://model.gd").new()
	engine.fittings()
	var straps := 0
	var plates := []
	var chests := []
	var cases := 0
	for box in engine.groups[0]:
		var strap: Transform3D = box[0]
		if box[2].r==49:
			var chest := strap*AABB(-Vector3.ONE*.5,Vector3.ONE)
			var side := signf(strap.origin.z)
			var drive = game.mechanism
			# The lower casting seats on the drum. Leave the whole
			# gilded panel above its crown and below the board.
			var crown: float = drive.BORE.y+drive.BARREL.x*.5
			assert(chest.position.y<crown and chest.end.y>=.94-.056*.5)
			assert(absf(strap.origin.z)+chest.size.z*.5>drive.BORE.z)
			assert(strap.origin.y-.018-.042>crown)
			assert(strap.origin.y-.018+.042<.94-.056*.5)
			assert(is_equal_approx(strap.origin.x,drive.BORE.x))
			assert(chest.size.x*.5-.036>.143)
			chests.append(side)
		if box[2].r==48:
			# A single flush-backed casting per side, clear of tire and sill.
			assert(box[2].a==2 and box[2].b==strap.origin.z)
			var plate := strap*AABB(-Vector3.ONE*.5,Vector3.ONE)
			assert(plate.position.y>.60+engine.Motion.RADIUS)
			assert(plate.end.y<1.23-.048*.5)
			assert(plate.has_point(Vector3(1.03,1.112,signf(strap.origin.z)*.525)))
			plates.append(signf(strap.origin.z))
		if is_equal_approx(strap.origin.y,1.938) and strap.origin.x< -1.5:
			var lid := strap*AABB(-Vector3.ONE*.5,Vector3.ONE)
			var stack_radius := lerpf(.158,.298,inverse_lerp(1.87,2.045,lid.end.y))
			assert(lid.end.x < -1.18-stack_radius-.01)
			assert(lid.has_point(Vector3(-1.59,1.951,0.)))
		if box[2].r==46:
			cases += 1
			assert(strap.origin.is_equal_approx(Vector3(-1.590,1.758,0)))
			assert(strap.basis.z.is_equal_approx(Vector3.BACK*0.371))
		if strap.origin.x> -1.6 or strap.basis.z.length()<0.2: continue
		assert(box[2].r==2)
		var bounds := strap*AABB(-Vector3.ONE*0.5,Vector3.ONE)
		for slot in 12:
			var center := Vector2.from_angle(slot*TAU/12)*0.28
			assert(not bounds.grow(0.024).has_point(Vector3(-1.61,1.19+center.y,center.x)))
		straps += 1
	assert(straps==2 and cases==1 and plates==[-1.,1.] and chests==plates)
	var start_cores: int = engine.groups[0].size()
	engine.dome_cores()
	assert(engine.groups[0].size()==start_cores+2)
	for box in engine.groups[0].slice(start_cores):
		var core: Transform3D = box[0]
		var top := core*(Vector3.ONE*0.5)
		var radius := lerpf(.185,.147,inverse_lerp(1.922,1.992,top.y))
		# Use the inscribed circle of the sixteen-sided crown.
		assert(top.y>=1.922 and top.y<1.992)
		assert(Vector2(top.x-core.origin.x,top.z).length()<radius*cos(PI/16))
	for drum in engine.groups[1]:
		if drum[2].r==34:
			var bore: Transform3D = drum[0]
			var drive = game.mechanism
			assert(bore.origin.abs().is_equal_approx(drive.BORE.abs()))
			assert(bore.basis.y.is_equal_approx(Vector3.LEFT*drive.BARREL.y))
			# Leading wheels are 0.16 wide, centered 0.465 from the frame.
			assert(absf(bore.origin.z)-bore.basis.z.length()*0.5>0.465+0.08)
			cylinders |= 1 if bore.origin.z<0 else 2
		if drum[2].r==6:
			lamps += 1
			var barrel: Transform3D = drum[0]
			assert((barrel*(Vector3.UP*0.5)).is_equal_approx(metal.GLASS))
	engine.groups[0].clear()
	engine.pilot()
	var faces := 0
	var slats := 0
	for box in engine.groups[0]:
		if box[2].r==engine.PILOT_SLAT: slats += 1
		if box[2].r!=55: continue
		var frame: Transform3D = box[0]
		if frame.basis.z.length()<0.2:
			assert(frame.origin.is_equal_approx(Vector3(-1.828,0.795,0)))
			faces |= 1
		else:
			assert(frame.origin.is_equal_approx(Vector3(-1.692,0.75,0)))
			assert(frame.basis.z.length()>2.0*(0.58+0.029))
			faces |= 2
	assert(faces==3 and slats==13 and engine.groups[0].size()==20)
	engine.free()
	assert(lamps==1 and cylinders==3)
	key.keycode = KEY_N
	game._unhandled_input(key)
	assert(game.follow and game.distance==6.6 and game.pitch==0.11)
	key.keycode = KEY_B
	game._unhandled_input(key)
	assert(game.focus.distance_to(Vector3(-11.36,0.27,2.37))<0.01)
	game._unhandled_input(key)
	assert(game.focus==game.CREEK and game.distance==8.05)
	game._unhandled_input(key)
	assert(game.focus==game.APPROACH and game.distance==4.25)
	game.zoom_by(0.1)
	assert(game.focus==game.APPROACH and game.distance==0.95)
	game._unhandled_input(key)
	assert(game.focus==game.TRESTLE)
	key.keycode = KEY_E
	game._unhandled_input(key)
	assert(game.tunnel.visible and game.focus.x>11 and not game.street_mode)
	key.keycode = KEY_F
	game._unhandled_input(key)
	assert(game.follow)
	assert(not game.scenery.mesas.visible)
	var whistle = game.rail_sound
	assert(whistle.valve.position==metal.WHISTLE)
	check_whistle(game)
	assert(whistle.valve.get_parent()==game.cars[0] and whistle.wall.get_parent()==whistle)
	game.record_train = true
	var bell = game.engine_bell
	assert(bell.get_parent()==game.cars[0] and bell.position==bell.PIN)
	key.keycode = KEY_X
	key.shift_pressed = true
	key.meta_pressed = true
	game._unhandled_input(key)
	assert(bell.strokes==0)
	key.meta_pressed = false
	game._unhandled_input(key)
	assert(bell.strokes==2)
	bell.advance(0.239,true)
	assert(not bell.playing and bell.hits==0)
	bell.advance(0.002,true)
	assert(bell.playing and bell.hits==1)
	game._unhandled_input(key)
	assert(bell.hits==1 and bell.strokes==2)
	bell.pull(true)
	assert(bell.strokes==5)
	bell.stop()
	bell.advance(0.48,false)
	assert(bell.hits==2 and not bell.playing)
	bell.advance(6.,true)
	assert(bell.strokes==0 and not bell.playing)
	key.shift_pressed = false
	key.meta_pressed = true
	game._unhandled_input(key)
	key.meta_pressed = false
	key.echo = true
	game._unhandled_input(key)
	key.echo = false
	game.desk.open("menu")
	game._unhandled_input(key)
	game.desk.close()
	assert(not whistle.valve.playing and not whistle.wall.playing)
	game._unhandled_input(key)
	assert(whistle.valve.stream==preload("res://audio/greeting.wav") and whistle.wall.playing)
	game.whistle()
	game._unhandled_input(key)
	assert(whistle.valve.stream==preload("res://audio/whistle.wav"))
	assert(whistle.wall.stream==preload("res://audio/whistle_echo.wav"))
	var cliff: Vector3 = whistle.wall.global_position
	var start_position: Vector3 = whistle.valve.global_position
	var parked: Vector3 = game.cars[0].position
	game.cars[0].position += Vector3.LEFT*4
	assert(whistle.wall.global_position==cliff and whistle.valve.global_position.distance_to(start_position)>1)
	game.cars[0].position = parked
	key.keycode = KEY_M
	game._unhandled_input(key)
	assert(game.muted)
	game.whistle()
	assert(not whistle.valve.playing and not whistle.wall.playing)
	game.record_train = false
	key.keycode = KEY_L
	game._unhandled_input(key)
	game._process(3.0)
	assert(game.evening==1 and game.lamps[0].visible)
	var coach = game.cars[2].boxes.mesh.material
	assert(coach.get_shader_parameter("travelers")==preload("res://art/travelers.svg"))
	assert(coach.get_shader_parameter("travelers").get_size()==Vector2(768,640))
	var portraits := Image.new()
	assert(portraits.load_svg_from_string(FileAccess.get_file_as_string("res://art/travelers.svg")) == OK)
	for seat in 8:
		var colors := {}
		var origin := Vector2i(seat % 4 * 192, floori(seat / 4.0) * 320)
		assert(portraits.get_pixelv(origin).a == 0.0)
		for y in range(0,320,8):
			for x in range(0,192,8):
				var sample := portraits.get_pixelv(origin + Vector2i(x,y))
				if sample.a > 0.95: colors[sample.to_html(false)] = true
		assert(colors.size() >= 6)
	for town in 3:
		for group in 3:
			var seating: Vector4 = game.party.profiles(game.service.PEOPLE[town][group])
			for i in 4: assert(int(seating[i]) in range(8))
	assert(game.party.profiles("Mrs. Reed’s pupils")==Vector4(7,1,2,7))
	assert(game.party.profiles("Dr. Chen & the nurses")==Vector4(6,1,3,6))
	assert(game.party.profiles("Mr. Bell’s brass band")==Vector4(4,0,4,3))
	assert(game.party.dedication_profiles(game.service,[-1,-1,-1])==Vector4(0,1,2,3))
	for town in 3:
		for request in 3:
			var picks := [-1,-1,-1]
			picks[town] = town*3+request
			var expected := Vector4(0,1,2,3)
			expected[town] = game.party.profiles(game.service.PEOPLE[town][request]).x
			assert(game.party.dedication_profiles(game.service,picks)==expected)
	assert(not coach.get_shader_parameter("occupied") and coach.get_shader_parameter("dusk")==1.0)
	assert(game.tabletop.get_shader_parameter("dusk")==1.0)
	# Keep the deck on screen for boarding and lift it away for Main Street.
	var scenery = game.scenery
	assert(scenery.depot_batches[scenery.mail_batch]==scenery.before_boardwalk+1)
	assert(scenery.goods_light.visible and not scenery.goods_light.shadow_enabled)
	scenery.cutaway(true)
	assert(not scenery.goods_light.visible)
	scenery.light_goods(1.)
	assert(not scenery.goods_light.visible)
	assert(scenery.mail_batch.mesh.material.get_shader_parameter("platform_cutaway"))
	assert(scenery.mail_batch.visible_instance_count==scenery.before_boardwalk+1)
	scenery.cutaway(true,false)
	assert(not scenery.platform.flag.visible)
	assert(scenery.platform.parts[1].visible_instance_count<=scenery.platform.bezel)
	assert(scenery.depot_only.size()==4)
	assert(not scenery.smoke.visible and scenery.smoke.multimesh.instance_count==1)
	assert(scenery.smoke.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	assert(scenery.flues[0].is_equal_approx(Vector3(-1.14,3.46,3.72)))
	assert(game.woodsmoke.get_shader_parameter("dusk")==1.)
	assert(game.ribbon.get_faces().size()==24*3)
	for node in scenery.depot_only:
		assert(not node.visible and node.multimesh.visible_instance_count==0)
	assert(scenery.mail_batch.visible_instance_count==scenery.before_boardwalk)
	scenery.cutaway(false)
	assert(not scenery.mail_batch.mesh.material.get_shader_parameter("platform_cutaway"))
	for node in scenery.depot_only: assert(node.visible)
	assert(scenery.goods_light.visible)
	assert(scenery.smoke.visible)
	var platform = game.scenery.platform
	assert(platform.parts[1].visible_instance_count>platform.bezel and platform.hour_for(5)==1)
	var dial: Texture2D = platform.parts[1].mesh.surface_get_material(0).get_shader_parameter("dial")
	assert(dial==preload("res://art/dial.png") and dial.get_image().has_mipmaps())
	assert(platform.minute==540 and platform.raise_angle<0.2)
	assert(platform.staff<game.scenery.mail_sizes[0])
	assert(platform.flag.visible and platform.flag.mesh.get_faces().size()==72*3)
	assert(platform.flag.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	var origin: Vector3 = game.cars[0].position
	var smoke = game.mechanism.smoke
	assert(smoke.top_level and smoke.pulses==0 and smoke.drains==0)
	smoke.configure(0)
	assert(smoke.multimesh.visible_instance_count==24)
	smoke.configure(1)
	assert(smoke.multimesh.visible_instance_count==32)
	var before: float = game.mechanism.phase
	for action in 4:
		game.act(action)
	assert(coach.get_shader_parameter("occupied"))
	assert(bell.strokes==4)
	var checked_bank := false
	for step in 140:
		game._process(0.1)
		assert(smoke.pulses==game.mechanism.last_beat)
		if not checked_bank and game.focus.x < -11.8 and absf(game.focus.z)<0.4:
			# Check clearance on the outer bank and the original pitch inside.
			var bank_yaw: float = game.yaw
			game.yaw = -0.55
			game.update_view()
			assert(game.camera.position.y-game.focus.y>5.6)
			game.yaw += PI
			game.update_view()
			assert(is_equal_approx(game.camera.position.y-game.focus.y,10*sin(game.pitch)))
			game.yaw = bank_yaw
			game.update_view()
			checked_bank = true
		if step==26:
			assert(bell.hits==4 and bell.strokes==0)
		if step==21:
			assert(platform.glance==1.0 and game.cars[0].position.x<platform.NECK.x)
		if step==41:
			assert(platform.glance>0.5 and platform.glance<0.65)
			assert(platform.raise_angle>1.6 and absi(platform.minute-558)<=1)
		if step==69:
			assert(platform.raise_angle<0.2 and absi(platform.minute-570)<=1)
		assert(not game.tunnel.visible)
		assert(is_equal_approx(game.camera.position.distance_to(game.focus),10.0))
		assert(game.cars[0].position.distance_to(game.cars[1].position)<3.0)
	game._process(0.1)
	assert(not game.moving and game.cars[0].position.is_equal_approx(origin))
	assert(not coach.get_shader_parameter("occupied"))
	assert(platform.glance==0.0)
	assert(platform.minute==600 and platform.raise_angle<0.2)
	var path_length: float = game.path.get_baked_length()
	var rolling_distance: float = (game.mechanism.phase-before)*game.mechanism.RADIUS
	assert(is_equal_approx(rolling_distance,path_length))
	assert(checked_bank)
	assert(smoke.drains>0 and smoke.drains<=8)
	var count: int = smoke.pulses
	game._process(0.24)
	assert(smoke.pulses==count)
	game.reset_view()
	assert(game.scenery.mesas.visible)
	# Send real key presses through the focused controls on day two.
	await send_key(KEY_R)
	var ui = game.desk
	assert(ui.page=="planner" and ui.planner.selected==6)
	await send_key(KEY_UP)
	await send_key(KEY_RIGHT)
	assert(ui.planner.selected==4 and game.service.manifest==[-1,-1])
	await send_key(KEY_TAB)
	assert(root.gui_get_focus_owner()==ui.planner.confirm)
	await send_key(KEY_ENTER)
	assert(ui.page=="" and game.service.manifest==[1,1] and not game.moving)
	await send_key(KEY_G)
	assert(ui.page=="register" and root.gui_get_focus_owner()==ui.logbook.days[0])
	await send_key(KEY_TAB)
	assert(root.gui_get_focus_owner()==ui.logbook.preview)
	await send_key(KEY_ENTER)
	assert(ui.page=="planner" and ui.planner.selected==0)
	assert(game.service.manifest==[1,1])
	await send_key(KEY_ESCAPE)
	assert(ui.page=="")
	# A full shelf only accepts freight after the matching passengers
	# collect its old loan. Revising just the passenger ticket updates the ramp.
	var books = game.service.library
	books.funded = true
	books.held[1] = 0
	assert(books.pack(2))
	game.refresh()
	game._process(0.7)
	assert(game.cargo.parcel==2)
	assert(check_trucks(game))
	assert(check_rolling(game))
	for item in 6:
		game.cargo.prepare(game.loading[1].request,2,item)
		assert(game.cargo.parcel==2 and game.cargo.belonging==item)
		assert(check_trucks(game,3))
		if item==0: assert(check_swivels(game))
	assert(check_north_trucks(game))
	assert(check_mail_cart(game))
	# On a combined trip the book rides on the cider cask. The first
	# shipment and the third cart's return tray stay in place.
	game.cargo.prepare("Survey stakes",2,0,1)
	assert(game.cargo.parcel==2 and game.cargo.belonging==0 and game.cargo.cider==1)
	assert(check_trucks(game,3))
	var crate: Array = game.cargo.actors[1][2]
	assert(crate.size()==24)
	for piece in crate:
		var local: Transform3D = piece[2]
		assert(local.origin.y+local.basis.y.length()/2<0.42)
	game.cargo.prepare(game.loading[1].request,2)
	var elapsed: float = game.loading[1].elapsed
	ui.reserve(0,2)
	assert(game.cargo.parcel==-1 and game.loading[1].elapsed==elapsed)
	assert(books.packed==2 and books.held[1]==0)
	ui.reserve(0,1)
	assert(game.cargo.parcel==2 and game.loading[1].elapsed==elapsed)
	assert(books.pack(1))
	game.refresh()
	assert(game.cargo.parcel==1)
	game.platform_view(1)
	assert(game.platform_light.visible and not game.platform_light.shadow_enabled)
	game.reset_view()
	assert(not game.platform_light.visible)
	var crane = game.scenery.crane
	assert(crane.angle==crane.RAISED and crane.elapsed<0)
	# Leave a 20 mm margin between the cast foot and the edge of the boards.
	assert(crane.PIVOT.z+crane.FOOT_DIAMETER*.5+.02<=4.65+3.4/2.)
	game.act(2)
	var pump = game.cars[0].metalwork
	var contacts = game.rail_sound
	var was_recording: bool = game.record_train
	var was_muted: bool = game.muted
	game.muted = false
	game.record_train = true
	game._process(0.25)
	assert(is_equal_approx(pump.get_instance_shader_parameter("pump_lift"),.035))
	var impact = contacts.voices[posmod(contacts.next-1,contacts.VOICES)]
	assert(impact.stream==pump.STROKES[0] and impact.playing)
	assert(impact.global_position.is_equal_approx(pump.to_global(pump.PUMP+Vector3.UP*.27)))
	game.record_train = was_recording
	game.muted = was_muted
	assert(crane.flow==0 and crane.angle<crane.RAISED and crane.level==1.)
	game._process(0.48)
	assert(crane.flow==1 and is_equal_approx(crane.angle,crane.LOWERED))
	assert(crane.level>0.5 and crane.level<1.)
	var target: Vector3 = game.cars[1].transform*crane.HATCH
	assert(Vector2(target.x,target.z).distance_to(Vector2(crane.mouth.x,crane.mouth.z))<0.0001)
	game.platform_view()
	game._process(1.2)
	assert(crane.flow==0 and crane.angle>crane.LOWERED and crane.level==0.5)
	assert(platform.parts[1].visible_instance_count==depot[platform.parts[1]])
	game.reset_view()
	game._process(0.7)
	assert(crane.elapsed<0 and crane.angle==crane.RAISED)
	assert(pump.get_instance_shader_parameter("pump_lift")==0.)
	var cursor: int = contacts.next
	pump.charge(0.,.49,contacts)
	pump.charge(.49,.51,null)
	pump.charge(.51,.68,contacts)
	assert(contacts.next==cursor)
	pump.charge(.68,1.11,contacts)
	assert(contacts.next==(cursor+1)%contacts.VOICES and contacts.voices[cursor].stream==pump.STROKES[1])
	contacts.silence()
	assert(not impact.playing and not contacts.voices[cursor].playing)
	crane.start()
	game._process(.2)
	assert(pump.get_instance_shader_parameter("pump_lift")>.02)
	game.clear_water_stop()
	assert(crane.elapsed<0 and pump.get_instance_shader_parameter("pump_lift")==0.)
	check_depot(game.scenery)
	# Traverse the first three illustrated projects with actual keyboard events.
	game.service.celebrated = true
	game.service.fair.opened = true
	await send_key(KEY_R)
	await send_key(KEY_LEFT)
	assert(ui.planner.selected==3)
	await send_key(KEY_J)
	assert(ui.page=="projects" and root.gui_get_focus_owner().name=="town")
	await send_key(KEY_RIGHT)
	assert(root.gui_get_focus_owner().name=="cider")
	await send_key(KEY_ENTER)
	assert(ui.page=="cider")
	await send_key(KEY_J)
	assert(root.gui_get_focus_owner().name=="cider")
	await send_key(KEY_TAB)
	assert(root.gui_get_focus_owner().name=="fair")
	await send_key(KEY_DOWN)
	assert(root.gui_get_focus_owner().text.begins_with("Back to the planner"))
	await send_key(KEY_R)
	assert(ui.page=="planner" and ui.planner.selected==3)
	assert(game.service.manifest==[1,1] and books.packed==1)
	ui.close()
	game.painted_view()
	game._unhandled_input(pinch)
	assert(is_equal_approx(game.distance,3.45/2))
	orbit.relative = Vector2(2,0)
	game._unhandled_input(orbit)
	assert(is_equal_approx(game.pitch,0.09))
	game.beside_cab()
	game.view_book.slots[2] = game.view_book.snapshot(game)
	game.reset_view()
	game.journey = 0.5
	game.update_view()
	await send_key(KEY_9)
	assert(game.follow and game.cab_view and game.focus.is_equal_approx(game.cars[0].transform*Vector3(0.935,1.431,0.551)))
	var direction: Basis = game.camera.basis
	drag.delta = Vector2(0.5,-0.25)
	game._unhandled_input(drag)
	game.update_view()
	assert(not game.follow and game.camera.basis.is_equal_approx(direction))
	game.journey = 0
	game.update_view()
	var book = game.view_book
	var row: Array = book.snapshot(game)
	assert(book.valid(row))
	for invalid in [[0,Vector3.INF,0.,0.,1.,-1],[0,Vector3.ZERO,NAN,0.,2.,-1],[7,Vector3.ZERO,0,0,2,9],[2,Vector3.ZERO,0,0,-1,-1],null,[0]]:
		book.restore([invalid,row,[]])
		assert(book.slots[0].is_empty() and book.slots[1]==row)
	book.restore([])
	print("Railway tests passed")
	quit()

func send_key(code: Key):
	for down in [true,false]:
		var key := InputEventKey.new()
		key.pressed = down
		key.keycode = code
		root.push_input(key)
		await process_frame

func check_joints(game) -> bool:
	var sounds = game.rail_sound
	assert(sounds.voices.is_empty() and sounds.distances.size()==116)
	assert(sounds.timber.count(1)==48)
	var counts := {}
	var track = game.scenery.track
	var step: float = sounds.length/track.trestles.size()
	for i in sounds.distances.size():
		var d: float = sounds.distances[i]
		assert(d>0 and d<sounds.length and (i==0 or d>sounds.distances[i-1]))
		var p: Vector3 = sounds.positions[i]
		var joint: float = game.path.get_closest_offset(p)
		var tie := roundi(joint/step-0.5)
		assert(tie%track.JOINT_INTERVAL==0 and track.trestles[tie]==sounds.timber[i])
		var match_count := 0
		for car in 4:
			for axle in (game.Model.TENDER_AXLES if car==1 else game.Model.AXLES if car==0 else game.Model.CAR_AXLES):
				var centre: float = game.PARKED+d-game.CAR_OFFSETS[car]
				if absf(wrapf(centre-axle-joint,-sounds.length/2,sounds.length/2))<0.001:
					match_count += 1
		assert(match_count==1)
		counts[tie] = counts.get(tie,0)+1
	assert(counts.size()==20)
	for tie in counts:
		assert(counts[tie]==(16 if track.trestles[tie] else 4))
	return true

func check_pump(pump) -> bool:
	var faces: PackedVector3Array = pump.mesh.get_faces()
	# The one surface now includes the barrel (formerly four 44-face cylinders).
	assert(pump.mesh.get_surface_count()==1 and faces.size()/3<=480+112)
	var rim := 0
	for point in faces:
		var local := point+Vector3(0,pump.HUB.y,-0.135)
		if is_equal_approx(local.y,0.815):
			var r := Vector2(local.x,local.z).length()
			assert(absf(r-0.135)<0.0001 or absf(r-0.039)<0.0001)
			if r<0.04: rim+=1
	assert(rim==24)
	for i in range(0,faces.size(),3):
		assert((faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length()>0.00001)
	for point in faces:
		assert(point.is_finite() and pump.custom_aabb.has_point(point))
	for j in 180:
		var pose: Vector4 = pump.stroke(j*TAU/180)
		var pin: Vector2 = Vector2(pose.x,pose.y)*pump.THROW
		assert(is_equal_approx(pin.x,pose.z))
		assert(is_equal_approx(pin.distance_to(Vector2(0,pose.w)),pump.LINK))
		assert(absf(pose.w+pump.LINK)<=pump.THROW+0.00001)
		# The rod stays inside the pump barrel throughout its stroke.
		var tip: float = pump.position.y-3.42+pose.w+pump.LINK
		assert(tip>0.1 and tip<0.63)
	return true

func check_track(game):
	var track: Mesh = game.scenery.track.mesh
	var faces := track.get_faces()
	assert(track.get_surface_count()==1 and faces.size()/3<2250)
	var arrays := track.surface_get_arrays(0)
	const ValleyChecks = preload("res://tests/valley.gd")
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var small := ValleyChecks.vertex_work(indices,32)
	var large := ValleyChecks.vertex_work(indices,64)
	print("Track grouped vertex counts ",small," / ",large)
	assert(small<2200 and large<2150)
	assert(not (track.surface_get_format(0)&Mesh.ARRAY_FORMAT_COLOR))
	# Match the shader's U bands against the physical sections. No
	# triangle may blend gravel with steel, even over the wrap at tie 240.
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var counts := [0,0,0]
	for i in range(0,indices.size(),3):
		var band := floori((uv[indices[i]].x+0.5)*0.5)
		counts[band] += 1
		for j in 3:
			var u := uv[indices[i+j]].x-2.*band
			var height := faces[i+j].y
			if band==0:
				assert(height<0.05 and u>= -0.18 and u<=1.18)
			else:
				assert(u==0. or u==1.)
				assert(is_equal_approx(height,0.18) or (band==1 and is_equal_approx(height,0.102)))
	assert(counts==[600,960,480])
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
	assert(tangents.size()==normals.size()*4)
	for i in normals.size():
		var t := Vector3(tangents[i*4],tangents[i*4+1],tangents[i*4+2])
		assert(absf(t.length()-1.)<0.001 and absf(normals[i].dot(t))<0.001)
		assert(tangents[i*4+3]>0.)
	var track_finish: ShaderMaterial = track.surface_get_material(0)
	var steel: Texture2D = track_finish.get_shader_parameter("rolled")
	assert(steel==preload("res://art/rolled_steel.png") and steel.get_image().has_mipmaps())
	assert(game.scenery.tie_indices.size()%4==0)
	var ballast := preload("res://art/ballast.png").get_image()
	assert(ballast.has_mipmaps() and ballast.get_size()==Vector2i(512,512))
	for i in range(0,faces.size(),3):
		var normal := (faces[i+2]-faces[i]).cross(faces[i+1]-faces[i])
		assert(normal.is_finite() and normal.length()>0.001)
		if absf(normal.normalized().y)>0.5:
			assert(normal.y>0)
	var surface := TriangleMesh.new()
	assert(surface.create_from_faces(faces))
	var valley := preload("res://valley.gd").new()
	var path: Curve3D = game.path
	for i in 960:
		var pose := path.sample_baked_with_rotation(i*path.get_baked_length()/960.)
		for side in [-1,1]:
			var p := pose*Vector3(0.38*side,0,0)
			var hit := surface.intersect_segment(p+Vector3.UP*0.3,p)
			assert(not hit.is_empty() and is_equal_approx(hit.position.y,0.18))
		if i%4==0:
			var p := pose.origin
			var bed := surface.intersect_segment(p+Vector3.UP*0.3,p)
			if valley.river(p.x,p.z)<1.95:
				assert(bed.is_empty())
			else:
				assert(not bed.is_empty() and is_equal_approx(bed.position.y,0.045))
	valley.free()
	# Sweep the same conservative 2.22 by 0.71 half-extents as the tunnel.
	# Include the ladder and the rotating counterweight on the track side.
	var line := preload("res://semaphores.gd").new()
	line.install(path,[true,true,true])
	var cliffs := TriangleMesh.new()
	assert(cliffs.create_from_faces(game.scenery.mesas.mesh.get_faces()))
	for i in 3:
		for step in 31:
			var pivot: Transform3D = line.posts[i]*Transform3D(Basis(Vector3.BACK,step*0.92/30.),line.PIVOT)
			for y in [-0.1,0.1]:
				for z in [-0.035,0.035]:
					assert(cliffs.intersect_segment(pivot.origin,pivot*Vector3(-1.15,y,z)).is_empty())
		for j in range(-150,151):
			var car := path.sample_baked_with_rotation(line.OFFSETS[i]+j*0.02,true)
			for z in [-0.19,0.19]:
				var corner: Vector3 = line.posts[i]*Vector3(0.35,0,z)
				var local := car.affine_inverse()*corner
				assert(absf(local.z)>2.22 or absf(local.x)>0.71)
	line.free()
	return true

func check_clearance(game):
	assert(check_track(game))
	assert(check_joints(game))
	# Project every oriented timber box onto Y. Even the high corner of
	# an angled brace must stay below the underside of the ties.
	assert(game.scenery.clearance_samples.size()>100)
	var spans := [false,false]
	for pose in game.scenery.clearance_samples:
		var b: Basis = pose.basis
		var top: float = pose.origin.y+0.5*(absf(b.x.y)+absf(b.y.y)+absf(b.z.y))
		assert(top<=0.035)
		if pose.origin.y < -1.3:
			spans[int(pose.origin.z>0)] = true
	assert(spans.all(func(built): return built))
	var faces: PackedVector3Array = game.tunnel.mesh.get_faces()
	assert(game.tunnel.mesh.get_surface_count()==1 and faces.size()/3<=3300)
	for v in faces:
		assert(v.is_finite() and absf(v.x)<16 and absf(v.z)<11)
	var shell := TriangleMesh.new()
	assert(shell.create_from_faces(faces))
	# Check the actual rock and arch triangles, including the overhang at
	# the ends of a long carriage as it rounds the bend.
	var previous := []
	for i in 81:
		var theta := (i-8)*0.012
		var origin := Vector3(12*cos(theta),0,-7.8*sin(theta))
		var tangent := Vector3(12*sin(theta),0,7.8*cos(theta)).normalized()
		var normal := tangent.cross(Vector3.DOWN)
		var current := []
		for offset in [-2.22,-1.7,0.0,1.7,2.22]:
			for side in [-0.71,0.0,0.71]:
				for height in [0.25,0.60,1.13,1.54,2.28]:
					var p: Vector3 = origin+tangent*offset+normal*side+Vector3.UP*height
					if i>0:
						assert(shell.intersect_segment(previous[current.size()],p).is_empty())
					current.append(p)
		previous = current
		if theta>0.08 and theta<0.62:
			assert(not shell.intersect_segment(origin,origin+Vector3.UP*5).is_empty())
			for side in [-1,1]:
				var start := origin+Vector3.UP
				assert(not shell.intersect_segment(start,start+normal*side*2).is_empty())

func check_roof() -> bool:
	# Each raised fold must meet the matching painted seam all the way
	# from ridge to eave, with its underside embedded in the sheet.
	for angle in [-0.34,0.34,0.15]:
		var tin := preload("res://model.gd").new()
		tin.tin_pitch(Vector3(-1,2,4),6.1,0.14,1.88,angle)
		var pitch: Transform3D = tin.groups[0][0][0]
		assert(tin.groups[0][0][2].a==signf(angle)*tin.TIN_SHEETS)
		assert(tin.groups[5].size()==tin.TIN_SHEETS-1)
		for j in tin.groups[5].size():
			var rib: Transform3D = pitch.affine_inverse()*tin.groups[5][j][0]
			for end in [-0.5,0.5]:
				var bottom := rib*Vector3(0,-0.5,end)
				var top := rib*Vector3(0,0.5,end)
				assert(bottom.y<0.5 and top.y>0.5)
				assert(is_equal_approx(bottom.z,end))
				assert(is_equal_approx((bottom.x+0.5)*tin.TIN_SHEETS,j+1.))
		tin.free()
	# Each base corner must penetrate the rear roof plane, even downhill.
	for station in [true,false]:
		var model := preload("res://model.gd").new()
		model.house(0.,0.,5.6 if station else 3.46,1.95,"b0875c",station,1)
		var roof := Transform3D.IDENTITY
		var shaft := Transform3D.IDENTITY
		for item in model.groups[0]:
			if item[2].r==4 and item[0].origin.z<0:
				roof = item[0]
			if item[2].r==model.BRICK:
				shaft = item[0]
		model.free()
		assert(shaft!=Transform3D.IDENTITY and roof!=Transform3D.IDENTITY)
		var local := roof.affine_inverse()*shaft
		for x in [-0.5,0.5]:
			for z in [-0.5,0.5]:
				var bottom := local*Vector3(x,-0.5,z)
				var top := local*Vector3(x,0.5,z)
				assert(bottom.y<0.5 and top.y>0.5)
				var hit := bottom.lerp(top,inverse_lerp(bottom.y,top.y,0.5))
				assert(absf(hit.x)<0.5 and absf(hit.z)<0.5)
	return true

class HaltFrame extends "res://juniper_halt.gd":
	var timber: Array
	func finish(keep_batches := false):
		timber = groups[0].duplicate()
		super.finish(keep_batches)

func check_halt_frame() -> bool:
	for mask in 16:
		var halt := HaltFrame.new()
		halt.build([mask&1,mask&2,mask&4,mask&8])
		halt.set_minute(243)
		assert(halt.lanterns.size()==(2 if mask&8 else 0))
		assert(halt.minute==(243 if mask&4 else -1))
		var signs := halt.timber.filter(func(item): return item[2].r==halt.SIGN)
		assert(signs.size()==1)
		var sign: Array = signs[0]
		assert(sign[2].a==-1 and is_equal_approx(sign[0].origin.z,1. if mask&2 else -.31))
		var braces := 0
		for item in halt.timber:
			var frame: Transform3D = item[0]
			if absf(frame.basis.y.x)<.4: continue
			var foot := frame*Vector3(0,-.5,0)
			var tip := frame*Vector3(0,.5,0)
			assert(absf(absf(foot.x)-1.76)<.075)
			assert(tip.y>(2.21 if mask&2 else 2.06))
			assert(absf(tip.x)<1.4 and tip.z+.055>-.37)
			braces += 1
		assert(braces==2)
		var painted := false
		for node in halt.get_children():
			assert(not node is Label3D)
			if node is MultiMeshInstance3D and node.multimesh==halt.batches[0]:
				painted = node.material_override.get_shader_parameter("signs")==preload("res://art/halt_sign.png")
		assert(painted)
		halt.free()
	return true

func check_stage() -> bool:
	var stage := preload("res://window_theatre.gd").new()
	assert(not stage.cast_shadow and stage.visibility_range_end==10.)
	for mask in 8:
		stage.mount([mask&1,(mask>>1)&1,mask>>2],mask+1)
		assert(stage.paint.get_shader_parameter("stars")==mask+1)
		var arrays := stage.mesh.surface_get_arrays(0)
		var tags: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var fronts := [0,0]
		for index in arrays[Mesh.ARRAY_INDEX]:
			var v := vertices[index]
			if tags[index].x==5.:
				assert(is_equal_approx(v.z,.031) and absf(v.x)>.318)
				fronts[0] += 1
			if tags[index].x==10.:
				assert(is_equal_approx(v.z,.033) and v.y>.244)
				fronts[1] += 1
			if v.y>.086 and v.y<.094 and v.z>.021 and v.z<.026:
				assert(absf(v.x)<.3191)
		assert(fronts==[12,6])
		var bounds: AABB = stage.transform*stage.mesh.get_aabb()
		assert(stage.mesh.get_surface_count()==1 and stage.mesh.get_faces().size()<=391*3)
		assert(is_equal_approx(bounds.position.y,.702))
		# Inside the sill ends, clear of the sash and its meeting rail.
		assert(bounds.position.x> -3.266 and bounds.end.x< -2.354)
		assert(bounds.end.y<1.14 and bounds.end.z<2.9055)
		assert(stage.paint.get_shader_parameter("rain")== (mask<4))
	stage.free()
	return true

func check_goods_doors() -> bool:
	const Board = preload("res://reply_board.gd")
	var depot = preload("res://model.gd").new()
	depot.goods_entrance()
	var lamp: SpotLight3D = depot.goods_light
	assert(not lamp.visible and lamp.position==depot.GOODS_LAMP)
	assert(lamp.distance_fade_enabled and lamp.distance_fade_begin>8.4)
	assert(depot.groups[4][0][0].origin==lamp.position)
	var handle := Vector3(-1,1.054,2.898)-lamp.position
	assert(handle.length()<lamp.spot_range and handle.angle_to(-lamp.basis.z)<deg_to_rad(lamp.spot_angle))
	depot.light_goods(1.,1.9)
	assert(not lamp.visible)
	depot.light_goods(1.,2.1)
	var partial := lamp.light_energy
	depot.light_goods(1.)
	assert(lamp.visible and partial>0. and partial<lamp.light_energy)
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	var size := Vector3(Board.SIZE.x,Board.SIZE.y,.002)
	var paper := AABB(-size*.5,size)
	var grips := 0
	var feet := 0
	var straps := 0
	var leaves := 0
	for piece in depot.groups[5]:
		var box: AABB = piece[0]*unit
		for i in 18:
			assert(not box.intersects((Board.pose(i)*paper).grow(.005)))
		var tag: Color = piece[2]
		if tag.r==depot.GOODS_LEAF:
			leaves += 1
			assert(is_equal_approx(box.position.z,2.9555))
		elif tag.r==depot.GOODS_STRAP:
			straps += 1
			assert(absf(box.get_center().x+1.)>.6)
		elif tag.r==2:
			if box.size.y>.1:
				grips += 1
				assert(box.end.z<=2.91)
			else:
				feet += 1
				assert(box.position.z<2.909 and box.end.z>=2.9555)
	assert(grips==2 and feet==4 and straps==4 and leaves==2)
	depot.free()
	return true

func check_bay() -> bool:
	var bay = preload("res://model.gd").new()
	bay.west_gable()
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	var front := 0.
	for shape in [0,5]:
		for part in bay.groups[shape]:
			var board: AABB = part[0]*unit
			front = minf(front,board.position.x)
	# Only the two large rake boards need to cast a shadow.
	assert(bay.groups[0].size()==2 and bay.groups[5].size()<=13)
	bay.free()
	bay = preload("res://model.gd").new()
	bay.ticket_window()
	# The small sloping trim must clear both ends of TICKETS.
	var sign := false
	for item in bay.groups[0]:
		if item[2].r==bay.TICKETS:
			var face: Vector3 = item[0]*Vector3(0,0,.5)
			assert(face.x<front-.03)
			sign = true
	assert(sign)
	# The shader uses local face width to distinguish the fascia,
	# sloping knees and plinths. Keep each knee paired with its post.
	var trim := Vector3i.ZERO
	var knees := []
	var posts := []
	for item in bay.groups[0]:
		if item[2].r!=bay.PORCH_TRIM: continue
		var pose: Transform3D = item[0]
		var width := pose.basis.x.length()
		if width>1.:
			assert(is_equal_approx(width,.205*30) and is_equal_approx(pose.basis.y.length(),.1))
			trim.x += 1
		elif width<.08:
			knees.append(pose*Vector3(0,-.5,0))
			trim.y += 1
		else:
			assert(width>.14 and pose.basis.y.length()>.38)
			posts.append(pose.origin)
			trim.z += 1
	assert(trim==Vector3i(1,8,4))
	for base: Vector3 in posts:
		var feet := 0
		for foot: Vector3 in knees:
			if absf(foot.x-base.x)<.05 and is_equal_approx(foot.z,base.z): feet += 1
		assert(feet==2)
	var fronts := 0
	var sides := 0
	for shape in [0,5]:
		for part in bay.groups[shape]:
			if part[2].r!=bay.BAY_PANEL: continue
			var panel: Transform3D = part[0]
			if shape==0:
				assert(panel.basis.x.length()<0.1 and panel.basis.z.length()<0.4)
				fronts += 1
			else:
				assert(panel.basis.x.length()>0.4 and part[2].a==signf(panel.origin.z-4.1))
				sides |= 1 if part[2].a<0 else 2
	bay.free()
	return fronts==4 and sides==3

func check_depot(scenery):
	for batch in scenery.depot_batches:
		var expected := -1
		if batch in scenery.lamp_batches:
			expected = batch.instance_count-3*scenery.lamp_batches[batch]
		elif batch==scenery.mail_batch:
			expected = scenery.mail_sizes[0]
		elif batch==scenery.platform.parts[1]:
			expected = batch.instance_count-1
		elif batch==scenery.platform.parts[2]:
			expected = batch.instance_count-7
		assert(batch.visible_instance_count==expected)

func check_mail_cart(game) -> bool:
	var cargo = game.cargo
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	var bed := AABB(Vector3(-.29,-.281,-.328),Vector3(.58,.701,.656))
	for id in 12:
		cargo.prepare("Survey stakes",-1,-1,-1,id)
		assert(cargo.packet==id and cargo.actors.size()==3 and cargo.lines.size()==3)
		assert(cargo.actors[2][2].size()<=38)
		for piece in cargo.actors[2][2]:
			var pose: Transform3D = piece[2]
			if pose.origin.y>=-.28: assert(bed.encloses(pose*unit),str(id," ",pose))
		if not id: assert(check_trucks(game,3))
	var nodes: int = cargo.get_child_count()
	for item in 6:
		cargo.prepare("Survey stakes",2,item,1)
		var original: Array = cargo.actors[2][2]
		cargo.prepare("Survey stakes",2,item,1,4)
		assert(cargo.get_child_count()==nodes and cargo.actors.size()==3)
		var shared: Array = cargo.actors[2][2]
		assert(shared.size()==original.size()+5)
		for piece in original:
			assert(shared.any(func(part): return part[0]==piece[0] and part[2]==piece[2] and part[3]==piece[3]))
	cargo.prepare("Survey stakes")
	assert(cargo.actors.size()==2 and cargo.packet==-1)
	return true

func check_north_trucks(game) -> bool:
	var unit := AABB(-Vector3.ONE*0.5,Vector3.ONE)
	var space := AABB(Vector3(-0.29,-0.281,-0.328),Vector3(0.58,0.701,0.656))
	for order in ["Slate and chalk","Telescope lenses","Grafting knives","Honeybee boxes","Red lanterns","Clock springs","Dried red chiles","Winter pears","Peach baskets"]:
		game.cargo.prepare(order)
		assert(check_trucks(game))
		for cart in game.cargo.actors:
			var fittings := 0
			for piece in cart[2]:
				var pose: Transform3D = piece[2]
				if pose.origin.y < -0.28:
					fittings+=1
				else:
					assert(space.encloses(pose*unit),order)
			assert(fittings==11) # Deck, two rails and eight wheel parts.
	return true

# Check each wheel against its path in world space, including the cart's
# own turn. Replay out of sequence as when changing a fare during loading.
func check_swivels(game) -> bool:
	var carts = game.cargo
	var car = game.cars[3]
	var sill: Vector3 = car.transform*game.loading[1].doorway
	for i in 3:
		var turn = carts.approaches[i]
		var previous := PackedVector3Array()
		var distances := PackedFloat64Array([0.,0.,0.,0.])
		for sample in 161:
			var t: float = lerpf(turn.SWIVEL,turn.finish,sample/160.)
			var frame: Transform3D = carts.truck_pose(i,t,car,sill)
			carts.roll(i,t,car,sill)
			for k in 4:
				var pivot: Vector3 = turn.centers[k]-Vector3.UP*carts.PIVOT
				var wheel: Transform3D = carts.swivels[k]
				var center := frame*wheel*pivot
				assert(center.is_equal_approx(frame*pivot))
				assert(is_equal_approx(center.y,carts.Ramp.PLATFORM+carts.RADIUS))
				if sample==0:
					previous.append(center)
					continue
				var step := center-previous[k]
				var orientation := frame.basis*wheel.basis
				assert(absf(step.dot(orientation.x))<0.000025)
				distances[k] += step.length()
				var angle: float = distances[k]/carts.RADIUS
				assert(orientation.y.distance_to(Vector3.UP.rotated(orientation.x,angle))<0.0001)
				previous[k] = center
		assert(distances[0]>distances[2] and distances[1]>distances[3])
		carts.roll(i,0.54,car,sill)
		var climbing: Array = carts.swivels.duplicate()
		carts.roll(i,0.17,car,sill)
		carts.roll(i,0.54,car,sill)
		assert(carts.swivels==climbing)
		for wheel in climbing:
			assert(wheel.basis.x.is_equal_approx(Vector3.RIGHT))
	return true

# Compare the visible angle of each hub against a numerical integration
# of the center path, independent of the analytical distance formula.
func check_rolling(game) -> bool:
	var carts = game.cargo
	var car = game.cars[3]
	var sill: Vector3 = car.transform*game.loading[1].doorway
	for offset in [-carts.AXLE,carts.AXLE]:
		var previous := Vector2.ZERO
		var path := 0.
		for j in 4001:
			var t := j/4000.
			var pose: Transform3D = carts.truck_pose(0,t,car,sill)
			var run: float = lerpf(-0.26,1.32,carts.ramp_progress(0,t))
			var axle := pose*Vector3(0,-carts.PIVOT,offset)
			var center := Vector2(run+offset*pose.basis.y.y,axle.y)
			if j: path += center.distance_to(previous)
			previous = center
			var pitch := -asin(pose.basis.z.y)
			var hub: Basis = Basis(Vector3.RIGHT,pitch)*carts.hub_spin(run,pitch,offset)
			assert(hub.y.distance_to(Vector3.UP.rotated(Vector3.RIGHT,path/carts.RADIUS))<0.001)
	return true

func check_trucks(game,count := 2) -> bool:
	var load_group = game.cargo
	var car = game.cars[3]
	var sill: Vector3 = car.transform*game.loading[1].doorway
	assert(load_group.rolling and load_group.lines.size()==count)
	var runner: Transform3D = car.sliders[-1]
	var toe := runner*Vector3(0,0.5,-0.5)
	var lip := runner*Vector3(0,0.5,0.5)
	assert(is_equal_approx(toe.y,0.34) and is_equal_approx(lip.y,sill.y))
	var low := Vector2(toe.z,toe.y)
	var high := Vector2(lip.z,lip.y)
	var inverse: Transform3D = car.transform.affine_inverse()
	for i in count:
		var actor: Array = load_group.actors[i]
		assert(actor[2].filter(func(piece): return piece[3]==4).size()==8)
		var previous: Vector3 = actor[0]
		for sample in 121:
			var frame: Transform3D = load_group.truck_pose(i,sample/120.,car,sill)
			assert(frame.origin.distance_to(previous)<0.05)
			previous = frame.origin
			assert(frame.basis.is_conformal() and is_equal_approx(frame.basis.determinant(),1))
			if sample==0:
				assert(frame.origin.is_equal_approx(actor[0]))
			if sample==78:
				assert(absf(frame.basis.z.y-sin(0.51))<0.01)
			if sample==120:
				assert(frame.basis.y.is_equal_approx(Vector3.UP))
				assert(is_equal_approx(frame.origin.y,sill.y+0.28+load_group.DECK))
			if sample/120. < (0.395 if i==2 else 0.29): continue
			for end in [-1,1]:
				var wheel: Vector3 = inverse*frame*Vector3(load_group.Ramp.WIDTH,-load_group.PIVOT,end*load_group.AXLE)
				var point := Vector2(wheel.z,wheel.y)
				var distance := point.distance_to(Geometry2D.get_closest_point_to_segment(point,low,high))
				if wheel.z<toe.z: distance = minf(distance,wheel.y-toe.y)
				if wheel.z>lip.z: distance = minf(distance,wheel.y-lip.y)
				if wheel.z<=lip.z:
					assert(absf(wheel.x-toe.x)<0.00001)
				assert(absf(distance-load_group.RADIUS)<0.00001)
	return true

class ContactLog:
	var samples := []
	var heights := []
	func contact(at: Vector3, sample: AudioStream, pitch: float, db: float):
		assert(pitch>0.8 and pitch<1.2 and db<=-17)
		samples.append(sample)
		heights.append(roundi(at.y*1000))

func check_contacts(game) -> bool:
	for kind in 2:
		var group = preload("res://freight.gd").new() if kind else preload("res://travelers.gd").new()
		for rate in [12,24,60,120]:
			var seq = preload("res://boarding.gd").new(group,game.cars[kind+2],kind==1)
			seq.show_booking("Sheet music" if kind else "Mr. Bell’s brass band",-1,-1,0 if kind else -1)
			var record = ContactLog.new()
			seq.sync(false,false,false)
			seq.begin()
			for frame in 4*rate:
				if frame==rate: seq.advance(0.,true,record)
				seq.advance(1./rate,false,record)
			assert(seq.finished)
			if kind:
				assert(record.samples.count(preload("res://audio/caster.wav"))==12)
				assert(record.heights==[340,340,830,830,340,340,830,830,340,340,830,830])
				var unload = ContactLog.new()
				for frame in 3*rate+1:
					seq.unload(float(frame)/rate,unload,null)
				assert(unload.samples.count(preload("res://audio/caster.wav"))==12)
				assert(unload.heights==[830,830,340,340,830,830,340,340,830,830,340,340])
				assert(seq.car.slide_amount==0. and group.visible and group.docked)
				seq.return_home(null)
				assert(not group.visible and not group.docked)
			else:
				assert(record.samples.count(preload("res://audio/tread.wav"))==9)
				assert(record.samples.count(preload("res://audio/board.wav"))==9)
				for y in [340,466,613,760]: assert(record.heights.count(y)==3)
				assert(record.heights.count(830)==6)
				var arrival = ContactLog.new()
				for frame in 3*rate+1:
					seq.disembark(float(frame)/rate,arrival)
				assert(arrival.samples.count(preload("res://audio/tread.wav"))==9)
				assert(arrival.samples.count(preload("res://audio/board.wav"))==9)
				for y in [340,466,613,760]: assert(arrival.heights.count(y)==3)
				assert(arrival.heights.count(830)==6)
				assert(seq.car.slide_amount==0. and group.visible)
				seq.landed = -1.
			seq.sync(false,false,false)
			seq.begin()
			var quiet = ContactLog.new()
			seq.advance(1.,false,quiet)
			group.hide()
			for frame in 4*rate: seq.advance(1./rate,false,quiet)
			assert(seq.finished and quiet.samples.is_empty())
		group.free()
	return true

func check_hems(game) -> bool:
	var coach = game.cars[2]
	var party = game.party
	var seq = game.loading[0]
	var inverse: Transform3D = coach.transform.affine_inverse()
	# Check the collision envelope against the modeled brass nosings.
	for i in 3:
		var edge: Vector2 = seq.EDGES[i]
		var brass: Transform3D = coach.sliders[-4-i]
		var front := brass*Vector3(0,.5,-.5)
		assert(edge.x<=front.z and front.z-edge.x<.012)
		assert(edge.y>=front.y-.0001 and edge.y-front.y<.01)
	for room in [-1,0,1,2]:
		party.prepare("",room)
		assert(party.actors[0][3]==-1 and party.actors[0][4]==-1)
		assert((party.actors[2][3]>=0)==(room in [0,2]))
		assert((party.actors[2][4]>=0)==(room in [0,2]))
		if room==1: continue
		var actor: Array = party.actors[1 if room<0 else 2]
		assert(actor[3]>=0 and (actor[4]>=0)==(room>=0))
		var size: float = actor[1]
		var last := Vector3.ZERO
		for sample in 301:
			var phase := sample/60.
			seq.climb(actor,phase)
			var hip: Vector3 = inverse*seq.joints[5].origin
			var motion: Vector3 = seq.hem(size,hip.z,hip.y,phase)
			if sample: assert(motion.distance_to(last)<.025)
			last = motion
			# Check the whole lower rim against each leading brass edge.
			for j in 48:
				var angle := j*TAU/48.
				var z: float = size*seq.HEM_RADIUS*cos(angle)
				var x := size*.195*1.275*sin(angle)
				var y := hip.y+size*(.046+motion.x)+motion.y*z+motion.z*x
				assert(y>=.34 and y<hip.y+.39*size)
				for edge: Vector2 in seq.EDGES:
					if hip.z+z>=edge.x: assert(y>=edge.y)
		assert(last.is_zero_approx())
	# The third traveler keeps their own luggage and joints even when
	# the first one carries an exchange item in the same instance batch.
	for room in 3:
		party.prepare("",room)
		var guest: Array = party.actors[2][2].map(func(piece): return [piece[0],piece[2],piece[3]])
		for job in 4:
			party.prepare("",room,false,job)
			assert(party.guest==room and party.kit==party.TRUNKS[room])
			assert(guest==party.actors[2][2].map(func(piece): return [piece[0],piece[2],piece[3]]))
			assert(party.actors[0][2].filter(func(piece): return piece[3]==2).size()>=8)
	party.prepare("")
	return true

func check_steps(game) -> bool:
	var coach = game.cars[2]
	var seq := preload("res://boarding.gd").new(game.party,coach,false)
	var inverse: Transform3D = coach.transform.affine_inverse()
	for actor in game.party.actors:
		var size: float = actor[1]
		var boots: Array = actor[2].filter(func(piece): return absi(piece[3])==6)
		assert(boots.size()==2)
		var palm: Array = actor[2].filter(func(piece): return piece[0]==2 and piece[3]==-2)
		assert(palm.size()==1 and actor[2].any(func(piece): return piece[3]==-5))
		var grip := Vector3.ZERO
		var last_hand := Vector3.ZERO
		var previous := Vector3.INF
		for sample in 301:
			var phase := sample/60.
			seq.climb(actor,phase)
			var support := -1 if mini(4,int(phase))%2==0 else 1
			var body := seq.joints[0]
			var hips := seq.joints[5]
			var waist := Vector3.UP*0.42*size
			var neck := Vector3.UP*0.699*size
			var bag_side := seq.SHOULDER*Vector3(-1,1,1)*size
			assert((hips*waist).is_equal_approx(body*waist))
			assert((body*neck).is_equal_approx(seq.joints[4]*neck))
			assert((body*bag_side).is_equal_approx(seq.joints[2]*bag_side))
			assert(hips.basis.is_equal_approx(coach.basis))
			if sample%60==30:
				var chest := hips.affine_inverse()*(body*neck)
				assert(chest.x*support>0.015*size and chest.z>0.014*size)
			if sample==0 or sample==300:
				assert(body.is_equal_approx(hips) and seq.joints[4].is_equal_approx(hips))
			if sample==120: assert(seq.joints[4].basis.z.y< -0.20)
			if sample==270: assert(absf(seq.joints[4].basis.z.y)<0.001)
			if sample: assert(body.origin.distance_to(previous)<0.013)
			previous = body.origin
			var shoulder := seq.SHOULDER*size
			var elbow := seq.ELBOW*size
			assert((body*shoulder).is_equal_approx(seq.joints[-5]*shoulder))
			assert((seq.joints[-5]*elbow).is_equal_approx(seq.joints[-2]*elbow))
			var hand: Vector3 = inverse*seq.joints[-2]*palm[0][2].origin
			if sample: assert(hand.distance_to(last_hand)<0.027)
			last_hand = hand
			if sample==180: grip = hand
			if sample>=180 and sample<=240:
				var delta: Vector3 = hand-coach.GRAB_RAIL
				assert(absf(delta.y)<0.24 and Vector2(delta.x,delta.z).length()<0.049*size)
				assert(hand.distance_to(grip)<0.0001,"Hand slipped at %s for size %s by %s"%[phase,size,hand.distance_to(grip)])
			if sample==300: assert(hand.x>coach.GRAB_RAIL.x+0.17)
			for piece in boots:
				var side := signi(piece[3])
				var shin := seq.joints[3*side]
				var foot := seq.joints[6*side]
				var knee := Vector3.UP*0.22*size
				var ankle := Vector3.UP*0.04*size
				assert((seq.joints[side]*knee).is_equal_approx(shin*knee))
				assert((shin*ankle).is_equal_approx(foot*ankle))
				var boot: Transform3D = inverse*foot*piece[2]
				assert(boot.basis.y.normalized().is_equal_approx(Vector3.UP))
				var toe := boot*Vector3(0,-0.5,0.5)
				var heel := boot*Vector3(0,-0.5,-0.5)
				var floor_y := 0.34
				for step in coach.sliders.slice(-3):
					var front: Vector3 = step*Vector3(0,0.5,-0.5)
					if toe.z>=front.z: floor_y = maxf(floor_y,front.y)
				if toe.z>= -0.53: floor_y = 0.83
				assert(toe.y>=floor_y-0.0011)
				if side==support or sample%60==0:
					assert(absf(toe.y-floor_y)<0.0011)
					var mark: Vector2 = seq.MARKS[mini(4,int(phase))]
					if side==support:
						assert(absf(boot.origin.z-mark.x-0.034*size)<0.00001)
						assert(heel.z<mark.x and toe.z>mark.x)
		seq.pose(actor,actor[0],0,0)
	return true

func check_cuffs() -> bool:
	var guests := preload("res://picnic_party.gd").new()
	guests.gather_guests([1,2,3,4])
	var hands: MultiMesh = guests.batches[guests.HAND]
	assert(hands.instance_count==8 and hands.mesh.get_surface_count()==1)
	assert(hands.mesh.get_faces().size()<=350*3)
	for node in guests.get_children():
		if node is MultiMeshInstance3D and node.multimesh==hands:
			assert(node.visibility_range_end==6.5)
			assert(node.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for actor in guests.actors:
		var sleeve: Transform3D
		var cuff: Transform3D
		var palm: Transform3D
		for piece in actor[2]:
			if piece[3]!=2: continue
			match piece[0]:
				1: sleeve = piece[2]
				2: palm = piece[2]
				guests.HAND: cuff = piece[2]
		# The elbow rotates all three together. The cuff overlaps the
		# forearm by a few millimetres even at full extension.
		var end := sleeve.origin-sleeve.basis.y*.5
		assert(end.distance_to(cuff.origin)<.006)
		assert((cuff*Vector3(0,-.035,0)).is_equal_approx(palm.origin))
	guests.free()
	return true

func check_wave(game) -> bool:
	var party = game.party
	var boarding := preload("res://boarding.gd").new(party,game.cars[2],false)
	var last: Array = party.actors[2]
	var size: float = last[1]
	var elbow := Vector3(-0.167,0.523,0.02)*size
	var neck := Vector3.UP*0.699*size
	var hand := Vector3(-0.19,0.345,0.074)*size
	var previous: Vector3 = last[0]+hand
	var peak := 0.
	assert(last[2].any(func(piece): return piece[3]==-5))
	var head_parts: Array = last[2].filter(func(piece): return piece[3]==4)
	assert(head_parts.size()==7)
	assert(head_parts.any(func(piece): return piece[0]==party.HEAD))
	var mesh: Mesh = party.batches[party.HEAD].mesh
	assert(mesh.get_faces().size()/3==400 and mesh.get_surface_count()==1)
	assert(party.batches[party.HEAD].visible_instance_count in [-1,3])
	boarding.begin()
	for frame in 84:
		boarding.advance(1./60.)
		var body := boarding.joints[0]
		var head := boarding.joints[4]
		var wrist := boarding.joints[-2]*hand
		assert((body*neck).is_equal_approx(head*neck))
		assert((boarding.joints[-5]*elbow).is_equal_approx(boarding.joints[-2]*elbow))
		assert(wrist.distance_to(previous)<0.08)
		previous = wrist
		peak = maxf(peak,(wrist.y-last[0].y)/size)
		if frame==15:
			assert(head.basis.z.x>body.basis.z.x)
		if frame==52:
			assert(not boarding.joints[-5].basis.is_equal_approx(boarding.joints[-2].basis))
	assert(peak>0.93 and absf(previous.y-hand.y-last[0].y)<0.001)
	boarding.sync(false,true,false)
	boarding.sync(false,false,false)
	assert(boarding.joints[4].basis.is_equal_approx(Basis.IDENTITY))
	return true

func check_planter_detail() -> bool:
	var garden = preload("res://garden.gd").new()
	garden.history = [1,3,6]
	var pots = preload("res://planters.gd").new()
	var nursery = preload("res://planters.gd").new()
	var eye := Camera3D.new()
	pots.grow(garden)
	assert(nursery.sprout([15,16],[2,3,0,1,4,5]))
	for plant in [pots,nursery]:
		var original: Mesh = plant.mesh
		assert(original.get_surface_count()==1 and plant.far_mesh.get_surface_count()==1)
		assert(plant.far_mesh.get_faces().size()<original.get_faces().size()*(.6 if plant==pots else .25))
		eye.position = plant.position+Vector3.BACK*(10.+plant.extent)
		# Follow the same projected size through the zoom band in both directions.
		for step in [[1.3,false],[1.1,false],[.9,true],[1.1,true],[1.3,false]]:
			plant.fit(eye,10.*step[0]*plant.detail_limit)
			assert(plant.reduced==step[1])
			assert(plant.mesh==(plant.far_mesh if step[1] else original))
	pots.free()
	nursery.free()
	eye.free()
	return true

func check_linkage(game) -> bool:
	var drive = game.mechanism
	var batch: MultiMesh = drive.gear
	var original := batch.mesh
	for sample in [[8,false],[12,false],[14,true],[12,true],[9,false]]:
		drive.fit_gear(.117,sample[0])
		assert(batch==drive.gear and batch.instance_count==12)
		assert(batch.mesh==(drive.machined if sample[1] else drive.simple))
		assert(batch.mesh.get_faces().size()/3==(48 if sample[1] else 12))
	batch.mesh = original
	var saved = game.view_book.slots[0]
	for i in [1,2,3,4,5,1]:
		var key := InputEventKey.new()
		key.keycode = KEY_6
		key.shift_pressed = true
		key.pressed = true
		game._unhandled_input(key)
		assert(game.rod_view==i and game.running_gear and game.follow)
		if i==3:
			# A ray from the raised collar must pass below the steam flange.
			var hud: bool = game.desk.controls.visible
			var metal = game.cars[0].metalwork
			for visible in [false,true]:
				game.desk.controls.visible = visible
				game.update_view()
				var eye: Vector3 = metal.to_local(game.camera.get_camera_transform().origin)-metal.PUMP
				var run := Vector2(eye.x,eye.z).length()
				var height := .258+.035
				assert(height+(.099-.024)*(eye.y-height)/(run-.024)<.309)
			game.desk.controls.visible = hud
			game.update_view()
		assert(game.focus.is_equal_approx(game.cars[0].transform*game.ROD_FOCUS[i]))
		var slot: Array = game.view_book.snapshot(game)
		assert(slot[0]==[3,18,19,21,22,23][i] and game.view_book.valid(slot))
		game.view_book.slots[0] = slot
		game.reset_view()
		assert(not game.rod_view)
		game.view_book.recall(0,game)
		assert(game.rod_view==i and game.focus.is_equal_approx(slot[1]))
	game.view_book.slots[0] = saved
	game.yaw = PI-.23
	game.distance = 2.97
	game.update_view()
	assert(game.scenery.cut_open)
	assert(game.focus.is_equal_approx(game.cars[0].transform*(game.ROD_FOCUS[1]*Vector3(1,1,-1))))
	game.reset_view()
	game.update_view()
	assert(not game.scenery.cut_open)
	return true

func check_driver_detail(game) -> bool:
	var drive = game.mechanism
	var wheels = drive.drivers
	var initial: bool = wheels.small
	var shell = game.cars[0].metalwork
	var saved_mesh: Mesh = shell.mesh
	assert(shell.service.get_surface_count()==1 and shell.service.surface_get_material(0)==shell.casting.surface_get_material(0))
	assert(shell.service.surface_get_array_index_len(0)<shell.casting.surface_get_array_index_len(0)*.75)
	shell.select_detail(false,10.,1000.)
	for sample in [[90,shell.casting],[83,shell.service],[90,shell.service],[97,shell.casting]]:
		shell.select_detail(false,10.,10.*sample[0])
		assert(shell.mesh==sample[1])
	var batch: MultiMesh = wheels.multimesh
	var poses := []
	for i in 4: poses.append(batch.get_instance_transform(i))
	# Test both directions through the band between thresholds.
	for diameter in [30,26,23,26,30]:
		var expected: bool = wheels.small if diameter==26 else diameter<24
		wheels.select_detail(10.,10.*diameter)
		assert(wheels.small==expected and batch==wheels.multimesh)
		assert(check_drivers(drive,expected))
		var metal = game.cars[0].metalwork
		metal.select_detail(wheels.small)
		assert(metal.mesh==(metal.distant if expected else metal.casting))
		for i in 4: assert(poses[i]==batch.get_instance_transform(i))
	if initial: wheels.select_detail(10.,200.)
	shell.mesh = saved_mesh
	return true

func check_drivers(drive, reduced: bool) -> bool:
	var wheels: MultiMesh = drive.drivers.multimesh
	assert(wheels.instance_count==4 and wheels.mesh.get_surface_count()==1)
	var paint: ShaderMaterial = wheels.mesh.surface_get_material(0)
	assert(paint.shader==(preload("res://metalwork.gdshader") if reduced else preload("res://driver.gdshader")))
	var arrays := wheels.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()/3==(300 if reduced else 524))
	var tread := 0
	for v in points:
		var r := Vector2(v.x,v.y).length()
		assert(v.is_finite() and r<=drive.RADIUS+0.00001 and absf(v.z)<=0.101)
		if is_equal_approx(r,drive.RADIUS):
			tread += 1
	assert(tread>=2*drive.drivers.SEGMENTS)
	for i in range(0,indices.size(),3):
		var a := points[indices[i]]
		var b := points[indices[i+1]]
		var c := points[indices[i+2]]
		var face := (c-a).cross(b-a).normalized()
		for k in 3:
			assert(face.dot(normals[indices[i+k]])>0.96)
	return true

func check_cab_light(game) -> bool:
	var engine = game.cars[0]
	var fills: Array = engine.crew.fills
	assert(fills.size()==2)
	var tier: int = game.quality
	var previous := 0.
	for level in 3:
		game.quality = level
		game.configure()
		for i in 2:
			var fill: OmniLight3D = fills[i]
			var head: Vector3 = engine.crew.CENTER*Vector3(1,1,2*i-1)
			assert(fill.get_parent()==engine and not fill.shadow_enabled)
			assert(fill.position.distance_to(head)<fill.omni_range)
			assert(fill.omni_range<absf(fill.position.z))
			assert(fill.distance_fade_enabled and fill.distance_fade_begin>=1.5)
			var limit := fill.distance_fade_begin+fill.distance_fade_length
			assert(limit>previous and limit<8.)
		previous = fills[0].distance_fade_begin+fills[0].distance_fade_length
	game.quality = tier
	game.configure()
	var daylight: float = fills[0].light_energy
	var tint: Color = fills[0].light_color
	game.evening = 1.
	game.lighting()
	for fill in fills:
		assert(fill.light_energy>0. and fill.light_energy<daylight)
		assert(fill.light_color.b<tint.b)
	game.evening = 0.
	game.lighting()
	return fills[0].light_energy==daylight and fills[1].light_color==tint

func check_lanterns(game) -> bool:
	var club = preload("res://stars.gd").new()
	var depot = game.scenery
	for mask in [4,2,6,5,1,3,7,0]:
		var expected := Vector3.ZERO
		var n := 0
		for i in 3:
			club.marks[i] = club.full(i) if mask&(1<<i) else 0
			if club.marks[i]:
				expected[n] = i
				n += 1
		depot.show_lamps(club)
		assert(depot.lamps==n and depot.glass.get_shader_parameter("charts")==expected)
		for batch in depot.lamp_batches:
			assert(batch.visible_instance_count==batch.instance_count-(3-n)*depot.lamp_batches[batch])
	var tier: int = game.quality
	for level in 3:
		game.lantern_view()
		game.quality = level
		game.configure()
		assert(game.sun.directional_shadow_mode==(1 if level==2 else 0))
		assert(game.sun.directional_shadow_max_distance==(12 if level==2 else 8))
		game.distance = 2.1
		game.update_view()
		var span := 18 if level==2 else 12
		assert(game.sun.directional_shadow_mode==(1 if level==2 else 0))
		assert(game.sun.directional_shadow_max_distance==span)
		game.focus = game.MILL
		game.update_view()
		assert(game.sun.directional_shadow_max_distance==75)
		for target in [game.CLOCK_FOCUS,game.OFFICE_FOCUS]:
			game.focus = target
			game.distance = 6.25
			game.update_view()
			assert(game.sun.directional_shadow_max_distance==span)
			if level==2: assert(is_equal_approx(game.sun.directional_shadow_split_1*span,7.5))
			game.follow = true
			game.frame_shadows()
			assert(game.sun.directional_shadow_max_distance==75)
			game.follow = false
			game.frame_shadows()
			assert(game.sun.directional_shadow_max_distance==span)
		var chart = game.desk.ride_map
		var square := preload("res://silver_plaza.gd").SQUARE
		var tram = preload("res://arroyo_tram.gd")
		var initial_pitch = game.pitch
		for center in [game.WEST_CENTER,game.EAST_CENTER,game.BEND_CENTER]:
			game.focus = center
			game.pitch = .32
			game.distance = 14.
			game.frame_shadows()
			assert(game.shadow_range==game.ShadowRange.TOWN)
			assert(game.sun.directional_shadow_mode==(1 if level==2 else 0))
			assert(game.sun.directional_shadow_max_distance==30.)
			game.follow = true
			game.frame_shadows()
			assert(game.shadow_range==game.ShadowRange.VALLEY)
			game.follow = false
			game.distance = 17.1
			game.frame_shadows()
			assert(game.shadow_range==game.ShadowRange.VALLEY)
			game.distance = 14.
			game.pitch = .29
			game.frame_shadows()
			assert(game.shadow_range==game.ShadowRange.VALLEY)
		var initial_yaw = game.yaw
		game.focus = game.HALT_CENTER
		game.pitch = .22
		game.yaw = PI*.5-.39
		for zoom in [2.57,3.1,5.55,8.5,9.1]:
			game.distance = zoom
			game.frame_shadows()
			var zone: int = game.ShadowRange.HALT if zoom==8.5 else game.ShadowRange.VALLEY
			assert(game.shadow_range==zone)
		game.distance = 8.5
		game.yaw += .5
		game.frame_shadows()
		assert(game.shadow_range==game.ShadowRange.VALLEY)
		game.yaw = PI*.5-.39
		game.follow = true
		game.frame_shadows()
		assert(game.shadow_range==game.ShadowRange.VALLEY)
		game.follow = false
		game.focus = game.view_book.SCHOOL_FOCUS
		game.pitch = .23
		game.yaw = -.49
		for zoom in [9.95,11.6,12.1]:
			game.distance = zoom
			game.frame_shadows()
			assert(game.shadow_range==(game.ShadowRange.TOWN if zoom<=12. else game.ShadowRange.VALLEY))
			game.follow = true
			game.frame_shadows()
			assert(game.shadow_range==game.ShadowRange.VALLEY)
			game.follow = false
		game.yaw = 2.54
		game.distance = 9.95
		game.frame_shadows()
		assert(game.shadow_range==game.ShadowRange.VALLEY)
		game.pitch = .29
		for portrait in [game.Bluff.Ortega.CENTER,game.Flats.Lunch.SMALL,
				game.Bluff.PRINT_BENCH+Vector3(.25,.68,0),
				game.Flats.Lunch.VIEWS[0],game.Flats.Lunch.VIEWS[1],game.Flats.Lunch.VIEWS[2],
				tram.FOCUS,tram.HERE+Vector3.UP*.4,tram.THERE+Vector3.UP*.4,
				game.view_book.PLAYERS_FOCUS,game.view_book.SCHOOL_FOCUS,
				preload("res://seed_bench.gd").SCHOOL+Vector3.UP*.876]:
			game.focus = portrait
			for zoom in [3.5,3.51,7.5,7.51]:
				game.distance = zoom
				game.frame_shadows()
				var expected: int = game.ShadowRange.DETAIL if zoom<=3.5 else (game.ShadowRange.PLATFORM if zoom<=7.5 else game.ShadowRange.VALLEY)
				assert(game.shadow_range==expected)
				game.follow = true
				game.frame_shadows()
				assert(game.shadow_range==game.ShadowRange.VALLEY)
				game.follow = false
		game.yaw = initial_yaw
		for target in [chart.WEST,chart.EAST,chart.LIFT,game.view_book.CLINIC_FOCUS,
				preload("res://hill_post.gd").FOCUS,preload("res://hill_post.gd").STAMP,
				preload("res://seed_bench.gd").CLINIC+Vector3.UP*.712,
				preload("res://fountain.gd").CENTER+Vector3.UP*.82,
				square+Vector3(0,1.14,.42)]:
			game.focus = target
			game.distance = 7.5
			game.update_view()
			assert(game.sun.directional_shadow_max_distance==span)
			game.follow = true
			game.frame_shadows()
			assert(game.sun.directional_shadow_max_distance==75.)
			game.follow = false
			game.distance = 7.6
			game.update_view()
			assert(game.sun.directional_shadow_max_distance==75.)
		game.pitch = initial_pitch
		game.focus = game.OFFICE_FOCUS
		game.distance = 6.3
		game.update_view()
		assert(game.sun.directional_shadow_mode==level and game.sun.directional_shadow_max_distance==75)
		assert(is_equal_approx(game.sun.directional_shadow_split_1,0.1))
	game.quality = tier
	game.configure()
	return true

func check_stones(game) -> bool:
	var stones = game.scenery.scatter
	var river := preload("res://valley.gd").new()
	var at_water := 0
	for pose in stones.poses:
		var p: Vector3 = pose.origin
		if river.river(p.x,p.z)<1.95 and p.y<-.111:
			assert(p.y<=river.WATER and river.river(p.x,p.z)<1.)
			at_water += 1
	assert(at_water>55)
	river.free()
	var batch: MultiMesh = stones.multimesh
	var camera := Camera3D.new()
	game.add_child(camera)
	camera.fov = 37
	camera.position = Vector3(-5,1,1)
	var box := batch.mesh.get_aabb()
	for level in [2,0,1,0,2]:
		stones.configure(level)
		var count := int(stones.poses.size()*[.55,.82,1.][level])
		assert(count<=[378,564,688][level])
		camera.rotation = Vector3.ZERO
		stones.frame(camera)
		assert(batch.visible_instance_count>0 and batch.visible_instance_count<count)
		var slot := 0
		for i in stones.order:
			if i>=count: continue
			var bounds: AABB = stones.poses[i]*box
			if slot>=batch.visible_instance_count:
				assert(bounds.position.z>camera.position.z)
			else:
				assert(bounds.position.z<=camera.position.z+0.001)
			slot += 1
		assert(slot==count)
		# Restore even when only a corner sees beyond the eye.
		for yaw in [1.49,PI/2,PI]:
			camera.rotation.y = yaw
			stones.frame(camera)
			if stones.multimesh==batch: assert(batch.visible_instance_count==count)
	stones.open_west()
	for level in [2,0,1,2]:
		stones.configure(level)
		var count := int(stones.poses.size()*stones.DENSITY[level])
		for offset in [0.,-.756]:
			camera.v_offset = offset
			for western in [false,true]:
				var side: MultiMesh = stones.west if western else stones.east
				var indices: PackedInt32Array = stones.western_order if western else stones.eastern_order
				var edges: PackedFloat32Array = stones.western_active if western else stones.eastern_active
				for yaw in [-.23,-.52,.18,PI*.5,-PI*.5]:
					camera.rotation = Vector3(-.32,yaw,0.)
					camera.position = Vector3(-24 if western else 9,1.45,3)+camera.basis.z*14.
					stones.frame(camera)
					if yaw==-.23:
						assert(stones.multimesh==side)
						assert(side.visible_instance_count>0 and side.visible_instance_count<count)
					if stones.multimesh!=side: continue
					var planes := camera.get_frustum()
					var rank := 0
					for i in indices:
						if i>=count: continue
						var bounds: AABB = stones.poses[i]*box
						assert(is_equal_approx(bounds.position.x if western else -bounds.end.x,edges[rank]))
						if rank>=side.visible_instance_count:
							# An omitted stone needs a separating plane for its entire box.
							var outside := false
							for plane in planes:
								var separated := true
								for corner in 8:
									if not plane.is_point_over(bounds.get_endpoint(corner)):
										separated = false
										break
								if separated:
									outside = true
									break
							assert(outside)
						rank += 1
					assert(rank==count)
		camera.position = Vector3(0,2,55)
		camera.rotation = Vector3.ZERO
		stones.frame(camera)
		assert(stones.multimesh==batch and batch.visible_instance_count==count)
	camera.free()
	stones.configure(game.quality)
	stones.frame(game.camera)
	return true

class PipeLog extends "res://brass_rack.gd":
	var writes := 0
	var angles := [0.,0.,0.]
	func tilt(i: int, angle: float):
		writes += 1
		angles[i] = angle

func check_rack(game) -> bool:
	var rack := PipeLog.new()
	game.add_child(rack)
	rack.build([1,2,0])
	assert(rack.batches.size()==2 and rack.batches[1].instance_count==3)
	var triangles := 0
	for batch in rack.batches.values():
		triangles += batch.instance_count*(batch.mesh.get_faces().size()/3)
	assert(triangles<=1188)
	var mesh: Mesh = rack.batches[1].mesh
	var arrays := mesh.surface_get_arrays(0)
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	assert(mesh.get_surface_count()==1 and indices.size()/3<=276)
	for j in range(0,indices.size(),3):
		var a := points[indices[j]]
		var b := points[indices[j+1]]
		var c := points[indices[j+2]]
		var face := (c-a).cross(b-a).normalized()
		for k in 3: assert(face.dot(normals[indices[j+k]])>.96)
	var origin: Vector3 = game.camera.position
	for recital in [false,true]:
		for rate in [12,60,120]:
			rack.ring(recital)
			game.camera.position = rack.CENTER+Vector3.BACK*4.
			rack.writes = 0
			var frames := 0
			while rack.elapsed>=0. and frames<rate*5:
				rack.advance(game,1./rate)
				frames += 1
				for i in 3:
					var expected := 0.
					if rack.elapsed>=0.:
						for j in rack.strokes.size():
							var age := rack.elapsed-j*rack.beat
							if rack.strokes[j]==i and age>=0. and age<1.5:
								expected += .136*sin(12.*age)*exp(-3.3*age)
					assert(is_equal_approx(expected,rack.angles[i]))
			assert(rack.elapsed<0. and not rack.swinging and rack.writes<frames*3)
			if rate==60: print("Chime transforms ",rack.writes*7," -> ",rack.writes)
	rack.ring(false)
	rack.advance(game,.12)
	assert(rack.swinging==2 and rack.angles[1]!=0.)
	game.camera.position = origin+Vector3.BACK*100.
	rack.advance(game,.1)
	assert(not rack.swinging and rack.angles==[0.,0.,0.])
	rack.writes = 0
	rack.advance(game,.56)
	assert(not rack.writes and rack.cursor==2)
	game.camera.position = rack.CENTER+Vector3.BACK*4.
	rack.advance(game,.1)
	assert(rack.swinging==6 and rack.writes==2)
	rack.stop()
	assert(rack.angles==[0.,0.,0.] and not rack.swinging)
	game.camera.position = origin
	rack.free()
	return true

func check_whistle(game):
	var plume = preload("res://plume.gd").new()
	game.add_child(plume)
	var pose: Transform3D = game.cars[0].transform
	plume.prime(pose)
	for fps in [12,60,120]:
		for short_call in [true,false]:
			plume.pull(short_call)
			var count := 0
			for frame in fps*2:
				var elapsed: float = float(frame+1)/fps
				plume.advance(1./fps,pose,0.,false)
				if short_call and elapsed>.16 and elapsed<.36:
					assert(plume.whistle_index==4)
				if short_call and elapsed>.225 and elapsed<.37: assert(plume.valve_angle()==0.)
				if elapsed>.05 and elapsed<.14: assert(plume.valve_angle()>.32)
				if elapsed>.45 and elapsed<.59: assert(plume.valve_angle()>.32)
				if elapsed>1.2: assert(plume.valve_angle()==0.)
				assert(plume.whistle_index>=count)
				count = plume.whistle_index
			assert(count==(10 if short_call else 19))
	plume.pull(true)
	plume.advance(.08,pose,0.,false)
	assert(plume.whistle_index==2)
	plume.pull(false)
	assert(plume.whistle_index==0 and plume.blows==plume.DEPARTURE)
	# A large time step must discard stale vapor without filling the pool.
	plume.next_wisp = plume.clock+5.
	var before: int = plume.cursor
	plume.advance(2.,pose,0.,false)
	assert(plume.cursor==before and plume.whistle_index==19)
	plume.free()

# Check the actual six freight pieces, including rotated stacks and ties,
# in cart coordinates. Use the frontmost trim as the window limit.
func check_mail_clearance():
	var line = preload("res://arroyo_tram.gd").new()
	line.wagon("9c3826")
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	var side := AABB(Vector3(-.446,.297,-.315),Vector3(.892,.257,.06))
	var end := AABB(Vector3(-.483,.285,-.305),Vector3(.05,.386,.61))
	for parcel in range(-1,6):
		line.send(parcel)
		for inbound in 2:
			if inbound:
				if parcel<0: continue
				line.reply()
			for pose in line.freight:
				var box: AABB = pose*unit
				for tick in 101:
					var item := AABB(box.position+line.handoff(tick*.01),box.size)
					assert(not item.intersects(side) and not item.intersects(end))
					assert(item.position.z>-.82 and item.end.y<1.16)
					if item.position.z<-.352: assert(item.position.y>=.33)
	line.free()

# Use the actual shell before batching and the swept deck of each truck.
# Sample both directions, including the shorter three-cart station call.
func check_freight_bay(game) -> bool:
	var shell = preload("res://model.gd").new()
	shell.coach(true)
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	var aisle := AABB(Vector3(-1.34,.831,-.44),Vector3(2.67,.995,.79))
	for i in shell.slide_start:
		var box: AABB = shell.groups[0][i][0]*unit
		assert(not box.intersects(aisle),str(box))
	shell.free()
	var cargo = game.cargo
	var car = game.cars[3]
	var sill: Vector3 = car.transform*game.loading[1].doorway
	var inverse: Transform3D = car.transform.affine_inverse()
	for count in [2,3]:
		cargo.prepare("Survey stakes",-1,0 if count==3 else -1)
		assert(cargo.actors.size()==count)
		for outbound in [false,true]:
			var run := (1.19 if count==3 else 1.58) if outbound else 1.4
			var spacing := (.79 if count==3 else 1.03) if outbound else .83
			for tick in 217:
				var previous := AABB()
				for i in count:
					var age: float = tick/60.-spacing*i
					var t := clampf(age/run,0.,1.)
					var pose: Transform3D = inverse*cargo.truck_pose(i,1.-t if outbound else t,car,sill)
					pose.origin.x += cargo.queue_offset(-age,i,spacing) if outbound else cargo.queue_offset(age-run,count-1-i,spacing)
					var deck := pose*AABB(Vector3(-.29,-.332,-.3285),Vector3(.58,.052,.657))
					if deck.end.z>-.44:
						assert(not previous.intersects(deck),str([tick,count,outbound,i]))
						if deck.position.z>-.44: assert(aisle.encloses(deck),str([tick,count,outbound,i,deck]))
					previous = deck
	cargo.baggage()
	return true

func check_hoist() -> bool:
	var lift = preload("res://silver_lift.gd").new()
	lift.build()
	var near := 0
	var far := 0
	for assembly in [lift,lift.trim]:
		for node in assembly.get_children():
			if not node is MultiMeshInstance3D: continue
			var batch: MultiMesh = node.multimesh
			var faces := batch.instance_count*(batch.mesh.get_faces().size()/3)
			near += faces
			if not node.visibility_range_end: far += faces
	assert(far<=456 and near<2100 and far>0)
	print("Silver Bend lift triangles %d close / %d distant"%[near,far])
	lift.free()
	return true

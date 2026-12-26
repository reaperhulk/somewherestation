extends SceneTree

func check_sphere(segments: int, rings: int):
	var source := SphereMesh.new()
	source.radial_segments = segments
	source.rings = rings
	source.material = StandardMaterial3D.new()
	var reduced := preload("res://model.gd").round_mesh(source)
	assert(reduced.surface_get_material(0)==source.material)
	assert(reduced.surface_get_array_len(0)==2+segments*rings)
	assert(not (reduced.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV))
	var actual := reduced.get_faces()
	assert(actual.size()==segments*rings*6)
	var original := source.get_faces()
	var cursor := 0
	for i in range(0,original.size(),3):
		var a := original[i]
		var b := original[i+1]
		var c := original[i+2]
		# Ignore collapsed pole edges, then compare every surviving triangle
		# in order to catch missing faces or reversed winding.
		if minf(a.distance_to(b),minf(a.distance_to(c),b.distance_to(c)))<0.00001:
			continue
		for j in 3:
			assert(actual[cursor].is_equal_approx(original[i+j]))
			cursor += 1
	assert(cursor==actual.size())

func check_stone(rock: ArrayMesh):
	var arrays := rock.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(points.size()==7 and indices.size()==30)
	# Closed, convex and wound clockwise from outside. Each directed
	# edge has one opposite and all corners stay in the old unit envelope.
	var edges := {}
	for i in points.size():
		assert(points[i].abs()[points[i].abs().max_axis_index()]<=.5)
		assert(normals[i].dot(points[i].normalized())>.999)
	for j in range(0,indices.size(),3):
		var a := points[indices[j]]
		var outward := (points[indices[j+2]]-a).cross(points[indices[j+1]]-a)
		assert(outward.dot(a)>.001)
		for p in points: assert(outward.dot(p-a)<.00001)
		for k in 3:
			var edge := Vector2i(indices[j+k],indices[j+(k+1)%3])
			assert(not edges.has(edge))
			edges[edge] = true
	for edge in edges: assert(edges.has(Vector2i(edge.y,edge.x)))

func check_caps(n: int):
	var source := CylinderMesh.new()
	source.radial_segments = n
	source.rings = 0
	source.height = 1
	source.top_radius = 0.5
	source.bottom_radius = 0.5
	source.material = StandardMaterial3D.new()
	var drum := preload("res://model.gd").capped_mesh(source)
	assert(drum.surface_get_material(0)==source.material)
	var faces := drum.get_faces()
	assert(faces.size()==(4*n-4)*3)
	assert(faces.slice(0,n*6)==source.get_faces().slice(0,n*6))
	for cap in 2:
		var area := 0.0
		var start := n*6+cap*(n-2)*3
		for i in range(start,start+(n-2)*3,3):
			var a := faces[i]
			var b := faces[i+1]
			var c := faces[i+2]
			assert(a.y==0.5-cap and b.y==a.y and c.y==a.y)
			var signed_area := (c-a).cross(b-a).y*(1-2*cap)*0.5
			assert(signed_area>0)
			area += signed_area
		# Compare against the actual packed positions of the source rim.
		var original := source.get_faces()
		var expected := 0.0
		for k in range((2+cap)*n*3,(3+cap)*n*3,3):
			expected += (original[k+2]-original[k]).cross(original[k+1]-original[k]).length()*0.5
		assert(absf(area-expected)<0.000001)

	# Check every triangle in the distance mesh, including the UV seam.
	var far := preload("res://model.gd").distant_ring(n)
	assert(far.size()==(2*n-4)*3)
	var data := source.get_mesh_arrays()
	var positions: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var cap_area := 0.
	for i in range(0,far.size(),3):
		var a := positions[far[i]]
		var b := positions[far[i+1]]
		var c := positions[far[i+2]]
		var normal := (c-a).cross(b-a)
		assert(normal.dot(a)>0.)
		if i<3*n:
			assert(normal.y==0.)
			for j in 3:
				assert(absf(uv[far[i+j]].x-uv[far[i]].x)<=2./n+.00001)
		else:
			assert(a.y==b.y and b.y==c.y)
			cap_area += absf(normal.y)*.5
	assert(is_equal_approx(cap_area,n*.125*sin(2.*TAU/n)))

# The headless renderer discards custom data. Inspect it before upload.
class FreightProbe extends "res://freight.gd":
	var marks: Array
	func repack():
		marks = groups[1].map(func(piece): return piece[2].a)
		super.repack()

func check_tower():
	var tower = preload("res://model.gd").new()
	tower.water_tower()
	var unit := AABB(-Vector3.ONE*0.5,Vector3.ONE)
	var tank: AABB = tower.groups[1][0][0]*unit
	var rim: AABB = tower.groups[1][4][0]*unit
	assert(rim.position.y<=tank.end.y and rim.end.y>=tank.end.y)
	var deck: AABB
	for part in tower.groups[5]:
		if part[2].r==tower.DECKING:
			assert(not deck.has_volume() and part[2].a==9)
			deck = part[0]*unit
	assert(deck.has_volume() and deck.intersects(tank))
	# Check both rails from platform to roof and both band supports.
	var rails := 0
	for part in tower.groups[0]:
		var rail: AABB = part[0]*unit
		if rail.size.y<3.: continue
		assert(is_equal_approx(rail.position.y,0.34) and rail.end.y>rim.end.y)
		assert(not rail.intersects(deck) and not rail.intersects(rim))
		var supports := 0
		for fitting in tower.groups[5]:
			var box: AABB = fitting[0]*unit
			if box.intersects(rail) and box.intersects(tank): supports += 1
		assert(supports==2)
		rails += 1
	assert(rails==2 and tower.groups[5].size()<=36)
	tower.free()

func check_casks():
	var model = preload("res://model.gd").new()
	var center := Vector3(-4.3,0.57,5.68)
	model.cask(center,0.48,0.49,"b57742",1.38)
	assert(model.groups[1].size()==2)
	for half in 2:
		var ring: Array = model.groups[1][half]
		var pose: Transform3D = ring[0]
		assert(ring[2].r==32+half)
		assert(pose.basis.get_scale().is_equal_approx(Vector3(0.48,0.245,0.48)))
		assert((pose*Vector3(0,0.5-half,0)).is_equal_approx(center))
	model.free()
	# Rebooking the same shape must still rebrand both loads.
	var cargo := FreightProbe.new()
	for request in ["Apple barrels","Wildflower honey","Apple barrels"]:
		cargo.prepare(request)
		assert(cargo.packing=="barrel" and cargo.actors.size()==2)
		for cart in cargo.actors:
			var drums: Array = cart[2].filter(func(part): return part[0]==1 and part[3]==0)
			assert(drums.size()==2)
			for half in 2:
				assert(drums[half][2].basis.get_scale().is_equal_approx(Vector3(0.535,0.2795,0.535)))
				assert(cargo.marks[drums[half][1]]==(2 if request=="Wildflower honey" else 1))
	cargo.free()

func check_coach_paint():
	var panels = preload("res://coach_panels.gd").new()
	for mask in range(1,8):
		panels.mount(mask)
		var scenes := 0
		for town in 3:
			if mask & (1<<town): scenes += 1
		assert(panels.mesh.get_surface_count()==1)
		var faces: PackedVector3Array = panels.mesh.get_faces()
		assert(faces.size()==12*scenes)
		for v in faces:
			assert(v.y>0.924 and v.y<1.146 and absf(v.x)<1.57)
			# The door's right edge reaches -0.12 at full travel.
			if v.z<0: assert(v.x> -0.12 and v.z< -0.50)
			else: assert(v.z>0.525 and v.x>-.8)
	for story in 9:
		panels.mount(0,1<<story)
		assert(panels.mesh.get_surface_count()==1)
		var data: Array = panels.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
		assert(verts.size()==8 and panels.mesh.get_faces().size()==12)
		for j in 8:
			var v := verts[j]
			assert(absf(v.z)>0.625 and v.y>1.855 and v.y<2.005 and absf(v.x)<1.7)
			assert(absf(v.x*signf(v.z)-(story-4)*panels.SPACING)<0.183)
			assert(floori(uv[j].x*3)==story%3 and floori(uv[j].y*8)==5+story/3)
	panels.free()

func check_roofing_tin():
	var cargo := preload("res://freight.gd").new()
	cargo.roofing_tin(Vector3.ZERO)
	var parts: Array = cargo.groups[0]
	assert(parts.size()==11 and cargo.groups[1].is_empty())
	var boxes := []
	var unit := AABB(-Vector3.ONE*.5,Vector3.ONE)
	for piece in parts:
		var bounds: AABB = piece[0]*unit
		assert(bounds.position.y>=-.00001 and bounds.end.y<.43)
		assert(maxf(-bounds.position.z,bounds.end.z)<.3285)
		assert(maxf(-bounds.position.x,bounds.end.x)<.29)
		boxes.append(bounds)
	assert(parts[0][2].r==cargo.TIN_LOAD)
	var load_box: AABB = boxes[0]
	for i in [1,6]:
		var foot: AABB = boxes[i]
		var band: AABB = boxes[i+3]
		assert(is_zero_approx(foot.position.y))
		assert(is_equal_approx(foot.end.y,load_box.position.y))
		assert(is_equal_approx(band.position.y,load_box.end.y))
		assert(is_equal_approx(boxes[i+4].position.y,band.end.y))
		assert(is_equal_approx(boxes[i+1].end.x,load_box.position.x))
		assert(is_equal_approx(boxes[i+2].position.x,load_box.end.x))
	cargo.free()

func check_freight_roof():
	var car = preload("res://model.gd").new()
	car.freight_roof()
	var walk := []
	var cleats := []
	assert(car.groups[0].size()<=18)
	for item in car.groups[0]:
		var pose: Transform3D = item[0]
		for i in 8:
			var corner := pose*Vector3((i&1)-0.5,((i>>1)&1)-0.5,((i>>2)&1)-0.5)
			assert(absf(corner.x)<1.74 and absf(corner.z)<0.65)
			assert(corner.y<2.28 and corner.y>0.82)
			if corner.y<1.855: assert(corner.x>1.56)
		if pose.origin.y>2.12: walk.append(pose)
		elif pose.origin.y>2.09: cleats.append(pose)
	assert(walk.size()==3 and cleats.size()==5)
	for rail in walk:
		for base in cleats:
			var contact: Vector3 = rail.affine_inverse()*(base*Vector3(0,0.5,0))
			assert(absf(contact.x)<0.5 and contact.y>=-0.5 and contact.y< -0.45)
			assert(absf(rail.origin.z)+rail.basis.z.length()/2<base.basis.z.length()/2)
	car.free()

func check_clerestory():
	var car = preload("res://model.gd").new()
	car.clerestory()
	assert(car.groups[0].size()<=12)
	var lights := 0
	for item in car.groups[0]:
		var pose: Transform3D = item[0]
		if item[2].r==car.CLERESTORY: lights += 1
		# Keep the assembly within the volume swept in the tunnel test
		# and inset from the story plates carried by the fascia.
		for i in 8:
			var corner := pose*Vector3((i&1)-0.5,((i>>1)&1)-0.5,((i>>2)&1)-0.5)
			assert(absf(corner.x)<1.70 and absf(corner.z)<0.42)
			assert(corner.y>1.855 and corner.y<2.28)
	assert(lights==1)
	# The sloped wooden ends must reach the fascia and meet the tin.
	for side in [-1,1]:
		var cap: Transform3D = car.groups[0][3 if side<0 else 6][0]
		var support: Transform3D = car.groups[0][2 if side<0 else 5][0]
		var seat := cap.affine_inverse()*(support*Vector3(0,0.5,0))
		assert(absf(seat.x)<0.5 and absf(seat.y)<0.5)
		assert((support*Vector3(0.5*side,0.5,0)).y<=2.005)
	car.free()

func check_window_seats():
	for freight in [false,true]:
		var car = preload("res://model.gd").new()
		car.coach(freight)
		var rows := [[],[]]
		var walls := []
		for part in car.groups[0]:
			var pane: Color = part[2]
			if pane.r==car.COACH_WALL:
				var frame: Transform3D = part[0]
				assert(is_equal_approx(pane.g,frame.origin.x))
				assert(is_equal_approx(frame.origin.y,1.34))
				var surface := frame.origin.z+pane.a*frame.basis.z.z/2
				assert(is_equal_approx(surface,0.525 if pane.a>0 else -0.5))
				walls.append(int(pane.a))
			if pane.r not in [16.,17.]: continue
			var row := int(part[0].origin.z>0)
			rows[row].append(int(pane.a))
		assert(walls==([] if freight else [1,-1]))
		# The door occupies the first two windows on the platform side.
		assert(rows==([[],[]] if freight else [[2,5,6],[1,2,5,6]]))
		car.free()

func check_boxcar_navigation():
	var signs := preload("res://freight_marks.gd").new()
	for mask in range(1,512):
		signs.marks.clear()
		for i in 9: signs.marks.append(0 if mask & (1<<i) else -1)
		var found := [signs.marks.find(0)]
		var cursor := 0
		while cursor<found.size():
			for key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
				var target := signs.step(found[cursor],key)
				assert(signs.marks[target]==0)
				if target not in found: found.append(target)
			cursor += 1
		assert(found.size()==signs.marks.count(0))
	signs.free()

func check_trio():
	const Players = preload("res://players.gd")
	var band := Players.new()
	var other := Players.new()
	var close := band.mesh
	assert(other.mesh==close)
	assert(Players.fingering(-1.)==0 and Players.fingering(24.)==0)
	assert(Players.fingering(.1)==24 and Players.fingering(1.1)==0)
	assert(Players.fingering(3.49)==0 and Players.fingering(3.5)==8)
	assert(Players.fingering(6.4)==72 and Players.fingering(7.4)==13)
	assert(Players.fingering(13.49)==0 and Players.fingering(13.5)==8)
	assert(Players.fingering(16.39)==13 and Players.fingering(16.4)==29)
	assert(Players.fingering(16.9)==5 and Players.fingering(22.)==8)
	for change in [1.,3.5,6.,7.,13.5,16.4,16.9,24.]:
		var stroke := Players.pose(change+.0425)
		assert(stroke.y==Players.fingering(change-.01) and stroke.z==Players.fingering(change))
		assert(is_equal_approx(stroke.w,.5))
	band.conduct(1.75)
	var beat := band.beat
	var paint := band.material_override
	band.select_detail(10.,720.)
	assert(band.mesh==close)
	band.select_detail(10.,660.)
	var wide := band.mesh
	assert(wide!=close and other.mesh==close)
	band.select_detail(10.,720.)
	assert(band.mesh==wide)
	band.select_detail(10.,810.)
	assert(band.mesh==close and band.material_override==paint and band.beat==beat)
	assert(other.beat==-1. and other.material_override!=paint)
	assert(wide.surface_get_array_len(0)<=2968 and close.surface_get_array_len(0)<=3893)
	for casting in [wide,close]:
		assert(casting.get_surface_count()==1)
		var faces: PackedVector3Array = casting.get_faces()
		assert(faces.size()==3*(2246 if casting==wide else 3582))
		for i in range(0,faces.size(),3):
			assert((faces[i+1]-faces[i]).cross(faces[i+2]-faces[i]).length_squared()>1e-15)
		var tags: PackedVector2Array = casting.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		var finishes: PackedVector2Array = casting.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
		var vertices: PackedVector3Array = casting.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var contacts := [0,0,0,0,0,0,0,0,0]
		for i in tags.size():
			if tags[i].y<3: continue
			assert(casting==close)
			var seat := int(tags[i].x)
			var key := int(tags[i].y)-3
			band.player = seat
			var delta: Vector3 = vertices[i]-band.valve(key)
			assert(delta.y>=.15 and delta.y<.195)
			# The fingertip and button overlap by a millimetre. They
			# carry the same joint tag throughout the 15 mm stroke.
			if absf(delta.y-.16)<.0001: contacts[seat*3+key] |= 1
			if absf(delta.y-.161)<.0001: contacts[seat*3+key] |= 2
		assert(contacts.count(3 if casting==close else 0)==9)
		var faces_per_seat := [0,0,0]
		var coats := [0,0,0]
		for i in tags.size():
			if finishes[i].y==0.: continue
			assert(casting==close and tags[i].y==1.)
			var seat := int(tags[i].x)
			if finishes[i].y<0.: coats[seat] += 1
			else: faces_per_seat[seat] += 1
		for player in 3:
			for joint in 3: assert(Vector2(player,joint) in tags)
			if casting==close: assert(faces_per_seat[player]>=110 and coats[player]>=40)
	band.free()
	other.free()
	var group := preload("res://letter_band.gd").new()
	for mask in range(1,8):
		group.arrange(mask)
		assert(group.mesh.get_surface_count()==1 and group.mesh.get_faces().size()<18000)
		var tags: PackedVector2Array = group.mesh.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV]
		for i in 3: assert((Vector2(i,0) in tags)==bool(mask&(1<<i)))
		assert((Vector2(0,5) in tags)==bool(mask&1))
		assert((Vector2(1,6) in tags)==bool(mask&2))
		group.perform(1.09)
		var score: Vector4 = group.material_override.get_shader_parameter("score")
		assert(score.y==3 and score.z==0 and is_equal_approx(score.w,.5))
	group.free()

func check_shop_roofs():
	var cube := AABB(-Vector3.ONE*.5,Vector3.ONE)
	for level in range(1,4):
		var shop := preload("res://model.gd").new()
		shop.storefront(level)
		var front := AABB()
		var wall := AABB()
		var attic := AABB()
		var sheets := []
		for item in shop.groups[0]:
			var pose: Transform3D = item[0]
			var finish: Color = item[2]
			if finish.r==shop.CLAPBOARD:
				front = pose*cube
			if finish.r==shop.DEPOT_SIDING and finish.a== -1: wall = pose*cube
			if finish.r==shop.DEPOT_SIDING and finish.a==0: attic = pose*cube
			if finish.r==4: sheets.append(pose)
		assert(sheets.size()==2 and wall.has_volume() and front.has_volume())
		assert(attic.size.x>=wall.size.x and attic.position.y<wall.end.y and attic.end.y>wall.end.y)
		for sheet: Transform3D in sheets:
			var side := signf(sheet.origin.z-wall.get_center().z)
			# The ridge overlaps the apex. The lower corners of the
			# tapered gable must land inside the tin on their own side.
			for x in [attic.position.x,attic.end.x]:
				var apex := Vector3(x,attic.end.y,attic.get_center().z)
				var foot := Vector3(x,attic.position.y,attic.get_center().z+side*attic.size.z*.5)
				assert(cube.has_point(sheet.affine_inverse()*apex))
				assert(cube.has_point(sheet.affine_inverse()*foot))
			if side>0:
				for x in [-.5,.5]:
					for y in [-.5,.5]:
						assert(front.has_point(sheet*Vector3(x,y,.5)))
		shop.free()

func check_storefronts():
	var toy := preload("res://yard_train.gd").new()
	toy.mount(9,6,1,6,63,6,6|(7<<3)|(5<<6))
	var clay := preload("res://market_pottery.gd").new()
	clay.mount((1<<18)-1)
	var loans := preload("res://loan_display.gd").new()
	loans.mount(7)
	# Both silhouettes keep 24 pairs of triangles between the same
	# shoulder rings on each of the three painted pots.
	for variant in [clay.detailed,clay.distant]:
		var faces: PackedVector3Array = variant.get_faces()
		var shoulder := 0
		for i in range(0,faces.size(),3):
			var heights := Vector3(faces[i].y,faces[i+1].y,faces[i+2].y)
			if is_equal_approx(heights[heights.min_axis_index()],.678) and is_equal_approx(heights[heights.max_axis_index()],.718):
				shoulder += 1
		assert(shoulder==3*24*2)
	for prop in [toy,clay,loans]:
		var near_mesh: ArrayMesh = prop.mesh
		prop.select_detail(10.,1900.)
		assert(prop.mesh==near_mesh)
		prop.select_detail(10.,1000.)
		var far_mesh: ArrayMesh = prop.mesh
		for variant in [near_mesh,far_mesh]:
			assert(preload("res://model.gd").PRINT_BOUNDS.encloses(prop.transform*variant.get_aabb()))
			assert(variant.get_surface_count()==1)
			assert(variant.surface_get_material(0)==near_mesh.surface_get_material(0))
		assert(far_mesh.get_faces().size()<near_mesh.get_faces().size())
		assert(near_mesh.get_aabb().grow(.005).encloses(far_mesh.get_aabb()))
		assert(far_mesh.get_aabb().grow(.005).encloses(near_mesh.get_aabb()))
		prop.select_detail(10.,1900.)
		assert(prop.mesh==far_mesh)
		prop.select_detail(10.,2200.)
		assert(prop.mesh==near_mesh)
		print(prop.get_script().resource_path," triangles ",near_mesh.get_faces().size()/3," to ",far_mesh.get_faces().size()/3)
		prop.free()

func check_tender():
	var tank := preload("res://tender.gd").new()
	var close: Mesh = tank.mesh
	check_pile(close,450)
	tank.select_detail(10.,290.)
	assert(tank.mesh==close)
	tank.select_detail(10.,260.)
	var far: Mesh = tank.mesh
	check_pile(far,192)
	assert(close.surface_get_material(0)==far.surface_get_material(0))
	tank.select_detail(10.,290.)
	assert(tank.mesh==far)
	tank.select_detail(10.,330.)
	assert(tank.mesh==close)
	tank.select_detail(10.,610.,10.)
	assert(tank.mesh==close)
	tank.select_detail(10.,700.,10.)
	var fitted: Mesh = tank.mesh
	check_pile(fitted,1050)
	assert(fitted.surface_get_material(0)==close.surface_get_material(0))
	tank.select_detail(10.,610.,10.)
	assert(tank.mesh==fitted)
	tank.select_detail(10.,550.,10.)
	assert(tank.mesh==close)
	tank.free()

func check_pile(pile: Mesh, triangles: int):
	assert(pile.get_surface_count()==1)
	var paint := pile.surface_get_material(0) as ShaderMaterial
	assert(paint.get_shader_parameter("hatch")==preload("res://water_crane.gd").HATCH.x)
	assert(paint.get_shader_parameter("chips")==preload("res://art/ballast.png"))
	assert(paint.get_shader_parameter("steel")==preload("res://art/rolled_steel.png"))
	var leaf: Texture2D = paint.get_shader_parameter("lining")
	assert(leaf.get_size()==Vector2(1024,384) and leaf.get_image().has_mipmaps())
	var arrays := pile.surface_get_arrays(0)
	var faces := pile.get_faces()
	assert(faces.size()==triangles*3)
	var area := 0.
	var highest := 0.
	var deck := 0
	var straps := [0,0,0]
	var lids := {}
	var sides := 0
	for i in range(0,faces.size(),3):
		var index: int = arrays[Mesh.ARRAY_INDEX][i]
		var code: Vector2 = arrays[Mesh.ARRAY_TEX_UV][index]
		if code.x==0.:
			assert(faces[i].y>.38+.39*.5)
		if code.x>=7.:
			straps[int(code.x)-7] += 1
			for point in faces.slice(i,i+3):
				if code.x==7.:
					assert(point.y>=.5849 and point.y<=.7451)
					assert(absf(point.z)>=.5199 and absf(point.z)<.539)
				else:
					assert(point.y>=1.4299 and point.y<=1.5581)
					assert(absf(point.z)>=(.4489 if code.x==9. else .4829) and absf(point.z)<.503)
					assert(point.x>=-.9401 and point.x<=.2851)
			continue
		if code.x>=4.:
			var side := signf(faces[i].z)
			for point in faces.slice(i,i+3):
				assert(point.z*side>.52*.84+.115*.5 and absf(point.z)<.6)
				assert(point.y>.25 and point.y<.59)
			if code.x==5. and arrays[Mesh.ARRAY_NORMAL][index].z*side>.99:
				var x := faces[i].x-code.y*.122
				var axle := roundi(x*100.)
				assert(preload("res://model.gd").TENDER_AXLES.has(axle/100.))
				var key := Vector2i(axle,int(side))
				lids[key] = lids.get(key,0)+1
			continue
		if code.x==1.:
			var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][index]
			if code.y<-.5:
				assert(normal.y>.99)
				deck += 1
			elif code.y>.5:
				assert(absf(normal.z)>.99)
				sides += 1
		if code.x<2.5: continue
		var a := faces[i]
		var b := faces[i+1]
		var c := faces[i+2]
		var normal := (c-a).cross(b-a)
		assert(normal.y>0.)
		area += normal.y*0.5
		for point in [a,b,c]:
			assert(point.y>1.43 and absf(point.z)<0.483 and point.x> -0.965)
			assert(point.x<preload("res://water_crane.gd").HATCH.x-0.215)
			highest = maxf(highest,point.y)
	assert(straps==([80,80,24] if triangles==1050 else [0,0,0]))
	assert(lids.size()==(8 if triangles==1050 else 0))
	for n in lids.values(): assert(n==2)
	assert(deck==2 and sides==4)
	assert(highest>1.68 and highest<1.8)
	assert(absf(area-1.245*0.922)<0.00001)

func check_cottonwoods(grove):
	var depot := preload("res://model.gd").new()
	grove.trunks(depot)
	assert(depot.groups[0].size()==24 and grove.canopy_count==96)
	for tree in 2:
		for j in 6:
			var limb: Transform3D = depot.groups[0][tree*12+6+j][0]
			var axis := limb.basis.y.normalized()
			var half := (limb.basis.y.length()-limb.basis.x.length()*0.43)*0.5
			var fork: Transform3D = depot.groups[0][tree*12+2*(j/2)+1][0]
			assert((limb.origin-axis*half).distance_to(fork.origin+fork.basis.y*0.5)<0.03)
			var tip := limb.origin+axis*half
			for k in 8:
				var card: Transform3D = grove.poses[tree*48+j*8+k]
				var center := card.origin+Vector3.UP*card.basis.y.length()*0.46
				assert(center.distance_to(tip)<0.511)
	depot.free()

func check_foliage(grove) -> PackedVector2Array:
	# Crop only fully transparent strips of each tile. The existing atlas
	# sampler already insets all four edges by 0.009 to avoid bleeding.
	var atlas := preload("res://art/valley.png").get_image()
	assert(atlas.get_size()==Vector2i(1536,1024))
	for i in 6:
		var tile := atlas.get_region(Rect2i((i%3)*512,(i/3)*512,512,512))
		var ink := Rect2(tile.get_used_rect())
		var crop: Vector3 = grove.TRIM[i]
		var low := (Vector2(crop.x,crop.y)*0.982+Vector2.ONE*0.009)*512
		var high := (Vector2(1.-crop.x,crop.z)*0.982+Vector2.ONE*0.009)*512
		if crop.x>0:
			assert(low.x+8<ink.position.x and high.x-8>ink.end.x)
		assert(low.y+8<ink.position.y)
		if crop.z<1: assert(high.y-8>ink.end.y)
	# Measure both crossed planes in world units before the wind shear.
	var areas := PackedVector2Array([Vector2.ZERO])
	for i in grove.poses.size():
		var basis: Basis = grove.poses[i].basis
		var area := 2.*basis.x.length()*basis.y.length()
		var tag: Color = grove.variants[i]
		var crop: Vector3 = grove.TRIM[int(tag.r+3*tag.g)]
		areas.append(areas[-1]+Vector2(area,area*(1.-2.*crop.x)*(crop.z-crop.y)))
	return areas

func check_guest_costumes():
	var hotel := preload("res://hotel.gd").new()
	for room in 3:
		var train := preload("res://travelers.gd").new()
		var balcony := preload("res://model.gd").new()
		balcony.street_details = true
		for model in [train,balcony]:
			model.tailor(Vector3.ZERO,1.0,hotel.HAIR[room],room)
		# Lace and the bow tie move to the shadowless box batch. Round
		# details keep the same paint and position relative to the head.
		assert(balcony.groups[5]==train.groups[0])
		assert(balcony.groups[2]==train.groups[2])
		assert(balcony.groups[2].size()==(2 if room==1 else 7))
		assert(balcony.groups[1]==[train.groups[1].back()])
		train.free()
		balcony.free()

func check_balcony():
	var hotel := preload("res://hotel.gd").new()
	var plants := preload("res://planters.gd").new()
	var previous: Mesh
	for room in [1,0,2]:
		hotel.rooms[room] = hotel.READY
		plants.balcony(hotel)
		var buds := plants.mesh
		assert(buds!=previous)
		hotel.rooms[room] = hotel.VISITING
		plants.balcony(hotel)
		assert(plants.mesh==buds)
		hotel.stays[room] = 1
		hotel.rooms[room] = hotel.READY
		plants.balcony(hotel)
		previous = plants.mesh
		assert(previous.get_faces().size()>buds.get_faces().size())
		hotel.stays[room] = 4
		hotel.rooms[room] = hotel.PACKED
		var next := preload("res://planters.gd").new()
		next.balcony(hotel)
		assert(next.mesh==previous and next.mesh.surface_get_material(0)!=null)
		assert(next.visibility_range_end==23. and next.scale==Vector3.ONE*0.5)
		next.free()
	assert(previous.get_faces().size()==3*(21*28+7*7*22))
	plants.free()

func check_keepsakes():
	# An incomplete set still has fixed slots. Check every illustration
	# with every possible recipient using the actual uploaded UVs.
	var display := preload("res://keepsakes.gd").new()
	assert(display.PRINT.get_image().has_mipmaps())
	for item in 9:
		for town in 3:
			var homes := [-1,-1,-1,-1,-1,-1,-1,-1,-1]
			homes[item] = town
			display.mount(homes)
			var arrays := display.mesh.surface_get_arrays(0)
			var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
			assert(points.size()==8 and uv.size()==8)
			for j in 8:
				var pixel := uv[j]*Vector2(768,384)
				var local := points[j]-display.box(item/3)
				assert(roundi(local.x/display.STEP)==item%3-1)
				assert(absf(local.y)<0.073 and local.z>0.128)
				if j<4:
					assert(int(pixel.x/256)==item%3 and int(pixel.y/112)==item/3)
				else:
					assert(int(pixel.x/256)==town and pixel.y>336)
	display.free()

func _init():
	check_fountain()
	check_schoolhouse()
	check_packing_house()
	check_rock_faces()
	check_guest_costumes()
	check_balcony()
	check_keepsakes()
	check_trio()
	check_tender()
	check_storefronts()
	check_shop_roofs()
	check_boxcar_navigation()
	check_roofing_tin()
	check_freight_roof()
	check_clerestory()
	check_window_seats()
	check_coach_paint()
	check_tower()
	check_casks()
	check_caps(12)
	check_caps(16)
	check_sphere(5,1)
	check_sphere(7,2)
	var first := preload("res://model.gd").new()
	var second := preload("res://model.gd").new()
	for shape in [1,2,3]:
		assert(first.part_mesh(shape)==second.part_mesh(shape))
	# World-space grit lets the scatter share all seven corners.
	var rock: Mesh = first.part_mesh(3)
	check_stone(rock)
	assert(rock.surface_get_format(0)&Mesh.ARRAY_FORMAT_NORMAL)
	assert(not (rock.surface_get_format(0)&Mesh.ARRAY_FORMAT_TEX_UV))
	assert(rock.surface_get_material(0).shader==preload("res://stone.gdshader"))
	for shape in [2,3]:
		first.part(Vector3.ZERO,Vector3.ONE,"73422b",Vector3.ZERO,shape)
	var paint := Color("73422b")
	assert(first.groups[2][0][1]==paint)
	var linear := Color(pow(paint.r,2.2),pow(paint.g,2.2),pow(paint.b,2.2))
	assert(first.groups[3][0][1].is_equal_approx(linear))
	# Check the colors before upload so the dummy renderer can run this too.
	var palette_size: int = first.linear_paints.size()
	for shape in [0,1,4,5]:
		second.part(Vector3.ZERO,Vector3.ONE,"73422b",Vector3.ZERO,shape)
		assert(second.groups[shape][0][1].is_equal_approx(paint if shape==4 else linear))
	assert(first.linear_paints.size()==palette_size)
	first.finish()
	assert(first.get_child_count()==2)
	for node in first.get_children():
		assert(node.multimesh.use_colors and not node.multimesh.use_custom_data)
	# Coach occupancy and dusk values must stay independent.
	for shape in [0,4]:
		assert(first.part_mesh(shape).material!=second.part_mesh(shape).material)
	first.free()
	second.free()
	var terrain := preload("res://valley.gd").new()
	check_terrain(terrain)
	check_east_ground(terrain)
	var bridges := 0
	var previous := false
	for i in 720:
		var angle := i*TAU/720
		var x := -12*sin(angle)
		var z := 7.8*cos(angle)
		var y := terrain.elevation(x,z)
		assert(y<=0)
		var over_water := y<terrain.WATER
		if over_water and not previous:
			bridges += 1
		previous = over_water
	assert(bridges==2)
	for pole in preload("res://wire_office.gd").POSTS:
		assert(terrain.rail(pole.x,pole.z)>0.9)
	var ridge := preload("res://mesas.gd").new()
	var cliffs := ridge.mesh
	assert(cliffs.get_surface_count()==1)
	var arrays := cliffs.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var triangles: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(points.size()>1000 and triangles.size()/3<=5000)
	for point in points:
		assert(point.is_finite() and absf(point.x)<16 and absf(point.z)<11)
		assert(terrain.rail(point.x,point.z)>1.0 and terrain.river(point.x,point.z)>1.1)
		if point.y<0:
			assert(point.y<terrain.elevation(point.x,point.z))
	check_distant_rocks(ridge,points,triangles)
	ridge.free()
	var grove := preload("res://flora.gd").new()
	# Read generated positions before upload. Headless MultiMesh reads
	# can return identity transforms for every instance.
	grove.scatter(terrain)
	check_cottonwoods(grove)
	var areas := check_foliage(grove)
	for i in range(grove.canopy_count,grove.poses.size()):
		var position := grove.poses[i].origin
		assert(terrain.rail(position.x,position.z)>0.90)
		assert(position.y>terrain.WATER)
	grove.free()
	grove = preload("res://flora.gd").new()
	grove.build(terrain)
	# Preserve winding, the atlas orientation and the hinge at the base
	# when sharing vertices across each pair of foliage triangles.
	var cards := grove.multimesh.mesh.surface_get_arrays(0)
	var corners: PackedVector3Array = cards[Mesh.ARRAY_VERTEX]
	assert(cards[Mesh.ARRAY_TEX_UV]==null and cards[Mesh.ARRAY_NORMAL]==null)
	var table: PackedVector4Array = grove.card_table()
	assert(table.size()==24)
	var order: PackedInt32Array = cards[Mesh.ARRAY_INDEX]
	assert(corners.size()==8 and order.size()==12)
	for k in order.size():
		var tile: Vector2 = [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN][k%6]
		var v := Vector3(tile.x-0.5,1-tile.y,0).rotated(Vector3.UP,(k/6)*PI/2)
		assert(corners[order[k]].is_equal_approx(v))
		for t in 6:
			var crop: Vector3 = grove.TRIM[t]
			var uv := Vector2(lerpf(crop.x,1.-crop.x,tile.x),lerpf(crop.y,crop.z,tile.y))
			var atlas := (Vector2(lerpf(0.009,0.991,uv.x),lerpf(0.009,0.991,uv.y))+Vector2(t%3,t/3))/Vector2(3,2)
			var record := table[4*t+order[k]%4]
			assert(Vector2(record.x,record.y).is_equal_approx(atlas))
			assert(is_equal_approx(record.z,1.-2.*crop.x))
			assert(is_equal_approx(record.w,1.-uv.y))
	var previous_count := 0
	for quality in 3:
		grove.configure(quality)
		var amount := grove.multimesh.visible_instance_count
		# Pin the seeded scene here so tier drift fails before export.
		assert(amount-grove.canopy_count==[634,1083,1321][quality])
		assert(amount>previous_count and amount>grove.canopy_count)
		var area := areas[amount]
		print("Foliage tier %d   %.2f to %.2f   %.2f%% less area"%[quality,area.x,area.y,100.*(1.-area.y/area.x)])
		assert(area.y<area.x*0.88)
		previous_count = amount
	assert(previous_count==grove.multimesh.instance_count)
	grove.free()
	terrain.free()
	print("Valley tests passed")
	quit()

func check_distant_rocks(ridge, points: PackedVector3Array, triangles: PackedInt32Array):
	var far: PackedInt32Array = ridge.distant_cliffs(ridge.BUTTES,triangles)
	assert(far.size()==3026*3)
	assert(far.slice(-178*3)==triangles.slice(-178*3))
	assert(check_rims(points,triangles)==check_rims(points,far))
	# Each low-detail wall may reference only its own full-detail butte.
	var first := 0
	var reduced := 0
	for spec in ridge.BUTTES:
		var spans: int = spec[5]
		var vertices := {}
		for index in triangles.slice(first,first+spans*72): vertices[index] = true
		for index in far.slice(reduced,reduced+spans*48): assert(vertices.has(index))
		first += spans*72
		reduced += spans*48

func check_rims(points: PackedVector3Array, triangles: PackedInt32Array) -> Dictionary:
	# Each rim must close, with only the buried bottom edge left open.
	var edges := {}
	for i in triangles.size():
		var a := triangles[i]
		var b := triangles[i-2] if i%3==2 else triangles[i+1]
		var edge := Vector2i(mini(a,b),maxi(a,b))
		edges[edge] = edges.get(edge,0)+1
	for edge in edges:
		assert(edges[edge]==2 or (edges[edge]==1 and points[edge.x].y<0 and points[edge.y].y<0))
	var base := {}
	for edge in edges:
		if edges[edge]==1: base[edge] = true
	return base

# Count each distinct vertex once per fixed-size group of triangles.
# This is a repeatable locality metric, independent of GPU and frame rate.
static func vertex_work(indices: PackedInt32Array, group_size: int, block_size := 1) -> int:
	var seen := {}
	var total := 0
	for i in indices.size():
		if i%(3*group_size)==0: seen.clear()
		var id := indices[i]/block_size
		if not seen.has(id):
			seen[id] = true
			total += 1
	return total

func check_rock_faces():
	var ridge = preload("res://mesas.gd").new()
	var pass_node = preload("res://tunnel.gd").new()
	var tunnel: ArrayMesh = pass_node.mesh
	# Original 32 / 64 triangle groups used 4,370 / 3,405 references
	# on the mesas and 6,416 / 6,356 on the tunnel.
	for sample in [[ridge.mesh,4450,3700,3350],[tunnel,3224,5500,5400]]:
		var indices: PackedInt32Array = sample[0].surface_get_arrays(0)[Mesh.ARRAY_INDEX]
		assert(indices.size()==3*sample[1])
		var small := vertex_work(indices,32)
		var large := vertex_work(indices,64)
		print("Sandstone grouped vertex counts ",small," / ",large)
		assert(small<sample[2] and large<sample[3])
	# Count blocks of eight adjacent vertex records per 32 triangles.
	# The optimized triangle order alone touched 1,337 tunnel blocks.
	var blocks := vertex_work(tunnel.surface_get_arrays(0)[Mesh.ARRAY_INDEX],32,8)
	print("Tunnel grouped blocks ",blocks)
	assert(blocks<850)
	ridge.free()
	pass_node.free()

# Match every directed face against the single overview surface. Comparing
# normals and tints as well as positions catches lighting seams on the rim.
func check_patches(terrain, arrays: Array) -> bool:
	var tiles: Node3D = terrain.sections
	assert(not tiles.visible and terrain.hillside.visible)
	# A view down onto the station can exclude both ends of the oval.
	var planes: Array[Plane] = [Plane(Vector3.RIGHT,2.),Plane(Vector3.LEFT,2.)]
	assert(terrain.section_plan(planes)==1<<6)
	planes.pop_back()
	assert(terrain.section_plan(planes)==1<<7)
	planes[0] = Plane(Vector3.RIGHT,-50.)
	assert(terrain.section_plan(planes)==0)
	var masks: Array = terrain.COVERAGE
	assert(tiles.get_child_count()==masks.size())
	for wanted in 64:
		var plan: int = terrain.plans[wanted]
		if not plan:
			for a in masks:
				assert(a!=wanted)
				for b in masks: assert((a & b)!=0 or (a | b)!=wanted)
			continue
		var covered := 0
		var draws := 0
		for i in masks.size():
			if plan & (1<<i):
				assert((covered & masks[i])==0)
				covered |= masks[i]
				draws += 1
		assert(covered==wanted and draws<=2)
		if wanted in masks: assert(draws==1)
	var extra := 0
	for i in range(6,masks.size()):
		var expected := PackedVector3Array()
		for j in 6:
			if masks[i] & (1<<j): expected.append_array(tiles.get_child(j).mesh.get_faces())
		assert(tiles.get_child(i).mesh.get_faces()==expected)
		extra += tiles.get_child(i).mesh.surface_get_array_len(0)
	print("Combined ground vertices ",extra)
	assert(extra<16000)
	var reference := {}
	var faces: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for i in range(0,faces.size(),3):
		var key := []
		for j in 3:
			key.append(arrays[Mesh.ARRAY_VERTEX][faces[i+j]])
		assert(not reference.has(key))
		reference[key] = i
	var vertices := 0
	for piece in tiles.get_children().slice(0,6):
		assert(piece.material_override==terrain.hillside.material_override)
		assert(piece.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var part: Array = piece.mesh.surface_get_arrays(0)
		vertices += part[Mesh.ARRAY_VERTEX].size()
		var ids: PackedInt32Array = part[Mesh.ARRAY_INDEX]
		for i in range(0,ids.size(),3):
			var key := []
			for j in 3:
				key.append(part[Mesh.ARRAY_VERTEX][ids[i+j]])
			assert(reference.has(key))
			var start: int = reference[key]
			for j in 3:
				var index := faces[start+j]
				assert(part[Mesh.ARRAY_NORMAL][ids[i+j]]==arrays[Mesh.ARRAY_NORMAL][index])
				assert(part[Mesh.ARRAY_COLOR][ids[i+j]]==arrays[Mesh.ARRAY_COLOR][index])
			reference.erase(key)
	print("Terrain patch vertices ",vertices," vs ",arrays[Mesh.ARRAY_VERTEX].size())
	return reference.is_empty() and vertices<9200

func check_terrain(terrain):
	var next := preload("res://valley.gd").new()
	terrain.build(null)
	next.build(null)
	for i in 2:
		assert(terrain.get_child(i).mesh==next.get_child(i).mesh)
		assert(terrain.get_child(i).material_override!=next.get_child(i).material_override)
	next.free()
	var mesh: ArrayMesh = terrain.get_child(0).mesh
	var arrays := mesh.surface_get_arrays(0)
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	assert(indices.size()/3<=17900)
	assert(check_patches(terrain,arrays))
	# The unoptimized strips needed 19,612 and 18,837 references.
	var small := vertex_work(indices,32)
	var large := vertex_work(indices,64)
	print("Terrain grouped vertex counts ",small," / ",large)
	assert(small<16000 and large<14500)
	# Before packing, the same triangles touched 5,050 blocks.
	var blocks := vertex_work(indices,32,8)
	print("Terrain grouped blocks ",blocks)
	assert(blocks<3800)
	# Conservative coverage of the terrain shader's fast paths. Count
	# a whole triangle only if all interpolated heights qualify.
	var plateau := 0.0
	var dry := 0.0
	var area := 0.0
	var edges := {}
	for i in range(0,indices.size(),3):
		var a := vertices[indices[i]]
		var b := vertices[indices[i+1]]
		var c := vertices[indices[i+2]]
		var normal := (c-a).cross(b-a)
		assert(normal.y>=0 and normal.length_squared()>1e-10)
		area += normal.y*0.5
		var low := minf(a.y,minf(b.y,c.y))
		if low>=-0.1: plateau += normal.y*0.5
		if low>=-1.08: dry += normal.y*0.5
		for j in 3:
			var start := indices[i+j]
			var end := indices[i+(j+1)%3]
			var edge := Vector2i(mini(start,end),maxi(start,end))
			edges[edge] = edges.get(edge,0)+1
	assert(is_equal_approx(area,32*22))
	print("Terrain plan area above strata and water mark ",plateau," / ",dry," of ",area)
	assert(plateau>area*0.85 and dry>area*0.9)
	for edge in edges:
		if edges[edge]==2:
			continue
		# Only the skirt has an open edge. Its four vertical seams meet at
		# equal positions but have separate indices for the two wall normals.
		var a := vertices[edge.x]
		var b := vertices[edge.y]
		if a.y< -1.85 and b.y< -1.85:
			assert(a.distance_to(b)<=0.25)
		assert(edges[edge]==1)
		assert((a.y< -1.85 and b.y< -1.85) or (a.x==b.x and a.z==b.z and absf(a.x)==16 and absf(a.z)==11))
	assert(check_reduction(terrain,vertices,edges))
	var stream: ArrayMesh = terrain.stream_mesh()
	var points: PackedVector3Array = stream.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	assert(stream.get_faces().size()/3==92)
	for i in 88:
		# Sample both buried edges, including the chords across the bends.
		for j in 9:
			var p := points[i].lerp(points[i+2],j/8.0)
			assert(is_equal_approx(p.y,terrain.WATER))
			assert(terrain.elevation(p.x,p.z)>terrain.WATER)
			assert(terrain.elevation(terrain.channel(p.z),p.z)<terrain.WATER)

# Intersect every new edge with the original grid columns and diagonals.
# Both surfaces are piecewise linear, so the largest differences occur at
# crossings or original vertices. The vertical rows are still intact.
func check_reduction(terrain, vertices: PackedVector3Array, edges: Dictionary) -> bool:
	var reference := PackedVector4Array()
	var stride: int = terrain.WIDTH+1
	for row in terrain.DEPTH+1:
		for col in stride:
			var p: Vector3 = terrain.vertex_at(col,row)
			var c: Color = terrain.tint_at(p)
			reference.append(Vector4(p.y,c.r,c.g,c.b))
	var peak := Vector4.ZERO
	for edge in edges:
		var a := vertices[edge.x]
		var b := vertices[edge.y]
		if a.y< -1.8 or b.y< -1.8: continue
		var u := Vector2i(roundi(a.x*4)+64,roundi(a.z*4)+44)
		var v := Vector2i(roundi(b.x*4)+64,roundi(b.z*4)+44)
		var delta := v-u
		var left := reference[u.y*stride+u.x]
		var right := reference[v.y*stride+v.x]
		for n in [absi(delta.x),absi(delta.x-delta.y)]:
			for j in range(1,n):
				var t: float = float(j)/n
				var pos := Vector2(u).lerp(Vector2(v),t)
				var x := mini(floori(pos.x),terrain.WIDTH-1)
				var z := mini(floori(pos.y),terrain.DEPTH-1)
				var dx := pos.x-x
				var dz := pos.y-z
				var i := z*stride+x
				var exact := reference[i]*(1.-maxf(dx,dz))+reference[i+stride+1]*minf(dx,dz)
				exact += reference[i+(1 if dx>dz else stride)]*absf(dx-dz)
				peak = peak.max((left.lerp(right,t)-exact).abs())
	print("Terrain maximum deviation ",peak)
	return peak.x<0.008 and maxf(peak.y,maxf(peak.z,peak.w))<0.025

func check_east_ground(terrain):
	var town = preload("res://cottonwood.gd").new()
	const Flats = preload("res://cider_flats.gd")
	town.terrain = terrain
	check_board(town.cut(terrain),terrain,town.height,16.,36.,8500,7200,"Cottonwood")
	check_board(Flats.cut(town),town,Flats.height,36.,52.,4100,3400,"Cider Flats")
	# Both staged supports must land on actual four-tie intervals of
	# the finished trestle, outside the existing school curve.
	var path := Flats.alignment()
	var span := path.get_baked_length()
	var step := span/roundi(span/.262)
	for stage in 7:
		var crew = Flats.Model.new()
		Flats.works(town,crew,stage)
		var caps := []
		var ties := []
		for beam in crew.groups[0]:
			var center: Vector3 = beam[0].origin
			if is_equal_approx(center.y,-.22): caps.append(roundi((center.x-28.)/step))
		for tie in crew.groups[5]:
			if tie[2].r==8: ties.append(roundi((tie[0].origin.x-28.)/step))
		assert(caps==[[],[],[20],[16,20],[16,20],[16,20],[]][stage])
		assert(ties==([16,17,18,19,20] if stage==5 else []))
		for i in caps:
			var point := path.sample_baked(i*step)
			assert(town.river(point.x,point.z)<1.95 and Vector2(point.x-28.,point.z).length()-5.5>1.3)
		if stage in [0,6]: assert(crew.groups[0].is_empty() and crew.groups[5].is_empty())
		assert(crew.groups[0].size()+crew.groups[5].size()<=56)
		crew.free()
	town.free()

func check_board(mesh: ArrayMesh, terrain, sample: Callable, start: float, end: float, triangles: int, vertices: int, place: String):
	var arrays := mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var edges := {}
	var area := 0.
	for i in range(0,indices.size(),3):
		var a := points[indices[i]]
		var b := points[indices[i+1]]
		var c := points[indices[i+2]]
		var normal := (c-a).cross(b-a)
		assert(normal.y>=0 and normal.length_squared()>1e-10)
		area += normal.y*.5
		for k in 3:
			var u := indices[i+k]
			var v := indices[i+(k+1)%3]
			var edge := Vector2i(mini(u,v),maxi(u,v))
			edges[edge] = edges.get(edge,0)+1
	print(place," triangles ",indices.size()/3," grouped vertex count ",vertex_work(indices,32))
	assert(indices.size()/3<=triangles and vertex_work(indices,32)<vertices)
	assert(is_equal_approx(area,(end-start)*22.))
	var seam := 0
	for edge in edges:
		var a := points[edge.x]
		var b := points[edge.y]
		if edges[edge]==1:
			if a.x==start and b.x==start:
				if a.z!=b.z:
					assert(absf(a.z-b.z)==.25 and is_equal_approx(a.y,terrain.elevation(a.x,a.z)))
					seam += 1
			else:
				assert((a.y< -1.85 and b.y< -1.85) or (a.x==end and b.x==end and a.z==b.z and absf(a.z)==11.))
		else:
			assert(edges[edge]==2)
		# Every edge spanning removed grid columns must be on flat land.
		if absf(a.x-b.x)>(.5 if start==36. or minf(a.x,b.x)<27. else .25):
			assert(a.y==b.y)
			var x := minf(a.x,b.x)
			while x<maxf(a.x,b.x):
				assert(is_equal_approx(a.y,sample.call(terrain,x,a.z)))
				assert(is_equal_approx(b.y,sample.call(terrain,x,b.z)))
				x += .5 if start==36. or x<27. else .25
	assert(seam==88)

func check_packing_house():
	var m = preload("res://model.gd").new()
	preload("res://cider_flats.gd").packing_house(m)
	var roofs := 0
	var signs := 0
	var attic: Transform3D
	for item in m.groups[0]:
		var frame: Transform3D = item[0]
		var finish: Color = item[2]
		if finish.r==m.DEPOT_SIDING and finish.a==0: attic = frame
		if finish.r==m.SIGN:
			signs += 1
			assert(frame.basis.z.x*(frame.origin.x-43.7)>0.)
			assert(frame.origin.y-.5*frame.basis.y.length()>1.852)
		if finish.r==4:
			roofs += 1
			# Sample the shader's taper from eave to ridge in roof space.
			for i in 17:
				var v := i/16.
				var point := attic*Vector3(.5,v-.5,.5*(1.-v)*signf(finish.a))
				var local := frame.affine_inverse()*point
				assert(local.abs().x<.5 and local.abs().y<.5 and local.abs().z<.5)
	assert(signs==2 and roofs==2)
	assert(m.groups[1].size()==10)
	for i in 5:
		for j in 2:
			var half: Array = m.groups[1][i*2+j]
			assert(half[2].r==m.CASK+j and half[2].a==1)
			var frame: Transform3D = half[0]
			assert(is_equal_approx((frame*(Vector3.DOWN*.5)).y,.48+.3465*j))
			assert(frame.origin.z-frame.basis.x.length()*.5>1.55+1.466)
			assert(frame.origin.z+frame.basis.x.length()*.5<4.136)
	m.free()

func check_schoolhouse():
	var school = preload("res://cottonwood.gd").new()
	school.school(true,true)
	var roofs := 0
	var attic := 0
	var panes := [0,0,0,0]
	for item in school.groups[0]:
		var pose: Transform3D = item[0]
		var finish: Color = item[2]
		if finish.r==school.DEPOT_SIDING and finish.a==0:
			attic += 1
			assert(pose.basis.z.length()>3. and absf(pose.basis.z.x)>3.)
		if finish.r==4 and absf(finish.a)==10:
			roofs += 1
			var eave := pose*Vector3(0,0,.5*signf(finish.a))
			var ridge := pose*Vector3(0,0,-.5*signf(finish.a))
			assert(eave.y<2.4 and absf(eave.x-23.72)>1.65)
			assert(ridge.y>3.1 and absf(ridge.x-23.72)<.04)
	for item in school.groups[5]:
		if item[2].r==15:
			var normal: Vector3 = item[0].basis.z
			panes[posmod(roundi(atan2(normal.x,normal.z)/(PI/2)),4)] += 1
	assert(roofs==2 and attic==1 and panes==[2,2,2,2])
	school.free()

func check_fountain():
	var fountain = preload("res://fountain.gd").new()
	var stages := []
	for stage in 3:
		fountain.build(stage==2,stage>0)
		var mesh: ArrayMesh = fountain.mesh
		assert(mesh.get_surface_count()==1 and mesh.surface_get_array_index_len(0)<=5700)
		assert(fountain.visibility_range_end<=27. and fountain.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		var arrays := mesh.surface_get_arrays(0)
		var jets := {}
		for i in arrays[Mesh.ARRAY_VERTEX].size():
			var p: Vector3 = arrays[Mesh.ARRAY_VERTEX][i]
			var kind: int = roundi(arrays[Mesh.ARRAY_TEX_UV2][i].x)
			if kind in [1,2]: assert(stage==2)
			if kind==1: assert(is_equal_approx(p.y,fountain.POOL))
			if kind==2:
				var uv: Vector2 = arrays[Mesh.ARRAY_TEX_UV][i]
				var path: Vector2 = fountain.center(uv.x)
				assert(absf(Vector2(p.x,p.z).length()-path.x)<.032 and absf(p.y-path.y)<.032)
				if uv.x>=1.:
					assert(p.y<fountain.POOL and absf(path.x-fountain.IMPACT)<.01)
					jets[roundi(uv.y/.327)] = true
		assert(jets.size()==(8 if stage==2 else 0))
		stages.append(mesh)
	fountain.build(true,true)
	assert(fountain.mesh==stages[2])
	fountain.free()

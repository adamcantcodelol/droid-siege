## Layouts for the three hand-designed maps. Coordinates: +Z is "south" (LZ side), map is 190 x 190.
## All decoration RNG uses a fixed seed so every peer builds the identical level.
extends RefCounted

const POST_CLEAR := 13.0
var B   # MapBuilder
var M: Dictionary
var r := RandomNumberGenerator.new()
var rd := RandomNumberGenerator.new()   # visual-only dressing RNG: never shifts `r`, so collision matches on every quality
var rain: Node3D = null
var rooms_keep: Array = []     # building centres: scatter keeps props out of them
var keep_out: Array = []       # [centre, radius] hand-built city blocks: scatter stays out of them


## Enterable building + keep scattered props out of it.
func _room(c: Vector3, yaw: float, color: Color, accent: Color, w := 14.0, d := 10.0) -> void:
	B.building(c, yaw, w, d, color, accent)
	rooms_keep.append(c)


func build(builder, m: Dictionary) -> void:
	B = builder
	M = m
	r.seed = 1337
	rd.seed = 4242
	B.environment(M)
	B.boundary(95.0)
	match String(M.get("layout", "geonosis")):
		"felucia":
			_felucia()
		"kamino":
			_kamino()
		"umbara":
			_umbara()
		"christophsis":
			_christophsis()
		"mustafar":
			_mustafar()
		_:
			_geonosis()
	_terrain(String(M.get("layout", "geonosis")))
	_dress(String(M.get("layout", "geonosis")))
	for i in M["posts"].size():
		B.post_ring(M["posts"][i], 7.0, M.get("post_col", Color(0.62, 0.62, 0.66)))
	_lz_pad()
	B.flush()


## True if p is far enough from posts, LZ and team spawns (keeps lanes and objectives clear).
func _clear(p: Vector3, extra := 0.0) -> bool:
	for c in M["posts"]:
		if Vector2(p.x - c.x, p.z - c.z).length() < POST_CLEAR + extra:
			return false
	for c in [M["lz"]] + M["spawns"]:
		if Vector2(p.x - c.x, p.z - c.z).length() < 14.0 + extra:
			return false
	return true


## Scatter n copies of a model in a rect, avoiding objectives and a list of [center, radius] keep-outs.
func _scatter(model: String, n: int, rect: Rect2, hmin: float, hmax: float, collide: String, tint := Color.WHITE, keep := [], col_frac := 0.25) -> void:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 30:
		tries += 1
		var p := Vector3(r.randf_range(rect.position.x, rect.end.x), 0, r.randf_range(rect.position.y, rect.end.y))
		if not _clear(p):
			continue
		var bad := false
		for rm in rooms_keep:
			if Vector2(p.x - rm.x, p.z - rm.z).length() < 11.0:
				bad = true
		for k in keep + keep_out:
			if Vector2(p.x - k[0].x, p.z - k[0].z).length() < k[1]:
				bad = true
				break
		if bad:
			continue
		B.prop(model, p, r.randf() * TAU, r.randf_range(hmin, hmax), collide, tint, 1.0, col_frac)
		placed += 1


func _lz_pad() -> void:
	var lz: Vector3 = M["lz"]
	B.disc(lz + Vector3(0, 0.03, 0), 8.0, Color(0.32, 0.33, 0.37))
	B.disc(lz + Vector3(0, 0.05, 0), 6.6, M.get("lz_glow", Color(1.0, 0.75, 0.2)), 0.6)
	B.disc(lz + Vector3(0, 0.07, 0), 6.2, Color(0.3, 0.31, 0.35))
	for sx in [-1.0, 1.0]:
		B.prop("crate", lz + Vector3(sx * 9.0, 0, 5.0), 0.3 * sx, 1.1, "box")
		B.prop("crate", lz + Vector3(sx * 9.6, 0, 3.6), 0.9, 1.1, "box")
		B.prop("barrel", lz + Vector3(sx * 8.0, 0, 6.6), 0.0, 1.2, "cyl", Color.WHITE, 1.0, 0.45)
		B.prop("light_floor", lz + Vector3(sx * 7.4, 0, -7.4), 0.0, 2.2, "none")
		B.light(lz + Vector3(sx * 7.4, 2.4, -7.4), M.get("lz_glow", Color(1.0, 0.75, 0.2)), 1.2, 9.0)
	# team spawns get the same small staging area (Versus)
	for i in M["spawns"].size():
		var sp: Vector3 = M["spawns"][i]
		var c := Color(1.0, 0.3, 0.25) if i == 0 else Color(0.35, 0.55, 1.0)   # team 0 = RED
		B.disc(sp + Vector3(0, 0.04, 0), 5.0, c.darkened(0.4), 0.3)
		B.prop("sack_trench", sp + Vector3(-6, 0, (6.0 if sp.z < 0 else -6.0)), 0.0, 1.0, "box")
		B.prop("sack_trench", sp + Vector3(6, 0, (6.0 if sp.z < 0 else -6.0)), 0.0, 1.0, "box")


# ======================================================================= GEONOSIS
## Canyon outpost: two long mesas split the map into west / centre / east lanes. Rock arches
## frame the centre lane, bunkers guard ALPHA, and a droid factory belches smoke in the NE.
func _geonosis() -> void:
	var rock: Color = M["rock"]
	var cliff: Color = M["cliff"]
	var tint := Color(1.25, 0.82, 0.6)
	B.ground(240.0, M["ground"], M["ground"].darkened(0.18))
	# --- canyon rim: big rock formations around the edge (visual + collision)
	for i in 28:
		var t := float(i) / 28.0 * TAU
		var p := Vector3(cos(t), 0, sin(t)) * 1.0
		p = Vector3(clampf(p.x * 140.0, -99, 99), 0, clampf(p.z * 140.0, -99, 99))
		B.prop("mountain_group", p, t, r.randf_range(16, 26), "none", tint)
	# --- mesas (elevated lanes) with passes
	var mesas := [
		[Vector3(-24, 0, -42.5), Vector3(12, 5, 35)],
		[Vector3(-24, 0, -2.5), Vector3(12, 5, 25)],
		[Vector3(24, 0, -7.5), Vector3(12, 5, 25)],
		[Vector3(24, 0, 32.5), Vector3(12, 5, 35)],
	]
	for m in mesas:
		var mb: StaticBody3D = B.box(m[0] + Vector3(0, m[1].y / 2.0, 0), m[1], cliff, Vector3.ZERO, true, true)
		if road_anchor == null:
			road_anchor = mb
		_strata(mb, m[1], cliff)
		for k in 3:
			var top: Vector3 = m[0] + Vector3(r.randf_range(-3, 3), m[1].y, r.randf_range(-m[1].z / 2.5, m[1].z / 2.5))
			B.prop("rock", top, r.randf() * TAU, r.randf_range(1.4, 2.2), "box", tint)
		# skirt rocks so mesas read as natural formations
		for k in 4:
			var side := -1.0 if k % 2 == 0 else 1.0
			var sp: Vector3 = m[0] + Vector3(side * (m[1].x / 2.0 + 0.5), 0, r.randf_range(-m[1].z / 2.5, m[1].z / 2.5))
			B.prop("rock_large", sp, r.randf() * TAU, r.randf_range(3.0, 5.5), "box", tint)
	# ramps up onto each mesa (south end of west mesas, north end of east mesas)
	B.ramp(Vector3(-24, 0, 21), Vector3(-24, 5, 10.0), 5.0, rock)
	B.ramp(Vector3(-24, 0, -71), Vector3(-24, 5, -60.0), 5.0, rock)
	B.ramp(Vector3(24, 0, -31), Vector3(24, 5, -20.0), 5.0, rock)
	B.ramp(Vector3(24, 0, 61), Vector3(24, 5, 50.0), 5.0, rock)
	# sandbag nests on the mesa tops
	for p in [Vector3(-24, 5, -50), Vector3(-24, 5, 0), Vector3(24, 5, -12), Vector3(24, 5, 38)]:
		B.prop("sack_trench", p, PI / 2.0, 1.0, "box")
	# --- v1.4 redo: packed-sand trails between the posts / LZ (visual, merged)
	var trail: Color = (M["ground"] as Color).darkened(0.12)
	for tr in [[Vector2(0, 66), Vector2(0, -24), 9.0], [Vector2(0, -30), Vector2(50, 10), 8.0], [Vector2(0, -30), Vector2(-45, 35), 8.0],
			[Vector2(-45, 35), Vector2(-6, 68), 7.0], [Vector2(50, 10), Vector2(6, 68), 7.0], [Vector2(-8, -76), Vector2(0, -36), 7.0]]:
		_road(tr[0], tr[1], tr[2], trail, trail.darkened(0.08))
	# --- signature landmark: the Great Hive, a 44 m termite-spire with three satellite spires,
	# splitting the droid approach from the north into two routes around it
	var hv := Vector3(0, 0, -60)
	_hive(hv, 44.0, 6.0, rock.darkened(0.05), true)
	for k in 3:
		var a2 := TAU * float(k) / 3.0 + 0.6
		_hive(hv + Vector3(sin(a2), 0, cos(a2)) * 8.5, 16.0 + float(k) * 5.0, 2.4, rock.lightened(0.04), false)
	keep_out.append([hv, 14.0])
	# --- hive towers along the canyon edges (solid), the Geonosian skyline
	var hk := 0
	for hp in [Vector3(-82, 0, -12), Vector3(-80, 0, 20), Vector3(78, 0, -22), Vector3(82, 0, 30), Vector3(-40, 0, -80), Vector3(-82, 0, 80), Vector3(30, 0, -82)]:
		if _clear(hp, 4.0) and _body_clear(hp, 6.0):
			_hive(hp, 18.0 + float(hk % 3) * 6.0, 3.0 + float(hk % 2), rock.darkened(0.08 * float(hk % 2)), false)
			keep_out.append([hp, 7.0])
			hk += 1
	# --- Geonosian stone bridges over the two mesa passes: a walkable crossing on top, an
	# underpass chokepoint below (low parapets, no collision change between qualities)
	for bz in [[-24.0, -20.0], [24.0, 10.0]]:
		var bc := Vector3(bz[0], 0, bz[1])
		B.box(bc + Vector3(0, 4.8, 0), Vector3(5.0, 0.4, 10.4), cliff.darkened(0.06), Vector3.ZERO, true)
		for sx in [-1.0, 1.0]:
			B.box(bc + Vector3(sx * 2.3, 5.45, 0), Vector3(0.4, 0.9, 10.0), cliff.darkened(0.15), Vector3.ZERO, true)
		B.decks.append(bc + Vector3(0, 5.0, 0))
	# --- rock arches (landmarks over the lanes)
	B.rock_arch(Vector3(-8, 0, 12), Vector3(8, 0, 12), 7.0, rock, tint)
	B.rock_arch(Vector3(-36, 0, -8), Vector3(-52, 0, -8), 8.0, rock, tint)
	B.rock_arch(Vector3(36, 0, -42), Vector3(52, 0, -42), 8.0, rock, tint)
	# --- v1.2: enterable buildings (two-room outposts)
	_room(Vector3(-62, 0, -30), 0.0, Color(0.62, 0.52, 0.42), Color(0.75, 0.3, 0.15))
	_room(Vector3(56, 0, 45), PI / 2.0, Color(0.62, 0.52, 0.42), Color(0.75, 0.3, 0.15))
	# --- bunkers
	B.bunker(Vector3(-12, 0, -44), 0.0, Color(0.55, 0.5, 0.45))
	B.bunker(Vector3(12, 0, -44), 0.0, Color(0.55, 0.5, 0.45))
	B.bunker(Vector3(66, 0, 20), -PI / 2.0, Color(0.55, 0.5, 0.45))
	B.bunker(Vector3(-62, 0, 48), PI / 2.0, Color(0.55, 0.5, 0.45))
	# --- droid factory (NE): hull, smokestacks, pipes, gun turrets, glowing doors
	var f := Vector3(62, 0, -68)
	B.box(f + Vector3(0, 6, 0), Vector3(28, 12, 18), Color(0.45, 0.36, 0.3), Vector3.ZERO, true, true)
	B.box(f + Vector3(0, 13, 0), Vector3(20, 2, 12), Color(0.38, 0.3, 0.26))
	for sx in [-8.0, 0.0, 8.0]:
		B.cyl(f + Vector3(sx, 14, 3), 1.4, 1.0, 10.0, Color(0.3, 0.26, 0.24), true, 10)
		B.disc(f + Vector3(sx, 24.05, 3), 0.9, Color(1.0, 0.4, 0.1), 3.0)
	B.prop("container_structure", f + Vector3(-20, 0, 8), PI / 2.0, 4.6, "box", Color(1.1, 0.85, 0.7))
	B.prop("pipes", f + Vector3(-15, 0, -4), 0.0, 1.0, "box")
	B.prop("pipes", f + Vector3(15, 0, 4), 0.0, 1.0, "box")
	B.prop("antenna", f + Vector3(10, 14, -4), 0.0, 3.0, "none")
	B.prop("turret_cannon", f + Vector3(-9, 14, -5), PI, 1.6, "none")
	B.prop("turret_cannon", f + Vector3(9, 14, 5), 0.6, 1.6, "none")
	for dx in [-6.0, 6.0]:
		B.box(f + Vector3(dx, 2.5, 9.05), Vector3(4, 5, 0.2), Color(1.0, 0.25, 0.1), Vector3.ZERO, true)
		B.light(f + Vector3(dx, 3, 11), Color(1.0, 0.35, 0.1), 2.0, 12.0)
	for i in 6:
		B.prop("container_red" if i % 2 == 0 else "container_green", f + Vector3(-12 + i * 5.0, 0, 16 + (i % 3) * 1.5), PI / 2.0, 2.6, "box", Color(1.0, 0.85, 0.7))
	B.spawn_points.append_array([f + Vector3(-6, 0, 13), f + Vector3(6, 0, 13), Vector3(-80, 0, -70), Vector3(-82, 0, 10), Vector3(80, 0, 50), Vector3(-30, 0, -84), Vector3(40, 0, 82), Vector3(-75, 0, 75)])
	# --- post landmarks
	var a: Vector3 = M["posts"][0]
	B.cyl(a + Vector3(-9, 0, -9), 0.7, 0.5, 12.0, Color(0.5, 0.45, 0.4))
	B.prop("antenna", a + Vector3(-9, 12, -9), 0.0, 2.4, "none")
	B.light(a + Vector3(-9, 12.5, -9), Color(1, 0.2, 0.15), 1.5, 14.0)
	var bp: Vector3 = M["posts"][1]
	B.box(bp + Vector3(9, 1, -9), Vector3(4, 2, 4), Color(0.5, 0.45, 0.42))
	B.prop("turret_cannon", bp + Vector3(9, 2, -9), -PI / 2.0, 1.6, "none")
	var cp: Vector3 = M["posts"][2]
	B.prop("gunship", cp + Vector3(-17, 0, -12), 2.4, 3.2, "box", Color(0.95, 0.9, 0.85))   # crashed LAAT wreck
	# --- cover rocks along lanes
	var keep := [[f, 22.0]]
	_scatter("rock", 22, Rect2(-15, -80, 30, 140), 1.2, 2.2, "box", tint, keep)          # centre lane (low cover)
	_scatter("rock_large", 10, Rect2(-90, -85, 55, 165), 2.5, 4.5, "box", tint, keep)    # west lane
	_scatter("rock_large", 10, Rect2(35, -45, 55, 125), 2.5, 4.5, "box", tint, keep)     # east lane
	_scatter("rock_formation", 8, Rect2(-90, -90, 180, 180), 7.0, 12.0, "cyl", tint, keep + [[Vector3(0, 0, 0), 18.0]], 0.3)
	_scatter("barrel", 10, Rect2(-60, -60, 120, 120), 1.1, 1.1, "cyl", Color(1.0, 0.85, 0.75), keep, 0.45)


# ======================================================================= FELUCIA
## Jungle ruins: giant fungi canopy, glowing ponds, a stepped temple overlook in the north,
## broken walls and colonnades around every post.
func _felucia() -> void:
	var stone := Color(0.42, 0.46, 0.4)
	B.ground(240.0, M["ground"], M["ground"].darkened(0.25))
	# --- perimeter: dense jungle wall
	for i in 40:
		var t := float(i) / 40.0 * TAU
		var p := Vector3(clampf(cos(t) * 140.0, -97, 97), 0, clampf(sin(t) * 140.0, -97, 97))
		if i % 2 == 0:
			B.prop("tree_spiral", p, t, r.randf_range(12, 20), "none", Color(0.75, 1.0, 0.9))
		B.prop("mushroom", p * 0.93, t, r.randf_range(10, 16), "none", Color(1.2, 0.7, 1.1))
	# --- ponds (bioluminescent)
	var ponds := [[Vector3(-18, 0, -8), 9.0], [Vector3(62, 0, 5), 7.0], [Vector3(-60, 0, 28), 8.0], [Vector3(20, 0, 62), 6.0]]
	for pd in ponds:
		B.disc(pd[0] + Vector3(0, 0.02, 0), pd[1] + 1.2, Color(0.12, 0.2, 0.12))
		B.disc(pd[0] + Vector3(0, 0.05, 0), pd[1], Color(0.1, 0.55, 0.6, 0.85), 0.5)
		B.light(pd[0] + Vector3(0, 1.5, 0), Color(0.3, 1.0, 0.9), 1.0, pd[1] * 2.0)
		for k in 6:
			var t := k / 6.0 * TAU + 0.4
			B.prop("rock", pd[0] + Vector3(cos(t), 0, sin(t)) * (pd[1] + 1.5), t, r.randf_range(0.8, 1.4), "box", Color(0.6, 0.8, 0.7))
	# --- temple overlook (north, between ALPHA and BRAVO): 2 tiers + ramps
	var tp := Vector3(-5, 0, -62)
	B.box(tp + Vector3(0, 1.5, 0), Vector3(26, 3, 18), stone, Vector3.ZERO, true, true)
	B.box(tp + Vector3(0, 4.5, -2), Vector3(14, 3, 10), stone.darkened(0.1), Vector3.ZERO, true, true)
	B.ramp(Vector3(0, 0, -44.5), Vector3(0, 3, -53), 5.0, stone)
	B.ramp(Vector3(-4.5, 3, -53.5), Vector3(-4.5, 6, -59.0), 3.0, stone)
	for sx in [-11.0, 11.0]:
		B.cyl(tp + Vector3(sx, 3, 7), 0.9, 0.8, 6.0, stone.lightened(0.1), true, 8)
	B.cyl(tp + Vector3(0, 6, -4), 1.2, 0.6, 7.0, stone.lightened(0.15), true, 6)   # obelisk
	B.light(tp + Vector3(0, 13.5, -4), Color(0.6, 1.0, 0.4), 2.0, 18.0)
	# --- v1.2: overgrown ruin buildings you can enter
	_room(Vector3(-72, 0, 55), 0.3, stone, Color(0.35, 0.7, 0.4))
	_room(Vector3(70, 0, -25), -0.2, stone, Color(0.35, 0.7, 0.4))
	# --- broken walls + colonnades (cover lanes)
	var walls := [
		[Vector3(-30, 0, -20), 12.0, 0.2], [Vector3(-38, 0, 10), 10.0, 1.4], [Vector3(25, 0, -20), 14.0, -0.3],
		[Vector3(45, 0, 30), 12.0, 1.2], [Vector3(-10, 0, 45), 10.0, 0.1], [Vector3(-70, 0, -10), 12.0, 1.57],
		[Vector3(70, 0, -55), 10.0, 0.6], [Vector3(-25, 0, 70), 10.0, -0.4],
	]
	for wd in walls:
		var yaw: float = wd[2]
		var bs := Basis(Vector3.UP, yaw)
		var segs := int(wd[1] / 3.0)
		for s in segs:
			if s == segs / 2:
				continue  # broken gap
			var hh := r.randf_range(1.4, 3.2)
			B.box(wd[0] + bs * Vector3((s - segs / 2.0) * 3.0, hh / 2.0, 0), Vector3(2.9, hh, 1.0), stone.darkened(r.randf_range(0, 0.15)), Vector3(0, yaw, 0))
	for i in 5:
		var p := Vector3(-48 + i * 7.0, 0, 52)
		if i == 2:
			B.box(p + Vector3(0, 0.6, 2), Vector3(1.2, 1.2, 6.0), stone, Vector3(0, 0.3, 0))   # fallen column
		else:
			B.cyl(p, 0.8, 0.7, r.randf_range(4.0, 7.0), stone.lightened(0.1), true, 8)
	# --- post landmarks: A ancient gate, B giant glowing fungus, C statue plinth
	var a: Vector3 = M["posts"][0]
	for sx in [-4.0, 4.0]:
		B.cyl(a + Vector3(sx, 0, -11), 1.0, 0.9, 9.0, stone.lightened(0.1), true, 8)
	B.box(a + Vector3(0, 9.6, -11), Vector3(11, 1.4, 2.2), stone)
	var bp: Vector3 = M["posts"][1]
	B.prop("mushroom", bp + Vector3(11, 0, -6), 0.5, 20.0, "cyl", Color(0.8, 1.6, 1.5), 1.0, 0.1)
	B.light(bp + Vector3(11, 14, -6), Color(0.4, 1.0, 0.9), 2.0, 22.0)
	var cp: Vector3 = M["posts"][2]
	B.box(cp + Vector3(-10, 1, -10), Vector3(4, 2, 4), stone)
	B.box(cp + Vector3(-10, 4.5, -10), Vector3(2, 5, 2), stone.lightened(0.2))
	B.box(cp + Vector3(-10, 7.6, -10), Vector3(3.2, 1.2, 1.2), stone.lightened(0.2))
	# --- v1.4 redo: giant fungal canopy landmark, root walls, branch flank decks
	var fkeep: Array = []
	var cc := Vector3(28, 0, 2)
	var bark := Color(0.3, 0.22, 0.3)
	var capc := Color(0.78, 0.32, 0.7)
	var glow := Color(0.4, 1.0, 0.9)
	var stalk: StaticBody3D = B.cyl(cc, 4.5, 2.6, 24.0, Color(0.72, 0.62, 0.7), true, 10)
	for k in 5:   # glowing stalk rings (merged into the stalk)
		var rm := CylinderMesh.new()
		var f := 0.12 + 0.17 * float(k)
		rm.top_radius = lerpf(4.5, 2.6, f) + 0.1
		rm.bottom_radius = rm.top_radius
		rm.height = 0.5
		rm.radial_segments = 10
		rm.material = B.mat(glow, 0.4, 1.6)
		var rmi := MeshInstance3D.new()
		rmi.mesh = rm
		rmi.position = Vector3(0, -12.0 + f * 24.0, 0)
		stalk.add_child(rmi)
	B.cyl(cc + Vector3(0, 22.0, 0), 17.0, 17.0, 3.0, bark, false)   # cap underside (collision only)
	var cap := MeshInstance3D.new()
	var csm := SphereMesh.new()
	csm.radius = 22.0
	csm.height = 15.0
	csm.radial_segments = 20
	csm.rings = 6
	csm.material = B.mat(capc, 0.6)
	cap.mesh = csm
	cap.position = cc + Vector3(0, 25.0, 0)
	B.deco.add_child(cap)
	var crm := MeshInstance3D.new()
	var ctm := TorusMesh.new()
	ctm.inner_radius = 20.6
	ctm.outer_radius = 21.8
	ctm.rings = 28
	ctm.ring_segments = 4
	ctm.material = B.mat(glow, 0.3, 2.0)
	crm.mesh = ctm
	crm.position = cc + Vector3(0, 23.4, 0)
	B.deco.add_child(crm)
	if B.q > 0:
		B.light(cc + Vector3(0, 12.0, 0), glow, 2.0, 30.0)
	fkeep.append([cc, 22.0])
	# root walls: lane dividers built from root pillars, each with a 6 m chokepoint gap
	for rw in [[Vector2(-62, -18), Vector2(-30, -25), 0.5], [Vector2(-14, -31), Vector2(28, -35), 0.5], [Vector2(52, 14), Vector2(88, 26), 0.45]]:
		var w0: Vector2 = rw[0]
		var w1: Vector2 = rw[1]
		var wl := w0.distance_to(w1)
		var wdir := (w1 - w0) / wl
		var n := int(wl / 3.2)
		for k in n:
			var t := (float(k) + 0.5) / float(n)
			if absf(t - float(rw[2])) < 3.0 / wl:
				continue
			var wp := w0 + wdir * (t * wl)
			var hh := r.randf_range(3.8, 6.5)
			B.cyl(Vector3(wp.x, 0, wp.y), 1.7, 1.1, hh, bark.lightened(r.randf_range(0.0, 0.12)), true, 7)
			B.cyl(Vector3(wp.x, 0, wp.y) + Vector3(wdir.y, 0, -wdir.x) * 0.9, 1.0, 0.7, hh * 0.6, bark.darkened(0.1), true, 6)
		for k in 6:
			fkeep.append([Vector3(lerpf(w0.x, w1.x, k / 5.0), 0, lerpf(w0.y, w1.y, k / 5.0)), 5.0])
	# raised branch decks (flank paths) with yellow stairs at both ends
	for bw in [[Vector3(-78, 0, 10), 36.0], [Vector3(78, 0, 8), 30.0]]:
		var c: Vector3 = bw[0]
		var ln: float = bw[1]
		B.box(c + Vector3(0, 3.8, 0), Vector3(5.0, 0.4, ln), bark.lightened(0.05), Vector3.ZERO, true)
		var outer := -1.0 if c.x < 0 else 1.0
		B.box(c + Vector3(outer * 2.45, 4.45, 0), Vector3(0.14, 0.9, ln - 0.6), bark.darkened(0.1), Vector3.ZERO, true)
		var z := -ln / 2.0 + 3.0
		while z < ln / 2.0 - 1.0:
			for sx in [-1.0, 1.0]:
				B.cyl(c + Vector3(sx * 2.0, 0, z), 0.5, 0.35, 3.6, bark, true, 6)
			z += 8.0
		B.stairs(c + Vector3(0, 0, ln / 2.0 + 10.0), c + Vector3(0, 4.0, ln / 2.0 + 0.3), 3.4, "STAIRS UP: BRANCH")
		B.stairs(c + Vector3(0, 0, -ln / 2.0 - 10.0), c + Vector3(0, 4.0, -ln / 2.0 - 0.3), 3.4, "STAIRS UP: BRANCH")
		B.decks.append(c + Vector3(0, 4.0, 0))
		fkeep.append([c, ln / 2.0 + 12.0])
		if B.q > 0:
			B.light(c + Vector3(0, 6.0, 0), glow, 1.2, 14.0)
	# --- fungi forest + undergrowth
	var keep := [[tp, 18.0]]
	keep.append_array(fkeep)
	for pd in ponds:
		keep.append([pd[0], pd[1] + 3.0])
	_scatter("mushroom", 26, Rect2(-88, -88, 176, 176), 7.0, 15.0, "cyl", Color(1.3, 0.75, 1.2), keep, 0.1)
	_scatter("mushroom", 30, Rect2(-88, -88, 176, 176), 1.2, 2.5, "none", Color(0.7, 1.5, 1.4), keep)
	_scatter("tree_spiral", 10, Rect2(-88, -88, 176, 176), 6.0, 11.0, "cyl", Color(0.8, 1.1, 1.0), keep, 0.12)
	_scatter("tree_blob", 5, Rect2(-88, -88, 176, 176), 5.0, 9.0, "cyl", Color(0.85, 1.2, 0.9), keep, 0.12)
	_scatter("plant", 45, Rect2(-90, -90, 180, 180), 0.8, 2.0, "none", Color(0.8, 1.2, 0.9), [])
	_scatter("rock_large", 10, Rect2(-88, -88, 176, 176), 1.6, 3.2, "box", Color(0.6, 0.75, 0.7), keep)
	B.spawn_points.append_array([Vector3(-85, 0, -85), Vector3(0, 0, -86), Vector3(85, 0, -80), Vector3(-86, 0, 0), Vector3(86, 0, -20), Vector3(-80, 0, 80), Vector3(85, 0, 35), Vector3(-30, 0, 86)])


# ======================================================================= KAMINO
## Rain-lashed platform city: a metal deck over a stormy ocean, Tipoca-style domes on stilts,
## a raised central gantry with ramps, cargo yards and a parked gunship on a landing pad.
func _kamino() -> void:
	var deck := Color(0.55, 0.58, 0.62)
	var white := Color(0.85, 0.88, 0.9)
	B.ground(196.0, M["ground"], M["ground"].darkened(0.12))
	# ocean far below the deck edge
	var ocean := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.material = B.mat(Color(0.05, 0.12, 0.18), 0.1)
	ocean.mesh = pm
	ocean.position = Vector3(0, -14, 0)
	B.deco.add_child(ocean)
	# deck-edge railings (visual, collision is the invisible boundary)
	for i in 4:
		var horiz := i < 2
		var s := 1.0 if i % 2 == 0 else -1.0
		var pos := Vector3(0, 0.6, s * 97.5) if horiz else Vector3(s * 97.5, 0.6, 0)
		var size := Vector3(196, 1.2, 0.3) if horiz else Vector3(0.3, 1.2, 196)
		B.box(pos, size, Color(0.3, 0.32, 0.36))
	# deck stripes (lanes)
	for x in [-30.0, 30.0]:
		var stripe := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.6, 0.02, 180)
		bm.material = B.mat(Color(0.9, 0.75, 0.2), 0.5, 0.2)
		stripe.mesh = bm
		stripe.position = Vector3(x, 0.01, 0)
		B.deco.add_child(stripe)
	# --- Tipoca domes on stilts (landmarks / big occluders)
	var domes := [[Vector3(-68, 0, -68), 14.0], [Vector3(70, 0, 62), 12.0], [Vector3(-72, 0, 48), 10.0], [Vector3(72, 0, -70), 11.0]]
	for d in domes:
		var c: Vector3 = d[0]
		var rad: float = d[1]
		B.cyl(c, rad * 0.35, rad * 0.35, 6.0, deck.darkened(0.2), true, 10)
		var dome := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = rad
		sm.height = rad * 0.9
		sm.radial_segments = 20
		sm.rings = 8
		sm.material = B.mat(white, 0.3)
		dome.mesh = sm
		dome.position = c + Vector3(0, 6.0 + rad * 0.2, 0)
		B.deco.add_child(dome)
		B.cyl(c + Vector3(0, 6.0, 0), rad * 0.9, rad * 0.9, rad * 0.25, white, false)
		var ring := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = rad * 0.98
		tm.outer_radius = rad * 1.04
		tm.rings = 24
		tm.ring_segments = 4
		tm.material = B.mat(Color(0.6, 0.85, 1.0), 0.3, 2.0)
		ring.mesh = tm
		ring.position = c + Vector3(0, 6.3 + rad * 0.2, 0)
		B.deco.add_child(ring)
	# --- raised central gantry (elevation) with ramps east/west and a crossing bridge
	B.box(Vector3(0, 2.75, -5), Vector3(34, 0.5, 10), deck.darkened(0.1), Vector3.ZERO, true)
	for sx in [-15.0, -5.0, 5.0, 15.0]:
		for sz in [-9.0, -1.0]:
			B.cyl(Vector3(sx, 0, sz), 0.45, 0.45, 2.5, deck.darkened(0.3), true, 8)
	B.ramp(Vector3(-28, 0, -5), Vector3(-17, 3, -5), 4.0, deck)
	B.ramp(Vector3(28, 0, -5), Vector3(17, 3, -5), 4.0, deck)
	for sx in [-16.5, 16.5]:   # railings on the gantry
		B.box(Vector3(sx * 0.6, 3.5, -9.8), Vector3(14, 1.0, 0.2), Color(0.3, 0.32, 0.36))
		B.box(Vector3(sx * 0.6, 3.5, -0.2), Vector3(14, 1.0, 0.2), Color(0.3, 0.32, 0.36))
	B.prop("antenna", Vector3(0, 3.0, -5), 0.0, 3.0, "none")
	B.light(Vector3(0, 6.5, -5), Color(0.6, 0.85, 1.0), 1.6, 16.0)
	# --- v1.2: Kaminoan control rooms (enterable)
	_room(Vector3(-30, 0, -75), 0.0, white, Color(0.4, 0.75, 1.0))
	_room(Vector3(40, 0, 75), PI, white, Color(0.4, 0.75, 1.0))
	# --- cargo yards (cover)
	var yards := [Vector3(-55, 0, -10), Vector3(55, 0, 10), Vector3(-25, 0, 55), Vector3(30, 0, -60)]
	for yi in yards.size():
		var yc: Vector3 = yards[yi]
		for k in 4:
			var off := Vector3((k % 2) * 8.0 - 4.0, 0, (k / 2) * 7.0 - 3.5)
			var model := "container_red" if (k + yi) % 2 == 0 else "container_green"
			B.prop(model, yc + off, (PI / 2.0 if yi % 2 == 0 else 0.0) + r.randf_range(-0.15, 0.15), 2.6, "box", Color(0.85, 0.9, 1.0))
		B.prop("crate", yc + Vector3(0, 0, 9), 0.4, 1.2, "box")
		B.prop("barrel", yc + Vector3(2, 0, 9.5), 0.0, 1.2, "cyl", Color.WHITE, 1.0, 0.45)
	B.prop("container_structure", Vector3(-15, 0, -45), 0.0, 4.6, "box", Color(0.8, 0.88, 1.0))
	B.prop("container_structure", Vector3(20, 0, 40), PI, 4.6, "box", Color(0.8, 0.88, 1.0))
	# sci-fi wall segments as lane cover
	for p in [Vector3(-40, 0, 15), Vector3(40, 0, -40), Vector3(-10, 0, 20), Vector3(12, 0, -30), Vector3(-60, 0, 70), Vector3(60, 0, -85)]:
		B.prop("scifi_wall", p, r.randf_range(-0.3, 0.3) + (PI / 2.0 if p.x > 0 else 0.0), 2.2, "box", Color(0.85, 0.9, 1.0))
	# light posts in rows along the stripes
	for z in range(-80, 81, 32):
		for x in [-30.0, 30.0]:
			var lp := Vector3(x + 1.5, 0, float(z))
			if not _clear(lp, -6.0):
				continue
			B.prop("light_floor", lp, 0.0, 2.6, "cyl", Color.WHITE, 1.0, 0.4)
	# --- post landmarks
	var a: Vector3 = M["posts"][0]
	B.prop("landing_pad", a + Vector3(-12, 0, -8), 0.0, 0.6, "none")
	B.cyl(a + Vector3(-12, 0, -8), 1.0, 0.6, 10.0, white, true, 8)
	B.light(a + Vector3(-12, 10.5, -8), Color(0.5, 0.8, 1.0), 2.0, 16.0)
	var bp: Vector3 = M["posts"][1]
	B.box(bp + Vector3(16, 1.0, 0), Vector3(12, 2, 14), deck.darkened(0.15))
	B.ramp(bp + Vector3(10, 0, 9.5), bp + Vector3(10, 2, 7), 3.0, deck)
	B.prop("gunship", bp + Vector3(16, 2.0, 0), PI / 2.0, 3.0, "box")
	var cp: Vector3 = M["posts"][2]
	B.prop("antenna", cp + Vector3(10, 0, 8), 0.0, 4.0, "none")
	B.prop("turret_cannon", cp + Vector3(-10, 0, -8), 0.5, 1.6, "box")
	B.spawn_points.append_array([Vector3(-85, 0, -40), Vector3(-40, 0, -86), Vector3(40, 0, -86), Vector3(86, 0, -30), Vector3(86, 0, 30), Vector3(-86, 0, 20), Vector3(-50, 0, 86), Vector3(50, 0, 86)])
	# ---------------- v1.4 Kamino redo
	var cyan := Color(0.5, 0.85, 1.0)
	# signature landmark: Tipoca cloning dome (r 20, 12 m up on a central pylon + four legs) with a
	# 44 m cloning tower rising out of it; walk underneath, bolts hit the dome
	var tc := Vector3(0, 0, -56)
	var pylon: StaticBody3D = B.cyl(tc, 4.0, 3.0, 12.0, deck.darkened(0.2), true, 12)
	for k in 4:
		var la := TAU * float(k) / 4.0 + PI / 4.0
		B.cyl(tc + Vector3(sin(la), 0, cos(la)) * 13.0, 0.8, 0.6, 12.0, deck.darkened(0.25), true, 8)
	B.cyl(tc + Vector3(0, 12.0, 0), 19.0, 19.0, 4.0, white, false)   # dome underside (collision only)
	var big := MeshInstance3D.new()
	var bsm := SphereMesh.new()
	bsm.radius = 20.0
	bsm.height = 16.0
	bsm.radial_segments = 24
	bsm.rings = 8
	bsm.material = B.mat(white, 0.2)
	big.mesh = bsm
	big.position = tc + Vector3(0, 14.0, 0)
	B.deco.add_child(big)
	var bring := MeshInstance3D.new()
	var btm := TorusMesh.new()
	btm.inner_radius = 19.4
	btm.outer_radius = 20.3
	btm.rings = 32
	btm.ring_segments = 4
	btm.material = B.mat(cyan, 0.3, 2.2)
	bring.mesh = btm
	bring.position = tc + Vector3(0, 14.2, 0)
	B.deco.add_child(bring)
	var tower: StaticBody3D = B.cyl(tc + Vector3(0, 20.0, 0), 4.5, 2.2, 30.0, white.darkened(0.05), true, 12)
	for k in 6:   # lit window bands (merged into the tower)
		var wb := CylinderMesh.new()
		var f := 0.1 + 0.14 * float(k)
		wb.top_radius = lerpf(4.5, 2.2, f) + 0.08
		wb.bottom_radius = wb.top_radius
		wb.height = 0.7
		wb.radial_segments = 12
		wb.material = B.mat(cyan, 0.3, 1.6)
		var wm := MeshInstance3D.new()
		wm.mesh = wb
		wm.position = Vector3(0, -15.0 + f * 30.0, 0)
		tower.add_child(wm)
	var pl := CylinderMesh.new()   # pylon light ring at head height
	pl.top_radius = 4.0
	pl.bottom_radius = 4.05
	pl.height = 0.4
	pl.radial_segments = 12
	pl.material = B.mat(cyan, 0.3, 1.8)
	var plm := MeshInstance3D.new()
	plm.mesh = pl
	plm.position = Vector3(0, -6.0 + 2.6, 0)
	pylon.add_child(plm)
	if B.q > 0:
		B.light(tc + Vector3(0, 8.0, 0), cyan, 1.8, 26.0)
	# storm walkways: raised flank decks (4 m) over covered service lanes, yellow stairs
	for ww in [[Vector3(-80, 0, -35), 40.0, true], [Vector3(80, 0, -35), 34.0, false]]:
		var c: Vector3 = ww[0]
		var ln: float = ww[1]
		B.box(c + Vector3(0, 3.8, 0), Vector3(5.0, 0.4, ln), deck.darkened(0.08), Vector3.ZERO, true)
		var outer := -1.0 if c.x < 0 else 1.0
		B.box(c + Vector3(outer * 2.45, 4.45, 0), Vector3(0.12, 0.9, ln - 0.6), Color(0.3, 0.32, 0.36), Vector3.ZERO, true)
		var z := -ln / 2.0 + 3.0
		while z < ln / 2.0 - 1.0:
			for sx in [-1.0, 1.0]:
				B.cyl(c + Vector3(sx * 2.1, 0, z), 0.25, 0.25, 3.6, deck.darkened(0.3), true, 6)
			z += 8.0
		B.stairs(c + Vector3(0, 0, ln / 2.0 + 10.0), c + Vector3(0, 4.0, ln / 2.0 + 0.3), 3.4, "STAIRS UP: WALKWAY")
		if ww[2]:
			B.stairs(c + Vector3(0, 0, -ln / 2.0 - 10.0), c + Vector3(0, 4.0, -ln / 2.0 - 0.3), 3.4, "STAIRS UP: WALKWAY")
		B.decks.append(c + Vector3(0, 4.0, 0))
	# rain-slick deck: glossy puddles (Medium/High only; Low skips effects first)
	if B.q > 0:
		for k in 14:
			var pp := Vector3(rd.randf_range(-80, 80), 0.012, rd.randf_range(-80, 80))
			var pd := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = rd.randf_range(1.5, 3.5)
			cm.bottom_radius = cm.top_radius
			cm.height = 0.01
			cm.radial_segments = 14
			cm.material = B.mat(Color(0.18, 0.22, 0.28), 0.05)
			pd.mesh = cm
			pd.position = pp
			pd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			B.deco.add_child(pd)
	_add_rain()


func _add_rain() -> void:
	var p := CPUParticles3D.new()
	p.name = "Rain"
	p.amount = 600
	p.lifetime = 1.2
	p.preprocess = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(22, 1, 22)
	p.direction = Vector3(0.15, -1, 0)
	p.spread = 3.0
	p.initial_velocity_min = 28.0
	p.initial_velocity_max = 34.0
	p.gravity = Vector3.ZERO
	var qm := QuadMesh.new()
	qm.size = Vector2(0.02, 0.45)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.75, 0.85, 1.0, 0.22)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	qm.material = m
	p.mesh = qm
	p.position = Vector3(0, 18, 0)
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	B.deco.add_child(p)
	rain = p


# ======================================================================= UMBARA
func _umbara() -> void:
	var rock: Color = M["rock"]
	var cliff: Color = M["cliff"]
	B.ground(240.0, M["ground"], M["ground"].lightened(0.05))
	for i in 20:
		var t := float(i) / 20.0 * TAU
		var p := Vector3(clampf(cos(t) * 130.0, -98, 98), 0, clampf(sin(t) * 130.0, -98, 98))
		B.prop("mountain_group", p, t, r.randf_range(14, 22), "none", Color(0.5, 0.4, 0.8))
	B.box(Vector3(0, 0.05, 0), Vector3(14, 0.1, 140), Color(0.12, 0.12, 0.18), Vector3.ZERO, false, false)
	for z in range(-60, 61, 12):
		B.light(Vector3(-6.5, 0.4, float(z)), Color(0.3, 1.0, 0.95), 1.4, 8.0)
		B.light(Vector3(6.5, 0.4, float(z)), Color(1.0, 0.3, 0.85), 1.4, 8.0)
		B.prop("light_floor", Vector3(-6.5, 0, float(z)), 0.0, 1.4, "none")
		B.prop("light_floor", Vector3(6.5, 0, float(z)), 0.0, 1.4, "none")
	for side in [-1.0, 1.0]:
		B.box(Vector3(side * 22, 0.6, -10), Vector3(3.5, 1.2, 50), cliff, Vector3.ZERO, true, true)
		B.prop("sack_trench", Vector3(side * 18, 0, -30), PI / 2.0, 1.0, "box")
		B.prop("sack_trench", Vector3(side * 18, 0, 10), PI / 2.0, 1.0, "box")
		B.bunker(Vector3(side * 40, 0, -20), PI / 2.0 * side, Color(0.25, 0.22, 0.35))
	_room(Vector3(-50, 0, 60), 0.0, Color(0.22, 0.2, 0.3), Color(0.3, 1.0, 0.95))
	_room(Vector3(55, 0, -65), PI / 2.0, Color(0.22, 0.2, 0.3), Color(1.0, 0.3, 0.85))
	B.box(Vector3(0, 3, -5), Vector3(8, 6, 8), cliff, Vector3.ZERO, true, true)
	B.box(Vector3(0, 6.05, -5), Vector3(9, 0.2, 9), cliff, Vector3.ZERO, true, true)  # ATC deck
	B.ramp(Vector3(-12, 0, -5), Vector3(-4.5, 6.05, -5), 5.0, rock)
	B.ramp(Vector3(12, 0, -5), Vector3(4.5, 6.05, -5), 5.0, rock)
	B.prop("antenna", Vector3(0, 6.2, -5), 0.0, 3.2, "none")
	B.prop("container_structure", Vector3(-35, 0, 30), 0.4, 4.0, "box", Color(0.6, 0.5, 0.9))
	B.prop("container_structure", Vector3(38, 0, 28), -0.3, 4.0, "box", Color(0.6, 0.5, 0.9))
	for i in 8:
		B.prop("plant", Vector3(r.randf_range(-70, 70), 0, r.randf_range(-70, 70)), r.randf() * TAU, r.randf_range(2.0, 4.0), "none", Color(0.4, 1.2, 1.0))
	# ---------------- v1.4 Umbara redo: militarised night airbase
	var hull := Color(0.26, 0.24, 0.36)
	var cyan := Color(0.3, 1.0, 0.95)
	var mag := Color(1.0, 0.3, 0.85)
	# signature landmark: the Umbaran Command Spire at the head of the runway (46 m, angular, four
	# solid fins, glowing bands, red beacon), visible from the whole base
	var sp := Vector3(0, 0, -64)
	var spire: StaticBody3D = B.cyl(sp, 4.2, 0.35, 46.0, hull, true, 6)
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI / 4.0
		B.box(sp + Vector3(sin(a), 0, cos(a)) * 4.6 + Vector3(0, 9.0, 0), Vector3(0.7, 18.0, 4.0), hull.darkened(0.15), Vector3(0, a, 0), true)
	for k in 5:
		var ring := CylinderMesh.new()
		var f := 0.12 + 0.16 * float(k)
		ring.top_radius = lerpf(4.2, 0.35, f + 0.012) + 0.12
		ring.bottom_radius = lerpf(4.2, 0.35, f) + 0.12
		ring.height = 0.5
		ring.radial_segments = 6
		ring.material = B.mat(cyan if k % 2 == 0 else mag, 0.4, 2.0)
		var rm := MeshInstance3D.new()
		rm.mesh = ring
		rm.position = Vector3(0, -23.0 + f * 46.0, 0)
		rm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spire.add_child(rm)
	var bc := BoxMesh.new()
	bc.size = Vector3(0.9, 0.9, 0.9)
	bc.material = B.mat(Color(1.0, 0.15, 0.1), 0.4, 3.0)
	var beacon := MeshInstance3D.new()
	beacon.mesh = bc
	beacon.position = Vector3(0, 23.4, 0)
	spire.add_child(beacon)
	if B.q > 0:
		B.light(sp + Vector3(0, 6, 7), cyan, 1.6, 22.0)
	keep_out.append([sp, 10.0])
	# runway + taxiways (visual, merged into the spire's body): show the lanes between the posts
	road_anchor = spire
	_road(Vector2(0, -56), Vector2(0, 66), 13.0, Color(0.1, 0.1, 0.15), cyan.darkened(0.2))
	for tw in [[Vector2(-6, -18), Vector2(-35, -25)], [Vector2(6, -22), Vector2(40, -30)], [Vector2(0, 20), Vector2(5, 25)]]:
		_road(tw[0], tw[1], 6.0, Color(0.13, 0.12, 0.19), mag.darkened(0.3))
	# blast walls across both flanks (3.2 m, gaps to push through = chokepoints)
	for wx in [[-48.0, -30.0], [30.0, 48.0]]:
		var mx: float = (wx[0] + wx[1]) / 2.0
		var wb: StaticBody3D = B.box(Vector3(mx, 1.6, 22), Vector3(wx[1] - wx[0], 3.2, 0.8), hull, Vector3.ZERO, true, true)
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(wx[1] - wx[0] - 0.4, 0.18, 0.86)
		sm.material = B.mat(mag if mx < 0 else cyan, 0.4, 1.6)
		stripe.mesh = sm
		stripe.position = Vector3(0, 1.1, 0)
		wb.add_child(stripe)
		keep_out.append([Vector3(mx, 0, 22), 10.0])
	# parked Umbaran fighters on pads (solid), one per flank
	for pf in [[Vector3(-62, 0, 38), 0.6], [Vector3(58, 0, 46), -0.5]]:
		B.prop("landing_pad", pf[0], 0.0, 0.3, "none")
		B.prop("gunship", pf[0] + Vector3(0, 0.3, 0), pf[1], 3.0, "box", Color(0.55, 0.5, 0.8))
		keep_out.append([pf[0], 9.0])
	# bioluminescent flora: solid glow-trees (trunk collides, glowing bulbs merged into it)
	var gk := 0
	for gp in [Vector3(-30, 0, -50), Vector3(30, 0, -55), Vector3(-55, 0, -40), Vector3(60, 0, -10), Vector3(-25, 0, 50),
			Vector3(25, 0, 58), Vector3(-70, 0, 15), Vector3(72, 0, 18), Vector3(-15, 0, -30), Vector3(18, 0, 8),
			Vector3(-42, 0, 5), Vector3(45, 0, -48), Vector3(-75, 0, -70), Vector3(70, 0, 70)]:
		if _clear(gp, 1.0) and _body_clear(gp, 3.0):
			_glow_tree(gp, 4.5 + float(gk % 3) * 1.5, cyan if gk % 2 == 0 else mag)
			keep_out.append([gp, 3.5])
			gk += 1
	_scatter("crate", 14, Rect2(-70, -70, 140, 140), 1.0, 1.3, "box", Color.WHITE, [])
	_scatter("rock_large", 6, Rect2(-80, -80, 160, 160), 2.0, 3.5, "box", Color(0.45, 0.35, 0.65), [])


# ======================================================================= CHRISTOPHSIS
## v1.4 city redo: a crystal city. Tower blocks wall off streets so the fights run down readable
## lanes: the north boulevard (ALPHA-BRAVO, under the Crystal Spire), two diagonal avenues to
## CHARLIE split by the raised central causeway, and back-street flank routes along the edges.
## Every tower is one solid box (occluder) with window bands merged into it; crystals are solid.
func _christophsis() -> void:
	var rock: Color = M["rock"]
	var cliff: Color = M["cliff"]
	var crystal := Color(0.45, 0.9, 1.0)
	B.ground(240.0, M["ground"], M["ground"].darkened(0.1))
	for i in 16:
		var t := float(i) / 16.0 * TAU
		var p := Vector3(clampf(cos(t) * 125.0, -96, 96), 0, clampf(sin(t) * 125.0, -96, 96))
		B.prop("mountain_group", p, t, r.randf_range(12, 20), "none", Color(0.5, 0.85, 1.0))
	# --- central causeway (raised deck across the middle, ramps on all four sides)
	road_anchor = B.box(Vector3(0, 1.25, 0), Vector3(70, 2.5, 10), cliff, Vector3.ZERO, true, true)  # solid bridge body
	B.box(Vector3(0, 2.6, 0), Vector3(72, 0.25, 12), cliff, Vector3.ZERO, true, true)  # walkable deck
	B.ramp(Vector3(-42, 0, 0), Vector3(-32, 2.6, 0), 6.0, rock)
	B.ramp(Vector3(42, 0, 0), Vector3(32, 2.6, 0), 6.0, rock)
	B.ramp(Vector3(0, 0, -22), Vector3(0, 2.6, -12), 6.0, rock)
	B.ramp(Vector3(0, 0, 22), Vector3(0, 2.6, 12), 6.0, rock)
	for p in [Vector3(-20, 2.6, 4), Vector3(20, 2.6, -4), Vector3(0, 2.6, 0)]:
		B.prop("sack_trench", p, 0.0, 1.0, "box")
	for x in [-34.0, -12.0, 12.0, 34.0]:   # causeway lamp pylons with crystal caps
		B.cyl(Vector3(x, 2.72, 5.7), 0.2, 0.15, 4.0, Color(0.3, 0.33, 0.38), true, 6)
	# --- streets: paved lanes between the posts (visual only, flat, same on every quality)
	var road: Color = (M["ground"] as Color).darkened(0.35)
	var curb := Color(0.55, 0.7, 0.8)
	for rd2 in [[Vector2(-40, -22), Vector2(45, -24), 13.0], [Vector2(-40, -20), Vector2(0, 30), 10.0], [Vector2(45, -25), Vector2(0, 30), 10.0],
			[Vector2(0, -24), Vector2(0, -48), 9.0], [Vector2(0, 30), Vector2(55, 70), 9.0], [Vector2(-40, -20), Vector2(-60, -70), 8.0]]:
		_road(rd2[0], rd2[1], rd2[2], road, curb)
	# --- signature landmark: the Crystal Spire, a 36 m crystal on a stepped plaza north of the
	# boulevard (visible from every post); shards around it are solid cover
	var sp := Vector3(0, 0, -48)
	B.cyl(sp, 10.5, 10.5, 0.6, cliff.lightened(0.1), true, 16)   # plaza step (walkable)
	B.cyl(sp, 3.4, 0.3, 36.0, crystal, true, 6)
	for k in 6:
		var a := TAU * float(k) / 6.0 + 0.3
		_shard(sp + Vector3(sin(a), 0, cos(a)) * 4.6, 7.0 + float(k % 3) * 3.0, 1.4, 0.32, a, crystal.darkened(0.08 * float(k % 2)))
	for k in 4:
		var a := TAU * float(k) / 4.0 + PI / 4.0
		B.box(sp + Vector3(sin(a), 0, cos(a)) * 8.5 + Vector3(0, 1.2, 0), Vector3(3.0, 1.2, 1.0), cliff, Vector3(0, a, 0), true)   # planters
	if B.q > 0:
		B.light(sp + Vector3(0, 12, 0), Color(0.4, 1.0, 1.0), 2.0, 30.0)
	keep_out.append([sp, 12.0])
	# --- tower blocks: [x, z, size x, size z, height]
	var city := Color(0.52, 0.6, 0.68)
	for tb in [[-78, 12, 10, 22, 18], [-78, -24, 10, 14, 14], [78, -22, 10, 18, 22], [76, 22, 12, 14, 16], [-15, 54, 14, 10, 15],
			[8, 75, 16, 10, 20], [28, 16, 10, 8, 12], [-26, 14, 10, 8, 12], [42, -56, 12, 12, 24], [-80, -62, 8, 14, 16],
			[-12, -74, 14, 10, 18], [12, -76, 10, 8, 14], [80, 58, 8, 16, 16]]:
		_tower(Vector3(tb[0], 0, tb[1]), tb[2], tb[3], tb[4], city.darkened(0.06 * float(int(tb[4]) % 3)), crystal)
	# --- crystal outcrops: solid cover clusters at the lane chokepoints
	for oc in [Vector3(-14, 0, -40), Vector3(22, 0, -14), Vector3(-30, 0, 2), Vector3(32, 0, 2), Vector3(-12, 0, 40), Vector3(60, 0, -42), Vector3(-67, 0, 28)]:
		for k in 3:
			var a: float = float(k) * 2.1 + oc.x * 0.1
			_shard(oc + Vector3(sin(a), 0, cos(a)) * 1.3, 2.6 + float(k), 1.0, 0.35, a, crystal.darkened(0.15))
		keep_out.append([oc, 4.0])
	# --- street furniture: lamp posts along the boulevard, jersey barriers as low cover
	for x in [-6.0, 8.0, 24.0]:
		for z in [-31.0, -14.5]:
			B.cyl(Vector3(x, 0, z), 0.16, 0.12, 5.0, Color(0.3, 0.33, 0.38), true, 6)
	for bp in [[Vector3(-10, 0, -22), 0.2], [Vector3(12, 0, -25), -0.15], [Vector3(-24, 0, 6.5) + Vector3(0, 0, 4), 0.8], [Vector3(24, 0, 10.5), -0.8],
			[Vector3(-50, 0, -45), 1.2], [Vector3(38, 0, 46) + Vector3(-12, 0, 0), 0.6]]:
		B.box(bp[0] + Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 0.6), Color(0.62, 0.66, 0.7), Vector3(0, bp[1], 0), true)
	# --- covered market over the west boulevard (ALPHA side): roof on pillars, solid stalls with
	# awnings, so the fight for the boulevard funnels through cover under a roof
	var mk := Vector3(-19, 0, -22)
	var mroof: StaticBody3D = B.box(mk + Vector3(0, 4.4, 0), Vector3(16, 0.4, 16), city.darkened(0.15), Vector3.ZERO, true)
	for px in [-7.6, 0.0, 7.6]:
		for pz in [-7.6, 7.6]:
			B.cyl(mk + Vector3(px, 0, pz), 0.35, 0.35, 4.2, city.darkened(0.25), true, 8)
	var awn := [Color(0.85, 0.35, 0.3), Color(0.95, 0.75, 0.3), Color(0.3, 0.7, 0.75), Color(0.6, 0.4, 0.8)]
	for k in 4:
		var sx := -4.5 if k % 2 == 0 else 4.5
		var sz := -5.6 if k < 2 else 5.6
		B.box(mk + Vector3(sx, 0.5, sz), Vector3(3.0, 1.0, 1.1), Color(0.7, 0.58, 0.42), Vector3.ZERO, true)   # stall counter
		var aw := MeshInstance3D.new()   # awning (visual, merged into the roof body)
		var am := BoxMesh.new()
		am.size = Vector3(3.4, 0.08, 1.8)
		am.material = B.mat(awn[k], 0.9)
		aw.mesh = am
		aw.transform = Transform3D(Basis(Vector3.RIGHT, 0.3 * signf(sz)), Vector3(sx, -2.0, sz - 0.4 * signf(sz)))
		mroof.add_child(aw)
	B.prop("crate", mk + Vector3(-6.0, 0, 0.5), 0.3, 1.0, "box")
	B.prop("crate", mk + Vector3(6.2, 0, -0.8), -0.2, 1.0, "box")
	if B.q > 0:
		B.light(mk + Vector3(0, 3.6, 0), Color(1.0, 0.85, 0.6), 1.0, 12.0)
	keep_out.append([mk, 11.5])
	# --- rooftop sniper perches (4.2 m, parapets, yellow stairs) over the two CHARLIE avenues
	for pc in [Vector3(60, 0, 0), Vector3(-58, 0, 4)]:
		_perch(pc, 8.0, 4.2, city.darkened(0.1))
	_room(Vector3(-60, 0, 65), 0.0, Color(0.55, 0.62, 0.7), Color(0.3, 0.9, 1.0))
	_room(Vector3(30, 0, -70), 0.0, Color(0.55, 0.62, 0.7), Color(0.3, 0.9, 1.0))
	B.bunker(Vector3(-50, 0, -10), 0.0, Color(0.4, 0.55, 0.65))
	B.bunker(Vector3(50, 0, 15), PI, Color(0.4, 0.55, 0.65))
	_scatter("crate", 10, Rect2(-75, -75, 150, 150), 1.0, 1.2, "box")


var road_anchor: StaticBody3D = null


## A city tower: one solid box (occluder) plus glowing window bands and a plinth, all merged into
## the tower's body so a whole skyline costs a handful of draw calls.
func _tower(c: Vector3, sx: float, sz: float, h: float, col: Color, glow: Color) -> void:
	var b: StaticBody3D = B.box(c + Vector3(0, h / 2.0, 0), Vector3(sx, h, sz), col, Vector3.ZERO, true, true)
	var wm: Material = B.mat(glow.lightened(0.2), 0.4, 0.9)
	var pm: Material = B.mat(col.darkened(0.35), 0.9)
	var add := func(local: Vector3, size: Vector3, m: Material) -> void:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		bm.material = m
		mi.mesh = bm
		mi.position = local
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	add.call(Vector3(0, -h / 2.0 + 0.6, 0), Vector3(sx + 0.5, 1.2, sz + 0.5), pm)   # plinth
	var y := 3.2
	while y < h - 1.5:
		add.call(Vector3(0, -h / 2.0 + y, sz / 2.0 + 0.03), Vector3(sx - 1.4, 0.9, 0.06), wm)
		add.call(Vector3(0, -h / 2.0 + y, -sz / 2.0 - 0.03), Vector3(sx - 1.4, 0.9, 0.06), wm)
		add.call(Vector3(sx / 2.0 + 0.03, -h / 2.0 + y, 0), Vector3(0.06, 0.9, sz - 1.4), wm)
		add.call(Vector3(-sx / 2.0 - 0.03, -h / 2.0 + y, 0), Vector3(0.06, 0.9, sz - 1.4), wm)
		y += 3.4
	add.call(Vector3(0, h / 2.0 + 0.3, 0), Vector3(sx - 1.0, 0.6, sz - 1.0), pm)   # roof cap
	if B.q > 0:   # Medium/High: crystal growing out of the roof (out of reach, visual only)
		var cm := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.1
		cy.bottom_radius = minf(sx, sz) * 0.22
		cy.height = h * 0.45
		cy.radial_segments = 6
		cy.material = B.mat(glow, 0.3, 0.6)
		cm.mesh = cy
		cm.position = c + Vector3(sx * 0.15, h + cy.height / 2.0, -sz * 0.1)
		cm.rotation = Vector3(0.15, 0.4, -0.1)
		B.deco.add_child(cm)
	keep_out.append([c, Vector2(sx, sz).length() / 2.0 + 2.0])


## Low solid building with a walkable roof: parapets on three sides, yellow stairs up the south face.
func _perch(c: Vector3, w: float, h: float, col: Color) -> void:
	B.box(c + Vector3(0, h / 2.0, 0), Vector3(w, h, w), col, Vector3.ZERO, true, true)
	for e in [[Vector3(0, 0, -w / 2.0 + 0.2), Vector3(w, 1.1, 0.4)], [Vector3(-w / 2.0 + 0.2, 0, -1.0), Vector3(0.4, 1.1, w - 2.0)], [Vector3(w / 2.0 - 0.2, 0, -1.0), Vector3(0.4, 1.1, w - 2.0)]]:
		B.box(c + (e[0] as Vector3) + Vector3(0, h + 0.55, 0), e[1], col.darkened(0.2), Vector3.ZERO, true)
	B.stairs(c + Vector3(0, 0, w / 2.0 + 10.3), c + Vector3(0, h, w / 2.0 + 0.3), 3.4, "STAIRS UP: ROOF")
	B.decks.append(c + Vector3(0, h, 0))
	keep_out.append([c + Vector3(0, 0, 4.0), w])


## Geological strata on a mesa: protruding colour bands + a lip, merged into the mesa's body.
func _strata(b: StaticBody3D, size: Vector3, col: Color) -> void:
	var k := 0
	var y := 1.0
	while y < size.y - 0.4:
		var c := col.darkened(0.12) if k % 2 == 0 else col.lightened(0.08)
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x + 0.5, 0.45 + 0.15 * float(k % 3), size.z + 0.5)
		bm.material = B.mat(c, 0.95)
		mi.mesh = bm
		mi.position = Vector3(0, -size.y / 2.0 + y, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		y += 1.3
		k += 1


## Geonosian hive spire: solid tapered column, with bulging rings, dark burrow windows and (main
## spire) a glowing entrance, all merged into the column's body.
func _hive(p: Vector3, h: float, rad: float, col: Color, main: bool) -> void:
	var b: StaticBody3D = B.cyl(p, rad, rad * 0.28, h, col, true, 9)
	var add := func(mesh: Mesh, local: Vector3, rot: Vector3) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.position = local
		mi.rotation = rot
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	var n := int(h / 7.0)
	for k in n:
		var f := (float(k) + 0.6) / float(n + 1)
		var rr := lerpf(rad, rad * 0.28, f) * 1.12
		var ring := CylinderMesh.new()
		ring.top_radius = rr * 0.92
		ring.bottom_radius = rr
		ring.height = 1.2
		ring.radial_segments = 9
		ring.material = B.mat(col.lightened(0.07), 0.95)
		add.call(ring, Vector3(0, -h / 2.0 + f * h, 0), Vector3.ZERO)
		for w in 3:
			var a := TAU * float(w) / 3.0 + float(k) * 0.9
			var win := BoxMesh.new()
			win.size = Vector3(0.7, 1.1, 0.3)
			win.material = B.mat(Color(0.16, 0.1, 0.07), 0.95)
			var wr := lerpf(rad, rad * 0.28, f + 0.06)
			add.call(win, Vector3(sin(a) * wr, -h / 2.0 + f * h + 1.4, cos(a) * wr), Vector3(0, a, 0))
	if main:
		var door := BoxMesh.new()
		door.size = Vector3(2.6, 4.0, 0.4)
		door.material = B.mat(Color(1.0, 0.5, 0.15), 0.6, 1.6)
		add.call(door, Vector3(0, -h / 2.0 + 2.0, rad * 0.98), Vector3.ZERO)
		if B.q > 0:
			B.light(p + Vector3(0, 3, rad + 2.0), Color(1.0, 0.5, 0.2), 1.5, 14.0)


## Umbaran bioluminescent tree: solid trunk (collides), glowing bulbs and fronds merged into it.
func _glow_tree(p: Vector3, h: float, glow: Color) -> void:
	var b: StaticBody3D = B.cyl(p, 0.35, 0.18, h, Color(0.18, 0.14, 0.26), true, 7)
	for k in 5:
		var a := TAU * float(k) / 5.0
		var fr := BoxMesh.new()
		fr.size = Vector3(0.18, 0.12, 2.2)
		fr.material = B.mat(glow.darkened(0.3), 0.6, 0.8)
		var fm := MeshInstance3D.new()
		fm.mesh = fr
		fm.transform = Transform3D(Basis.from_euler(Vector3(0.45, a, 0)), Vector3(sin(a) * 0.9, h / 2.0 - 0.4, cos(a) * 0.9))
		b.add_child(fm)
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.45, 0.45, 0.45)
		bulb.material = B.mat(glow, 0.4, 2.5)
		var bm := MeshInstance3D.new()
		bm.mesh = bulb
		bm.position = Vector3(sin(a) * 1.8, h / 2.0 - 1.1, cos(a) * 1.8)
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(bm)


## Solid tilted crystal shard (collides) rooted at p.
func _shard(p: Vector3, h: float, w: float, tilt: float, yaw: float, col: Color) -> void:
	var rot := Vector3(tilt, yaw, 0)
	var bs := Basis.from_euler(rot)
	B.box(p + bs * Vector3(0, h / 2.0 - 0.6, 0), Vector3(w, h, w), col, rot, true)


## Flat paved street strip with curb lines (visual only, identical on every quality).
func _road(a: Vector2, b: Vector2, w: float, col: Color, curb: Color) -> void:
	var d := b - a
	var mid := (a + b) / 2.0
	var yaw := atan2(d.x, d.y)
	for part in [[0.0, w, col, 0.02], [w / 2.0, 0.35, curb, 0.03], [-w / 2.0, 0.35, curb, 0.03]]:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(part[1], part[3], d.length() + w * 0.5)
		bm.material = B.mat(part[2], 0.95)
		mi.mesh = bm
		var off := Vector3(cos(yaw), 0, -sin(yaw)) * float(part[0])
		# child of a static body: merge_static folds every street into a few batched meshes
		mi.transform = road_anchor.transform.affine_inverse() * Transform3D(Basis(Vector3.UP, yaw), Vector3(mid.x, part[3] / 2.0 + 0.005, mid.y) + off)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		road_anchor.add_child(mi)


# ======================================================================= MUSTAFAR
func _mustafar() -> void:
	var rock: Color = M["rock"]
	var cliff: Color = M["cliff"]
	B.ground(240.0, M["ground"], M["ground"].lightened(0.08))
	for i in 18:
		var t := float(i) / 18.0 * TAU
		var p := Vector3(clampf(cos(t) * 128.0, -97, 97), 0, clampf(sin(t) * 128.0, -97, 97))
		B.prop("mountain_group", p, t, r.randf_range(14, 24), "none", Color(0.9, 0.4, 0.2))
	# --- v1.2: flowing lava. A river splits the map east-west, fed by two lava falls; two side
	# channels branch off it. Cross on the raised platforms or the metal bridges. Lava burns troopers.
	B.lava_river(Vector2(0, 5), Vector2(186, 8), Vector2(1, 0))
	B.lava_river(Vector2(-62, -44), Vector2(8, 92), Vector2(0, 1))
	B.lava_river(Vector2(35, 32), Vector2(8, 54), Vector2(0, -1))
	B.lava_fall(Vector3(-62, 0, -91.5), 8.0, 18.0, 0.0)
	B.lava_fall(Vector3(93.5, 0, 5), 8.0, 16.0, -PI / 2.0)
	for br in [Vector2(-75, 5), Vector2(-40, 5), Vector2(70, 5)]:
		B.lava_bridge(br, Vector2(6, 11), Color(0.3, 0.28, 0.27))
	B.lava_bridge(Vector2(-62, -40), Vector2(11, 6), Color(0.3, 0.28, 0.27))
	B.lava_bridge(Vector2(35, 45), Vector2(11, 6), Color(0.3, 0.28, 0.27))
	for lp in [Vector3(-40, 2, 5), Vector3(-62, 2, -60), Vector3(35, 2, 40)]:
		B.light(lp, Color(1.0, 0.4, 0.1), 1.6, 18.0)
	# lava geysers: erupt every 10 s (staggered), burn anyone standing on the vent
	B.lava_geyser(Vector3(-15, 0, 18), 0.0)
	B.lava_geyser(Vector3(20, 0, -8), 3.3)
	B.lava_geyser(Vector3(-48, 0, -22), 6.6)
	B.lava_geyser(Vector3(55, 0, 30), 5.0)
	_room(Vector3(-75, 0, 40), 0.0, Color(0.28, 0.2, 0.17), Color(1.0, 0.45, 0.1))
	_room(Vector3(65, 0, -50), PI / 2.0, Color(0.28, 0.2, 0.17), Color(1.0, 0.45, 0.1))
	B.box(Vector3(0, 0.5, 5), Vector3(12, 1.0, 14), cliff, Vector3.ZERO, true, true)
	B.box(Vector3(-30, 0.5, -10), Vector3(14, 1.0, 12), cliff, Vector3.ZERO, true, true)
	B.box(Vector3(35, 0.5, 10), Vector3(14, 1.0, 12), cliff, Vector3.ZERO, true, true)
	B.box(Vector3(0, 0.5, -35), Vector3(50, 1.0, 8), cliff, Vector3.ZERO, true, true)
	B.ramp(Vector3(0, 0, 22), Vector3(0, 1.0, 12), 6.0, rock)
	B.ramp(Vector3(0, 0, -52), Vector3(0, 1.0, -40), 6.0, rock)
	B.ramp(Vector3(-40, 0, -10), Vector3(-34, 1.0, -10), 5.0, rock)
	B.ramp(Vector3(45, 0, 10), Vector3(39, 1.0, 10), 5.0, rock)
	B.box(Vector3(0, 3, -8), Vector3(10, 6, 10), cliff, Vector3.ZERO, true, true)
	B.prop("pipes", Vector3(-8, 0, -8), 0.0, 1.2, "box")
	B.prop("pipes", Vector3(8, 0, -8), PI / 2.0, 1.2, "box")
	B.prop("antenna", Vector3(0, 6, -8), 0.0, 2.5, "none")
	for p in [Vector3(-20, 0, 25), Vector3(25, 0, -25), Vector3(-40, 0, 5)]:
		B.prop("scifi_wall", p, r.randf_range(-0.2, 0.2), 2.2, "box", Color(0.5, 0.3, 0.2))
	B.bunker(Vector3(50, 0, -15), -PI / 2.0, Color(0.35, 0.2, 0.15))
	B.bunker(Vector3(-55, 0, 20), PI / 2.0, Color(0.35, 0.2, 0.15))
	_scatter("barrel", 16, Rect2(-70, -70, 140, 140), 1.1, 1.3, "cyl", Color.WHITE, [], 0.45)
	_scatter("crate", 12, Rect2(-70, -70, 140, 140), 1.0, 1.2, "box")
	_scatter("rock_large", 8, Rect2(-85, -85, 170, 170), 2.0, 3.8, "box", Color(0.4, 0.2, 0.12), [])


# ======================================================================= v1.3 terrain + dressing
## Free footprint for a terrain piece of radius rad (keeps lanes, objectives, rooms, droid entries,
## lava and existing structures clear).
func _fits(p: Vector3, rad: float) -> bool:
	if absf(p.x) > 84.0 - rad or absf(p.z) > 84.0 - rad:
		return false
	if not _clear(p, rad + 2.0):
		return false
	for c in rooms_keep:
		if Vector2(p.x - c.x, p.z - c.z).length() < rad + 13.0:
			return false
	for c in B.spawn_points:
		if Vector2(p.x - c.x, p.z - c.z).length() < rad + 7.0:
			return false
	for c in B.decks:   # hills sit at y=0 so the body test below misses them; keep clear of every top
		if Vector2(p.x - c.x, p.z - c.z).length() < rad + 8.0:
			return false
	for k in 9:
		var a := TAU * float(k) / 8.0
		var q: Vector3 = p + (Vector3(sin(a), 0, cos(a)) * (rad + 3.0) if k < 8 else Vector3.ZERO)
		if B.in_lava(q):
			return false
	for b in B.parent.get_children():
		if b is StaticBody3D and (b as Node3D).position.y > -0.01:   # includes ground-based tree/rock cylinders
			var bp: Vector3 = (b as Node3D).position
			if Vector2(p.x - bp.x, p.z - bp.z).length() < rad + 2.5 + _footprint(b):
				return false
	return true


## True when nothing solid (and no lava / spawn) is within rad of p; ignores the post exclusion.
func _body_clear(p: Vector3, rad: float) -> bool:
	if absf(p.x) > 82.0 or absf(p.z) > 82.0 or B.in_lava(p):
		return false
	for c in B.spawn_points + [M["lz"]] + M["spawns"]:
		if Vector2(p.x - c.x, p.z - c.z).length() < rad + 5.0:
			return false
	for b in B.parent.get_children():
		if b is StaticBody3D and (b as Node3D).position.y > -0.01:
			var bp: Vector3 = (b as Node3D).position
			if Vector2(p.x - bp.x, p.z - bp.z).length() < rad + _footprint(b):
				return false
	return true


## Rough horizontal radius of a static body (big temple/hangar boxes, not just their centre).
func _footprint(b: Node) -> float:
	for ch in b.get_children():
		if ch is CollisionShape3D:
			var sh: Shape3D = (ch as CollisionShape3D).shape
			if sh is BoxShape3D:
				var e: Vector3 = (sh as BoxShape3D).size * 0.5
				return minf(e.x, e.z) if absf((b as Node3D).rotation.y) < 0.01 else Vector2(e.x, e.z).length() * 0.7
			if sh is CylinderShape3D:
				return (sh as CylinderShape3D).radius
	return 0.0


func _try_place(n: int, rmin: float, rmax: float, fn: Callable) -> int:
	var placed := 0
	var tries := 0
	while placed < n and tries < n * 40:
		tries += 1
		var rad := r.randf_range(rmin, rmax)
		var p := Vector3(r.randf_range(-80, 80), 0, r.randf_range(-80, 80))
		if _fits(p, rad):
			fn.call(p, rad)
			placed += 1
	return placed


var terrain_pieces := 0


## Elevation: walkable hills/ridges, raised platforms with ramps and planet landmarks.
func _terrain(layout: String) -> void:
	var rock: Color = M.get("rock", Color(0.4, 0.35, 0.3))
	var cliff: Color = M.get("cliff", rock.darkened(0.2))
	var metal := Color(0.32, 0.33, 0.36)
	var hill_fn := func(p: Vector3, rad: float) -> void:
		var h := clampf(rad * 0.32, 1.6, 4.2)
		var st := r.randf_range(1.0, 2.2)    # stretched into ridges
		B.hill(p, rad, maxf(1.5, rad - h * 1.7), h, rock if r.randf() < 0.6 else cliff, 1.0, st, r.randf() * TAU)
		terrain_pieces += 1
	var plat_fn := func(p: Vector3, rad: float) -> void:
		var sides := [0, 1] if r.randf() < 0.5 else [2, 3]
		B.platform(p, Vector3(rad, r.randf_range(2.4, 3.6), rad), metal if layout in ["mustafar", "kamino", "umbara"] else cliff, sides, Color(0, 0, 0, 0), layout in ["kamino", "mustafar"])
		terrain_pieces += 1
	if layout == "geonosis":
		_geonosis_landmarks(rock, cliff)
	elif layout == "mustafar":
		_mustafar_landmarks(rock, metal)
	elif layout == "kamino":
		_kamino_landmarks(metal)
	elif layout == "felucia":
		_felucia_landmarks(rock, cliff)
	elif layout == "umbara":
		_umbara_landmarks(rock, cliff)
	elif layout == "christophsis":
		_christophsis_landmarks(rock, cliff)
	# v1.4b: low cover walls ringing every command post (BF2-style capture fights), only where clear
	var cover_col: Color = M.get("post_col", Color(0.62, 0.62, 0.66)).darkened(0.25)
	for pi in M["posts"].size():
		var pc: Vector3 = M["posts"][pi]
		for k in 4:
			var a := TAU * float(k) / 4.0 + 0.5 * float(pi) + 0.4
			var wp := pc + Vector3(sin(a), 0, cos(a)) * 11.5
			if _body_clear(wp, 3.0):
				B.box(wp + Vector3(0, 0.65, 0), Vector3(4.0, 1.3, 0.6), cover_col, Vector3(0, a, 0), true)
	var cx: Dictionary = {   # multi-room interior complexes: [cells x, cells z, wall colour, accent, (storeys)]
		"geonosis": [3, 2, Color(0.72, 0.5, 0.32), Color(0.9, 0.6, 0.3), 2],
		"mustafar": [3, 2, metal, Color(1.0, 0.45, 0.15), 2],
		"kamino": [2, 3, Color(0.82, 0.86, 0.9), Color(0.4, 0.8, 1.0), 2],
		"felucia": [2, 2, Color(0.45, 0.48, 0.4), Color(0.6, 0.9, 0.5), 2],
		"umbara": [3, 2, Color(0.24, 0.22, 0.32), Color(0.6, 0.4, 1.0), 2],
		"christophsis": [3, 3, Color(0.5, 0.58, 0.66), Color(0.5, 0.9, 1.1), 2],
	}
	if cx.has(layout):
		var spec: Array = cx[layout]
		var put_cx := func(p: Vector3, _rad: float) -> void:
			B.complex(p, 0.0, spec[0], spec[1], 7.0, spec[2], spec[3], spec[4] if spec.size() > 4 else 1)
			rooms_keep.append(p)
			terrain_pieces += 1
		if layout == "christophsis":
			put_cx.call(Vector3(-45, 0, 40), 14.0)   # hand-placed west of CHARLIE (city block layout)
		elif _try_place(1, 14.0, 14.0, put_cx) == 0:
			# crowded map: deterministic grid scan (doesn't touch `r`) for the first spot that fits
			var done := false
			for rad in [12.5, 11.0]:
				for gx in range(-72, 73, 6):
					for gz in range(-72, 73, 6):
						if not done and _fits(Vector3(gx, 0, gz), rad):
							put_cx.call(Vector3(gx, 0, gz), rad)
							done = true
			if not done:
				push_warning("no room for %s interior complex" % layout)
		if layout in ["geonosis", "mustafar", "kamino", "umbara", "christophsis", "felucia"]:
			# second, smaller 2x2 outpost on the far side (reverse deterministic scan)
			var done2 := false
			for gx in range(72, -73, -6):
				for gz in range(72, -73, -6):
					if not done2 and _fits(Vector3(gx, 0, gz), 10.5):
						B.complex(Vector3(gx, 0, gz), PI / 2.0, 2, 2, 7.0, spec[2].darkened(0.08), spec[3])
						rooms_keep.append(Vector3(gx, 0, gz))
						terrain_pieces += 1
						done2 = true
	match layout:
		"kamino":
			_try_place(3, 7.0, 10.0, plat_fn)       # stilted platforms
		"mustafar":
			_try_place(2, 7.0, 9.0, plat_fn)        # refinery decks
			_try_place(3, 6.0, 9.0, hill_fn)        # basalt mounds
		"christophsis":
			pass   # hand-built city: towers, causeway and outcrops carry the elevation and cover
		"umbara":
			_try_place(2, 7.0, 9.0, plat_fn)
			_try_place(4, 7.0, 11.0, hill_fn)
		"felucia":
			_try_place(5, 7.0, 12.0, hill_fn)   # hand-built aqueduct + lookout are the raised decks
		"geonosis":
			_try_place(4, 7.0, 10.0, hill_fn)       # hand-built landmarks carry the rest
		_:
			_try_place(8, 7.0, 12.0, hill_fn)
			_try_place(2, 7.0, 9.0, plat_fn)
	if layout == "geonosis":
		# termite-mound spires (collision cylinders)
		_try_place(5, 2.0, 3.0, func(p: Vector3, rad: float) -> void:
			B.cyl(p, rad, rad * 0.25, r.randf_range(12.0, 20.0), rock.lightened(0.05), true, 7)
			terrain_pieces += 1)


## Visual-only dressing that scales with the graphics preset (none extra on Low).
func _dress(layout: String) -> void:
	var q: int = B.q
	if q == 0:
		return
	var mul := 1 if q == 1 else 2
	var rect := Rect2(-88, -88, 176, 176)
	var tint := Color(1.0, 1.0, 1.0)
	match layout:
		"felucia":
			_scatter("plant", 30 * mul, rect, 0.8, 1.6, "none", Color(0.9, 1.1, 0.9))
			_scatter("mushroom", 10 * mul, rect, 0.3, 0.7, "none", Color(1.0, 0.9, 1.1))   # small caps: walk-over size
		"kamino":
			_scatter("light_floor", 8 * mul, rect, 0.5, 0.5, "none")
		"mustafar":
			_scatter("rock", 20 * mul, rect, 0.3, 0.7, "none", Color(0.6, 0.45, 0.4))
		_:
			_scatter("rock", 24 * mul, rect, 0.3, 0.7, "none", tint)
			_scatter("plant", 10 * mul, rect, 0.5, 1.0, "none", Color(0.9, 0.8, 0.6))
	if q == 2:
		# High: a few extra coloured lights around the posts
		for c in M["posts"]:
			B.light(c + Vector3(0, 4, 0), M.get("lz_glow", Color(1, 0.8, 0.5)), 0.8, 14.0)


# ----------------------------------------------------------------------- v1.4 Geonosis hand-built
## Battlefront-style set pieces: a ruined petranaki arena (walkable wall-top ring reached by two
## ramps, two gates, centre spire), a forward trench line across the south lane, a stilted east
## overlook with covered ground underneath, and a south-east canyon ridge.
func _geonosis_landmarks(rock: Color, cliff: Color) -> void:
	var stone := cliff.darkened(0.1)
	# --- v1.4b: fortress rampart south of ALPHA: a 30 m walkable wall, ramps at both ends,
	# crenellated parapet on the droid (south) side
	B.platform(Vector3(25, 0, -50), Vector3(30, 4, 3), stone, [2, 3], rock)
	for k in 7:
		var x := 12.0 + k * 4.3
		if absf(x - 25.0) > 1.5:
			B.box(Vector3(x, 4.6, -51.25), Vector3(1.6, 1.2, 0.5), stone.darkened(0.1))
	# solid dressing (collides): built on every quality so collision is identical
	for x in [14.0, 36.0]:   # beside the wall (not on its narrow walkway)
		B.prop("antenna", Vector3(x, 0, -46.5), 0.0, 4.0, "none", Color(1.1, 0.8, 0.6))
	# --- arena ruin (NW)
	var c := Vector3(-56, 0, -62)
	var R := 13.0
	var segs := 10
	for i in segs:
		if i == 0 or i == 5:
			continue   # gates (north-east and south-west)
		var a := TAU * (float(i) + 0.5) / float(segs)
		var dir := Vector3(sin(a), 0, cos(a))
		var h := 3.6 if i in [4, 9] else 5.0     # broken, uneven rim (not on the ramp segments)
		B.box(c + dir * R + Vector3(0, h / 2.0, 0), Vector3(8.6, h, 3.8), stone, Vector3(0, a, 0), true, true)
	for k in [2, 7]:
		var a2 := TAU * (float(k) + 0.5) / float(segs)
		var d2 := Vector3(sin(a2), 0, cos(a2))
		B.ramp(c + d2 * (R + 13.5), c + d2 * (R + 1.5) + Vector3(0, 5.0, 0), 3.2, rock)   # outside ramps up to the rim
		B.decks.append(c + d2 * R + Vector3(0, 5.0, 0))
	B.cyl(c, 1.6, 0.5, 14.0, rock.lightened(0.05), true, 7)
	for k in 4:
		var a3 := TAU * float(k) / 4.0 + 0.4
		B.box(c + Vector3(sin(a3), 0, cos(a3)) * 6.0 + Vector3(0, 0.6, 0), Vector3(2.4, 1.2, 1.0), stone, Vector3(0, a3, 0))  # cover blocks
	rooms_keep.append(c)
	# --- trench line across the south lane (two staggered berms, sandbags on top)
	for row in [[46.0, -11.0, 11.0], [52.0, -16.0, 6.0]]:
		for x in [row[1], row[2]]:
			B.box(Vector3(x, 0.6, row[0]), Vector3(12.0, 1.2, 1.6), cliff, Vector3.ZERO, true)
			B.prop("sack_trench", Vector3(x, 1.2, row[0]), 0.0, 0.8, "none")
	# --- east overlook on stilts: high ground over post BRAVO, covered ground underneath
	B.platform(Vector3(78, 0, -15), Vector3(10, 5, 24), Color(0.5, 0.42, 0.36), [0, 1], rock, true)
	B.prop("sack_trench", Vector3(74, 5, -15), PI / 2.0, 1.0, "none")
	B.prop("turret_cannon", Vector3(80, 5, -22), -PI / 2.0, 1.6, "none")
	# --- south-east canyon ridge (long, walkable, splits the LZ approach)
	B.hill(Vector3(50, 0, 66), 7.5, 3.0, 3.4, rock, 1.8, 1.0, 0.0, 8)
	# solid dressing (collides): built on every quality so collision is identical
	for k in 6:
		var a4 := TAU * float(k) / 6.0
		B.prop("rock_formation", c + Vector3(sin(a4), 0, cos(a4)) * 22.0, a4, rd.randf_range(6.0, 10.0), "none", Color(1.25, 0.82, 0.6))
	for p in [Vector3(-4, 0, 49), Vector3(15, 0, 55), Vector3(70, 0, -2), Vector3(-48, 0, -50)]:
		B.prop("barrel", p, rd.randf() * TAU, 1.1, "none", Color(1.0, 0.85, 0.75))
	B.prop("gunship", Vector3(-30, 0, -40), 0.9, 2.6, "none", Color(0.95, 0.9, 0.85))   # second LAAT wreck


# ----------------------------------------------------------------------- v1.4 Mustafar hand-built
## Refinery set pieces: a stilted processing deck straddling the main lava river (walk over the lava,
## fight under the gantry), a catwalk overlook above the west lava channel, and on Medium/High
## extra refinery machinery around them.
func _mustafar_landmarks(rock: Color, metal: Color) -> void:
	var steel := Color(0.3, 0.27, 0.26)
	B.platform(Vector3(52, 0, 5), Vector3(14, 4, 22), steel, [0, 1], Color(0.36, 0.3, 0.27), true)
	for sx in [-1.0, 1.0]:   # railings + low cover walls on the deck
		B.box(Vector3(52 + sx * 6.6, 4.6, 5), Vector3(0.3, 1.2, 14.0), Color(0.85, 0.55, 0.15))
	B.box(Vector3(52, 4.75, -1), Vector3(4.0, 1.5, 1.2), steel.darkened(0.2))
	B.prop("pipes", Vector3(49, 4, -2), 0.0, 1.0, "box")
	B.prop("antenna", Vector3(56, 4, 12), 0.0, 2.2, "none")
	B.platform(Vector3(-62, 0, -62), Vector3(12, 3.5, 10), steel, [2, 3], Color(0.36, 0.3, 0.27), true)
	B.box(Vector3(-62, 4.1, -66.7), Vector3(12.0, 1.2, 0.3), Color(0.85, 0.55, 0.15))
	# v1.4b: pipeline gantry over the main lava river (x=12), ramps north/south, rails off-centre
	B.platform(Vector3(12, 0, 5), Vector3(5, 4, 18), steel, [0, 1], Color(0.36, 0.3, 0.27), true)
	for sx in [-1.0, 1.0]:
		B.box(Vector3(12 + sx * 2.3, 4.6, 5), Vector3(0.25, 1.2, 10.0), Color(0.85, 0.55, 0.15))
	# solid dressing (collides): built on every quality so collision is identical
	B.prop("pipes", Vector3(15.2, 0, -3), 0.0, 1.6, "none")
	if B.q > 0:
		B.light(Vector3(12, 6.5, 5), Color(1.0, 0.5, 0.2), 1.2, 14.0)
	# ---------------- v1.4 Mustafar redo
	var amber := Color(0.85, 0.55, 0.15)
	var ember := Color(1.0, 0.42, 0.12)
	# signature landmark: the Klegger collector tower on the central refinery block, 34 m, with a
	# collector arm reaching out over the main lava river (solid, out of reach) and a glowing intake
	var tw := Vector3(0, 6, -8)
	var tower: StaticBody3D = B.cyl(tw, 3.4, 2.0, 30.0, steel, true, 10)
	for k in 4:
		var band := CylinderMesh.new()
		var f := 0.15 + 0.22 * float(k)
		band.top_radius = lerpf(3.4, 2.0, f) + 0.15
		band.bottom_radius = band.top_radius
		band.height = 0.6
		band.radial_segments = 10
		band.material = B.mat(amber if k % 2 == 0 else steel.darkened(0.3), 0.6, 0.6 if k % 2 == 0 else 0.0)
		var bm := MeshInstance3D.new()
		bm.mesh = band
		bm.position = Vector3(0, -15.0 + f * 30.0, 0)
		tower.add_child(bm)
	B.box(tw + Vector3(0, 31.0, 0), Vector3(7.0, 3.0, 7.0), steel.darkened(0.15), Vector3.ZERO, true)       # tower head
	B.box(tw + Vector3(0, 30.0, 10.5), Vector3(2.6, 1.6, 17.0), steel, Vector3.ZERO, true)                # collector arm
	var head: StaticBody3D = B.box(tw + Vector3(0, 26.6, 18.0), Vector3(4.0, 5.2, 4.0), steel.darkened(0.25), Vector3.ZERO, true)  # collector head over the river
	var intake := MeshInstance3D.new()
	var im := BoxMesh.new()
	im.size = Vector3(3.2, 0.3, 3.2)
	im.material = B.mat(ember, 0.5, 3.0)
	intake.mesh = im
	intake.position = Vector3(0, -2.7, 0)
	head.add_child(intake)
	if B.q > 0:
		B.light(tw + Vector3(0, 18.0, 18.0), ember, 2.0, 24.0)
	# catwalk flank routes (4 m decks at 4 m, solid edge rails, yellow stairs at the open ends):
	# east along the side channel onto the refinery deck; west beside the western channel
	for cw in [[Vector3(47, 0, 32.5), 33.0, false], [Vector3(-52, 0, -31), 34.0, true]]:
		var c: Vector3 = cw[0]
		var ln: float = cw[1]
		B.box(c + Vector3(0, 3.8, 0), Vector3(4.0, 0.4, ln), steel, Vector3.ZERO, true)
		for sx in [-1.0, 1.0]:
			B.box(c + Vector3(sx * 1.95, 4.45, 0), Vector3(0.12, 0.9, ln - 0.6), amber, Vector3.ZERO, true)
		var z := -ln / 2.0 + 4.0
		while z < ln / 2.0 - 2.0:
			for sx in [-1.0, 1.0]:
				B.cyl(c + Vector3(sx * 1.6, 0, z), 0.22, 0.22, 3.6, steel.darkened(0.3), true, 6)
			z += 8.0
		B.stairs(c + Vector3(0, 0, ln / 2.0 + 10.0), c + Vector3(0, 4.0, ln / 2.0 + 0.3), 3.4, "STAIRS UP: CATWALK")
		if cw[2]:
			B.stairs(c + Vector3(0, 0, -ln / 2.0 - 10.0), c + Vector3(0, 4.0, -ln / 2.0 - 0.3), 3.4, "STAIRS UP: CATWALK")
		B.decks.append(c + Vector3(0, 4.0, 0))
	# Medium/High: glowing ember cracks in the ground near the rivers (visual only; Low skips)
	if B.q > 0:
		for ep in [Vector3(-20, 0, 12), Vector3(22, 0, -2), Vector3(-45, 0, -8), Vector3(60, 0, 20), Vector3(-10, 0, 40), Vector3(30, 0, -55)]:
			for k in 3:
				var cr := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(0.25, 0.03, rd.randf_range(1.5, 3.5))
				cm.material = B.mat(ember, 0.5, 2.2)
				cr.mesh = cm
				cr.position = ep + Vector3(rd.randf_range(-2, 2), 0.02, rd.randf_range(-2, 2))
				cr.rotation = Vector3(0, rd.randf() * TAU, 0)
				cr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				B.deco.add_child(cr)
	# solid dressing (collides): built on every quality so collision is identical
	for p in [Vector3(70, 0, 30), Vector3(40, 0, -40), Vector3(-80, 0, -40), Vector3(-30, 0, 60)]:
		B.prop("container_structure", p, rd.randf() * TAU, 3.5, "none", Color(0.7, 0.5, 0.4))
	for p in [Vector3(60, 0, -12), Vector3(-50, 0, -75), Vector3(20, 0, 60)]:
		B.prop("pipes", p, rd.randf() * TAU, 1.4, "none")


# ----------------------------------------------------------------------- v1.4 Kamino hand-built
## Tipoca set pieces: a big raised gunship landing pad on stilts (west), a two-tier observation
## deck (east) whose upper tier is reached from the lower one, and storm barriers on the LZ
## approach. Medium/High add deck lights and antennas.
func _kamino_landmarks(metal: Color) -> void:
	var white := Color(0.78, 0.8, 0.84)
	B.platform(Vector3(-66, 0, 10), Vector3(18, 4, 18), white, [0, 1], Color(0.6, 0.62, 0.66), true)
	B.disc(Vector3(-66, 4.02, 10), 6.0, Color(0.35, 0.6, 0.9), 0.6)
	for k in 4:   # crate cover on the pad, off the centre spot
		var a := TAU * float(k) / 4.0 + 0.78
		B.prop("crate", Vector3(-66, 4, 10) + Vector3(sin(a), 0, cos(a)) * 6.5, a, 1.3, "box")
	# east: lower deck (ramps N/S) with a smaller upper tier on top (ramp from the lower deck)
	B.platform(Vector3(68, 0, 15), Vector3(14, 3, 20), white, [0, 1], Color(0.6, 0.62, 0.66), true)
	B.box(Vector3(68, 4.5, 21), Vector3(8, 3, 6), white.darkened(0.1), Vector3.ZERO, true, true)
	B.stairs(Vector3(65.5, 3, 10.5), Vector3(65.5, 6, 18.3), 3.0, "STAIRS UP")
	B.decks.append(Vector3(68, 6, 21))
	for x in [-18.0, 18.0]:
		B.box(Vector3(x, 0.8, 52), Vector3(10.0, 1.6, 1.0), metal)   # storm barriers
	# v1.4b: skybridge from the west pad's east edge to a stilted relay tower (ramp down east)
	B.box(Vector3(-45.5, 3.8, 10), Vector3(23.0, 0.4, 3.0), white.darkened(0.05))
	for sz in [-1.0, 1.0]:
		B.box(Vector3(-45.5, 4.5, 10 + sz * 1.4), Vector3(23.0, 1.0, 0.15), Color(0.6, 0.62, 0.66))
	for x in [-51.0, -40.0]:
		B.cyl(Vector3(x, 0, 10), 0.5, 0.5, 3.6, white.darkened(0.15), true, 8)
	B.decks.append(Vector3(-45.5, 4.0, 10))
	B.platform(Vector3(-30, 0, 10), Vector3(8, 4, 8), white, [2], Color(0.6, 0.62, 0.66), true)
	# solid dressing (collides): built on every quality so collision is identical
	B.prop("antenna", Vector3(-27.5, 4, 12.5), 0.0, 3.0, "none")
	for x in [-52.0, -39.0]:
		B.prop("light_floor", Vector3(x, 4.0, 10), 0.0, 0.5, "none")
	# solid dressing (collides): built on every quality so collision is identical
	for p in [Vector3(-58, 4, 2), Vector3(-74, 4, 18), Vector3(62, 3, 8), Vector3(74, 3, 22)]:
		B.prop("light_floor", p, 0.0, 0.6, "none")
	B.prop("antenna", Vector3(-74, 4, 2), 0.0, 3.0, "none")
	B.prop("antenna", Vector3(72, 6, 23), 0.0, 2.4, "none")


# ----------------------------------------------------------------------- v1.4 Felucia hand-built
## Jungle ruins: a raised aqueduct walkway on pillars (north-west lane, ramps at both ends) and a
## sunken temple courtyard with gapped walls and a central altar. Medium/High: giant fungi ring.
func _felucia_landmarks(rock: Color, cliff: Color) -> void:
	var stone := Color(0.45, 0.48, 0.4)
	B.platform(Vector3(-20, 0, 50), Vector3(30, 3.5, 5), stone, [2, 3], rock, true)
	for x in [-30.0, -20.0, -10.0]:   # broken parapet chunks = cover up top
		B.box(Vector3(x, 4.1, 52.2), Vector3(3.0, 1.2, 0.5), stone.darkened(0.15))
	var c := Vector3(-40, 0, -8)   # west of the centre pond
	for side in [-1.0, 1.0]:
		for x in [-6.0, 6.0]:   # north/south walls with a central gap
			B.box(c + Vector3(x, 0.9, side * 9.0), Vector3(6.0, 1.8, 1.0), stone, Vector3.ZERO, true)
		B.box(c + Vector3(side * 9.0, 0.6, 0), Vector3(1.0, 1.2, 14.0), stone.darkened(0.1), Vector3.ZERO, true)  # low side walls
	B.box(c + Vector3(0, 0.5, 0), Vector3(3.0, 1.0, 3.0), stone.lightened(0.1), Vector3.ZERO, true)  # altar
	rooms_keep.append(c)
	B.platform(Vector3(-62, 0, -30), Vector3(10, 4, 10), stone.darkened(0.05), [0, 1], rock, true)   # west ruin dais
	for x in [-66.0, -58.0]:
		B.box(Vector3(x, 4.6, -30), Vector3(0.6, 1.2, 3.5), stone.darkened(0.2))
	var fp := Vector3(40, 0, 40)   # east fungal lookout: stilted deck, ramps north/south
	B.platform(fp, Vector3(10, 4, 10), stone.darkened(0.1), [0, 1], rock, true)
	for x in [-3.5, 3.5]:
		B.box(fp + Vector3(x, 4.6, 0), Vector3(0.5, 1.2, 4.0), stone.darkened(0.25))
	# solid dressing (collides): built on every quality so collision is identical
	B.prop("mushroom", fp + Vector3(6.5, 0, 3), 0.4, 11.0, "none", Color(1.1, 0.8, 1.2))
	for k in 8:
		var a := TAU * float(k) / 8.0
		B.prop("mushroom", c + Vector3(sin(a), 0, cos(a)) * 15.0, a, rd.randf_range(5.0, 9.0), "none", Color(1.0, 0.9, 1.1))
	for x in [-34.0, -6.0]:
		B.prop("plant", Vector3(x, 3.5, 48), 0.0, 1.4, "none", Color(0.9, 1.1, 0.9))


# ----------------------------------------------------------------------- v1.4 Umbara hand-built
## Airbase: a walk-in hangar on the west edge (open to the runway, roof reachable by a rear ramp)
## and a fuel-depot berm line covering the LZ approach. Medium/High: hangar lights + fuel tanks.
func _umbara_landmarks(rock: Color, cliff: Color) -> void:
	var hull := Color(0.24, 0.22, 0.32)
	var hc := Vector3(-62, 0, -10)
	B.box(hc + Vector3(-8, 3.5, 0), Vector3(1.0, 7.0, 20.0), hull, Vector3.ZERO, true, true)       # back wall
	for sz in [-1.0, 1.0]:
		B.box(hc + Vector3(0, 3.5, sz * 10.0), Vector3(16.0, 7.0, 1.0), hull, Vector3.ZERO, true, true)  # side walls
	B.box(hc + Vector3(0, 7.2, 0), Vector3(17.0, 0.4, 21.0), hull.darkened(0.15), Vector3.ZERO, true, true)  # roof
	B.stairs(hc + Vector3(-20.5, 0, 0), hc + Vector3(-8.6, 7.4, 0), 4.0, "STAIRS UP: ROOF")
	B.decks.append(hc + Vector3(-4, 7.4, 0))
	for p in [Vector3(-3, 0, -5), Vector3(-5, 0, 4), Vector3(2, 0, 6)]:
		B.prop("crate", hc + p, 0.3, 1.3, "box")
	rooms_keep.append(hc)
	for x in [-20.0, 20.0]:
		B.box(Vector3(x, 0.7, 50), Vector3(12.0, 1.4, 1.6), cliff, Vector3.ZERO, true)
	B.platform(Vector3(0, 0, 40), Vector3(24, 4, 3), hull, [2, 3], rock, true)   # runway gantry
	# v1.4b: south trench line (droid side): paired berms forming a 4 m wide trench, gaps to run
	# through, kept off the runway (x +-8)
	for sx in [-1.0, 1.0]:
		for span in [[9.0, 17.0], [20.0, 31.0]]:
			var mx: float = sx * (span[0] + span[1]) / 2.0
			var ln: float = span[1] - span[0]
			for z in [-48.0, -52.6]:
				B.box(Vector3(mx, 0.7, z), Vector3(ln, 1.4, 1.0), cliff, Vector3.ZERO, true)
	# solid dressing (collides): built on every quality so collision is identical
	for x in [-25.0, -13.0, 13.0, 25.0]:
		B.prop("sack_trench", Vector3(x, 1.4, -47.6), 0.0, 0.6, "none")
	for x in [-8.0, 8.0]:
		B.box(Vector3(x, 4.6, 41.3), Vector3(3.0, 1.2, 0.4), hull.darkened(0.2))
	# solid dressing (collides): built on every quality so collision is identical
	for p in [Vector3(-80, 0, 30), Vector3(80, 0, 40), Vector3(-80, 0, -60)]:
		B.prop("container_structure", p, rd.randf() * TAU, 3.0, "none", Color(0.6, 0.5, 0.9))
	if B.q > 0:
		for z in [-6.0, 6.0]:
			B.light(hc + Vector3(0, 6.2, z), Color(0.6, 0.4, 1.0), 0.9, 12.0)


# ----------------------------------------------------------------------- v1.4 Christophsis hand-built
## Crystal city: a two-tier ruined tower in the south-west (ramp to tier 1, stair-ramp to tier 2)
## and a walled street near the LZ. Medium/High: glowing crystal clusters.
func _christophsis_landmarks(rock: Color, cliff: Color) -> void:
	var stone := Color(0.5, 0.58, 0.66)
	var t := Vector3(-55, 0, -55)
	B.platform(t, Vector3(14, 4, 14), stone, [0], rock)
	B.box(t + Vector3(3.5, 5.5, -3.5), Vector3(6, 3, 6), stone.darkened(0.1), Vector3.ZERO, true, true)
	B.stairs(t + Vector3(-5.2, 4, -3.5), t + Vector3(0.4, 7, -3.5), 3.4, "STAIRS UP", false)
	B.decks.append(t + Vector3(3.5, 7, -3.5))
	for x in [-4.0, 4.0]:
		B.box(t + Vector3(x, 4.6, 6.6), Vector3(2.5, 1.2, 0.5), stone.darkened(0.2))   # parapet cover
	# v1.4b: skybridge from the tower's tier 1 east to a second stilted tower (ramp down east)
	B.box(Vector3(-40.5, 3.8, -52), Vector3(15.0, 0.4, 3.0), stone.darkened(0.05))
	for sz in [-1.0, 1.0]:
		B.box(Vector3(-40.5, 4.5, -52 + sz * 1.4), Vector3(15.0, 1.0, 0.15), Color(0.5, 0.8, 1.0))
	B.cyl(Vector3(-40.5, 0, -52), 0.5, 0.5, 3.6, stone.darkened(0.15), true, 8)
	B.decks.append(Vector3(-40.5, 4.0, -52))
	B.platform(Vector3(-28, 0, -54), Vector3(10, 4, 10), stone, [2], rock, true)
	for side in [-1.0, 1.0]:   # walled street: two long walls with doorways
		for zz in [44.0, 58.0]:
			B.box(Vector3(28 + side * 7.0, 1.6, zz), Vector3(1.0, 3.2, 9.0), stone, Vector3.ZERO, true)
	# v1.4b: roof the street into a covered arcade (open ends + side doorways)
	B.box(Vector3(28, 3.4, 51), Vector3(15.0, 0.4, 24.0), stone.darkened(0.2), Vector3.ZERO, true)
	B.rooms.append(Vector3(28, 0, 51))
	if B.q > 0:
		for zz in [44.0, 51.0, 58.0]:
			B.prop("light_floor", Vector3(28, 3.0, zz), 0.0, 0.3, "none")
	# solid dressing (collides): built on every quality so collision is identical
	for p in [Vector3(-70, 0, -35), Vector3(-38, 0, -70), Vector3(15, 0, 51), Vector3(40, 0, 51)]:
		B.prop("rock_formation", p, rd.randf() * TAU, rd.randf_range(4.0, 7.0), "none", Color(0.5, 0.9, 1.1))

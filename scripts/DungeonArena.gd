class_name DungeonArena
extends Node3D

const ARENA_HALF_SIZE := 48.0
const PLAYABLE_LIMIT := 46.8

const FLOOR_TILE := preload("res://models/dungeon/floor_tile_large.gltf.glb")
const FLOOR_GRATE := preload("res://models/dungeon/floor_tile_big_grate.gltf.glb")
const FLOOR_ROCKS := preload("res://models/dungeon/floor_tile_large_rocks.gltf.glb")
const WALL_PIECE := preload("res://models/dungeon/wall.gltf.glb")
const WALL_ARCHED := preload("res://models/dungeon/wall_arched.gltf.glb")
const WALL_ARCHED_WINDOW := preload("res://models/dungeon/wall_archedwindow_gated.gltf.glb")
const PILLAR_PIECE := preload("res://models/dungeon/pillar_decorated.gltf.glb")
const COLUMN_PIECE := preload("res://models/dungeon/column.gltf.glb")
const TORCH_PIECE := preload("res://models/dungeon/torch_lit.gltf.glb")
const BARREL_PIECE := preload("res://models/dungeon/barrel_large.gltf.glb")
const CRATES_PIECE := preload("res://models/dungeon/crates_stacked.gltf.glb")
const BANNER_PIECE := preload("res://models/dungeon/banner_red.gltf.glb")

var spawn_points: Array[Vector3] = [
	Vector3(0.0, 0.0, -38.0),
	Vector3(0.0, 0.0, 38.0),
	Vector3(-38.0, 0.0, 0.0),
	Vector3(38.0, 0.0, 0.0),
	Vector3(-32.0, 0.0, -32.0),
	Vector3(32.0, 0.0, -32.0),
	Vector3(-32.0, 0.0, 32.0),
	Vector3(32.0, 0.0, 32.0),
	Vector3(-24.0, 0.0, -20.0),
	Vector3(24.0, 0.0, -20.0),
	Vector3(-24.0, 0.0, 20.0),
	Vector3(24.0, 0.0, 20.0),
]

var _torch_lights: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	_build_environment_and_lights()
	_build_floor_multimesh()
	_build_walls_and_bastions()
	_build_colonnades_and_sanctum()
	_build_tactical_clusters()
	_build_physics_colliders()
	_build_ambient_embers()


func _process(delta: float) -> void:
	_time += delta
	for entry in _torch_lights:
		var light: OmniLight3D = entry["light"]
		var phase: float = entry["phase"]
		var base: float = entry["base"]
		var flicker := sin(_time * 8.4 + phase) * 0.14 + sin(_time * 19.3 + phase * 1.7) * 0.08
		light.light_energy = base * (1.0 + flicker)


func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var res := _find_first_mesh_instance(child)
		if res != null:
			return res
	return null


func _extract_glb_mesh(scene: PackedScene) -> Mesh:
	var inst := scene.instantiate()
	var mi := _find_first_mesh_instance(inst)
	var mesh: Mesh = mi.mesh if mi != null else null
	inst.free()
	return mesh


func _build_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D]) -> void:
	if mesh == null or transforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	add_child(mmi)


func _build_environment_and_lights() -> void:
	var env := Environment.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("#080a14")
	sky_mat.sky_horizon_color = Color("#181620")
	sky_mat.ground_bottom_color = Color("#0a0807")
	sky_mat.ground_horizon_color = Color("#120f0d")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#74809b")
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.14
	env.fog_enabled = true
	env.fog_light_color = Color("#131114")
	env.fog_density = 0.0065

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#c8d8f7")
	moon.light_energy = 1.28
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 40.0
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	add_child(moon)

	var warm_fill := DirectionalLight3D.new()
	warm_fill.light_color = Color("#f2a65a")
	warm_fill.light_energy = 0.42
	warm_fill.rotation_degrees = Vector3(-28.0, -145.0, 0.0)
	add_child(warm_fill)


func _chunk_append(store: Dictionary, key: String, tf: Transform3D) -> void:
	if not store.has(key):
		var arr: Array[Transform3D] = []
		store[key] = arr
	(store[key] as Array).append(tf)


func _build_chunked(prefix: String, mesh: Mesh, store: Dictionary) -> void:
	for key in store.keys():
		var arr: Array[Transform3D] = []
		for t in store[key]:
			arr.append(t)
		_build_multimesh("%s_%s" % [prefix, key], mesh, arr)


func _build_floor_multimesh() -> void:
	var stone_tf: Dictionary = {}
	var grate_tf: Dictionary = {}
	var rocks_tf: Dictionary = {}

	for gx in range(-12, 12):
		for gz in range(-12, 12):
			var pos := Vector3((float(gx) + 0.5) * 4.0, 0.0, (float(gz) + 0.5) * 4.0)
			var rot_y := float(absi(gx * 7 + gz * 13) % 4) * (PI * 0.5)
			var tf := Transform3D(Basis(Vector3.UP, rot_y), pos)
			var chunk_key := "%d_%d" % [floori(float(gx + 12) / 6.0), floori(float(gz + 12) / 6.0)]

			var ax := mini(absi(gx), absi(gx + 1))
			var az := mini(absi(gz), absi(gz + 1))
			var is_cardinal := (ax == 0 or az == 0)
			var is_sanctum_ring := ((ax == 3 and az <= 3) or (az == 3 and ax <= 3)) or (ax == 0 and az == 0)
			var is_outer := (absi(gx) >= 7 or absi(gz) >= 7)

			if is_sanctum_ring or (is_cardinal and ((absi(gx) + absi(gz)) % 2 == 0)):
				_chunk_append(grate_tf, chunk_key, tf)
			elif is_outer and (absi(gx * 11 + gz * 5) % 3 == 0):
				_chunk_append(rocks_tf, chunk_key, tf)
			else:
				_chunk_append(stone_tf, chunk_key, tf)

	_build_chunked("FloorStoneMM", _extract_glb_mesh(FLOOR_TILE), stone_tf)
	_build_chunked("FloorGrateMM", _extract_glb_mesh(FLOOR_GRATE), grate_tf)
	_build_chunked("FloorRocksMM", _extract_glb_mesh(FLOOR_ROCKS), rocks_tf)


func _place_torch(pos: Vector3, rot_y: float = 0.0, energy: float = 2.2, omni_range: float = 13.0) -> void:
	var torch := TORCH_PIECE.instantiate() as Node3D
	torch.position = pos
	torch.rotation.y = rot_y
	add_child(torch)

	var light := OmniLight3D.new()
	light.light_color = Color("#ff9d45")
	light.light_energy = energy
	light.omni_range = omni_range
	light.omni_attenuation = 1.25
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	light.distance_fade_length = 10.0
	light.position = Vector3(pos.x, pos.y + 2.35, pos.z)
	add_child(light)
	_torch_lights.append({
		"light": light,
		"base": energy,
		"phase": randf() * TAU,
	})


func _build_walls_and_bastions() -> void:
	var wall_tf: Dictionary = {}
	var arch_tf: Dictionary = {}
	var window_tf: Dictionary = {}
	var banner_tf: Dictionary = {}
	var bastion_tf: Dictionary = {}

	var sides := [
		{"dir": "north", "fixed": -ARENA_HALF_SIZE, "rot": 0.0, "inward": Vector3(0.0, 0.0, 1.0)},
		{"dir": "south", "fixed": ARENA_HALF_SIZE, "rot": PI, "inward": Vector3(0.0, 0.0, -1.0)},
		{"dir": "west", "fixed": -ARENA_HALF_SIZE, "rot": PI * 0.5, "inward": Vector3(1.0, 0.0, 0.0)},
		{"dir": "east", "fixed": ARENA_HALF_SIZE, "rot": -PI * 0.5, "inward": Vector3(-1.0, 0.0, 0.0)},
	]

	for s in sides:
		var dir_name := String(s["dir"])
		var rot_y: float = s["rot"]
		var fixed: float = s["fixed"]
		var inward: Vector3 = s["inward"]
		var is_ns := (dir_name == "north" or dir_name == "south")
		for i in range(-12, 12):
			var coord := (float(i) + 0.5) * 4.0
			var pos := Vector3(coord, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, coord)
			var tf := Transform3D(Basis(Vector3.UP, rot_y), pos)
			var idx_abs := absi(i + 12)
			var seg_key := "%s_%d" % [dir_name, floori(float(i + 12) / 6.0)]
			if idx_abs % 6 == 0:
				_chunk_append(window_tf, seg_key, tf)
			elif idx_abs % 3 == 0:
				_chunk_append(arch_tf, seg_key, tf)
			else:
				_chunk_append(wall_tf, seg_key, tf)

			if idx_abs % 4 == 2:
				var bpos := pos + inward * 0.62 + Vector3(0.0, 0.55, 0.0)
				_chunk_append(banner_tf, seg_key, Transform3D(Basis(Vector3.UP, rot_y), bpos))

		# Mid-wall bastion pillar & cardinal wall gate torch
		var mid_pos := Vector3(0.0, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, 0.0)
		_place_torch(mid_pos + inward * 1.45, rot_y, 2.2, 13.0)
		for bp_off in [-24.0, 24.0]:
			var bpos := Vector3(bp_off, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, bp_off)
			var qk := "%d_%d" % [0 if bpos.x < 0.0 else 1, 0 if bpos.z < 0.0 else 1]
			_chunk_append(bastion_tf, qk, Transform3D(Basis.IDENTITY, bpos))

	# 4 outer corners
	for c in [
		Vector2(-ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(-ARENA_HALF_SIZE, ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, ARENA_HALF_SIZE),
	]:
		var ck := "%d_%d" % [0 if c.x < 0.0 else 1, 0 if c.y < 0.0 else 1]
		_chunk_append(bastion_tf, ck, Transform3D(Basis.IDENTITY, Vector3(c.x, 0.0, c.y)))

	_build_chunked("WallsStandardMM", _extract_glb_mesh(WALL_PIECE), wall_tf)
	_build_chunked("WallsArchedMM", _extract_glb_mesh(WALL_ARCHED), arch_tf)
	_build_chunked("WallsWindowMM", _extract_glb_mesh(WALL_ARCHED_WINDOW), window_tf)
	_build_chunked("WallBannersMM", _extract_glb_mesh(BANNER_PIECE), banner_tf)
	_build_chunked("WallBastionsMM", _extract_glb_mesh(PILLAR_PIECE), bastion_tf)


func _build_colonnades_and_sanctum() -> void:
	# 1. Inner Ritual Sanctum — 4 decorated pillars at (±12, ±12) with torches
	var sanctum_coords := [
		Vector2(-12.0, -12.0),
		Vector2(12.0, -12.0),
		Vector2(-12.0, 12.0),
		Vector2(12.0, 12.0),
	]
	for p in sanctum_coords:
		var pillar := PILLAR_PIECE.instantiate() as Node3D
		pillar.position = Vector3(p.x, 0.0, p.y)
		add_child(pillar)
		_add_cylinder_collider(Vector3(p.x, 2.5, p.y), 1.05, 5.0)
		var toward := Vector2(-p.x, -p.y).normalized()
		_place_torch(Vector3(p.x + toward.x * 1.35, 0.0, p.y + toward.y * 1.35), 0.0, 2.2, 13.0)

	# 2. Cardinal Colonnades — 8 columns at (±12, ±28) and (±28, ±12) with torches
	var col_coords := [
		Vector2(-12.0, -28.0),
		Vector2(12.0, -28.0),
		Vector2(-12.0, 28.0),
		Vector2(12.0, 28.0),
		Vector2(-28.0, -12.0),
		Vector2(28.0, -12.0),
		Vector2(-28.0, 12.0),
		Vector2(28.0, 12.0),
	]
	for c in col_coords:
		var col := COLUMN_PIECE.instantiate() as Node3D
		col.position = Vector3(c.x, 0.0, c.y)
		add_child(col)
		_add_cylinder_collider(Vector3(c.x, 2.5, c.y), 0.95, 5.0)
		var toward := Vector2(-c.x, -c.y).normalized()
		_place_torch(Vector3(c.x + toward.x * 1.25, 0.0, c.y + toward.y * 1.25), 0.0, 2.2, 13.0)

	# 3. Outer Bastion Pillars — 4 decorated pillars at (±28, ±28)
	var outer_bastions := [
		Vector2(-28.0, -28.0),
		Vector2(28.0, -28.0),
		Vector2(-28.0, 28.0),
		Vector2(28.0, 28.0),
	]
	for b in outer_bastions:
		var bp := PILLAR_PIECE.instantiate() as Node3D
		bp.position = Vector3(b.x, 0.0, b.y)
		add_child(bp)
		_add_cylinder_collider(Vector3(b.x, 2.5, b.y), 1.05, 5.0)


func _build_tactical_clusters() -> void:
	var clusters: Array[Vector2] = [
		Vector2(-20.0, -20.0),
		Vector2(20.0, -20.0),
		Vector2(-20.0, 20.0),
		Vector2(20.0, 20.0),
		Vector2(-36.0, -22.0),
		Vector2(36.0, -22.0),
		Vector2(-36.0, 22.0),
		Vector2(36.0, 22.0),
		Vector2(-22.0, -36.0),
		Vector2(22.0, -36.0),
		Vector2(-22.0, 36.0),
		Vector2(22.0, 36.0),
	]
	for i in range(clusters.size()):
		var cl: Vector2 = clusters[i]
		var rot := float(i) * 0.785
		var crate := CRATES_PIECE.instantiate() as Node3D
		crate.position = Vector3(cl.x, 0.0, cl.y)
		crate.rotation.y = rot
		add_child(crate)
		_add_box_collider(Vector3(cl.x, 1.1, cl.y), Vector3(2.1, 2.2, 2.1), rot)

		var off := Vector2(2.1, 0.9).rotated(rot)
		var barrel := BARREL_PIECE.instantiate() as Node3D
		barrel.position = Vector3(cl.x + off.x, 0.0, cl.y + off.y)
		barrel.rotation.y = float(i) * 1.1
		add_child(barrel)
		_add_cylinder_collider(Vector3(cl.x + off.x, 1.0, cl.y + off.y), 0.75, 2.0)


func _build_physics_colliders() -> void:
	# Invisible physics-only StaticBody3D colliders (Layer 1 = Arena)
	var body := StaticBody3D.new()
	body.name = "ArenaColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	# Floor slab top surface at Y = 0
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(104.0, 1.0, 104.0)
	var floor_col := CollisionShape3D.new()
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(floor_col)

	var wall_defs := [
		[Vector3(0.0, 3.0, -47.5), Vector3(98.0, 6.0, 1.2)],
		[Vector3(0.0, 3.0, 47.5), Vector3(98.0, 6.0, 1.2)],
		[Vector3(-47.5, 3.0, 0.0), Vector3(1.2, 6.0, 98.0)],
		[Vector3(47.5, 3.0, 0.0), Vector3(1.2, 6.0, 98.0)],
	]
	for wd in wall_defs:
		var shape := BoxShape3D.new()
		shape.size = wd[1]
		var col := CollisionShape3D.new()
		col.shape = shape
		col.position = wd[0]
		body.add_child(col)


func _add_cylinder_collider(pos: Vector3, radius: float, height: float) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _add_box_collider(pos: Vector3, size: Vector3, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.rotation.y = rot_y
	var shape := BoxShape3D.new()
	shape.size = size
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _build_ambient_embers() -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 120
	particles.lifetime = 5.5
	particles.preprocess = 3.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(42.0, 0.6, 42.0)
	particles.position = Vector3(0.0, 0.6, 0.0)
	particles.gravity = Vector3(0.0, 0.25, 0.0)
	particles.initial_velocity_min = 0.2
	particles.initial_velocity_max = 0.7
	particles.direction = Vector3.UP
	particles.spread = 22.0
	particles.scale_amount_min = 0.6
	particles.scale_amount_max = 1.35

	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.55, 0.8))
	grad.set_color(1, Color(1.0, 0.55, 0.2, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 32
	tex.height = 32

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = tex
	mat.no_depth_test = false

	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	quad.material = mat
	particles.mesh = quad
	add_child(particles)

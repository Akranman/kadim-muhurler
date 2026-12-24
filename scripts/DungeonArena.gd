class_name DungeonArena
extends Node3D

const ARENA_HALF_SIZE := 18.0

const FLOOR_TILE := preload("res://models/dungeon/floor_tile_large.gltf.glb")
const FLOOR_GRATE := preload("res://models/dungeon/floor_tile_big_grate.gltf.glb")
const WALL_PIECE := preload("res://models/dungeon/wall.gltf.glb")
const PILLAR_PIECE := preload("res://models/dungeon/pillar_decorated.gltf.glb")
const TORCH_PIECE := preload("res://models/dungeon/torch_lit.gltf.glb")
const BARREL_PIECE := preload("res://models/dungeon/barrel_large.gltf.glb")
const BANNER_PIECE := preload("res://models/dungeon/banner_red.gltf.glb")

var spawn_points: Array[Vector3] = [
	Vector3(0.0, 0.0, -14.2),
	Vector3(0.0, 0.0, 14.2),
	Vector3(-14.2, 0.0, 0.0),
	Vector3(14.2, 0.0, 0.0),
	Vector3(-13.0, 0.0, -13.0),
	Vector3(13.0, 0.0, -13.0),
	Vector3(-13.0, 0.0, 13.0),
	Vector3(13.0, 0.0, 13.0),
]

var _torch_lights: Array[Dictionary] = []
var _time := 0.0


func _ready() -> void:
	_build_environment_and_lights()
	_build_floor()
	_build_walls_and_decor()
	_build_inner_pillars()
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
	env.ambient_light_color = Color("#6a738a")
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.fog_enabled = true
	env.fog_light_color = Color("#100e0d")
	env.fog_density = 0.022

	var world_env := WorldEnvironment.new()
	world_env.environment = env
	add_child(world_env)

	var moon := DirectionalLight3D.new()
	moon.light_color = Color("#c3d2f2")
	moon.light_energy = 1.15
	moon.shadow_enabled = true
	moon.rotation_degrees = Vector3(-52.0, 32.0, 0.0)
	add_child(moon)

	var warm_fill := DirectionalLight3D.new()
	warm_fill.light_color = Color("#f2a65a")
	warm_fill.light_energy = 0.36
	warm_fill.rotation_degrees = Vector3(-28.0, -145.0, 0.0)
	add_child(warm_fill)


func _build_floor() -> void:
	for gx in range(-4, 5):
		for gz in range(-4, 5):
			var is_grate := (
				(absi(gx) == 2 and gz == 0)
				or (absi(gz) == 2 and gx == 0)
				or (gx == 0 and gz == 0)
				or (absi(gx) == 3 and absi(gz) == 3)
			)
			var scene := FLOOR_GRATE if is_grate else FLOOR_TILE
			var tile := scene.instantiate() as Node3D
			tile.position = Vector3(gx * 4.0, 0.0, gz * 4.0)
			tile.rotation.y = float(absi(gx * 7 + gz * 13) % 4) * (PI * 0.5)
			add_child(tile)


func _place_wall(x: float, z: float, rot_y: float, idx: int) -> void:
	var wall := WALL_PIECE.instantiate() as Node3D
	wall.position = Vector3(x, 0.0, z)
	wall.rotation.y = rot_y
	add_child(wall)

	var inward := Vector3(0.0, 0.0, 1.0).rotated(Vector3.UP, rot_y)

	if absi(idx) % 2 == 1:
		var banner := BANNER_PIECE.instantiate() as Node3D
		banner.position = Vector3(x + inward.x * 0.58, 0.55, z + inward.z * 0.58)
		banner.rotation.y = rot_y
		add_child(banner)

	if absi(idx) == 2 or idx == 0:
		var torch := TORCH_PIECE.instantiate() as Node3D
		torch.position = Vector3(x + inward.x * 1.15, 0.0, z + inward.z * 1.15)
		torch.rotation.y = rot_y
		add_child(torch)

		var light := OmniLight3D.new()
		light.light_color = Color("#ff9b42")
		light.light_energy = 2.8
		light.omni_range = 15.0
		light.omni_attenuation = 1.4
		light.position = Vector3(x + inward.x * 1.35, 2.35, z + inward.z * 1.35)
		add_child(light)
		_torch_lights.append({
			"light": light,
			"base": 2.8,
			"phase": randf() * TAU,
		})


func _build_walls_and_decor() -> void:
	for i in range(-4, 5):
		_place_wall(i * 4.0, -ARENA_HALF_SIZE, 0.0, i)
		_place_wall(i * 4.0, ARENA_HALF_SIZE, PI, i)
		_place_wall(-ARENA_HALF_SIZE, i * 4.0, PI * 0.5, i)
		_place_wall(ARENA_HALF_SIZE, i * 4.0, -PI * 0.5, i)

	var corners := [
		Vector2(-ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(-ARENA_HALF_SIZE, ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, ARENA_HALF_SIZE),
	]
	for c in corners:
		var pillar := PILLAR_PIECE.instantiate() as Node3D
		pillar.position = Vector3(c.x, 0.0, c.y)
		add_child(pillar)

	var barrels := [
		Vector2(-15.3, -15.0),
		Vector2(-14.1, -15.6),
		Vector2(15.2, -15.1),
		Vector2(15.1, 15.0),
		Vector2(-15.4, 14.8),
		Vector2(-16.1, 13.7),
	]
	for i in range(barrels.size()):
		var b: Vector2 = barrels[i]
		var barrel := BARREL_PIECE.instantiate() as Node3D
		barrel.position = Vector3(b.x, 0.0, b.y)
		barrel.rotation.y = float(i) * 1.1
		add_child(barrel)
		_add_cylinder_collider(Vector3(b.x, 1.0, b.y), 0.72, 2.0)


func _build_inner_pillars() -> void:
	var coords := [
		Vector2(-8.0, -8.0),
		Vector2(8.0, -8.0),
		Vector2(-8.0, 8.0),
		Vector2(8.0, 8.0),
	]
	for p in coords:
		var pillar := PILLAR_PIECE.instantiate() as Node3D
		pillar.position = Vector3(p.x, 0.0, p.y)
		add_child(pillar)
		_add_cylinder_collider(Vector3(p.x, 2.0, p.y), 1.05, 4.0)

		var toward := Vector2(-p.x, -p.y).normalized()
		var torch := TORCH_PIECE.instantiate() as Node3D
		torch.position = Vector3(p.x + toward.x * 1.25, 0.0, p.y + toward.y * 1.25)
		add_child(torch)

		var light := OmniLight3D.new()
		light.light_color = Color("#ffa44c")
		light.light_energy = 2.4
		light.omni_range = 12.5
		light.omni_attenuation = 1.4
		light.position = Vector3(p.x + toward.x * 1.45, 2.25, p.y + toward.y * 1.45)
		add_child(light)
		_torch_lights.append({
			"light": light,
			"base": 2.4,
			"phase": randf() * TAU,
		})


func _build_physics_colliders() -> void:
	# Invisible physics-only StaticBody3D colliders (zero primitive meshes)
	var body := StaticBody3D.new()
	body.name = "ArenaColliders"
	add_child(body)

	# Floor slab top surface at Y = 0
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(40.0, 1.0, 40.0)
	var floor_col := CollisionShape3D.new()
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(floor_col)

	var wall_defs := [
		[Vector3(0.0, 2.5, -17.6), Vector3(38.0, 5.0, 1.0)],
		[Vector3(0.0, 2.5, 17.6), Vector3(38.0, 5.0, 1.0)],
		[Vector3(-17.6, 2.5, 0.0), Vector3(1.0, 5.0, 38.0)],
		[Vector3(17.6, 2.5, 0.0), Vector3(1.0, 5.0, 38.0)],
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
	body.position = pos
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	var col := CollisionShape3D.new()
	col.shape = shape
	body.add_child(col)
	add_child(body)


func _build_ambient_embers() -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 110
	particles.lifetime = 5.5
	particles.preprocess = 3.0
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(16.0, 0.4, 16.0)
	particles.position = Vector3(0.0, 0.5, 0.0)
	particles.gravity = Vector3(0.0, 0.25, 0.0)
	particles.initial_velocity_min = 0.2
	particles.initial_velocity_max = 0.7
	particles.direction = Vector3.UP
	particles.spread = 22.0
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.25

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
	quad.size = Vector2(0.14, 0.14)
	quad.material = mat
	particles.mesh = quad
	add_child(particles)

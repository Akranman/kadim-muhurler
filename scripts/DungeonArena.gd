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
const WALL_OPEN_ARCH := preload("res://models/dungeon/wall_archedwindow_open.gltf.glb")
const WALL_DOORWAY := preload("res://models/dungeon/wall_doorway.glb")
const PILLAR_PIECE := preload("res://models/dungeon/pillar_decorated.gltf.glb")
const PILLAR_SLEEK := preload("res://models/dungeon/pillar.gltf.glb")
const COLUMN_PIECE := preload("res://models/dungeon/column.gltf.glb")
const TORCH_PIECE := preload("res://models/dungeon/torch_lit.gltf.glb")
const CANDLE_TRIPLE := preload("res://models/dungeon/candle_triple.gltf.glb")
const BARREL_PIECE := preload("res://models/dungeon/barrel_large.gltf.glb")
const CRATES_PIECE := preload("res://models/dungeon/crates_stacked.gltf.glb")
const BANNER_BLUE := preload("res://models/dungeon/banner_patternB_blue.gltf.glb")
const CRYSTAL_SANCTUM := preload("res://models/dungeon/crystal_sanctum.glb")

const SHADER_SKY := preload("res://shaders/astral_sky.gdshader")
const SHADER_STONE := preload("res://shaders/astral_sanctuary_stone.gdshader")
const SHADER_CRYSTAL := preload("res://shaders/sanctum_crystal.gdshader")
const SHADER_MANDALA := preload("res://shaders/mandala_window.gdshader")
const SHADER_GODRAY := preload("res://shaders/godray_shaft.gdshader")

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

var sanctum_crystals: Array[Node3D] = []
var current_quality := "medium"
var _crystal_base_y: Array[float] = []
var _crystal_rings: Array[Node3D] = []
var _crystal_embers: Array[GPUParticles3D] = []
var _godray_meshes: Array[MeshInstance3D] = []
var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D
var _starlight_motes: GPUParticles3D
var _stone_mat_cache: Dictionary = {}
var _torch_lights: Array[Dictionary] = [] # Holds ONLY the 4 crystal OmniLight3Ds in v0.4.0
var _torch_transforms: Array[Transform3D] = []
var _shared_ember_pmat: ParticleProcessMaterial
var _shared_ember_quad: QuadMesh
var _shared_torch_glow_mat: StandardMaterial3D
var _time := 0.0
var _glow_tex: GradientTexture2D


func _ready() -> void:
	_glow_tex = _create_soft_glow_tex()
	_build_environment_and_lights()
	_build_floor_multimesh()
	_build_walls_and_bastions()
	_build_grand_arches()
	_build_colonnades_and_sanctum()
	_build_tactical_clusters()
	_build_torches_multimesh()
	_build_physics_colliders()
	_build_starlight_motes()


func _process(delta: float) -> void:
	_time += delta
	for entry in _torch_lights:
		var light: OmniLight3D = entry["light"]
		var phase: float = entry["phase"]
		var base: float = entry["base"]
		var flicker := sin(_time * 6.5 + phase) * 0.10 + sin(_time * 14.0 + phase * 1.7) * 0.05
		light.light_energy = base * (1.0 + flicker)

	for i in range(sanctum_crystals.size()):
		var c := sanctum_crystals[i]
		if is_instance_valid(c):
			c.position.y = _crystal_base_y[i] + sin(_time * 2.1 + float(i) * 1.57) * 0.22
			c.rotation.y += delta * 0.65

	for i in range(_crystal_rings.size()):
		var r := _crystal_rings[i]
		if is_instance_valid(r):
			var spd := 0.95 if (i % 2 == 0) else -1.25
			r.rotation.y += delta * spd
			r.rotation.z += delta * (spd * 0.35)


func _create_soft_glow_tex() -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_offset(0, 0.0)
	grad.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	grad.add_point(0.35, Color(1.0, 1.0, 1.0, 0.65))
	grad.set_offset(grad.get_point_count() - 1, 1.0)
	grad.set_color(grad.get_point_count() - 1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.gradient = grad
	tex.width = 64
	tex.height = 64
	return tex


func _find_first_mesh_instance(node: Node) -> MeshInstance3D:
	if node is MeshInstance3D:
		return node as MeshInstance3D
	for child in node.get_children():
		var res := _find_first_mesh_instance(child)
		if res != null:
			return res
	return null


func _extract_glb_mesh_and_tex(scene: PackedScene) -> Dictionary:
	var inst := scene.instantiate()
	var mi := _find_first_mesh_instance(inst)
	var mesh: Mesh = mi.mesh if mi != null else null
	var tex: Texture2D = null
	if mi != null:
		var mat := mi.get_active_material(0)
		if mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null:
			tex = (mat as StandardMaterial3D).albedo_texture
		elif mesh != null and mesh.get_surface_count() > 0:
			var smat := mesh.surface_get_material(0)
			if smat is StandardMaterial3D:
				tex = (smat as StandardMaterial3D).albedo_texture
	inst.free()
	return {"mesh": mesh, "tex": tex}


func _make_stone_material(tex: Texture2D, is_floor: bool, has_gold_trim: bool, band_min: float = 3.25, band_max: float = 3.78, tint: Color = Color(0.34, 0.40, 0.56)) -> ShaderMaterial:
	var tex_id := str(tex.get_instance_id()) if tex != null else "none"
	var cache_key := "%s_%d_%d_%.2f_%.2f_%s" % [tex_id, 1 if is_floor else 0, 1 if has_gold_trim else 0, band_min, band_max, tint.to_html(false)]
	if _stone_mat_cache.has(cache_key):
		return _stone_mat_cache[cache_key] as ShaderMaterial
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_STONE
	if tex != null:
		mat.set_shader_parameter("albedo_tex", tex)
	mat.set_shader_parameter("is_floor", 1.0 if is_floor else 0.0)
	mat.set_shader_parameter("has_gold_trim", 1.0 if has_gold_trim else 0.0)
	mat.set_shader_parameter("gold_band_min_y", band_min)
	mat.set_shader_parameter("gold_band_max_y", band_max)
	mat.set_shader_parameter("stone_tint", tint)
	_stone_mat_cache[cache_key] = mat
	return mat


func _apply_shader_recursive(node: Node, mat: Material, cast_shadows: bool = true) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_shader_recursive(child, mat, cast_shadows)


func _style_glb_as_stone(inst: Node, is_floor: bool, has_gold_trim: bool, band_min: float = 3.25, band_max: float = 3.78, tint: Color = Color(0.34, 0.40, 0.56)) -> void:
	if inst is MeshInstance3D:
		var mi := inst as MeshInstance3D
		var tex: Texture2D = null
		var src := mi.get_active_material(0)
		if src is StandardMaterial3D:
			tex = (src as StandardMaterial3D).albedo_texture
		mi.material_override = _make_stone_material(tex, is_floor, has_gold_trim, band_min, band_max, tint)
	for child in inst.get_children():
		_style_glb_as_stone(child, is_floor, has_gold_trim, band_min, band_max, tint)


func _build_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D], mat: Material = null, cast_shadow: bool = true) -> void:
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
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if mat != null:
		mmi.material_override = mat
	add_child(mmi)


func _build_environment_and_lights() -> void:
	var env := Environment.new()
	var sky_mat := ShaderMaterial.new()
	sky_mat.shader = SHADER_SKY
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#546a9c")
	env.ambient_light_energy = 0.62
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.tonemap_white = 6.0
	env.adjustment_enabled = false

	# Ultra-fast GL Compatibility glow (disabled on "low" preset)
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.88
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.18
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	_world_env = WorldEnvironment.new()
	_world_env.name = "SanctuaryWorldEnv"
	_world_env.environment = env
	add_child(_world_env)

	# Single DirectionalLight3D for entire arena (0 second directional light, 0 spotlights, 0 volumetric fog)
	_moon_light = DirectionalLight3D.new()
	_moon_light.light_color = Color("#9cc0ff")
	_moon_light.light_energy = 1.05
	_moon_light.shadow_enabled = true
	_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_moon_light.directional_shadow_max_distance = 45.0
	_moon_light.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	add_child(_moon_light)

	# 4 fake volumetric god-ray shafts (unshaded QuadMesh, ~0.04ms total instead of 3D volumetric fog!)
	var ray_mat := ShaderMaterial.new()
	ray_mat.shader = SHADER_GODRAY
	ray_mat.set_shader_parameter("beam_color", Color("#76a4ff"))
	ray_mat.set_shader_parameter("intensity", 0.24)
	var ray_quad := QuadMesh.new()
	ray_quad.size = Vector2(11.0, 34.0)
	ray_quad.material = ray_mat

	var ray_defs := [
		[Vector3(-12.0, 14.0, -24.0), Vector3(-18.0, 0.0, 24.0)],
		[Vector3(10.0, 15.0, -26.0), Vector3(-14.0, 0.0, 22.0)],
		[Vector3(-2.0, 16.0, -14.0), Vector3(-16.0, 0.0, 26.0)],
		[Vector3(20.0, 14.0, -10.0), Vector3(-20.0, 0.0, 22.0)],
	]
	for rd in ray_defs:
		var mi := MeshInstance3D.new()
		mi.mesh = ray_quad
		mi.position = rd[0]
		mi.rotation_degrees = rd[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_godray_meshes.append(mi)


func _chunk_append(store: Dictionary, key: String, tf: Transform3D) -> void:
	if not store.has(key):
		var arr: Array[Transform3D] = []
		store[key] = arr
	(store[key] as Array).append(tf)


func _build_chunked(prefix: String, mesh: Mesh, store: Dictionary, mat: Material = null, cast_shadow: bool = true) -> void:
	for key in store.keys():
		var arr: Array[Transform3D] = []
		for t in store[key]:
			arr.append(t)
		_build_multimesh("%s_%s" % [prefix, key], mesh, arr, mat, cast_shadow)


func _build_floor_multimesh() -> void:
	# 4x fewer floor triangles: 12x12 tiles at 8m spacing (scaled 2x) instead of 24x24!
	var stone_tf: Dictionary = {}
	var grate_tf: Dictionary = {}
	var rocks_tf: Dictionary = {}

	for gx in range(-6, 6):
		for gz in range(-6, 6):
			var pos := Vector3((float(gx) + 0.5) * 8.0, 0.0, (float(gz) + 0.5) * 8.0)
			var rot_y := float(absi(gx * 7 + gz * 13) % 4) * (PI * 0.5)
			var tf := Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3(2.0, 1.0, 2.0)), pos)
			var chunk_key := "%d_%d" % [floori(float(gx + 6) / 6.0), floori(float(gz + 6) / 6.0)]

			var dist := Vector2(pos.x, pos.z).length()
			var is_outer := (absi(gx) >= 4 or absi(gz) >= 4)

			if dist > 18.0 and is_outer and (absi(gx * 11 + gz * 5) % 4 == 0):
				_chunk_append(rocks_tf, chunk_key, tf)
			elif dist > 20.0 and (absi(gx) == 2 or absi(gz) == 2) and ((absi(gx) + absi(gz)) % 2 == 0):
				_chunk_append(grate_tf, chunk_key, tf)
			else:
				_chunk_append(stone_tf, chunk_key, tf)

	var d_stone := _extract_glb_mesh_and_tex(FLOOR_TILE)
	var d_grate := _extract_glb_mesh_and_tex(FLOOR_GRATE)
	var d_rocks := _extract_glb_mesh_and_tex(FLOOR_ROCKS)

	_build_chunked("FloorStoneMM", d_stone["mesh"], stone_tf, _make_stone_material(d_stone["tex"], true, false), false)
	_build_chunked("FloorGrateMM", d_grate["mesh"], grate_tf, _make_stone_material(d_grate["tex"], true, false), false)
	_build_chunked("FloorRocksMM", d_rocks["mesh"], rocks_tf, _make_stone_material(d_rocks["tex"], true, false), false)


func _queue_torch(pos: Vector3, rot_y: float = 0.0) -> void:
	_torch_transforms.append(Transform3D(Basis(Vector3.UP, rot_y), pos))


func _build_torches_multimesh() -> void:
	# 1 batched MultiMesh draw call for all 12 torches + zero real-time torch OmniLights (sprite flame glow instead)
	var d_torch := _extract_glb_mesh_and_tex(TORCH_PIECE)
	_build_multimesh("TorchesMM", d_torch["mesh"], _torch_transforms, null, false)

	_shared_torch_glow_mat = StandardMaterial3D.new()
	_shared_torch_glow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shared_torch_glow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shared_torch_glow_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_shared_torch_glow_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_shared_torch_glow_mat.albedo_texture = _glow_tex
	_shared_torch_glow_mat.albedo_color = Color(1.0, 0.64, 0.22, 0.85)
	_shared_torch_glow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	for tf in _torch_transforms:
		var sp := Sprite3D.new()
		sp.texture = _glow_tex
		sp.pixel_size = 0.014
		sp.position = tf.origin + Vector3(0.0, 2.38, 0.0)
		sp.material_override = _shared_torch_glow_mat
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sp)


func _build_walls_and_bastions() -> void:
	# 2x fewer wall segments: 12 segments per side at 8m spacing (scaled 2x wide)
	var wall_tf: Array[Transform3D] = []
	var arch_tf: Array[Transform3D] = []
	var window_tf: Array[Transform3D] = []
	var banner_tf: Array[Transform3D] = []
	var bastion_tf: Array[Transform3D] = []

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
		for i in range(-6, 6):
			var coord := (float(i) + 0.5) * 8.0
			if absf(coord) < 5.0:
				continue
			var pos := Vector3(coord, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, coord)
			var wall_basis := Basis(Vector3.UP, rot_y).scaled(Vector3(2.0, 1.65, 1.2))
			var tf := Transform3D(wall_basis, pos)
			var idx_abs := absi(i + 6)
			if idx_abs % 2 == 0:
				arch_tf.append(tf)
			elif idx_abs % 3 == 0:
				window_tf.append(tf)
			else:
				wall_tf.append(tf)

			if idx_abs % 2 == 1:
				var bpos := pos + inward * 0.72 + Vector3(0.0, 1.35, 0.0)
				banner_tf.append(Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * 1.25), bpos))

		var mid_pos := Vector3(0.0, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, 0.0)
		_queue_torch(mid_pos + inward * 2.2, rot_y)
		for bp_off in [-24.0, 24.0]:
			var bpos := Vector3(bp_off, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, bp_off)
			bastion_tf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.3, 1.85, 1.3)), bpos))

	for c in [
		Vector2(-ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(-ARENA_HALF_SIZE, ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, ARENA_HALF_SIZE),
	]:
		bastion_tf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.5, 2.05, 1.5)), Vector3(c.x, 0.0, c.y)))

	var d_wall := _extract_glb_mesh_and_tex(WALL_PIECE)
	var d_arch := _extract_glb_mesh_and_tex(WALL_ARCHED)
	var d_win := _extract_glb_mesh_and_tex(WALL_ARCHED_WINDOW)
	var d_ban := _extract_glb_mesh_and_tex(BANNER_BLUE)
	var d_bas := _extract_glb_mesh_and_tex(PILLAR_PIECE)

	_build_multimesh("WallsStandardMM", d_wall["mesh"], wall_tf, _make_stone_material(d_wall["tex"], false, true, 3.4, 3.9), true)
	_build_multimesh("WallsArchedMM", d_arch["mesh"], arch_tf, _make_stone_material(d_arch["tex"], false, true, 3.4, 3.9), true)
	_build_multimesh("WallsWindowMM", d_win["mesh"], window_tf, _make_stone_material(d_win["tex"], false, true, 3.4, 3.9), true)
	_build_multimesh("WallBannersMM", d_ban["mesh"], banner_tf, null, false)
	_build_multimesh("WallBastionsMM", d_bas["mesh"], bastion_tf, _make_stone_material(d_bas["tex"], false, true, 3.3, 3.85), true)


func _create_mandala_quad(size: float, mode: int, primary: Color, accent: Color, spin: float, boost: float) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var mat := ShaderMaterial.new()
	mat.shader = SHADER_MANDALA
	mat.set_shader_parameter("mode", mode)
	mat.set_shader_parameter("primary_color", primary)
	mat.set_shader_parameter("accent_color", accent)
	mat.set_shader_parameter("spin_speed", spin)
	mat.set_shader_parameter("emission_boost", boost)
	quad.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _build_grand_arches() -> void:
	var configs := [
		{"pos": Vector3(0.0, 0.0, -46.8), "rot": 0.0, "has_mandala": true},
		{"pos": Vector3(0.0, 0.0, 46.8), "rot": PI, "has_mandala": true},
		{"pos": Vector3(-46.8, 0.0, 0.0), "rot": PI * 0.5, "has_mandala": false},
		{"pos": Vector3(46.8, 0.0, 0.0), "rot": -PI * 0.5, "has_mandala": false},
	]
	for cfg in configs:
		var root_arch := Node3D.new()
		root_arch.position = cfg["pos"]
		root_arch.rotation.y = cfg["rot"]
		add_child(root_arch)

		var arch := WALL_OPEN_ARCH.instantiate() as Node3D
		arch.scale = Vector3(3.2, 2.8, 2.0)
		_style_glb_as_stone(arch, false, true, 3.25, 3.85, Color(0.32, 0.38, 0.54))
		root_arch.add_child(arch)

		for sx in [-5.6, 5.6]:
			var pil := PILLAR_SLEEK.instantiate() as Node3D
			pil.position = Vector3(sx, 0.0, 0.25)
			pil.scale = Vector3(1.85, 2.95, 1.85)
			_style_glb_as_stone(pil, false, true, 3.3, 3.82, Color(0.32, 0.38, 0.54))
			root_arch.add_child(pil)

		if bool(cfg["has_mandala"]):
			var mandala := _create_mandala_quad(6.4, 0, Color("#bfd2ff"), Color("#f2c86b"), 0.16, 1.25)
			mandala.position = Vector3(0.0, 6.2, 0.35)
			root_arch.add_child(mandala)

			var doorway := WALL_DOORWAY.instantiate() as Node3D
			doorway.position = Vector3(-1.45, 0.0, -0.45)
			doorway.scale = Vector3(1.8, 1.8, 1.8)
			_style_glb_as_stone(doorway, false, true, 2.2, 2.65, Color(0.26, 0.32, 0.46))
			root_arch.add_child(doorway)


func _ensure_shared_ember_assets() -> void:
	if _shared_ember_pmat != null:
		return
	_shared_ember_pmat = ParticleProcessMaterial.new()
	_shared_ember_pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	_shared_ember_pmat.emission_sphere_radius = 0.72
	_shared_ember_pmat.direction = Vector3.UP
	_shared_ember_pmat.spread = 32.0
	_shared_ember_pmat.initial_velocity_min = 0.4
	_shared_ember_pmat.initial_velocity_max = 1.4
	_shared_ember_pmat.gravity = Vector3(0.0, 0.35, 0.0)
	_shared_ember_pmat.scale_min = 0.55
	_shared_ember_pmat.scale_max = 1.25
	_shared_ember_pmat.color = Color(1.0, 0.76, 0.28, 0.9)

	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_texture = _glow_tex
	emat.albedo_color = Color(1.0, 0.72, 0.25, 0.95)
	emat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shared_ember_quad = QuadMesh.new()
	_shared_ember_quad.size = Vector2(0.14, 0.14)
	_shared_ember_quad.material = emat


func _spawn_sanctum_crystal_visual(pos: Vector3, cmat: ShaderMaterial) -> void:
	var base_y := 2.45
	var crystal_holder := Node3D.new()
	crystal_holder.position = Vector3(pos.x, base_y, pos.z)
	add_child(crystal_holder)

	var crys := CRYSTAL_SANCTUM.instantiate() as Node3D
	crys.scale = Vector3(2.8, 3.3, 2.8)
	_apply_shader_recursive(crys, cmat, false)
	crystal_holder.add_child(crys)
	sanctum_crystals.append(crystal_holder)
	_crystal_base_y.append(base_y)

	var ring_a := _create_mandala_quad(2.85, 1, Color("#eef5ff"), Color("#ffd278"), 0.0, 1.35)
	ring_a.rotation_degrees = Vector3(68.0, 0.0, 22.0)
	crystal_holder.add_child(ring_a)
	_crystal_rings.append(ring_a)

	var ring_b := _create_mandala_quad(2.45, 1, Color("#dbeaff"), Color("#ffbe5c"), 0.0, 1.15)
	ring_b.rotation_degrees = Vector3(-52.0, 60.0, -18.0)
	crystal_holder.add_child(ring_b)
	_crystal_rings.append(ring_b)

	# ONLY 4 OmniLights in entire scene (shadowless, short range, distance fade)
	var clight := OmniLight3D.new()
	clight.light_color = Color("#ff9d3b")
	clight.light_energy = 2.4
	clight.omni_range = 18.0
	clight.omni_attenuation = 1.25
	clight.shadow_enabled = false
	clight.distance_fade_enabled = true
	clight.distance_fade_begin = 28.0
	clight.distance_fade_length = 10.0
	clight.position = Vector3(pos.x, base_y + 1.0, pos.z)
	add_child(clight)
	_torch_lights.append({
		"light": clight,
		"base": 2.4,
		"phase": randf() * TAU,
	})

	_ensure_shared_ember_assets()
	var embers := GPUParticles3D.new()
	embers.amount = 18
	embers.lifetime = 2.1
	embers.position = Vector3(pos.x, base_y + 0.4, pos.z)
	embers.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	embers.process_material = _shared_ember_pmat
	embers.draw_pass_1 = _shared_ember_quad
	add_child(embers)
	_crystal_embers.append(embers)


func _build_colonnades_and_sanctum() -> void:
	# Batch pedestals, candles, sleek colonnades, framing arches, and outer bastion pillars into MultiMeshes!
	var ped_tf: Array[Transform3D] = []
	var candle_tf: Array[Transform3D] = []
	var cmat := ShaderMaterial.new()
	cmat.shader = SHADER_CRYSTAL

	for p in [
		Vector2(-12.0, -12.0),
		Vector2(12.0, -12.0),
		Vector2(-12.0, 12.0),
		Vector2(12.0, 12.0),
	]:
		ped_tf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.65, 1.0, 1.65)), Vector3(p.x, 0.0, p.y)))
		candle_tf.append(Transform3D(Basis.IDENTITY, Vector3(p.x + 0.55, 0.0, p.y + 0.4)))
		_add_cylinder_collider(Vector3(p.x, 1.2, p.y), 0.72, 2.4)
		_spawn_sanctum_crystal_visual(Vector3(p.x, 0.0, p.y), cmat)

	var d_col := _extract_glb_mesh_and_tex(COLUMN_PIECE)
	var d_can := _extract_glb_mesh_and_tex(CANDLE_TRIPLE)
	_build_multimesh("PedestalsMM", d_col["mesh"], ped_tf, _make_stone_material(d_col["tex"], false, true, 1.15, 1.38, Color(0.32, 0.38, 0.56)), true)
	_build_multimesh("CandlesMM", d_can["mesh"], candle_tf, null, false)

	var sleek_tf: Array[Transform3D] = []
	for c in [
		Vector2(-12.0, -28.0),
		Vector2(12.0, -28.0),
		Vector2(-12.0, 28.0),
		Vector2(12.0, 28.0),
		Vector2(-28.0, -12.0),
		Vector2(28.0, -12.0),
		Vector2(-28.0, 12.0),
		Vector2(28.0, 12.0),
	]:
		sleek_tf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.55, 2.45, 1.55)), Vector3(c.x, 0.0, c.y)))
		_add_cylinder_collider(Vector3(c.x, 4.5, c.y), 1.0, 9.0)
		var toward := Vector2(-c.x, -c.y).normalized()
		_queue_torch(Vector3(c.x + toward.x * 1.45, 0.0, c.y + toward.y * 1.45), 0.0)

	var d_pil := _extract_glb_mesh_and_tex(PILLAR_SLEEK)
	_build_multimesh("ColonnadesMM", d_pil["mesh"], sleek_tf, _make_stone_material(d_pil["tex"], false, true, 3.3, 3.82, Color(0.32, 0.38, 0.56)), true)

	var arch_tf: Array[Transform3D] = []
	for fa in [
		[Vector3(-28.0, 4.2, -20.0), PI * 0.5],
		[Vector3(28.0, 4.2, -20.0), -PI * 0.5],
		[Vector3(-28.0, 4.2, 20.0), PI * 0.5],
		[Vector3(28.0, 4.2, 20.0), -PI * 0.5],
		[Vector3(-20.0, 4.2, -28.0), 0.0],
		[Vector3(20.0, 4.2, -28.0), 0.0],
	]:
		arch_tf.append(Transform3D(Basis(Vector3.UP, fa[1]).scaled(Vector3(2.8, 1.45, 1.35)), fa[0]))

	var d_oa := _extract_glb_mesh_and_tex(WALL_OPEN_ARCH)
	_build_multimesh("FramingArchesMM", d_oa["mesh"], arch_tf, _make_stone_material(d_oa["tex"], false, true, 3.2, 3.85, Color(0.28, 0.34, 0.50)), true)

	var outer_tf: Array[Transform3D] = []
	for b in [
		Vector2(-28.0, -28.0),
		Vector2(28.0, -28.0),
		Vector2(-28.0, 28.0),
		Vector2(28.0, 28.0),
	]:
		outer_tf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.35, 2.15, 1.35)), Vector3(b.x, 0.0, b.y)))
		_add_cylinder_collider(Vector3(b.x, 4.0, b.y), 1.2, 8.0)

	var d_bp := _extract_glb_mesh_and_tex(PILLAR_PIECE)
	_build_multimesh("OuterBastionsMM", d_bp["mesh"], outer_tf, _make_stone_material(d_bp["tex"], false, true, 3.25, 3.82, Color(0.32, 0.38, 0.56)), true)


func _build_tactical_clusters() -> void:
	var crate_tf: Array[Transform3D] = []
	var barrel_tf: Array[Transform3D] = []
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
		crate_tf.append(Transform3D(Basis(Vector3.UP, rot), Vector3(cl.x, 0.0, cl.y)))
		_add_box_collider(Vector3(cl.x, 1.1, cl.y), Vector3(2.1, 2.2, 2.1), rot)

		var off := Vector2(2.1, 0.9).rotated(rot)
		barrel_tf.append(Transform3D(Basis(Vector3.UP, float(i) * 1.1), Vector3(cl.x + off.x, 0.0, cl.y + off.y)))
		_add_cylinder_collider(Vector3(cl.x + off.x, 1.0, cl.y + off.y), 0.75, 2.0)

	var d_cr := _extract_glb_mesh_and_tex(CRATES_PIECE)
	var d_br := _extract_glb_mesh_and_tex(BARREL_PIECE)
	_build_multimesh("CratesMM", d_cr["mesh"], crate_tf, _make_stone_material(d_cr["tex"], false, false, 99.0, 100.0, Color(0.28, 0.30, 0.42)), false)
	_build_multimesh("BarrelsMM", d_br["mesh"], barrel_tf, _make_stone_material(d_br["tex"], false, false, 99.0, 100.0, Color(0.26, 0.28, 0.40)), false)


func _build_physics_colliders() -> void:
	var body := StaticBody3D.new()
	body.name = "ArenaColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(104.0, 1.0, 104.0)
	var floor_col := CollisionShape3D.new()
	floor_col.shape = floor_shape
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	body.add_child(floor_col)

	var wall_defs := [
		[Vector3(0.0, 4.0, -47.5), Vector3(98.0, 8.0, 1.2)],
		[Vector3(0.0, 4.0, 47.5), Vector3(98.0, 8.0, 1.2)],
		[Vector3(-47.5, 4.0, 0.0), Vector3(1.2, 8.0, 98.0)],
		[Vector3(47.5, 4.0, 0.0), Vector3(1.2, 8.0, 98.0)],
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


func _build_starlight_motes() -> void:
	_starlight_motes = GPUParticles3D.new()
	_starlight_motes.name = "StarlightMotesGPU"
	_starlight_motes.amount = 120
	_starlight_motes.lifetime = 8.0
	_starlight_motes.preprocess = 4.0
	_starlight_motes.position = Vector3(0.0, 8.0, 0.0)
	_starlight_motes.visibility_aabb = AABB(Vector3(-48.0, -9.0, -48.0), Vector3(96.0, 26.0, 96.0))

	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pmat.emission_box_extents = Vector3(44.0, 8.5, 44.0)
	pmat.gravity = Vector3(0.0, 0.08, 0.0)
	pmat.initial_velocity_min = 0.08
	pmat.initial_velocity_max = 0.42
	pmat.direction = Vector3(0.2, 1.0, 0.1)
	pmat.spread = 180.0
	pmat.turbulence_enabled = true
	pmat.turbulence_noise_strength = 0.65
	pmat.turbulence_noise_scale = 3.2
	pmat.scale_min = 0.45
	pmat.scale_max = 1.45
	pmat.color = Color(0.76, 0.88, 1.0, 0.85)
	_starlight_motes.process_material = pmat

	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.albedo_texture = _glow_tex
	mat.albedo_color = Color(0.78, 0.88, 1.0, 0.72)
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	var quad := QuadMesh.new()
	quad.size = Vector2(0.18, 0.18)
	quad.material = mat
	_starlight_motes.draw_pass_1 = quad
	add_child(_starlight_motes)


func apply_quality_preset(preset: String, main_vp: Viewport = null, vm_vp: SubViewport = null) -> String:
	current_quality = preset
	if _world_env == null or _world_env.environment == null:
		return "Dengeli"
	var env := _world_env.environment
	var mote_ratio := 1.0
	var ember_ratio := 1.0
	var show_rays := true
	var label := "Dengeli"

	match preset:
		"low":
			label = "Ultra Performans"
			env.glow_enabled = false
			show_rays = false
			if _moon_light != null:
				_moon_light.shadow_enabled = false
			mote_ratio = 0.30
			ember_ratio = 0.25
			if main_vp != null:
				main_vp.scaling_3d_scale = 0.75
				main_vp.msaa_3d = Viewport.MSAA_DISABLED
				main_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED
				vm_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		"high":
			label = "Yüksek"
			env.glow_enabled = true
			show_rays = true
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				_moon_light.directional_shadow_max_distance = 64.0
			if main_vp != null:
				main_vp.scaling_3d_scale = 1.0
				main_vp.msaa_3d = Viewport.MSAA_2X
				main_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED
				vm_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		"ultra":
			label = "Ultra"
			env.glow_enabled = true
			show_rays = true
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
				_moon_light.directional_shadow_max_distance = 80.0
			if main_vp != null:
				main_vp.scaling_3d_scale = 1.0
				main_vp.msaa_3d = Viewport.MSAA_4X
				main_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_2X
				vm_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
		_:
			current_quality = "medium"
			label = "Dengeli"
			env.glow_enabled = true
			show_rays = true
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
				_moon_light.directional_shadow_max_distance = 45.0
			if main_vp != null:
				main_vp.scaling_3d_scale = 1.0
				main_vp.msaa_3d = Viewport.MSAA_DISABLED
				main_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED
				vm_vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED

	for ray in _godray_meshes:
		if is_instance_valid(ray):
			ray.visible = show_rays
	if _starlight_motes != null:
		_starlight_motes.amount_ratio = mote_ratio
	for em in _crystal_embers:
		if is_instance_valid(em):
			em.amount_ratio = ember_ratio
	return label

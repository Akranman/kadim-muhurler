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
var _godray_spots: Array[SpotLight3D] = []
var _world_env: WorldEnvironment
var _moon_light: DirectionalLight3D
var _starlight_motes: GPUParticles3D
var _stone_mat_cache: Dictionary = {}
var _torch_lights: Array[Dictionary] = []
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
	_build_physics_colliders()
	_build_starlight_motes()


func _process(delta: float) -> void:
	_time += delta
	for entry in _torch_lights:
		var light: OmniLight3D = entry["light"]
		var phase: float = entry["phase"]
		var base: float = entry["base"]
		var flicker := sin(_time * 7.2 + phase) * 0.12 + sin(_time * 16.5 + phase * 1.7) * 0.06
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


func _build_multimesh(node_name: String, mesh: Mesh, transforms: Array[Transform3D], mat: Material = null) -> void:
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
	env.ambient_light_color = Color("#4a5c88")
	env.ambient_light_energy = 0.52
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Tonemapping & HDR Adjustments
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.02
	env.tonemap_white = 6.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.08
	env.adjustment_saturation = 1.14
	env.adjustment_brightness = 0.98

	# Balanced Forward+ GPU Defaults (60-144 FPS); High/Ultra presets unlock SSAO/SSR/4-split MSAA via [F3]
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.92
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.18
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE

	env.ssao_enabled = false
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.8
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.ssr_max_steps = 32
	env.ssr_fade_in = 0.15
	env.ssr_fade_out = 2.0
	env.sdfgi_enabled = false

	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0062
	env.volumetric_fog_albedo = Color("#26355c")
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_length = 64.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	env.fog_enabled = false
	env.fog_light_color = Color("#18223d")
	env.fog_density = 0.008

	_world_env = WorldEnvironment.new()
	_world_env.name = "SanctuaryWorldEnv"
	_world_env.environment = env
	add_child(_world_env)

	# Single shadow-casting directional moon light (2 splits, 64m range)
	_moon_light = DirectionalLight3D.new()
	_moon_light.light_color = Color("#8fb2ff")
	_moon_light.light_energy = 0.92
	_moon_light.shadow_enabled = true
	_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_moon_light.directional_shadow_max_distance = 64.0
	_moon_light.rotation_degrees = Vector3(-48.0, 28.0, 0.0)
	add_child(_moon_light)

	var warm_fill := DirectionalLight3D.new()
	warm_fill.light_color = Color("#e8a458")
	warm_fill.light_energy = 0.24
	warm_fill.rotation_degrees = Vector3(-22.0, -148.0, 0.0)
	add_child(warm_fill)

	# 2 angled volumetric god-ray spotlights with shadows disabled (dramatic rays at 0 shadow cost)
	var godray_defs := [
		[Vector3(-18.0, 26.0, -24.0), Vector3(0.0, 0.5, -2.0)],
		[Vector3(18.0, 26.0, -24.0), Vector3(0.0, 0.5, 4.0)],
	]
	for gd in godray_defs:
		var spot := SpotLight3D.new()
		spot.light_color = Color("#9cc0ff")
		spot.light_energy = 3.8
		spot.light_volumetric_fog_energy = 8.5
		spot.spot_range = 52.0
		spot.spot_angle = 28.0
		spot.spot_attenuation = 1.15
		spot.shadow_enabled = false
		spot.look_at_from_position(gd[0], gd[1], Vector3.UP)
		add_child(spot)
		_godray_spots.append(spot)


func _chunk_append(store: Dictionary, key: String, tf: Transform3D) -> void:
	if not store.has(key):
		var arr: Array[Transform3D] = []
		store[key] = arr
	(store[key] as Array).append(tf)


func _build_chunked(prefix: String, mesh: Mesh, store: Dictionary, mat: Material = null) -> void:
	for key in store.keys():
		var arr: Array[Transform3D] = []
		for t in store[key]:
			arr.append(t)
		_build_multimesh("%s_%s" % [prefix, key], mesh, arr, mat)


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

			var dist := Vector2(pos.x, pos.z).length()
			var is_outer := (absi(gx) >= 8 or absi(gz) >= 8)

			# Keep the central arcane transmutation circle clean smooth flagstones
			if dist > 16.5 and is_outer and (absi(gx * 11 + gz * 5) % 4 == 0):
				_chunk_append(rocks_tf, chunk_key, tf)
			elif dist > 18.0 and (absi(gx) == 4 or absi(gz) == 4) and ((absi(gx) + absi(gz)) % 2 == 0):
				_chunk_append(grate_tf, chunk_key, tf)
			else:
				_chunk_append(stone_tf, chunk_key, tf)

	var d_stone := _extract_glb_mesh_and_tex(FLOOR_TILE)
	var d_grate := _extract_glb_mesh_and_tex(FLOOR_GRATE)
	var d_rocks := _extract_glb_mesh_and_tex(FLOOR_ROCKS)

	_build_chunked("FloorStoneMM", d_stone["mesh"], stone_tf, _make_stone_material(d_stone["tex"], true, false))
	_build_chunked("FloorGrateMM", d_grate["mesh"], grate_tf, _make_stone_material(d_grate["tex"], true, false))
	_build_chunked("FloorRocksMM", d_rocks["mesh"], rocks_tf, _make_stone_material(d_rocks["tex"], true, false))


func _place_torch(pos: Vector3, rot_y: float = 0.0, energy: float = 1.6, omni_range: float = 15.0, cast_shadow: bool = false) -> void:
	var torch := TORCH_PIECE.instantiate() as Node3D
	torch.position = pos
	torch.rotation.y = rot_y
	_disable_shadows_recursive(torch)
	add_child(torch)

	var light := OmniLight3D.new()
	light.light_color = Color("#ff9838")
	light.light_energy = energy
	light.omni_range = omni_range
	light.omni_attenuation = 1.35
	light.shadow_enabled = cast_shadow
	light.light_volumetric_fog_energy = 2.0
	light.distance_fade_enabled = true
	light.distance_fade_begin = 38.0
	light.distance_fade_length = 12.0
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
			# Leave open central span for the towering grand arch centerpiece
			if absf(coord) < 5.0:
				continue
			var pos := Vector3(coord, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, coord)
			var wall_basis := Basis(Vector3.UP, rot_y).scaled(Vector3(1.0, 1.65, 1.0))
			var tf := Transform3D(wall_basis, pos)
			var idx_abs := absi(i + 12)
			var seg_key := "%s_%d" % [dir_name, floori(float(i + 12) / 6.0)]
			if idx_abs % 4 == 0:
				_chunk_append(arch_tf, seg_key, tf)
			elif idx_abs % 6 == 0:
				_chunk_append(window_tf, seg_key, tf)
			else:
				_chunk_append(wall_tf, seg_key, tf)

			if idx_abs % 4 == 2:
				var bpos := pos + inward * 0.65 + Vector3(0.0, 1.35, 0.0)
				_chunk_append(banner_tf, seg_key, Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * 1.2), bpos))

		var mid_pos := Vector3(0.0, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, 0.0)
		_place_torch(mid_pos + inward * 2.2, rot_y, 1.8, 16.0)
		for bp_off in [-24.0, 24.0]:
			var bpos := Vector3(bp_off, 0.0, fixed) if is_ns else Vector3(fixed, 0.0, bp_off)
			var qk := "%d_%d" % [0 if bpos.x < 0.0 else 1, 0 if bpos.z < 0.0 else 1]
			_chunk_append(bastion_tf, qk, Transform3D(Basis.IDENTITY.scaled(Vector3(1.3, 1.85, 1.3)), bpos))

	for c in [
		Vector2(-ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, -ARENA_HALF_SIZE),
		Vector2(-ARENA_HALF_SIZE, ARENA_HALF_SIZE),
		Vector2(ARENA_HALF_SIZE, ARENA_HALF_SIZE),
	]:
		var ck := "%d_%d" % [0 if c.x < 0.0 else 1, 0 if c.y < 0.0 else 1]
		_chunk_append(bastion_tf, ck, Transform3D(Basis.IDENTITY.scaled(Vector3(1.5, 2.05, 1.5)), Vector3(c.x, 0.0, c.y)))

	var d_wall := _extract_glb_mesh_and_tex(WALL_PIECE)
	var d_arch := _extract_glb_mesh_and_tex(WALL_ARCHED)
	var d_win := _extract_glb_mesh_and_tex(WALL_ARCHED_WINDOW)
	var d_ban := _extract_glb_mesh_and_tex(BANNER_BLUE)
	var d_bas := _extract_glb_mesh_and_tex(PILLAR_PIECE)

	_build_chunked("WallsStandardMM", d_wall["mesh"], wall_tf, _make_stone_material(d_wall["tex"], false, true, 3.4, 3.9))
	_build_chunked("WallsArchedMM", d_arch["mesh"], arch_tf, _make_stone_material(d_arch["tex"], false, true, 3.4, 3.9))
	_build_chunked("WallsWindowMM", d_win["mesh"], window_tf, _make_stone_material(d_win["tex"], false, true, 3.4, 3.9))
	_build_chunked("WallBannersMM", d_ban["mesh"], banner_tf)
	_build_chunked("WallBastionsMM", d_bas["mesh"], bastion_tf, _make_stone_material(d_bas["tex"], false, true, 3.3, 3.85))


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
	# Monumental twilight gilded arches centered on N/S/W/E walls (inspired by ss.png)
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

			# Flank doorway buttress beneath the mandala arch
			var doorway := WALL_DOORWAY.instantiate() as Node3D
			doorway.position = Vector3(-1.45, 0.0, -0.45)
			doorway.scale = Vector3(1.8, 1.8, 1.8)
			_style_glb_as_stone(doorway, false, true, 2.2, 2.65, Color(0.26, 0.32, 0.46))
			root_arch.add_child(doorway)


func _spawn_sanctum_crystal_pedestal(pos: Vector3) -> void:
	var ped := COLUMN_PIECE.instantiate() as Node3D
	ped.position = Vector3(pos.x, 0.0, pos.z)
	ped.scale = Vector3(1.65, 1.0, 1.65)
	_style_glb_as_stone(ped, false, true, 1.15, 1.38, Color(0.32, 0.38, 0.56))
	add_child(ped)
	_add_cylinder_collider(Vector3(pos.x, 1.2, pos.z), 0.72, 2.4)

	var candles := CANDLE_TRIPLE.instantiate() as Node3D
	candles.position = Vector3(pos.x + 0.55, 0.0, pos.z + 0.4)
	_disable_shadows_recursive(candles)
	add_child(candles)

	# Genuine Kenney CC0 crystal_sanctum.glb hovering above pedestal
	var crystal_holder := Node3D.new()
	var base_y := 2.45
	crystal_holder.position = Vector3(pos.x, base_y, pos.z)
	add_child(crystal_holder)

	var crys := CRYSTAL_SANCTUM.instantiate() as Node3D
	crys.scale = Vector3(2.8, 3.3, 2.8)
	var cmat := ShaderMaterial.new()
	cmat.shader = SHADER_CRYSTAL
	_apply_shader_recursive(crys, cmat, false)
	crystal_holder.add_child(crys)
	sanctum_crystals.append(crystal_holder)
	_crystal_base_y.append(base_y)

	# Twin tilted luminous white orbital energy rings
	var ring_a := _create_mandala_quad(2.85, 1, Color("#eef5ff"), Color("#ffd278"), 0.0, 1.35)
	ring_a.rotation_degrees = Vector3(68.0, 0.0, 22.0)
	crystal_holder.add_child(ring_a)
	_crystal_rings.append(ring_a)

	var ring_b := _create_mandala_quad(2.45, 1, Color("#dbeaff"), Color("#ffbe5c"), 0.0, 1.15)
	ring_b.rotation_degrees = Vector3(-52.0, 60.0, -18.0)
	crystal_holder.add_child(ring_b)
	_crystal_rings.append(ring_b)

	# Shadowless amber point light (saves 24 cubemap shadow passes per frame across 4 crystals)
	var clight := OmniLight3D.new()
	clight.light_color = Color("#ff9d3b")
	clight.light_energy = 2.4
	clight.omni_range = 24.0
	clight.omni_attenuation = 1.25
	clight.shadow_enabled = false
	clight.light_volumetric_fog_energy = 2.6
	clight.position = Vector3(pos.x, base_y + 1.0, pos.z)
	add_child(clight)
	_torch_lights.append({
		"light": clight,
		"base": 2.4,
		"phase": randf() * TAU,
	})

	# GPU-driven golden ember fountain around crystal
	var embers := GPUParticles3D.new()
	embers.amount = 36
	embers.lifetime = 2.1
	embers.position = Vector3(pos.x, base_y + 0.4, pos.z)
	embers.visibility_aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 8, 8))
	var pmat := ParticleProcessMaterial.new()
	pmat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pmat.emission_sphere_radius = 0.72
	pmat.direction = Vector3.UP
	pmat.spread = 32.0
	pmat.initial_velocity_min = 0.4
	pmat.initial_velocity_max = 1.4
	pmat.gravity = Vector3(0.0, 0.35, 0.0)
	pmat.scale_min = 0.55
	pmat.scale_max = 1.25
	pmat.color = Color(1.0, 0.76, 0.28, 0.9)
	embers.process_material = pmat

	var emat := StandardMaterial3D.new()
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	emat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	emat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	emat.albedo_texture = _glow_tex
	emat.albedo_color = Color(1.0, 0.72, 0.25, 0.95)
	emat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(0.14, 0.14)
	q.material = emat
	embers.draw_pass_1 = q
	add_child(embers)
	_crystal_embers.append(embers)


func _build_colonnades_and_sanctum() -> void:
	# 1. Inner Ritual Sanctum — 4 Floating Amber Crystal Altars at (±12, ±12)
	for p in [
		Vector2(-12.0, -12.0),
		Vector2(12.0, -12.0),
		Vector2(-12.0, 12.0),
		Vector2(12.0, 12.0),
	]:
		_spawn_sanctum_crystal_pedestal(Vector3(p.x, 0.0, p.y))

	# 2. Towering Gilded Colonnades flanking north/south/east/west approaches
	var sleek_coords := [
		Vector2(-12.0, -28.0),
		Vector2(12.0, -28.0),
		Vector2(-12.0, 28.0),
		Vector2(12.0, 28.0),
		Vector2(-28.0, -12.0),
		Vector2(28.0, -12.0),
		Vector2(-28.0, 12.0),
		Vector2(28.0, 12.0),
	]
	for c in sleek_coords:
		var pil := PILLAR_SLEEK.instantiate() as Node3D
		pil.position = Vector3(c.x, 0.0, c.y)
		pil.scale = Vector3(1.55, 2.45, 1.55)
		_style_glb_as_stone(pil, false, true, 3.3, 3.82, Color(0.32, 0.38, 0.56))
		add_child(pil)
		_add_cylinder_collider(Vector3(c.x, 4.5, c.y), 1.0, 9.0)
		var toward := Vector2(-c.x, -c.y).normalized()
		_place_torch(Vector3(c.x + toward.x * 1.45, 0.0, c.y + toward.y * 1.45), 0.0, 1.65, 15.0)

	# 3. Framing Arched Bridges linking colonnade pairs (recreating ss.png open arches)
	var framing_arches := [
		[Vector3(-28.0, 4.2, -20.0), PI * 0.5],
		[Vector3(28.0, 4.2, -20.0), -PI * 0.5],
		[Vector3(-28.0, 4.2, 20.0), PI * 0.5],
		[Vector3(28.0, 4.2, 20.0), -PI * 0.5],
		[Vector3(-20.0, 4.2, -28.0), 0.0],
		[Vector3(20.0, 4.2, -28.0), 0.0],
	]
	for fa in framing_arches:
		var arch := WALL_OPEN_ARCH.instantiate() as Node3D
		arch.position = fa[0]
		arch.rotation.y = fa[1]
		arch.scale = Vector3(2.8, 1.45, 1.35)
		_style_glb_as_stone(arch, false, true, 3.2, 3.85, Color(0.28, 0.34, 0.50))
		add_child(arch)

	# 4. Outer Bastion Pillars at (±28, ±28)
	for b in [
		Vector2(-28.0, -28.0),
		Vector2(28.0, -28.0),
		Vector2(-28.0, 28.0),
		Vector2(28.0, 28.0),
	]:
		var bp := PILLAR_PIECE.instantiate() as Node3D
		bp.position = Vector3(b.x, 0.0, b.y)
		bp.scale = Vector3(1.35, 2.15, 1.35)
		_style_glb_as_stone(bp, false, true, 3.25, 3.82, Color(0.32, 0.38, 0.56))
		add_child(bp)
		_add_cylinder_collider(Vector3(b.x, 4.0, b.y), 1.2, 8.0)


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
		_style_glb_as_stone(crate, false, false, 99.0, 100.0, Color(0.28, 0.30, 0.42))
		_disable_shadows_recursive(crate)
		add_child(crate)
		_add_box_collider(Vector3(cl.x, 1.1, cl.y), Vector3(2.1, 2.2, 2.1), rot)

		var off := Vector2(2.1, 0.9).rotated(rot)
		var barrel := BARREL_PIECE.instantiate() as Node3D
		barrel.position = Vector3(cl.x + off.x, 0.0, cl.y + off.y)
		barrel.rotation.y = float(i) * 1.1
		_style_glb_as_stone(barrel, false, false, 99.0, 100.0, Color(0.26, 0.28, 0.40))
		_disable_shadows_recursive(barrel)
		add_child(barrel)
		_add_cylinder_collider(Vector3(cl.x + off.x, 1.0, cl.y + off.y), 0.75, 2.0)


func _disable_shadows_recursive(node: Node) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_disable_shadows_recursive(child)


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
	# 320 GPU-computed drifting starlight dust motes filling the 96m sanctuary
	_starlight_motes = GPUParticles3D.new()
	_starlight_motes.name = "StarlightMotesGPU"
	_starlight_motes.amount = 320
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
	var label := "Dengeli"

	match preset:
		"low":
			label = "Performans"
			env.glow_enabled = false
			env.volumetric_fog_enabled = false
			env.fog_enabled = true
			env.fog_density = 0.008
			env.fog_light_color = Color("#18223d")
			env.ssao_enabled = false
			env.ssr_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			if _moon_light != null:
				_moon_light.shadow_enabled = false
			mote_ratio = 0.30
			ember_ratio = 0.25
			if main_vp != null:
				main_vp.msaa_3d = Viewport.MSAA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED
		"high":
			label = "Yüksek"
			env.glow_enabled = true
			env.volumetric_fog_enabled = true
			env.fog_enabled = false
			env.ssao_enabled = true
			env.ssr_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			if main_vp != null:
				main_vp.msaa_3d = Viewport.MSAA_2X
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED
		"ultra":
			label = "Ultra"
			env.glow_enabled = true
			env.volumetric_fog_enabled = true
			env.fog_enabled = false
			env.ssao_enabled = true
			env.ssr_enabled = true
			env.ssr_max_steps = 32
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
			if main_vp != null:
				main_vp.msaa_3d = Viewport.MSAA_4X
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_2X
		_:
			current_quality = "medium"
			label = "Dengeli"
			env.glow_enabled = true
			env.volumetric_fog_enabled = true
			env.fog_enabled = false
			env.ssao_enabled = false
			env.ssr_enabled = false
			env.ssil_enabled = false
			env.sdfgi_enabled = false
			if _moon_light != null:
				_moon_light.shadow_enabled = true
				_moon_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			if main_vp != null:
				main_vp.msaa_3d = Viewport.MSAA_DISABLED
			if vm_vp != null:
				vm_vp.msaa_3d = Viewport.MSAA_DISABLED

	if _starlight_motes != null:
		_starlight_motes.amount_ratio = mote_ratio
	for em in _crystal_embers:
		if is_instance_valid(em):
			em.amount_ratio = ember_ratio
	return label

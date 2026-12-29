extends Node3D

const LANES_X := [-3.0, 0.0, 3.0]
const SPEED_ACCEL := 0.42

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var camera: Camera3D = $Camera3D
@onready var player: Node3D = $Player3D
@onready var track_items: Node3D = $TrackItems
@onready var scenery_container: Node3D = $Scenery
@onready var ties_container: Node3D = $TrackTies
@onready var wind_container: Node3D = $WindStreaks

@onready var level_label: Label = $UI/HUD/LevelLabel
@onready var level_progress: ProgressBar = $UI/HUD/LevelProgress
@onready var score_label: Label = $UI/HUD/ScoreLabel
@onready var coins_label: Label = $UI/HUD/CoinsLabel
@onready var status_label: Label = $UI/HUD/StatusLabel
@onready var hint_label: Label = $UI/HUD/HintLabel
@onready var bonus_label: Label = $UI/HUD/BonusLabel
@onready var countdown_label: Label = $UI/HUD/CountdownLabel
@onready var pause_panel: Control = $UI/PausePanel
@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var final_score_label: Label = $UI/GameOverPanel/VBox/FinalScoreLabel
@onready var run_coins_label: Label = $UI/GameOverPanel/VBox/RunCoinsLabel
@onready var revive_button: Button = $UI/GameOverPanel/VBox/ReviveButton
@onready var double_coins_button: Button = $UI/GameOverPanel/VBox/DoubleCoinsButton

@onready var level_complete_panel: Control = $UI/LevelCompletePanel
@onready var complete_title_label: Label = $UI/LevelCompletePanel/VBox/TitleLabel
@onready var complete_reward_label: Label = $UI/LevelCompletePanel/VBox/RewardLabel
@onready var complete_double_button: Button = $UI/LevelCompletePanel/VBox/DoubleRewardButton
@onready var next_level_button: Button = $UI/LevelCompletePanel/VBox/NextLevelButton

var level_cfg: Dictionary = {}
var base_speed: float = 22.0
var max_speed: float = 42.0
var current_speed: float = 22.0
var target_score: int = 350
var score: float = 0.0
var run_coins: int = 0
var level_reward: int = 0
var is_running: bool = true
var is_paused: bool = false
var used_revive: bool = false
var doubled_coins: bool = false

var _spawn_timer: float = 0.4
var _shake_amount: float = 0.0
var _wave_index: int = 0
var _hint_timer: float = 4.5
var _bonus_timer: float = 0.0
var _level_rng := RandomNumberGenerator.new()
var _track_item_script := preload("res://scripts/track_item_3d.gd")
var _dust_puffs: Array[Dictionary] = []

func _ready() -> void:
	AdManager.hide_banner()
	SoundManager.start_music()
	UIStyler.style_progress_bar(level_progress)
	UIStyler.style_panel(pause_panel)
	UIStyler.style_panel(level_complete_panel, Color(0.08, 0.14, 0.24, 0.96), Color(0.2, 1.0, 0.55, 0.9))
	UIStyler.style_panel(game_over_panel, Color(0.14, 0.08, 0.16, 0.96), Color(1.0, 0.28, 0.42, 0.9))
	UIStyler.style_button($UI/HUD/PauseButton, Color(0.15, 0.22, 0.38), 14)
	UIStyler.style_button(revive_button, Color(0.0, 0.62, 0.55), 16)
	UIStyler.style_button(double_coins_button, Color(0.72, 0.5, 0.08), 16)
	UIStyler.style_button($UI/GameOverPanel/VBox/RestartButton, Color(0.18, 0.34, 0.68), 16)
	UIStyler.style_button(next_level_button, Color(0.0, 0.65, 0.52), 16)
	UIStyler.style_button(complete_double_button, Color(0.72, 0.5, 0.08), 16)
	game_over_panel.visible = false
	pause_panel.visible = false
	level_complete_panel.visible = false
	countdown_label.visible = false
	bonus_label.visible = false
	hint_label.visible = (GameManager.current_level == 1)

	level_cfg = GameManager.get_level_config(GameManager.current_level)
	base_speed = level_cfg["base_speed"]
	max_speed = level_cfg["max_speed"]
	current_speed = base_speed
	target_score = level_cfg["target_score"]
	_level_rng.seed = level_cfg["seed"]

	var biome: Dictionary = level_cfg["biome"]
	level_label.text = "LVL " + str(level_cfg["level"]) + "/50 • " + str(biome["name"]).to_upper()
	level_progress.max_value = float(target_score)
	level_progress.value = 0.0

	player.landed.connect(_on_player_landed)
	_apply_biome_sky(biome)
	_build_environment_and_track(biome)
	_build_wind_streaks()
	_update_hud()

func _apply_biome_sky(biome: Dictionary) -> void:
	var env := world_env.environment
	if env and env.sky and env.sky.sky_material is ProceduralSkyMaterial:
		var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
		sky_mat.sky_top_color = biome["sky_top"]
		sky_mat.sky_horizon_color = biome["sky_horizon"]
		sky_mat.ground_horizon_color = biome["sky_horizon"]
	if env:
		env.fog_light_color = biome["fog"]

func _build_environment_and_track(biome: Dictionary) -> void:
	# Textured Ballast / Gravel Track Bed
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(11.5, 220.0)
	ground.mesh = pm
	ground.position = Vector3(0, 0, -80.0)
	var gmat := CartoonStyle.make_mat(biome["ground"].lightened(0.35), 0.9, 0.0, 0.0, false)
	gmat.albedo_texture = ProceduralTextures.get_ballast_tex()
	gmat.uv1_scale = Vector3(4.0, 75.0, 1.0)
	ground.material_override = gmat
	add_child(ground)

	# Textured Sidewalk Tiles + Safety Curbs
	var sidewalk_mat := CartoonStyle.make_mat(biome["sidewalk"], 0.8, 0.0, 0.0, false)
	sidewalk_mat.albedo_texture = ProceduralTextures.get_sidewalk_tex()
	sidewalk_mat.uv1_scale = Vector3(4.0, 60.0, 1.0)
	var curb_mat := CartoonStyle.make_mat(biome["curb"], 0.45, 0.0, 0.1, false)
	for side in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var sw_mesh := BoxMesh.new()
		sw_mesh.size = Vector3(14.0, 0.4, 220.0)
		sw.mesh = sw_mesh
		sw.material_override = sidewalk_mat
		sw.position = Vector3(side * 12.6, 0.18, -80.0)
		add_child(sw)

		var curb := MeshInstance3D.new()
		var curb_mesh := BoxMesh.new()
		curb_mesh.size = Vector3(0.4, 0.44, 220.0)
		curb.mesh = curb_mesh
		curb.material_override = curb_mat
		curb.position = Vector3(side * 5.65, 0.2, -80.0)
		add_child(curb)

	var rail_mat := CartoonStyle.make_mat(Color(0.8, 0.86, 0.94), 0.22, 0.75, 0.0, false)
	for lx in LANES_X:
		for offset_x in [-0.85, 0.85]:
			var rail := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.1, 0.08, 220.0)
			rail.mesh = bm
			rail.material_override = rail_mat
			rail.position = Vector3(lx + offset_x, 0.04, -80.0)
			add_child(rail)

	var tie_mat := CartoonStyle.make_mat(Color(0.42, 0.28, 0.18), 0.85, 0.0, 0.0, false)
	for i in range(44):
		var tie := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(9.6, 0.05, 0.38)
		tie.mesh = bm
		tie.material_override = tie_mat
		tie.position = Vector3(0, 0.015, 10.0 - float(i) * 3.2)
		ties_container.add_child(tie)

	var b_cols: Array = biome["buildings"]
	for i in range(26):
		var z_pos := 10.0 - float(i) * 9.0
		_spawn_scenery_block(-9.2, z_pos, i, b_cols, biome["curb"])
		_spawn_scenery_block(9.2, z_pos, i, b_cols, biome["curb"])

func _spawn_scenery_block(x_pos: float, z_pos: float, idx: int, b_cols: Array, accent_col: Color) -> void:
	var root := Node3D.new()
	root.position = Vector3(x_pos, 0, z_pos)

	var h := _level_rng.randf_range(9.0, 22.0)
	var b_col: Color = b_cols[(idx + level_cfg["level"]) % b_cols.size()]
	var b_mat := CartoonStyle.make_mat(Color.WHITE, 0.65, 0.0, 0.0, true)
	b_mat.albedo_texture = ProceduralTextures.get_brick_tex(b_col, "brick_" + str((idx + level_cfg["level"]) % b_cols.size()))
	b_mat.uv1_scale = Vector3(2.0, h * 0.25, 1.0)
	var win_mat := CartoonStyle.make_mat(Color(0.75, 0.92, 1.0), 0.15, 0.2, 0.28, false)
	var roof_mat := CartoonStyle.make_mat(b_col.darkened(0.25), 0.5, 0.0, 0.0, true)

	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(5.6, h, 6.2)
	b.mesh = bm
	b.material_override = b_mat
	b.position = Vector3(-1.8 if x_pos < 0 else 1.8, h * 0.5 + 0.35, 0)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(b)

	# Stepped Cartoon Rooftop Trim
	var roof := MeshInstance3D.new()
	var rbm := BoxMesh.new()
	rbm.size = Vector3(5.9, 0.55, 6.5)
	roof.mesh = rbm
	roof.material_override = roof_mat
	roof.position = Vector3(0, h * 0.5 + 0.25, 0)
	b.add_child(roof)

	# Windows + Colored Awning
	for wy in range(2, int(h) - 1, 3):
		var win := MeshInstance3D.new()
		var wm := BoxMesh.new()
		wm.size = Vector3(0.15, 1.2, 4.2)
		win.mesh = wm
		win.material_override = win_mat
		win.position = Vector3(2.82 if x_pos < 0 else -2.82, float(wy) - h * 0.5, 0)
		b.add_child(win)

	if idx % 2 == 0:
		var trunk := MeshInstance3D.new()
		var tm := CylinderMesh.new()
		tm.top_radius = 0.2
		tm.bottom_radius = 0.28
		tm.height = 1.8
		trunk.mesh = tm
		trunk.material_override = CartoonStyle.make_mat(Color(0.5, 0.3, 0.18), 0.8, 0.0, 0.0, true)
		trunk.position = Vector3(2.4 if x_pos < 0 else -2.4, 1.2, 0)
		trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(trunk)

		var leaves := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 1.15
		lm.height = 2.1
		leaves.mesh = lm
		var leaf_col := Color(0.24, 0.78, 0.34) if level_cfg["level"] <= 20 else accent_col
		leaves.material_override = CartoonStyle.make_mat(leaf_col, 0.6, 0.0, 0.1, true)
		leaves.position = Vector3(2.4 if x_pos < 0 else -2.4, 2.7, 0)
		leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		root.add_child(leaves)

	if x_pos < 0 and idx % 4 == 0:
		# Subway Catenary Steel Arch Gantry + Overhead Wire
		var arch_mat := CartoonStyle.make_mat(Color(0.28, 0.32, 0.4), 0.45, 0.4, 0.0, true)
		var glow_mat := CartoonStyle.make_mat(accent_col, 0.2, 0.0, 1.1, false)
		for px in [3.5, 14.9]:
			var pole := MeshInstance3D.new()
			var pbm := BoxMesh.new()
			pbm.size = Vector3(0.32, 6.2, 0.32)
			pole.mesh = pbm
			pole.material_override = arch_mat
			pole.position = Vector3(px, 3.1, 0)
			root.add_child(pole)
		var beam := MeshInstance3D.new()
		var bbm := BoxMesh.new()
		bbm.size = Vector3(11.8, 0.38, 0.42)
		beam.mesh = bbm
		beam.material_override = arch_mat
		beam.position = Vector3(9.2, 6.2, 0)
		root.add_child(beam)
		var strip := MeshInstance3D.new()
		var sbm := BoxMesh.new()
		sbm.size = Vector3(11.0, 0.14, 0.46)
		strip.mesh = sbm
		strip.material_override = glow_mat
		strip.position = Vector3(9.2, 5.96, 0)
		root.add_child(strip)

	# Fluffy 3D Cartoon Cloud high in the sky every 5th block
	if idx % 5 == 0:
		var cloud_mat := CartoonStyle.make_mat(Color(1.0, 1.0, 1.0, 0.92), 0.9, 0.0, 0.15, false)
		for cp in [Vector3(0, 0, 0), Vector3(1.4, -0.2, 0.3), Vector3(-1.3, -0.2, -0.2)]:
			var cl := MeshInstance3D.new()
			var cm := SphereMesh.new()
			cm.radius = 1.6
			cm.height = 2.4
			cl.mesh = cm
			cl.material_override = cloud_mat
			cl.position = Vector3(-4.0 if x_pos < 0 else 4.0, 20.0, 0) + cp
			root.add_child(cl)

	scenery_container.add_child(root)

func _build_wind_streaks() -> void:
	var wind_mat := StandardMaterial3D.new()
	wind_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wind_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wind_mat.albedo_color = Color(0.88, 0.96, 1.0, 0.38)

	for i in range(18):
		var streak := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.035, 0.035, randf_range(2.2, 4.5))
		streak.mesh = bm
		streak.material_override = wind_mat
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		streak.position = Vector3(randf_range(-5.5, 5.5), randf_range(0.6, 4.8), randf_range(-55.0, 8.0))
		wind_container.add_child(streak)

func _on_player_landed() -> void:
	var dust_mat := CartoonStyle.make_mat(Color(0.95, 0.95, 0.98, 0.75), 0.9, 0.0, 0.0, false)
	dust_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in range(5):
		var puff := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		puff.mesh = sm
		puff.material_override = dust_mat
		puff.position = player.position + Vector3(randf_range(-0.4, 0.4), 0.15, randf_range(-0.2, 0.3))
		add_child(puff)
		_dust_puffs.append({"node": puff, "vel": Vector3(randf_range(-2.0, 2.0), randf_range(0.8, 2.0), 3.0), "life": 0.35})

func _process(delta: float) -> void:
	if is_paused:
		return

	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.5)

	for i in range(_dust_puffs.size() - 1, -1, -1):
		var d: Dictionary = _dust_puffs[i]
		d["life"] -= delta
		var n: MeshInstance3D = d["node"]
		if d["life"] <= 0.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_dust_puffs.remove_at(i)
		else:
			n.position += d["vel"] * delta
			n.scale *= (1.0 + delta * 2.5)

	if _hint_timer > 0.0 and hint_label.visible:
		_hint_timer -= delta
		if _hint_timer <= 0.0:
			hint_label.visible = false
	if _bonus_timer > 0.0:
		_bonus_timer -= delta
		if _bonus_timer <= 0.0:
			bonus_label.visible = false

	if not is_running:
		_update_camera(delta)
		return

	current_speed = minf(max_speed, current_speed + SPEED_ACCEL * delta)
	var mult := 2.0 if player.multiplier_timer > 0.0 else 1.0
	score += (current_speed * 0.95) * mult * delta

	if int(score) >= target_score:
		_trigger_level_complete()
		return

	for tie in ties_container.get_children():
		tie.position.z += current_speed * delta
		if tie.position.z > 14.0:
			tie.position.z -= 44.0 * 3.2

	for b in scenery_container.get_children():
		b.position.z += current_speed * delta
		if b.position.z > 18.0:
			b.position.z -= 26.0 * 9.0

	for streak in wind_container.get_children():
		streak.position.z += current_speed * 1.95 * delta
		if streak.position.z > 12.0:
			streak.position.z = randf_range(-65.0, -40.0)
			streak.position.x = randf_range(-5.5, 5.5)
			streak.position.y = randf_range(0.6, 4.8)

	var support_y := 0.0
	var px: float = player.position.x
	var py: float = player.position.y
	var p_height: float = player.get_player_height()

	for item in track_items.get_children():
		if not is_instance_valid(item) or item.collected:
			continue

		var item_speed: float = current_speed + float(item.extra_speed)
		item.position.z += item_speed * delta

		if item.is_pickup():
			item.rotation.y += delta * 3.5

		if item.kind == _track_item_script.Kind.COIN and player.magnet_timer > 0.0:
			var dist: float = item.position.distance_to(player.position + Vector3(0, 1.0, 0))
			if dist < 18.0:
				item.position = item.position.lerp(player.position + Vector3(0, 1.0, 0), clampf(delta * 14.0, 0.0, 1.0))

		if (item.kind == _track_item_script.Kind.TRAIN or item.kind == _track_item_script.Kind.RAMP_TRAIN) and absf(px - item.position.x) < item.half_width:
			if item.has_ramp:
				var ry: float = item.get_ramp_y_at(0.0)
				if ry > support_y:
					support_y = ry
			if absf(item.position.z) <= item.half_length + 0.35 and py >= item.top_y - 0.55:
				if item.top_y > support_y:
					support_y = item.top_y

		if absf(px - item.position.x) < (item.half_width + 0.3) and absf(item.position.z) < (item.half_length + 0.35):
			if item.is_pickup():
				if absf((py + 1.0) - item.position.y) < 1.6:
					_collect_pickup(item)
			else:
				var p_bottom := py
				var p_top := py + p_height
				var o_bottom: float = item.bottom_y
				var o_top: float = item.top_y
				var on_ramp: bool = item.has_ramp and item.get_ramp_y_at(0.0) > 0.05
				if not on_ramp and p_top > o_bottom + 0.15 and p_bottom < o_top - 0.25:
					_handle_obstacle_hit(item)
		elif not item.is_pickup() and not item.has_meta("near_checked") and item.position.z > 0.6:
			item.set_meta("near_checked", true)
			if absf(px - item.position.x) < 3.6:
				score += 15.0
				GameManager.record_mission("nearmiss", 1)
				SoundManager.play("near_miss")
				_show_bonus("+15 NEAR MISS!")

		if item.position.z > 18.0:
			item.queue_free()

	player.update_player(delta, current_speed / base_speed, support_y)
	_update_camera(delta)

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_wave()
		var min_int: float = level_cfg["spawn_interval_min"]
		_spawn_timer = clampf(1.22 - (current_speed - base_speed) / 36.0, min_int, 1.22)

	_update_hud()

func _update_camera(delta: float) -> void:
	var target_cam_x: float = player.position.x * 0.55
	var target_cam_y: float = 4.3 + player.position.y * 0.65
	var dx: float = target_cam_x - camera.position.x
	camera.position.x = lerpf(camera.position.x, target_cam_x, clampf(delta * 8.0, 0.0, 1.0))
	camera.position.y = lerpf(camera.position.y, target_cam_y, clampf(delta * 8.0, 0.0, 1.0))
	var target_fov := lerpf(62.0, 72.0, clampf((current_speed - base_speed) / maxf(1.0, max_speed - base_speed), 0.0, 1.0))
	camera.fov = lerpf(camera.fov, target_fov, clampf(delta * 5.0, 0.0, 1.0))
	if _shake_amount > 0.0:
		camera.position.x += randf_range(-_shake_amount, _shake_amount)
		camera.position.y += randf_range(-_shake_amount, _shake_amount)
	camera.look_at(Vector3(camera.position.x * 0.5, 1.4 + player.position.y * 0.5, -14.0))
	camera.rotation.z = lerpf(camera.rotation.z, clampf(-dx * 0.045, -0.06, 0.06), clampf(delta * 10.0, 0.0, 1.0))

func _spawn_wave() -> void:
	var lanes := [0, 1, 2]
	lanes.shuffle()
	var spawn_z := -110.0
	_wave_index += 1

	# Unique level-specific wave pattern using _level_rng & wave_style!
	var style_offset: int = level_cfg["wave_style"]
	var pattern := (_level_rng.randi() + style_offset + _wave_index) % 6
	var ramp_ch: float = level_cfg["ramp_chance"]

	match pattern:
		0:
			var t_lane: int = lanes[0]
			var is_ramp := _level_rng.randf() < ramp_ch
			_create_item(_track_item_script.Kind.RAMP_TRAIN if is_ramp else _track_item_script.Kind.TRAIN, t_lane, Vector3(LANES_X[t_lane], 0, spawn_z))
			if is_ramp:
				for c in range(4):
					_create_item(_track_item_script.Kind.COIN, t_lane, Vector3(LANES_X[t_lane], 3.35, spawn_z - 3.0 + c * 2.2))
			_create_item(_track_item_script.Kind.LOW_BARRIER, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_spawn_coin_line(lanes[2], spawn_z, 4)
		1:
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.TRAIN, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_spawn_coin_line(lanes[2], spawn_z, 5)
		2:
			_create_item(_track_item_script.Kind.LOW_BARRIER, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			var p_lane: int = lanes[2]
			if _level_rng.randf() < 0.32:
				var p_kinds := [_track_item_script.Kind.MAGNET, _track_item_script.Kind.SHIELD, _track_item_script.Kind.MULTIPLIER]
				_create_item(p_kinds[_level_rng.randi() % p_kinds.size()], p_lane, Vector3(LANES_X[p_lane], 1.1, spawn_z))
			else:
				_spawn_coin_line(p_lane, spawn_z, 4)
		3:
			_create_item(_track_item_script.Kind.TRAIN, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.RAMP_TRAIN, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_spawn_coin_line(lanes[2], spawn_z, 5)
		4:
			# Triple-lane barrier challenge (Jump + Slide + Open)
			_create_item(_track_item_script.Kind.LOW_BARRIER, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.LOW_BARRIER, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[2], Vector3(LANES_X[lanes[2]], 0, spawn_z))
			_spawn_coin_line(lanes[0], spawn_z - 4.0, 3)
		5:
			# Double high-barrier + express train
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_create_item(_track_item_script.Kind.RAMP_TRAIN, lanes[2], Vector3(LANES_X[lanes[2]], 0, spawn_z))

func _spawn_coin_line(lane: int, start_z: float, count: int) -> void:
	for i in range(count):
		_create_item(_track_item_script.Kind.COIN, lane, Vector3(LANES_X[lane], 0.9, start_z + float(i) * 2.5))

func _create_item(kind: int, lane: int, pos: Vector3) -> void:
	var item := Node3D.new()
	item.set_script(_track_item_script)
	track_items.add_child(item)
	item.call("setup", kind, lane, pos)

func _show_bonus(txt: String) -> void:
	bonus_label.text = txt
	bonus_label.visible = true
	_bonus_timer = 1.1

func _spawn_sparkles(pos: Vector3, col: Color) -> void:
	var mat := CartoonStyle.make_mat(col, 0.2, 0.0, 1.4, false)
	for i in range(4):
		var sp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		sp.mesh = sm
		sp.material_override = mat
		sp.position = pos
		add_child(sp)
		_dust_puffs.append({"node": sp, "vel": Vector3(randf_range(-3.0, 3.0), randf_range(1.5, 4.0), randf_range(-2.0, 2.0)), "life": 0.28})

func _collect_pickup(item: Node3D) -> void:
	item.collected = true
	match item.kind:
		_track_item_script.Kind.COIN:
			var amt := 2 if player.multiplier_timer > 0.0 else 1
			run_coins += amt
			GameManager.add_coins(amt)
			GameManager.record_mission("coins", amt)
			SoundManager.play("coin")
			_spawn_sparkles(item.position, Color(1.0, 0.88, 0.15))
		_track_item_script.Kind.MAGNET:
			player.magnet_timer = GameManager.get_magnet_duration()
			SoundManager.play("shield")
			_spawn_sparkles(item.position, Color(1.0, 0.25, 0.5))
			_show_bonus("MAGNET!")
		_track_item_script.Kind.SHIELD:
			player.has_shield = true
			SoundManager.play("shield")
			_spawn_sparkles(item.position, Color(0.2, 0.9, 1.0))
			_show_bonus("SHIELD ON!")
		_track_item_script.Kind.MULTIPLIER:
			player.multiplier_timer = GameManager.get_multiplier_duration()
			SoundManager.play("shield")
			_spawn_sparkles(item.position, Color(0.7, 0.3, 1.0))
			_show_bonus("2X SCORE!")
	item.queue_free()
	_update_hud()

func _handle_obstacle_hit(item: Node3D) -> void:
	if player.is_invincible:
		return
	if player.has_shield:
		player.has_shield = false
		player.activate_invincibility(GameManager.get_shield_invincibility())
		_shake_amount = 0.35
		Input.vibrate_handheld(45)
		SoundManager.play("hit")
		item.queue_free()
		return
	_trigger_game_over()

func _trigger_level_complete() -> void:
	if not is_running:
		return
	is_running = false
	SoundManager.stop_music()
	SoundManager.play("win")
	Input.vibrate_handheld(60)
	GameManager.update_high_score(int(score))
	var lvl: int = level_cfg["level"]
	level_reward = GameManager.complete_level(lvl)

	complete_title_label.text = "LEVEL " + str(lvl) + " COMPLETE!"
	complete_reward_label.text = "BONUS REWARD: +" + str(level_reward) + " COINS"
	complete_double_button.visible = AdManager.is_rewarded_ready()
	next_level_button.text = "NEXT LEVEL (" + str(mini(lvl + 1, GameManager.MAX_LEVELS)) + ")"
	level_complete_panel.visible = true
	AdManager.show_banner()

func _trigger_game_over() -> void:
	if not is_running:
		return
	is_running = false
	_shake_amount = 0.6
	Input.vibrate_handheld(90)
	SoundManager.stop_music()
	SoundManager.play("hit")

	var int_score := int(score)
	var is_new_record := GameManager.update_high_score(int_score)

	final_score_label.text = ("NEW BEST! " if is_new_record else "SCORE: ") + str(int_score)
	run_coins_label.text = "COINS EARNED: +" + str(run_coins)

	revive_button.visible = (not used_revive) and AdManager.is_rewarded_ready()
	double_coins_button.visible = (not doubled_coins) and run_coins > 0 and AdManager.is_rewarded_ready()

	game_over_panel.visible = true
	AdManager.show_banner()
	AdManager.record_death_and_maybe_show_interstitial()

func _update_hud() -> void:
	score_label.text = str(int(score))
	level_progress.value = minf(score, float(target_score))
	coins_label.text = str(GameManager.coins)
	var tags: Array[String] = []
	if player.multiplier_timer > 0.0:
		tags.append("2X: " + str(int(ceil(player.multiplier_timer))) + "s")
	if player.magnet_timer > 0.0:
		tags.append("MAGNET: " + str(int(ceil(player.magnet_timer))) + "s")
	if player.has_shield:
		tags.append("SHIELD ON")
	status_label.text = "  |  ".join(tags)

func _on_pause_button_pressed() -> void:
	if not is_running:
		return
	SoundManager.play("click")
	is_paused = true
	pause_panel.visible = true

func _on_resume_button_pressed() -> void:
	SoundManager.play("click")
	is_paused = false
	pause_panel.visible = false

func _on_revive_button_pressed() -> void:
	revive_button.disabled = true
	AdManager.show_rewarded("revive", func():
		used_revive = true
		game_over_panel.visible = false
		AdManager.hide_banner()
		for child in track_items.get_children():
			if child.position.z > -32.0:
				child.queue_free()
		countdown_label.visible = true
		for n in ["3", "2", "1"]:
			countdown_label.text = n
			SoundManager.play("click")
			await get_tree().create_timer(0.55).timeout
		countdown_label.visible = false
		SoundManager.start_music()
		player.activate_invincibility(2.5)
		is_running = true
		revive_button.disabled = false
	)

func _on_double_coins_button_pressed() -> void:
	double_coins_button.disabled = true
	AdManager.show_rewarded("double_coins", func():
		doubled_coins = true
		GameManager.add_coins(run_coins)
		run_coins *= 2
		run_coins_label.text = "COINS EARNED: +" + str(run_coins) + " (2X!)"
		double_coins_button.visible = false
		_update_hud()
	)

func _on_double_reward_button_pressed() -> void:
	complete_double_button.disabled = true
	AdManager.show_rewarded("double_level_reward", func():
		GameManager.add_coins(level_reward)
		level_reward *= 2
		complete_reward_label.text = "BONUS REWARD: +" + str(level_reward) + " COINS (2X!)"
		complete_double_button.visible = false
		_update_hud()
	)

func _on_next_level_button_pressed() -> void:
	SoundManager.play("click")
	GameManager.current_level = mini(GameManager.current_level + 1, GameManager.MAX_LEVELS)
	GameManager.save_data()
	get_tree().reload_current_scene()

func _on_restart_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().reload_current_scene()

func _on_menu_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

extends Node3D

const LANES_X := [-3.0, 0.0, 3.0]
const BASE_SPEED := 22.0
const MAX_SPEED := 46.0
const SPEED_ACCEL := 0.45

@onready var camera: Camera3D = $Camera3D
@onready var player: Node3D = $Player3D
@onready var track_items: Node3D = $TrackItems
@onready var scenery_container: Node3D = $Scenery
@onready var ties_container: Node3D = $TrackTies

@onready var score_label: Label = $UI/HUD/ScoreLabel
@onready var coins_label: Label = $UI/HUD/CoinsLabel
@onready var status_label: Label = $UI/HUD/StatusLabel
@onready var pause_panel: Control = $UI/PausePanel
@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var final_score_label: Label = $UI/GameOverPanel/VBox/FinalScoreLabel
@onready var run_coins_label: Label = $UI/GameOverPanel/VBox/RunCoinsLabel
@onready var revive_button: Button = $UI/GameOverPanel/VBox/ReviveButton
@onready var double_coins_button: Button = $UI/GameOverPanel/VBox/DoubleCoinsButton

var current_speed: float = BASE_SPEED
var score: float = 0.0
var run_coins: int = 0
var is_running: bool = true
var is_paused: bool = false
var used_revive: bool = false
var doubled_coins: bool = false

var _spawn_timer: float = 0.5
var _shake_amount: float = 0.0
var _track_item_script := preload("res://scripts/track_item_3d.gd")

func _ready() -> void:
	AdManager.hide_banner()
	game_over_panel.visible = false
	pause_panel.visible = false
	_build_environment_and_track()
	_update_hud()

func _build_environment_and_track() -> void:
	# Ground plane
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(24.0, 220.0)
	ground.mesh = pm
	ground.position = Vector3(0, 0, -80.0)
	var gmat := StandardMaterial3D.new()
	gmat.albedo_color = Color(0.06, 0.07, 0.12)
	gmat.roughness = 0.85
	ground.material_override = gmat
	add_child(ground)

	# 3 Subway lane rails
	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color(0.15, 0.85, 1.0)
	rail_mat.emission_enabled = true
	rail_mat.emission = Color(0.0, 0.55, 0.85)
	for lx in LANES_X:
		for offset_x in [-0.85, 0.85]:
			var rail := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.08, 0.06, 220.0)
			rail.mesh = bm
			rail.material_override = rail_mat
			rail.position = Vector3(lx + offset_x, 0.03, -80.0)
			add_child(rail)

	# Scrolling railroad ties
	var tie_mat := StandardMaterial3D.new()
	tie_mat.albedo_color = Color(0.16, 0.18, 0.25)
	for i in range(44):
		var tie := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(9.5, 0.04, 0.35)
		tie.mesh = bm
		tie.material_override = tie_mat
		tie.position = Vector3(0, 0.01, 10.0 - float(i) * 3.2)
		ties_container.add_child(tie)

	# Scrolling 3D City Buildings on left and right
	for i in range(28):
		var z_pos := 10.0 - float(i) * 8.5
		_spawn_building(-10.5, z_pos)
		_spawn_building(10.5, z_pos)

func _spawn_building(x_pos: float, z_pos: float) -> void:
	var h := randf_range(8.0, 26.0)
	var b := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(randf_range(4.0, 6.5), h, randf_range(5.0, 7.2))
	b.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.09, 0.16)
	mat.roughness = 0.6
	b.material_override = mat
	b.position = Vector3(x_pos + ( -1.5 if x_pos < 0 else 1.5), h * 0.5, z_pos)

	# Neon accent strip on building
	var strip := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(0.25, h * 0.85, 0.25)
	strip.mesh = sbm
	var smat := StandardMaterial3D.new()
	var col := Color(0.0, 0.9, 0.9) if randf() < 0.5 else Color(1.0, 0.2, 0.65)
	smat.albedo_color = col
	smat.emission_enabled = true
	smat.emission = col
	strip.material_override = smat
	strip.position = Vector3(2.2 if x_pos < 0 else -2.2, 0, 2.5)
	b.add_child(strip)

	scenery_container.add_child(b)

func _process(delta: float) -> void:
	if is_paused:
		return

	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 2.5)

	if not is_running:
		_update_camera(delta)
		return

	current_speed = minf(MAX_SPEED, current_speed + SPEED_ACCEL * delta)
	var mult := 2.0 if player.multiplier_timer > 0.0 else 1.0
	score += (current_speed * 0.9) * mult * delta

	# Scroll ties & buildings
	for tie in ties_container.get_children():
		tie.position.z += current_speed * delta
		if tie.position.z > 14.0:
			tie.position.z -= 44.0 * 3.2

	for b in scenery_container.get_children():
		b.position.z += current_speed * delta
		if b.position.z > 18.0:
			b.position.z -= 28.0 * 8.5

	# Move track items & compute ground/train roof support under player
	var support_y := 0.0
	var px: float = player.position.x
	var py: float = player.position.y
	var p_height: float = player.get_player_height()

	for item in track_items.get_children():
		if not is_instance_valid(item) or item.collected:
			continue

		var item_speed: float = current_speed + float(item.extra_speed)
		item.position.z += item_speed * delta

		# Spin coins and power-ups
		if item.is_pickup():
			item.rotation.y += delta * 3.5

		# Magnet attraction for coins
		if item.kind == _track_item_script.Kind.COIN and player.magnet_timer > 0.0:
			var dist: float = item.position.distance_to(player.position + Vector3(0, 1.0, 0))
			if dist < 18.0:
				item.position = item.position.lerp(player.position + Vector3(0, 1.0, 0), clampf(delta * 14.0, 0.0, 1.0))

		# Check support Y (Train roof or Ramp)
		if (item.kind == _track_item_script.Kind.TRAIN or item.kind == _track_item_script.Kind.RAMP_TRAIN) and absf(px - item.position.x) < item.half_width:
			if item.has_ramp:
				var ry: float = item.get_ramp_y_at(0.0)
				if ry > support_y:
					support_y = ry
			if absf(item.position.z) <= item.half_length + 0.35 and py >= item.top_y - 0.55:
				if item.top_y > support_y:
					support_y = item.top_y

		# Collision check at Z = 0
		if absf(px - item.position.x) < (item.half_width + 0.3) and absf(item.position.z) < (item.half_length + 0.35):
			if item.is_pickup():
				if absf((py + 1.0) - item.position.y) < 1.6:
					_collect_pickup(item)
			else:
				# Obstacle vertical overlap check
				var p_bottom := py
				var p_top := py + p_height
				var o_bottom: float = item.bottom_y
				var o_top: float = item.top_y
				# Allow running on top of trains or up ramps
				var on_ramp: bool = item.has_ramp and item.get_ramp_y_at(0.0) > 0.05
				if not on_ramp and p_top > o_bottom + 0.15 and p_bottom < o_top - 0.25:
					_handle_obstacle_hit(item)

		if item.position.z > 18.0:
			item.queue_free()

	player.update_player(delta, current_speed / BASE_SPEED, support_y)
	_update_camera(delta)

	# Spawn new waves
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_wave()
		_spawn_timer = clampf(1.25 - (current_speed - BASE_SPEED) / 38.0, 0.55, 1.25)

	_update_hud()

func _update_camera(delta: float) -> void:
	var target_cam_x: float = player.position.x * 0.55
	var target_cam_y: float = 4.3 + player.position.y * 0.65
	camera.position.x = lerpf(camera.position.x, target_cam_x, clampf(delta * 8.0, 0.0, 1.0))
	camera.position.y = lerpf(camera.position.y, target_cam_y, clampf(delta * 8.0, 0.0, 1.0))
	if _shake_amount > 0.0:
		camera.position.x += randf_range(-_shake_amount, _shake_amount)
		camera.position.y += randf_range(-_shake_amount, _shake_amount)
	camera.look_at(Vector3(camera.position.x * 0.5, 1.4 + player.position.y * 0.5, -14.0))

func _spawn_wave() -> void:
	var lanes := [0, 1, 2]
	lanes.shuffle()
	var spawn_z := -110.0

	var pattern := randi() % 4
	match pattern:
		0:
			# Train + Ramp in one lane, barrier in another, coins in free lane
			var t_lane: int = lanes[0]
			var is_ramp := randf() < 0.55
			_create_item(_track_item_script.Kind.RAMP_TRAIN if is_ramp else _track_item_script.Kind.TRAIN, t_lane, Vector3(LANES_X[t_lane], 0, spawn_z))
			if is_ramp:
				for c in range(4):
					_create_item(_track_item_script.Kind.COIN, t_lane, Vector3(LANES_X[t_lane], 3.3, spawn_z - 3.0 + c * 2.2))
			var b_lane: int = lanes[1]
			_create_item(_track_item_script.Kind.LOW_BARRIER, b_lane, Vector3(LANES_X[b_lane], 0, spawn_z))
			var c_lane: int = lanes[2]
			_spawn_coin_line(c_lane, spawn_z, 4)
		1:
			# High barrier (slide under) + Train + Coins
			var h_lane: int = lanes[0]
			_create_item(_track_item_script.Kind.HIGH_BARRIER, h_lane, Vector3(LANES_X[h_lane], 0, spawn_z))
			var t_lane: int = lanes[1]
			_create_item(_track_item_script.Kind.TRAIN, t_lane, Vector3(LANES_X[t_lane], 0, spawn_z))
			var c_lane: int = lanes[2]
			_spawn_coin_line(c_lane, spawn_z, 5)
		2:
			# Two low barriers + one open lane with possible Power-up
			_create_item(_track_item_script.Kind.LOW_BARRIER, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.HIGH_BARRIER, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			var p_lane: int = lanes[2]
			if randf() < 0.28:
				var p_kinds := [_track_item_script.Kind.MAGNET, _track_item_script.Kind.SHIELD, _track_item_script.Kind.MULTIPLIER]
				_create_item(p_kinds[randi() % p_kinds.size()], p_lane, Vector3(LANES_X[p_lane], 1.1, spawn_z))
			else:
				_spawn_coin_line(p_lane, spawn_z, 4)
		3:
			# Two trains side-by-side + one open lane
			_create_item(_track_item_script.Kind.TRAIN, lanes[0], Vector3(LANES_X[lanes[0]], 0, spawn_z))
			_create_item(_track_item_script.Kind.RAMP_TRAIN, lanes[1], Vector3(LANES_X[lanes[1]], 0, spawn_z))
			_spawn_coin_line(lanes[2], spawn_z, 5)

func _spawn_coin_line(lane: int, start_z: float, count: int) -> void:
	for i in range(count):
		_create_item(_track_item_script.Kind.COIN, lane, Vector3(LANES_X[lane], 0.9, start_z + float(i) * 2.5))

func _create_item(kind: int, lane: int, pos: Vector3) -> void:
	var item := Node3D.new()
	item.set_script(_track_item_script)
	track_items.add_child(item)
	item.call("setup", kind, lane, pos)

func _collect_pickup(item: Node3D) -> void:
	item.collected = true
	match item.kind:
		_track_item_script.Kind.COIN:
			var amt := 2 if player.multiplier_timer > 0.0 else 1
			run_coins += amt
			GameManager.add_coins(amt)
			SoundManager.play("coin")
		_track_item_script.Kind.MAGNET:
			player.magnet_timer = 8.0
			SoundManager.play("shield")
		_track_item_script.Kind.SHIELD:
			player.has_shield = true
			SoundManager.play("shield")
		_track_item_script.Kind.MULTIPLIER:
			player.multiplier_timer = 10.0
			SoundManager.play("shield")
	item.queue_free()
	_update_hud()

func _handle_obstacle_hit(item: Node3D) -> void:
	if player.is_invincible:
		return
	if player.has_shield:
		player.has_shield = false
		player.activate_invincibility(1.5)
		_shake_amount = 0.35
		SoundManager.play("hit")
		item.queue_free()
		return
	_trigger_game_over()

func _trigger_game_over() -> void:
	if not is_running:
		return
	is_running = false
	_shake_amount = 0.6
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
			if child.position.z > -28.0:
				child.queue_free()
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

func _on_restart_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().reload_current_scene()

func _on_menu_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

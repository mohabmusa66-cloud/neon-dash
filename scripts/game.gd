extends Node2D

const LANES_X := [180.0, 360.0, 540.0]
const BASE_SPEED := 520.0
const MAX_SPEED := 1150.0
const SPEED_ACCEL := 14.0

@onready var player: Area2D = $Player
@onready var spawn_container: Node2D = $SpawnContainer
@onready var score_label: Label = $UI/HUD/ScoreLabel
@onready var coins_label: Label = $UI/HUD/CoinsLabel
@onready var game_over_panel: Control = $UI/GameOverPanel
@onready var final_score_label: Label = $UI/GameOverPanel/VBox/FinalScoreLabel
@onready var run_coins_label: Label = $UI/GameOverPanel/VBox/RunCoinsLabel
@onready var revive_button: Button = $UI/GameOverPanel/VBox/ReviveButton
@onready var double_coins_button: Button = $UI/GameOverPanel/VBox/DoubleCoinsButton

var current_speed: float = BASE_SPEED
var score: float = 0.0
var run_coins: int = 0
var is_running: bool = true
var used_revive: bool = false
var doubled_coins: bool = false

var _spawn_timer: float = 0.0
var _grid_offset: float = 0.0
var _shake_amount: float = 0.0

func _ready() -> void:
	AdManager.hide_banner() # Never show banner during active gameplay
	game_over_panel.visible = false
	player.hit_obstacle.connect(_on_player_hit)
	player.area_entered.connect(_on_player_pickup)
	_update_hud()

func _process(delta: float) -> void:
	if _shake_amount > 0.0:
		_shake_amount = maxf(0.0, _shake_amount - delta * 25.0)
		position = Vector2(randf_range(-_shake_amount, _shake_amount), randf_range(-_shake_amount, _shake_amount))
	else:
		position = Vector2.ZERO

	if not is_running:
		return

	# Increase speed & score over time
	current_speed = minf(MAX_SPEED, current_speed + SPEED_ACCEL * delta)
	score += (current_speed / BASE_SPEED) * 12.0 * delta

	# Scroll neon grid
	_grid_offset = fmod(_grid_offset + current_speed * delta, 80.0)
	queue_redraw()

	# Spawn waves
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_wave()
		var interval := clampf(1.05 - (current_speed - BASE_SPEED) / 1100.0, 0.42, 1.05)
		_spawn_timer = interval

	_update_hud()

func _spawn_wave() -> void:
	var lane_indices := [0, 1, 2]
	lane_indices.shuffle()

	# Always leave at least 1 lane open or jumpable
	var obstacle_count := 1 if score < 150 else (2 if randf() < 0.55 else 1)
	for i in range(obstacle_count):
		var lane: int = lane_indices[i]
		var kind := 0 if randf() < 0.7 else 1 # 0 = TALL, 1 = LOW
		_create_entity(lane, kind)

	# Spawn a coin or shield in the free lane
	var free_lane: int = lane_indices[obstacle_count]
	if randf() < 0.75:
		var pickup_kind := 3 if randf() < 0.08 else 2 # 8% shield, 92% coin
		_create_entity(free_lane, pickup_kind)

func _create_entity(lane: int, kind_int: int) -> void:
	var entity := Area2D.new()
	entity.set_script(preload("res://scripts/obstacle.gd"))

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(76, 36) if kind_int < 2 else Vector2(44, 44)
	col.shape = shape
	entity.add_child(col)

	entity.position = Vector2(LANES_X[lane], -80.0)
	spawn_container.add_child(entity)
	entity.call("setup", kind_int, current_speed)

func _on_player_pickup(area: Area2D) -> void:
	if area.is_in_group("coins"):
		run_coins += 1
		GameManager.add_coins(1)
		SoundManager.play("coin")
		area.queue_free()
		_update_hud()
	elif area.is_in_group("powerups"):
		player.grant_shield()
		SoundManager.play("shield")
		area.queue_free()

func _on_player_hit() -> void:
	if not is_running:
		return
	is_running = false
	_shake_amount = 16.0
	SoundManager.play("hit")
	_freeze_entities(true)

	var int_score := int(score)
	var is_new_record := GameManager.update_high_score(int_score)

	final_score_label.text = ("NEW BEST! " if is_new_record else "SCORE: ") + str(int_score)
	run_coins_label.text = "COINS EARNED: +" + str(run_coins)

	# Rewarded ad buttons availability
	revive_button.visible = (not used_revive) and AdManager.is_rewarded_ready()
	double_coins_button.visible = (not doubled_coins) and run_coins > 0 and AdManager.is_rewarded_ready()

	game_over_panel.visible = true
	AdManager.show_banner()

	# Show interstitial every N deaths (only if not reviving right away)
	AdManager.record_death_and_maybe_show_interstitial()

func _freeze_entities(frozen: bool) -> void:
	for child in spawn_container.get_children():
		child.set_process(not frozen)

func _update_hud() -> void:
	score_label.text = str(int(score))
	coins_label.text = str(GameManager.coins)

func _on_revive_button_pressed() -> void:
	revive_button.disabled = true
	AdManager.show_rewarded("revive", func():
		used_revive = true
		game_over_panel.visible = false
		AdManager.hide_banner()
		# Clear nearby obstacles so player doesn't die instantly on revive
		for child in spawn_container.get_children():
			if child.position.y > 650.0:
				child.queue_free()
		_freeze_entities(false)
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
	get_tree().reload_current_scene()

func _on_menu_button_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")

func _draw() -> void:
	# Background gradient/dark void
	draw_rect(Rect2(0, 0, 720, 1280), Color(0.05, 0.05, 0.11), true)

	# 3 Neon lane guides
	for x in LANES_X:
		draw_line(Vector2(x, 0), Vector2(x, 1280), Color(0.15, 0.25, 0.45, 0.35), 3.0)

	# Scrolling horizontal grid lines for speed sensation
	var y := _grid_offset
	while y < 1280.0:
		draw_line(Vector2(60, y), Vector2(660, y), Color(0.2, 0.3, 0.55, 0.18), 2.0)
		y += 80.0

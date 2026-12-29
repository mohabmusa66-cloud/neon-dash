extends Area2D

signal hit_obstacle

const LANES_X := [180.0, 360.0, 540.0]
const LANE_SWITCH_SPEED := 18.0
const JUMP_DURATION := 0.55
const JUMP_HEIGHT := 70.0
const SWIPE_THRESHOLD := 45.0

var current_lane: int = 1
var is_jumping: bool = false
var jump_timer: float = 0.0
var is_invincible: bool = false
var has_shield: bool = false
var player_color: Color = Color(0.0, 0.96, 0.83)

var _touch_start: Vector2 = Vector2.ZERO
var _touch_active: bool = false
var _trail_points: Array[Vector2] = []
var _flash_timer: float = 0.0

func _ready() -> void:
	position = Vector2(LANES_X[current_lane], 980.0)
	player_color = GameManager.get_selected_skin_color()
	area_entered.connect(_on_area_entered)

func _process(delta: float) -> void:
	# Smooth horizontal lane interpolation
	var target_x: float = LANES_X[current_lane]
	position.x = lerpf(position.x, target_x, clampf(delta * LANE_SWITCH_SPEED, 0.0, 1.0))

	# Jump arc
	if is_jumping:
		jump_timer += delta
		var t := jump_timer / JUMP_DURATION
		if t >= 1.0:
			is_jumping = false
			jump_timer = 0.0
			scale = Vector2.ONE
		else:
			# Parabolic scale/lift to simulate 3D jump height in top-down/2.5D view
			var arc := sin(t * PI)
			var s := 1.0 + arc * 0.45
			scale = Vector2(s, s)

	# Invincibility blink
	if is_invincible:
		_flash_timer += delta * 18.0
		modulate.a = 0.35 + 0.65 * absf(sin(_flash_timer))
	else:
		modulate.a = 1.0

	# Update neon trail
	_trail_points.push_front(position)
	if _trail_points.size() > 12:
		_trail_points.pop_back()

	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	# Keyboard support for PC testing
	if event.is_action_pressed("ui_left"):
		move_lane(-1)
	elif event.is_action_pressed("ui_right"):
		move_lane(1)
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_accept"):
		jump()

	# Touch / Mouse swipe & tap support for Mobile
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_start = event.position
			_touch_active = true
		elif _touch_active:
			_handle_touch_release(event.position)
			_touch_active = false
	elif event is InputEventScreenDrag and _touch_active:
		var diff: Vector2 = event.position - _touch_start
		if diff.length() >= SWIPE_THRESHOLD:
			_process_swipe(diff)
			_touch_active = false

func _handle_touch_release(end_pos: Vector2) -> void:
	var diff := end_pos - _touch_start
	if diff.length() >= SWIPE_THRESHOLD:
		_process_swipe(diff)
	else:
		# Tap left half or right half of screen to switch lanes quickly
		var screen_mid := get_viewport_rect().size.x * 0.5
		if end_pos.x < screen_mid:
			move_lane(-1)
		else:
			move_lane(1)

func _process_swipe(diff: Vector2) -> void:
	if absf(diff.x) > absf(diff.y):
		if diff.x < 0:
			move_lane(-1)
		else:
			move_lane(1)
	elif diff.y < 0:
		jump()

func move_lane(dir: int) -> void:
	var next_lane := clampi(current_lane + dir, 0, LANES_X.size() - 1)
	if next_lane != current_lane:
		current_lane = next_lane

func jump() -> void:
	if not is_jumping:
		is_jumping = true
		jump_timer = 0.0
		SoundManager.play("jump")

func activate_invincibility(duration: float = 2.5) -> void:
	is_invincible = true
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self):
		is_invincible = false

func grant_shield() -> void:
	has_shield = true

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("obstacles"):
		# Low obstacles can be jumped over!
		if area.get("is_low_obstacle") == true and is_jumping:
			return
		if is_invincible:
			return
		if has_shield:
			has_shield = false
			activate_invincibility(1.2)
			area.queue_free()
			return
		hit_obstacle.emit()

func _draw() -> void:
	# Draw glowing trail in local coordinates
	for i in range(1, _trail_points.size()):
		var local_pt := _trail_points[i] - position
		var alpha := (1.0 - float(i) / _trail_points.size()) * 0.4
		var radius := 24.0 * (1.0 - float(i) / _trail_points.size())
		draw_circle(local_pt, radius, Color(player_color.r, player_color.g, player_color.b, alpha))

	# Outer glow
	draw_circle(Vector2.ZERO, 34.0, Color(player_color.r, player_color.g, player_color.b, 0.22))

	# Ship / Runner triangle
	var pts := PackedVector2Array([
		Vector2(0, -34),
		Vector2(28, 26),
		Vector2(0, 14),
		Vector2(-28, 26)
	])
	draw_colored_polygon(pts, player_color)
	draw_polyline(pts + PackedVector2Array([pts[0]]), Color.WHITE, 2.5)

	# Shield bubble
	if has_shield:
		draw_arc(Vector2.ZERO, 44.0, 0, TAU, 32, Color(0.3, 0.85, 1.0, 0.85), 3.5)

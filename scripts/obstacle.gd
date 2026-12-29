extends Area2D

enum Kind { TALL_BARRIER, LOW_BARRIER, COIN, SHIELD }

@export var kind: Kind = Kind.TALL_BARRIER
var speed: float = 520.0
var is_low_obstacle: bool = false
var _pulse: float = 0.0

func setup(p_kind: Kind, p_speed: float) -> void:
	kind = p_kind
	speed = p_speed
	is_low_obstacle = (kind == Kind.LOW_BARRIER)

	if kind == Kind.TALL_BARRIER or kind == Kind.LOW_BARRIER:
		add_to_group("obstacles")
	elif kind == Kind.COIN:
		add_to_group("coins")
	elif kind == Kind.SHIELD:
		add_to_group("powerups")

func _process(delta: float) -> void:
	position.y += speed * delta
	_pulse += delta * 6.0
	queue_redraw()
	if position.y > 1400.0:
		queue_free()

func _draw() -> void:
	match kind:
		Kind.TALL_BARRIER:
			# Red/Orange tall neon barrier (must switch lane)
			var rect := Rect2(-48, -28, 96, 56)
			draw_rect(rect, Color(1.0, 0.18, 0.35, 0.9), true)
			draw_rect(rect, Color(1.0, 0.6, 0.7), false, 3.0)
			# Hazard stripes
			draw_line(Vector2(-32, -20), Vector2(32, 20), Color(1.0, 0.85, 0.85, 0.5), 3.0)
			draw_line(Vector2(32, -20), Vector2(-32, 20), Color(1.0, 0.85, 0.85, 0.5), 3.0)

		Kind.LOW_BARRIER:
			# Yellow/Amber low laser (can jump over OR switch lane)
			var rect := Rect2(-52, -12, 104, 24)
			draw_rect(rect, Color(1.0, 0.65, 0.0, 0.95), true)
			draw_rect(rect, Color(1.0, 0.95, 0.5), false, 2.5)

		Kind.COIN:
			# Spinning/pulsing gold coin
			var r := 20.0 + sin(_pulse) * 2.5
			draw_circle(Vector2.ZERO, r + 6.0, Color(1.0, 0.85, 0.1, 0.25))
			draw_circle(Vector2.ZERO, r, Color(1.0, 0.84, 0.15))
			draw_arc(Vector2.ZERO, r * 0.6, 0, TAU, 20, Color(1.0, 0.98, 0.7), 2.5)

		Kind.SHIELD:
			# Cyan shield power-up
			var r := 22.0 + sin(_pulse) * 2.0
			draw_circle(Vector2.ZERO, r + 8.0, Color(0.2, 0.85, 1.0, 0.25))
			draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(0.3, 0.9, 1.0), 4.0)
			draw_circle(Vector2.ZERO, r * 0.45, Color(0.8, 0.98, 1.0))

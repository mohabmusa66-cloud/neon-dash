class_name UIStyler
extends RefCounted

## Applies crisp, rounded mobile-game StyleBoxFlat styling to UI controls at runtime

static func style_panel(panel: PanelContainer, bg_color: Color = Color(0.08, 0.11, 0.22, 0.94), border_color: Color = Color(0.0, 0.85, 0.9, 0.85)) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(22)
	sb.shadow_color = Color(0, 0, 0, 0.55)
	sb.shadow_size = 12
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", sb)

static func style_button(btn: Button, base_color: Color = Color(0.14, 0.24, 0.48), radius: int = 16) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = base_color
	normal.border_color = base_color.lightened(0.35)
	normal.set_border_width_all(2)
	normal.border_width_bottom = 6
	normal.set_corner_radius_all(radius)
	normal.shadow_color = Color(0, 0, 0, 0.35)
	normal.shadow_size = 6

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = base_color.lightened(0.12)

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = base_color.darkened(0.15)
	pressed.border_width_bottom = 2

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.18, 0.2, 0.26, 0.7)
	disabled.border_color = Color(0.3, 0.32, 0.38, 0.5)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)

static func style_progress_bar(bar: ProgressBar, fill_color: Color = Color(0.0, 0.94, 0.78)) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.08, 0.1, 0.18, 0.85)
	bg.set_corner_radius_all(10)
	bg.set_border_width_all(2)
	bg.border_color = Color(1, 1, 1, 0.35)

	var fg := StyleBoxFlat.new()
	fg.bg_color = fill_color
	fg.set_corner_radius_all(8)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fg)

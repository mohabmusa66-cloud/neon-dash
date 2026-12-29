extends Control

@onready var hero_stage: Node3D = $HeroViewportContainer/HeroViewport/HeroStage
@onready var high_score_label: Label = $TopBar/HighScoreLabel
@onready var coins_label: Label = $TopBar/CoinsLabel
@onready var play_button: Button = $BottomDock/VBox/PlayButton
@onready var char_button: Button = $BottomDock/VBox/Row1/CharButton
@onready var char_move_label: Label = $BottomDock/VBox/CharMoveLabel
@onready var daily_button: Button = $BottomDock/VBox/Row2/DailyButton
@onready var missions_button: Button = $BottomDock/VBox/Row2/MissionsButton

# Panels
@onready var char_panel: PanelContainer = $CharPanel
@onready var char_list: VBoxContainer = $CharPanel/VBox/Scroll/CharList
@onready var upgrades_panel: PanelContainer = $UpgradesPanel
@onready var upgrades_list: VBoxContainer = $UpgradesPanel/VBox/UpgradesList
@onready var daily_panel: PanelContainer = $DailyPanel
@onready var daily_amount_label: Label = $DailyPanel/VBox/AmountLabel
@onready var daily_claim_btn: Button = $DailyPanel/VBox/ClaimButton
@onready var daily_double_btn: Button = $DailyPanel/VBox/DoubleClaimButton
@onready var missions_panel: PanelContainer = $MissionsPanel
@onready var missions_list: VBoxContainer = $MissionsPanel/VBox/MissionsList
@onready var levels_panel: PanelContainer = $LevelsPanel
@onready var levels_grid: GridContainer = $LevelsPanel/VBox/Scroll/LevelsGrid

# Settings & Developer Panels
@onready var settings_panel: PanelContainer = $SettingsPanel
@onready var sound_toggle_btn: Button = $SettingsPanel/VBox/SoundToggleButton
@onready var dev_password_panel: PanelContainer = $DevPasswordPanel
@onready var dev_password_input: LineEdit = $DevPasswordPanel/VBox/PasswordInput
@onready var dev_password_error: Label = $DevPasswordPanel/VBox/ErrorLabel
@onready var dev_panel: PanelContainer = $DevPanel
@onready var ad_link_input: LineEdit = $DevPanel/VBox/AdLinkInput
@onready var banner_id_input: LineEdit = $DevPanel/VBox/BannerIdInput
@onready var interstitial_id_input: LineEdit = $DevPanel/VBox/InterstitialIdInput
@onready var rewarded_id_input: LineEdit = $DevPanel/VBox/RewardedIdInput
@onready var real_ads_check: CheckButton = $DevPanel/VBox/RealAdsCheck
@onready var dev_status_label: Label = $DevPanel/VBox/StatusLabel

var _preview_hero: Node3D = null
var _sway_time: float = 0.0
var _player_script := preload("res://scripts/player_3d.gd")
var _track_item_script := preload("res://scripts/track_item_3d.gd")

func _ready() -> void:
	SoundManager.stop_music()
	AdManager.show_banner()
	_apply_pro_ui_styles()
	char_panel.visible = false
	upgrades_panel.visible = false
	daily_panel.visible = false
	missions_panel.visible = false
	levels_panel.visible = false
	settings_panel.visible = false
	dev_password_panel.visible = false
	dev_panel.visible = false

	_build_menu_subway_station()
	_spawn_3d_hero_preview()
	_refresh_stats()
	_populate_characters()
	_populate_upgrades()
	_populate_missions()
	_populate_levels()
	_update_sound_button()

	GameManager.coins_changed.connect(func(_c): _refresh_stats(); _populate_upgrades(); _populate_missions())
	GameManager.character_selected.connect(func(_s): _refresh_stats(); _populate_characters(); _spawn_3d_hero_preview())
	GameManager.level_unlocked.connect(func(_m): _populate_levels())

func _build_menu_subway_station() -> void:
	var vp := $HeroViewportContainer/HeroViewport
	# Textured Subway Track Bed
	var track := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12.0, 90.0)
	track.mesh = pm
	track.position = Vector3(0, 0, -35.0)
	track.material_override = CartoonStyle.make_mat(Color(0.55, 0.55, 0.58), 0.9, 0.0, 0.0, false, preload("res://assets/textures/ballast.png"), Vector2(3.0, 22.0))
	vp.add_child(track)

	# Sidewalks & Buildings
	var sw_mat := CartoonStyle.make_mat(Color(0.85, 0.88, 0.92), 0.9, 0.0, 0.0, false, preload("res://assets/textures/sidewalk.png"), Vector2(2.0, 20.0))
	var b1_mat := CartoonStyle.make_mat(Color.WHITE, 0.9, 0.0, 0.0, false, preload("res://assets/textures/building_1.png"), Vector2(1.5, 2.5))
	var b2_mat := CartoonStyle.make_mat(Color.WHITE, 0.9, 0.0, 0.0, false, preload("res://assets/textures/building_2.png"), Vector2(1.5, 2.5))
	for side in [-1.0, 1.0]:
		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(10.0, 0.35, 90.0)
		sw.mesh = swm
		sw.material_override = sw_mat
		sw.position = Vector3(side * 10.5, 0.16, -35.0)
		vp.add_child(sw)
		for z in [-8.0, -18.0, -28.0, -38.0]:
			var b := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(5.5, 16.0, 7.5)
			b.mesh = bm
			b.material_override = b1_mat if side < 0 else b2_mat
			b.position = Vector3(side * 9.5, 8.0, z)
			vp.add_child(b)

	# Metallic Rails
	var rail_mat := CartoonStyle.make_mat(Color(0.82, 0.88, 0.95))
	for lx in [-3.0, 0.0, 3.0]:
		for ox in [-0.85, 0.85]:
			var r := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(0.1, 0.08, 90.0)
			r.mesh = rbm
			r.material_override = rail_mat
			r.position = Vector3(lx + ox, 0.04, -35.0)
			vp.add_child(r)

	# Parked Subway Trains behind the Hero!
	for t_info in [{"lane": 0, "x": -3.0, "z": -10.5}, {"lane": 2, "x": 3.0, "z": -14.0}]:
		var tr := Node3D.new()
		tr.set_script(_track_item_script)
		vp.add_child(tr)
		tr.call("setup", 0, t_info["lane"], Vector3(t_info["x"], 0, t_info["z"]))

func _apply_pro_ui_styles() -> void:
	for p in [char_panel, upgrades_panel, daily_panel, missions_panel, levels_panel, settings_panel, dev_password_panel, dev_panel]:
		UIStyler.style_panel(p)
	UIStyler.style_button(play_button, Color(0.0, 0.68, 0.55), 22)
	UIStyler.style_button(char_button, Color(0.22, 0.34, 0.72), 16)
	UIStyler.style_button($BottomDock/VBox/Row1/LevelsButton, Color(0.24, 0.32, 0.6), 16)
	UIStyler.style_button($BottomDock/VBox/Row1/UpgradesButton, Color(0.18, 0.42, 0.72), 16)
	UIStyler.style_button(daily_button, Color(0.16, 0.56, 0.34), 16)
	UIStyler.style_button(missions_button, Color(0.45, 0.24, 0.68), 16)
	UIStyler.style_button($BottomDock/VBox/Row2/FreeCoinsButton, Color(0.75, 0.5, 0.08), 16)
	UIStyler.style_button($TopBar/SettingsButton, Color(0.18, 0.24, 0.4), 14)

func _spawn_3d_hero_preview() -> void:
	if _preview_hero and is_instance_valid(_preview_hero):
		_preview_hero.queue_free()
	_preview_hero = Node3D.new()
	_preview_hero.set_script(_player_script)
	hero_stage.add_child(_preview_hero)
	_preview_hero.set_process_unhandled_input(false)
	_preview_hero.position = Vector3(0, 0, 0)
	_preview_hero.rotation.y = PI # Face toward the camera (+Z)!

func _process(delta: float) -> void:
	_sway_time += delta
	if _preview_hero and is_instance_valid(_preview_hero):
		_preview_hero.position.x = 0.0
		_preview_hero.update_player(delta, 0.65, 0.0)
		_preview_hero.rotation.y = PI + sin(_sway_time * 1.2) * 0.42

func _refresh_stats() -> void:
	high_score_label.text = "BEST SCORE: " + str(GameManager.high_score)
	coins_label.text = "COINS: " + str(GameManager.coins)
	var lvl_cfg := GameManager.get_level_config(GameManager.current_level)
	var biome: Dictionary = lvl_cfg["biome"]
	play_button.text = "PLAY LVL " + str(GameManager.current_level) + " (" + str(biome["name"]) + ")"
	var ch := GameManager.get_selected_character()
	char_button.text = "HEROES (7)"
	char_move_label.text = str(ch["name"]) + "  •  " + str(ch["move"])
	if GameManager.can_claim_daily():
		daily_button.text = "DAILY GIFT!"
	else:
		daily_button.text = "DAILY (OK)"

func _populate_characters() -> void:
	for child in char_list.get_children():
		child.queue_free()

	for cid in GameManager.CHARACTERS.keys():
		var info: Dictionary = GameManager.CHARACTERS[cid]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 74)
		btn.add_theme_font_size_override("font_size", 21)
		var is_sel: bool = (cid == GameManager.selected_character)
		var prefix := "[ACTIVE] " if is_sel else ""
		btn.text = prefix + str(info["name"]) + "\n" + str(info["move"])
		UIStyler.style_button(btn, info["color"].darkened(0.25), 14)
		btn.disabled = is_sel
		btn.pressed.connect(func():
			SoundManager.play("click")
			GameManager.select_character(cid)
			char_panel.visible = false
		)
		char_list.add_child(btn)

func _populate_upgrades() -> void:
	for child in upgrades_list.get_children():
		child.queue_free()

	var items := [
		{"key": "magnet", "label": "Coin Magnet", "val": str(GameManager.get_magnet_duration()) + "s"},
		{"key": "multiplier", "label": "2X Score", "val": str(GameManager.get_multiplier_duration()) + "s"},
		{"key": "shield", "label": "Shield Safe", "val": str(GameManager.get_shield_invincibility()) + "s"}
	]
	for it in items:
		var k: String = it["key"]
		var lvl := GameManager.get_upgrade_level(k)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 72)
		btn.add_theme_font_size_override("font_size", 21)
		UIStyler.style_button(btn, Color(0.14, 0.34, 0.62), 14)
		if lvl >= GameManager.MAX_UPGRADE_LEVEL:
			btn.text = it["label"] + " (MAX Lv.5 • " + it["val"] + ")"
			btn.disabled = true
		else:
			var cost := GameManager.get_upgrade_cost(k)
			btn.text = it["label"] + " Lv." + str(lvl) + " (" + it["val"] + ")\nUPGRADE - " + str(cost) + " Coins"
			btn.disabled = (GameManager.coins < cost)
		btn.pressed.connect(func():
			if GameManager.upgrade_powerup(k):
				SoundManager.play("coin")
				_populate_upgrades()
		)
		upgrades_list.add_child(btn)

func _populate_missions() -> void:
	for child in missions_list.get_children():
		child.queue_free()

	var m_defs := [
		{"id": "coins", "title": "Collect 50 Coins", "prog": GameManager.mission_coins, "goal": 50, "claimed": GameManager.mission_coins_claimed, "reward": 100},
		{"id": "nearmiss", "title": "10 Near-Misses", "prog": GameManager.mission_nearmiss, "goal": 10, "claimed": GameManager.mission_nearmiss_claimed, "reward": 120},
		{"id": "jumps", "title": "Jump 20 Times", "prog": GameManager.mission_jumps, "goal": 20, "claimed": GameManager.mission_jumps_claimed, "reward": 80}
	]
	for m in m_defs:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 74)
		btn.add_theme_font_size_override("font_size", 20)
		var mid: String = m["id"]
		if m["claimed"]:
			btn.text = m["title"] + "  [CLAIMED]"
			btn.disabled = true
			UIStyler.style_button(btn, Color(0.2, 0.24, 0.3), 14)
		elif m["prog"] >= m["goal"]:
			btn.text = m["title"] + "  (READY!)\nCLAIM +" + str(m["reward"]) + " COINS"
			UIStyler.style_button(btn, Color(0.15, 0.62, 0.32), 14)
		else:
			btn.text = m["title"] + " (" + str(m["prog"]) + "/" + str(m["goal"]) + ")\nReward: +" + str(m["reward"]) + " Coins"
			btn.disabled = true
			UIStyler.style_button(btn, Color(0.2, 0.28, 0.48), 14)
		btn.pressed.connect(func():
			if GameManager.claim_mission(mid) > 0:
				SoundManager.play("win")
				_populate_missions()
		)
		missions_list.add_child(btn)

func _populate_levels() -> void:
	for child in levels_grid.get_children():
		child.queue_free()

	for lvl in range(1, GameManager.MAX_LEVELS + 1):
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(88, 64)
		btn.add_theme_font_size_override("font_size", 22)
		var unlocked: bool = (lvl <= GameManager.max_unlocked_level)
		var cfg := GameManager.get_level_config(lvl)
		var biome: Dictionary = cfg["biome"]
		if unlocked:
			btn.text = str(lvl)
			UIStyler.style_button(btn, biome["curb"].darkened(0.25), 12)
			btn.pressed.connect(func():
				SoundManager.play("click")
				GameManager.current_level = lvl
				GameManager.save_data()
				levels_panel.visible = false
				_refresh_stats()
			)
		else:
			btn.text = "🔒" + str(lvl)
			btn.disabled = true
			UIStyler.style_button(btn, Color(0.18, 0.2, 0.28), 12)
		levels_grid.add_child(btn)

func _on_play_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_char_button_pressed() -> void:
	SoundManager.play("click")
	char_panel.visible = true

func _on_close_char_button_pressed() -> void:
	SoundManager.play("click")
	char_panel.visible = false

func _on_levels_button_pressed() -> void:
	SoundManager.play("click")
	_populate_levels()
	levels_panel.visible = true

func _on_close_levels_button_pressed() -> void:
	SoundManager.play("click")
	levels_panel.visible = false

func _on_upgrades_button_pressed() -> void:
	SoundManager.play("click")
	_populate_upgrades()
	upgrades_panel.visible = true

func _on_close_upgrades_button_pressed() -> void:
	SoundManager.play("click")
	upgrades_panel.visible = false

func _on_missions_button_pressed() -> void:
	SoundManager.play("click")
	_populate_missions()
	missions_panel.visible = true

func _on_close_missions_button_pressed() -> void:
	SoundManager.play("click")
	missions_panel.visible = false

func _on_daily_button_pressed() -> void:
	SoundManager.play("click")
	var can_claim := GameManager.can_claim_daily()
	var amt := GameManager.get_daily_reward_amount()
	daily_amount_label.text = ("TODAY'S GIFT: +" + str(amt) + " COINS") if can_claim else "COME BACK TOMORROW!"
	daily_claim_btn.disabled = not can_claim
	daily_double_btn.disabled = (not can_claim) or (not AdManager.is_rewarded_ready())
	daily_panel.visible = true

func _on_claim_daily_button_pressed() -> void:
	SoundManager.play("coin")
	GameManager.claim_daily(1)
	daily_panel.visible = false
	_refresh_stats()

func _on_double_claim_button_pressed() -> void:
	daily_double_btn.disabled = true
	AdManager.show_rewarded("daily_2x", func():
		SoundManager.play("coin")
		GameManager.claim_daily(2)
		daily_panel.visible = false
		_refresh_stats()
	)

func _on_close_daily_button_pressed() -> void:
	SoundManager.play("click")
	daily_panel.visible = false

func _on_free_coins_button_pressed() -> void:
	SoundManager.play("click")
	AdManager.show_rewarded("free_coins", func():
		GameManager.add_coins(50)
	)

func _update_sound_button() -> void:
	sound_toggle_btn.text = "SOUND: " + ("ON" if GameManager.sound_enabled else "OFF")

func _on_settings_button_pressed() -> void:
	SoundManager.play("click")
	_update_sound_button()
	settings_panel.visible = true

func _on_close_settings_button_pressed() -> void:
	SoundManager.play("click")
	settings_panel.visible = false

func _on_sound_toggle_button_pressed() -> void:
	GameManager.sound_enabled = not GameManager.sound_enabled
	GameManager.save_data()
	_update_sound_button()
	SoundManager.play("click")

func _on_developer_button_pressed() -> void:
	SoundManager.play("click")
	settings_panel.visible = false
	dev_password_input.text = ""
	dev_password_error.text = ""
	dev_password_panel.visible = true
	dev_password_input.grab_focus()

func _on_cancel_password_button_pressed() -> void:
	SoundManager.play("click")
	dev_password_panel.visible = false
	settings_panel.visible = true

func _on_unlock_dev_button_pressed() -> void:
	SoundManager.play("click")
	if dev_password_input.text == GameManager.dev_password:
		dev_password_panel.visible = false
		_load_dev_fields()
		dev_panel.visible = true
	else:
		dev_password_error.text = "Wrong password!"

func _load_dev_fields() -> void:
	ad_link_input.text = GameManager.ad_link
	banner_id_input.text = GameManager.admob_banner_id
	interstitial_id_input.text = GameManager.admob_interstitial_id
	rewarded_id_input.text = GameManager.admob_rewarded_id
	real_ads_check.button_pressed = GameManager.use_real_ads
	dev_status_label.text = ""

func _on_save_dev_button_pressed() -> void:
	SoundManager.play("click")
	GameManager.ad_link = ad_link_input.text.strip_edges()
	GameManager.admob_banner_id = banner_id_input.text.strip_edges()
	GameManager.admob_interstitial_id = interstitial_id_input.text.strip_edges()
	GameManager.admob_rewarded_id = rewarded_id_input.text.strip_edges()
	GameManager.use_real_ads = real_ads_check.button_pressed
	GameManager.save_data()
	dev_status_label.text = "Saved!"

func _on_close_dev_button_pressed() -> void:
	SoundManager.play("click")
	dev_panel.visible = false

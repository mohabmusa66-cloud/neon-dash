extends Control

@onready var high_score_label: Label = $CenterBox/VBox/HighScoreLabel
@onready var coins_label: Label = $TopBar/CoinsLabel
@onready var shop_panel: PanelContainer = $ShopPanel
@onready var skin_list: VBoxContainer = $ShopPanel/VBox/SkinList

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

func _ready() -> void:
	AdManager.show_banner()
	shop_panel.visible = false
	settings_panel.visible = false
	dev_password_panel.visible = false
	dev_panel.visible = false
	_refresh_stats()
	_populate_shop()
	_update_sound_button()
	GameManager.coins_changed.connect(func(_c): _refresh_stats(); _populate_shop())
	GameManager.skin_selected.connect(func(_s): _populate_shop())

func _refresh_stats() -> void:
	high_score_label.text = "BEST SCORE: " + str(GameManager.high_score)
	coins_label.text = "COINS: " + str(GameManager.coins)

func _update_sound_button() -> void:
	sound_toggle_btn.text = "SOUND: " + ("ON" if GameManager.sound_enabled else "OFF")

func _populate_shop() -> void:
	for child in skin_list.get_children():
		child.queue_free()

	for skin_id in GameManager.SKINS.keys():
		var info: Dictionary = GameManager.SKINS[skin_id]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 64)
		btn.add_theme_font_size_override("font_size", 24)

		var is_unlocked: bool = skin_id in GameManager.unlocked_skins
		var is_selected: bool = (skin_id == GameManager.selected_skin)

		if is_selected:
			btn.text = info["name"] + "  [EQUIPPED]"
			btn.disabled = true
		elif is_unlocked:
			btn.text = info["name"] + "  [SELECT]"
		else:
			btn.text = info["name"] + "  -  " + str(info["price"]) + " Coins"

		btn.modulate = info["color"]
		btn.pressed.connect(func():
			SoundManager.play("click")
			GameManager.unlock_skin(skin_id)
		)
		skin_list.add_child(btn)

func _on_play_button_pressed() -> void:
	SoundManager.play("click")
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_shop_button_pressed() -> void:
	SoundManager.play("click")
	shop_panel.visible = true

func _on_close_shop_button_pressed() -> void:
	SoundManager.play("click")
	shop_panel.visible = false

func _on_free_coins_button_pressed() -> void:
	SoundManager.play("click")
	AdManager.show_rewarded("free_coins", func():
		GameManager.add_coins(50)
	)

# ==============================================================================
# SETTINGS & DEVELOPER OPTIONS (PASSWORD PROTECTED)
# ==============================================================================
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

extends Node

signal coins_changed(new_total: int)
signal high_score_changed(new_high: int)
signal skin_unlocked(skin_id: String)
signal skin_selected(skin_id: String)

const SAVE_PATH := "user://save_data.cfg"

var coins: int = 0
var high_score: int = 0
var total_runs: int = 0
var selected_skin: String = "cyan"
var unlocked_skins: Array[String] = ["cyan"]
var sound_enabled: bool = true

# Developer & Ad Configuration (persisted locally)
var dev_password: String = "mohab2026"
var ad_link: String = ""
var admob_banner_id: String = "ca-app-pub-3940256099942544/6300978111"
var admob_interstitial_id: String = "ca-app-pub-3940256099942544/1033173712"
var admob_rewarded_id: String = "ca-app-pub-3940256099942544/5224354917"
var use_real_ads: bool = false

# Skin catalog: id -> {name, color, price}
const SKINS := {
	"cyan": {"name": "Neon Cyan", "color": Color(0.0, 0.96, 0.83), "price": 0},
	"magenta": {"name": "Cyber Pink", "color": Color(1.0, 0.2, 0.65), "price": 100},
	"gold": {"name": "Solar Gold", "color": Color(1.0, 0.82, 0.15), "price": 250},
	"violet": {"name": "Ultra Violet", "color": Color(0.65, 0.3, 1.0), "price": 500},
	"emerald": {"name": "Matrix Green", "color": Color(0.2, 1.0, 0.45), "price": 800},
}

func _ready() -> void:
	load_data()

func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	coins_changed.emit(coins)
	save_data()

func spend_coins(amount: int) -> bool:
	if coins < amount:
		return false
	coins -= amount
	coins_changed.emit(coins)
	save_data()
	return true

func update_high_score(score: int) -> bool:
	total_runs += 1
	var is_new_record := false
	if score > high_score:
		high_score = score
		high_score_changed.emit(high_score)
		is_new_record = true
	save_data()
	return is_new_record

func unlock_skin(skin_id: String) -> bool:
	if not SKINS.has(skin_id):
		return false
	if skin_id in unlocked_skins:
		select_skin(skin_id)
		return true
	var price: int = SKINS[skin_id]["price"]
	if spend_coins(price):
		unlocked_skins.append(skin_id)
		selected_skin = skin_id
		skin_unlocked.emit(skin_id)
		skin_selected.emit(skin_id)
		save_data()
		return true
	return false

func select_skin(skin_id: String) -> void:
	if skin_id in unlocked_skins:
		selected_skin = skin_id
		skin_selected.emit(skin_id)
		save_data()

func get_selected_skin_color() -> Color:
	if SKINS.has(selected_skin):
		return SKINS[selected_skin]["color"]
	return SKINS["cyan"]["color"]

func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "coins", coins)
	config.set_value("player", "high_score", high_score)
	config.set_value("player", "total_runs", total_runs)
	config.set_value("player", "selected_skin", selected_skin)
	config.set_value("player", "unlocked_skins", unlocked_skins)
	config.set_value("settings", "sound_enabled", sound_enabled)
	config.set_value("developer", "dev_password", dev_password)
	config.set_value("developer", "ad_link", ad_link)
	config.set_value("developer", "admob_banner_id", admob_banner_id)
	config.set_value("developer", "admob_interstitial_id", admob_interstitial_id)
	config.set_value("developer", "admob_rewarded_id", admob_rewarded_id)
	config.set_value("developer", "use_real_ads", use_real_ads)
	config.save(SAVE_PATH)

func load_data() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	coins = config.get_value("player", "coins", 0)
	high_score = config.get_value("player", "high_score", 0)
	total_runs = config.get_value("player", "total_runs", 0)
	selected_skin = config.get_value("player", "selected_skin", "cyan")
	var saved_skins: Array = config.get_value("player", "unlocked_skins", ["cyan"])
	unlocked_skins.clear()
	for s in saved_skins:
		unlocked_skins.append(str(s))
	if not ("cyan" in unlocked_skins):
		unlocked_skins.append("cyan")
	sound_enabled = config.get_value("settings", "sound_enabled", true)
	dev_password = config.get_value("developer", "dev_password", "mohab2026")
	ad_link = config.get_value("developer", "ad_link", "")
	admob_banner_id = config.get_value("developer", "admob_banner_id", admob_banner_id)
	admob_interstitial_id = config.get_value("developer", "admob_interstitial_id", admob_interstitial_id)
	admob_rewarded_id = config.get_value("developer", "admob_rewarded_id", admob_rewarded_id)
	use_real_ads = config.get_value("developer", "use_real_ads", false)

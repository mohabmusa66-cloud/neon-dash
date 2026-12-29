extends Node

signal coins_changed(new_total: int)
signal high_score_changed(new_high: int)
signal character_selected(char_id: String)
signal level_unlocked(max_lvl: int)

const SAVE_PATH := "user://save_data.cfg"
const MAX_LEVELS := 50

var coins: int = 0
var high_score: int = 0
var total_runs: int = 0
var selected_character: String = "fox"
var current_level: int = 1
var max_unlocked_level: int = 1
var sound_enabled: bool = true

# Power-up Upgrades (Lv 1..5)
var magnet_level: int = 1
var multiplier_level: int = 1
var shield_level: int = 1
const MAX_UPGRADE_LEVEL := 5

# Daily Reward tracking
var last_daily_day: int = -1
var daily_streak: int = 0

# Missions tracking
var mission_coins: int = 0
var mission_nearmiss: int = 0
var mission_jumps: int = 0
var mission_coins_claimed: bool = false
var mission_nearmiss_claimed: bool = false
var mission_jumps_claimed: bool = false

# Developer & Ad Configuration (persisted locally)
var dev_password: String = "mohab2026"
var ad_link: String = ""
var admob_banner_id: String = "ca-app-pub-3940256099942544/6300978111"
var admob_interstitial_id: String = "ca-app-pub-3940256099942544/1033173712"
var admob_rewarded_id: String = "ca-app-pub-3940256099942544/5224354917"
var use_real_ads: bool = false

# 7 Fun Anthropomorphic Animal Heroes (Humanoid Body + Distinct Outfit & Animal Head/Tail)
const CHARACTERS := {
	"fox": {
		"name": "Foxy (Skater Fox)",
		"move": "360 Front-Flip Jump",
		"fur": Color(0.98, 0.48, 0.14),
		"color": Color(0.0, 0.88, 0.82),
		"accent": Color(1.0, 0.25, 0.28)
	},
	"cat": {
		"name": "Luna (Ninja Cat)",
		"move": "Cyclone Spin & Ninja Run",
		"fur": Color(0.96, 0.82, 0.9),
		"color": Color(0.18, 0.15, 0.3),
		"accent": Color(1.0, 0.28, 0.65)
	},
	"panda": {
		"name": "Po (Varsity Panda)",
		"move": "Power-Bounce Jump",
		"fur": Color(0.96, 0.96, 0.98),
		"color": Color(1.0, 0.78, 0.12),
		"accent": Color(0.12, 0.12, 0.16)
	},
	"wolf": {
		"name": "Fang (Hero Wolf)",
		"move": "Hero Cape Fly & Corkscrew",
		"fur": Color(0.55, 0.66, 0.82),
		"color": Color(0.45, 0.2, 0.92),
		"accent": Color(1.0, 0.84, 0.15)
	},
	"bunny": {
		"name": "Hoppy (Sport Bunny)",
		"move": "Ear-Flap High Glide",
		"fur": Color(0.76, 0.9, 1.0),
		"color": Color(1.0, 0.46, 0.12),
		"accent": Color(1.0, 0.55, 0.72)
	},
	"lion": {
		"name": "Simba (King Lion)",
		"move": "Royal Leap & Mane Dash",
		"fur": Color(0.95, 0.68, 0.22),
		"color": Color(0.16, 0.68, 0.36),
		"accent": Color(0.68, 0.28, 0.08)
	},
	"frog": {
		"name": "Ribbit (Hip-Hop Frog)",
		"move": "Super Frog-Hop Stretch",
		"fur": Color(0.35, 0.9, 0.28),
		"color": Color(0.92, 0.22, 0.26),
		"accent": Color(1.0, 0.86, 0.18)
	}
}

# 5 Distinct Visual Biomes across the 50 Levels
const BIOMES := [
	{
		"name": "Sunny City",
		"sky_top": Color(0.16, 0.52, 0.94),
		"sky_horizon": Color(0.62, 0.88, 0.98),
		"fog": Color(0.62, 0.86, 0.98),
		"ground": Color(0.24, 0.26, 0.32),
		"sidewalk": Color(0.58, 0.62, 0.7),
		"curb": Color(0.98, 0.78, 0.16),
		"buildings": [Color(0.95, 0.45, 0.38), Color(0.32, 0.68, 0.92), Color(0.96, 0.78, 0.3), Color(0.42, 0.82, 0.62)]
	},
	{
		"name": "Sunset Canyon",
		"sky_top": Color(0.45, 0.18, 0.52),
		"sky_horizon": Color(1.0, 0.55, 0.28),
		"fog": Color(0.95, 0.58, 0.36),
		"ground": Color(0.32, 0.22, 0.18),
		"sidewalk": Color(0.76, 0.52, 0.35),
		"curb": Color(1.0, 0.85, 0.3),
		"buildings": [Color(0.88, 0.42, 0.24), Color(0.95, 0.64, 0.25), Color(0.65, 0.28, 0.38), Color(0.85, 0.55, 0.42)]
	},
	{
		"name": "Cyber Neon Night",
		"sky_top": Color(0.03, 0.04, 0.14),
		"sky_horizon": Color(0.18, 0.08, 0.38),
		"fog": Color(0.12, 0.08, 0.28),
		"ground": Color(0.08, 0.09, 0.16),
		"sidewalk": Color(0.15, 0.18, 0.3),
		"curb": Color(0.0, 0.95, 0.9),
		"buildings": [Color(0.12, 0.16, 0.36), Color(0.28, 0.1, 0.42), Color(0.08, 0.28, 0.45), Color(0.35, 0.12, 0.32)]
	},
	{
		"name": "Candy Toyland",
		"sky_top": Color(0.45, 0.78, 0.98),
		"sky_horizon": Color(1.0, 0.78, 0.92),
		"fog": Color(0.98, 0.82, 0.94),
		"ground": Color(0.36, 0.28, 0.44),
		"sidewalk": Color(0.98, 0.72, 0.85),
		"curb": Color(0.4, 0.95, 0.82),
		"buildings": [Color(1.0, 0.45, 0.68), Color(0.45, 0.92, 0.82), Color(1.0, 0.86, 0.35), Color(0.72, 0.55, 1.0)]
	},
	{
		"name": "Space Galaxy",
		"sky_top": Color(0.02, 0.01, 0.06),
		"sky_horizon": Color(0.1, 0.22, 0.48),
		"fog": Color(0.06, 0.12, 0.3),
		"ground": Color(0.12, 0.14, 0.24),
		"sidewalk": Color(0.22, 0.26, 0.44),
		"curb": Color(1.0, 0.82, 0.15),
		"buildings": [Color(0.32, 0.2, 0.65), Color(0.15, 0.45, 0.75), Color(0.55, 0.22, 0.62), Color(0.2, 0.65, 0.65)]
	}
]

func _ready() -> void:
	load_data()

func get_level_config(lvl: int) -> Dictionary:
	var clamped_lvl := clampi(lvl, 1, MAX_LEVELS)
	var biome_idx := mini((clamped_lvl - 1) / 10, BIOMES.size() - 1)
	var biome: Dictionary = BIOMES[biome_idx]

	# Deterministic per-level variation so every level 1..50 feels distinct
	var rng := RandomNumberGenerator.new()
	rng.seed = clamped_lvl * 7919 + 1337

	var base_spd := 31.0 + float(clamped_lvl - 1) * 0.45
	var max_spd := base_spd + 16.0 + rng.randf_range(0.0, 4.0)
	var target_score := 500 + (clamped_lvl - 1) * 120 + rng.randi_range(0, 80)
	var moving_train_chance := clampf(0.15 + float(clamped_lvl) * 0.012, 0.15, 0.65)
	var ramp_chance := rng.randf_range(0.35, 0.75)
	var spawn_interval_min := clampf(0.75 - float(clamped_lvl) * 0.007, 0.38, 0.75)
	var wave_style := clamped_lvl % 5

	return {
		"level": clamped_lvl,
		"biome": biome,
		"base_speed": base_spd,
		"max_speed": max_spd,
		"target_score": target_score,
		"moving_train_chance": moving_train_chance,
		"ramp_chance": ramp_chance,
		"spawn_interval_min": spawn_interval_min,
		"wave_style": wave_style,
		"seed": rng.seed
	}

func complete_level(lvl: int) -> int:
	var reward := 25 + lvl * 5
	add_coins(reward)
	if lvl >= max_unlocked_level and max_unlocked_level < MAX_LEVELS:
		max_unlocked_level = lvl + 1
		level_unlocked.emit(max_unlocked_level)
	save_data()
	return reward

func select_character(char_id: String) -> void:
	if CHARACTERS.has(char_id):
		selected_character = char_id
		character_selected.emit(char_id)
		save_data()

func get_selected_character() -> Dictionary:
	if CHARACTERS.has(selected_character):
		return CHARACTERS[selected_character]
	return CHARACTERS["fox"]

func get_selected_skin_color() -> Color:
	return get_selected_character()["color"]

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

func get_magnet_duration() -> float:
	return 7.0 + float(magnet_level - 1) * 2.5

func get_multiplier_duration() -> float:
	return 9.0 + float(multiplier_level - 1) * 3.0

func get_shield_invincibility() -> float:
	return 1.5 + float(shield_level - 1) * 0.5

func get_upgrade_level(key: String) -> int:
	match key:
		"magnet": return magnet_level
		"multiplier": return multiplier_level
		"shield": return shield_level
	return 1

func get_upgrade_cost(key: String) -> int:
	return get_upgrade_level(key) * 75

func upgrade_powerup(key: String) -> bool:
	var lvl := get_upgrade_level(key)
	if lvl >= MAX_UPGRADE_LEVEL:
		return false
	var cost := get_upgrade_cost(key)
	if not spend_coins(cost):
		return false
	match key:
		"magnet": magnet_level += 1
		"multiplier": multiplier_level += 1
		"shield": shield_level += 1
	save_data()
	return true

func can_claim_daily() -> bool:
	var today := int(Time.get_unix_time_from_system() / 86400.0)
	return today > last_daily_day

func get_daily_reward_amount() -> int:
	return mini(50 + daily_streak * 25, 250)

func claim_daily(mult: int = 1) -> int:
	var today := int(Time.get_unix_time_from_system() / 86400.0)
	if today <= last_daily_day:
		return 0
	if last_daily_day > 0 and (today - last_daily_day) == 1:
		daily_streak = mini(daily_streak + 1, 8)
	else:
		daily_streak = 0
	last_daily_day = today
	var amt := get_daily_reward_amount() * mult
	add_coins(amt)
	save_data()
	return amt

func record_mission(m_type: String, amt: int = 1) -> void:
	match m_type:
		"coins": mission_coins += amt
		"nearmiss": mission_nearmiss += amt
		"jumps": mission_jumps += amt

func claim_mission(m_type: String) -> int:
	var reward := 0
	match m_type:
		"coins":
			if mission_coins >= 50 and not mission_coins_claimed:
				mission_coins_claimed = true
				reward = 100
		"nearmiss":
			if mission_nearmiss >= 10 and not mission_nearmiss_claimed:
				mission_nearmiss_claimed = true
				reward = 120
		"jumps":
			if mission_jumps >= 20 and not mission_jumps_claimed:
				mission_jumps_claimed = true
				reward = 80
	if reward > 0:
		add_coins(reward)
		save_data()
	return reward

func save_data() -> void:
	var config := ConfigFile.new()
	config.set_value("player", "coins", coins)
	config.set_value("player", "high_score", high_score)
	config.set_value("player", "total_runs", total_runs)
	config.set_value("player", "selected_character", selected_character)
	config.set_value("player", "current_level", current_level)
	config.set_value("player", "max_unlocked_level", max_unlocked_level)
	config.set_value("player", "magnet_level", magnet_level)
	config.set_value("player", "multiplier_level", multiplier_level)
	config.set_value("player", "shield_level", shield_level)
	config.set_value("player", "last_daily_day", last_daily_day)
	config.set_value("player", "daily_streak", daily_streak)
	config.set_value("missions", "coins", mission_coins)
	config.set_value("missions", "nearmiss", mission_nearmiss)
	config.set_value("missions", "jumps", mission_jumps)
	config.set_value("missions", "coins_claimed", mission_coins_claimed)
	config.set_value("missions", "nearmiss_claimed", mission_nearmiss_claimed)
	config.set_value("missions", "jumps_claimed", mission_jumps_claimed)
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
	selected_character = config.get_value("player", "selected_character", "fox")
	if not CHARACTERS.has(selected_character):
		selected_character = "fox"
	current_level = clampi(config.get_value("player", "current_level", 1), 1, MAX_LEVELS)
	max_unlocked_level = clampi(config.get_value("player", "max_unlocked_level", 1), 1, MAX_LEVELS)
	magnet_level = clampi(config.get_value("player", "magnet_level", 1), 1, MAX_UPGRADE_LEVEL)
	multiplier_level = clampi(config.get_value("player", "multiplier_level", 1), 1, MAX_UPGRADE_LEVEL)
	shield_level = clampi(config.get_value("player", "shield_level", 1), 1, MAX_UPGRADE_LEVEL)
	last_daily_day = config.get_value("player", "last_daily_day", -1)
	daily_streak = config.get_value("player", "daily_streak", 0)
	mission_coins = config.get_value("missions", "coins", 0)
	mission_nearmiss = config.get_value("missions", "nearmiss", 0)
	mission_jumps = config.get_value("missions", "jumps", 0)
	mission_coins_claimed = config.get_value("missions", "coins_claimed", false)
	mission_nearmiss_claimed = config.get_value("missions", "nearmiss_claimed", false)
	mission_jumps_claimed = config.get_value("missions", "jumps_claimed", false)
	sound_enabled = config.get_value("settings", "sound_enabled", true)
	dev_password = config.get_value("developer", "dev_password", "mohab2026")
	ad_link = config.get_value("developer", "ad_link", "")
	admob_banner_id = config.get_value("developer", "admob_banner_id", admob_banner_id)
	admob_interstitial_id = config.get_value("developer", "admob_interstitial_id", admob_interstitial_id)
	admob_rewarded_id = config.get_value("developer", "admob_rewarded_id", admob_rewarded_id)
	use_real_ads = config.get_value("developer", "use_real_ads", false)

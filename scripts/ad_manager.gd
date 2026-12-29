extends Node

## AdManager: Handles Google AdMob integration (Poing Studios Godot AdMob v3+ plugin)
## Includes a built-in Mock Mode for testing on PC/Editor before Android export.

signal banner_loaded
signal interstitial_closed
signal rewarded_ad_earned(reward_type: String, amount: int)
signal rewarded_ad_failed(reason: String)

# Set to false when you export a Release build with real AdMob IDs
@export var use_test_ads: bool = true

# Replace these with your REAL AdMob Ad Unit IDs from https://admob.google.com
# Currently set to Google's official Android Test Ad Unit IDs (safe for testing!)
const ANDROID_BANNER_ID := "ca-app-pub-3940256099942544/6300978111"
const ANDROID_INTERSTITIAL_ID := "ca-app-pub-3940256099942544/1033173712"
const ANDROID_REWARDED_ID := "ca-app-pub-3940256099942544/5224354917"

# Show an interstitial ad every N deaths to balance revenue and player retention
const INTERSTITIAL_EVERY_N_DEATHS := 3
const INTERSTITIAL_MIN_COOLDOWN_SEC := 45.0

func get_banner_id() -> String:
	if GameManager.use_real_ads and not GameManager.admob_banner_id.is_empty():
		return GameManager.admob_banner_id
	return ANDROID_BANNER_ID

func get_interstitial_id() -> String:
	if GameManager.use_real_ads and not GameManager.admob_interstitial_id.is_empty():
		return GameManager.admob_interstitial_id
	return ANDROID_INTERSTITIAL_ID

func get_rewarded_id() -> String:
	if GameManager.use_real_ads and not GameManager.admob_rewarded_id.is_empty():
		return GameManager.admob_rewarded_id
	return ANDROID_REWARDED_ID

func get_ad_link() -> String:
	return GameManager.ad_link

var _deaths_since_interstitial: int = 0
var _last_interstitial_time: float = -999.0
var _is_admob_plugin_available: bool = false
var _pending_reward_callback: Callable

# Poing Studios AdMob objects (typed as Variant so project runs even without plugin installed)
var _ad_view: Variant = null
var _interstitial_ad: Variant = null
var _rewarded_ad: Variant = null

func _ready() -> void:
	_check_and_init_admob()

func _check_and_init_admob() -> void:
	# Check if Poing Studios AdMob plugin singleton/classes exist on Android
	if OS.get_name() == "Android" and ClassDB.class_exists("MobileAds"):
		_is_admob_plugin_available = true
		ClassDB.instantiate("MobileAds")
		# Initialize MobileAds if plugin is installed
		var mobile_ads := Engine.get_singleton("PoingGodotAdMob")
		if mobile_ads:
			mobile_ads.call("initialize")
		load_interstitial()
		load_rewarded()
	else:
		_is_admob_plugin_available = false
		print("[AdManager] Running in Mock Mode (PC/Editor or plugin not installed).")

# ==============================================================================
# BANNER ADS (Menu & Game Over screens ONLY — never during active gameplay)
# ==============================================================================
func show_banner() -> void:
	if not _is_admob_plugin_available:
		print("[AdManager Mock] Showing Banner Ad at bottom.")
		banner_loaded.emit()
		return
	# When Poing AdMob plugin is installed, create/show AdView here
	if _ad_view != null:
		_ad_view.call("show")

func hide_banner() -> void:
	if not _is_admob_plugin_available:
		print("[AdManager Mock] Hiding Banner Ad.")
		return
	if _ad_view != null:
		_ad_view.call("hide")

# ==============================================================================
# INTERSTITIAL ADS (Between rounds)
# ==============================================================================
func load_interstitial() -> void:
	if not _is_admob_plugin_available:
		return
	# Poing AdMob InterstitialAdLoader logic goes here when plugin is added

func record_death_and_maybe_show_interstitial() -> bool:
	_deaths_since_interstitial += 1
	var now := Time.get_ticks_msec() / 1000.0
	if _deaths_since_interstitial >= INTERSTITIAL_EVERY_N_DEATHS and (now - _last_interstitial_time) >= INTERSTITIAL_MIN_COOLDOWN_SEC:
		_deaths_since_interstitial = 0
		_last_interstitial_time = now
		show_interstitial()
		return true
	return false

func show_interstitial() -> void:
	if not _is_admob_plugin_available:
		print("[AdManager Mock] Showing Interstitial Ad...")
		# Simulate brief ad close
		await get_tree().create_timer(0.3).timeout
		interstitial_closed.emit()
		return
	if _interstitial_ad != null:
		_interstitial_ad.call("show")
	else:
		interstitial_closed.emit()
		load_interstitial()

# ==============================================================================
# REWARDED VIDEO ADS (Revive & 2x Coins — highest eCPM!)
# ==============================================================================
func load_rewarded() -> void:
	if not _is_admob_plugin_available:
		return
	# Poing AdMob RewardedAdLoader logic goes here when plugin is added

func is_rewarded_ready() -> bool:
	if not _is_admob_plugin_available:
		return true # Always ready in Mock Mode for testing
	return _rewarded_ad != null

func show_rewarded(reward_type: String, on_rewarded: Callable) -> void:
	_pending_reward_callback = on_rewarded
	if not _is_admob_plugin_available:
		print("[AdManager Mock] Playing Rewarded Ad for: ", reward_type)
		await get_tree().create_timer(0.5).timeout
		print("[AdManager Mock] Reward granted!")
		if _pending_reward_callback.is_valid():
			_pending_reward_callback.call()
		rewarded_ad_earned.emit(reward_type, 1)
		return
	if _rewarded_ad != null:
		_rewarded_ad.call("show")
	else:
		rewarded_ad_failed.emit("Ad not ready yet. Please try again.")
		load_rewarded()

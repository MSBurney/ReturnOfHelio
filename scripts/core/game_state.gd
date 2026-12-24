extends Node

## Progress, settings, lives and scene flow. Saved to user://progress.json.

const SAVE_PATH := "user://progress.json"
const CAMPAIGN_PATH := "res://data/campaign.json"
const TITLE := "res://scenes/title.tscn"
const WORLD_MAP := "res://scenes/world_map.tscn"
const LEVEL := "res://scenes/level.tscn"
const BATTLE := "res://scenes/battle.tscn"
const STORY := "res://scenes/story.tscn"
const FLIGHT := "res://scenes/flight.tscn"
const BATTLES_PATH := "res://data/battles.json"
const EDITOR := "res://scenes/level_editor.tscn"
const DEMO_COMPLETE := "res://scenes/demo_complete.tscn"
const START_LIVES := 5
const COINS_PER_LIFE := 100
const HEROES := {"helio": "Helio", "anigi": "Anigi", "vixen": "Tiera"}     ## sprite prefix -> name shown in the game
const SECRET_HERO_NAME := "Tiera Vulpes"     ## her full name, for announcements and credits

## Options > Levels. hearts, seconds of safety after a hit, seconds a hero can swim, whether a fall
## costs a heart and whether losing all hearts costs a life.
const DIFFICULTY := {
	"Easy": {"hearts": 5, "grace": 2.0, "breath": 4.0, "falls_hurt": false, "lives": false},
	"Normal": {"hearts": 3, "grace": 1.1, "breath": 2.0, "falls_hurt": true, "lives": true},
	"Hard": {"hearts": 2, "grace": 0.8, "breath": 1.5, "falls_hurt": true, "lives": true},
}

const DEFAULT_SETTINGS := {
	"master": 8, "music": 7, "sfx": 8,
	"fullscreen": false, "pixel_perfect": false,
	"shake": true, "hit_stop": true, "reduced_flashes": false, "see_through": true, "height_shading": true, "show_timer": true,
	"levels": "Normal",              ## DIFFICULTY
	"no_damage": false,              ## for exploring: nothing hurts in the levels
	"battles": "Normal",             ## TacticsBoard.LEVELS
	"bindings": {},
}

signal camera_shake_requested(intensity: float, duration: float)
signal settings_changed

var campaign: Array = []
var flights: Array = []             ## stops of the world map that are flying levels, also in campaign.json
var settings: Dictionary = DEFAULT_SETTINGS.duplicate(true)
var records: Dictionary = {}        ## level id -> {normal, secret, time, relics[3], coins, coins_total, score}; flying levels {time, coins, score, hits}
var unlocked: Array = []
var map_at := ""                    ## node the hero stands on
var fresh_path := ""                ## "a>b" when a path was just opened and still has to appear
var lives := START_LIVES
var purse := 0                      ## coins on the way to the next extra life, across levels
var player_count := 1
var hero := "helio"                 ## who player one plays as
var secret_hero := false            ## the title screen code has been entered; survives New Game

var battles: Array = []             ## see data/battles.json
var battle := ""                    ## the battle being fought
var battle_to := ""                 ## where the hero was walking when it began
var beaten: Array = []              ## battles won since a level was last finished; those enemies stay away
var stash := ""                     ## power-up waiting for the next campaign level
var battle_help_seen := false
var flight := "omoa_skies"          ## the flying level being played, see data/flights
var story := ""                     ## the scene being shown, see data/story.json
var story_seen: Array = []          ## "opening" in here: the prologue with its flight is over; "rescue": Lien has joined
var army: Dictionary = {}           ## unit kind -> experience, see TacticsBoard.XP_LEVEL

var custom := false                 ## playing a user level, not the campaign
var edit_path := ""                 ## level the editor should open
var _pending: LevelData = null
var _current: LevelData = null
var _hit_stop_until := 0
var _hit_stop := false
var _finale := false
var _return_to := WORLD_MAP

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CAMPAIGN_PATH))
	campaign = parsed["levels"] if parsed is Dictionary else []
	flights = parsed.get("flights", []) if parsed is Dictionary else []
	parsed = JSON.parse_string(FileAccess.get_file_as_string(BATTLES_PATH))
	battles = parsed["battles"] if parsed is Dictionary else []
	_reset()
	load_progress()
	if OS.has_feature("web"):           # a browser only goes fullscreen on a click or key press, and leaves it on Esc by itself
		settings["fullscreen"] = false
		get_window().size_changed.connect(func() -> void: settings["fullscreen"] = is_fullscreen())
	apply_settings.call_deferred()

func _process(_delta: float) -> void:
	if _hit_stop and Time.get_ticks_msec() >= _hit_stop_until:
		_hit_stop = false
		Engine.time_scale = 1.0

func _exit_tree() -> void:
	Engine.time_scale = 1.0

# ------------------------------------------------------------------ progress
func _reset() -> void:
	records = {}
	unlocked = [campaign[0]["id"]] if not campaign.is_empty() else []
	map_at = unlocked[0] if not unlocked.is_empty() else ""
	unlocked.append_array(flights.map(func(e: Dictionary) -> String: return e["id"]))
	lives = START_LIVES
	purse = 0
	story_seen = []
	beaten = []
	stash = ""
	army = {}

func has_progress() -> bool:
	return not records.is_empty() or "opening" in story_seen

## One choice for levels and battles; Options can set them apart later.
func new_game(difficulty: String = "") -> void:
	_reset()
	if DIFFICULTY.has(difficulty):
		settings["levels"] = difficulty
		settings["battles"] = difficulty
		settings_changed.emit()
	save_progress()
	play_story("prologue")

# ------------------------------------------------------------------ story
## A new game: prologue, flight to Fort Omoa, Lien's capture ("omoa_..."), opening, then the world map.
func play_story(id: String) -> void:
	story = id
	go(STORY)

func end_story() -> void:
	var was := story
	story = ""
	if was not in story_seen:
		story_seen.append(was)
	save_progress()
	if was == "prologue":
		play_flight(flights[0]["id"])
	elif was == "finale":
		go(DEMO_COMPLETE)
	elif was.begins_with("omoa") and in_prologue():
		play_story("opening")
	else:
		go(WORLD_MAP)

## Before Helio's own adventure begins.
func in_prologue() -> bool:
	return "opening" not in story_seen and record(campaign[0]["id"]).is_empty()

func has_lien() -> bool:
	return "rescue" in story_seen

## To the world map, by way of any story that is due.
func to_map() -> void:
	if not has_lien() and not record(campaign[0]["id"]).is_empty():
		play_story("rescue")
	elif in_prologue() and has_progress():       # stopped right after the flight
		play_story("omoa_solo")
	else:
		go(WORLD_MAP)

func entry(id: String) -> Dictionary:
	for e: Dictionary in campaign + flights:
		if e["id"] == id:
			return e
	return {}

func is_flight(id: String) -> bool:
	return flights.any(func(e: Dictionary) -> bool: return e["id"] == id)

func is_unlocked(id: String) -> bool:
	return id in unlocked

func record(id: String) -> Dictionary:
	return records.get(id, {})

func total_relics() -> int:
	var n := 0
	for r: Dictionary in records.values():
		n += (r.get("relics", []) as Array).count(true)
	return n

func record_clear(result: Dictionary) -> void:
	if custom:
		return
	var id: String = result["level"]
	var r: Dictionary = records.get(id, {"normal": false, "secret": false, "time": 0.0, "relics": [false, false, false], "coins": 0, "score": 0})
	var first: bool = not r[result["exit"]]
	r[result["exit"]] = true
	if r["time"] <= 0.0 or result["time"] < r["time"]:
		r["time"] = result["time"]
	for i in 3:
		r["relics"][i] = r["relics"][i] or result["relics"][i]
	r["coins"] = maxi(r["coins"], result["coins"])
	r["coins_total"] = result["coins_total"]
	r["score"] = maxi(r["score"], result["score"])
	records[id] = r
	_finale = id == campaign.back()["id"]      # beating the last level rolls the credits
	beaten = []                                # defeated map enemies return
	var e := entry(id)
	var next := str(e.get("secret_next" if result["exit"] == "secret" else "next", ""))
	if next != "" and first:
		fresh_path = "%s>%s" % [id, next]
	if next != "" and next not in unlocked:
		unlocked.append(next)
	save_progress()

func add_lives(n: int) -> void:
	lives = mini(lives + n, 99)

## Campaign coins add up from level to level. Returns true when they earned an extra life.
func add_to_purse(n: int) -> bool:
	purse += n
	if purse < COINS_PER_LIFE:
		return false
	purse -= COINS_PER_LIFE
	add_lives(1)
	return true

## One value from DIFFICULTY for the chosen setting.
func rule(k: String) -> Variant:
	return DIFFICULTY.get(settings["levels"], DIFFICULTY["Normal"])[k]

## Returns false when that was the last one.
func lose_life() -> bool:
	if not rule("lives"):
		return true
	lives -= 1
	return lives > 0

# ------------------------------------------------------------------ battles on the world map
func battle_info(id: String) -> Dictionary:
	for b: Dictionary in battles:
		if b["id"] == id:
			return b
	return battles[0]

func start_battle(id: String, going_to: String = "") -> void:
	battle = id
	battle_to = going_to
	go(BATTLE)

## The enemy leaves the map, the hero finishes the walk and a power-up waits for the next level.
func win_battle(prize: String) -> void:
	stash = prize
	if battle != "" and battle not in beaten:
		beaten.append(battle)
	if is_unlocked(battle_to):
		map_at = battle_to
	save_progress()
	go(WORLD_MAP)

## Lost or retreated: nothing changes, the hero is back at the last stop.
func leave_battle() -> void:
	save_progress()
	go(WORLD_MAP)

## The level takes the stored power-up out as it begins.
func take_stash() -> String:
	var f := stash
	stash = ""
	if f != "":
		save_progress()
	return f

func unlock_secret_hero() -> void:
	secret_hero = true
	set_hero("vixen")

func set_hero(id: String) -> void:
	hero = id if id == "helio" or (id == "vixen" and secret_hero) else "helio"
	save_progress()

func set_player_count(n: int) -> void:
	player_count = clampi(n, 1, 2)
	InputManager.apply()

# ------------------------------------------------------------------ scene flow
func go(scene: String) -> void:
	get_tree().paused = false
	AudioManager.duck(false)
	Engine.time_scale = 1.0
	TransitionManager.change_scene(scene)

## A flying level. It costs no lives.
func play_flight(id: String) -> void:
	flight = id
	go(FLIGHT)

## Keeps the best of every number. Its coins count towards extra lives like all others.
## Returns true when they earned one.
func record_flight(result: Dictionary) -> bool:
	var r := record(flight)
	if r.is_empty():
		r = {"time": result["time"], "coins": 0, "score": 0, "hits": result["hits"]}
	r["time"] = minf(r["time"], result["time"])
	r["hits"] = mini(r["hits"], result["hits"])
	for k: String in ["coins", "score"]:
		r[k] = maxi(r[k], result[k])
	records[flight] = r
	var extra := false
	for i in int(result["coins"]):
		extra = add_to_purse(1) or extra
	save_progress()
	return extra

## On from a flight, finished or skipped: the scene at its end the first time, then the world map.
func after_flight(scene: String) -> void:
	if scene in story_seen:
		to_map()
	else:
		play_story(scene)

func leave_flight() -> void:
	go(TITLE if in_prologue() else WORLD_MAP)

func play_campaign(id: String) -> void:
	if is_flight(id):
		map_at = id
		play_flight(id)
		return
	var e := entry(id)
	var l := LevelData.load_file(str(e.get("file", "")))
	if l == null:
		return
	l.id = id
	map_at = id
	custom = false
	_return_to = WORLD_MAP
	play(l)

func play_custom(l: LevelData) -> void:
	custom = true
	_return_to = TITLE
	lives = maxi(lives, START_LIVES)
	play(l)

func play(l: LevelData) -> void:
	_current = l
	_pending = l
	go(LEVEL)

func replay_level() -> void:
	if lives <= 0:
		lives = START_LIVES
	play(_current)

func take_pending_level() -> LevelData:
	var l := _pending
	_pending = null
	return l

func leave_level() -> void:
	if lives <= 0:
		lives = START_LIVES
	save_progress()
	if _finale:
		_finale = false
		play_story("finale")
	elif _return_to == WORLD_MAP:
		to_map()
	else:
		go(_return_to)

func open_editor(path: String = "") -> void:
	edit_path = path
	go(EDITOR)

# ------------------------------------------------------------------ feel
func request_camera_shake(intensity: float, duration: float) -> void:
	if settings["shake"]:
		camera_shake_requested.emit(intensity, duration)

func request_hit_stop(duration: float = 0.04, time_scale: float = 0.12) -> void:
	if not settings["hit_stop"] or duration <= 0.0:
		return
	_hit_stop = true
	_hit_stop_until = maxi(_hit_stop_until, Time.get_ticks_msec() + int(duration * 1000.0))
	Engine.time_scale = clampf(time_scale, 0.01, 1.0)

func reduced_flashes() -> bool:
	return settings["reduced_flashes"]

# ------------------------------------------------------------------ settings and saving
func set_setting(k: String, v: Variant) -> void:
	settings[k] = v
	apply_settings()
	settings_changed.emit()

func apply_settings() -> void:
	for bus: Array in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"]]:
		var v := float(settings[bus[1]]) / 10.0
		AudioManager.set_bus_volume(bus[0], linear_to_db(v * v) if v > 0.0 else -80.0)
	Sprites.material().set_shader_parameter("see_through", settings["see_through"])
	InputManager.custom = settings["bindings"]
	InputManager.apply()
	if DisplayServer.get_name() == "headless":
		return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
	if is_fullscreen() != bool(settings["fullscreen"]):
		DisplayServer.window_set_mode(want)
	get_window().content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if settings["pixel_perfect"] else Window.CONTENT_SCALE_STRETCH_FRACTIONAL

func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]

func save_progress() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"version": 1, "records": records, "unlocked": unlocked, "map_at": map_at, "lives": lives, "purse": purse, "story_seen": story_seen, "hero": hero, "secret_hero": secret_hero, "beaten": beaten, "stash": stash, "battle_help_seen": battle_help_seen, "army": army, "settings": settings}, "\t"))

func load_progress() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if not (d is Dictionary):
		return
	for k: String in DEFAULT_SETTINGS:
		var v: Variant = (d as Dictionary).get("settings", {}).get(k, DEFAULT_SETTINGS[k])
		settings[k] = int(v) if DEFAULT_SETTINGS[k] is int and not (DEFAULT_SETTINGS[k] is bool) else v
	records = {}
	for id: String in d.get("records", {}):
		if not entry(id).is_empty():
			records[id] = d["records"][id]
	for id: Variant in d.get("unlocked", []):
		if not entry(str(id)).is_empty() and str(id) not in unlocked:
			unlocked.append(str(id))
	if not entry(str(d.get("map_at", ""))).is_empty():
		map_at = d["map_at"]
	lives = maxi(int(d.get("lives", START_LIVES)), 1)
	purse = clampi(int(d.get("purse", 0)), 0, COINS_PER_LIFE - 1)
	story_seen = d.get("story_seen", [])
	beaten = d.get("beaten", [])
	stash = str(d.get("stash", ""))
	battle_help_seen = bool(d.get("battle_help_seen", false))
	army = {}
	for k: String in d.get("army", {}):
		army[k] = int(d["army"][k])
	secret_hero = bool(d.get("secret_hero", false))
	if not DIFFICULTY.has(settings["levels"]):
		settings["levels"] = "Normal"
	hero = "vixen" if secret_hero and str(d.get("hero", "")) == "vixen" else "helio"

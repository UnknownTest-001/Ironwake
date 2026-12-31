extends Node

signal character_died(record: Dictionary)
signal inventory_changed

const SAVE_PATH := "user://ironwake_voyage.json"
const SPAWN_SITES := [
	{"name": "Greyhaven", "region": "The Tern Coast", "description": "A working harbor behind a weather-beaten breakwater.", "kit": "Dockhand's pack", "site_index": 0, "starting_inventory": {"timber": 3, "scrap": 2, "food": 3, "rope": 1}},
	{"name": "North Cut", "region": "The Northern Shelf", "description": "A narrow channel between steep rock and cold open water.", "kit": "Cold-weather bundle", "site_index": 1, "starting_inventory": {"timber": 2, "scrap": 1, "food": 4, "rope": 2, "canvas": 1}},
	{"name": "Brackwater", "region": "The Reed Flats", "description": "A low marsh port where the tide decides which roads exist.", "kit": "Marsh wader kit", "site_index": 2, "starting_inventory": {"timber": 2, "scrap": 2, "food": 2, "rope": 2}},
	{"name": "Harth Quay", "region": "The Foundry Shore", "description": "A soot-darkened port built around repair yards and iron sheds.", "kit": "Mechanic's roll", "site_index": 3, "starting_inventory": {"timber": 2, "scrap": 4, "food": 2, "rope": 1}},
	{"name": "Saltstrand", "region": "The Outer Dunes", "description": "A scattered settlement among salt pans, dunes and shallow bars.", "kit": "Coastal survey kit", "site_index": 4, "starting_inventory": {"timber": 3, "scrap": 1, "food": 3, "rope": 1, "chart": 1}},
	{"name": "Cinder Bay", "region": "The Coal Reach", "description": "A sheltered inlet with a small sawmill and a tired coaling pier.", "kit": "Sawmill hand kit", "site_index": 5, "starting_inventory": {"timber": 4, "scrap": 2, "food": 2, "rope": 1, "coal": 2}}
]

var active_character: Dictionary = {}
var death_archive: Array = []
var last_death: Dictionary = {}
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_load_save()

func has_live_character() -> bool:
	return not active_character.is_empty() and bool(active_character.get("alive", false))

func start_new_voyage(mode: String) -> void:
	var start := SPAWN_SITES[_rng.randi_range(0, SPAWN_SITES.size() - 1)].duplicate(true)
	var stamp := int(Time.get_unix_time_from_system())
	var starting_inventory: Dictionary = start.get("starting_inventory", {"timber": 3, "scrap": 2, "food": 3, "rope": 1}).duplicate(true)
	active_character = {
		"id": "%s-%s" % [stamp, _rng.randi_range(1000, 9999)],
		"name": "New Arrival",
		"mode": mode,
		"spawn": start,
		"health": 100,
		"max_health": 100,
		"alive": true,
		"inventory": starting_inventory,
		"machines": {},
		"language_knowledge": {"tavren": {"stage": 1, "known_words": ["mi", "ti", "ta", "tav"]}},
		"days_survived": 0,
		"kills": 0,
		"world_seed": _rng.randi(),
		"started_at": Time.get_datetime_string_from_system()
	}
	_save()
	inventory_changed.emit()

func set_mode(mode: String) -> void:
	if not has_live_character():
		return
	active_character["mode"] = mode
	_save()

func apply_damage(amount: int, cause: String) -> void:
	if not has_live_character():
		return
	var health := int(active_character.get("health", 100))
	health = maxi(0, health - maxi(0, amount))
	active_character["health"] = health
	if health <= 0:
		_end_voyage(cause)
	else:
		_save()

func _end_voyage(cause: String) -> void:
	if active_character.is_empty():
		return
	var record: Dictionary = active_character.duplicate(true)
	record["alive"] = false
	record["cause_of_death"] = cause
	record["ended_at"] = Time.get_datetime_string_from_system()
	death_archive.append(record)
	last_death = record.duplicate(true)
	active_character = {}
	_save()
	character_died.emit(record)

func collect_item(item: String, amount: int = 1) -> void:
	if not has_live_character():
		return
	var inventory: Dictionary = active_character.get("inventory", {})
	inventory[item] = int(inventory.get(item, 0)) + maxi(0, amount)
	active_character["inventory"] = inventory
	_save()
	inventory_changed.emit()

func item_count(item: String) -> int:
	if not has_live_character():
		return 0
	var inventory: Dictionary = active_character.get("inventory", {})
	return int(inventory.get(item, 0))

func craft_hand_winch() -> bool:
	if not has_live_character():
		return false
	var inventory: Dictionary = active_character.get("inventory", {})
	if int(inventory.get("timber", 0)) < 2 or int(inventory.get("scrap", 0)) < 2:
		return false
	inventory["timber"] = int(inventory.get("timber", 0)) - 2
	inventory["scrap"] = int(inventory.get("scrap", 0)) - 2
	active_character["inventory"] = inventory
	var machines: Dictionary = active_character.get("machines", {})
	machines["hand_cranked_winch"] = int(machines.get("hand_cranked_winch", 0)) + 1
	active_character["machines"] = machines
	_save()
	inventory_changed.emit()
	return true

func learn_language_word(language_id: String, token: String) -> bool:
	if not has_live_character() or not LanguageDB.has_language(language_id):
		return false
	var entry: Dictionary = LanguageDB.lookup_word(language_id, token)
	if entry.is_empty():
		return false
	var knowledge: Dictionary = active_character.get("language_knowledge", {})
	var language_record: Dictionary = knowledge.get(language_id, {"stage": 0, "known_words": []})
	var known_words: Array = language_record.get("known_words", [])
	if known_words.has(token):
		return false
	known_words.append(token)
	language_record["known_words"] = known_words
	language_record["stage"] = _language_stage_from_count(known_words.size())
	knowledge[language_id] = language_record
	active_character["language_knowledge"] = knowledge
	_save()
	return true

func _language_stage_from_count(word_count: int) -> int:
	if word_count >= 32:
		return 4
	if word_count >= 18:
		return 3
	if word_count >= 8:
		return 2
	if word_count >= 3:
		return 1
	return 0

func record_kill() -> void:
	if not has_live_character():
		return
	active_character["kills"] = int(active_character.get("kills", 0)) + 1
	_save()

func _save() -> void:
	var payload := {
		"format_version": 1,
		"active_character": active_character,
		"death_archive": death_archive,
		"last_death": last_death
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Ironwake could not write its local save file.")
		return
	file.store_string(JSON.stringify(payload, "\t"))

func _load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary:
		push_warning("Ironwake save was not valid JSON; starting without an active voyage.")
		return
	active_character = parsed.get("active_character", {})
	if not active_character.is_empty() and not active_character.has("language_knowledge"):
		active_character["language_knowledge"] = {"tavren": {"stage": 1, "known_words": ["mi", "ti", "ta", "tav"]}}
	death_archive = parsed.get("death_archive", [])
	last_death = parsed.get("last_death", {})

extends Node

var _languages: Dictionary = {}

func _ready() -> void:
	_load_all()

func _load_all() -> void:
	_languages.clear()
	var manifest := _read_dictionary("res://data/languages/manifest.json")
	for item in manifest.get("language_files", []):
		var language_id := str(item.get("id", ""))
		var path := "res://data/languages/%s" % str(item.get("file", ""))
		var definition := _read_dictionary(path)
		if not language_id.is_empty() and not definition.is_empty():
			_languages[language_id] = definition

func _read_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_warning("Language data file is missing: " + path)
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if parsed is Dictionary:
		return parsed
	push_warning("Language data file is invalid JSON: " + path)
	return {}

func has_language(language_id: String) -> bool:
	return _languages.has(language_id)

func get_language(language_id: String) -> Dictionary:
	return _languages.get(language_id, {}).duplicate(true)

func lookup_word(language_id: String, token: String) -> Dictionary:
	var definition: Dictionary = _languages.get(language_id, {})
	var lexicon: Dictionary = definition.get("lexicon", {})
	return lexicon.get(token.to_lower(), {}).duplicate(true)

func get_phrase(language_id: String, phrase_index: int) -> Dictionary:
	var definition: Dictionary = _languages.get(language_id, {})
	var phrases: Array = definition.get("phrases", [])
	if phrase_index < 0 or phrase_index >= phrases.size():
		return {}
	return phrases[phrase_index].duplicate(true)

func language_ids() -> Array:
	return _languages.keys()

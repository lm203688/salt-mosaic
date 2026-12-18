extends RefCounted
## Persistent settings and story progress for The Salt Mosaic (JSON, local only).

const MosaicState = preload("res://scripts/mosaic_state.gd")
const Data = preload("res://scripts/data.gd")
const DEFAULT_SAVE_PATH := "user://salt_mosaic_save.json"

var save_path := DEFAULT_SAVE_PATH
var settings := {}
var seen_howto := false
var seen_characters: Array = []
var endings_seen: Array = []
var progress := {}


func _init(path: String = DEFAULT_SAVE_PATH) -> void:
	save_path = path
	_reset_defaults()


func _reset_defaults() -> void:
	settings = {
		"reduce_motion": false,
		"high_contrast": false,
		"large_text": false,
		"sound_on": true,
	}
	seen_howto = false
	seen_characters = []
	endings_seen = []
	progress = {}


func reset_all() -> void:
	_reset_defaults()
	save()


func get_setting(key: String) -> bool:
	return bool(settings.get(key, false))


func set_setting(key: String, value: bool) -> void:
	if settings.has(key):
		settings[key] = value
		save()


func mark_character(character_id: String) -> void:
	if Data.CHARACTERS.has(character_id) and not seen_characters.has(character_id):
		seen_characters.append(character_id)
		save()


func mark_ending(value: String) -> void:
	if Data.ENDINGS.has(value) and not endings_seen.has(value):
		endings_seen.append(value)
		save()


func has_ending(value: String) -> bool:
	return endings_seen.has(value)


func save_progress(state: MosaicState) -> void:
	progress = state.serialize()
	if not seen_characters.has("iris"):
		seen_characters.append("iris")
	if not seen_characters.has("bram"):
		seen_characters.append("bram")
	if (state.chapter_index >= 1 or state.choices.has("open") or state.choices.has("seal")) and not seen_characters.has("sabine"):
		seen_characters.append("sabine")
	if (state.chapter_index >= 4 or state.ending != "") and not seen_characters.has("orin"):
		seen_characters.append("orin")
	if state.ending != "" and not endings_seen.has(state.ending):
		endings_seen.append(state.ending)
	save()


func load_progress() -> Dictionary:
	if progress is Dictionary:
		return progress.duplicate(true)
	return {}


func has_progress() -> bool:
	return progress is Dictionary and not progress.is_empty()


func save() -> void:
	var data := {
		"version": 1,
		"settings": settings.duplicate(),
		"seen_howto": seen_howto,
		"seen_characters": seen_characters.duplicate(),
		"endings_seen": endings_seen.duplicate(),
		"progress": progress.duplicate(true),
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()


func load_save() -> void:
	_reset_defaults()
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return
	var text := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return
	var parsed: Variant = parser.data
	if not (parsed is Dictionary):
		return
	var d: Dictionary = parsed
	seen_howto = bool(d.get("seen_howto", false))
	var raw_settings: Variant = d.get("settings", {})
	if raw_settings is Dictionary:
		for key in settings.keys():
			if raw_settings.has(key):
				settings[key] = bool(raw_settings[key])
	var raw_chars: Variant = d.get("seen_characters", [])
	if raw_chars is Array:
		for cid in raw_chars:
			if Data.CHARACTERS.has(str(cid)) and not seen_characters.has(str(cid)):
				seen_characters.append(str(cid))
	var raw_endings: Variant = d.get("endings_seen", [])
	if raw_endings is Array:
		for eid in raw_endings:
			if Data.ENDINGS.has(str(eid)) and not endings_seen.has(str(eid)):
				endings_seen.append(str(eid))
	var raw_progress: Variant = d.get("progress", {})
	if raw_progress is Dictionary and not raw_progress.is_empty():
		progress = raw_progress.duplicate(true)
	else:
		progress = {}

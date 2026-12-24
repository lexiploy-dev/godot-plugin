## Lexiploy for Godot 4: i18next JSON translations, bundled and over the air.
##
## Add as an autoload named "Lexiploy" (Project → Project Settings → Globals → Autoload).
## Bundled files:  res://locales/<locale>/<namespace>.json   (from `lexiploy pull`)
## Over the air:   https://lexiploy.com/<project>/production/latest/<locale>/<namespace>.json,
##                 cached in user://lexiploy/ so the game works offline with the last good copy.
##
##   Lexiploy.t("menu.play")                       → "Играть"
##   Lexiploy.t("level.title", {"n": 12})           → "Уровень 12"   ({{n}} in the string)
##   Lexiploy.tn("hearts", 3)                       → "3 сердца"     (hearts_one / _few / _many / _other)
##   Lexiploy.set_locale("en")
##   Lexiploy.locale_changed.connect(_refresh_texts)
##
## Labels with plain keys also work through Godot's own tr(): every loaded key is registered
## with TranslationServer, so `text = "menu.play"` in a scene is translated automatically.
extends Node

signal locale_changed(locale: String)

## Project slug in Lexiploy. Empty disables over-the-air updates (bundled files only).
@export var project := ""
@export var cdn := "https://lexiploy.com"
@export var environment := "production"
@export var namespaces: PackedStringArray = ["common"]
@export var source_locale := "ru"
@export var bundled_dir := "res://locales"
@export var cache_dir := "user://lexiploy"

var locale := ""
var _messages := {}          # locale → {key: value}
var _translations := {}      # locale → Translation registered with TranslationServer

func _ready() -> void:
	var start := OS.get_locale_language()
	set_locale(start if _has_bundle(start) else source_locale)

## Switches language: loads bundled + cached files at once, then refreshes from the CDN.
func set_locale(code: String) -> void:
	locale = code
	_load_local(code)
	if code != source_locale:
		_load_local(source_locale)  # fallback for keys not translated yet
	TranslationServer.set_locale(code)
	locale_changed.emit(code)
	if project != "":
		_fetch(code)

func t(key: String, vars := {}) -> String:
	var value: String = _lookup(key)
	if vars.is_empty() or value.find("{{") == -1:
		return value
	var named := {}
	for name in vars:
		named[str(name)] = str(vars[name])
	# One pass over the string: inserted values are not scanned again, so a value that holds
	# "{{other}}" (a player name, for example) cannot pull in another variable.
	var out := ""
	var i := 0
	while true:
		var start := value.find("{{", i)
		if start == -1:
			break
		var end := value.find("}}", start + 2)
		if end == -1:
			break
		var name := value.substr(start + 2, end - start - 2)
		out += value.substr(i, start - i)
		if named.has(name):
			out += named[name]
			i = end + 2
		else:
			out += "{{"
			i = start + 2
	return out + value.substr(i)

## Plural form by CLDR rules; {{count}} is filled in.
func tn(key: String, count: int, vars := {}) -> String:
	var merged := vars.duplicate()
	merged["count"] = count
	var form := plural_category(locale, count)
	if _has(key + "_" + form):
		return t(key + "_" + form, merged)
	return t(key + "_other", merged) if _has(key + "_other") else t(key, merged)

func has_key(key: String) -> bool:
	return _has(key)

static func plural_category(code: String, n: int) -> String:
	var lang := code.split("-")[0].split("_")[0].to_lower()
	var m10 := n % 10
	var m100 := n % 100
	match lang:
		"ru", "uk", "be":
			if m10 == 1 and m100 != 11: return "one"
			if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14): return "few"
			return "many"
		"pl":
			if n == 1: return "one"
			if m10 >= 2 and m10 <= 4 and (m100 < 12 or m100 > 14): return "few"
			return "many"
		"cs", "sk":
			if n == 1: return "one"
			if n >= 2 and n <= 4: return "few"
			return "other"
		"fr", "pt":
			return "one" if n == 0 or n == 1 else "other"
		"ja", "zh", "ko", "vi", "th", "id", "tr":
			return "other"
		"ar":
			if n == 0: return "zero"
			if n == 1: return "one"
			if n == 2: return "two"
			if m100 >= 3 and m100 <= 10: return "few"
			if m100 >= 11: return "many"
			return "other"
		_:
			return "one" if n == 1 else "other"

# --- internals ---------------------------------------------------------------

func _lookup(key: String) -> String:
	for code in [locale, source_locale]:
		var table: Dictionary = _messages.get(code, {})
		if table.has(key):
			return table[key]
	return key

func _has(key: String) -> bool:
	return _messages.get(locale, {}).has(key) or _messages.get(source_locale, {}).has(key)

func _has_bundle(code: String) -> bool:
	return DirAccess.dir_exists_absolute("%s/%s" % [bundled_dir, code])

func _load_local(code: String) -> void:
	for ns in namespaces:
		# Bundled first, then the newer cached CDN copy on top.
		_merge(code, _read_json("%s/%s/%s.json" % [bundled_dir, code, ns]))
		_merge(code, _read_json("%s/%s/%s/%s.json" % [cache_dir, environment, code, ns]))

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	return _flatten(parsed, "") if parsed is Dictionary else {}

func _flatten(node: Dictionary, prefix: String) -> Dictionary:
	var out := {}
	for k in node:
		var path: String = (prefix + "." + str(k)) if prefix != "" else str(k)
		var value = node[k]
		if value is Dictionary:
			out.merge(_flatten(value, path), true)
		elif value is String:
			out[path] = value
	return out

func _merge(code: String, table: Dictionary) -> void:
	if table.is_empty():
		return
	var current: Dictionary = _messages.get(code, {})
	current.merge(table, true)
	_messages[code] = current
	var tr_res: Translation = _translations.get(code)
	if tr_res == null:
		tr_res = Translation.new()
		tr_res.locale = code
		_translations[code] = tr_res
		TranslationServer.add_translation(tr_res)
	for key in table:
		tr_res.add_message(key, table[key])

func _fetch(code: String) -> void:
	for ns in namespaces:
		var url := "%s/%s/%s/latest/%s/%s.json" % [cdn, project, environment, code, ns]
		var request := HTTPRequest.new()
		request.timeout = 10.0
		add_child(request)
		request.request_completed.connect(_on_fetched.bind(request, code, ns))
		if request.request(url) != OK:
			request.queue_free()

func _on_fetched(result: int, status: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest, code: String, ns: String) -> void:
	request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or status != 200:
		return  # offline or not published yet: keep bundled/cached strings
	var text := body.get_string_from_utf8()
	var parsed = JSON.parse_string(text)
	if not (parsed is Dictionary):
		return
	var dir := "%s/%s/%s" % [cache_dir, environment, code]
	DirAccess.make_dir_recursive_absolute(dir)
	var file := FileAccess.open("%s/%s.json" % [dir, ns], FileAccess.WRITE)
	if file:
		file.store_string(text)
		file.close()
	_merge(code, _flatten(parsed, ""))
	if code == locale:
		locale_changed.emit(code)

extends Node
## Lightweight non-blocking in-app update checker (autoload: UpdateChecker).
## Fetches version.json hosted on Vercel on startup (and on demand from Settings).
## Fails silently when offline so the game remains 100% playable with no connection.

signal check_finished(status: StringName, info: Dictionary)
signal update_available(info: Dictionary)

const APP_VERSION_CODE: int = 4
const APP_VERSION_NAME: String = "0.5.0"
const MANIFEST_URL: String = "https://battle-arena-draw-updates.vercel.app/version.json"
const FALLBACK_MANIFEST_URL: String = "https://raw.githubusercontent.com/narandrarakesh369-alt/battle-arena-draw/main/updates/version.json"
const REQUEST_TIMEOUT_SECONDS: float = 8.0

var latest_info: Dictionary = {}
var is_checking: bool = false
var last_status: StringName = &"idle"  # &"idle", &"checking", &"up_to_date", &"update_available", &"offline"
var popup_dismissed_version: int = 0
var _using_fallback: bool = false

var _http: HTTPRequest


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = REQUEST_TIMEOUT_SECONDS
	_http.request_completed.connect(_on_request_completed)
	add_child(_http)
	# Delay slightly so splash screen transition starts smoothly with zero contention
	call_deferred("_schedule_startup_check")


func _schedule_startup_check() -> void:
	var timer: SceneTreeTimer = get_tree().create_timer(1.5)
	timer.timeout.connect(func() -> void: check_for_updates())


func check_for_updates() -> void:
	if is_checking:
		return
	if not OS.has_feature("web") and DisplayServer.get_name() == "headless":
		# Skip external network calls during headless CI/unit tests
		return
	is_checking = true
	_using_fallback = false
	last_status = &"checking"
	var err: Error = _http.request(MANIFEST_URL, ["Cache-Control: no-cache"])
	if err != OK:
		_try_fallback_or_fail()


func _try_fallback_or_fail() -> void:
	if not _using_fallback:
		_using_fallback = true
		var err: Error = _http.request(FALLBACK_MANIFEST_URL, ["Cache-Control: no-cache"])
		if err == OK:
			return
	is_checking = false
	last_status = &"offline"
	check_finished.emit(&"offline", {})


func has_update() -> bool:
	return not latest_info.is_empty() and int(latest_info.get("version_code", 0)) > APP_VERSION_CODE


func should_auto_show_popup() -> bool:
	return has_update() and int(latest_info.get("version_code", 0)) > popup_dismissed_version


func dismiss_popup() -> void:
	popup_dismissed_version = maxi(popup_dismissed_version, int(latest_info.get("version_code", 0)))


func open_download_url() -> void:
	var url: String = String(latest_info.get("download_url", ""))
	if url.begins_with("https://"):
		OS.shell_open(url)


## Pure manifest parser (easy to unit test without network access).
## Supports optional `notes_list` (Array of Strings) and `size_mb` (float/String).
func parse_manifest(body_text: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(body_text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = parsed as Dictionary
	var remote_code: int = int(d.get("version_code", 0))
	var remote_name: String = String(d.get("version_name", "")).strip_edges()
	var dl_url: String = String(d.get("download_url", "")).strip_edges()
	if remote_code <= 0 or remote_name.is_empty():
		return {}
	if not dl_url.begins_with("https://"):
		dl_url = ""
	var notes_str: String = String(d.get("notes", "")).strip_edges()
	var notes_list: Array[String] = []
	var raw_list: Variant = d.get("notes_list", null)
	if typeof(raw_list) == TYPE_ARRAY:
		for item in (raw_list as Array):
			var line: String = String(item).strip_edges()
			if not line.is_empty():
				notes_list.append(line)
	if notes_list.is_empty() and not notes_str.is_empty():
		var normalized: String = notes_str.replace("•", "\n").replace(";", "\n")
		var parts: PackedStringArray = normalized.split("\n", false)
		if parts.size() == 1 and parts[0].contains(", "):
			parts = parts[0].split(", ", false)
		for p in parts:
			var clean: String = p.strip_edges().trim_prefix("-").strip_edges()
			if not clean.is_empty():
				notes_list.append(clean)
	return {
		"version_code": remote_code,
		"version_name": remote_name,
		"download_url": dl_url,
		"notes": notes_str,
		"notes_list": notes_list,
		"size_mb": float(d.get("size_mb", 0.0)),
	}


func _on_request_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		_try_fallback_or_fail()
		return
	var info: Dictionary = parse_manifest(body.get_string_from_utf8())
	if info.is_empty():
		_try_fallback_or_fail()
		return
	is_checking = false
	latest_info = info
	if int(info["version_code"]) > APP_VERSION_CODE:
		last_status = &"update_available"
		update_available.emit(info)
		check_finished.emit(&"update_available", info)
	else:
		last_status = &"up_to_date"
		check_finished.emit(&"up_to_date", info)

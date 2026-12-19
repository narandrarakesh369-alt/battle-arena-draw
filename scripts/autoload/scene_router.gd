extends Node
## Centralized screen navigation manager with fade transitions and back stack (autoload: SceneRouter).

enum Screen {
	SPLASH,
	MAIN_MENU,
	MODE_SELECT,
	ARMY_EDITOR,
	BATTLE_ARENA,
	RESULTS,
	UNIT_COLLECTION,
	SETTINGS,
}

const SCREEN_PATHS: Dictionary = {
	Screen.SPLASH: "res://scenes/screens/splash_screen.tscn",
	Screen.MAIN_MENU: "res://scenes/screens/main_menu.tscn",
	Screen.MODE_SELECT: "res://scenes/screens/mode_select.tscn",
	Screen.ARMY_EDITOR: "res://scenes/screens/army_editor.tscn",
	Screen.BATTLE_ARENA: "res://scenes/screens/battle_arena.tscn",
	Screen.RESULTS: "res://scenes/screens/results_screen.tscn",
	Screen.UNIT_COLLECTION: "res://scenes/screens/unit_collection.tscn",
	Screen.SETTINGS: "res://scenes/screens/settings_screen.tscn",
}

var current_screen: Screen = Screen.SPLASH
var _history: Array[Screen] = []
var _is_transitioning: bool = false
var _fade_layer: CanvasLayer
var _fade_rect: ColorRect


func _ready() -> void:
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	add_child(_fade_layer)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.957, 0.965, 0.98, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_layer.add_child(_fade_rect)

	get_tree().set_auto_accept_quit(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		go_back()
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and (ke.keycode == KEY_ESCAPE or ke.keycode == KEY_BACK):
			get_viewport().set_input_as_handled()
			go_back()


func go_to(screen: Screen, add_to_history: bool = true) -> void:
	if _is_transitioning:
		return
	var target_path: String = String(SCREEN_PATHS.get(screen, ""))
	if target_path.is_empty():
		push_error("SceneRouter: unknown screen %s" % str(screen))
		return
	if add_to_history and current_screen != Screen.SPLASH and current_screen != screen:
		_history.append(current_screen)
	_transition_to(screen, target_path)


func replace_with(screen: Screen) -> void:
	_history.clear()
	go_to(screen, false)


func go_back() -> void:
	if _is_transitioning:
		return
	# Let the active screen close any open modal overlay first.
	var active: Node = get_tree().current_scene
	if active != null and active.has_method("on_back_requested"):
		if bool(active.call("on_back_requested")):
			return
	if _history.is_empty():
		if current_screen != Screen.MAIN_MENU and current_screen != Screen.SPLASH:
			AudioManager.play_back()
			replace_with(Screen.MAIN_MENU)
		else:
			get_tree().quit()
		return
	AudioManager.play_back()
	var prev: Screen = _history.pop_back()
	_transition_to(prev, String(SCREEN_PATHS[prev]))


func _transition_to(screen: Screen, path: String) -> void:
	_is_transitioning = true
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween_out: Tween = create_tween()
	tween_out.tween_property(_fade_rect, "color:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE)
	await tween_out.finished

	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("SceneRouter: failed to load scene %s (err=%d)" % [path, err])
		_fade_rect.color.a = 0.0
		_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_is_transitioning = false
		return

	current_screen = screen
	await get_tree().process_frame

	var tween_in: Tween = create_tween()
	tween_in.tween_property(_fade_rect, "color:a", 0.0, 0.16).set_trans(Tween.TRANS_SINE)
	await tween_in.finished

	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_is_transitioning = false

extends Node
## Session-wide runtime state shared across screens (autoload: GameState).
## Holds the active game mode, configurable rules, drafted armies, and last battle report.

enum GameMode {
	CUSTOM_DUEL,
	SANDBOX,
	CAMPAIGN,
	QUICK_SKIRMISH,
}

enum Team {
	RED = 0,
	BLUE = 1,
}

signal mode_changed(new_mode: GameMode)
signal armies_changed()

const DEFAULT_RULES_PATH: String = "res://data/default_game_rules.tres"

var rules: GameRules = null
var current_mode: GameMode = GameMode.CUSTOM_DUEL
var campaign_level_index: int = 0
var active_team: Team = Team.RED
var selected_unit_id: StringName = &"infantry"
var battle_seed: int = 0
var is_replay: bool = false
var sandbox_difficulty: int = 0  # SandboxAI.Difficulty (0=Easy, 1=Moderate, 2=Hard, 3=Insane)
var sandbox_ai_seed: int = 104729

## Drafted unit placements before combat begins.
## Each entry: {"unit_id": StringName, "team": int, "position": Vector2}
var draft_units: Array[Dictionary] = []

## Latest completed battle summary (populated in Phase 5/6).
var last_battle_result: Dictionary = {}


func _ready() -> void:
	var loaded: Resource = load(DEFAULT_RULES_PATH)
	if loaded is GameRules:
		rules = loaded as GameRules
	else:
		rules = GameRules.new()
	if battle_seed == 0:
		battle_seed = int(Time.get_unix_time_from_system()) & 0x7FFFFFFF


func set_mode(mode: GameMode) -> void:
	current_mode = mode
	mode_changed.emit(mode)


func get_mode_display_name(mode: GameMode = current_mode) -> String:
	match mode:
		GameMode.CUSTOM_DUEL:
			return "Custom Battle"
		GameMode.SANDBOX:
			return "Sandbox Mode"
		GameMode.CAMPAIGN:
			return "Campaign"
		GameMode.QUICK_SKIRMISH:
			return "Quick Skirmish"
		_:
			return "Custom Battle"


func get_mode_description(mode: GameMode) -> String:
	match mode:
		GameMode.CUSTOM_DUEL:
			return "Draw both Red and Blue armies on opposite sides, then launch a fair tactical clash."
		GameMode.SANDBOX:
			return "Unlimited armies vs adaptive AI opponent across Easy (1.0x), Moderate (1.25x), Hard (1.5x), and Insane (2.0x)."
		GameMode.CAMPAIGN:
			return "Battle handcrafted enemy formations across progressive stages to earn coins and unlocks."
		GameMode.QUICK_SKIRMISH:
			return "Jump straight into a balanced preset formation clash to test units and speeds instantly."
		_:
			return ""


func get_team_color(team: Team) -> Color:
	if team == Team.RED:
		return Color(0.88, 0.24, 0.24, 1.0)
	return Color(0.18, 0.48, 0.90, 1.0)


func get_team_light_color(team: Team) -> Color:
	if team == Team.RED:
		return Color(0.99, 0.89, 0.89, 1.0)
	return Color(0.87, 0.93, 1.0, 1.0)


func get_team_name(team: Team) -> String:
	return "Red" if team == Team.RED else "Blue"


func clear_draft() -> void:
	draft_units.clear()
	armies_changed.emit()


func clear_team(team: Team) -> void:
	var kept: Array[Dictionary] = []
	for item in draft_units:
		if int(item.get("team", -1)) != int(team):
			kept.append(item)
	draft_units = kept
	armies_changed.emit()


func count_team_units(team: Team) -> int:
	var total: int = 0
	for item in draft_units:
		if int(item.get("team", -1)) == int(team):
			total += 1
	return total

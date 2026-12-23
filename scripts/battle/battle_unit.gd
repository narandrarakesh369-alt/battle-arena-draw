class_name BattleUnit
extends RefCounted
## Lightweight runtime combat agent used by BattleSimulation.
## Avoids per-soldier physics bodies so 100+ units simulate cleanly at 60 FPS on Android.

var id: int = 0
var unit_id: StringName = &"infantry"
var def: UnitDefinition = null
var team: int = 0

var pos: Vector2 = Vector2.ZERO
var vel: Vector2 = Vector2.ZERO
var knockback_vel: Vector2 = Vector2.ZERO
var facing_x: float = 1.0

var hp: float = 100.0
var max_hp: float = 100.0
var alive: bool = true
var death_alpha: float = 1.0
var death_progress: float = 0.0

var target_id: int = -1
var retarget_timer: float = 0.0
var cooldown_timer: float = 0.0
var hit_flash: float = 0.0
var attack_swing: float = 0.0
var bob_phase: float = 0.0
var damage_multiplier: float = 1.0

# Real per-unit combat stats
var damage_dealt: float = 0.0
var damage_taken: float = 0.0
var kills: int = 0


func setup(p_id: int, p_def: UnitDefinition, p_team: int, p_pos: Vector2, p_bob_phase: float) -> void:
	id = p_id
	unit_id = p_def.id
	def = p_def
	team = p_team
	pos = p_pos
	vel = Vector2.ZERO
	knockback_vel = Vector2.ZERO
	facing_x = 1.0 if p_team == int(GameState.Team.RED) else -1.0
	max_hp = p_def.max_health
	hp = p_def.max_health
	alive = true
	death_alpha = 1.0
	death_progress = 0.0
	target_id = -1
	retarget_timer = 0.0
	cooldown_timer = 0.15 + fmod(p_bob_phase, 0.35)
	hit_flash = 0.0
	attack_swing = 0.0
	bob_phase = p_bob_phase
	damage_multiplier = 1.0
	damage_dealt = 0.0
	damage_taken = 0.0
	kills = 0

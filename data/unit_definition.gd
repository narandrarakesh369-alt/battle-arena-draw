class_name UnitDefinition
extends Resource
## Data resource describing a unit archetype in Battle Arena Draw.
## All combat, movement, visual, and economy parameters are data-driven
## so units can be balanced without editing simulation scripts.

enum UnitType {
	INFANTRY,
	ARCHER,
	SPEARMAN,
	SHIELD_BEARER,
	HEAVY_WARRIOR,
	COMMANDER,
}

enum AttackStyle {
	MELEE,
	RANGED,
}

@export_group("Identity")
@export var id: StringName = &"infantry"
@export var display_name: String = "Infantry"
@export var unit_type: UnitType = UnitType.INFANTRY
@export var role_label: String = "Frontline"
@export_multiline var description: String = ""

@export_group("Combat Stats")
@export var max_health: float = 100.0
@export var damage: float = 14.0
@export var attack_range: float = 34.0
@export var attack_cooldown: float = 0.85
@export var attack_style: AttackStyle = AttackStyle.MELEE
@export var projectile_speed: float = 420.0
@export var knockback_force: float = 95.0
@export var armor: float = 0.0  ## Flat damage reduction capped at 75% in combat.

@export_group("Movement & Size")
@export var move_speed: float = 115.0
@export var radius: float = 13.0
@export var separation_radius: float = 28.0
@export var mass: float = 1.0

@export_group("Economy & Editor")
@export var cost_points: int = 10
@export var unlocked_by_default: bool = true
@export var unlock_coin_cost: int = 0
@export var aura_radius: float = 0.0  ## Used by Commander to buff nearby allies.
@export var aura_damage_bonus: float = 0.0

@export_group("Visual Identity")
@export var emblem_symbol: String = "I"
@export var accent_tint: Color = Color(0.95, 0.72, 0.25, 1.0)

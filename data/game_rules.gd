class_name GameRules
extends Resource
## Configurable rules converting player touch strokes into army units
## and governing baseline battlefield limits for Battle Arena Draw.

@export_group("Drawing to Unit Conversion")
## Base distance (in battlefield pixels) between spawned units along a stroke.
@export var base_spawn_spacing: float = 34.0
## Multiplier range applied as brush size increases (more density/spread).
@export var min_brush_size: float = 16.0
@export var max_brush_size: float = 96.0
@export var default_brush_size: float = 36.0
## Lateral jitter factor relative to brush size when painting thicker rows.
@export var brush_spread_ratio: float = 0.42
## How many parallel rows appear at maximum brush width.
@export var max_units_per_dab: int = 3
## Minimum stroke length (pixels) required to emit a single unit on tap.
@export var tap_places_single_unit: bool = true

@export_group("Army & Performance Limits")
@export var default_max_units_per_team: int = 50
@export var hard_max_total_units: int = 120
@export var battlefield_padding: float = 28.0
@export var enforce_side_divider_in_duel: bool = true
@export var center_divider_gap: float = 24.0

@export_group("Battle Simulation Defaults")
@export var default_speed_options: PackedFloat32Array = PackedFloat32Array([0.5, 1.0, 2.0, 3.0])
@export var hit_flash_duration: float = 0.12
@export var projectile_pool_size: int = 120
@export var effect_pool_size: int = 96

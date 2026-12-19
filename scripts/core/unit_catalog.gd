class_name UnitCatalog
extends RefCounted
## Central registry loading all UnitDefinition resources from data/units/.

const UNIT_PATHS: Array[String] = [
	"res://data/units/infantry.tres",
	"res://data/units/archer.tres",
	"res://data/units/spearman.tres",
	"res://data/units/shield_bearer.tres",
	"res://data/units/heavy_warrior.tres",
	"res://data/units/commander.tres",
]

static var _cache: Array[UnitDefinition] = []
static var _by_id: Dictionary = {}


static func get_all() -> Array[UnitDefinition]:
	if _cache.is_empty():
		_load_all()
	return _cache


static func get_by_id(unit_id: StringName) -> UnitDefinition:
	if _by_id.is_empty():
		_load_all()
	return _by_id.get(unit_id, null) as UnitDefinition


static func get_by_type(unit_type: UnitDefinition.UnitType) -> UnitDefinition:
	for def in get_all():
		if def.unit_type == unit_type:
			return def
	return null


static func _load_all() -> void:
	_cache.clear()
	_by_id.clear()
	for path in UNIT_PATHS:
		var res: Resource = load(path)
		if res is UnitDefinition:
			var def: UnitDefinition = res as UnitDefinition
			_cache.append(def)
			_by_id[def.id] = def
		else:
			push_warning("UnitCatalog: failed to load UnitDefinition at %s" % path)

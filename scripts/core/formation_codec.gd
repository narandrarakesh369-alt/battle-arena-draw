class_name FormationCodec
extends RefCounted
## Serializes and deserializes army formations using normalized [0..1] battlefield coordinates.
## Produces compact shareable text codes ("BAD1:<base64>") so formations work identically
## across different Android landscape aspect ratios.

const PREFIX: String = "BAD1:"


static func encode_units(units: Array[Dictionary]) -> String:
	var compact: Array = []
	for u in units:
		var pos: Vector2 = u.get("norm_pos", Vector2(0.5, 0.5)) as Vector2
		compact.append([
			String(u.get("unit_id", &"infantry")),
			int(u.get("team", 0)),
			snappedf(pos.x, 0.001),
			snappedf(pos.y, 0.001),
			bool(u.get("locked", false)),
		])
	var json_text: String = JSON.stringify(compact)
	var b64: String = Marshalls.utf8_to_base64(json_text)
	return PREFIX + b64


static func decode_units(code: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var trimmed: String = code.strip_edges()
	if not trimmed.begins_with(PREFIX):
		return result
	var b64: String = trimmed.substr(PREFIX.length())
	var json_text: String = Marshalls.base64_to_utf8(b64)
	if json_text.is_empty():
		return result
	var parsed: Variant = JSON.parse_string(json_text)
	if typeof(parsed) != TYPE_ARRAY:
		return result
	for entry in (parsed as Array):
		if typeof(entry) != TYPE_ARRAY or (entry as Array).size() < 4:
			continue
		var arr: Array = entry as Array
		var uid: StringName = StringName(String(arr[0]))
		if UnitCatalog.get_by_id(uid) == null:
			continue
		var team: int = clampi(int(arr[1]), 0, 1)
		var nx: float = clampf(float(arr[2]), 0.02, 0.98)
		var ny: float = clampf(float(arr[3]), 0.04, 0.96)
		var locked: bool = bool(arr[4]) if arr.size() >= 5 else false
		result.append({
			"unit_id": uid,
			"team": team,
			"norm_pos": Vector2(nx, ny),
			"locked": locked,
		})
	return result


static func duplicate_units(units: Array[Dictionary]) -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for u in units:
		copy.append({
			"unit_id": StringName(u.get("unit_id", &"infantry")),
			"team": int(u.get("team", 0)),
			"norm_pos": Vector2(u.get("norm_pos", Vector2(0.5, 0.5))),
			"locked": bool(u.get("locked", false)),
		})
	return copy


static func make_unit_entry(unit_id: StringName, team: int, norm_pos: Vector2, locked: bool = false) -> Dictionary:
	return {
		"unit_id": unit_id,
		"team": team,
		"norm_pos": Vector2(clampf(norm_pos.x, 0.02, 0.98), clampf(norm_pos.y, 0.04, 0.96)),
		"locked": locked,
	}

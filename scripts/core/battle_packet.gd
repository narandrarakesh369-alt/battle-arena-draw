class_name BattlePacket
extends RefCounted
## Serializes a complete deterministic battle setup (seed + mode + armies).
## Used for reproducible local replays today and prepared as the wire payload
## contract for future online multiplayer (no networking in MVP v1).

const PROTOCOL_VERSION: int = 1


static func build_packet(mode: GameState.GameMode, seed_val: int, draft_units: Array[Dictionary]) -> Dictionary:
	return {
		"v": PROTOCOL_VERSION,
		"mode": int(mode),
		"seed": seed_val,
		"formation": FormationCodec.encode_units(draft_units),
	}


static func serialize(packet: Dictionary) -> String:
	return JSON.stringify(packet)


static func deserialize(raw_json: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(raw_json)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var dict: Dictionary = parsed as Dictionary
	if int(dict.get("v", 0)) != PROTOCOL_VERSION:
		return {}
	var code: String = String(dict.get("formation", ""))
	if not code.begins_with(FormationCodec.PREFIX):
		return {}
	return {
		"v": PROTOCOL_VERSION,
		"mode": int(dict.get("mode", 0)),
		"seed": int(dict.get("seed", 1)),
		"units": FormationCodec.decode_units(code),
	}

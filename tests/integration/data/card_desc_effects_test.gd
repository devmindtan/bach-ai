extends RefCounted
## Plan 2026-12-03 T3: a skill card's text matches what the skill does. Every status the description names
## must come from its on_hit or its zone, and every status the data applies must be named in the text
## (a player reads the card to build reactions: B2 synergy line, A2 reactions).

var failures: Array[String] = []

## Statuses each zone kind puts on what stands in it (src/run/run_zones.gd step_zones).
const ZONE_STATUSES := {"burn": ["burn"], "poison": ["poison", "corrode", "slow"], "smoke": ["confuse"]}
## Other words the card text uses for a status, besides its name in statuses.json.
const ALIASES := {"stun": ["trói chân"], "burn": ["thiêu đốt"], "holy_mark": ["ấn thánh"],
	"corrode": ["ăn mòn"], "poison": ["trúng độc"]}


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


static func _says(desc: String, sid: String, name: String) -> bool:
	var words: Array = [name.to_lower()]
	words.append_array(ALIASES.get(sid, []))
	for w: String in words:
		if desc.contains(w):
			return true
	return false


func test_every_skill_card_names_exactly_the_statuses_its_data_applies() -> void:
	var statuses: Dictionary = GameData.load_json("res://assets/data/statuses.json")["statuses"]
	for cls in ["knight", "mage", "archer", "assassin"]:
		var data: Dictionary = GameData.load_json("res://assets/data/upgrades_%s.json" % cls)
		for card: Dictionary in data["upgrades"]:
			var sk: Dictionary = data["skills"].get(String(card["id"]), {})
			if sk.is_empty():
				continue
			var applies: Array = []
			for h: Dictionary in sk.get("on_hit", []):
				applies.append(String(h["status"]))
			var zone: Dictionary = sk.get("zone", {})
			applies.append_array(ZONE_STATUSES.get(String(zone.get("kind", "")), []))
			var desc := String(card["desc"]).to_lower()
			for sid: String in statuses:
				var said := _says(desc, sid, String(statuses[sid]["name"]))
				_check(said == applies.has(sid), "%s %s: text %s %s but data %s it (%s)" % [cls, card["id"],
					"names" if said else "does not name", statuses[sid]["name"],
					"applies" if applies.has(sid) else "does not apply", card["desc"]])

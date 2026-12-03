extends RefCounted
## Plan A3 (2026-12-03): every skill's measured DPS at level 5 on a crowd (tools/skill_dps.py ->
## production/balance/skill-dps.json) sits in its rarity's band, give or take 30% (the bench is a fixed field, not a
## run). Utility skills ("utility": true: Bom khói, Đánh dấu, Lưới) are left out. Re-run the bench after changing a
## skill's numbers; a stale table fails here when a skill is missing from it.

var failures: Array[String] = []

const BANDS := {"common": [450.0, 900.0], "rare": [600.0, 1200.0], "epic": [750.0, 1500.0], "legendary": [900.0, 1800.0]}
const SLACK := 0.3


func test_skills_sit_in_their_rarity_dps_band() -> void:
	var table: Dictionary = GameData.load_json("res://production/balance/skill-dps.json")
	var rows: Dictionary = {}
	for r: Dictionary in table.get("rows", []):
		rows[String(r["id"])] = r
	for cls in ["knight", "mage", "archer", "assassin"]:
		var d := GameData.load_json("res://assets/data/upgrades_%s.json" % cls)
		for u: Dictionary in d.get("upgrades", []):
			var sid := String(u["id"])
			var ts: Dictionary = d.get("skills", {}).get(sid, {})
			if String(u.get("kind", "")) != "skill" or ts.is_empty() or String(ts.get("cast", "")) in ["", "active"]:
				continue
			if bool(ts.get("utility", false)):
				continue
			if not rows.has(sid):
				failures.append("%s/%s is not in skill-dps.json: run tools/skill_dps.py" % [cls, sid])
				continue
			var band: Array = BANDS.get(String(u.get("rarity", "common")), [0.0, 1e9])
			var v := float(rows[sid]["crowd"])
			if v < float(band[0]) * (1.0 - SLACK) or v > float(band[1]) * (1.0 + SLACK):
				failures.append("%s/%s (%s): %.0f DPS, band %s" % [cls, sid, u.get("rarity"), v, band])

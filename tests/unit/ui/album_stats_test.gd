extends RefCounted
## User 2026-12-03: the album's monster page missed numbers (armour, run speed...). Every monster shows its
## hp, damage, run speed, armour, xp and way of fighting; specials (shield, split, dodge...) are named.

var failures: Array[String] = []
const Album := preload("res://src/front/album.gd")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_every_monster_lists_its_core_numbers_and_specials() -> void:
	var d: Dictionary = GameData.load_json("res://assets/data/monsters.json")
	var all: Dictionary = d.get("monsters", d)
	for id: String in all:
		if not all[id] is Dictionary:
			continue
		var labels := Album.monster_facts(all[id]).map(func(f: Array) -> String: return String(f[0]))
		for want in ["Máu (ải 1)", "Sát thương", "Tốc độ chạy", "Giáp", "Kinh nghiệm", "Cách đánh"]:
			_check(labels.has(want), "%s: album shows %s, got %s" % [id, want, labels])
		_check(not Album.monster_facts(all[id]).any(func(f: Array) -> bool: return String(f[1]) == "—"),
			"%s: its behaviour has an album name" % id)
	var guard: Array = Album.monster_facts(all["shield_goblin"]).filter(func(f: Array) -> bool: return f[0] == "Giáp")
	_check(String(guard[0][1]) == "−75% phía trước", "shield goblin armour reads its front guard: %s" % [guard])
	_check(Album.monster_skills(all["mire_slime"], all).contains("Đỉa Con"), "Đỉa Mẹ names what it splits into")
	_check(Album.monster_skills(all["marsh_bat"], all).to_lower().contains("né đòn"), "Chuồn Chuồn Đầm dodges")

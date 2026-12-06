extends RefCounted
## User 2026-12-06 "soát tiếp các tiếng còn thiếu": audited from the player's actions (LESSONS 2026-12-06). Each
## action below must play a sound that fits it. Source checks: these paths need a whole run to reach.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _src(path: String) -> String:
	return FileAccess.get_file_as_string(path)


## The text of [param path] from [param from] up to the next [param to].
func _part(path: String, from: String, to: String) -> String:
	var s := _src(path)
	var a := s.find(from)
	if a < 0:
		return ""
	var b := s.find(to, a + from.length())
	return s.substr(a, (b if b > 0 else s.length()) - a)


func test_undying_revive_has_a_sound() -> void:
	_check(_part("res://src/run/run.gd", "func try_undying", "\nfunc ").contains("Sfx.play"), "Bất tử revive is silent")


func test_burn_aura_has_a_sound() -> void:
	_check(_part("res://src/run/run.gd", "\"burn_aura\":", "\"freeze_nova\":").contains("Sfx.play"), "Hoả y / Màn đêm is silent")


func test_monster_bolt_has_a_sound() -> void:
	_check(_part("res://src/run/core/enemies.gd", "func fire_bolt", "\nfunc ").contains("Sfx.play"), "a monster's shot is silent")


func test_sword_ring_sounds_like_swords() -> void:
	_check(_src("res://assets/data/upgrades_knight.json").contains("\"sfx\": \"sword_spin\""), "Thánh kiếm plays the earth 'quake'")
	_check(_part("res://src/run/core/special_pulse.gd", "func step", "\nfunc ").contains("Sfx.play"), "Thánh kiếm beats are silent")


func test_equipping_is_not_a_coin_sound() -> void:
	var eq := _src("res://src/front/equipment.gd")
	_check(not eq.contains("equip(_cls, _view)\n\t\t\tSfx.play(\"buy\")"), "equipping plays the coin 'buy' sound")
	_check(eq.contains("Sfx.play(\"equip\")") and eq.contains("Sfx.play(\"unequip\")"), "wear / take off have their own sounds")

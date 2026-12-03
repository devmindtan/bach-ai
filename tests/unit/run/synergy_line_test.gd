extends RefCounted
## B1 (production/plans/2026-12-03-player-feedback.md): a level-up card names the reaction its status takes part
## in, and marks it when an owned skill already puts the partner status.

const Run := preload("res://src/run/run.gd")
const REACTS := {"toxic_blast": {"name": "Nổ khí độc", "on": ["burn", "poison"], "needs": ["poison", "burn"]}}

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _run(owned: Dictionary) -> Node:
	var r: Node = Run.new()
	r.pool = {"skills": {"fire": {"on_hit": [{"status": "burn"}]}, "venom": {"on_hit": [{"status": "poison"}]},
		"plain": {}}}
	r.status_defs = {"burn": {"name": "Bỏng"}, "poison": {"name": "Trúng độc"}}
	r.levels = owned
	return r


func test_card_names_its_reaction() -> void:
	var r := _run({})
	var s: Array = r.synergy_line("fire", REACTS)
	_check(String(s[0]) == "Gây Bỏng: cùng Trúng độc → Nổ khí độc", "got '%s'" % s[0])
	_check(not bool(s[1]), "no owned poison skill: not marked as fitting")
	r.free()


func test_card_fits_when_partner_is_owned() -> void:
	var r := _run({"venom": 1})
	_check(bool(r.synergy_line("fire", REACTS)[1]), "venom owned: Bỏng fits the build")
	r.free()


func test_partner_from_a_higher_level_does_not_fit_yet() -> void:
	var r := _run({"venom": 1})
	r.pool["skills"]["venom"] = {"on_hit": [{"status": "poison", "from": 3}]}
	_check(not bool(r.synergy_line("fire", REACTS)[1]), "venom poisons from level 3: at level 1 it does not fit yet")
	r.free()


func test_plain_card_has_no_line() -> void:
	var r := _run({})
	_check(String(r.synergy_line("plain", REACTS)[0]) == "", "a skill without statuses shows nothing")
	r.free()


func test_build_summary_lists_statuses_and_reactions() -> void:
	var r := _run({"fire": 1, "venom": 1})
	var bs: Array = r.build_summary(REACTS)
	_check((bs[0] as Array).has("Bỏng") and (bs[0] as Array).has("Trúng độc"), "statuses: %s" % [bs[0]])
	_check((bs[1] as Array) == ["Nổ khí độc"], "reactions: %s" % [bs[1]])
	r.free()

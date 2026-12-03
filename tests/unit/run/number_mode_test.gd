extends RefCounted
## A1 (production/plans/2026-12-03-player-feedback.md): Số sát thương has Tất cả / Chỉ chí mạng / Tắt; the
## crit-only mode still shows the hero's own losses (F1).

const Run := preload("res://src/run/run.gd")

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_all_shows_plain_hits() -> void:
	_check(Run.number_shown(Prefs.NUMBERS_ALL, false, 0), "Tất cả shows a plain hit")


func test_crit_only_hides_plain_hits_keeps_crits_and_hero_loss() -> void:
	_check(not Run.number_shown(Prefs.NUMBERS_CRIT, false, 0), "a plain hit is hidden")
	_check(Run.number_shown(Prefs.NUMBERS_CRIT, true, 0), "a crit shows")
	_check(Run.number_shown(Prefs.NUMBERS_CRIT, false, 3), "the hero's own loss shows")


func test_off_hides_everything() -> void:
	_check(not Run.number_shown(Prefs.NUMBERS_OFF, true, 3), "Tắt hides even crits and hero loss")

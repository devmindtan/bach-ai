extends RefCounted
## Phone audit 2026-12-08: a locked lobby tab (Kỹ năng, Bộ thẻ, Quay đồ before their stage) did nothing when touched;
## the PC says "Mở khi qua ải N.". A locked phone tab runs its "why" callback (the lobby shows that note).

var failures: Array[String] = []


func test_locked_tab_runs_its_why() -> void:
	var host := Control.new()
	var hit := [0]
	var tabs := [["nav_deck", "Bộ thẻ", false, func() -> void: failures.append("locked tab opened its screen"),
		func() -> void: hit[0] += 1]]
	var bs: Array[Button] = MobileKit.tab_bar(host, Vector2(1560, 720), 1100.0, tabs)
	bs[0].pressed.emit()
	if hit[0] != 1:
		failures.append("locked tab gave no feedback")
	host.free()


func test_lobby_passes_the_lock_text() -> void:
	var src := FileAccess.get_file_as_string("res://src/lobby/lobby.gd")
	if not src.contains("_lock_text(feature), UiIcons.texture(\"nav_lock\"), true, MobileKit.TAB_H)"):
		failures.append("lobby phone tabs do not show why a tab is locked")

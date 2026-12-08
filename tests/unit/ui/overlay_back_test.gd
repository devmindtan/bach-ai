extends RefCounted
## Phone audit 2026-12-08: with a phone overlay page up (Chỉ số đầy đủ, Tỉ lệ thẻ, Chi tiết ải) the screen under it is
## hidden and its own back handler skips, so Esc / the Android back did nothing. overlay_back closes the page as its
## ◂ button does.

var failures: Array[String] = []


func test_back_closes_the_overlay() -> void:
	var page := Control.new()
	var hit := [0]
	MobileKit.top_bar(page, 1560.0, "Trang", func() -> void: hit[0] += 1, [], Callable())
	var catcher: Node = MobileKit.overlay_back(page)
	var ev := InputEventAction.new()
	ev.action = &"ui_cancel"
	ev.pressed = true
	catcher._unhandled_input(ev)
	if hit[0] != 1:
		failures.append("back on an overlay page ran its ◂ %d times, want 1" % hit[0])
	page.free()


func test_every_overlay_page_catches_back() -> void:
	for f: String in ["res://src/lobby/lobby.gd", "res://src/front/deck.gd", "res://src/front/stage_select.gd"]:
		var src := FileAccess.get_file_as_string(f)
		if src.contains("MobileKit.top_bar(page") and not src.contains("MobileKit.overlay_back(page)"):
			failures.append("%s: an overlay page does not catch back" % f)

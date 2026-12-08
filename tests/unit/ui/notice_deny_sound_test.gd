extends RefCounted
## 2026-12-08: phone buttons that were disabled (thud "ui_deny" on a click) now take the touch and show a red
## Notice.note instead, and the thud was lost. A warning note plays "ui_deny"; a done note does not.

var failures: Array[String] = []


func test_warning_note_plays_the_deny_sound() -> void:
	var audio: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Audio")
	if audio == null:
		failures.append("no Audio autoload")
		return
	var was: bool = audio.record
	audio.record = true
	audio.played.clear()
	Notice.note("Thiếu vàng", "Cần 25 vàng", null, true)
	if not audio.played.has("ui_deny"):
		failures.append("a warning note played no ui_deny (%s)" % [audio.played])
	audio.played.clear()
	Notice.note("Đã lưu")
	if audio.played.has("ui_deny"):
		failures.append("a done note played ui_deny")
	audio.played.clear()
	audio.record = was

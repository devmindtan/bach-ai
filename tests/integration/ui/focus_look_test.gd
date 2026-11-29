extends RefCounted
## The focused row keeps its look after a mouse click elsewhere (user 2026-11-29: the Mục lục row "Album" went blank:
## Godot hid the focus box after a pointer event while the row kept focus and its paper-coloured text).

var failures: Array[String] = []


func test_focus_state_always_shown() -> void:
	if int(ProjectSettings.get_setting("gui/common/show_focus_state_on_pointer_event", 1)) != 2:
		failures.append("gui/common/show_focus_state_on_pointer_event must be 2 (Always)")

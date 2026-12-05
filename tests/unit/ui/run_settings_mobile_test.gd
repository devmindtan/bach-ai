extends RefCounted
## Emulator 2026-12-05: Cài đặt opened from the run's pause panel was the PC list (window rows, cut off at the
## bottom, no ◂ back). On a phone the run must open the phone settings page.

var failures: Array[String] = []


func test_run_settings_use_the_phone_page_on_a_phone() -> void:
	var page := SettingsPanel.for_run(func() -> void: pass, true)
	if page is VBoxContainer:
		failures.append("the run still builds the PC settings list on a phone")
	page.free()
	var pc := SettingsPanel.for_run(func() -> void: pass, false)
	if not pc is VBoxContainer:
		failures.append("the PC run settings changed")
	pc.free()


func test_the_pause_panel_opens_for_run() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	if not src.contains("SettingsPanel.for_run("):
		failures.append("run_panels.show_settings does not use SettingsPanel.for_run")

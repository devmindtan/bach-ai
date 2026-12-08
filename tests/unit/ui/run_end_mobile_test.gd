extends RefCounted
## Android plan (user 2026-12-08 chose design-web mobile-runend direction 2): on a phone the run-end panel is
## RunEndMobile, not the PC panel shrunk (~10 px text), and it keeps every tab of the PC table.

var failures: Array[String] = []


func test_phone_routes_to_run_end_mobile() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	if not src.contains("RunEndMobile.show("):
		failures.append("show_end does not build RunEndMobile on a phone")


func test_phone_keeps_every_tab() -> void:
	for v: String in ["dealt", "taken", "heal", "time"]:
		if not RunEndMobile.TABS.has(v):
			failures.append("phone run-end lacks the %s tab" % v)

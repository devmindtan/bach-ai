extends RefCounted
## Phone audit 2026-12-08: the bottom notes kept their PC 18/15 px ink and centred on the 1280 frame, so on a 1560
## phone they sat left of centre and read small. Phone notes use the phone text sizes and the real width.

var failures: Array[String] = []


func test_phone_note_sizes() -> void:
	var pc: Dictionary = Notice.note_style(false)
	var ph: Dictionary = Notice.note_style(true)
	if int(pc["title"]) != 18 or int(pc["sub"]) != 15:
		failures.append("PC note sizes changed: %s" % pc)
	if int(ph["title"]) < 28 or int(ph["sub"]) < 24 or int(ph["icon"]) < 36:
		failures.append("phone note too small: %s" % ph)


func test_note_centres_on_given_width() -> void:
	if Notice.note_x(1560.0, 400.0) != 580.0:
		failures.append("note x on a 1560 phone: %s, want 580" % Notice.note_x(1560.0, 400.0))


func test_phone_notes_sit_above_the_tab_bar() -> void:
	if Notice.note_bottom(720.0, true, MobileKit.TAB_H) > 720.0 - MobileKit.TAB_H:
		failures.append("phone note bottom %s covers the tab bar" % Notice.note_bottom(720.0, true, MobileKit.TAB_H))
	if Notice.note_bottom(720.0, true) != Notice.NOTE_BOTTOM:
		failures.append("phone notes without a bar moved off the bottom")
	if Notice.note_bottom(720.0, false, MobileKit.TAB_H) != Notice.NOTE_BOTTOM:
		failures.append("PC note bottom moved")

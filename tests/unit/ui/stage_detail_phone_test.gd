extends RefCounted
## Android step 0 (E2): on a phone, D / --stage-detail opened the PC paper sheet over the phone stage page (another
## style, covering the right column). The phone has no Chi tiết sheet until one is designed on design-web.

var failures: Array[String] = []


func test_phone_opens_no_paper_sheet() -> void:
	var scr: GDScript = load("res://src/front/stage_select.gd")
	if scr.detail_sheet_allowed(true):
		failures.append("the PC Chi tiết sheet opens on a phone")
	if not scr.detail_sheet_allowed(false):
		failures.append("the PC Chi tiết sheet no longer opens on PC")

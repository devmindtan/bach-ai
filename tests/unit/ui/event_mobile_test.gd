extends RefCounted
## Android gaps (design-web mobile-gaps shop / altar): on a phone the trader and the altar are EventMobile pages,
## not the PC panels shrunk (~13 px text); every ware gets an icon from what it gives.

var failures: Array[String] = []


func test_phone_routes_events() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/run_panels.gd")
	for f: String in ["EventMobile.show_shop(", "EventMobile.show_altar("]:
		if not src.contains(f):
			failures.append("run_panels does not call %s on a phone" % f)


func test_ware_icons() -> void:
	var cases := [[{"buff": "haste_rune"}, "haste_rune"], [{"chest": 1}, "chest"], [{"heal": 0.5}, "heart"], [{"gold": 60}, "coin"]]
	for c: Array in cases:
		if EventMobile.icon_of(c[0]) != c[1]:
			failures.append("%s → %s, want %s" % [c[0], EventMobile.icon_of(c[0]), c[1]])

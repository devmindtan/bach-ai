extends RefCounted
## Android gaps (design-web mobile-gaps equip): the phone equipment page has a Chỉ số tab with the hero's totals.

var failures: Array[String] = []


func test_phone_stats_tab() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/equipment.gd")
	for f: String in ['["stats", "Chỉ số"]', "if _m_tab == \"stats\":", "_stats_with(worn)"]:
		if not src.contains(f):
			failures.append("phone equipment lacks %s" % f)

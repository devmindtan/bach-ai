extends RefCounted
## Plan V8 (user picked "Cuộn trước cổng", 2026-12-04): the Credits screen. Every licence file in assets/credits is
## named by a section of assets/data/credits.json (CC-BY / OFL / LPC require the credit to reach the player).

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func test_every_credits_file_has_a_section_on_the_credits_screen() -> void:
	var data: Dictionary = GameData.load_json("res://assets/data/credits.json")
	var named := []
	for s: Dictionary in data.get("sections", []):
		named.append_array(s.get("files", []))
		_check(String(s.get("title", "")) != "" and not (s.get("lines", []) as Array).is_empty(), "a section without title or lines")
	for f in DirAccess.get_files_at("res://assets/credits"):
		if f.ends_with(".txt") or f == "CREDITS.md":
			_check(named.has(f), "assets/credits/%s is not credited on screen" % f)


func test_title_menu_opens_the_credits_screen() -> void:
	_check(FileAccess.get_file_as_string("res://src/front/title.gd").contains("res://src/front/credits.tscn"), "title links credits")
	_check(ResourceLoader.exists("res://src/front/credits.tscn"), "credits scene exists")

extends RefCounted
## User 2026-12-09 ("trên android nội tại thiếu icon của nó"): the PC character panel draws the passive's icon
## beside "Nội tại: …" (run_panels _icon(pv.id)); the phone character page showed the name and text only.

var failures: Array[String] = []


func test_phone_character_passive_has_its_icon() -> void:
	var src := FileAccess.get_file_as_string("res://src/run/ui/level_up_mobile.gd")
	var body := src.get_slice("static func show_character(", 1).get_slice("\nstatic func ", 0)
	var at := body.find("Nội tại")
	if at < 0:
		failures.append("show_character has no passive line")
		return
	var block := body.substr(maxi(0, at - 600), 1200)
	if not block.contains("icon_texture(String(pv.get(\"id\""):
		failures.append("the phone passive line has no icon (run.icon_texture(pv.id))")


## Every class passive has an icon (assassinate had none: no card icon, no pixel sheet).
func test_every_passive_has_an_icon() -> void:
	var d: Dictionary = GameData.load_json("res://assets/data/classes.json")
	var cl: Dictionary = d.get("classes", d)
	for cid: String in cl:
		if not cl[cid] is Dictionary:
			continue
		var pv: Dictionary = (cl[cid] as Dictionary).get("passive", {})
		if not pv.is_empty() and UiIcons.card_texture(String(pv["id"])) == null:
			failures.append("passive %s (%s) has no icon" % [pv["id"], cid])


## The phone create panel draws the passive icon beside "Nội tại: …".
func test_phone_create_panel_passive_has_its_icon() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/characters.gd")
	var body := src.get_slice("func _m_create(", 1).get_slice("\nfunc ", 0)
	if not body.contains("UiIcons.card_texture(String(pv.get(\"id\""):
		failures.append("_m_create has no passive icon")


## User's Android screenshot 2026-12-09: "Qua ải N" sat on the class name of a locked card.
func test_phone_create_lock_line_clears_the_name() -> void:
	var ch: GDScript = load("res://src/front/characters.gd")
	var k: Dictionary = ch.get_script_constant_map()
	if not k.has("M_NAME_Y"):
		failures.append("characters.gd has no M_NAME_Y / M_LOCK_Y layout constants")
		return
	if int(k["M_NAME_Y"]) + int(k["M_NAME_H"]) > int(k["M_LOCK_Y"]):
		failures.append("name %d+%d runs into the lock line at %d" % [k["M_NAME_Y"], k["M_NAME_H"], k["M_LOCK_Y"]])
	if int(k["M_LOCK_Y"]) + int(k["M_LOCK_H"]) > int(k["M_CARD_H"]):
		failures.append("lock line leaves the %d px card" % k["M_CARD_H"])

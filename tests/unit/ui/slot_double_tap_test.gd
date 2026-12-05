extends RefCounted
## User 2026-12-05: "khi bấm vào nhân vật có thể nhấn đúp luôn không cần phải ấn nút chọn nhân vật": a double click
## (a phone's double tap arrives as one, emulated from touch) on a notebook row opens it like "Dùng sổ này".

const Characters := preload("res://src/front/characters.gd")

var failures: Array[String] = []


func _click(double: bool, pressed := true, button := MOUSE_BUTTON_LEFT) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	e.pressed = pressed
	e.double_click = double
	return e


func test_only_a_left_double_click_opens_the_notebook() -> void:
	if not Characters.is_double(_click(true)):
		failures.append("a left double click must open the notebook")
	if Characters.is_double(_click(false)):
		failures.append("a single click only picks the row")
	if Characters.is_double(_click(true, false)):
		failures.append("a release is not a double click")
	if Characters.is_double(_click(true, true, MOUSE_BUTTON_RIGHT)):
		failures.append("a right double click is not one")


func test_both_row_kinds_listen_for_it() -> void:
	var src := FileAccess.get_file_as_string("res://src/front/characters.gd")
	if src.count("_open_on_double(") < 3:   # the helper + the PC row + the phone row
		failures.append("the PC and the phone notebook rows must both open on a double click")

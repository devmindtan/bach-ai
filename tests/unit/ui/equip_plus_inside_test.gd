extends RefCounted
## Android step 0 (E1): the phone bag cell's "+3" / "+10" sat on the cell's 4-6 px rim. Its box, measured with the
## label's own font size, must stay inside the rim.

var failures: Array[String] = []


func test_plus_label_inside_rim() -> void:
	for cs: float in [96.0, 112.0, 128.0]:
		var r: Rect2 = load("res://src/front/equipment.gd").phone_plus_rect(cs)
		var inner := Rect2(Vector2(8, 8), Vector2(cs - 16, cs - 16))
		if not inner.encloses(r):
			failures.append("cell %d label box %s outside %s" % [cs, r, inner])

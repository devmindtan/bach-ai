extends RefCounted
## Android gaps (design-web mobile-gaps lobby): the phone lobby shows the class's starting skill, like the PC notes.

var failures: Array[String] = []


func test_knight_start_skill() -> void:
	var cls: Dictionary = GameData.load_json("res://assets/data/classes.json").get("classes", {}).get("knight", {})
	if cls.is_empty():
		cls = GameData.load_json("res://assets/data/classes.json").get("knight", {})
	var sk: Dictionary = load("res://src/lobby/lobby.gd").start_skill(cls)
	if String(sk.get("desc", "")) == "":
		failures.append("no starting skill with a description for the knight: %s" % [sk])

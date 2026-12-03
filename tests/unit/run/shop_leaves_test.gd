extends RefCounted
## User 2026-12-03: "khi trao đổi xong với thương nhân thì nó phải mất chứ". After the hero buys at least one ware
## and the run resumes, the trader's cart is used up and fades within 2 s like the altar; leaving without buying
## keeps it on the field.

var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _cart(sold: bool) -> Dictionary:
	return {"kind": "cart", "pos": Vector2.ZERO, "offer": {}, "life": 30.0, "hold": 0.0, "used": false,
		"wares": [{"id": "heal", "sold": sold}, {"id": "rerolls"}]}


func test_cart_leaves_after_a_purchase() -> void:
	var me := MapEvents.new()
	me.cfg = {"kinds": {"cart": {"wares": [{}]}}}
	var e := _cart(true)
	me.active.append(e)
	me.close_shops()
	_check(bool(e["used"]), "a cart that sold something is used up")
	_check(float(e["life"]) <= 2.0, "it fades within 2 s, life %.1f" % float(e["life"]))


func test_cart_stays_when_nothing_was_bought() -> void:
	var me := MapEvents.new()
	me.cfg = {"kinds": {"cart": {"wares": [{}]}}}
	var e := _cart(false)
	me.active.append(e)
	me.close_shops()
	_check(not bool(e["used"]) and float(e["life"]) == 30.0, "an untouched cart stays to be visited again")

class_name SceneFade
extends RefCounted
## Plan 2026-12-03 V5: screens that are not the journal (title, run, result…) open with a short fade from the dusk
## dark instead of a hard cut; journal screens keep their PageTurn. Off when Hiệu ứng is Tối thiểu.

const SECONDS := 0.2
const COLOR := Color(0.109804, 0.0705882, 0.133333, 1)   # the boot splash dark


## Covers the screen with [constant COLOR] and fades it out over [constant SECONDS]; returns the layer.
static func play(tree: SceneTree) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.layer = 120
	var rect := ColorRect.new()
	rect.color = COLOR
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(rect)
	tree.root.add_child(layer)
	var tw := layer.create_tween()
	tw.tween_property(rect, "color:a", 0.0, SECONDS)
	tw.tween_callback(layer.queue_free)
	return layer

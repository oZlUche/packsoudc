## 423: the speech bubble beside the opponent's nameplate.
extends RefCounted


static func frame_bubble(t: TestCase, root: Window) -> void:
	t.begin("423 · bubble: framed note, shows a line, stays while paused, goes after its time")
	var anchor := Control.new()
	anchor.position = Vector2(700, 40)
	anchor.size = Vector2(580, 90)
	root.add_child(anchor)
	var b := BarkBubble.new()
	root.add_child(b)
	b.attach(anchor)
	t.check(not b.visible, "hidden until something is said")
	b.say("line one")
	t.check(b.visible and b.shown == "line one" and b.label.text == "line one", "says it")
	t.check(b.has_theme_stylebox_override("panel") or b.theme_type_variation != &"", "never bare text: sits in a panel")
	t.check(anchor.get_global_rect().grow(1.0).encloses(Rect2(b.global_position, Vector2(b.size.x, 1.0))), "sits on the nameplate, right of the name")
	b.tick(10.0, false)
	t.check(b.visible, "a paused replay keeps the line up")
	b.tick(BarkBubble.HOLD - 0.1, true)
	t.check(b.visible, "still up just before its time")
	b.tick(0.2, true)
	t.check(not b.visible and b.shown == "", "gone after its time")
	t.check(BarkBubble.HOLD >= 0.5, "at least half a second at any replay speed")
	b.say("")
	t.check(not b.visible, "an empty line says nothing")
	b.free()
	anchor.free()

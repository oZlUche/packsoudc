extends RefCounted
const Capture := preload("res://tools/mod_675_capture.gd")

static func frame_pickup(t: TestCase, root: Window) -> void:
	var lang := UiText.lang
	for code in ["zh", "en"]:
		t.begin("MOD-675 " + code)
		UiText.lang = code
		var first := Capture.capture(t, root)
		var second := Capture.capture(t, root)
		t.eq(first, second, "seed 5 replay")
		print("MOD675 ", code, " ", JSON.stringify(first))
	UiText.lang = lang

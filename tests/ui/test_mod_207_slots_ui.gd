extends RefCounted
## MOD-207：读档页的「载入」按钮。断写时按下去不切、留在读档页，顶上一句可重试的提示（中英文）；恢复后再按切过去。

const H := preload("res://tests/run/test_mod_207_slot_host.gd")
const GF := preload("res://tests/run/test_game_flow.gd")


static func _key(screen: Node, n: int) -> ScrollKey:
	var keys: Array = []
	for k in screen.find_children("*", "Button", true, false):
		if k is ScrollKey and (k as ScrollKey).text == UiText.t("slots.load"):
			keys.append(k)
	return keys[n - 1] if keys.size() >= n else null


static func _has_text(screen: Node, text: String) -> bool:
	for n in screen.find_children("*", "", true, false):
		if (n is Label and (n as Label).text.contains(text)) or (n is RichTextLabel and (n as RichTextLabel).get_parsed_text().contains(text)):
			return true
	return false


static func frame_load_button(t: TestCase, root: Window) -> void:
	t.begin("MOD-207 · 读档页：断写时按 B 的「载入」留在页上、A 999 不丢、提示可重试；中英文各一遍；恢复后再按切到 B")
	var c := GF._content()
	var keep := UiText.lang
	for lang: String in ["zh", "en"]:
		UiText.lang = lang
		var tag := "ui_" + lang
		var f := H._two(c, tag)
		f.meta.funds = 999
		f._go(GameFlow.Screen.SLOTS, {})
		var screen = load("res://ui/game/slots_screen.gd").new()
		screen.flow = f
		screen.font = UiPalette.cjk_font()
		root.add_child(screen)
		screen.open({})
		var real := H._block(f)
		var b := _key(screen, 2)
		t.not_null(b, "%s：B 的载入键（%s）" % [lang, screen.find_children("*", "Button", true, false).map(func(k: Button) -> String: return k.text)])
		if b != null:
			b.pressed.emit()
			b = _key(screen, 2)
			b.pressed.emit()     # 重复按
		t.check(f.slot == 1 and f.meta.funds == 999 and f.screen == GameFlow.Screen.SLOTS, "%s：留在 A 999、读档页" % lang)
		t.check(_has_text(screen, UiText.t("slots.write_failed") % 1), "%s：页顶是可重试提示" % lang)
		H._unblock(real)
		t.eq(H._disk_funds(f, 1), 111, "%s：磁盘 A 111" % lang)
		b = _key(screen, 2)
		if b != null:
			b.pressed.emit()
		t.check(f.slot == 2 and f.meta.funds == 222, "%s：恢复后按载入到 B" % lang)
		t.eq(H._disk_funds(f, 1), 999, "%s：A 落盘 999" % lang)
		screen.free()
		H._wipe(tag)
	UiText.lang = keep

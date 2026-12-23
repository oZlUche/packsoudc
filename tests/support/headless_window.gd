## Shared key input for sub-windows in tests and replay tools (推进/验证方式.md#window-input, QA-Trial-Viewport#shared-input).
##
## Under the headless display server the engine leaves a popup_centered sub-window at 1x1. A window with
## content_scale_size then has a singular final transform, and push_input logs "det == 0" while inverting it.
## [method fit] gives such a window back the size its own open() asked for, but only headless and only when the
## window is degenerate: a graphics run, or a real (even narrow) window, keeps its size. [method key] refuses to send
## through a window that still has no real size or an invertible transform, and says why.
##
## [codeblock]
## const HW := preload("res://tests/support/headless_window.gd")
## var w := MyWindow.open(root)
## t.eq(HW.ready(w, MyWindow.DESIGN), "", "keys can go in")      # "" = ok, else window / size / transform
## t.check(HW.key(w, "ui_focus_next"), "key sent")                # press + release, like the pad or the keyboard
## [/codeblock]
## Development verification only: no game window, input or export code depends on this file.
extends RefCounted

## open() of the P07 trial windows: popup_centered(DESIGN * min(1, min(avail / DESIGN) * SHRINK))
const SHRINK := 0.94


## The window can take keys: in the tree, both sides > 1 px, final transform invertible
static func keys_ok(w: Variant) -> bool:
	return _alive(w) and (w as Window).is_inside_tree() and (w as Window).size.x > 1 and (w as Window).size.y > 1 \
		and (w as Window).get_final_transform().determinant() != 0.0


## A Window that has not been freed (a closed window may already be gone: keep the parameter untyped)
static func _alive(w: Variant) -> bool:
	return is_instance_valid(w) and w is Window


## Why [method keys_ok] says no ("" when it says yes): window, size and transform, for the failing assert
static func why(win: Variant) -> String:
	if not _alive(win):
		return "no window"
	var w: Window = win
	if keys_ok(w):
		return ""
	return "window %s (%s) not ready for keys: in tree %s, size %s, final transform %s (det %s), display %s" % [
		w.name, w.get_class(), w.is_inside_tree(), w.size, w.get_final_transform(),
		w.get_final_transform().determinant(), DisplayServer.get_name()]


## The size open() asked for: [param design] (or the window's content_scale_size) shrunk to fit the parent viewport
static func wanted(w: Window, design := Vector2i.ZERO) -> Vector2i:
	var d := Vector2(design if design != Vector2i.ZERO else w.content_scale_size)
	var parent := w.get_parent()
	if d.x <= 0 or d.y <= 0 or parent == null:
		return Vector2i.ZERO
	var avail := Vector2(parent.get_viewport().get_visible_rect().size)
	if avail.x <= 0 or avail.y <= 0:
		return Vector2i.ZERO
	return Vector2i(d * minf(1.0, minf(avail.x / d.x, avail.y / d.y) * SHRINK))


## Headless + degenerate window only: give it [method wanted] centred in the parent viewport. Returns [method keys_ok].
## A window that already has a real size, or any window outside headless, is left exactly as it is.
static func fit(win: Variant, design := Vector2i.ZERO) -> bool:
	if not _alive(win) or keys_ok(win):
		return keys_ok(win)
	var w: Window = win
	if DisplayServer.get_name() != "headless" or not w.is_inside_tree():
		return false
	var size := wanted(w, design)
	if size.x <= 1 or size.y <= 1:
		return false
	var avail := Vector2(w.get_parent().get_viewport().get_visible_rect().size)
	w.size = size
	w.position = Vector2i((avail - Vector2(size)) * 0.5)
	return keys_ok(w)


## [method fit], then "" when keys can go in, else [method why]
static func ready(w: Variant, design := Vector2i.ZERO) -> String:
	fit(w, design)
	return why(w)


## One action as the pad or the keyboard sends it: pressed, then released. Sends nothing and returns false when the
## window cannot take keys (call [method ready] after opening; assert on this result).
static func key(win: Variant, action: String) -> bool:
	if not keys_ok(win):
		return false
	var w: Window = win
	for down in [true, false]:
		var ev := InputEventAction.new()
		ev.action = action
		ev.pressed = down
		w.push_input(ev)
	return true


## Counts engine / script errors while it is attached; [method det_errors] = the "det == 0" ones
class ErrorTap extends Logger:
	var errors: Array[String] = []

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool,
			_error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		errors.append("%s %s (%s:%d %s)" % [code, rationale, file, line, function])

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func det_errors() -> int:
		var n := 0
		for e in errors:
			if e.contains("det == 0"):
				n += 1
		return n

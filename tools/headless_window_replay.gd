## Replay sample for the shared key helper tests/support/headless_window.gd (QA-Trial-Viewport#shared-input):
##     godot --headless --path . --script res://tools/headless_window_replay.gd -- --replay
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/headless_window_replay.gd -- --replay
## Opens the sample trial-style window, readies it once, then goes through the steps with real press + release keys:
## Tab, Enter, Shift+Tab, close, reopen, Tab. One line per step; exit 0 = every step matched and no transform-invert error.
extends CliTool

const HW := preload("res://tests/support/headless_window.gd")
const T := preload("res://tests/ui/test_headless_window.gd")
const STEPS: Array[String] = ["open", "tab", "enter", "back_tab", "close", "reopen", "tab_again"]

var _w: Window = null
var _i := 0
var _bad := 0
var _tap: HW.ErrorTap = null


func run() -> void:
	if not split_args(OS.get_cmdline_user_args())["opts"].has("replay"):
		print("usage: -- --replay")
		finish(1)
		return
	_tap = HW.ErrorTap.new()
	OS.add_logger(_tap)
	print("display %s, root %s" % [DisplayServer.get_name(), root.size])


func tick(_delta: float) -> bool:
	if _i >= STEPS.size():
		_expect("no transform-invert error during the replay", _tap.det_errors() == 0)
		OS.remove_logger(_tap)
		print("REPLAY %s · %d steps · %d mismatches" % ["OK" if _bad == 0 else "FAIL", STEPS.size(), _bad])
		finish(0 if _bad == 0 else 1)
		return true
	var step := STEPS[_i]
	print("STEP %d/%d %s" % [_i + 1, STEPS.size(), step])
	match step:
		"open", "reopen":
			_w = T.Sample.open(root)
			var why := HW.ready(_w, T.DESIGN)
			_expect("ready for keys (size %s%s)" % [_w.size, "" if why == "" else ", " + why], why == "")
			_expect("focus on A", (_w as T.Sample).a.has_focus())
		"tab", "tab_again":
			_expect("Tab sent, focus on B", HW.key(_w, "ui_focus_next") and (_w as T.Sample).b.has_focus())
		"enter":
			_expect("Enter sent, B pressed once", HW.key(_w, "ui_accept") and (_w as T.Sample).hits == 1)
		"back_tab":
			_expect("Shift+Tab sent, focus back on A", HW.key(_w, "ui_focus_prev") and (_w as T.Sample).a.has_focus())
		"close":
			_w.free()
			_expect("closed window refuses keys", not HW.key(_w, "ui_accept"))
	_i += 1
	return false


func _expect(what: String, ok: bool) -> void:
	if not ok:
		_bad += 1
	print("   %s %s" % ["ok " if ok else "BAD", what])

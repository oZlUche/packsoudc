## MOD-04 A1 开发面板：「复制有效清单」给出 16 行表与键表版本；坏值写「坏值按关」，点一下写成布尔值后记录作废。玩家版没有面板。
extends RefCounted

const Settings := preload("res://ui/game/settings_screen.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod_04_panel"


static func frame_manifest(t: TestCase, root: Window) -> void:
	t.begin("MOD-04 A1 · 开发面板：复制有效清单；坏值显示按关；点开关写回布尔、坏值记录作废")
	var f := GameFlow.new()
	f.settings_path = Support.paths(PREFIX).settings
	f.settings = GameSettings.from_dict({"version": GameSettings.SAVE_VERSION, "module_switches": {"belt": "off"}})
	DevGate.force_player = false
	var settings := Settings.new()
	settings.flow = f
	root.add_child(settings)
	settings.open({})
	settings._modules_tab.pressed.emit()
	var panel = settings._modules
	t.not_null(panel.find_child("ManifestCopy", true, false), "有「复制有效清单」键")
	var text: String = panel.copy_manifest()
	t.eq(text.split("\n").size(), 18, "表头 2 行 + 16 行")
	t.check(text.contains("| `belt` | \"off\" | 关 | bad |"), "坏值原值与原因写进清单")
	t.check(panel._states[&"belt"].text.contains("设置无效，按关闭处理"), "面板上写明按关闭处理")
	t.check(not panel._buttons[&"belt"].button_pressed, "坏值按关：开关显示关")
	panel._buttons[&"belt"].pressed.emit()
	t.eq([f.settings.module_switches.get("belt"), f.settings.module_switch_bad.has("belt")], [true, false], "点一下：写成 true，坏值记录作废")
	settings.queue_free()
	Support.cleanup(PREFIX)

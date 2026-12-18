## MOD-159：局中切换模块与设置保存对照（真实 GameFlow + 设置文件 + 当局；原入口 = GameFlow.set_module_enabled）。
##
##     godot --headless --path . --script res://tools/mod_159_live_switch.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_159_switch.gd")


func _row(out: Array[String], name: String, f: GameFlow, m: Mod159Run, rid: String, mid: StringName, want: bool) -> void:
	var lk := m.look(mid, want)
	var r := m.apply(rid, mid, want, lk["ticket"])
	var st := f.run.module_status(mid) if f.run != null else {}
	out.append("| %s | %s → %s | %s | %s | %s | %s | %s | %d | %s |" % [name, mid, "开" if want else "关", lk["predict"], ("不调" if r.get("returned", null) == null and r.has("returned") else str(r.get("returned", "—"))), r.get("state", "—"),
		str(f.module_switches.get(String(mid), "—")), String(st.get("reason", "—")) if not bool(st.get("enabled", false)) else "运行中", int(r.get("signals", 0)),
		"通过" if bool(r.get("ok", false)) else String(r.get("why", ""))])


func _init() -> void:
	var out: Array[String] = ["# MOD-159 局中切换模块与设置保存（free_mode；原入口 GameFlow.set_module_enabled）", "", "## 调用点", ""]
	for k in Mod159Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod159Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 切换 | 预计 | 原入口回报 | 本层状态 | 设置 | 当局 | 信号 | 核对 |", "|---|---|---|---|---|---|---|---|---|"])
	var f := T._flow("mod159_tool")
	var m := Mod159Run.attach(f)
	_row(out, "已装", f, m, "1", &"wear", false)
	_row(out, "重复", f, m, "2", &"wear", false)
	_row(out, "恢复", f, m, "3", &"wear", true)
	_row(out, "本局装不上", f, m, "4", &"erosion", true)
	_row(out, "未知键", f, m, "5", &"nope_module", false)
	_row(out, "冻结子项", f, m, "6", &"items.wear", false)
	var good := f.settings_path
	f.settings_path = "/proc/mod159/settings.json"
	_row(out, "设置写失败", f, m, "7", &"belt", false)
	f.settings_path = good
	f.screen = GameFlow.Screen.ALTAR
	_row(out, "祭坛屏上关祭坛", f, m, "8", &"altar", false)
	f.run.events.defeated.emit(&"probe")
	_row(out, "局已结束", f, m, "9", &"belt", false)
	T.S.cleanup("mod159_tool")
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
	else:
		print(text)
	quit()

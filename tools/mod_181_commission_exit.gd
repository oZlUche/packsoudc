## MOD-181：旧委托暂缓与放弃的影响清单与提交对照（真实 GameFlow + free_mode；原入口 pause_commission / abandon_commission）。
##
##     godot --headless --path . --script res://tools/mod_181_commission_exit.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_181_exit.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")


func _row(out: Array[String], name: String, f: GameFlow, id: StringName, op: String) -> void:
	var lk := Mod181Exit.look(f, id, op)
	var before := String((lk.get("before", {}) as Dictionary).get("entry", {}).get("state", "—")) if lk.has("before") else "—"
	var r := Mod181Exit.confirm(f, lk.get("ticket", {}))
	var e: Dictionary = f.meta.commissions.entry(id)
	out.append("| %s | %s | %s | %s | %s | %s | %d | %s | %s | %d |" % [name, op, before, String((lk.get("switch", {}) as Dictionary).get("state", "—")),
		"可" if bool(lk.get("ok", false)) else String(lk.get("why", "")), String(e.get("state", "（无）")) if not e.is_empty() else "（无）",
		int(e.get("times", 0)), "是" if bool(r.get("wrote", false)) else "否", String(r.get("why", "")) if String(r.get("why", "")) != "" else "通过",
		int(r.get("calls", 0))])


func _init() -> void:
	var path := "user://mod_181_table.md"
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-181 旧委托暂缓与放弃（原入口 GameFlow.pause_commission / abandon_commission，Commissions.pause / abandon）", "", "## 调用点", ""]
	for k in Mod181Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod181Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 操作 | 改前 | 委托键 | 清单 | 改后 | 完成次数 | 落盘 | 提交 | 原入口次数 |", "|---|---|---|---|---|---|---|---|---|---|"])
	T._with_regular()
	var f := T._flow("tool")
	f.take_commission(T.TPL)
	_row(out, "普通已接", f, T.TPL, Mod181Exit.PAUSE)
	_row(out, "已暂缓再暂缓", f, T.TPL, Mod181Exit.PAUSE)
	_row(out, "已暂缓放弃", f, T.TPL, Mod181Exit.ABANDON)
	f.meta.commissions.entries[String(T.TPL2)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 2, "pick": "", "seq": 0}
	f.take_commission(T.TPL2)
	_row(out, "完成过两次再接后放弃", f, T.TPL2, Mod181Exit.ABANDON)
	var sid: StringName = f.meta.commissions.taken()[0]
	_row(out, "剧情", f, sid, Mod181Exit.PAUSE)
	_row(out, "剧情", f, sid, Mod181Exit.ABANDON)
	f.meta.commissions.entries[String(sid)]["state"] = CommissionBook.READY
	_row(out, "办成待领", f, sid, Mod181Exit.ABANDON)
	T._note(f, "note_1", 0)
	f.take_commission(&"note_1")
	_row(out, "纸条", f, &"note_1", Mod181Exit.PAUSE)
	_row(out, "纸条", f, &"note_1", Mod181Exit.ABANDON)
	out.append("")
	out.append("纸条放弃后：栏上 %s，钉位 %s" % ["有" if f.meta.commissions.notes.has("note_1") else "没有", str(f.meta.commissions.pins)])
	f.take_commission(T.TPL)
	f.module_switches = {K.COMMISSIONS: false}
	_row(out, "委托键关：旧单", f, T.TPL, Mod181Exit.ABANDON)
	out.append("")
	out.append("委托键关时新接：%s" % f.take_commission(T.TPL))
	T.Support.cleanup(T.PREFIX + "tool")
	T._drop_regular()
	var fa := FileAccess.open(path, FileAccess.WRITE)
	fa.store_string("\n".join(out) + "\n")
	fa.close()
	print("\n".join(out))
	quit()

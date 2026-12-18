## MOD-151：试摆到真实摆放的一次确认对照（真实 free_mode 开局；原入口 = Mod09Assist.trial → LayoutTrial.move / undo / measure / confirm）。
##
##     godot --headless --path . --script res://tools/mod_151_trial_commit.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_151_trial.gd")


func _line(out: Array[String], name: String, s: RunState, before: String, res: Dictionary) -> void:
	out.append("| %s | %s | %s | %s |" % [name, "成" if bool(res.get("ok", false)) else "%s（%s）" % [String(res.get("why", "")), String(res.get("reason", ""))],
		"没动" if T._real(s) == before else "已交回", str(res.get("leaving", "—"))])


func _init() -> void:
	var out: Array[String] = ["# MOD-151 背包试摆到真实摆放的一次确认（free_mode；本层确认 vs 原 LayoutTrial.confirm）", "", "## 调用点", ""]
	for k in Mod151Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod151Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 确认 | 实物 | 离开的 UID |", "|---|---|---|---|"])
	var s := T._run()
	var a := T._put(s, &"ration")
	var b := ItemInstance.create(s.items.get_def(&"ration"))
	s.storage.admit(b)
	var r := Mod151Run.attach(s)
	r.open()
	r.session.move(b.uid, a.origin, a.rotation)
	var tk: Dictionary = r.session.look()["ticket"]
	s.events._open_shop(s.current_node())
	var before := T._real(s)
	_line(out, "商店开着", s, before, r.confirm("s", tk))
	s.events.current_shop.leave()
	r.open()
	r.session.move(b.uid, a.origin, a.rotation)
	var tk2: Dictionary = r.session.look()["ticket"]
	r.set_config({"assist.trial": false})
	before = T._real(s)
	_line(out, "途中关项", s, before, r.confirm("o", tk2))
	r.set_config({})
	r.open(true)
	r.session.move(b.uid, a.origin, a.rotation)
	before = T._real(s)
	_line(out, "演示布局", s, before, r.confirm("d", r.session.look()["ticket"]))
	r.open()
	r.session.move(b.uid, a.origin, a.rotation)
	var tk3: Dictionary = r.session.look()["ticket"]
	s.wallet.earn(1, &"tool")
	before = T._real(s)
	_line(out, "开台后原局变了", s, before, r.confirm("x", tk3))
	r.open()
	r.session.move(b.uid, a.origin, a.rotation)
	var lk: Dictionary = r.session.look()
	before = T._real(s)
	var ok := r.confirm("c1", lk["ticket"])
	_line(out, "地上同名件换进包（%d ↔ %d）" % [b.uid, a.uid], s, before, ok)
	before = T._real(s)
	_line(out, "同号再确认", s, before, r.confirm("c1", lk["ticket"]))
	_line(out, "新号连续确认", s, before, r.confirm("c2", lk["ticket"]))
	out.append_array(["", "## 成交后", "",
		"- 格位：%d 在 %s 朝向 %d；%d 在地上 %s" % [b.uid, str(b.origin), b.rotation, a.uid, str(s.storage.has_item(a.uid))],
		"- 最后一次试算合计：%s" % JSON.stringify(r.session.last.get("totals", {})),
		"- 确认后重编译合计：%s" % JSON.stringify(ok.get("totals", {}))])
	s.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)

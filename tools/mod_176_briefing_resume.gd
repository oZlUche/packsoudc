## MOD-176：出发简报与正式出发分离对照（真实 GameFlow + free_mode 章；原入口 departure_briefing / show_briefing / close_briefing）。
##
##     godot --headless --path . --script res://tools/mod_176_briefing_resume.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_176_briefing.gd")


func _row(out: Array[String], name: String, o: Dictionary, r: Dictionary, f: GameFlow, m: Mod176Run) -> void:
	out.append("| %s | %s | %s | %s | %s | %s | %d | %s | %s |" % [name, "是" if bool(o.get("shown", false)) else "否（%s）" % String(o.get("why", "")), o.get("def", "—"),
		"是" if bool(r.get("seen_written", false)) else "否", "是" if bool(r.get("saved", false)) else "否", str(r.get("went", o.get("went", "—"))), m.calls,
		GameFlow.Screen.keys()[f.screen], String(r.get("why", "")) if String(r.get("why", "")) != "" else ("通过" if bool(r.get("ok", o.get("ok", false))) else "")])


func _init() -> void:
	var out: Array[String] = ["# MOD-176 出发简报与正式出发分离（原入口 GameFlow.departure_briefing / show_briefing / close_briefing）", "", "## 调用点", ""]
	for k in Mod176Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod176Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 弹 | 稿 | 记已读 | 写档 | 出发回报 | 续行次数 | 最后一屏 | 核对 |", "|---|---|---|---|---|---|---|---|---|"])
	var c := TestSupport.load_content("free_mode", ["events"])
	var f := T._flow(c)
	var m := Mod176Run.attach(f)
	var o := m.open(c.chapter, T._go_real(f, c, true))
	_row(out, "首看", o, m.close(), f, m)
	_row(out, "重复关闭", o, m.close(), f, m)
	var g := T._flow(c, true)
	var mg := Mod176Run.attach(g)
	_row(out, "读回后已读", mg.open(c.chapter, T._go_real(g, c, true)), {}, g, mg)
	var s := T._flow(c)
	s.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
	var ms := Mod176Run.attach(s)
	var os := ms.open(c.chapter, T._go_real(s, c, true))
	_row(out, "跳过序章（替代稿）", os, ms.close(), s, ms)
	var off := T._flow(c)
	var mo := Mod176Run.attach(off, {Mod176Briefing.KEY: false})
	_row(out, "开关关", mo.open(c.chapter, T._go_real(off, c, true)), {}, off, mo)
	var bad := T._flow(c)
	var mb := Mod176Run.attach(bad)
	var ob := mb.open(c.chapter, T._go_real(bad, c, false))
	_row(out, "出发失败", ob, mb.close(), bad, mb)
	var w := T._flow(c)
	w.newer_slot = 1
	var mw := Mod176Run.attach(w)
	var ow := mw.open(c.chapter, T._go_real(w, c, true))
	_row(out, "写档失败", ow, mw.close(), w, mw)
	w.newer_slot = 0
	var sw := T._flow(c)
	var mx := Mod176Run.attach(sw)
	var ox := mx.open(c.chapter, T._go_real(sw, c, true))
	sw.meta = MetaState.new(sw.meta_rules)
	sw.slot = 1
	_row(out, "弹出后切档", ox, mx.close(), sw, mx)
	T.Support.cleanup(T.PREFIX)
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

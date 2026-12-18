## MOD-182：局外选用增益与科技增益分开生效对照（真实 GameFlow 开局；原入口 GameFlow.meta_buffs → begin → RunState.start）。
##
##     godot --headless --path . --script res://tools/mod_182_buff_sources.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_182_sources.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var out: Array[String] = ["# MOD-182 局外选用增益与科技增益分开生效（原入口 GameFlow.toggle_meta_buff / meta_buffs / begin → RunState.start）", "", "## 调用点", ""]
	for k in Mod182Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod182Run.HOST_POINTS[k]])
	var f0 := T._flow(c, "tool_rows")
	out.append_array(["", "## 来源（选用 active_buffs = %s；科技 tech_buffs = %s）" % [str(f0.meta.active_buffs), str(f0.meta.tech_buffs)], "",
		"| 项 | 选用里 | 科技里 | 定义 | 全开生效 | 原因 |", "|---|---|---|---|---|---|"])
	for r in Mod182Run.attach(f0, {}).look()["rows"]:
		var from: Dictionary = r["from"]
		out.append("| %s | %d | %d | %s | %s | %s |" % [r["id"], int(from.get("selected", 0)), int(from.get("tech", 0)), "有" if bool(r["def"]) else "缺",
			"是" if bool(r["effective"]) else "否", String(r["why"])])
	T.Support.cleanup(T.PREFIX + "tool_rows")
	out.append_array(["", "## 四组合（实际开局）", "", "| 选用 | 科技 | 生效列表 | 这一局带进去的 | 体力上限 | 搜索 +次 | 负重 % | 核对 |", "|---|---|---|---|---|---|---|---|"])
	for key in ["11", "01", "10", "00"]:
		var f := T._flow(c, "tool" + key)
		var m := Mod182Run.attach(f, T._cfg(key[0] == "1", key[1] == "1"))
		var lk := m.look()
		var r := m.start(lk["ticket"], T._go(f, c, {}))
		var s: RunState = r.get("state", null)
		out.append("| %s | %s | %s | %s | %d | %d | %d | %s |" % ["开" if key[0] == "1" else "关", "开" if key[1] == "1" else "关", str(lk["ids"]),
			str(s.meta_buff_ids()) if s != null else "—", s.vitality.maximum if s != null else 0, s.buff_context().extra_searches if s != null else 0,
			s.buff_context().carry_capacity_mult if s != null else 0, "通过" if bool(r["ok"]) else String(r["why"])])
		T.Support.cleanup(T.PREFIX + "tool" + key)
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
		fh.close()
	print(text)
	quit()

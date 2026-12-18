## MOD-148：读档安置预演与实收对照（真实 free_mode 开局存档 + 改坏的旧布局；原入口 = RunState.from_dict → rehome）。
##
##     godot --headless --path . --script res://tools/mod_148_rehome.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_148_rehome.gd")


func _case(out: Array[String], name: String, d: Dictionary, c: TestSupport.Content, m: Mod148Run, with_report := true, accept := false) -> void:
	var p := Mod148Rehome.preview(d, c.items, with_report)
	var plan: Array = []
	for r in p["rows"]:
		plan.append("%d %s %s→%s %d" % [int(r["uid"]), String(r["def"]), String(r["from"]), String(r["to"]), int(r["value"])])
	var rep := SaveReport.new() if with_report else null
	var res := m.restore(d, p["ticket"], c.chapter, c.items, c.enemies, c.sets, rep, accept)
	var run: RunState = res.get("run", null)
	var w0 := int((d.get("wallet", {}) as Dictionary).get("balance", 0)) if d.get("wallet", null) is Dictionary else 0
	out.append("| %s | %s | %s | %d | %s | %s | %s | %d |" % [name, "；".join(plan) if not plan.is_empty() else "—", str(T._whys(p)), int(p["refund"]),
		"成" if bool(res.get("ok", false)) else String(res["why"]), str(run.wallet.balance - w0) if run != null else "—",
		("%d / %d" % [rep.rehomed.size(), rep.refunded.size()]) if rep != null else "无报告", m.flows.size()])
	if run != null:
		run.dispose()


func _init() -> void:
	var c := T._content()
	var out: Array[String] = ["# MOD-148 读档安置（free_mode；本层预演 / 实收 vs 原 from_dict）", "", "## 调用点", ""]
	for k in Mod148Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod148Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 预演（UID 定义 从→去 价值） | 未决 | 折钱 | 实收 | 钱包增量 | 报告挪位 / 折钱 | 流水份数 |", "|---|---|---|---|---|---|---|---|"])
	var m := Mod148Run.attach()
	var got := T._save(c)
	var d: Dictionary = got[0]
	var a := int(got[1][0])
	var b := int(got[1][1])
	_case(out, "正常档", d, c, m)
	var col: Dictionary = d.duplicate(true)
	T._raw(col, "board", b)["origin"] = (T._raw(col, "board", a)["origin"] as Array).duplicate()
	_case(out, "旧布局冲突（同名两件压一格）", col, c, m)
	var full: Dictionary = col.duplicate(true)
	(full["board"] as Dictionary)["size"] = [1, 1]
	var g := ItemInstance.create(c.items.get_def(&"ration"))
	((full["storage"] as Dictionary)["items"] as Array).append(JSON.parse_string(JSON.stringify(g.to_dict())))
	(full["storage"] as Dictionary)["capacity"] = ((full["storage"] as Dictionary)["items"] as Array).size()
	_case(out, "地面已满", full, c, m)
	_case(out, "重读同档（地面已满）", full, c, m)
	_case(out, "没有流水报告", full, c, Mod148Run.attach(), false)
	var nowal: Dictionary = full.duplicate(true)
	nowal.erase("wallet")
	_case(out, "无钱袋", nowal, c, m)
	_case(out, "无钱袋（明说接受）", nowal, c, m, true, true)
	var miss: Dictionary = d.duplicate(true)
	T._raw(miss, "board", a)["def"] = "no_such_item"
	_case(out, "缺定义", miss, c, m)
	_case(out, "关附属记录 + 旧布局冲突", col, c, Mod148Run.attach({"save.rehome_log": false}))
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)

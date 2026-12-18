## MOD-185：随机物品池与解锁展示分离对照（真实 GameFlow / ItemDatabase / 成就；原入口 apply_item_locks / toggle_unlock_all / use_slot）。
##
##     godot --headless --path . --script res://tools/mod_185_item_eligibility.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_185_eligibility.gd")
const E := preload("res://core/run/mod_185/mod185_eligibility.gd")


func _pools(r: Dictionary) -> String:
	var parts: Array[String] = []
	for k in E.POOLS:
		if (r["pools"] as Dictionary).has(k):
			parts.append("%s %d" % [k, int(r["pools"][k])])
	return "，".join(parts)


func _list(a: Array) -> String:
	if a.is_empty():
		return "—"
	if a.size() > 10:
		return "%s 等 %d 件" % [", ".join(a.slice(0, 4)), a.size()]
	return ", ".join(a)


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode")
	var out: Array[String] = ["# MOD-185 随机物品池与解锁展示分离（原入口 GameFlow.apply_item_locks / toggle_unlock_all / use_slot）", "", "## 调用点", ""]
	for k in Mod185Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod185Run.HOST_POINTS[k]])
	out.append_array(["", "## 有门槛的道具（新档，有信仰 / 没有信仰）", "", "| 道具 | 解锁 id | 有信仰：原因 | 进池 | 没信仰：原因 | 进池 | 图鉴列 | 内容限制 |", "|---|---|---|---|---|---|---|---|"])
	var fa := T._flow(c, true)
	var pa := E.plan(fa)
	var fb := T._flow(c, false)
	var pb := E.plan(fb)
	var special := 0
	for r in pa["rows"]:
		if String(r["content"]) != "" and String(r["need"]) == "":
			special += 1     # 赐福版之类：内容限制本来就不进池，只计数
			continue
		var rb := T._row(pb, String(r["id"]))
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % [r["id"], r["need"] if String(r["need"]) != "" else "—", "、".join(r["why"]) if not (r["why"] as Array).is_empty() else "—",
			"是" if bool(r["pool"]) else "否", "、".join(rb.get("why", [])) if not (rb.get("why", []) as Array).is_empty() else "—", "是" if bool(rb.get("pool", false)) else "否",
			"是" if bool(r["codex"]) else "否", String(r["content"]) if String(r["content"]) != "" else "—"])
	out.append_array(["", "另有 %d 件信仰派生件（赐福版等）内容限制本来就不进池，两种存档都不进、图鉴也不单列，不逐行列出。" % special])
	T.Support.cleanup(T.PREFIX)
	out.append_array(["", "## 场景（每行 = 原入口一次后的核对）", "", "| 场景 | 锁几件 | 新锁 | 解开 | 各池候选数 | 核对 |", "|---|---|---|---|---|---|"])
	var f := T._flow(c, true)
	var m := Mod185Run.attach(f)
	var add := func(name: String, r: Dictionary) -> void:
		out.append("| %s | %d | %s | %s | %s | %s |" % [name, (r["locked"] as Array).size(), _list(r["added"]), _list(r["dropped"]), _pools(r), "通过" if bool(r["ok"]) else str(r.get("check", r.get("why", "")))])
	add.call("新档", m.apply())
	f.meta.codex["warhammer"] = 3
	add.call("图鉴点亮战锤（仅改显名）", m.apply())
	add.call("全部解锁 开", m.toggle())
	add.call("全部解锁 关", m.toggle())
	f.meta.grant_unlock(&"ach_first_extract")
	add.call("解锁战锤（成就）", m.apply())
	f.meta.commissions.gated = true
	add.call("没有信仰", m.apply())
	add.call("没有信仰 + 全部解锁 开", m.toggle())
	add.call("没有信仰 + 全部解锁 关", m.toggle())
	T.Support.cleanup(T.PREFIX)
	out.append_array(["", "## 换档（原 use_slot 不重设锁；档 1 解锁了战锤，档 2 没有）", "", "| 步骤 | 战锤在 ids() 里 | 本层核对 |", "|---|---|---|"])
	var g := T._flow(c, true)
	g.slots = SaveSlots.new(T.SLOTS)
	T._write_slot(1, &"ach_first_extract", c.items)
	T._write_slot(2, &"", c.items)
	var m2 := Mod185Run.attach(g)
	for rd in 2:
		g.use_slot(1)
		var r1 := m2.apply()
		out.append("| 第 %d 轮 切到档 1 + 本层应用 | %s | %s |" % [rd + 1, "是" if E._strs(g.items.ids()).has("warhammer") else "否", "通过" if bool(r1["ok"]) else "核"])
		g.use_slot(2)
		out.append("| 第 %d 轮 原 use_slot 切到档 2（未应用） | %s | — |" % [rd + 1, "是（残留档 1）" if E._strs(g.items.ids()).has("warhammer") else "否"])
		var r2 := m2.apply()
		out.append("| 第 %d 轮 档 2 本层应用 | %s | %s |" % [rd + 1, "是" if E._strs(g.items.ids()).has("warhammer") else "否", "通过" if bool(r2["ok"]) else "核"])
	g.slots.remove(1)
	g.slots.remove(2)
	T.Support.cleanup(T.PREFIX)
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
		fh.close()
	else:
		print(text)
	quit(0)

## MOD-341 配方链可达性对照表（最小互依组合 + 正式物品库与配方，两张图、种子 1..2；不碰存档）：
##     godot --headless --path . --script res://tools/mod_341_recipe_reach.gd -- --table
## 退出 0 = 表写完了，两种口径的追踪集合都等于原 reachable，最小组合每行结论 = 预期，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_341/mod341_recipe_reach.gd")
const T := preload("res://tests/run/test_mod_341_recipe_reach.gd")
const SEED := 20263410

static var all_ok := true


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 各行结论 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "合预期" if all_ok else "不合预期"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _chain_line(c: Array) -> String:
	return " → ".join(c.map(func(s: Dictionary) -> String: return ("%s(%s)" % [s["id"], _kinds(s["kinds"])]) if s["how"] == "ext" else "%s[%s]" % [s["id"], s["recipe"]]))


## 渠道多时只列前两条和总数
static func _kinds(k: Array) -> String:
	return ",".join(k) if k.size() <= 2 else "%s 等 %d 条" % [",".join(k.slice(0, 2)), k.size()]


static func _view(v: Dictionary) -> String:
	return _chain_line(v["chain"]) if bool(v["ok"]) else Q.why_line(v["why"])


static func _mini_rows(title: String, ext: Dictionary, want: Dictionary) -> Array[String]:
	var rows: Array[String] = ["", "### " + title, "", "| 配方 / 格 | 原结论 | 渠道 | 新档 | 全开 | 对 |", "|---|---|---|---|---|---|"]
	var ex := Q.explain(T.mini_db(), null, T.mini_recipes(), [], ext)
	all_ok = all_ok and bool(ex["same"])
	for row in ex["rows"]:
		var key := "%s/%s" % [row["recipe"], row["slot"]]
		var got := "%s|%s" % [row[Q.NEW]["why"].get("code", "ok") if not bool(row[Q.NEW]["ok"]) else "ok", row[Q.FULL]["why"].get("code", "ok") if not bool(row[Q.FULL]["ok"]) else "ok"]
		var ok: bool = not want.has(key) or want[key] == got
		all_ok = all_ok and ok
		rows.append("| %s | %s | %s | %s | %s | %s |" % [key, row["status"], ",".join(row["kinds"]) if not (row["kinds"] as Array).is_empty() else "—",
			_view(row[Q.NEW]), _view(row[Q.FULL]), "是" if ok else "否"])
	rows.append("")
	rows.append("追踪集合 = 原 reachable：%s。" % ("是" if bool(ex["same"]) else "否"))
	return rows


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["## 最小互依组合"]
	rows.append_array(_mini_rows("没有外部种子", T.mini_ext(), {"none/cloth": "no_item|no_item", "orphan/id:t_orphan": "no_source|no_source",
		"loop/id:t_loop": "loop|loop", "ab/id:t_b": "loop|loop", "ba/id:t_a": "loop|loop", "relic/metal": "locked|ok", "up/metal": "ok|ok"}))
	rows.append_array(_mini_rows("t_a 有外部来源（打破 a、b 的环）", T.mini_ext(true), {"ab/id:t_b": "ok|ok", "ba/id:t_a": "ok|ok", "loop/id:t_loop": "loop|loop"}))
	# 件数
	var items := T.mini_db()
	var r := T.A._recipe("pair", "t_blade", {"t_ore": 2}, {})
	r.material_slots = [{"material": "metal", "min": 2, "count": 2}, {"material": "metal", "min": 4, "count": 1}]
	rows.append_array(["", "### 存在 不等于 凑足件数（配方 pair：矿 ×2 + 金属 ≥ 蓝 ×2 + 金属 ≥ 金 ×1；三种都拿得到）", "", "| 现有 | 够 | 缺 | 用掉 |", "|---|---|---|---|"])
	for pack in [[{"t_ore": 1, "t_ingot": 1, "t_rare": 1}, false], [{"t_ore": 3, "t_ingot": 2, "t_rare": 1}, true], [{"t_ore": 2, "t_rare": 3}, true]]:
		var f := Q.fill(r, pack[0], items)
		all_ok = all_ok and bool(f["ok"]) == bool(pack[1])
		rows.append("| %s | %s | %s | %s |" % [JSON.stringify(pack[0]), "是" if bool(f["ok"]) else "否",
			", ".join((f["short"] as Array).map(func(s: Dictionary) -> String: return "%s %d/%d" % [s["slot"], s["got"], s["need"]])) if not (f["short"] as Array).is_empty() else "—",
			JSON.stringify(f["used"])])
	# 实配方
	var real: Dictionary = T.real()
	var ex: Dictionary = real["ex"]
	all_ok = all_ok and bool(ex["same"])
	var counts := {}
	var new_ok := 0
	var full_ok := 0
	for row in ex["rows"]:
		counts[row["status"]] = int(counts.get(row["status"], 0)) + 1
		new_ok += 1 if bool(row[Q.NEW]["ok"]) else 0
		full_ok += 1 if bool(row[Q.FULL]["ok"]) else 0
	rows.append_array(["", "## 实配方（正式物品库，free_mode + clockwork_hourglass，种子 1..2）", "",
		"格 %d：原结论 %s；新档拿得到 %d 格，全开 %d 格；追踪集合 = 原 reachable：%s。" % [(ex["rows"] as Array).size(), JSON.stringify(counts), new_ok, full_ok, "是" if bool(ex["same"]) else "否"],
		"", "| 配方 | 产物 | 新档 | 全开 |", "|---|---|---|---|"])
	var recipes := SmithRecipeDef.load_all()
	var shown := 0
	for rd in recipes:
		var vn := Q.recipe_view(rd, ex["trace"][Q.NEW], true)
		var vf := Q.recipe_view(rd, ex["trace"][Q.FULL], false)
		var odd := not bool(vn["reachable"]) or not bool(vf["reachable"]) or rd.tech != &""
		if not odd and shown >= 6:
			continue
		shown += 0 if odd else 1
		var wn := _chain_line(vn["chain"]) if bool(vn["reachable"]) else Q.why_line(Q.why_not(String(rd.output), real["items"], recipes, RecipeDef.load_all(), ex["audit"]["sources"], ex["trace"][Q.NEW], true))
		var wf := _chain_line(vf["chain"]) if bool(vf["reachable"]) else Q.why_line(Q.why_not(String(rd.output), real["items"], recipes, RecipeDef.load_all(), ex["audit"]["sources"], ex["trace"][Q.FULL], false))
		rows.append("| %s%s | %s | %s | %s |" % [rd.id, (" / " + String(rd.tech)) if rd.tech != &"" else "", rd.output, wn, wf])
	rows.append("")
	rows.append("（只列前 6 张两口径都拿得到、不要科技的配方，其余拿不到或要科技的全列。）")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

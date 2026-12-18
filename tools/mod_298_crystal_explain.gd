## MOD-298 魔晶石滚品与次数逐件对照表（真物品库；赐福版与异形同家族在独立物品库里造）：
##     godot --headless --path . --script res://tools/mod_298_crystal_explain.gd -- --table
## 退出 0 = 表写完了，每组和原函数（EnemyPlacer.roll_crystals / CrystalRoll.reroll_ids + roll_charges_of）同种子一致，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_298/mod298_crystal_explain.gd")
const T := preload("res://tests/run/test_mod_298_crystal_explain.gd")
const SEED := 20262980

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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对原函数 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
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


static func _line(name: String, r: Dictionary, ok: bool) -> String:
	var why := String(r["why"]) if r["why"] != &"" else ("写死" if bool(r["fixed"]) else (String(r["keep_why"]) if r["keep_why"] != &"" else "换品"))
	return "| %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [name, int(r["at"]), r["id"], why,
		",".join((r["cands"] as Array).map(func(x): return String(x))) if not (r["cands"] as Array).is_empty() else "—",
		String(r["picked"]) + ("（形状不同，不换）" if not bool(r["shape_kept"]) else ""), r["out"],
		str(r["max"]) if int(r["max"]) >= 0 else "—", str(r["charges"]) if int(r["charges"]) >= 0 else "—", "是" if ok else "否"]


static func _enemy(rows: Array[String], name: String, d: ItemDatabase, list: Array, sd: int, fixed: Array[StringName], cap: int) -> void:
	var c := Q.check_enemy(list, d, T.rng(sd), fixed, cap)
	all_ok = all_ok and bool(c["ok"])
	for r in Q.explain_enemy(list, d, T.rng(sd), fixed, cap)["rows"]:
		rows.append(_line(name, r, bool(c["ok"])))


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 组 | 位 | 原物品 | 判断 | 候选 | 挑到 | 结果 | 满 | 抽到 | = 原函数 |", "|---|---|---|---|---|---|---|---|---|---|"]
	_enemy(rows, "敌人 · 无上限", T.db(), T.mixed(), 1, [] as Array[StringName], -1)
	_enemy(rows, "敌人 · 上限 3", T.db(), T.mixed().slice(0, 3), 2, [] as Array[StringName], 3)
	_enemy(rows, "敌人 · 上限 1（全滤）", T.db(), T.mixed().slice(0, 2), 3, [] as Array[StringName], 1)
	_enemy(rows, "敌人 · 写死火", T.db(), T.mixed().slice(0, 3), 4, [&"fire_crystal"] as Array[StringName], -1)
	var odd := T.odd_db()
	var olist := [T.entry("fire_crystal_mod298", 0, 0), T.entry("fire_crystal", 0, 1), T.entry("fire_crystal", 0, 2)]
	for sd in [1, 2, 3, 4, 5, 6]:
		var e := Q.explain_enemy(olist, odd, T.rng(sd))
		var shaped := (e["rows"] as Array).any(func(r): return not bool(r["shape_kept"]))
		if shaped or sd == 1:
			_enemy(rows, "造 · 赐福 + 异形（种子 %d）" % sd, odd, olist, sd, [] as Array[StringName], -1)
		if shaped:
			break
	var ids: Array[StringName] = [&"fire_crystal", &"ice_crystal_high", &"quartz_cluster", &"heart_of_guoguo", &"knife"]
	var c := Q.check_search(ids, T.db(), Q.search_stream(T.rng(7), 0))
	all_ok = all_ok and bool(c["ok"])
	for at in (c["rows"] as Array).size():
		var r: Dictionary = (c["rows"] as Array)[at].duplicate()
		r["charges"] = (c["charge_rows"] as Array)[at]["charges"]
		rows.append(_line("搜索 · 派生流", r, bool(c["ok"])))
	rows.append("")
	rows.append("| 读回 | 记录 | 满 | 得 | 夹回 |")
	rows.append("|---|---|---|---|---|")
	var fire := T.db().get_def(&"fire_crystal")
	for e in [{}, {CrystalRoll.CHARGES: 12}, {CrystalRoll.CHARGES: 99}, {CrystalRoll.CHARGES: -4}, {CrystalRoll.CHARGES: 5.0}]:
		var v := Q.restore_view(fire, e)
		var inst := ItemInstance.create_preview(fire, 0, 1)
		CrystalRoll.restore(inst, e)
		all_ok = all_ok and inst.charges() == int(v["got"])
		rows.append("| fire_crystal | %s | %d | %d | %s |" % [str(v["raw"]) if bool(v["has"]) else "缺（= 商店满货）", int(v["max"]), int(v["got"]), "是" if bool(v["clamped"]) else "否"])
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

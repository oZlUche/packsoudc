## MOD-331 可堆叠物合并对照表（真物品库的大地结晶，独立的棋盘容器，不碰存档）：
##     godot --headless --path . --script res://tools/mod_331_stack_merge.gd -- --table
## 退出 0 = 表写完了，每行本卡的结论 = 预期、原函数的结论也照实列出，
## 且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_331/mod331_stack_merge.gd")
const T := preload("res://tests/run/test_mod_331_stack_merge.gd")
const SEED := 20263310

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


## 一行：本卡预演 + 提交（ok 时）与原函数在另一份同样的摆法上直接调用的结果
static func _row(name: String, l: Dictionary, r: Dictionary, orig: bool, want_code: StringName) -> String:
	var code: StringName = l["code"] if not bool(l["ok"]) else (r.get("code", &"") as StringName)
	var ok := code == want_code
	all_ok = all_ok and ok
	var b: Dictionary = l.get("before", {})
	var af: Dictionary = r.get("after", l.get("after", {}))
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [name, String(code) if code != &"" else "叠",
		"叠" if orig else "不叠",
		("%d ← %d" % [int(l["keep_uid"]), int(l["gone_uid"])]) if bool(l["ok"]) else "—",
		("%d+%d→%d" % [int(l["count_b"]), int(l["count_a"]), int(l["count_after"])]) if bool(l["ok"]) else "—",
		("%d → %d" % [int(b.get("value", 0)), int(af.get("value", 0))]) if not b.is_empty() else "—",
		("%d → %d" % [int(b.get("weight", 0)), int(af.get("weight", 0))]) if not b.is_empty() else "—",
		("%d / %d" % [int(r["notes_a"]), int(r["notes_b"])]) if r.has("notes_a") else "—",
		"是" if ok else "否"]


static func _orig(n_a: int, n_b: int, cross: bool, st := {}) -> bool:
	var ha := T.board()
	var hb := T.board() if cross else ha
	var a := T.put(ha, T.crystal(n_a, st))
	var b := T.put(hb, T.crystal(n_b))
	return ItemStack.merge(a, ha, b, hb)


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var db := T.db()
	var rows: Array[String] = ["| 情形 | 本卡 | 原函数 | 留 ← 拿走（UID） | 件数 | 总价值 | 总重量 | 通知 来源/目标 | 对 |", "|---|---|---|---|---|---|---|---|---|"]
	for cross in [false, true]:
		var ha := T.board()
		var hb := T.board() if cross else ha
		var a := T.put(ha, T.crystal(3))
		var b := T.put(hb, T.crystal(2))
		var m := Q.new()
		var tag := "跨容器" if cross else "同容器"
		var l := m.look(a, ha, b, hb, db)
		var r := m.submit(a, ha, b, hb, db, l["ticket"], "r")
		rows.append(_row("%s 3 并 2" % tag, l, r, _orig(3, 2, cross), &""))
		var again := m.submit(a, ha, b, hb, db, l["ticket"], "r")
		all_ok = all_ok and bool(again["replayed"]) and b.stack_count() == 5
		rows.append("| %s 同一请求号再交 | 照回执 | — | — | 仍 %d | — | — | — | %s |" % [tag, b.stack_count(), "是" if bool(again["replayed"]) else "否"])
		var raw := m.submit(a, ha, b, hb, db, l["ticket"], "")
		rows.append(_row("%s 不带请求号再交" % tag, {"ok": false, "code": raw["code"]}, {}, ItemStack.merge(a, ha, b, hb), Q.SOURCE_MISSING))
	var h := T.board()
	var x := T.put(h, T.crystal(2))
	var y := T.put(h, T.crystal(2))
	var m2 := Q.new()
	rows.append(_row("同实例", m2.look(x, h, x, h, db), {}, ItemStack.merge(x, h, x, h), Q.SAME_INSTANCE))
	for st in [{"value": 9}, {ItemInstance.WEIGHT_ADD_KEY: 1}, {ItemWeight.WEIGHT_MULT_KEY: 2.0}]:
		var c := T.put(h, T.crystal(1, st))
		rows.append(_row("同 ID 不同状态 %s" % JSON.stringify(st), m2.look(c, h, y, h, db), {}, _orig(1, 2, false, st), Q.DIFF_STATE))
		h.remove(c.uid)
	var knife := T.put(h, ItemInstance.create(db.get_def(&"knife")))
	rows.append(_row("不可堆叠（knife）", m2.look(knife, h, y, h, db), {}, ItemStack.can_merge(knife, y), Q.NOT_STACKABLE))
	var gone := T.crystal(1)
	rows.append(_row("来源已移除", m2.look(gone, h, y, h, db), {}, ItemStack.merge(gone, h, y, h), Q.SOURCE_MISSING))
	rows.append(_row("没给来源容器", m2.look(x, null, y, h, db), {}, ItemStack.merge(x, null, y, h), Q.NO_SOURCE_HOME))
	# 目标容器没传 / 传错
	var ha2 := T.board()
	var hb2 := T.board()
	var a2 := T.put(ha2, T.crystal(1))
	var b2 := T.put(hb2, T.crystal(1))
	var nb := [0]
	hb2.changed.connect(func(): nb[0] += 1)
	var l2 := m2.look(a2, ha2, b2, null, db)
	var r2 := m2.submit(a2, ha2, b2, null, db, l2["ticket"], "")
	rows.append(_row("没传目标容器（总量只算来源容器；目标所在容器收到 %d 次通知）" % nb[0], l2, r2, true, &""))
	var hc := T.board()
	var c3 := T.put(hc, T.crystal(1))
	var d3 := T.put(hb2, T.crystal(1))
	var wrong := T.board()
	var nw := [0]
	wrong.changed.connect(func(): nw[0] += 1)
	var l3 := m2.look(c3, hc, d3, wrong, db)
	var orig3 := ItemStack.merge(c3, hc, d3, wrong)
	rows.append(_row("传错目标容器（原函数通知了错的容器 %d 次）" % nw[0], l3, {}, orig3, Q.TARGET_MISSING))
	# 包倍率取整
	for bag_id in [&"hunting_bag", &"treasure_satchel"]:
		var bd := db.get_def(bag_id)
		var hg := GridInventory.new(Vector2i(6, 6), 0, true)
		if bd == null or not hg.place(ItemInstance.create(bd), Vector2i.ZERO, 0):
			continue
		var p := T.crystal(1)
		var q := T.crystal(1)
		if not hg.try_add(p) or not hg.try_add(q) or ItemWeight.bag_def_of(p, hg) == null:
			continue
		var m3 := Q.new()
		var l4 := m3.look(p, hg, q, hg, db)
		var r4 := m3.submit(p, hg, q, hg, db, l4["ticket"], "")
		rows.append(_row("%s（倍率 %s）里 1 并 1" % [bag_id, bd.bag_weight_mult], l4, r4, true, &""))
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

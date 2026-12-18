## MOD-224 升级供选刷新、移除、跳过对照表（真 RunState + 升级模块；同种子对照原入口）：
##     godot --headless --path . --script res://tools/mod_224_offer_actions.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_224/mod224_offer_actions.gd")
const T := preload("res://tests/run/test_mod_224_offer_actions.gd")
const SEED := 20262240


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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _r(r: Variant) -> String:
	if r is bool:
		return "成" if r else "否"
	var d := r as Dictionary
	if not bool(d.get("ok", false)):
		return String(d.get("why", ""))
	return "成" + ("（重放）" if bool(d.get("replayed", false)) else "")


static func _row(name: String, how: String, reply: String, rs: RunState) -> String:
	var lv := LevelModule.of(rs)
	return "| %s | %s | %s | %s | %d/%d/%d | %d | %d,%d | %s |" % [name, how, reply, " ".join(PackedStringArray(lv.offer_ids)),
		lv.rerolls_used, lv.removals_used, lv.skips_used, lv.draws, lv.picks_done, lv.qual_done, " ".join(PackedStringArray(lv.removed))]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 回答 | 供选 | 已用 刷/删/跳 | 抽牌计数 | 这一轮 普/质 | 禁选表 |", "|---|---|---|---|---|---|---|---|"]
	var base := T.start()
	rows.append(_row("起点（已摆第一批）", "", "", base))
	base.dispose()
	for op in [Q.OP_REROLL, Q.OP_REMOVE, Q.OP_SKIP]:
		var a := T.start()
		var g: Mod224OfferActions = Q.new(a)
		var q := g.request(op, 1)
		rows.append(_row(op, "MOD-224", _r(g.submit(q["ticket"], "r")), a))
		rows.append(_row(op + " · 同号再交", "MOD-224", _r(g.submit(q["ticket"], "r")), a))
		a.dispose()
		var b := T.start()
		var lb := LevelModule.of(b)
		var ok := lb.reroll() if op == Q.OP_REROLL else (lb.remove(1) if op == Q.OP_REMOVE else lb.skip())
		rows.append(_row(op, "原入口", _r(ok), b))
		var ok2 := lb.reroll() if op == Q.OP_REROLL else (lb.remove(1) if op == Q.OP_REMOVE else lb.skip())
		rows.append(_row(op + " · 再点一次", "原入口", _r(ok2), b))
		b.dispose()
	var c := T.start(3, false)
	var gc: Mod224OfferActions = Q.new(c)
	rows.append(_row("没摆出来就刷新", "MOD-224", _r(gc.request(Q.OP_REROLL)), c))
	c.dispose()
	var d := T.start(3, false)
	rows.append(_row("没摆出来就刷新", "原入口", _r(LevelModule.of(d).reroll()), d))
	d.dispose()
	var e := T.start()
	var ge: Mod224OfferActions = Q.new(e)
	var old := ge.request(Q.OP_REMOVE, 2)
	ge.submit(ge.request(Q.OP_REROLL)["ticket"], "x")
	rows.append(_row("刷新后拿旧请求删第 3 张", "MOD-224", _r(ge.submit(old["ticket"], "y")), e))
	e.dispose()
	var h := T.start()
	var lh := LevelModule.of(h)
	lh.reroll()
	rows.append(_row("刷新后拿旧请求删第 3 张", "原入口", _r(lh.remove(2)), h))
	h.dispose()
	var p := T.start()
	p.set_module_enabled(LevelModule.ID, false)
	rows.append("| 暂停时跳过 | MOD-224 | %s | （模块暂停） | | | | |" % _r(Q.new(p).request(Q.OP_SKIP)))
	p.set_module_enabled(LevelModule.ID, true)
	rows.append(_row("恢复后跳过", "MOD-224", _r(Q.new(p).submit(Q.new(p).request(Q.OP_SKIP)["ticket"])), p))
	p.dispose()
	var o := T.start()
	var go: Mod224OfferActions = Q.new(o, {String(Q.KEY_REROLL): false})
	rows.append(_row("停刷新", "MOD-224", _r(go.request(Q.OP_REROLL)), o))
	rows.append(_row("停刷新后正常选第 1 张", "原选牌", "成" if LevelModule.of(o).pick(0) != &"" else "否", o))
	o.dispose()
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

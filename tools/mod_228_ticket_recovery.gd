## MOD-228 旧档散落券归集对照表（真 MetaState + 局外档；隔离路径）：
##     godot --headless --path . --script res://tools/mod_228_ticket_recovery.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_228/mod228_ticket_recovery.gd")
const T := preload("res://tests/meta/test_mod_228_ticket_recovery.gd")
const SEED := 20262280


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
	if r is String:
		return r
	var d := r as Dictionary
	if not bool(d.get("ok", false)):
		return String(d.get("why", ""))
	var s := "成" + ("（重放）" if bool(d.get("replayed", false)) else "")
	if not (d.get("refused", []) as Array).is_empty():
		s += "，拒 %d 摞" % (d["refused"] as Array).size()
	return s


static func _w(m: MetaState) -> String:
	return "制式 %d · 精锐 %d" % [m.ticket_count(&"ticket_standard"), m.ticket_count(&"ticket_elite")]


static func _p(p: Dictionary) -> String:
	return "制式 %d · 精锐 %d" % [int(p.get("ticket_standard", 0)), int(p.get("ticket_elite", 0))]


static func _row(name: String, how: String, reply: String, m: MetaState, disk: bool) -> String:
	var d := "（没写）"
	if disk and FileAccess.file_exists(T.META):
		var back := MetaSave.read(T.db(), T.META, GameFlow.load_meta_rules())
		d = _w(back) + "；散落 " + _p(T.placed(back)) + " ← 读档时又按原规则归集过"
	return "| %s | %s | %s | %s | %s | %s | %s |" % [name, how, reply, _w(m), _p(T.placed(m)), "有" if m.board != null else "无", d]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 回答 | 券夹（内存） | 仓库 + 棋盘里的券 | 棋盘 | 盘上读回 |", "|---|---|---|---|---|---|---|"]
	var m := T.old_meta()
	rows.append(_row("老档起点（券夹原有制式 1）", "", "", m, false))
	var g: Mod228TicketRecovery = Q.new(m, T.META)
	var l := g.look()
	rows.append(_row("归集", "MOD-228", _r(g.collect(l["ver"], "c")), m, true))
	rows.append(_row("同号再交", "MOD-228", _r(g.collect(l["ver"], "c")), m, true))
	MetaSave.remove(T.META)
	var o := T.old_meta()
	o._pocket_placed()
	rows.append(_row("归集", "原 _pocket_placed", "（无返回）", o, false))
	var sg := T.StuckGrid.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	var s := T.old_meta(sg)
	for v in sg.items():
		if (v as ItemInstance).def.is_ticket():
			sg.stuck = (v as ItemInstance).uid
	rows.append(_row("棋盘那一摞拿不出来", "MOD-228", _r(Q.new(s, "").collect(Q.new(s, "").look()["ver"])), s, false))
	var sg2 := T.StuckGrid.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	var s2 := T.old_meta(sg2)
	for v in sg2.items():
		if (v as ItemInstance).def.is_ticket():
			sg2.stuck = (v as ItemInstance).uid
	s2._pocket_placed()
	rows.append(_row("棋盘那一摞拿不出来", "原 _pocket_placed", "（无返回）", s2, false))
	var w := T.old_meta()
	MetaSave.write(w, T.META)
	var gw: Mod228TicketRecovery = Q.new(w, T.META)
	var lw := gw.look()
	var held := T.block(T.META)
	rows.append(_row("写失败", "MOD-228", _r(gw.collect(lw["ver"], "w")), w, true))
	DirAccess.remove_absolute(held)
	rows.append(_row("拿掉阻碍重试", "MOD-228", _r(gw.collect(lw["ver"], "w")), w, true))
	MetaSave.remove(T.META)
	var b := MetaState.new(GameFlow.load_meta_rules())
	b.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	b.board.try_add(T.item(b, &"ticket_elite", 1))
	var gb: Mod228TicketRecovery = Q.new(b, "")
	rows.append(_row("棋盘只剩一张券", "MOD-228", _r(gb.collect(gb.look()["ver"])), b, false))
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

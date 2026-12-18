## MOD-228：旧档散落券移入券夹（真 MetaState + 局外档读写；隔离路径）。
extends RefCounted

const Q := preload("res://core/run/mod_228/mod228_ticket_recovery.gd")
const META := "user://test_mod228_meta.json"


## 拿某一件时拒绝（模拟移除被拒）
class StuckGrid extends GridInventory:
	var stuck := -1

	func remove(uid: int) -> ItemInstance:
		if uid == stuck:
			return null
		return super(uid)


static var _db_cache: ItemDatabase = null


static func db() -> ItemDatabase:
	if _db_cache == null:
		_db_cache = ItemDatabase.new()
		_db_cache.load_dir()
	return _db_cache


static func item(m: MetaState, id: StringName, stack: int = 1) -> ItemInstance:
	var inst := ItemInstance.create(db().get_def(id))
	inst.uid = m.allocate_uid()
	if stack > 1:
		inst.state[ItemInstance.STACK_KEY] = stack
	return inst


## 老档的样子：仓库第一页两摞制式（3、1）、第二页一摞精锐（2）、带回来的棋盘一摞制式（2）加一把刀；券夹里原有制式 1 张
static func old_meta(board: GridInventory = null) -> MetaState:
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.warehouse.set_page_count(2)
	m.warehouse.page(0).try_add(item(m, &"ticket_standard", 3))
	m.warehouse.page(0).try_add(item(m, &"ticket_standard", 1))
	m.warehouse.page(1).try_add(item(m, &"ticket_elite", 2))
	m.warehouse.page(0).try_add(item(m, &"knife"))
	m.board = board if board != null else GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	m.board.try_add(item(m, &"ticket_standard", 2))
	m.board.try_add(item(m, &"knife"))
	m.add_ticket(&"ticket_standard", 1)
	return m


## 仓库 + 棋盘里券的张数（按摞数）
static func placed(m: MetaState) -> Dictionary:
	var out := {}
	var boxes: Array = m.warehouse.pages.duplicate()
	if m.board != null:
		boxes.append(m.board)
	for g in boxes:
		for v in (g as GridInventory).items():
			var inst := v as ItemInstance
			if inst.def.is_ticket():
				out[String(inst.def.id)] = int(out.get(String(inst.def.id), 0)) + inst.stack_count()
	return out


static func layout(m: MetaState) -> Array:
	var out: Array = []
	var boxes: Array = m.warehouse.pages.duplicate()
	if m.board != null:
		boxes.append(m.board)
	for i in boxes.size():
		for v in (boxes[i] as GridInventory).items():
			var inst := v as ItemInstance
			out.append([i, inst.uid, String(inst.def.id), inst.stack_count(), inst.origin, inst.rotation, inst.placed_seq])
	out.sort()
	return out


static func block(path: String) -> String:
	var held := ProjectSettings.globalize_path(AtomicFile.tmp_path(path))
	DirAccess.make_dir_recursive_absolute(held)
	return held


static func run_collect(t: TestCase) -> void:
	t.begin("MOD-228 · 两处同种多摞、混普通件：券夹增量 = 容器减少量；刀不动；写了局外，两次读回不重收；原消费可用")
	var m := old_meta()
	var g: Mod228TicketRecovery = Q.new(m, META)
	var l := g.look()
	t.eq(l["by_id"], {"ticket_standard": 6, "ticket_elite": 2}, "只读：散落的制式 6、精锐 2")
	t.eq(placed(m), {"ticket_standard": 6, "ticket_elite": 2}, "只读不动")
	var pending := m.reward_pending.size()
	var r := g.collect(l["ver"], "c")
	t.check(bool(r["ok"]) and bool(r["saved"]), "归集成了、写了局外")
	t.eq(r["added"], {"ticket_standard": 6, "ticket_elite": 2}, "增量")
	t.eq(r["taken"], {"warehouse": 6, "board": 2}, "仓库少 6 张、棋盘少 2 张")
	t.eq([m.ticket_count(&"ticket_standard"), m.ticket_count(&"ticket_elite")], [7, 2], "券夹：原有 1 + 6，精锐 2")
	t.eq(placed(m), {}, "仓库、棋盘里不再摆券")
	t.check(m.board != null and m.board.item_count() == 1, "棋盘还有刀，不收")
	t.eq(m.reward_pending.size(), pending, "不碰待领奖励")
	for k in 2:
		var back := MetaSave.read(db(), META, GameFlow.load_meta_rules())
		t.eq([back.ticket_count(&"ticket_standard"), back.ticket_count(&"ticket_elite"), placed(back)], [7, 2, {}], "第 %d 次读回：不重收" % (k + 1))
	t.eq(g.collect(l["ver"], "c")["replayed"], true, "同号重放")
	t.eq(m.ticket_count(&"ticket_standard"), 7, "重放不再加")
	t.eq(g.collect(g.look()["ver"], "d")["why"], Q.NONE, "没有散落的了")
	t.check(m.spend_ticket(&"ticket_elite") and m.ticket_count(&"ticket_elite") == 1, "原消费照用")
	MetaSave.remove(META)


static func run_last_clears_board(t: TestCase) -> void:
	t.begin("MOD-228 · 最后一件清空棋盘：棋盘收起，盘上也没有棋盘")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	m.board.try_add(item(m, &"ticket_elite", 1))
	var g: Mod228TicketRecovery = Q.new(m, META)
	var r := g.collect(g.look()["ver"])
	t.eq([r["ok"], r["board_cleared"]], [true, true], "棋盘清空")
	t.eq(m.board, null, "收起")
	t.check(not m.has_pending_board(), "不挡下一局")
	var back := MetaSave.read(db(), META, GameFlow.load_meta_rules())
	t.check(back.board == null and back.ticket_count(&"ticket_elite") == 1, "读回：没有棋盘、券夹 1 张")
	MetaSave.remove(META)


static func run_refused(t: TestCase) -> void:
	t.begin("MOD-228 · 移除被拒：那一摞留着、不记账，别的照收；原 _pocket_placed 拿不出来也照记（多出来）")
	var stuck := StuckGrid.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	var m := old_meta(stuck)
	var board_ticket := -1
	for v in stuck.items():
		if (v as ItemInstance).def.is_ticket():
			board_ticket = (v as ItemInstance).uid
	stuck.stuck = board_ticket
	var g: Mod228TicketRecovery = Q.new(m, META)
	var r := g.collect(g.look()["ver"])
	t.eq(r["refused"], [board_ticket], "棋盘那一摞拿不出来")
	t.eq(r["added"], {"ticket_standard": 4, "ticket_elite": 2}, "只记拿出来的")
	t.eq(placed(m), {"ticket_standard": 2}, "那一摞原样在棋盘")
	t.eq(m.ticket_count(&"ticket_standard"), 5, "券夹 1 + 4")
	var stuck2 := StuckGrid.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, false)
	var o := old_meta(stuck2)
	for v in stuck2.items():
		if (v as ItemInstance).def.is_ticket():
			stuck2.stuck = (v as ItemInstance).uid
	o._pocket_placed()
	t.eq([o.ticket_count(&"ticket_standard"), placed(o)], [7, {"ticket_standard": 2}], "原：记了 7 张，棋盘上那 2 张还在（多记 2 张）")
	MetaSave.remove(META)


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-228 · 写失败：原件回原页原坐标、券夹回原余额、棋盘回来；盘上原样；拿掉阻碍同号重试成了")
	var m := old_meta()
	MetaSave.write(m, META)
	var disk0 := FileAccess.get_file_as_string(META)
	var lay := layout(m)
	var wallet: Dictionary = m.tickets.duplicate()
	var g: Mod228TicketRecovery = Q.new(m, META)
	var l := g.look()
	var held := block(META)
	t.eq(g.collect(l["ver"], "w")["why"], Q.WRITE_FAILED, "写不成")
	t.eq(layout(m), lay, "原件原位（置入序号也没变）")
	t.eq(m.tickets, wallet, "券夹原余额")
	t.eq(FileAccess.get_file_as_string(META), disk0, "盘上原样")
	var re := MetaSave.read(db(), META, GameFlow.load_meta_rules())
	t.eq(re.ticket_count(&"ticket_standard") + re.ticket_count(&"ticket_elite"), 9, "重读旧档：原读档归集照常（1 + 8）")
	DirAccess.remove_absolute(held)
	var r := g.collect(l["ver"], "w")
	t.check(bool(r["ok"]) and not bool(r["replayed"]), "拿掉阻碍：同号重试成了")
	t.eq(m.ticket_count(&"ticket_standard"), 7, "只加一次")
	MetaSave.remove(META)


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-228 · 报价后挪了一摞或券夹变了 → 过期，一件不动")
	var m := old_meta()
	var g: Mod228TicketRecovery = Q.new(m, "")
	var l := g.look()
	var inst := m.warehouse.page(1).items()[0] as ItemInstance
	m.warehouse.page(1).remove(inst.uid)
	m.warehouse.page(0).try_add(inst)
	var lay := layout(m)
	t.eq(g.collect(l["ver"])["why"], Q.STALE, "挪了一摞")
	t.eq(layout(m), lay, "一件不动")
	l = g.look()
	m.add_ticket(&"ticket_elite", 1)
	t.eq(g.collect(l["ver"])["why"], Q.STALE, "券夹变了")
	var r := g.collect(g.look()["ver"])
	t.eq([r["ok"], r["saved"]], [true, false], "不给路径：只改内存")

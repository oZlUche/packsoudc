extends RefCounted
## MOD-197：开局整理取消后归还暂存物品。真棋盘（局外带回来的棋盘、包架、仓库），对照原版 take_board_to_stash / return_stash：
## 旋转、原位占用、同定义不同 uid、玩家取走、包架插入失败、仓满、换档、重复取消、开关；每件位置、来源与撤回；现行 lost 对照。

const K := preload("res://core/run/mod_197/mod197_keys.gd")
const L := preload("res://core/run/mod_197/mod197_ledger.gd")


static func _db() -> ItemDatabase:
	return TestSupport.load_content("free_mode", ["loadouts"]).items


static func _one(db: ItemDatabase, m: MetaState, id: StringName, rot: int = 0) -> ItemInstance:
	var it := ItemInstance.create(db.get_def(id), rot)
	it.uid = m.allocate_uid()
	return it


## 一件 1×1、仓库收的非包道具
static func _tiny(db: ItemDatabase) -> StringName:
	for id in db.ids():
		var d := db.get_def(id)
		if d != null and not d.is_bag and d.cell_count() == 1 and MetaState.keeps(d) and not d.is_ticket():
			return id
	return &""


## 棋盘：一只小包 + 包里一把刀（刀转一下能放就转）
static func _meta(db: ItemDatabase) -> Dictionary:
	var m := MetaState.new()
	m.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)
	var bag := _one(db, m, &"bag_small")
	m.board.try_add(bag, true)
	var knife := _one(db, m, &"knife", 1)
	if not m.board.try_add(knife, false):
		knife.rotation = 0
		m.board.try_add(knife, true)
	return {"m": m, "bag": bag, "knife": knife}


static func _where(m: MetaState, uid: int) -> String:
	if m.board != null and m.board.get_item(uid) != null:
		var it := m.board.get_item(uid)
		return "board@%s/%d" % [it.origin, it.rotation]
	if m.rack.get_item(uid) != null:
		return "rack"
	if m.warehouse.get_item(uid) != null:
		return "warehouse"
	return "none"


static func run_roundtrip_same_as_host(t: TestCase) -> void:
	t.begin("MOD-197 · 往返：包进包架、货进暂存，账记原位与旋转；还回原位原旋转；与原版结果逐件一致")
	var db := _db()
	var a := _meta(db)
	var b := _meta(db)
	var m: MetaState = a["m"]
	var knife: ItemInstance = a["knife"]
	var origin := knife.origin
	var rot := knife.rotation
	var stash := ItemStash.new(110)
	var lg := L.new()
	var tk := lg.take(m, stash)
	t.check(bool(tk["ok"]) and (tk["kept"] as Array).is_empty(), "整理：全拿下")
	t.eq(_where(m, a["bag"].uid), "rack", "包进包架")
	t.check(stash.get_item(knife.uid) != null, "刀进暂存")
	var rec: Dictionary = lg.entries[knife.uid]
	t.check(rec["origin"] == origin and int(rec["rot"]) == rot and String(rec["to"]) == "stash", "账：刀的原位 %s、旋转 %d、去处 stash" % [origin, rot])
	t.check(int(lg.entries[a["bag"].uid]["seq"]) > int(rec["seq"]), "先拿货、再收包（序号）")
	var back := lg.give_back(m, stash)
	t.check(bool(back["ok"]), "归还成功")
	t.eq(_where(m, knife.uid), "board@%s/%d" % [origin, rot], "刀回原位原旋转")
	var hm: MetaState = b["m"]
	var hs := ItemStash.new(110)
	var pend := hm.take_board_to_stash(hs)
	t.eq(hm.return_stash(hs, pend), [] as Array[StringName], "（对照）原版也全放回")
	t.eq(_where(m, a["bag"].uid), _where(hm, b["bag"].uid), "包位置同原版")
	t.eq(_where(m, knife.uid), _where(hm, b["knife"].uid), "刀位置同原版")
	t.eq(String(lg.give_back(m, stash)["why"]), "nothing", "重复取消：nothing，不动")


static func run_occupied_and_same_def(t: TestCase) -> void:
	t.begin("MOD-197 · 原位被占：包留包架、刀挪去别处或仓库；同定义不同 uid 各回各的原位；玩家取走的记 taken")
	var db := _db()
	var a := _meta(db)
	var m: MetaState = a["m"]
	var knife2 := _one(db, m, &"knife")
	t.check(m.board.try_add(knife2, true), "包里再放一把刀（同定义不同 uid）")
	var o1: Vector2i = a["knife"].origin
	var o2 := knife2.origin
	var stash := ItemStash.new(110)
	var lg := L.new()
	lg.take(m, stash)
	var back := lg.give_back(m, stash)
	t.check(bool(back["ok"]), "全还")
	t.eq(m.board.get_item(a["knife"].uid).origin, o1, "第一把回自己的原位")
	t.eq(m.board.get_item(knife2.uid).origin, o2, "第二把回自己的原位")
	# 原位被占：整理后在包的原位上先放一只别的包
	var c := _meta(db)
	var cm: MetaState = c["m"]
	var cs := ItemStash.new(110)
	var cl := L.new()
	var bag_origin: Vector2i = c["bag"].origin
	cl.take(cm, cs)
	var blocker := _one(db, cm, &"bag_small")
	t.check(cm.board.place(blocker, bag_origin, 0), "包的原位被另一只包占了")
	var cb := cl.give_back(cm, cs)
	t.check(bool(cb["ok"]), "还是能还（不冲突）")
	var bag_row: Dictionary = (cb["placed"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == c["bag"].uid)[0]
	t.eq(String(bag_row["where"]), "rack_kept", "包留在包架")
	var k_row: Dictionary = (cb["placed"] as Array).filter(func(r: Dictionary) -> bool: return int(r["uid"]) == c["knife"].uid)[0]
	t.check(String(k_row["where"]) in ["origin", "moved", "warehouse"] and _where(cm, c["knife"].uid) != "none", "刀有去处（%s：原位落在占位的那只包里也算）" % k_row["where"])
	# 玩家取走
	var d := _meta(db)
	var dm: MetaState = d["m"]
	var ds := ItemStash.new(110)
	var dl := L.new()
	dl.take(dm, ds)
	var took := ds.remove(d["knife"].uid)
	t.not_null(took, "玩家把刀拿走了")
	var db2 := dl.give_back(dm, ds)
	var taken: Array = (db2["placed"] as Array).filter(func(r: Dictionary) -> bool: return String(r["where"]) == "taken")
	t.eq(taken.size(), 1, "刀记 taken，不追")
	t.eq(_where(dm, d["knife"].uid), "none", "刀不在局外任何容器（在玩家手里）")


static func run_rack_fail(t: TestCase) -> void:
	t.begin("MOD-197 · 包架插入失败：候选先查后拿，包留在棋盘；原版拿下来放不进包架，包丢了")
	var db := _db()
	var a := _meta(db)
	var m: MetaState = a["m"]
	m.rack.capacity = 1
	m.rack.insert(_one(db, m, &"bag_small"))
	var stash := ItemStash.new(110)
	var lg := L.new()
	var tk := lg.take(m, stash)
	t.eq((tk["kept"] as Array).size(), 1, "包留在棋盘（rack_full）")
	t.eq(String(tk["kept"][0]["why"]), "rack_full", "原因 rack_full")
	t.check(m.board.get_item(a["bag"].uid) != null, "包还在棋盘")
	var b := _meta(db)
	var hm: MetaState = b["m"]
	hm.rack.capacity = 1
	hm.rack.insert(_one(db, hm, &"bag_small"))
	var hs := ItemStash.new(110)
	hm.take_board_to_stash(hs)
	t.eq(_where(hm, b["bag"].uid), "none", "（对照）原版：包从棋盘拿下、没进包架，哪儿都没有了")


static func run_conflict_rollback(t: TestCase) -> void:
	t.begin("MOD-197 · 哪儿都放不下（棋盘满、仓库满）：整体撤回、暂存原样、返回冲突；原版同场景把它丢了（lost）")
	var db := _db()
	var tiny := _tiny(db)
	t.check(tiny != &"", "有 1×1 道具（%s）" % tiny)
	var built := []
	for side in 2:
		var w := MetaState.new()
		w.board = GridInventory.new(Vector2i(2, 1), MetaState.BOARD_ID, false)
		var x := _one(db, w, tiny)
		var y := _one(db, w, tiny)
		w.board.try_add(x, true)
		w.board.try_add(y, true)
		w.warehouse = Warehouse.new(Vector2i(1, 1), MetaState.WAREHOUSE_ID, 1)
		w.warehouse.try_add(_one(db, w, tiny), true)
		built.append([w, x, y])
	var m: MetaState = built[0][0]
	var stash := ItemStash.new(110)
	var lg := L.new()
	lg.take(m, stash)
	m.board.place(_one(db, m, tiny), Vector2i(0, 0), 0)
	m.board.place(_one(db, m, tiny), Vector2i(1, 0), 0)
	var order0 := stash.items().map(func(i: ItemInstance) -> int: return i.uid)
	var board0 := JSON.stringify(m.board.to_dict())
	var wh0 := m.warehouse.items().size()
	var r := lg.give_back(m, stash)
	t.check(not bool(r["ok"]) and String(r["why"]) == "conflict", "冲突")
	t.eq((r["conflicts"] as Array).size(), 2, "两件都列进冲突")
	t.eq(stash.items().map(func(i: ItemInstance) -> int: return i.uid), order0, "暂存原样（同顺序）")
	t.eq(JSON.stringify(m.board.to_dict()), board0, "棋盘撤回原样")
	t.eq(m.warehouse.items().size(), wh0, "仓库原样")
	t.check(not lg.entries.is_empty(), "账还在，腾出地方再还")
	m.board.remove(m.board.items()[0].uid)
	m.board.remove(m.board.items()[0].uid)
	t.check(bool(lg.give_back(m, stash)["ok"]), "腾出地方后再还：成功")
	var hm: MetaState = built[1][0]
	var hs := ItemStash.new(110)
	var pend := hm.take_board_to_stash(hs)
	hm.board.place(_one(db, hm, tiny), Vector2i(0, 0), 0)
	hm.board.place(_one(db, hm, tiny), Vector2i(1, 0), 0)
	var lost := hm.return_stash(hs, pend)
	t.eq(lost.size(), 2, "（对照）原版：两件 lost，直接丢了")
	t.eq(_where(hm, built[1][1].uid), "none", "（对照）原版：那件哪儿都没有了")


static func run_switch_and_slots(t: TestCase) -> void:
	t.begin("MOD-197 · 关整理：不拿、棋盘不动；关了照样能还已暂存的；坏值只停整理；换档拿别档的账 stale；上一次没还不再整理")
	var db := _db()
	var a := _meta(db)
	var m: MetaState = a["m"]
	var stash := ItemStash.new(110)
	var lg := L.new()
	var board0 := JSON.stringify(m.board.to_dict())
	t.eq(String(lg.take(m, stash, {K.KEY: false})["why"]), "off", "关：不整理")
	t.eq(JSON.stringify(m.board.to_dict()), board0, "关：棋盘不动")
	t.eq(String(lg.take(m, stash, {K.KEY: "x"})["why"]), "bad_value", "坏值：只停整理")
	t.check(bool(lg.take(m, stash)["ok"]), "开：整理")
	t.eq(String(lg.take(m, stash)["why"]), "pending", "没还之前不再整理")
	var other := MetaState.new()
	t.eq(String(lg.give_back(other, stash)["why"]), "stale", "换档：拿别档的账 stale，不动")
	t.check(stash.items().size() > 0, "暂存还在")
	t.check(bool(lg.give_back(m, stash)["ok"]), "回到原档：照样能还（开关不管归还）")
	t.eq(String(K.resolve({})["why"]), "default", "缺键 = 能整理")

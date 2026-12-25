## 撤离以后随身包（星轨仪、机关匣……）留在结算棋盘上托着里面的东西：东西在原位看得见，包拖不走、一键置入不动它、不归玩家。
## 起因：作者 12-25 报「放在随身之物背包里的道具撤离后消失」—— 包先收走，另带了自己的包时，放不下的悄悄进了仓库
extends RefCounted

const PREFIX := "user://test_lent_bag_home"
const GOODS: Array[StringName] = [&"broadsword", &"ration", &"silver_ore", &"salve", &"knife", &"pearl_pendant", &"short_knife", &"brass_gear"]


## 带一只自己的皮革包站在撤离点上，再往背包里塞满东西
static func _packed(t: TestCase, f: GameFlow, who: String) -> Array[ItemInstance]:
	var put: Array[ItemInstance] = []
	var why := NodeTrial.enter(f, {"kind": "extract", "character": who, "items": "bag_leather,bandage"})
	t.eq(why, "", "%s：开局" % who)
	if why != "":
		return put
	for id in GOODS:
		var it := ItemInstance.create(f.items.get_def(id))
		if f.run.board.try_add(it, true):
			put.append(it)
	return put


static func _lent(f: GameFlow) -> Array:
	return f.meta.board.items().filter(func(i: ItemInstance) -> bool: return i.is_pinned())


static func run_in_place(t: TestCase) -> void:
	t.begin("撤离：随身包还在结算棋盘上，里面的东西一件不少、都在原位，没有悄悄进仓库")
	var f := NodeTrial.new_flow(PREFIX)
	for who: String in ["astrologer", "mechanist", "scavenger", "merchant", "tamer", "collector"]:
		var put := _packed(t, f, who)
		var bags := f.run.board.bags().filter(func(b: ItemInstance) -> bool: return b.is_pinned())
		var shown := bags.map(func(b: ItemInstance) -> Array: return [b.def.id, b.origin])
		var at := {}
		for it in put:
			at[it] = it.origin
		var before := f.meta.warehouse.item_count()
		t.check(not bags.is_empty() and f.extract(), "%s：带着随身包撤离" % who)
		t.eq(_lent(f).map(func(b: ItemInstance) -> Array: return [b.def.id, b.origin]), shown, "%s：随身包都在原位" % who)
		var home := f.meta.haul()
		for it in put:
			if String(f.result.destinations[it.uid]["target"] if f.result.destinations.has(it.uid) else "carried") == "delivered":
				continue     # 收藏家柜子里的交了展
			t.check(home.has(it) and it.origin == at[it], "%s：%s 在原位" % [who, it.def.id])
		t.eq([f.meta.warehouse.item_count(), int(f.last_absorbed.get("stored", 0))], [before, 0], "%s：没有东西绕过这一页" % who)
		NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_stays(t: TestCase) -> void:
	t.begin("随身包拖不出棋盘，一键置入不动它；不进仓库、包架，离开结算页就还了，存档再读也一样")
	var f := NodeTrial.new_flow(PREFIX)
	_packed(t, f, "astrologer")
	f.extract()
	var m := f.meta
	var ruler: ItemInstance = _lent(f).filter(func(i: ItemInstance) -> bool: return i.def.id == &"star_ruler")[0]
	var n := m.haul().size()
	t.check(m.board.is_bag_with_contents(ruler.uid), "星轨仪里装着东西")
	for to: ItemContainer in [m.warehouse, m.rack]:
		t.check(not InventoryService.transfer_auto(m.board, ruler.uid, to), "搬不走")
	t.check(not InventoryService.move(m.board, ruler.uid, m.warehouse.page(0), Vector2i.ZERO), "拖不进仓库")
	var back := MetaState.from_dict(m.to_dict(), f.items)
	t.eq([back.haul().size(), back.board.items().size()], [n, m.board.items().size()], "存档再读：东西和随身包都在")
	var out := m.store_all()
	t.eq([int(out["left"]), out["stuck"]], [0, ""], "一键置入：东西全收了，没说随身包放不下")
	t.check(m.board.has_item(ruler.uid) and not m.has_pending_board(), "星轨仪还在棋盘上，不算没收完")
	t.eq(MetaState.from_dict(m.to_dict(), f.items).board, null, "这时存档：只剩随身包的棋盘不留")
	f.finish_result()
	t.eq(m.board, null, "离开结算页：还了")
	t.check(not (m.warehouse.items() + m.rack.items()).any(func(i: ItemInstance) -> bool: return i.def.id == &"star_ruler"), "没归玩家")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_left(t: TestCase) -> void:
	t.begin("没收完就回营地：随身包接着垫；【收拾】收得完、退得回；下一趟出发时剩的进暂存，包不归玩家")
	var f := NodeTrial.new_flow(PREFIX)
	_packed(t, f, "astrologer")
	f.extract()
	var m := f.meta
	f.finish_result()
	var n := m.haul().size()
	t.check(n > 0 and not _lent(f).is_empty(), "东西和随身包都还在")
	var got := HomeTidy.run(m, {}, 0.5, f.items, [])
	t.eq([got["ok"], got["stored"], m.haul().size()], [true, n, 0], "【收拾】只算自己的东西")
	HomeTidy.revert(m, got["undo"], f.items)
	t.eq([m.haul().size(), _lent(f).size() > 0], [n, true], "【退回】")
	var stash := ItemStash.new()
	var pending := m.take_board_to_stash(stash)
	t.eq(pending.size(), n, "挪进暂存的只有自己的东西")
	t.eq(m.return_stash(stash, pending), [] as Array[StringName], "放得回去")
	t.eq(m.haul().size(), n, "一件不少")
	m.discard_board()
	t.check(not m.rack.items().any(func(i: ItemInstance) -> bool: return i.is_pinned() or i.def.id == &"star_ruler"), "随身包不进包架")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_defeat(t: TestCase) -> void:
	t.begin("战败：照旧什么都没带回来，也没有结算棋盘")
	var f := NodeTrial.new_flow(PREFIX)
	_packed(t, f, "astrologer")
	f.run.fail(&"vitality_depleted")
	f._settle_run()
	t.eq([f.result.lent_bags.size(), f.meta.board], [0, null], "没有随身包要摆")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_ground(t: TestCase) -> void:
	t.begin("撤离确认里「留在地上」：别的点上落下的也算，不只脚下这一处")
	var f := NodeTrial.new_flow(PREFIX)
	NodeTrial.enter(f, {"kind": "search"})
	f.run.storage.clear()
	var vase := ItemInstance.create(f.items.get_def(&"glazed_vase"))
	f.run.storage.admit(vase)
	t.eq(StorageWarning.left_behind(f.run), [vase], "脚下的")
	t.check(f.step_to(NodeTrial.EXIT), "走到撤离点")
	t.eq([f.run.storage.has_item(vase.uid), StorageWarning.left_behind(f.run)], [false, [vase]], "留在上一个点的")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)

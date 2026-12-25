## P06-0（docs/collaboration/推进/P06.md）：只读的结算去向预览 —— 首演甲乙丙（甲从匣中托付、乙留匣、丙遗失行囊候选），成功 / 裸败 / 组合保护对照；
## 逐件数量守恒；重复预览不动物品、随机、余额、存档；丙取回后撤离与再败两条分支；商人还没成交的东西不送回、不追索。
## 【匣】和【遗失行囊】还没有实物：用模拟输入，结果里标「模拟」
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const SEED := 1
const BOX := &"bag_small"
const A := &"bandage"        # 甲：从匣中拿出来托付
const B := &"iron_ore"       # 乙：留在匣里
const C := &"longsword"      # 丙：棋盘上，遗失名单里的装备


static func _start(seed_value: int = SEED) -> RunState:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var s := RunState.start(c.chapter, seed_value, c.items, c.enemies, c.sets, kit.items)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	return s


## 摆好首演：返回 {box, a, b, c}（uid）；摆不下返回 {}。[param entrust] 为 false = 零保护对照：同一组物品停在
## 交出之前（甲还在匣里，不托付）
static func _stage(s: RunState, entrust: bool = true) -> Dictionary:
	var box := ItemInstance.create(s.items.get_def(BOX))
	if not s.board.try_add(box, true):
		return {}
	var a := ItemInstance.create(s.items.get_def(A))
	var b := ItemInstance.create(s.items.get_def(B))
	for it in [a, b]:
		if not _into(s, it, box.uid):
			return {}
	var c := ItemInstance.create(s.items.get_def(C))
	if not s.board.try_add(c, true) or s.board.bag_of(c.uid) == box.uid:
		return {}
	if not entrust:
		return {"box": box.uid, "a": a.uid, "b": b.uid, "c": c.uid}
	# 甲从匣里拿出来托付（真的 SafeModule：放进去、关上）
	var safe := SafeModule.of(s)
	s.board.remove(a.uid)
	if not safe.inventory.try_add(a, true) or not safe.lock():
		return {}
	return {"box": box.uid, "a": a.uid, "b": b.uid, "c": c.uid}


## 把 [param it] 放进棋盘上编号 [param bag] 的那个包里（逐格试）
static func _into(s: RunState, it: ItemInstance, bag: int) -> bool:
	for y in s.board.size.y:
		for x in s.board.size.x:
			if s.board.place(it, Vector2i(x, y), 0):
				if s.board.bag_of(it.uid) == bag:
					return true
				s.board.remove(it.uid)
	return false


static func _sim(st: Dictionary) -> Dictionary:
	return {"box_uids": [st["box"]], "lost_pool": [String(C)]}


static func _row(p: Dictionary, uid: int) -> Dictionary:
	for r in p["rows"]:
		if int(r["uid"]) == uid:
			return r
	return {}


static func _cw(p: Dictionary, uid: int) -> Array:
	var r := _row(p, uid)
	return [String(r.get("cat", "")), String(r.get("why", ""))]


## 结算前的逐件账：定义 id → 件数（棋盘、地面、托付、节点寄存都算）
static func _ledger(s: RunState) -> Dictionary:
	var out := {}
	var all: Array = s._owned_now()
	var stored := NodeStorageModule.of(s)
	if stored != null:
		for contents in stored.nodes.values():
			all.append_array(contents)
	for raw in all:
		var it := raw as ItemInstance
		out[String(it.def.id)] = int(out.get(String(it.def.id), 0)) + it.stack_count()
	return out


static func run_demo(t: TestCase) -> void:
	t.begin("P06-0 · 首演：甲从匣中托付、乙留匣、丙在棋盘上 —— 战败后甲托付待领、乙牺牲待领、丙可追索（遗失行囊）、匣消耗；对照成功和裸败；逐件守恒")
	var s := _start()
	var st := _stage(s) if s != null else {}
	t.check(not st.is_empty(), "摆好甲乙丙和匣（种子 %d）" % SEED)
	if st.is_empty():
		if s != null:
			s.dispose()
		return
	var before := _ledger(s)
	var lose := SettlePreview.preview(s, &"defeated", _sim(st))
	t.eq(_cw(lose, st["a"]), [SettlePreview.KEPT, SettlePreview.WHY_ENTRUSTED], "甲：已保住 · 托付待领")
	t.eq(_cw(lose, st["b"]), [SettlePreview.KEPT, SettlePreview.WHY_SACRIFICE], "乙：已保住 · 牺牲待领")
	t.eq(_cw(lose, st["c"]), [SettlePreview.RECOVERABLE, SettlePreview.WHY_LOST_BAG], "丙：可追索 · 遗失行囊")
	t.eq(_cw(lose, st["box"]), [SettlePreview.LOST, SettlePreview.WHY_BOX_USED], "匣：消耗")
	t.eq([bool(_row(lose, st["b"])["sim"]), bool(_row(lose, st["c"])["sim"]), bool(_row(lose, st["a"])["sim"])], [true, true, false], "匣、遗失行囊标「模拟」，托付是真的")
	t.eq(lose["counts"], before, "战败预览：逐件数量和结算前一样（没多没少）")
	t.check((lose["sim"] as Array).size() == 2, "结果写明两条模拟输入")
	var win := SettlePreview.preview(s, &"extracted", _sim(st))
	t.eq([_cw(win, st["a"]), _cw(win, st["b"]), _cw(win, st["c"]), _cw(win, st["box"])],
		[[SettlePreview.KEPT, SettlePreview.WHY_ENTRUSTED], [SettlePreview.CARRIED, SettlePreview.WHY_CARRIED],
		[SettlePreview.CARRIED, SettlePreview.WHY_CARRIED], [SettlePreview.CARRIED, SettlePreview.WHY_CARRIED]], "成功撤离：甲托付、乙丙和匣都带出，匣不消耗")
	t.eq(int(win["lost_bag"]), -1, "撤离没有遗失行囊")
	t.eq(win["counts"], before, "撤离预览：逐件守恒")
	var bare := SettlePreview.preview(s, &"defeated")
	t.eq([_cw(bare, st["a"])[0], _cw(bare, st["b"])[0], _cw(bare, st["c"])[0], _cw(bare, st["box"])[0]],
		[SettlePreview.KEPT, SettlePreview.LOST, SettlePreview.LOST, SettlePreview.LOST], "仅托付（不设匣、不给遗失名单）：甲保住，其余都损失")
	var real := RunResult.estimate(s, false)
	var lost_real := 0
	for uid in real.destinations:
		if String(real.destinations[uid].get("target", "")) == "lost":
			lost_real += 1
	t.eq(int(bare["totals"].get(SettlePreview.LOST, 0)) > 0 and real.destinations.get(st["a"], {}).get("target") == "entrusted", true, "和现有结算对得上：甲在现有结算里也是 entrusted")
	t.check(lost_real > 0, "现有结算里确实有真实损失（%d 件）" % lost_real)
	s.dispose()


static func run_no_side_effects(t: TestCase) -> void:
	t.begin("P06-0 · 重复预览零副作用：存档文本、余额、随机状态、物品编号与位置都不变；两次结果逐条相同")
	var s := _start()
	var st := _stage(s) if s != null else {}
	if st.is_empty():
		t.check(false, "摆好首演")
		if s != null:
			s.dispose()
		return
	var text := RunSave.to_text(s)
	var coins := s.wallet.balance
	var uid_next := ItemInstance._next_uid
	var p1 := SettlePreview.preview(s, &"defeated", _sim(st))
	var p2 := SettlePreview.preview(s, &"defeated", _sim(st))
	SettlePreview.preview(s, &"extracted", _sim(st))
	t.eq(JSON.stringify(p1), JSON.stringify(p2), "两次预览逐条相同")
	t.eq(RunSave.to_text(s), text, "存档文本一个字节都没变（物品、位置、随机、托付）")
	t.eq(s.wallet.balance, coins, "余额不变")
	t.check(s.board.has_item(st["b"]) and SafeModule.of(s).is_sealed(st["a"]) and s.board.has_item(st["box"]), "乙、匣还在棋盘，甲还在托付里")
	t.check(ItemInstance._next_uid >= uid_next, "编号计数没有倒退")
	s.dispose()


static func run_second_run(t: TestCase) -> void:
	t.begin("P06-0 · 丙取回之后：下一局带着丙撤离 → 带出；再败 → 只按现在拿着的丙重新判（新的一份），旧记录取回过不复活")
	var s := _start()
	var st := _stage(s) if s != null else {}
	if st.is_empty():
		t.check(false, "摆好首演")
		if s != null:
			s.dispose()
		return
	var first := SettlePreview.preview(s, &"defeated", _sim(st))
	var lost_c := s.board.get_item(st["c"])
	var kept := lost_c.to_dict()
	s.dispose()
	var s2 := _start(SEED + 1)
	if s2 == null:
		t.check(false, "第二局开局")
		return
	var back := ItemInstance.from_dict(kept, s2.items)     # 模拟：追索拿回来的就是原实例（原编号、原状态）
	t.check(s2.board.try_add(back, true), "第二局：取回的丙在棋盘上")
	var sim := {"lost_pool": [String(C)], "old_record": {"uid": int(first["lost_bag"]), "state": "retrieved"}}
	var win := SettlePreview.preview(s2, &"extracted", sim)
	t.eq(_cw(win, back.uid), [SettlePreview.CARRIED, SettlePreview.WHY_CARRIED], "取回后撤离：丙带出")
	var lose := SettlePreview.preview(s2, &"defeated", sim)
	t.eq(_cw(lose, back.uid), [SettlePreview.RECOVERABLE, SettlePreview.WHY_LOST_BAG], "取回后再败：按现在拿着的丙重新判，成为新的一份遗失行囊")
	var olds := (lose["rows"] as Array).filter(func(r: Dictionary) -> bool: return String(r["why"]) == SettlePreview.WHY_LOST_BAG)
	t.eq(olds.size(), 1, "只有一份遗失行囊（旧记录不复活）")
	t.check((lose["sim"] as Array).any(func(x: String) -> bool: return x.contains("retrieved")), "结果写明旧记录已取回")
	s2.dispose()


static func run_unpaid(t: TestCase) -> void:
	t.begin("P06-0 · 商人还没成交的东西（已拖到自己这边、没付钱）不结算：不送回、不追索、不算损失；成交后才按玩家的判")
	var s := _start()
	if s == null:
		t.check(false, "开局")
		return
	s.wallet.earn(100000, &"test")
	var shop := Shop._shop(s.items, s.wallet)
	s.events.current_shop = shop
	shop.home_ground = s.storage
	var item := Shop._cheapest(shop)
	shop.board.remove(item.uid)
	t.check(s.storage.admit(item), "商人的货拖到玩家地上（没付钱）")
	shop.sync()
	var p := SettlePreview.preview(s, &"defeated", {"lost_pool": [String(item.def.id)]})
	t.eq(_cw(p, item.uid), [SettlePreview.SKIPPED, SettlePreview.WHY_MERCHANT], "没成交：不结算")
	t.check(int(p["lost_bag"]) != item.uid, "不能当遗失行囊追索")
	s.events.current_shop = null
	s.dispose()


static func _meta_uids(m: MetaState) -> Dictionary:
	var out := {}
	for c in [m.warehouse, m.board]:
		if c == null:
			continue
		for raw in (c as ItemContainer).items():
			out[String((raw as ItemInstance).def.id)] = int(out.get(String((raw as ItemInstance).def.id), 0)) + (raw as ItemInstance).stack_count()
	return out


static func run_baseline(t: TestCase) -> void:
	t.begin("P06-0 · 基线对照：同一局真的战败结算（只有托付）进局外的，正好是预览里「已保住」的；仓库满时托付的东西去哪（逐件清单）")
	for full in [false, true]:
		var s := _start()
		var st := _stage(s) if s != null else {}
		if st.is_empty():
			t.check(false, "摆好首演")
			if s != null:
				s.dispose()
			return
		var p := SettlePreview.preview(s, &"defeated")
		var want := {}
		for r in p["rows"]:
			if String(r["cat"]) == SettlePreview.KEPT:
				want[String(r["def"])] = int(want.get(String(r["def"]), 0)) + int(r["n"])
		var m := MetaState.new(GameFlow.load_meta_rules())
		var filler := 0
		if full:
			while m.warehouse.try_add(ItemInstance.create(s.items.get_def(&"iron_ore")), true):
				filler += 1
				if filler > 5000:
					break
		var had := _meta_uids(m)
		t.check(s.fail(&"test"), "%s：真的战败" % ("仓库满" if full else "仓库空"))
		m.absorb(RunResult.settle(s))
		var now := _meta_uids(m)
		var got := {}
		for k in now:
			var d := int(now[k]) - int(had.get(k, 0))
			if d != 0:
				got[k] = d
		t.eq(got, want, "%s：进局外的 = 预览的「已保住」%s（仓库塞了 %d 件）" % ["仓库满" if full else "仓库空", str(want), filler])
		s.dispose()


## QA-P06-Preview 1：真正的零保护对照 —— 从交出前同一组物品起步：不托付、不开匣、不给遗失名单
static func run_zero_protection(t: TestCase) -> void:
	t.begin("QA-P06-Preview · 零保护：同一组物品不托付、不开匣、不设候选 —— 预览没有任何保住 / 可追索；逐件和真实战败结算对得上")
	var s := _start()
	var st := _stage(s, false) if s != null else {}
	t.check(not st.is_empty(), "摆好同一组物品（甲还在匣里，没托付）")
	if st.is_empty():
		if s != null:
			s.dispose()
		return
	t.check(not SafeModule.of(s).is_sealed(st["a"]), "甲没有托付")
	var before := _ledger(s)
	var p := SettlePreview.preview(s, &"defeated")
	t.eq(String(p["error"]), "", "没有冲突")
	t.eq(int(p["totals"].get(SettlePreview.KEPT, 0)) + int(p["totals"].get(SettlePreview.RECOVERABLE, 0)), 0, "没有已保住、没有可追索")
	t.eq(int(p["lost_bag"]), -1, "没有遗失行囊")
	t.eq(int(p["box"]), -1, "没有匣")
	t.check((p["sim"] as Array).is_empty(), "没有任何模拟输入")
	for k in ["a", "b", "c", "box"]:
		t.eq(_cw(p, st[k]), [SettlePreview.LOST, SettlePreview.WHY_LEFT], "%s：已损失 · 没有保护" % k)
	t.eq(p["counts"], before, "逐件数量守恒")
	# 逐件对照真实结算：每个编号在现有结算里的去向
	var real := RunResult.estimate(s, false)
	for r in p["rows"]:
		var uid := int(r["uid"])
		var target := String(real.destinations.get(uid, {}).get("target", ""))
		if String(r["cat"]) == SettlePreview.LOST:
			t.eq(target, "lost", "编号 %d（%s）：真实结算也是 lost" % [uid, r["def"]])
		elif String(r["cat"]) == SettlePreview.SKIPPED:
			t.check(target != "entrusted" and target != "carried", "编号 %d（%s）：不结算的不进局外" % [uid, r["def"]])
	# 真的战败：局外一件都没进
	var m := MetaState.new(GameFlow.load_meta_rules())
	var had := _meta_uids(m)
	t.check(s.fail(&"test"), "真的战败")
	m.absorb(RunResult.settle(s))
	t.eq(_meta_uids(m), had, "局外没多任何东西（= 预览的已保住为空）")
	s.dispose()


static func _open_shop(s: RunState) -> ShopSession:
	s.wallet.earn(100000, &"test")
	var shop := Shop._shop(s.items, s.wallet)
	s.events.current_shop = shop
	shop.home_board = s.board
	shop.home_ground = s.storage
	return shop


## 商人货架上摆一件 [param id]（[param n] 个一摞），算作他的货；返回它
static func _ware(shop: ShopSession, items: ItemDatabase, id: StringName, n: int = 1) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id))
	if n > 1:
		inst.set_stack(n)
	if not shop.board.try_add(inst, true):
		for raw in shop.board.items().duplicate():
			if not shop.taken.has((raw as ItemInstance).uid):
				shop.board.remove((raw as ItemInstance).uid)
				shop._owned.erase((raw as ItemInstance).uid)
		shop.board.try_add(inst, true)
	shop._owned[inst.uid] = [inst.origin, inst.rotation, inst.def, shop.board]     # 只记这一件是他的（别的已拿走的未付货照旧）
	return inst


## QA-P06-Preview 2：商店归属 —— 未付包里装自己的、自己包里装未付的、未付一摞、待售、付款后对照、存读后再看
static func run_shop_ownership(t: TestCase) -> void:
	t.begin("QA-P06-Preview · 商店归属：未付包里装自有物、反向混装、未付一摞、待售、付款后对照；存读后再预览")
	var s := _start()
	if s == null:
		t.check(false, "开局")
		return
	var shop := _open_shop(s)
	# a. 未付的包（商人的），里面装自己的纱布
	var pouch := _ware(shop, s.items, BOX)
	shop.board.remove(pouch.uid)
	t.check(s.board.try_add(pouch, true), "未付的包拿到自己棋盘")
	var mine := ItemInstance.create(s.items.get_def(A))
	t.check(_into(s, mine, pouch.uid), "自己的纱布装进未付的包")
	shop.sync()
	t.check(shop.taken.has(pouch.uid), "包待成交")
	var p := SettlePreview.preview(s, &"defeated", {"lost_pool": [String(BOX), String(A)]})
	t.eq(String(p["error"]), "", "没有冲突")
	t.eq(_cw(p, pouch.uid), [SettlePreview.SKIPPED, SettlePreview.WHY_MERCHANT], "未付的包：不结算")
	t.eq(_cw(p, mine.uid)[0], SettlePreview.LOST, "包里自己的纱布：按自己的判（没有保护 = 损失）")
	t.check(int(p["lost_bag"]) != pouch.uid, "未付的包不能当遗失行囊")
	# b. 反向混装：自己的包里放一件未付的货
	var own_bag := ItemInstance.create(s.items.get_def(BOX))
	t.check(s.board.try_add(own_bag, true), "自己的包")
	var unpaid := _ware(shop, s.items, B)
	shop.board.remove(unpaid.uid)
	t.check(_into(s, unpaid, own_bag.uid), "未付的铁矿石放进自己的包")
	shop.sync()
	# c. 未付一摞
	var stack := _ware(shop, s.items, &"earth_crystal", 5)
	shop.board.remove(stack.uid)
	t.check(s.board.try_add(stack, true), "未付的 5 枚结晶拿到棋盘")
	# d. 待售：自己的长剑放上秤
	var sword := ItemInstance.create(s.items.get_def(C))
	t.check(shop.board.try_add(sword, true), "自己的长剑放上秤（待售）")
	shop.sync()
	t.check(shop.given.has(sword.uid), "长剑待成交")
	p = SettlePreview.preview(s, &"defeated", {"lost_pool": [String(C), String(BOX)]})
	t.eq(String(p["error"]), "", "没有冲突")
	t.eq(_cw(p, unpaid.uid), [SettlePreview.SKIPPED, SettlePreview.WHY_MERCHANT], "自己包里的未付货：不结算")
	t.eq(_cw(p, own_bag.uid)[0], SettlePreview.RECOVERABLE if int(p["lost_bag"]) == own_bag.uid else SettlePreview.LOST, "自己的包按自己的判")
	t.eq(_cw(p, stack.uid), [SettlePreview.SKIPPED, SettlePreview.WHY_MERCHANT], "未付一摞：不结算")
	t.eq(int(_row(p, stack.uid).get("n", 0)), 5, "一摞按件数记 5")
	t.eq(_cw(p, sword.uid), [SettlePreview.SKIPPED, SettlePreview.WHY_ON_TABLE], "待售的长剑：列出来，不结算")
	t.check(int(p["lost_bag"]) != sword.uid, "待售的不能当遗失行囊")
	var uids := {}
	for r in p["rows"]:
		t.check(not uids.has(int(r["uid"])), "编号 %d 只出现一行" % int(r["uid"]))
		uids[int(r["uid"])] = true
	# e. 付款后对照：撤下长剑，买下包、铁矿石和结晶
	shop.board.remove(sword.uid)
	s.board.try_add(sword, true)
	shop.sync()
	t.check(shop.deal(), "付款成交")
	p = SettlePreview.preview(s, &"defeated")
	for it in [pouch, unpaid, stack]:
		t.eq(_cw(p, (it as ItemInstance).uid)[0], SettlePreview.LOST, "付款后 %s：按自己的判" % Names.of((it as ItemInstance).def))
	# f. 存读后：店不在档里，未付的也不会被带进来
	var unpaid2 := _ware(shop, s.items, &"iron_ore")
	shop.board.remove(unpaid2.uid)
	s.board.try_add(unpaid2, true)
	shop.sync()
	shop.cancel_table()     # 存档前就是这一步（GameFlow.save）
	var text := RunSave.to_text(s)
	s.events.current_shop = null
	var s2 := RunSave.from_text(text, s.items, s.enemies, s.sets)
	t.not_null(s2, "读档")
	if s2 != null:
		var p2 := SettlePreview.preview(s2, &"defeated")
		t.eq(String(p2["error"]), "", "读档后没有冲突")
		t.check(_row(p2, unpaid2.uid).is_empty(), "读档后：撤桌退回的未付货不在玩家这边")
		t.eq(_cw(p2, pouch.uid)[0], SettlePreview.LOST, "读档后：买下的包仍按自己的判")
		s2.dispose()
	s.dispose()


## QA-P06-Preview 2：同一编号出现在两处（坏档、双持）—— 明确报错，不生成任何保住 / 可追索
static func run_duplicate_uid(t: TestCase) -> void:
	t.begin("QA-P06-Preview · 冲突：同一编号同时在棋盘和地上（或在商人货架上）—— 报错、结果为空、不出可领项")
	var s := _start()
	var st := _stage(s) if s != null else {}
	if st.is_empty():
		t.check(false, "摆好首演")
		if s != null:
			s.dispose()
		return
	var c := s.board.get_item(st["c"])
	var twin := ItemInstance.from_dict(c.to_dict(), s.items)
	t.eq(twin.uid, c.uid, "复制出同编号的一件")
	t.check(s.storage.admit(twin), "放到地上（双持）")
	var p := SettlePreview.preview(s, &"defeated", _sim(st))
	t.eq(String(p["error"]), "duplicate_uid:%d" % c.uid, "报出冲突编号")
	t.check((p["rows"] as Array).is_empty(), "不出任何行")
	t.eq(int(p["lost_bag"]), -1, "没有遗失行囊")
	t.eq(int(p["box"]), -1, "没有匣")
	s.storage.remove(twin.uid)
	t.eq(String(SettlePreview.preview(s, &"defeated", _sim(st))["error"]), "", "去掉双持后恢复正常")
	# 商人货架和玩家同时有同一编号（QA-Shop-Bag 那种坏档）
	var shop := _open_shop(s)
	var dup := ItemInstance.from_dict(c.to_dict(), s.items)
	shop.board.try_add(dup, true)
	shop._owned[dup.uid] = [dup.origin, dup.rotation, dup.def, shop.board]
	p = SettlePreview.preview(s, &"defeated", _sim(st))
	t.eq(String(p["error"]), "duplicate_uid:%d" % c.uid, "货架与玩家同编号：报错")
	t.check((p["rows"] as Array).is_empty(), "不出任何行")
	s.events.current_shop = null
	s.dispose()


## QA-P06-Preview 3：上一份遗失行囊还没领 —— 保留旧记录，这一次不生成第二份
static func run_old_record_pending(t: TestCase) -> void:
	t.begin("QA-P06-Preview · 旧记录还没领：保留它、不生成第二份；已取回才按现在拿着的重新判")
	var s := _start()
	var st := _stage(s) if s != null else {}
	if st.is_empty():
		t.check(false, "摆好首演")
		if s != null:
			s.dispose()
		return
	var pend := SettlePreview.preview(s, &"defeated", {"lost_pool": [String(C)], "old_record": {"uid": 999999, "state": "pending"}})
	t.eq(int(pend["lost_bag"]), -1, "旧的还没领：不生成新的")
	t.eq(_cw(pend, st["c"])[0], SettlePreview.LOST, "丙按没有保护判")
	t.check((pend["sim"] as Array).any(func(x: String) -> bool: return x.contains("不生成第二份")), "结果写明保留旧记录")
	var done := SettlePreview.preview(s, &"defeated", {"lost_pool": [String(C)], "old_record": {"uid": 999999, "state": "retrieved"}})
	t.eq(int(done["lost_bag"]), st["c"], "已取回：按现在拿着的丙生成新的一份")
	s.dispose()

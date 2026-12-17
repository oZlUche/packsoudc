## P07-L1-19 A2：借包的出征记账与离场回收 —— 正式出征每趟只记一次（同一局再来不重记、读回去坏的丢掉）；
## 撤离：借包不补图鉴、不进包架仓库，空借包当场收回，装着货的留着垫货、货搬走再收；战败与托付不收借包；
## 借包本体拒绝出售、拆解、加工、交出去、事件拿走，包里的正常物照原规则（[P07ExpeditionBags]）
extends RefCounted


static func _ch(c: TestSupport.Content, id: StringName) -> CharacterDef:
	for ch in c.characters:
		if ch.id == id:
			return ch
	return null


static func _make(c: TestSupport.Content, meta: MetaState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(c.items.get_def(id))
	inst.uid = meta.allocate_uid()
	return inst


## 一块出征棋盘：随身之物钉好、三只借包摆在推荐位
static func _board(c: TestSupport.Content, meta: MetaState, ch: CharacterDef) -> GridInventory:
	var b := GridInventory.new(ch.board_size, RunState.BOARD_ID, true)
	ch.shape_board(b, c.items, meta.allocate_uid, false)
	P07ExpeditionBags.lay(b, ch, c.items, meta.allocate_uid, P07ExpeditionBags.next_trip(meta, ch), [])
	return b


static func _loans_in(items: Array) -> int:
	return items.filter(func(i: Variant) -> bool: return P07ExpeditionBags.is_loan(i as ItemInstance)).size()


static func run_depart(t: TestCase) -> void:
	t.begin("P07-L1-19 A2 · 出征记账：正式出发记一趟（槽 = 棋盘上实际带走的借包）；同一局再来不重记；下一局第 2 趟；读回只认合规记录")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"brutus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch)
	t.eq(P07ExpeditionBags.next_trip(meta, ch), 1, "还没出发：下一趟是第 1 趟")
	var rec := P07ExpeditionBags.depart(meta, ch, "r1", b)
	t.eq([rec.get("trip"), rec.get("slots")], [1, ["A", "B", "C"]], "第 1 趟，带走 A、B、C")
	var again := P07ExpeditionBags.depart(meta, ch, "r1", b)
	t.eq([again, P07ExpeditionBags.next_trip(meta, ch), (meta.expedition_bags["runs"] as Array).size()], [rec, 2, 1], "同一局再记：原样返回，不多发")
	b.remove(P07ExpeditionBags.loan_on(b, "C").uid)
	var second := P07ExpeditionBags.depart(meta, ch, "r2", b)
	t.eq([second.get("trip"), second.get("slots")], [2, ["A", "B"]], "第 2 趟，C 卸下了不算")
	t.eq(P07ExpeditionBags.next_trip(meta, _ch(c, &"marcus")), 1, "别的角色各算各的")
	t.eq(P07ExpeditionBags.depart(meta, null, "r3", b), {}, "没角色不记")
	var saved := MetaState.from_dict(meta.to_dict(), c.items)
	t.eq(saved.expedition_bags, meta.expedition_bags, "存读一致")
	var dirty := meta.expedition_bags.duplicate(true)
	(dirty["runs"] as Array).append({"run": "", "ch": "brutus", "trip": 3, "slots": []})
	(dirty["runs"] as Array).append({"run": "x", "ch": "ghost", "trip": 3, "slots": []})
	(dirty["runs"] as Array).append({"run": "y", "ch": "marcus", "trip": 0, "slots": []})
	t.eq(P07ExpeditionBags.load_state(dirty), meta.expedition_bags, "坏的记录（空局号、别的角色、第 0 趟）读回时丢掉")
	var many := {"trips": {}, "runs": []}
	for i in P07ExpeditionBags.RUNS_MAX + 5:
		(many["runs"] as Array).append({"run": "r%d" % i, "ch": "andreus", "trip": i + 1, "slots": []})
	t.eq((P07ExpeditionBags.load_state(many)["runs"] as Array).size(), P07ExpeditionBags.RUNS_MAX, "只留最近 %d 趟" % P07ExpeditionBags.RUNS_MAX)
	t.eq(P07ExpeditionBags.record_of(meta, "r2"), second, "按局号找回这一趟")


## 撤离带回：A 装着一把小刀、B 空、C 卸下没带；另带一只自有皮革包和一件货
static func run_extract(t: TestCase) -> void:
	t.begin("P07-L1-19 A2 · 撤离：借包不补图鉴、不进包架；空借包当场收回，装货的留着垫货；一键置入先放货再收借包，自有包照进包架")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"brutus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch)
	b.remove(P07ExpeditionBags.loan_on(b, "C").uid)
	var a := P07ExpeditionBags.loan_on(b, "A")
	var knife := _make(c, meta, &"knife")
	t.check(b.place(knife, a.origin, 0), "小刀放进借包 A")
	var own := _make(c, meta, &"bag_leather")
	t.check(b.place(own, Vector2i(6, 1), 0) or b.try_add(own, true), "自有皮革包也带上")
	var r := RunResult.new()
	r.outcome = &"extracted"
	r.run_id = "trip-x"
	r.board_size = b.size
	for it in b.items():
		if not (it as ItemInstance).is_pinned():
			r.carried.append(it)
	var codex_before := int(meta.codex.get("bag_leather", 0))
	var got := meta.absorb(r)
	t.check(not got.has("duplicate"), "结算了")
	t.eq(int(meta.codex.get("bag_leather", 0)), codex_before + 1, "图鉴只记自有皮革包一次（借包同款不补）")
	t.eq(int(meta.codex.get("bag_small", 0)), 0, "借来的小包不补图鉴")
	t.eq(_loans_in(meta.rack.items()), 0, "包架里没有借包")
	var back := meta.board
	t.check(back != null, "带回来的棋盘还在")
	if back == null:
		return
	var loans := back.items().filter(func(i: Variant) -> bool: return P07ExpeditionBags.is_loan(i as ItemInstance))
	t.eq(loans.size(), 1, "只剩装着小刀的借包 A（空的 B 当场收回）")
	if loans.size() == 1:
		t.eq(P07ExpeditionBags.slot_of(loans[0]), "A", "是 A")
		t.check(back.is_bag_with_contents((loans[0] as ItemInstance).uid), "A 还垫着小刀")
	var out := meta.store_all()
	t.eq(int(out["left"]), 0, "一键置入：全部清走")
	t.eq(_loans_in(meta.warehouse.items()) + _loans_in(meta.rack.items()), 0, "借包没进仓库、包架")
	t.eq(meta.warehouse.items().filter(func(i: Variant) -> bool: return (i as ItemInstance).def.id == &"knife").size(), 1, "小刀进了仓库")
	t.eq(meta.rack.items().filter(func(i: Variant) -> bool: return (i as ItemInstance).def.id == &"bag_leather").size(), 1, "自有皮革包进了包架")
	t.check(not meta.has_pending_board(), "棋盘清空，不挡下一趟")
	t.eq(meta.absorb(r), {"duplicate": true}, "同一局再结算：什么也不动")


static func run_board_moves(t: TestCase) -> void:
	t.begin("P07-L1-19 A2 · 带回来的棋盘逐件搬：借包「回包架」= 还回去（不进包架）；放弃这块棋盘、挪进暂存时借包也不进包架")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"andreus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch)
	var loan := P07ExpeditionBags.loan_on(b, "A")
	var before := meta.rack.item_count()
	t.check(b.remove(loan.uid) != null and meta.put_bag(loan), "借包回包架：算还了")
	t.eq(meta.rack.item_count(), before, "包架没多")
	t.check(not meta.rack.insert(loan), "包架直接塞也不收")
	meta.board = _board(c, meta, ch)
	var own := _make(c, meta, &"bag_small")
	meta.board.try_add(own, true)
	meta.discard_board()
	t.eq([_loans_in(meta.rack.items()), meta.rack.items().has(own)], [0, true], "放弃这块棋盘：自有包进包架，借包不进")
	meta.board = _board(c, meta, ch)
	var stash := ItemStash.new()
	var pending := meta.take_board_to_stash(stash)
	t.eq(_loans_in(meta.rack.items()) + _loans_in(stash.items()), 0, "挪进暂存：借包不进包架、暂存（%d 件记原位）" % pending.size())


static func run_defeat(t: TestCase) -> void:
	t.begin("P07-L1-19 A2 · 战败与托付：借包不进托付、不补图鉴；遗失名单去掉借包本体，包里的正常物照留")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"marcus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch)
	var loan := P07ExpeditionBags.loan_on(b, "A")
	var knife := _make(c, meta, &"knife")
	b.place(knife, loan.origin, 0)
	t.eq(MetaState.keeps(loan.def), false, "托付页本来就不收包（MetaState.keeps）")
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.run_id = "lost-x"
	r.safe_items.append(loan)     # 兜底：就算混进托付名单
	r.safe_items.append(knife)
	meta.absorb(r)
	t.eq(int(meta.codex.get(String(loan.def.id), 0)), 0, "借包不补图鉴")
	t.eq(_loans_in(meta.rack.items()) + _loans_in(meta.warehouse.items()) + _loans_in(meta.board.items() if meta.board != null else []), 0, "借包没进包架、仓库、待置入")
	t.eq(meta.warehouse.items().has(knife), true, "托付的小刀照常进仓库")
	var lost := P07ExpeditionBags.owned_only(b.items())
	t.eq([_loans_in(lost), lost.has(knife)], [0, true], "遗失名单：借包本体去掉，包里的小刀留着")


static func run_refuse(t: TestCase) -> void:
	t.begin("P07-L1-19 A2 · 借包本体：出售、拆解、加工、合成、交出去、事件拿走都拒绝；包里的正常物照原规则")
	var c := TestSupport.load_content("free_mode", ["characters"])
	var ch := _ch(c, &"brutus")
	var meta := MetaState.new()
	var b := _board(c, meta, ch)
	var loan := P07ExpeditionBags.loan_on(b, "A")
	var knife := _make(c, meta, &"knife")
	b.place(knife, loan.origin, 0)
	var sold := ItemActions.sell(loan, 10, func(_u: int) -> int: return 10)
	t.check(not sold.enabled and sold.reason == P07ExpeditionBags.refuse(loan), "出售键灰着，写「%s」" % sold.reason)
	t.check(ItemActions.sell(knife, 10, func(_u: int) -> int: return 10).enabled, "包里的小刀照卖")
	t.check(not Fusion.spendable(b, loan) and Fusion.spendable(b, knife), "合成：借包不被吃，小刀可以")
	t.eq([Alchemy.why_not(loan), Alchemy.why_not(knife)], [Alchemy.WHY_LOCKED, ""], "拆解：借包拒绝，小刀可以")
	t.check(not EventContext.takeable(loan, true) and EventContext.takeable(knife, true), "事件（连包也拿的那种）拿不走借包")
	var shop := ShopSession.new(null, EconomyRules.new(), c.items, Wallet.new())
	t.eq(shop.refuse_reason(loan), P07ExpeditionBags.refuse(loan), "商店收购：拒绝借包")
	var recipe := SmithRecipeDef.new()
	t.check(not Smithy.line_fits(recipe, "slot:0", loan), "铁匠加工：借包顶不了料")
	meta.warehouse.try_add(loan, true)
	t.eq(meta.sell_item(loan.uid), -1, "基地出售：就算混进仓库也不卖")
	t.check(P07ExpeditionBags.refuse(knife) == "", "正常物没有拒绝句")

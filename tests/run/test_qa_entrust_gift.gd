## QA-Entrust-Gift：试验配发的信使背囊本体在结算分配去向前回收 —— 撤离、战败都不入架 / 入仓 / 待领、不当遗失，包里的东西照常结算；
## 局内商店不收；连续三局没有配发包入账、没有额外收入；自己的同款包（没有配发记号）照旧入账
extends RefCounted

const E := preload("res://tests/run/test_p06_entrust.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Barter := preload("res://tests/run/test_shop_barter_290.gd")


static func _messengers(m: MetaState) -> int:
	var n := m.rack.count_of(GameFlow.MESSENGER_ID) if m.rack != null else 0
	for raw in m.warehouse.items() + m.reward_pending:
		n += 1 if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID else 0
	if m.board != null:
		for raw in m.board.items():
			n += 1 if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID else 0
	return n


static func run_reclaim(t: TestCase) -> void:
	t.begin("QA-Entrust-Gift：配发背囊撤离 / 战败都回收；连续三局不入账、余额只变本局正常所得；包内东西照常带回")
	var c = NodeScreens._content()
	for extracted in [true, false]:
		var tag := "撤离" if extracted else "战败"
		var s := E._start(c)
		var f: GameFlow = s["f"]
		if f == null or s["bag"] == null:
			t.check(false, "%s：开局并装上配发背囊" % tag)
			continue
		for round_ in 3:
			var run: RunState = f.run
			var bag: ItemInstance = null
			for raw in run.board.bags() + run.storage.items():
				if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
					bag = raw
			t.check(bag != null and bag.is_issued(), "%s 第 %d 局：配发的背囊带配发记号" % [tag, round_ + 1])
			if bag == null:
				break
			if not run.board.bags().has(bag):
				run.equip(bag.uid)
			var buid := bag.uid
			if extracted:
				run.phase = RunState.Phase.EXTRACTED
				run.end_reason = &"extract"
			else:
				t.check(run.fail(&"qa_gift"), "%s 第 %d 局：战败" % [tag, round_ + 1])
			f.resume()
			t.not_null(f.result, "%s 第 %d 局：结算了" % [tag, round_ + 1])
			if f.result == null:
				break
			t.eq(String(f.result.destinations.get(buid, {}).get("target", "")), RunResult.TARGET_RECLAIMED, "%s 第 %d 局：背囊去向 = 回收" % [tag, round_ + 1])
			t.check(not f.result.carried.has(bag) and not f.result.safe_items.has(bag), "%s 第 %d 局：不在带回 / 托付清单" % [tag, round_ + 1])
			t.eq(_messengers(f.meta), 0, "%s 第 %d 局：局外没有信使背囊（包架、仓库、待领、棋盘）" % [tag, round_ + 1])
			var back := MetaState.from_dict(f.meta.to_dict(), c.items, f.meta.rules)
			t.eq(_messengers(back), 0, "%s 第 %d 局：存读后也没有" % [tag, round_ + 1])
			f.finish_result()
			f.meta.board = null
			if round_ < 2:
				var again := f.begin(c.chapter, NodeScreens._kit(c), 10 + round_)
				t.not_null(again, "%s：再开一局" % tag)
				if again == null:
					break
				f.pick_spawn(again.map.entry_ids[0])
		Support.cleanup(E.PREFIX)


static func run_own_bag_kept(t: TestCase) -> void:
	t.begin("QA-Entrust-Gift 对照：没有配发记号的自有信使背囊照旧入架；有记号的才回收")
	var c = NodeScreens._content()
	var m := MetaState.new(GameFlow.load_meta_rules())
	var own := ItemInstance.create(c.items.get_def(GameFlow.MESSENGER_ID), 0)
	var gift := ItemInstance.create(c.items.get_def(GameFlow.MESSENGER_ID), 0)
	gift.state[ItemInstance.ISSUED_KEY] = "trial"
	var r := RunResult.new()
	r.outcome = &"defeated"
	r.safe_items.append(own)
	r.safe_items.append(gift)
	m.absorb(r)
	t.eq(_messengers(m), 1, "只入账自有那只")


static func run_shop_refuse(t: TestCase) -> void:
	t.begin("QA-Entrust-Gift：局内商店不收配发背囊（上不了秤），自有同款能上")
	var items := Barter._items()
	var s := Barter._shop(items, Wallet.new(0))
	var def := items.get_def(GameFlow.MESSENGER_ID)
	t.not_null(def, "内容里有信使背囊")
	if def == null:
		return
	var own := Barter._own(s, items, GameFlow.MESSENGER_ID)
	var gift := Barter._own(s, items, GameFlow.MESSENGER_ID)
	gift.state[ItemInstance.ISSUED_KEY] = "trial"
	t.eq(s.refuse_reason(own), "", "自有的能上桌")
	t.eq(s.refuse_reason(gift), UiText.t("act.issued"), "配发的不能上桌")


static func run_old_save(t: TestCase) -> void:
	t.begin("QA-Entrust-Gift 退回：修复前存的档（配发本体没记号、来源账记着 trial）读档补认；自有 / 来源不明 / 账上定义不符的同款不动")
	var c = NodeScreens._content()
	var s := E._start(c)
	var f: GameFlow = s["f"]
	var gift: ItemInstance = s["bag"]
	if f == null or gift == null:
		t.check(false, "开局并装上配发背囊")
		Support.cleanup(E.PREFIX)
		return
	var run: RunState = f.run
	var gid := gift.uid
	gift.state.erase(ItemInstance.ISSUED_KEY)     # 旧档：发放时还没打记号
	t.eq(String(run.item_sources[str(gid)]["source"]), "trial", "来源账记着试用配发")
	var def: ItemDef = c.items.get_def(GameFlow.MESSENGER_ID)
	var bought := ItemInstance.create(def, 0)
	run.storage.insert(bought)
	run.record_source(bought, "shop")
	var unknown := ItemInstance.create(def, 0)
	run.storage.insert(unknown)
	var odd := ItemInstance.create(def, 0)
	run.storage.insert(odd)
	run.item_sources[str(odd.uid)] = {"source": "trial", "def": "some_other_item"}
	var ids := [gid, bought.uid, unknown.uid, odd.uid]
	t.check(f.save(), "存档（修复前的样子）")
	t.check(f.continue_run(), "新进程读档")
	run = f.run
	var marks := []
	for uid in ids:
		var inst := run.holder_of(uid).get_item(uid) if run.holder_of(uid) != null else null
		marks.append(inst != null and inst.is_issued())
	t.eq(marks, [true, false, false, false], "只有来源账认得的那只补上记号")
	var shop := Barter._shop(Barter._items(), Wallet.new(0))
	var loaded := run.holder_of(gid).get_item(gid)
	t.eq(shop.refuse_reason(loaded), UiText.t("act.issued"), "读档后配发背囊上不了秤")
	t.eq(shop.refuse_reason(run.holder_of(bought.uid).get_item(bought.uid)), "", "买来的同款照旧能卖")
	t.check(f.save() and f.continue_run(), "再存再读")
	t.check(f.run.holder_of(gid).get_item(gid).is_issued(), "记号跟着存档")
	t.check(f.run.fail(&"qa_gift_old"), "战败结算")
	f.resume()
	var dest := []
	for uid in ids:
		dest.append(f.result != null and String(f.result.destinations.get(uid, {}).get("target", "")) == RunResult.TARGET_RECLAIMED)
	t.eq(dest, [true, false, false, false], "结算只回收配发那只")
	Support.cleanup(E.PREFIX)

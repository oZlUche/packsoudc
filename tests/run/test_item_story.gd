## ITEM-STORY-01「三道刻痕」：装备记得在哪里得到、最出彩的一场、怎么带回来的。
## 五种来源各写对一次、同名两件各记各的、卖掉再买回算新的、再带出去纪录会更新、算不清是谁的功劳就不写、
## 旧存档照开、存读一致、不影响价值与带货判断、悬浮窗固定后才展开。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")
const PREFIX := "item_story"


## 每行三格用空格连起来
static func _lines(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	for row: Array in ItemTooltip.story_rows(inst):
		out.append(Glossary.strip_bbcode(" ".join(row)))
	return out


static func _begin(f: GameFlow, c: TestSupport.Content, p_seed: int = 4) -> RunState:
	var run := f.begin(load("res://data/chapters/free_mode.tres") as ChapterDef, NodeScreens._kit(c), p_seed)
	f.pick_spawn(run.map.entry_ids[0])
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not run.board.acts_as_bag(inst.def):
			run.board.remove(inst.uid)
	for i in 4:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"bag_leather")), true)
	return run


static func _put(t: TestCase, run: RunState, id: StringName, source: String) -> ItemInstance:
	var inst := ItemInstance.create(run.items.get_def(id))
	t.check(run.board.try_add(inst, true), "%s 摆上了" % id)
	if source != "":
		run.record_source(inst, source)
	return inst


## 营地里所有能翻到的装备
static func _stock(meta: MetaState) -> Array:
	var out: Array = meta.warehouse.items()
	if meta.board != null:
		out = out + meta.board.items()
	return out


static func _find(meta: MetaState, inst: ItemInstance) -> Dictionary:
	for it in _stock(meta):
		if it == inst:
			return ItemStory.of(it)
	return {"missing": true}


## 一场编出来的战斗：给定伤害事件，走 `battle_finished`
static func _battle(run: RunState, events: Array, foe: String = "core_guardian") -> void:
	var r := BattleResult.new()
	for e in events:
		r.log.append(e)
	var spec := BattleCompiler.compile(run.board, CompileInput.of(null))
	run.events.last_battle = {"player": spec, "enemy": null, "node": 0, "content": {"enemy": foe}, "type": "battle"}
	StoryLedger.note_battle(run, r)


static func _ev(p_name: StringName, side: int, payload: Dictionary) -> BattleEvent:
	var e := BattleEvent.new()
	e.name = p_name
	e.side = side
	e.payload = payload
	return e


static func _hit(uid: int, amount: int) -> BattleEvent:
	return _ev(BattleEvent.DAMAGE, 1, {"uid": uid, "source_side": 0, "amount": StatMath.from_float(amount), "absorbed": 0, "type": "physical"})


static func _taken(blocked: int, block_uid: int, absorbed: int) -> BattleEvent:
	return _ev(BattleEvent.DAMAGE, 0, {"uid": 9999, "source_side": 1, "amount": 0, "absorbed": StatMath.from_float(absorbed),
		"block": StatMath.from_float(blocked), "block_uid": block_uid, "type": "physical"})


static func run_sources(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 来源：搜索、掉落、局内商店、局内合成，撤离后各写对；材料食物不记，来历不明的不写第一行")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_a")
	var run := _begin(f, c)
	var want := {}
	for pair in [["search", "搜索"], ["loot", "战斗掉落"], ["shop", "商店买下"], ["craft", "合成"]]:
		want[_put(t, run, &"knife", pair[0])] = pair[1]
	var odd := _put(t, run, &"knife", "found")
	var food := _put(t, run, &"bandage", "search")
	t.check(run.force_extract(), "撤离")
	f._settle_run()
	var map := Names.of(run.chapter)
	for inst: ItemInstance in want:
		t.eq(_lines(inst), ["来历 %s %s" % [map, want[inst]], "归来  撤离"] as Array[String], want[inst])
		t.check(not _find(f.meta, inst).has("missing"), "进了营地")
	t.eq(_lines(odd), ["归来  撤离"] as Array[String], "来历不明：只写怎么回来的")
	t.eq(ItemStory.of(food), {}, "绷带不记")
	Support.cleanup(PREFIX + "_a")


static func run_given(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 宝箱、发掘、事件给的装备：各走真实入口，存读后撤离都写得出在哪里得到")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_g")
	var run := _begin(f, c)
	var want := {}
	for pair in [[SearchSession.KIND_CHEST, "宝箱"], [SearchSession.KIND_DIG, "发掘"]]:
		var node := MapNode.new()
		node.id = 960 + want.size()
		node.type = &"search"
		run.events._open_search(node)
		var ss := run.events.current_search
		ss.kind = pair[0]
		ss.fixed_finds = [&"knife"] as Array[StringName]
		ss.encounter_builder = Callable()
		ss.search()
		for inst: ItemInstance in ss.haul().items():
			if inst.def.id == &"knife":
				want[inst] = pair[1]
				ss.haul().remove(inst.uid)
		ss.leave()
	var detail := {"items": ["knife", "bandage"]}
	run.events.event_resolved.emit(run.current_node(), &"", detail)
	want[run.storage.get_item(int(detail["item_uids"][0]))] = "事件"
	t.eq(want.size(), 3, "三把刀")
	t.check(not run.item_story.has(str(int(detail["item_uids"][1]))), "绷带不记")
	t.eq(RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets).item_story, run.item_story, "存读一致")
	for inst: ItemInstance in want:
		run.storage.remove(inst.uid)
		t.check(run.board.try_add(inst, true), "收进包里")
	t.check(run.force_extract(), "撤离")
	f._settle_run()
	for inst: ItemInstance in want:
		t.eq(_lines(inst), ["来历 %s %s" % [Names.of(run.chapter), want[inst]], "归来  撤离"] as Array[String], want[inst])
	Support.cleanup(PREFIX + "_g")


static func run_real_paths(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 真实入口：尸体上的掉落、局内商店成交、卖掉再买回算新的一件")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_b")
	var run := _begin(f, c)
	var node := MapNode.new()
	node.id = 950
	node.type = &"search"
	run.events._open_search(node)
	var ss := run.events.current_search
	ss.fixed_finds = [&"knife"] as Array[StringName]
	ss.encounter_builder = Callable()
	ss.search()
	var dug: ItemInstance = null
	for v in ss.haul().items():
		if (v as ItemInstance).def.id == &"knife":
			dug = v
	t.check(dug != null, "真的翻出一把")
	ss.leave()
	if dug != null:
		t.eq(String((run.item_sources[str(dug.uid)] as Dictionary)["source"]), "search", "搜索记了来源")
	var corpse := GridInventory.new(Vector2i(6, 4), 900, false)
	var drop := ItemInstance.create(run.items.get_def(&"knife"))
	corpse.try_add(drop)
	run._offer_loot(corpse)
	t.eq(String((run.item_sources[str(drop.uid)] as Dictionary)["source"]), "loot", "掉落记了来源")
	var old := _put(t, run, &"knife", "warehouse")
	old.state[ItemStory.KEY] = {"from": "forge", "best": ["damage", 500, "core_guardian"], "back": "extracted"}
	_battle(run, [_hit(old.uid, 30)])
	run.wallet.earn(100000, &"test")
	var shop := Shop._shop(run.items, run.wallet)
	shop.home_board = run.board
	shop.dealt.connect(run._trade_committed.bind(1))
	t.check(Shop._give(shop, old) and shop.deal(), "卖给他")
	t.eq(ItemStory.of(old), {}, "卖出：旧经历没了")
	t.check(Shop._take(shop, shop.board.get_item(old.uid)) and shop.deal(), "买回来")
	_battle(run, [_hit(old.uid, 12)])
	var goods: ItemInstance = null
	for v in shop.board.items():
		if ItemStory.tracks((v as ItemInstance).def) and goods == null:
			goods = v
	if goods != null:
		t.check(Shop._take(shop, goods) and shop.deal(), "买一件他的货")
	var back := RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets)
	t.eq(back.item_story, run.item_story, "局内的账存读一致")
	run.force_extract()
	f._settle_run()
	var map := Names.of(run.chapter)
	t.eq(_lines(old), ["来历 %s 商店买下" % map, "战绩 %s 伤害 12" % Names.of(run.enemies.enemy(&"core_guardian")), "归来  撤离"] as Array[String], "买回的按新的一件从头记")
	if goods != null:
		t.eq(String(ItemStory.of(goods).get("from", "")), "shop", "%s 商店买下" % goods.def.id)
	Support.cleanup(PREFIX + "_b")


static func run_camp(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 营地：铁匠铺打造、集市买下各写对")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_c")
	f.meta.funds = 100000
	var recipe: SmithRecipeDef = null
	for r in SmithRecipeDef.load_all():
		if (r as SmithRecipeDef).id == &"smith_shortsword":
			recipe = r
	f.meta.tech_levels = {"smithy": 1, "market": 1, "warehouse": 1}
	for id in [&"hardwood_plank", &"iron_ore", &"iron_ore", &"iron_ore"]:
		var m := ItemInstance.create(c.items.get_def(id), 0)
		m.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(m, true)
	var made := Smithy.forge(f.meta, recipe, c.items)
	t.not_null(made, "打出来了 %s" % Smithy.can_forge(f.meta, recipe, c.items))
	if made != null:
		t.eq(_lines(made), ["来历 营地 铁匠铺打造"] as Array[String], "打造")
	var bought := Market._take(f.meta, MarketRules.new(), c.items.get_def(&"knife"))
	t.not_null(bought, "买到")
	if bought != null:
		t.eq(_lines(bought), ["来历 营地 集市买下"] as Array[String], "集市")
	Support.cleanup(PREFIX + "_c")


static func run_records(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 纪录：同名两件各记各的；盾看挡下、护甲看吸收；更高才换；算不清不写")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_d")
	var run := _begin(f, c)
	var a := _put(t, run, &"knife", "search")
	var b := _put(t, run, &"knife", "search")
	var shield := _put(t, run, &"round_shield", "loot")
	var mail := _put(t, run, &"leather_armor", "loot")
	_battle(run, [_hit(a.uid, 40), _hit(a.uid, 5), _hit(b.uid, 7), _taken(6, shield.uid, 20), _taken(4, shield.uid, 10)])
	_battle(run, [_hit(a.uid, 30), _hit(b.uid, 9)], "adept_mage")
	t.eq(run.item_story[str(a.uid)]["best"], ["damage", 45, "core_guardian"], "较低的一场不换")
	t.eq(run.item_story[str(b.uid)]["best"], ["damage", 9, "adept_mage"], "同名的另一件记自己的，更高就换对手")
	t.eq(run.item_story[str(shield.uid)]["best"], ["block", 10, "core_guardian"], "盾")
	t.eq(run.item_story[str(mail.uid)]["best"], ["armor", 30, "core_guardian"], "护甲")
	var up := _ev(BattleEvent.RESOURCE_CHANGED, 0, {"key": "armor", "delta": 1000, "reason": "heal"})
	_battle(run, [up, _taken(0, 0, 60)])
	t.eq(run.item_story[str(mail.uid)]["best"][1], 30, "战斗里补过护甲：不算它的")
	_battle(run, [_taken(50, 0, 0), _taken(50, -1, 0)])
	t.eq(run.item_story[str(shield.uid)]["best"][1], 10, "不是盾挡的：不算它的")
	var second := _put(t, run, &"chain_mail", "loot")
	_battle(run, [_taken(0, 0, 70)])
	t.eq(run.item_story[str(mail.uid)]["best"][1], 30, "两件护甲：分不清，不写")
	t.check(not run.item_story.has(str(second.uid)), "第二件也不写")
	_battle(run, [_hit(a.uid, 999)], "")
	t.eq(run.item_story[str(a.uid)]["best"][1], 45, "说不出对手：不写")
	Support.cleanup(PREFIX + "_d")


static func run_real_battle(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 真打一场：记下的数等于这件在战斗统计里的伤害")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_e")
	var run := _begin(f, c)
	var sword := _put(t, run, &"longsword", "search")
	var got := []
	run.events.battle_finished.connect(func(_n, r, _w): got.append(r))
	var node := run.current_node()
	run.events._fight(node, &"battle", {"enemy": "adept_mage", "strength": 0}, null, 0)
	t.eq(got.size(), 1, "打了一场")
	var sum := 0
	for e in (got[0] as BattleResult).log:
		if e.name == BattleEvent.DAMAGE and e.side == 1 and DamageMeter.classify(e, 0) == [DamageMeter.ITEM, sword.uid]:
			sum += e.get_int(&"amount") + e.get_int(&"absorbed")
	t.check(sum > 0, "长剑打出了伤害")
	t.eq(run.item_story.get(str(sword.uid), {}).get("best"), ["damage", StatMath.to_int(sum), "adept_mage"], "记的就是这一场")
	Support.cleanup(PREFIX + "_e")


static func run_second_trip(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 再带出去：纪录更新、第一行不变；战败由托付送回；没回来的不留旧的第三行；重复结算不变")
	var c = NodeScreens._content()
	var f := Support.flow(c, PREFIX + "_f")
	var run := _begin(f, c)
	var a := _put(t, run, &"knife", "warehouse")
	var lost := _put(t, run, &"knife", "warehouse")
	a.state[ItemStory.KEY] = {"from": "search", "map": "slice_ruins", "best": ["damage", 40, "adept_mage"], "back": "extracted"}
	lost.state[ItemStory.KEY] = {"from": "forge", "back": "extracted"}
	_battle(run, [_hit(a.uid, 61)])
	var safe := SafeModule.of(run)
	run.board.remove(a.uid)
	t.check(safe.inventory.try_add(a, true) and safe.lock(), "托付")
	run.fail(&"time_out")
	f._settle_run()
	var want := {"from": "search", "map": "slice_ruins", "best": ["damage", 61, "core_guardian"], "back": "entrusted"}
	t.eq(ItemStory.of(a), want, "纪录更新，来处不变")
	t.eq(_lines(a)[-1], "归来  托付送回", "第三行")
	t.eq(ItemStory.of(lost), {"from": "forge"}, "没回来的那件不再写着经撤离入库")
	StoryLedger.settle(run, f.result)
	t.eq(ItemStory.of(a), want, "再结一次一样")
	var text := MetaSave.to_text(f.meta)
	var again := MetaSave.from_text(text, c.items, f.meta_rules)
	t.eq(MetaSave.to_text(again), text, "营地存档往返逐字节一致")
	Support.cleanup(PREFIX + "_f")


static func run_old_and_plain(t: TestCase) -> void:
	t.begin("ITEM-STORY-01 旧东西没有刻痕、坏记录拿掉、价值不变、只有刻痕的仍算普通东西")
	var c = NodeScreens._content()
	var inst := ItemInstance.create(c.items.get_def(&"knife"))
	t.eq(_lines(inst), [] as Array[String], "旧东西不写")
	t.eq(String(ItemTooltip.describe_full(inst)["story"]), "", "没有这一节")
	var value := ItemValue.of_instance(inst)
	ItemStory.begin(inst, ItemStory.FORGE)
	ItemStory.offer_best(inst, ["damage", 212, "core_guardian"])
	t.eq(ItemValue.of_instance(inst), value, "价值不变")
	t.check(ItemStory.is_plain(inst.state), "只有刻痕：普通东西")
	var raw: Dictionary = JSON.parse_string(JSON.stringify(inst.to_dict()))
	t.eq(ItemInstance.from_dict(raw, c.items).state, inst.state, "过一遍 JSON 数字还是整数")
	raw["state"]["story"] = {"from": 7, "best": ["damage", "x"], "back": "??"}
	t.eq(ItemInstance.from_dict(raw, c.items).state, {}, "读不懂的拿掉")
	inst.state["locked"] = true
	t.check(not ItemStory.is_plain(inst.state), "另有状态：照旧")
	var gone := ItemInstance.create(c.items.get_def(&"knife"))
	gone.state[ItemStory.KEY] = {"from": "search", "map": "no_such", "best": ["damage", 3, "no_such"], "back": "extracted"}
	t.eq(_lines(gone), ["归来  撤离"] as Array[String], "地图、对手查不到名字：那行不写")


static func frame_tip(t: TestCase, root: Window) -> void:
	t.begin("ITEM-STORY-01 悬浮窗：平时收着，固定后在最下面展开")
	var c = NodeScreens._content()
	var inst := ItemInstance.create(c.items.get_def(&"knife"))
	inst.state[ItemStory.KEY] = {"from": "forge", "best": ["damage", 212, "core_guardian"], "back": "extracted"}
	var host := Control.new()
	root.add_child(host)
	var tip := HoverTip.new()
	host.add_child(tip)
	tip.show_item(ItemTooltip.describe_full(inst), Vector2(50, 50), Rect2(), inst.def)
	var w = tip._panel
	t.check(not w.story_body.visible and not w.story_dash.visible, "平时收着")
	t.check(not w.text().contains("212"), "没展开就不写")
	tip.pin(w)
	t.check(w.story_body.visible and Glossary.strip_bbcode(w.story_body.text).contains("伤害 212"), "固定后展开")
	t.check(w.story_body.get_index() > w.foot_row.get_index(), "在价值与重量下面")
	tip.show_item(ItemTooltip.describe_full(ItemInstance.create(inst.def)), Vector2(50, 50), Rect2(), inst.def)
	tip.pin(w)
	t.check(not w.story_body.visible, "没有经历的不留空节")
	host.queue_free()

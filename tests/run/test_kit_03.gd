## KIT-03（docs/collaboration/推进/发布/2026-12-23-内容第十八批.md#kit-03）：分猎包、接穗剪、育苗匣，三档各用一次；
## 先看结果再确认、可以原样留着，候选同档不放回、读档不变，只认普通兽战，同一件不经两只器具，没带时猎获不变
extends RefCounted

const Field := preload("res://tests/run/test_bag_field_01.gd")
const K2 := preload("res://tests/run/test_kit_02.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const CS := preload("res://ui/game/container_screen.gd")
const TAG := "_kit3"


static func _start(t: TestCase, id: StringName) -> Array:
	var got := Field._start(t, TAG, id)
	if not got.is_empty():
		(got[0] as GameFlow).meta.commissions.grants[String(Canteen.ID)] = true
		(got[1] as RunState).meta = (got[0] as GameFlow).meta
	return got


static func _done(run: RunState) -> void:
	run.dispose()
	Support.cleanup(Field.PREFIX + TAG)


static func _labels(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> String: return String(r["label"]))


static func _offer(trade: TradeKitModule, tool_: ItemInstance, uid: int, mark := false) -> Dictionary:
	for o in trade._offers(tool_):
		if int(o["uid"]) == uid and (o["to"] == &"") == mark:
			return o
	return {}


static func run_case(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		t.begin("KIT-03 · 育苗匣 档 %d" % tier)
		var got := _start(t, StringName("seedling_case_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var box: ItemInstance = got[2]
		var trade := TradeKitModule.of(run)
		t.not_null(Field._bag(run, &"lab_case_3", Vector2i(0, 2)), "旁边再放一只包，换成大件也有地方")
		var a := Field._put(run, &"black_bean", Vector2i(0, 0))
		t.check(trade.why(box).begins_with("trade.case_layout"), "只有一种：摆法不对")
		Field._walk(run, 1)
		t.eq(int(trade.steps.get(TradeKits.CASE, 0)), 0, "摆法不对不数步")
		var b := Field._put(run, &"mint_bundle", Vector2i(1, 1))
		var need := int(TradeKits.CASE_TIERS[tier]["steps"])
		t.eq(trade.why(box), "field.walk", "还没走够")
		t.eq(Field._walk(run, need), need, "走 %d 步" % need)
		t.eq(trade.why(box), "", "能用了")
		var ids := trade.suggestions(TradeKits.CASE, a.def, int(TradeKits.CASE_TIERS[tier]["picks"]))
		t.eq(ids.size(), tier - 1, "候选 %d 种" % (tier - 1))
		var uniq := {}
		for id in ids:
			uniq[id] = true
			var d := run.items.get_def(id)
			t.check(d.rarity == a.def.rarity and id != a.def.id and Nursery.why_not_seed(run.meta, d) == "", "%s 同档、种得出" % id)
		t.eq(uniq.size(), ids.size(), "不放回")
		var back := K2._reload(run)
		back.meta = run.meta
		t.eq(TradeKitModule.of(back).suggestions(TradeKits.CASE, a.def, ids.size()), ids, "读档后候选不变")
		t.eq(TradeKitModule.of(back).steps, trade.steps, "步数不变")
		back.dispose()
		# 看结果 → 原样留着 → 再挑 → 确认
		var rows := trade.choices(box)
		t.check(rows.size() == 2 * (tier - 1), "两件各列各的（%s）" % [_labels(rows)])
		var fit := rows.filter(func(r: Dictionary) -> bool: return String(r["why"]) == "")
		(fit[0]["run"] as Callable).call()
		t.eq([a.def.id, b.def.id], [&"black_bean", &"mint_bundle"], "挑了还没换")
		var ask := trade.choices(box)
		t.eq(ask.size(), 2, "确认或原样留着：%s" % [_labels(ask)])
		(ask[1]["run"] as Callable).call()
		t.check(trade.choices(box).size() == rows.size() and int(trade.uses.get(TradeKits.CASE, 0)) == 0, "原样留着不扣次数")
		(fit[0]["run"] as Callable).call()
		(trade.choices(box)[0]["run"] as Callable).call()
		var changed := [a, b].filter(func(i: ItemInstance) -> bool: return TradeKits.touched(i))
		t.eq(changed.size(), 1, "换了一件")
		t.check(run.board.has_item((changed[0] as ItemInstance).uid), "还在背包里")
		t.eq(trade.why(box), "field.used", "一趟一次")
		run.board.remove(box.uid)
		t.check(Field._bag(run, StringName("seedling_case_%d" % tier), Vector2i(3, 0)) == null or trade._spent(trade.active(TradeKits.CASE)), "换一只同款不重发")
		_done(run)


static func run_shears(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		for mark in ([false, true] if tier > 2 else [false]):
			t.begin("KIT-03 · 接穗剪 档 %d %s" % [tier, "标记" if mark else "换种"])
			var got := _start(t, &"lab_case_2")
			if got.is_empty():
				return
			var f: GameFlow = got[0]
			var run: RunState = got[1]
			var trade := TradeKitModule.of(run)
			Field._bag(run, &"lab_case_3", Vector2i(0, 2))
			var cut := Field._put(run, StringName("graft_shears_%d" % tier), Vector2i(2, 0))
			var a := Field._put(run, &"black_bean", Vector2i(0, 0))
			t.check(cut != null and a != null, "摆上")
			t.eq(trade.why(cut), "trade.shears_layout", "要两种作物")
			var b := Field._put(run, &"mint_bundle", Vector2i(1, 0))
			var need := int(TradeKits.SHEARS_TIERS[tier]["steps"])
			t.eq(Field._walk(run, need), need, "走 %d 步" % need)
			t.eq(trade.why(cut), "", "能用了")
			t.eq(trade._offers(cut).size(), 2 if tier == 2 else 4, "每种一个换法，紫金多一个标记")
			if not mark:
				var o := {}
				for it: ItemInstance in [a, b]:
					var one := _offer(trade, cut, it.uid)
					if o.is_empty() and not TradeKitModule.spot_for(run.board, it, run.items.get_def(one["to"])).is_empty():
						o = one
				t.check(trade.pick(cut, o) and trade.confirm(cut), "换掉一件")
				t.eq(trade.why(cut), "field.used", "用过了，也不能再标记")
				t.check(not trade._free(run.board.get_item(int(o["uid"]))), "换过的不能再经别的器具")
				_done(run)
				continue
			t.check(trade.pick(cut, _offer(trade, cut, a.uid, true)) and trade.confirm(cut), "标记黑豆")
			t.check(trade._offers(cut).all(func(o: Dictionary) -> bool: return o["to"] == &""), "标过就不能换种")
			t.eq(trade.why(cut), "field.used" if tier == 3 else "", "紫一种、金两种")
			var spec := SpecialtyModule.new()
			spec._run = run
			run.record_source(a, "search")
			t.eq(Specialties.effect_of(&"growers").extra_of(spec, a), null, "采种人不算这件")
			if tier == 4:
				t.check(trade.pick(cut, _offer(trade, cut, b.uid, true)) and trade.confirm(cut), "再标薄荷")
				t.eq(trade.why(cut), "field.used", "两种标满")
			var back := K2._reload(run)
			t.check(TradeKits.grafted(back.board.get_item(a.uid)) and TradeKitModule.of(back).marked == trade.marked, "读档后标记还在")
			back.dispose()
			# 真带出来：仓库里还标着，种下少等一局
			run.force_extract()
			f.resume()
			f.meta.store_all()
			var held := Nursery._seed_sources(f.meta).filter(func(i: ItemInstance) -> bool: return TradeKits.grafted(i))
			t.eq(held.size(), 2 if tier == 4 else 1, "带回来的标着")
			f.meta.funds = 100
			t.eq(Nursery.sow(f.meta, 0, &"black_bean", f.items), "", "种下")
			var n := f.meta.nursery
			var unit := n.plants(0)[0]
			t.eq(n.left_of(unit.uid), int(Nursery.CROPS[&"black_bean"]["runs"]) - 1, "少等一局")
			var again := Nursery.from_dict(JSON.parse_string(JSON.stringify(n.to_dict())), f.items)
			t.check(bool(again.growth[unit.uid].get(TradeKits.GRAFTED, false)), "苗圃存读后还记着")
			t.check(not NurseryPerks._slow(n, unit.uid), "催熟不再叠")
			Support.cleanup(Field.PREFIX + TAG)


static func run_graft_rules(t: TestCase) -> void:
	t.begin("KIT-03 · 标记的下限、没带出来的不算")
	t.eq(int(Nursery._start(&"bitter_endive", true)["left"]), 1, "两局的变一局")
	t.eq(int(Nursery._start(&"wild_scallion", true)["left"]), 1, "最低 1 局")
	t.check(not Nursery._start(&"black_bean", false).has(TradeKits.GRAFTED), "没标的存档不变")
	var got := _start(t, &"lab_case_2")
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	Field._put(run, &"black_bean", Vector2i(0, 0)).state[TradeKits.GRAFTED] = true
	run.fail(&"time_out")
	f.resume()
	f.meta.store_all()
	t.check(not Nursery._seed_sources(f.meta).any(func(i: ItemInstance) -> bool: return TradeKits.grafted(i)), "没带出来：仓库里没有")
	Support.cleanup(Field.PREFIX + TAG)


## 打赢一场，返回那一份猎获
static func _hunt(run: RunState, type: StringName, beast: StringName) -> GridInventory:
	run.pending_loot = null
	var node := K2._beast(run, run.travel.current_id, beast)
	run.events.last_battle = {"type": String(type), "node": node.id, "content": node.content}
	var haul := GridInventory.new(Vector2i(6, 4))
	for id: StringName in [&"beast_hide", &"beast_fang"]:
		haul.try_add(ItemInstance.create(run.items.get_def(id)))
	run.events.loot_ready.emit(node, haul)
	return run.pending_loot


static func run_hunt(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		t.begin("KIT-03 · 分猎包 档 %d" % tier)
		var got := _start(t, StringName("share_pack_%d" % tier))
		if got.is_empty():
			return
		var run: RunState = got[1]
		var bag: ItemInstance = got[2]
		var trade := TradeKitModule.of(run)
		Field._put(run, &"beast_fang", Vector2i(0, 0))
		t.check(trade.hunt_offers(_hunt(run, &"battle", &"flame_wolf")).is_empty(), "没摆好：不能换")
		Field._put(run, &"beast_tail", Vector2i(2, 0))
		t.eq(trade.why(bag), "trade.hunt_ready", "摆好了")
		t.check(trade.hunt_offers(_hunt(run, &"elite", &"flame_wolf")).is_empty(), "精英不算")
		t.check(trade.hunt_offers(_hunt(run, &"battle", &"core_guardian")).is_empty(), "不是野兽不算")
		run.last_mechanic["hunt_stage2"] = 1
		t.check(trade.hunt_offers(_hunt(run, &"battle", &"flame_wolf")).is_empty(), "狩猎剥取过的不换")
		run.last_mechanic.erase("hunt_stage2")
		for round_ in int(TradeKits.HUNT_TIERS[tier]["uses"]):
			var haul := _hunt(run, &"battle", &"flame_wolf")
			var offers := trade.hunt_offers(haul)
			t.check(offers.size() >= 1 and offers.size() <= 2 * int(TradeKits.HUNT_TIERS[tier]["picks"]), "候选 %d" % offers.size())
			var back := K2._reload(run)
			t.eq(TradeKitModule.of(back).hunt_offers(back.pending_loot), offers, "读档后候选不变")
			back.dispose()
			var o: Dictionary = offers[0]
			var was := haul.item_count()
			var old := haul.get_item(int(o["uid"])).def
			t.check(trade.hunt_swap(haul, int(o["uid"]), o["to"]), "换了")
			var it := haul.get_item(int(o["uid"]))
			t.check(it.def.id == o["to"] and it.def.rarity == old.rarity and haul.item_count() == was, "同档、件数不变")
			var spec := SpecialtyModule.new()
			spec.install(run)
			spec.data = {"swap": {str(it.uid): ["antler"]}}
			t.check((preload("res://core/run/specialties/hunters.gd").new() as SpecialtyEffect).actions(spec, it).is_empty(), "追迹者不再换这一件")
			it.state.erase(TradeKits.TOUCHED)
			t.check(not (preload("res://core/run/specialties/hunters.gd").new() as SpecialtyEffect).actions(spec, it).is_empty(), "没换过的照旧能换")
			it.state[TradeKits.TOUCHED] = true
			t.check(TradeKits.touched(it) and trade.hunt_offers(haul).is_empty(), "同一份不再换")
		t.check(trade.hunt_offers(_hunt(run, &"battle", &"flame_wolf")).is_empty(), "次数用完")
		_done(run)


## 真打一场野兽，走到战利品屏按按钮
static func frame_hunt_screen(t: TestCase, root: Window) -> void:
	t.begin("KIT-03 · 战利品屏：先看能换什么，再确认，原样留着")
	var got := _start(t, &"share_pack_3")
	if got.is_empty():
		return
	var f: GameFlow = got[0]
	var run: RunState = got[1]
	Field._put(run, &"beast_fang", Vector2i(0, 0))
	Field._put(run, &"beast_tail", Vector2i(2, 0))
	run.player_baseline = CombatantBaseline.with_hp(100000)
	var haul := _hunt(run, &"battle", &"flame_wolf")
	var screen: Control = CS.new()
	screen.flow = f
	screen.font = UiPalette.cjk_font()
	screen.screen = GameFlow.Screen.LOOT
	root.add_child(screen)
	screen.open({"container": haul})
	t.check(screen.swap_row() != null and not screen.swap_row().visible, "还没翻开：先不问")
	screen.skip_reveal()
	screen._refresh()
	t.check(screen.swap_row().visible, "有「换一份兽材」")
	var before := haul.items().map(func(i: ItemInstance) -> StringName: return i.def.id)
	screen.ask_hunt_trade()
	t.check(screen._swap_box != null, "列出能换成什么")
	var offer: Dictionary = TradeKitModule.of(run).hunt_offers(haul)[0]
	screen.ask_hunt_trade(offer)
	t.check(screen._swap_box != null, "再问一次")
	screen.escape()
	t.eq(haul.items().map(func(i: ItemInstance) -> StringName: return i.def.id), before, "Esc = 原样留着")
	screen.ask_hunt_trade(offer)
	screen.hunt_trade(offer)
	t.eq(haul.get_item(int(offer["uid"])).def.id, offer["to"], "确认后换了")
	t.check(not screen.swap_row().visible, "换过就收起")
	screen.free()
	_done(run)


static func run_data(t: TestCase) -> void:
	t.begin("KIT-03 · 九件道具：说明留空，包进标准包池，悬停写规则")
	var c := TestSupport.load_content("free_mode")
	for kind in TradeKits.KINDS:
		for tier: int in [2, 3, 4]:
			var d := c.items.get_def(StringName("%s_%d" % [kind, tier]))
			t.check(d != null and d.rarity == tier and d.description == "", "%s_%d" % [kind, tier])
			var line := TradeKits.rule_line(d)
			t.check(line != "" and not line.contains("%"), line)
			t.check(ItemTooltip.describe(ItemInstance.create(d)).contains(TradeKits.rule_line(d).left(8)), "悬停有")

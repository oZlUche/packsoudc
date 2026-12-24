## MAP03-E：雷鸣山径的两则事件。半山神龛（供自然材料换本局雷抗 / 雷伤，或拿走供品耗时）、
## 雪檐岔口（绕路耗时，或直上让背包最上面一行随机一件掉到地上、还能捡回来）。登记到山径事件表由 MAP03-A 合入后再加
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")
const IDS: Array[StringName] = [&"event_ridge_shrine", &"event_ridge_cornice"]


static func _at(c: TestSupport.Content, eid: StringName) -> RunState:
	var f := E._run_with(c, eid)
	if f.is_empty():
		return null
	var s: RunState = f["run"]
	s.buff_defs = RunBuffs.load_all()     # 正式流程由 GameDirector 装上全部局内 buff 定义
	s.step_to(int(f["next"]))
	return s


static func _board(s: RunState, c: TestSupport.Content, layout: Array) -> Array[ItemInstance]:
	s.board.clear()
	Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	var out: Array[ItemInstance] = []
	for row in layout:
		var inst := Bags._put(s.board, c.items, row[0], row[1], row[2] if row.size() > 2 else 0)
		assert(s.board.has_item(inst.uid), "测试摆放失败：%s" % row[0])
		out.append(inst)
	return out


static func _detail(s: RunState) -> Array:
	var got: Array = []
	s.events.event_resolved.connect(func(_n: MapNode, _o: StringName, d: Dictionary): got.append(d))
	return got


static func run_content(t: TestCase) -> void:
	t.begin("MAP03-E · 两则事件、两个本局祝福、供品池都导进来了，中英文齐")
	var c := E._content()
	for eid in IDS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
	var cornice: EventDef = c.events.get(&"event_ridge_cornice")
	t.eq(cornice.options.size(), 2, "岔口只有两条路，没有不付代价的离开")
	t.check(cornice.options[0].requires.is_empty(), "绕路总能走")
	for bid in [&"ridge_shrine_ward", &"ridge_shrine_spark"]:
		var b: RunBuffDef = load("res://data/run_buffs/%s.tres" % bid)
		t.check(b != null and b.is_map() and b.duration_steps == 0, "%s 是整局的地图祝福" % bid)
		t.eq(b.rules.size(), 1, "%s 一条战斗规则" % bid)
		t.check(b.descriptions.has("en"), "%s 有英文说明" % bid)
	t.check(RewardPool.load_all().has(&"ridge_offerings"), "山径供品池在")


static func run_shrine_gate(t: TestCase) -> void:
	t.begin("MAP03-E · 神龛：没有自然材料时两个供奉选项灰掉并写明要什么；锁着的、非材料的自然物不算")
	var c := E._content()
	var s := _at(c, &"event_ridge_shrine")
	if s == null:
		t.check(false, "开得出事件")
		return
	_board(s, c, [[&"shortsword", Vector2i.ZERO]])
	for i in 2:
		var st := s.events.option_state(i)
		t.check(not bool(st["ok"]), "没有自然材料：选项 %d 灰" % i)
		t.check(String(st["why"]).contains(Glossary.tag_name(&"nature")) and String(st["why"]).contains(Glossary.tag_name(&"material")), "灰掉原因写出自然 + 素材")
	t.check(bool(s.events.option_state(2)["ok"]) and bool(s.events.option_state(3)["ok"]), "拿走供品、离开总能选")
	_board(s, c, [[&"arrows", Vector2i.ZERO]])
	t.check(not bool(s.events.option_state(0)["ok"]), "箭是自然但不是材料：不算")
	var antler := _board(s, c, [[&"antler", Vector2i.ZERO]])
	antler[0].set_locked(true)
	t.check(not bool(s.events.option_state(0)["ok"]), "锁着的鹿角不算")
	antler[0].set_locked(false)
	t.check(bool(s.events.option_state(0)["ok"]), "解锁后能供")


static func run_shrine_offer(t: TestCase) -> void:
	t.begin("MAP03-E · 神龛：供上最不值钱的那件自然材料，得整局的雷抗或雷伤，战斗规则跟着进战斗，读档还在")
	var c := E._content()
	for pick in [0, 1]:
		var s := _at(c, &"event_ridge_shrine")
		if s == null:
			t.check(false, "开得出事件")
			return
		var kept := _board(s, c, [[&"antler", Vector2i.ZERO], [&"thunder_plume", Vector2i(2, 0)], [&"salve", Vector2i(1, 2)]])
		var cheap := kept[0] if ItemValue.of(kept[0].def) <= ItemValue.of(kept[1].def) else kept[1]
		var dear := kept[1] if cheap == kept[0] else kept[0]
		t.check(String(s.events.option_params(pick).get("lose_name", "")).contains(Names.of(cheap.def)), "选项写出会供上的是%s" % Names.of(cheap.def))
		var got := _detail(s)
		var clock := s.travel.clock.total
		t.check(s.events.choose(pick), "供奉 %d" % pick)
		t.check(not s.board.has_item(cheap.uid) and not s.storage.has_item(cheap.uid), "供品没了")
		t.check(s.board.has_item(dear.uid) and s.board.has_item(kept[2].uid), "别的没动")
		t.eq(s.travel.clock.total, clock, "供奉不耗时")
		var bid: StringName = [&"ridge_shrine_ward", &"ridge_shrine_spark"][pick]
		t.check(BuffModule.of(s).has(bid), "得了 %s" % bid)
		t.eq((got[0] as Dictionary).get("items_lost", []), [Names.of(cheap.def)], "结果页写失去了它")
		var rules := RunBuffs.combat_rules(s.active_buff_defs())
		var hit := false
		for r in rules:
			var trig := r.trigger as OnBeforeDamage
			if trig != null and trig.damage_type == &"lightning" and r.effects.size() == 1 and r.effects[0] is ModifyDamage:
				var pct := (r.effects[0] as ModifyDamage).percent
				hit = (pick == 0 and trig.direction == DamageTrigger.Direction.TAKEN and pct < 0) or (pick == 1 and trig.direction == DamageTrigger.Direction.DEALT and pct > 0)
		t.check(hit, "进战斗的规则：%s" % ["受到雷电伤害减", "造成雷电伤害加"][pick])
		var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
		t.check(BuffModule.of(back).has(bid), "读档后祝福还在")
		back.dispose()
		t.check(not s.events.choose(pick), "选过了不能再供")


static func run_shrine_take(t: TestCase) -> void:
	t.begin("MAP03-E · 神龛：拿走供品耗 2 个行动点，给冻结的两件自然材料，落在地上")
	var c := E._content()
	var s := _at(c, &"event_ridge_shrine")
	if s == null:
		t.check(false, "开得出事件")
		return
	var def: EventDef = c.events[&"event_ridge_shrine"]
	var n := s.events.pending_node()
	var want := EventRewards.frozen(n, &"ridge_offerings")
	t.eq(want.size(), 2, "挂起时冻结两件")
	var got := _detail(s)
	var clock := s.travel.clock.total
	var on_ground := s.storage.items().size()
	t.check(s.events.choose(2), "拿走")
	t.eq(s.travel.clock.total, clock + int((def.options[2].outcomes[0] as PassTime).actions), "耗了定义里的 2")
	t.eq(int((def.options[2].outcomes[0] as PassTime).actions), 2, "定义写的是 2")
	t.eq((got[0] as Dictionary).get("items", []), want.map(func(id: StringName) -> String: return String(id)), "给的是冻结的那两件")
	var gift: ItemDef = c.items.get_def(want[0]) if not want.is_empty() else null
	t.check(gift != null and gift.has_tag(&"nature") and gift.has_tag(&"material"), "是自然材料")
	t.eq(s.storage.items().size(), on_ground + 2, "落在地上")


static func run_cornice_safe(t: TestCase) -> void:
	t.begin("MAP03-E · 岔口：绕稳路不花倒计时，背包一件不动")
	var c := E._content()
	var s := _at(c, &"event_ridge_cornice")
	if s == null:
		t.check(false, "开得出事件")
		return
	var items := _board(s, c, [[&"shortsword", Vector2i.ZERO], [&"salve", Vector2i(2, 0)]])
	var clock := s.travel.clock.total
	t.check(s.events.choose(0), "绕路")
	t.eq(s.travel.clock.total, clock, "不耗时")
	t.check(s.board.has_item(items[0].uid) and s.board.has_item(items[1].uid), "一件不少")


static func run_cornice_climb(t: TestCase) -> void:
	t.begin("MAP03-E · 岔口：直上不耗时、+35；只掉最上面一行的一件（跨行的也算），掉在地上、能捡回来；包不掉；同种子同一件")
	var c := E._content()
	var seen := {}
	for k in 12:
		var s := _at(c, &"event_ridge_cornice")
		if s == null:
			t.check(false, "开得出事件")
			return
		s.events.pending_node().content_seed = 1000 + k     # 事件的随机按点的种子定
		# 第 0 行：伤药、短剑（竖着跨三行）；鹿角从第 1 行起
		var items := _board(s, c, [[&"salve", Vector2i(1, 0)], [&"shortsword", Vector2i(0, 0)], [&"antler", Vector2i(1, 1)]])
		var top := [items[0].uid, items[1].uid]
		var bag_uid := -1
		for inst in s.board.items():
			if inst.def.is_bag:
				bag_uid = inst.uid
		var got := _detail(s)
		var clock := s.travel.clock.total
		var gold: int = s.wallet.balance
		var before := s.board.items().size() + s.storage.items().size()
		t.check(s.events.choose(1), "直上")
		t.eq(s.travel.clock.total, clock, "不耗时")
		t.eq(s.wallet.balance, gold + 35, "+35")
		var gone: Array = []
		for uid in top:
			if not s.board.has_item(uid):
				gone.append(uid)
		t.eq(gone.size(), 1, "最上面一行掉了一件")
		t.check(s.board.has_item(items[2].uid), "下面的鹿角不动")
		t.check(s.board.has_item(bag_uid), "包不掉")
		if gone.size() != 1:
			continue
		var fell: ItemInstance = s.storage.get_item(gone[0])
		t.check(fell != null, "掉在地上，同一件")
		t.eq(s.board.items().size() + s.storage.items().size(), before, "总件数不变，没丢")
		t.eq((got[0] as Dictionary).get("items_dropped", []), [Names.of(fell.def)] if fell != null else [], "结果页写掉在地上")
		t.check(not (got[0] as Dictionary).has("items_lost"), "不算失去")
		seen[gone[0] == items[0].uid] = true
		t.check(InventoryService.transfer_auto(s.storage, gone[0], s.board), "能捡回背包")
		t.check(s.board.has_item(gone[0]), "捡回来了")
	t.eq(seen.size(), 2, "十二个种子里两件都掉过（是随机挑）")


static func run_cornice_empty(t: TestCase) -> void:
	t.begin("MAP03-E · 岔口：棋盘上只有包时直上灰掉并写原因；绕路照样能走")
	var c := E._content()
	var s := _at(c, &"event_ridge_cornice")
	if s == null:
		t.check(false, "开得出事件")
		return
	_board(s, c, [])
	var st := s.events.option_state(1)
	t.check(not bool(st["ok"]), "直上灰")
	t.check(String(st["why"]) != "", "有原因")
	t.check(bool(s.events.option_state(0)["ok"]), "绕路能走")


static func run_same_seed(t: TestCase) -> void:
	t.begin("MAP03-E · 岔口：同一种子掉同一件")
	var c := E._content()
	var picks: Array = []
	for k in 2:
		var s := _at(c, &"event_ridge_cornice")
		s.events.pending_node().content_seed = 77
		var items := _board(s, c, [[&"salve", Vector2i(1, 0)], [&"shortsword", Vector2i(0, 0)]])
		s.events.choose(1)
		picks.append(0 if not s.board.has_item(items[0].uid) else 1)
	t.eq(picks[0], picks[1], "两次掉的是同一个位置的那件")


static func run_distribution(t: TestCase) -> void:
	t.begin("MAP03-E · 只登记在雷鸣山径：山径 40 张图两则都出过、每图最多一处；废墟、沙漏一处没有")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	for pair in [["thunder_ridge", true], ["free_mode", false], ["clockwork_hourglass", false]]:
		var c := E._content(pair[0])
		var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
		t.eq(int(r["failed"]), 0, "%s 40 张图都开得出" % pair[0])
		for eid in IDS:
			t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
			var seen := (r["events"] as Dictionary).has(String(eid))
			t.eq(seen, pair[1], "%s %s %s" % [pair[0], "出过" if pair[1] else "不出", eid])
			if seen:
				t.check(int(r["events"][String(eid)]["max"]) <= 1, "%s 一张图最多一处" % eid)

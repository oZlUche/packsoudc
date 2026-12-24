## MAP04-E：沉根矿井的三则事件（设计 docs/plans/2026-12-23-map-04-sunken-mine.md「三则事件」）。
## 过磅房（铁矿石换 45 金 / 体力换 25 金）、塌巷道（体力换根银矿 / 倒计时换木材料）、菌廊（倒计时换夜光菌盖 / 菌丝绳）；
## 缺矿石、体力置灰写原因；读档结果不变；只在矿井出现，每图最多一次
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const IDS: Array[StringName] = [&"event_mine_scale", &"event_mine_collapse", &"event_mine_gallery"]


static func _at(c: TestSupport.Content, eid: StringName) -> RunState:
	var f := E._run_with(c, eid)
	if f.is_empty():
		return null
	var s: RunState = f["run"]
	s.step_to(int(f["next"]))
	return s


static func _out(def: EventDef, opt: int, kind: Variant) -> EventOutcome:
	for o in (def.options[opt] as EventOption).outcomes:
		if is_instance_of(o, kind):
			return o
	return null


static func _label(s: RunState, i: int, lang: String = "") -> String:
	var node := s.events.pending_node()
	var opt := s.events.pending_event().options[i] as EventOption
	var octx := TextTemplate.option_context(TextTemplate.context_for(s, node, {}), opt, node)
	octx.merge(s.events.option_params(i), true)
	return TextTemplate.plain(opt.label_for(lang), octx)


static func run_content(t: TestCase) -> void:
	t.begin("MAP04-E · 事件导进来了，中英文齐，有不带条件的离开；每图上限 1；只登记在矿井")
	var c := E._content("sunken_mine")
	var table: Dictionary = c.chapter.chapter_events.get("event", {})
	for eid in IDS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		t.eq(def.options.size(), 3, "%s 三个选项" % eid)
		t.check((def.options[2] as EventOption).requires.is_empty() and (def.options[2] as EventOption).outcomes.is_empty(), "%s 第三项什么都不花也不给" % eid)
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
		t.check(table.has(String(eid)), "%s 在矿井事件表" % eid)
		t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
		for other in ["clockwork_hourglass", "free_mode"]:
			var oc := E._content(other)
			t.check(not (oc.chapter.chapter_events.get("event", {}) as Dictionary).has(String(eid)), "%s 不在 %s" % [eid, other])


static func run_distribution(t: TestCase) -> void:
	t.begin("MAP04-E · 矿井 40 张图：每则都出过、每图最多一处；废墟 40 张图一处没有")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	for pair in [["sunken_mine", true], ["free_mode", false]]:
		var c := E._content(pair[0])
		var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
		t.eq(int(r["failed"]), 0, "%s 40 张图都开得出" % pair[0])
		for eid in IDS:
			var seen := (r["events"] as Dictionary).has(String(eid))
			t.eq(seen, pair[1], "%s %s %s" % [pair[0], "出过" if pair[1] else "不出", eid])
			if seen:
				t.check(int(r["events"][String(eid)]["max"]) <= 1, "%s 一张图最多一处" % eid)


static func run_scale(t: TestCase) -> void:
	t.begin("MAP04-E · 过磅房：交一块铁矿石 +45；直接拿钱体力 −1 +25（写明地板塌了）；没矿石 / 体力只剩 1 置灰写原因；离开什么都不动")
	var c := E._content("sunken_mine")
	var def: EventDef = c.events[&"event_mine_scale"]
	t.eq(int((_out(def, 0, ChangeMoney) as ChangeMoney).amount), 45, "定义 +45")
	t.eq(int((_out(def, 1, ChangeMoney) as ChangeMoney).amount), 25, "定义 +25")
	var s: RunState = _at(c, &"event_mine_scale")
	if s == null:
		t.check(false, "开得出事件")
		return
	for lang in ["", "en"]:
		t.check(_label(s, 0, lang).contains("45") and _label(s, 1, lang).contains("25") and _label(s, 1, lang).contains("1"), "选项写出得失（%s）：%s / %s" % [lang, _label(s, 0, lang), _label(s, 1, lang)])
	t.check(_label(s, 1).contains("地板塌了"), "写明代价来源")
	var st: Dictionary = s.events.option_state(0)
	t.check(not bool(st["ok"]), "没矿石：灰")
	t.check(String(st["why"]).contains(Names.of(c.items.get_def(&"iron_ore"))), "原因写出铁矿石")
	var ores: Array[ItemInstance] = E._give(s, c, &"iron_ore", 2)
	ores[0].set_locked(true)
	t.check(bool(s.events.option_state(0)["ok"]), "有一块没锁的：能交")
	var gold: int = s.wallet.balance
	var v: int = s.vitality.current
	t.check(s.events.choose(0), "交矿石")
	t.eq(s.wallet.balance, gold + 45, "+45")
	t.eq(s.vitality.current, v, "体力不动")
	t.check(not s.storage.has_item(ores[1].uid) and not s.board.has_item(ores[1].uid), "交出没锁的那块")
	t.check(s.storage.has_item(ores[0].uid), "锁着的那块还在")
	s.dispose()
	var s2: RunState = _at(c, &"event_mine_scale")
	var g2: int = s2.wallet.balance
	var v2: int = s2.vitality.current
	t.check(s2.events.choose(1), "直接拿钱")
	t.eq(s2.wallet.balance, g2 + 25, "+25")
	t.eq(s2.vitality.current, v2 - 1, "体力 −1")
	s2.dispose()
	var s3: RunState = _at(c, &"event_mine_scale")
	s3.vitality.spend(s3.vitality.current - 1, &"test")
	var st3: Dictionary = s3.events.option_state(1)
	t.check(not bool(st3["ok"]) and String(st3["why"]) != "", "体力 1：直接拿钱灰掉并写原因")
	var g3: int = s3.wallet.balance
	var ground: int = s3.storage.items().size()
	t.check(s3.events.choose(2), "离开")
	t.eq(s3.wallet.balance, g3, "离开不给钱")
	t.eq(s3.storage.items().size(), ground, "离开不给东西")
	s3.dispose()


static func run_reload(t: TestCase) -> void:
	t.begin("MAP04-E · 读档：挂着的过磅房读档后还是同一则，选同一项结果一样")
	var c := E._content("sunken_mine")
	var s: RunState = _at(c, &"event_mine_scale")
	if s == null:
		t.check(false, "开得出事件")
		return
	var saved: Dictionary = s.to_dict()
	var g: int = s.wallet.balance
	s.events.choose(1)
	var back: RunState = RunState.from_dict(saved, c.chapter, c.items, c.enemies, c.sets)
	back.event_defs = c.events.duplicate()
	t.check(back.events.pending_event() != null and back.events.pending_event().id == &"event_mine_scale", "读档后还挂着过磅房")
	if back.events.pending_event() != null:
		t.check(back.events.choose(1), "再选直接拿钱")
		t.eq(back.wallet.balance - g, s.wallet.balance - g, "钱一样")
		t.eq(back.vitality.current, s.vitality.current, "体力一样")
	back.dispose()
	s.dispose()


static func _ground(s: RunState) -> Array:
	var out: Array = []
	for inst in s.storage.items():
		out.append(String((inst as ItemInstance).def.id))
	out.sort()
	return out


## 选第 [param i] 项，查体力、倒计时、落地的东西
static func _try(t: TestCase, c: TestSupport.Content, eid: StringName, i: int, vit: int, actions: int, items: Dictionary, pool_count: int = 0) -> void:
	var s: RunState = _at(c, eid)
	if s == null:
		t.check(false, "开得出 %s" % eid)
		return
	var v: int = s.vitality.current
	var clock: int = s.travel.clock.total
	var gold: int = s.wallet.balance
	var before: Array = _ground(s)
	t.check(s.events.choose(i), "%s 选 %d" % [eid, i + 1])
	t.eq(s.vitality.current, v - vit, "%s[%d] 体力 −%d" % [eid, i + 1, vit])
	t.eq(s.travel.clock.total, clock + actions, "%s[%d] 倒计时 −%d" % [eid, i + 1, actions])
	t.eq(s.wallet.balance, gold, "%s[%d] 钱不动" % [eid, i + 1])
	var after: Array = _ground(s)
	var want := 0
	for id in items:
		var n := 0
		for x in after:
			if x == String(id):
				n += 1
		var m := 0
		for x in before:
			if x == String(id):
				m += 1
		t.eq(n - m, int(items[id]), "%s[%d] 落地 %s ×%d" % [eid, i + 1, id, items[id]])
		want += int(items[id])
	t.eq(after.size() - before.size(), want + pool_count, "%s[%d] 落地一共 %d 件" % [eid, i + 1, want + pool_count])
	s.dispose()


static func run_collapse(t: TestCase) -> void:
	t.begin("MAP04-E · 塌巷道：爬进去挖体力 −1、根银矿 ×1；拆支柱倒计时 −2、木材料 ×2；体力 1 时挖灰掉写原因；不进去什么都不动")
	var c := E._content("sunken_mine")
	_try(t, c, &"event_mine_collapse", 0, 1, 0, {&"rootsilver_ore": 1})
	_try(t, c, &"event_mine_collapse", 1, 0, 2, {}, 2)
	_try(t, c, &"event_mine_collapse", 2, 0, 0, {})
	var s: RunState = _at(c, &"event_mine_collapse")
	var wood := EventRewards.frozen(s.events.pending_node(), &"worked_wood")
	t.eq(wood.size(), 2, "木材料冻结两件")
	for w in wood:
		t.check(c.items.get_def(w) != null, "木材料 %s 是有效道具" % w)
	for lang in ["", "en"]:
		t.check(_label(s, 1, lang).contains("2"), "拆：写出倒计时 2 和 ×2（%s）：%s" % [lang, _label(s, 1, lang)])
		t.check(not _label(s, 0, lang).contains("{") and not _label(s, 1, lang).contains("{"), "没有剩下占位符（%s）" % lang)
	t.check(_label(s, 0).contains(Names.of(c.items.get_def(&"rootsilver_ore"))), "挖：写出根银矿：%s" % _label(s, 0))
	s.vitality.spend(s.vitality.current - 1, &"test")
	var st: Dictionary = s.events.option_state(0)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "体力 1：挖灰掉并写原因")
	t.check(bool(s.events.option_state(1)["ok"]), "拆支柱能选")
	s.dispose()


static func run_gallery(t: TestCase) -> void:
	t.begin("MAP04-E · 菌廊：摘倒计时 −1、夜光菌盖和菌丝绳各 ×4；割倒计时 −2、菌丝绳 ×8；屏气走过什么都不动；选项写出得失")
	var c := E._content("sunken_mine")
	_try(t, c, &"event_mine_gallery", 0, 0, 1, {&"glowcap": 4, &"mycelium_cord": 4})
	_try(t, c, &"event_mine_gallery", 1, 0, 2, {&"mycelium_cord": 8})
	_try(t, c, &"event_mine_gallery", 2, 0, 0, {})
	var s: RunState = _at(c, &"event_mine_gallery")
	for lang in ["", "en"]:
		for i in 2:
			var text := _label(s, i, lang)
			t.check(not text.contains("{") and text.contains(["4", "8"][i]), "菌廊[%d]（%s）：%s" % [i + 1, lang, text])
	t.check(_label(s, 1).contains("−2"), "割写出倒计时 2")
	for i in 3:
		t.check(bool(s.events.option_state(i)["ok"]), "三项都能选")
	s.dispose()

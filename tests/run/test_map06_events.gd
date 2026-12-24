## MAP06-F：缠根林海的三则事件（docs/plans/2026-12-23-map-06-tangled-wood.md「三则事件」）。
## 每个选项各点一遍；缺布料、体力、时间置灰写原因；一半对一半；读档结果不变；只在林海出现，每图最多一次
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const EM := preload("res://tests/run/test_event_more_01.gd")
const CH := "tangled_wood"
const IDS: Array[StringName] = [&"event_wood_post", &"event_wood_ribbons", &"event_wood_ring"]
const SUBS: Array[StringName] = [&"event_wood_ring_gift", &"event_wood_ring_wake"]


static func run_content(t: TestCase) -> void:
	t.begin("MAP06-F · 中英文齐、没有剩下的占位符；第三项不花也不给；每图上限 1；只登记在林海")
	var c := E._content(CH)
	var table: Dictionary = c.chapter.chapter_events.get("event", {})
	for eid in IDS + SUBS:
		var def: EventDef = c.events.get(eid, null)
		t.check(def != null, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		t.eq(table.has(String(eid)), IDS.has(eid), "%s 在不在事件表" % eid)
		var s: RunState = M4._at(c, eid)
		for i in def.options.size():
			t.check((def.options[i] as EventOption).labels.has("en"), "%s[%d] 有英文" % [eid, i])
			for lang in ["", "en"]:
				t.check(not M4._label(s, i, lang).contains("{"), "没有占位符：%s" % M4._label(s, i, lang))
		s.dispose()
	for eid in IDS:
		var options := (c.events[eid] as EventDef).options
		var last := options[options.size() - 1] as EventOption     # 角色专属的那一项插在它前面（EVENT-ROLE-01）
		t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 最后一项什么都不花也不给" % eid)
		t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
		M4._try(t, c, eid, options.size() - 1, 0, 0, {})
		for other in ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford"]:
			t.check(not (E._content(other).chapter.chapter_events.get("event", {}) as Dictionary).has(String(eid)), "%s 不在 %s" % [eid, other])


static func run_distribution(t: TestCase) -> void:
	t.begin("MAP06-F · 林海 40 张图：每则都出过、每图最多一处")
	var seeds: Array = []
	for i in 40:
		seeds.append(i + 1)
	var c := E._content(CH)
	var r := EventDistribution.survey(c.chapter, c.items, c.enemies, seeds)
	t.eq(int(r["failed"]), 0, "40 张图都开得出")
	for eid in IDS:
		t.check((r["events"] as Dictionary).has(String(eid)), "出过 %s" % eid)
		t.check(int((r["events"] as Dictionary).get(String(eid), {"max": 99})["max"]) <= 1, "%s 一张图最多一处" % eid)


static func run_options(t: TestCase) -> void:
	t.begin("MAP06-F · 每个选项走一遍：写的和实得一致")
	var c := E._content(CH)
	EM._pick(t, c, &"event_wood_post", 0, 0, 1, 1, {&"ration": 5}, ["1", "体力 +1", "×5"])
	EM._pick(t, c, &"event_wood_post", 1, 60, -1, 0, {&"rope_coil": 1}, ["1", "60"])
	EM._pick(t, c, &"event_wood_ribbons", 1, 0, 0, 2, {&"linen_bolt": 7}, ["2", "7"])
	EM._pick(t, c, &"event_wood_ring", 1, 0, 0, 0, {&"glowcap": 1}, ["1"])
	M4._try(t, c, &"event_wood_ring_gift", 0, 0, 0, {}, 1)
	t.eq((M4._out(c.events[&"event_wood_ring_gift"], 0, GiveRandomItem) as GiveRandomItem).rarity_floor, 2, "保底稀有")
	EM._fights(t, c, &"event_wood_ring_wake", 0)
	var roll := M4._out(c.events[&"event_wood_ring"], 0, NextEventRandom) as NextEventRandom
	t.eq(roll.events.values().map(func(x: Variant) -> int: return int(x)), [1, 1], "两种结果各占一半")
	var s: RunState = M4._at(c, &"event_wood_ring")
	t.check(M4._label(s, 0).contains("一半得一件稀有以上，一半立刻开打"), "写明一半对一半")
	var clock: int = s.travel.clock.total
	t.check(s.events.choose(0), "走进去")
	t.eq(s.travel.clock.total - clock, 1, "倒计时 −1")
	t.check(SUBS.has(s.events.pending_event().id), "接上两种结果之一")
	s.dispose()


static func run_ribbon(t: TestCase) -> void:
	t.begin("MAP06-F · 系布条：没有布料灰、体力满灰；交最不值钱的布料，体力 +1")
	var c := E._content(CH)
	var s: RunState = M4._at(c, &"event_wood_ribbons")
	for box in [s.storage, s.board]:
		for inst in box.items().duplicate():
			if (inst as ItemInstance).def.has_tag(&"cloth") and (inst as ItemInstance).def.has_tag(&"material"):
				box.remove((inst as ItemInstance).uid)
	s.vitality.spend(1, &"test")
	EM._grey(t, s, 0, "没有布料")
	var silk: Array[ItemInstance] = E._give(s, c, &"silk_bolt", 1)
	var linen: Array[ItemInstance] = E._give(s, c, &"linen_bolt", 1)
	s.vitality.restore(1, &"test")
	EM._grey(t, s, 0, "体力满")
	s.vitality.spend(1, &"test")
	t.check(bool(s.events.option_state(0)["ok"]), "有布料、体力不满：能系")
	t.check(M4._label(s, 0).contains(Names.of(linen[0].def)), "写着交哪件：%s" % M4._label(s, 0))
	var v: int = s.vitality.current
	t.check(s.events.choose(0), "系上")
	t.check(not s.storage.has_item(linen[0].uid) and s.storage.has_item(silk[0].uid), "交的是便宜的那件")
	t.eq(s.vitality.current, v + 1, "体力 +1")
	s.dispose()


static func run_locked(t: TestCase) -> void:
	t.begin("MAP06-F · 体力 1 不能掏树洞；倒计时花完会归零的选项置灰，多一点就能选")
	var c := E._content(CH)
	var low: RunState = M4._at(c, &"event_wood_post")
	low.vitality.spend(low.vitality.current - 1, &"test")
	EM._grey(t, low, 1, "体力 1")
	low.dispose()
	for row in [[&"event_wood_post", 0, 1], [&"event_wood_ribbons", 1, 2], [&"event_wood_ring", 0, 1]]:
		var s: RunState = M4._at(c, row[0])
		var cd := CountdownModule.of(s)
		t.check(cd != null and cd.has_countdown(), "这张图有倒计时")
		s.travel.clock.total += cd.left() - int(row[2])
		t.eq(cd.left(), int(row[2]), "只剩 %d" % row[2])
		if row[0] == &"event_wood_ring":
			t.check(bool(s.events.option_state(1)["ok"]), "贴着边摘不花倒计时，剩 1 也能选")
		EM._grey(t, s, row[1], "%s[%d] 时间不够" % [row[0], int(row[1]) + 1])
		s.travel.clock.total -= 1
		t.check(bool(s.events.option_state(row[1])["ok"]), "%s[%d] 多一点就能选" % [row[0], int(row[1]) + 1])
		t.check(s.events.choose(row[1]), "选得下去")
		t.eq([cd.left(), s.phase], [1, RunState.Phase.ON_MAP], "剩 1，还在图上")
		s.dispose()


static func run_reload(t: TestCase) -> void:
	t.begin("MAP06-F · 读档：停在选项上、停在蘑菇圈的后续上都原样；重掷不出别的结果")
	var c := E._content(CH)
	var s: RunState = M4._at(c, &"event_wood_ring")
	var saved: Dictionary = s.to_dict()
	s.events.choose(0)
	var next: StringName = s.events.pending_event().id
	var back: RunState = EM._reload(c, saved)
	t.eq(back.events.pending_event().id, &"event_wood_ring", "还停在蘑菇圈")
	back.events.choose(0)
	t.eq(back.events.pending_event().id, next, "同一种结果")
	var mid: RunState = EM._reload(c, s.to_dict())
	t.eq(mid.events.pending_event().id, next, "停在后续上读档：还是它")
	back.dispose()
	mid.dispose()
	s.dispose()
	var g: RunState = M4._at(c, &"event_wood_ring_gift")
	var g2: RunState = EM._reload(c, g.to_dict())
	g.events.choose(0)
	g2.events.choose(0)
	t.eq(M4._ground(g2), M4._ground(g), "挖出来的是同一件")
	g.dispose()
	g2.dispose()

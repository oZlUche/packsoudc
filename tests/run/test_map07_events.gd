## MAP07-F：搁浅船骸的三则事件（设计 docs/plans/2026-12-23-map-07-stranded-hulk.md「三则事件」）。
## 餐桌（倒计时换船钉 / 体力换布和钱）、日志（倒计时换钱 / 打一场，打赢另得一件稀有以上的）、吊床（倒计时换体力 / 一卷麻绳）；
## 每则都能不付代价离开；只在船骸出现，每图最多一次
extends RefCounted

const E := preload("res://tests/run/test_events_303.gd")
const M4 := preload("res://tests/run/test_map04_events.gd")
const HULK := "stranded_hulk"
const TABLES := &"event_hulk_tables"
const LOG := &"event_hulk_log"
const BUNK := &"event_hulk_bunk"
const IDS: Array[StringName] = [TABLES, LOG, BUNK]
const PREFIX := "user://test_map07_events"


static func run_content(t: TestCase) -> void:
	t.begin("MAP07-F · 中英文齐，第三项没有条件也没有得失；每图上限 1；只登记在船骸")
	var c := E._content(HULK)
	for eid in IDS:
		var def: EventDef = c.events.get(eid, null)
		t.not_null(def, "%s 在" % eid)
		if def == null:
			continue
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 中英文标题正文" % eid)
		for opt: EventOption in def.options:
			t.check(opt.labels.has("en"), "%s「%s」有英文" % [eid, opt.label])
			for o in opt.outcomes:
				if o is Say:
					t.check((o as Say).texts.has("en"), "%s「%s」的回应有英文" % [eid, opt.label])
		var last := def.options[2] as EventOption
		t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 第三项什么都不花也不给" % eid)
		t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
	for id: StringName in [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood", &"stranded_hulk"]:
		var table: Dictionary = (load("res://data/chapters/%s.tres" % id) as ChapterDef).chapter_events.get("event", {})
		for eid in IDS:
			t.eq(table.has(String(eid)), String(id) == HULK, "%s 在不在 %s" % [eid, id])


static func run_distribution(t: TestCase) -> void:
	t.begin("MAP07-F · 船骸 40 张图：每则都出过、每图最多一处")
	var c := E._content(HULK)
	var r := EventDistribution.survey(c.chapter, c.items, c.enemies, range(1, 41))
	t.eq(int(r["failed"]), 0, "40 张图都开得出")
	for eid in IDS:
		t.check((r["events"] as Dictionary).has(String(eid)), "出过 %s" % eid)
		t.check(int((r["events"] as Dictionary).get(String(eid), {"max": 99})["max"]) <= 1, "%s 一张图最多一处" % eid)


## 选第 [param i] 项，返回 [体力, 倒计时, 钱] 的变化和新落地的东西
static func _pick(t: TestCase, eid: StringName, i: int, hurt: int = 0) -> Array:
	var s: RunState = M4._at(E._content(HULK), eid)
	if hurt > 0:
		s.vitality.spend(hurt, &"test")
	for lang in ["", "en"]:
		t.check(not M4._label(s, i, lang).contains("{"), "没有剩下占位符：%s" % M4._label(s, i, lang))
	var was := [s.vitality.current, s.travel.clock.total, s.wallet.balance]
	var ground := M4._ground(s)
	t.check(s.events.choose(i), "%s 选 %d" % [eid, i + 1])
	var got := M4._ground(s)
	for id in ground:
		got.erase(id)
	got.sort()
	var out := [s.vitality.current - was[0], s.travel.clock.total - was[1], s.wallet.balance - was[2], got]
	s.dispose()
	return out


static func run_options(t: TestCase) -> void:
	t.begin("MAP07-F · 每个选项：体力、倒计时、钱、落地的东西")
	t.eq(_pick(t, TABLES, 0), [0, 1, 0, ["ship_nail", "ship_nail", "ship_nail", "ship_nail", "ship_nail", "smoked_fish", "smoked_fish", "smoked_fish", "smoked_fish", "smoked_fish"]], "起钉子")
	t.eq(_pick(t, TABLES, 1), [-1, 0, 55, ["linen_bolt"]], "掀桌布")
	t.eq(_pick(t, TABLES, 2), [0, 0, 0, []], "扶椅子")
	t.eq(_pick(t, LOG, 0), [0, 2, 45, []], "写上已到港")
	t.eq(_pick(t, LOG, 2), [0, 0, 0, []], "合上")
	t.eq(_pick(t, BUNK, 0, 1), [1, 2, 0, []], "躺一会儿")
	t.eq(_pick(t, BUNK, 1), [0, 0, 0, ["rope_coil"]], "割一张")
	t.eq(_pick(t, BUNK, 2), [0, 0, 0, []], "走开")
	var s: RunState = M4._at(E._content(HULK), BUNK)
	t.check(not s.events.option_state(0)["ok"] and s.events.option_state(0)["why"] != "", "体力满：躺灰掉，写原因")
	s.dispose()
	s = M4._at(E._content(HULK), TABLES)
	s.vitality.spend(s.vitality.current - 1, &"test")
	t.check(not s.events.option_state(1)["ok"] and s.events.option_state(1)["why"] != "", "体力 1：掀灰掉，写原因")
	s.dispose()


static func run_chart(t: TestCase) -> void:
	t.begin("MAP07-F · 撕海图：打船骸敌池里的对手，打赢多一件稀有以上的，别的战利品不动；读档不变；打输没有")
	var f := NodeTrial.new_flow(PREFIX)
	var pool: Array = f.enemies.pool(StringName(HULK)).entries.map(func(x: Variant) -> StringName: return x.enemy)
	var prizes := {}
	for n in 12:
		t.eq(NodeTrial.enter(f, {"kind": "event", "id": String(LOG), "chapter": HULK, "seed": n + 1}), "", "进得去")
		f.choose_event(1)
		f.resume()
		var e := f.run.events
		var node := f.run.current_node()
		var content: Dictionary = e.pending_battle["content"]
		t.check(pool.has(StringName(String(content["enemy"]))), "对手 %s 在船骸敌池" % content["enemy"])
		var bare := content.duplicate(true)
		bare.erase(NodeEvents.PRIZE_KEY)
		var with := e.won_rolled(node, &"battle", content)
		var without := e.won_rolled(node, &"battle", bare)
		var extra: Array = (with["treasure"] as Array).duplicate()
		for id in without["treasure"]:
			extra.erase(id)
		t.eq([with["dropped"], extra.size()], [without["dropped"], 1], "只多一件")
		t.check(f.items.get_def(extra[0]).rarity >= 2, "%s 稀有以上" % extra[0])
		prizes[extra[0]] = true
	t.check(prizes.size() > 3, "不是固定那一件（%d 种）" % prizes.size())

	for win in [true, false]:
		NodeTrial.enter(f, {"kind": "event", "id": String(LOG), "chapter": HULK})
		f.choose_event(1)
		f.resume()
		var chapter := f.chapter_of(StringName(HULK))
		var back := RunState.from_dict(JSON.parse_string(JSON.stringify(f.run.to_dict())), chapter, f.items, f.enemies, f.sets)
		t.eq(int((back.events.pending_battle["content"] as Dictionary).get(NodeEvents.PRIZE_KEY, -1)), 2, "战前读档：还记得要多给一件")
		back.dispose()
		var prize := f.run.events._event_prize(f.run.current_node(), f.run.events.pending_battle["content"])
		f.run.player_baseline = CombatantBaseline.with_hp(100000.0 if win else 1.0)
		var rows := NodeTrial.play(f)
		var loot := rows.filter(func(r: Dictionary) -> bool: return r["screen"] == "战利品")
		t.eq(loot.size(), int(win), "打赢才有战利品" if win else "打输什么都没有")
		if win and not loot.is_empty():
			t.check(str(loot[0]["items"]).contains(String(prize)), "战利品里有 %s" % prize)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_held(t: TestCase) -> void:
	t.begin("MAP07-F · 选完被猎手打断，回来接着打，另给的一件还在")
	var s: RunState = M4._at(E._content(HULK), LOG)
	var node := s.events.pending_node()
	var ctx := s.events._event_ctx(node)
	(M4._out(s.events.pending_event(), 1, StartBattle) as StartBattle).apply(ctx)
	var held: Dictionary = JSON.parse_string(JSON.stringify(s.events._hold_of(node, &"event", ctx, false, false, {})))
	s.events.pending = {}
	s.events.pause_before_battle = true
	s.events.held_option = held
	t.check(s.events.resume_held_option(), "接上了")
	t.eq(int((s.events.pending_battle.get("content", {}) as Dictionary).get(NodeEvents.PRIZE_KEY, -1)), 2, "还是稀有以上一件")
	s.dispose()

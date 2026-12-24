## RIDGE-EVENT-02：雷鸣山径再添三则事件 —— 一排铁杆、守夜人的石屋、断线的风筝。
## 每个选项的代价与所得和写着的一致、置灰写明缺什么、只在山径出现且每图最多一处。
extends RefCounted

const M := preload("res://tests/run/test_map03_events.gd")
const E := preload("res://tests/run/test_events_303.gd")
const RODS := &"event_ridge_rods"
const HUT := &"event_ridge_hut"
const KITE := &"event_ridge_kite"
const IDS: Array[StringName] = [RODS, HUT, KITE]


## 选一项，核对倒计时、体力、落地的东西；返回结果明细
static func _choose(t: TestCase, s: RunState, i: int, time: int, vitality: int, gifts: int, what: String) -> Dictionary:
	var got: Array = M._detail(s)
	var clock := s.travel.clock.total
	var hp := s.vitality.current
	var ground := s.storage.items().size()
	t.check(s.events.choose(i), "%s：能选" % what)
	t.eq(s.travel.clock.total - clock, time, "%s：耗时" % what)
	t.eq(s.vitality.current - hp, vitality, "%s：体力" % what)
	t.eq(s.storage.items().size() - ground, gifts, "%s：落在地上的件数" % what)
	return got[0] if not got.is_empty() else {}


static func _pool_has(pool: StringName, id: String) -> bool:
	return (RewardPool.load_all()[pool] as RewardPool).entries.any(func(e: RewardPoolEntry) -> bool: return String(e.item) == id)


static func run_content(t: TestCase) -> void:
	t.begin("RIDGE-EVENT-02 三则都导进来了，中英文齐；写在选项上的数和实际一致")
	var c := E._content()
	for eid in IDS:
		var def: EventDef = c.events.get(eid, null)
		t.not_null(def, "%s 在" % eid)
		if def == null:
			continue
		t.eq(def.options.size(), 3, "三个选项")
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 标题正文有英文" % eid)
		for opt in def.options:
			t.check((opt as EventOption).labels.has("en"), "「%s」有英文" % opt.label)


static func run_rods(t: TestCase) -> void:
	t.begin("RIDGE-EVENT-02 铁杆：拔两根 −1 得四件金属材料；交铁矿石 −1 得雷击木和一件金属材料；没有铁矿石置灰；走过去不动")
	var c := E._content()
	var s: RunState = M._at(c, RODS)
	var kept: Array = M._board(s, c, [[&"antler", Vector2i.ZERO]])
	var st := s.events.option_state(1)
	t.check(not bool(st["ok"]) and String(st["why"]).contains("铁矿石"), "没有：置灰写明缺铁矿石（%s）" % st["why"])
	var got := _choose(t, s, 0, 1, 0, 4, "拔两根")
	for id in got.get("items", []):
		t.check(_pool_has(&"metal_salvage", String(id)), "%s 是金属材料" % id)
	t.check(s.board.has_item(kept[0].uid), "别的没动")
	s = M._at(c, RODS)
	var ore: Array = M._board(s, c, [[&"iron_ore", Vector2i.ZERO]])
	ore[0].set_locked(true)
	t.check(not bool(s.events.option_state(1)["ok"]), "锁着的不拿")
	ore[0].set_locked(false)
	got = _choose(t, s, 1, 1, 0, 2, "插铁")
	t.check(not s.board.has_item(ore[0].uid), "铁矿石交出去了")
	t.check((got.get("items", []) as Array).has("struck_timber"), "雷击木")
	t.check((got.get("items", []) as Array).any(func(id: Variant) -> bool: return _pool_has(&"metal_salvage", String(id))), "金属材料")
	_choose(t, M._at(c, RODS), 2, 0, 0, 0, "走过去")


static func run_hut(t: TestCase) -> void:
	t.begin("RIDGE-EVENT-02 石屋：睡 −2 回 1 体力，满体力置灰；卷毯子得亚麻布卷；交木材料得食物补给，没有木材料置灰")
	var c := E._content()
	var s: RunState = M._at(c, HUT)
	s.vitality.current = s.vitality.maximum
	var st := s.events.option_state(0)
	t.check(not bool(st["ok"]) and String(st["why"]) != "", "满体力置灰并写明（%s）" % st["why"])
	s.vitality.current = s.vitality.maximum - 1
	_choose(t, s, 0, 2, 1, 0, "睡一会儿")
	t.eq(_choose(t, M._at(c, HUT), 1, 0, 0, 1, "卷毯子").get("items", []), ["linen_bolt"], "亚麻布卷")
	s = M._at(c, HUT)
	M._board(s, c, [[&"antler", Vector2i.ZERO]])
	st = s.events.option_state(2)
	t.check(not bool(st["ok"]) and String(st["why"]).contains("木"), "鹿角不是木材料：置灰写明（%s）" % st["why"])
	var wood: Array = M._board(s, c, [[&"wooden_stick", Vector2i.ZERO], [&"struck_timber", Vector2i(2, 0)]])
	t.check(String(s.events.option_params(2).get("lose_name", "")).contains("木棍"), "选项写出交的是木棍")
	var got := _choose(t, s, 2, 0, 0, 4, "添柴")
	t.check(not s.board.has_item(wood[0].uid) and s.board.has_item(wood[1].uid), "只交最不值钱的那件")
	t.check(_pool_has(&"food_supply", String(got.get("items", [""])[0])), "食物补给")


static func run_kite(t: TestCase) -> void:
	t.begin("RIDGE-EVENT-02 风筝：爬过去 −1 体力得雷纹羽和布材料，体力 1 点置灰；扯线 −1 得三件布材料；割断只有一句话")
	var c := E._content()
	var s: RunState = M._at(c, KITE)
	s.vitality.current = 1
	t.check(not bool(s.events.option_state(0)["ok"]) and String(s.events.option_state(0)["why"]) != "", "体力 1 点置灰")
	s.vitality.current = 2
	var got := _choose(t, s, 0, 0, -1, 2, "爬过去")
	t.check((got.get("items", []) as Array).has("thunder_plume"), "雷纹羽")
	t.check((got.get("items", []) as Array).any(func(id) -> bool: return _pool_has(&"wrapping_material", String(id))), "布材料")
	got = _choose(t, M._at(c, KITE), 1, 1, 0, 3, "扯线")
	t.check(_pool_has(&"wrapping_material", String(got.get("items", [""])[0])), "布材料")
	_choose(t, M._at(c, KITE), 2, 0, 0, 0, "割断")
	t.eq(((c.events[KITE] as EventDef).options[2].outcomes[0] as Say).text, "它往上飞，没有往下落。", "只有这一句")


static func run_distribution(t: TestCase) -> void:
	t.begin("RIDGE-EVENT-02 山径 40 张图三则都出过、每图最多一处；其他地图没有")
	for f in DirAccess.get_files_at("res://data/chapters"):
		var ch := load("res://data/chapters/" + f) as ChapterDef
		var table: Dictionary = ch.chapter_events.get("event", ch.chapter_events.get(&"event", {}))
		for eid in IDS:
			t.eq(table.has(String(eid)) or table.has(eid), ch.id == &"thunder_ridge", "%s 的事件表 %s" % [ch.id, eid])
	var c := E._content("thunder_ridge")
	var r := EventDistribution.survey(c.chapter, c.items, c.enemies, range(1, 41))
	t.eq(int(r["failed"]), 0, "都开得出")
	for eid in IDS:
		t.eq(int((c.node_rules as NodeRules).event_max_per_map.get(String(eid), -1)), 1, "%s 每图上限 1" % eid)
		t.check((r["events"] as Dictionary).has(String(eid)), "%s 出过" % eid)
		t.check(int((r["events"] as Dictionary).get(String(eid), {"max": 9})["max"]) <= 1, "最多一处")

extends RefCounted
## ACH-01 九项新成就：每项达成一次、各有一个差一点的反例；存读不丢；重复达成不再提示；教学局不计；
## 老存档有据可查的补上，分不清是不是谈判过关的不补。

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "ach01"
const NINE: Array[StringName] = [&"ridge_summit", &"mine_bottom", &"ford_crossed", &"other_boss", &"all_cores", &"empty_handed",
	&"travel_light", &"money_to_burn", &"ten_faces"]
const MAIN: Array[StringName] = [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood", &"stranded_hulk", &"post_road"]


static func run(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode", ["events", "loadouts"])
	_data(t)
	_cores(t, c)
	_negotiated(t, c)
	_empty(t, c)
	_light(t, c)
	_fire(t, c)
	_faces(t, c)
	_tutorial(t, c)
	_resume(t, c)
	_backfill(t, c)
	S.cleanup(PREFIX)


static func _flow(c: TestSupport.Content, meta: MetaState = null) -> GameFlow:
	var f := S.flow(c, PREFIX)
	f.chapters = GameFlow.load_chapters()
	f.achievement_defs = GameFlow.load_achievements()
	if meta != null:
		f.meta = meta
	return f


## 在 [param chapter] 开一局，站在出生点
static func _begin(f: GameFlow, chapter: StringName, seed_: int = 7) -> RunState:
	for id in MAIN:
		f.meta.grant_unlock(StringName("main:" + String(id)))
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	f.meta.board = null     # 上一局带回来的不管
	var rs := f.begin(f.chapter_of(chapter), null, seed_)
	if rs != null and rs.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(rs.map.entry_ids[0])
	return rs


static func _node(rs: RunState, type: StringName) -> MapNode:
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == type:
			return rs.map.get_node(id)
	return null


## 结束这一局并记账，返回新达成的新成就（只列九项里的）
static func _end(f: GameFlow, extracted: bool = true) -> Array:
	var before := f.meta.achievements.keys()
	if f.run.phase != RunState.Phase.EXTRACTED:
		f.run._set_phase(RunState.Phase.EXTRACTED if extracted else RunState.Phase.DEFEATED, &"extract" if extracted else &"boss_lost")
	f._settle_run()
	return NINE.filter(func(id: StringName) -> bool: return f.meta.has_achievement(id) and not before.has(String(id)))


## 真打一场（玩家血厚，拿着武器慢慢打赢）；[param who] 指定对手
static func _fight(rs: RunState, type: StringName, who: StringName) -> bool:
	var node := _node(rs, type)
	var content := {"enemy": String(who), "strength": 0}
	var pre := rs.hooks.battle_player_spec()
	pre.max_hp = 1000000
	rs.events.hooks.register(&"battle_player_spec", func() -> CombatantSpec: return pre)
	return rs.events._fight(node, type, content)


static func _won(rs: RunState, type: StringName, who: StringName, start: int = 0) -> void:
	Feats.on_won(rs, {"type": String(type), "content": {"enemy": String(who)}}, start)
	if type == &"core":
		rs.boss_cleared = true


static func _strip(rs: RunState) -> void:
	for i in rs.board.items().duplicate():
		rs.board.remove((i as ItemInstance).uid)
	rs.board.try_add(ItemInstance.create(rs.items.get_def(&"bag_leather")))


static func _data(t: TestCase) -> void:
	t.begin("ACH-01 · 九份数据：都在、都不给东西、有英文、新存档一项都不算")
	var defs := GameFlow.load_achievements()
	var by := {}
	for d in defs:
		by[d.id] = d
	for id in NINE:
		var d := by.get(id) as AchievementDef
		t.not_null(d, "有 %s" % id)
		if d != null:
			t.check(d.grants.is_empty(), "%s 不给奖励" % id)
			t.check(d.display_names.get("en", "") != "" and d.descriptions.get("en", "") != "", "%s 有英文" % id)
			t.check(not d.is_met(MetaState.new()), "%s 新存档没达成" % id)
			if d.kind == &"core_kill":
				t.check(MAIN.has(d.target), "%s 指着一张主图" % id)
	var mains := GameFlow.load_chapters().filter(func(ch: ChapterDef) -> bool: return ch.main_role != &"")
	t.eq(mains.size(), (by[&"all_cores"] as AchievementDef).amount, "赶尽杀绝要的张数 = 主图张数")


static func _cores(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 首领五项：各图首胜、两名首领、八张主图；输了、只打赢一名、差一张都不算；再打一次不再提示")
	var meta := MetaState.new()
	var bosses := {&"free_mode": &"core_guardian", &"clockwork_hourglass": &"great_clock", &"thunder_ridge": &"thunder_sovereign",
		&"sunken_mine": &"mycelium_mother", &"frozen_ford": &"mycelium_mother",
		&"tangled_wood": &"hive_bear", &"stranded_hulk": &"tide_lady", &"post_road": &"core_guardian"}
	var want := {&"thunder_ridge": &"ridge_summit", &"sunken_mine": &"mine_bottom", &"frozen_ford": &"ford_crossed"}
	var f := _flow(c, meta)
	_begin(f, &"thunder_ridge")
	t.eq(_end(f, false), [], "在山径倒下：不算登顶")
	for at in MAIN:
		f = _flow(c, meta)
		var rs := _begin(f, at)
		t.not_null(rs, "%s 开得了局" % at)
		if rs == null:
			continue
		if at == &"thunder_ridge":
			_strip(rs)
			t.check(rs.board.try_add(ItemInstance.create(rs.items.get_def(&"bonefang_dagger"))), "放得下")
			t.check(_fight(rs, &"core", bosses[at]), "山径这一场真打，赢了")
			t.eq(int(rs.tally.get("boss_won", 0)), 1, "记了一场首领")
			t.eq(int(rs.tally.get(Feats.CORE_TALLY + String(bosses[at]), 0)), 1, "记了是谁")
		else:
			_won(rs, &"core", bosses[at])
		var need: Array = [want[at]] if want.has(at) else []
		if at == MAIN[-1]:
			need.append(&"all_cores")
		var got := _end(f)
		got.erase(&"empty_handed")
		t.eq(got, need, "%s 打赢核心后达成的" % at)
		if at == &"sunken_mine":
			t.eq(meta.core_kills.size(), 4, "四张图了，赶尽杀绝还差四张")
	t.eq(meta.core_kills[&"sunken_mine" as String], ["mycelium_mother"], "矿井打赢过一名")
	f = _flow(c, meta)
	_won(_begin(f, &"sunken_mine"), &"core", &"mycelium_mother")
	t.eq(_end(f), [], "同一名再打一次：不算换个对手")
	t.check(f.take_notes().filter(func(s: String) -> bool: return s.contains("见底")).is_empty(), "见底不再提示")
	f = _flow(c, meta)
	_won(_begin(f, &"sunken_mine"), &"core", &"counterweight_colossus")
	t.eq(_end(f), [&"other_boss"], "打赢另一名：换个对手")
	t.eq(f.take_notes().filter(func(s: String) -> bool: return s.contains("换个对手")).size(), 1, "提示一句")


static func _negotiated(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 谈判过关：撤离了、开了下一张，但不算打赢核心")
	var f := _flow(c)
	var rs := _begin(f, &"thunder_ridge")
	rs.character_id = &"merchant"
	rs.core_negotiated = true
	f.meta.bag_grants.append(&"merchant")     # 出征页选过行商
	_strip(rs)
	t.check(rs.board.try_add(ItemInstance.create(rs.items.get_def(&"rope_coil"))), "放得下")
	t.eq(_end(f), [], "一项都没达成")
	t.check(f.meta.core_clears.has(&"thunder_ridge") and f.meta.core_kills.is_empty(), "首胜记录有它，打赢记录没有")
	f.check_achievements()
	t.check(f.meta.core_kills.is_empty(), "之后补算也不会当成打赢")


static func _empty(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 空手而归：只剩背包和借来的也算；多一件就不算；战败不算")
	for row in [["只有背包", "", true, true], ["有一件绳子", "own", true, false], ["借来的一件", "loan", true, true], ["战败", "", false, false]]:
		var f := _flow(c)
		var rs := _begin(f, &"free_mode")
		_strip(rs)
		if row[1] != "":
			var inst := ItemInstance.create(rs.items.get_def(&"rope_coil"))
			if row[1] == "loan":
				inst.state["role_loan"] = true
			t.check(rs.board.try_add(inst), "放得下")
		t.eq(_end(f, row[2]).has(&"empty_handed"), row[3], row[0])


static func _light(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 一身轻：带一件打赢精英才算；带两件、打赢普通敌人、秒杀、打输都不算")
	for row in [["一件打赢精英", 1, &"elite", true], ["两件打赢精英", 2, &"elite", false], ["一件打赢普通敌人", 1, &"battle", false]]:
		var f := _flow(c)
		var rs := _begin(f, &"free_mode")
		_strip(rs)
		for i in row[1]:
			t.check(rs.board.try_add(ItemInstance.create(rs.items.get_def(&"bonefang_dagger"))), "放得下")
		t.eq(Feats.bag_count(rs), row[1], "%s：背包不算在件数里" % row[0])
		t.check(_fight(rs, row[2], &"raider"), "%s：真打赢了" % row[0])
		rs.board.try_add(ItemInstance.create(rs.items.get_def(&"rope_coil")))     # 打完捡的不影响
		t.eq(_end(f).has(&"travel_light"), row[3], row[0])
	var f2 := _flow(c)
	var rs2 := _begin(f2, &"free_mode")
	Feats.on_won(rs2, {"type": "elite", "content": {}, "smite": true}, 1)
	t.check(not rs2.tally.has(String(Feats.LIGHT_ELITE)), "秒杀不算")
	rs2._bag_count_at_battle = 1
	rs2.events.last_battle = {"type": "elite", "content": {}}
	rs2._tally_battle(false)
	t.check(not rs2.tally.has(String(Feats.LIGHT_ELITE)), "打输不算")


static func _fire(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 烧得起：真点火，单件够 50 才算；几件便宜的加起来超过 50 不算")
	for row in [["硬木板 60 金", [&"hardwood_plank"], true], ["两件便宜的合计超过 50", [&"seasoned_timber", &"linen_bolt", &"linen_bolt"], false]]:
		var f: GameFlow = null
		var rs: RunState = null
		for seed_ in range(1, 60):
			f = _flow(c)
			rs = _begin(f, &"frozen_ford", seed_)
			S.settle(f)
			if f.screen == GameFlow.Screen.MAP and ChillModule.can_open(rs):
				break
		var m := ChillModule.of(rs)
		m.level = 5
		var total := 0
		var top := 0
		for id in row[1]:
			var inst := ItemInstance.create(rs.items.get_def(id))
			if m.pit.try_add(inst):
				total += ItemValue.of_instance(inst)
				top = maxi(top, ItemValue.of_instance(inst))
		t.check(total >= 50 or not row[2], "%s：合计 %d" % [row[0], total])
		t.eq(top >= 50, row[2], "%s：最贵一件 %d" % [row[0], top])
		t.check(bool(m.ignite()["ok"]), "%s：点着了" % row[0])
		t.eq(_end(f, false).has(&"money_to_burn"), row[2], "%s（这一局后来输了）" % row[0])
		t.eq(int(f.meta.feats.get("burned_worth", 0)), top, "进度写着最贵的一件")


static func _faces(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 十张脸：十名不同的角色各撤离一次；重复的、战败的不算")
	var meta := MetaState.new()
	var ids: Array = GameFlow.load_characters().map(func(ch: CharacterDef) -> StringName: return ch.id)
	t.check(ids.size() >= 10, "现在有 %d 名角色" % ids.size())
	for i in 9:
		_as(c, meta, ids[i], true)
	t.eq(meta.extracted_faces.size(), 9, "九张脸")
	t.check(_as(c, meta, ids[0], true).is_empty() and _as(c, meta, ids[9], false).is_empty(), "重复一名、第十名战败：没达成")
	t.eq(_as(c, meta, ids[9], true), [&"ten_faces"], "第十名撤离：达成")


static func _as(c: TestSupport.Content, meta: MetaState, who: StringName, extracted: bool) -> Array:
	var f := _flow(c, meta)
	var r := RunResult.new()
	r.outcome = &"extracted" if extracted else &"defeated"
	r.feats = {"face": String(who)} if extracted else {}
	var before := meta.has_achievement(&"ten_faces")
	meta.absorb(r)
	f.check_achievements()
	return [&"ten_faces"] if meta.has_achievement(&"ten_faces") and not before else []


static func _tutorial(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 教学局不计；开着【全部解锁】不给")
	var f := _flow(c)
	var rs := _begin(f, &"prologue")
	t.not_null(rs, "教学局开得了")
	rs.character_id = &"marcus"
	_strip(rs)
	_won(rs, &"elite", &"raider", 1)
	t.eq(Feats.of_run(rs, true), {}, "教学局什么都不记")
	var f2 := _flow(c)
	var rs2 := _begin(f2, &"free_mode")
	rs2.character_id = &"marcus"
	_strip(rs2)
	f2.settings.unlock_all = true
	t.eq(_end(f2), [], "全部解锁开着：不给")


static func _resume(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 存读：局内记下的跟着局内存档，局外记下的跟着局外存档，新存档不多写键")
	var f := _flow(c)
	var rs := _begin(f, &"sunken_mine")
	_won(rs, &"core", &"mycelium_mother")
	_won(rs, &"elite", &"raider", 1)
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), rs.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "局内读得回")
	if back != null:
		t.eq(Feats.of_run(back, false), Feats.of_run(rs, false), "记下的一样")
	var m := MetaState.new()
	for key in ["core_kills", "extracted_faces", "feats"]:
		t.check(not m.to_dict().has(key), "没有记录就不写 %s" % key)
	m.core_kills = {"sunken_mine": ["mycelium_mother"], "free_mode": []}
	m.extracted_faces = [&"marcus"]
	m.feats = {"burned_worth": 60}
	var m2 := MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), c.items)
	t.eq([m2.core_kills, m2.extracted_faces, m2.feats], [m.core_kills, m.extracted_faces, m.feats], "局外存读一样")


static func _backfill(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("ACH-01 · 老存档补算：对局记录、首胜记录、首领的对话记忆；选过行商的不用首胜记录；教学局不补")
	var m := MetaState.new()
	m.core_clears = [&"clockwork_hourglass", &"thunder_ridge"]
	m.history = [{"chapter": "free_mode", "character": "marcus", "outcome": "extracted", "boss_won": 1},
		{"chapter": "sunken_mine", "character": "andreus", "outcome": "defeated", "boss_won": 0},
		{"chapter": "prologue", "character": "brutus", "outcome": "extracted", "boss_won": 1}] as Array[Dictionary]
	m.bark_memory = {"mycelium_mother": {"won": false, "by": ""}, "counterweight_colossus": {"won": true, "by": ""}, "warden": {"won": false, "by": ""}}
	var f := _flow(c, m)
	f.check_achievements()
	var at := m.core_kills.keys()
	at.sort()
	t.eq(at, ["clockwork_hourglass", "free_mode", "sunken_mine", "thunder_ridge"], "四张图：记录、首胜、对话记忆各有依据")
	t.eq(m.core_kills["sunken_mine"], ["mycelium_mother"], "赢过玩家的那名不算")
	t.eq(m.extracted_faces, [&"marcus"] as Array[StringName], "只有撤离过的、不是教学局的角色")
	t.check(m.has_achievement(&"ridge_summit") and m.has_achievement(&"mine_bottom") and not m.has_achievement(&"other_boss") and not m.has_achievement(&"all_cores"),
		"登顶、见底补上；换个对手、赶尽杀绝证据不够不给")
	var was := m.to_dict()
	t.check(f.check_achievements().is_empty() and m.to_dict() == was, "再算一次什么都不变")
	var mm := MetaState.new()
	mm.core_clears = [&"thunder_ridge"]
	mm.bag_grants = [&"merchant"]
	_flow(c, mm).check_achievements()
	t.check(mm.core_kills.is_empty() and not mm.has_achievement(&"ridge_summit"), "选过行商：分不清是不是谈判过关，不补")

## NOTE-01：告示栏六种新委托 —— 对一对货 / 叉路口 / 添碗汤 / 试一畦 / 辨色 / 问路。
## 都能贴、能接、能办成、能拿酬金；战败不算；同一种多件只算一种（辨色按件）；「同一局」没凑够不并；苗圃没开不贴；老纸条不动
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const R342 := preload("res://tests/meta/test_reputation_342.gd")
const PREFIX := "note01"

const FRESH := {
	"legion": [&"carry_kinds", [[1, 1], [2, 2], [3, 3]]],
	"cartographers": [&"visit_kinds", [[2, 2], [3, 3], [4, 4]]],
	"greylamp": [&"carry_kinds", [[1, 1], [2, 2], [3, 3]]],
	"growers": [&"nursery_harvest", [[1, 1], [2, 2], [3, 3]]],
	"society": [&"carry_kinds", [[1, 1], [2, 2], [3, 3]]],
	"pantheon": [&"altar_visit", [[1, 1], [1, 1], [2, 2]]],
}


static func _fresh_of(f: FactionDef) -> Array:
	return f.regular.filter(func(x: Dictionary) -> bool: return bool(x.get("fresh", false)))


static func run_templates(t: TestCase) -> void:
	t.begin("NOTE-01 · 六方各多一张新模板：目标、档位件数照卡；老模板一张没少")
	for fid in FRESH:
		var f := Commissions.faction(StringName(fid))
		t.not_null(f, "有 %s" % fid)
		if f == null:
			continue
		var fresh := _fresh_of(f)
		t.eq(fresh.size(), 1, "%s：一张新模板" % fid)
		t.check(f.regular.size() - fresh.size() >= 3, "%s：老模板还在" % fid)
		if fresh.is_empty():
			continue
		var goal := StringName(String(fresh[0]["goal"]))
		t.eq(goal, FRESH[fid][0], "%s：目标" % fid)
		t.eq(NoticeBoard.BANDS.get(goal, []), FRESH[fid][1], "%s：短 / 常 / 长的件数" % fid)
		t.check(String(fresh[0]["text"]).contains("{n}") and String((fresh[0]["texts"] as Dictionary).get("en", "")).contains("{n}"), "%s：中英说明都有 {n}" % fid)
		t.eq(Commissions.GOALS[goal][0], CommissionStage.CAMP if goal == &"nursery_harvest" else CommissionStage.CARRY, "%s：撤离才算（苗圃在营地）" % fid)
	var grow := _fresh_of(Commissions.faction(&"growers"))
	t.eq(grow[0].get("needs", []), ["nursery"], "试一畦要苗圃开着")


static func run_post_share(t: TestCase) -> void:
	t.begin("NOTE-01 · 贴纸条：先试新模板的机会约 30%，其余照旧；件数落在档位里；酬金照 u × 件数 × 档位系数")
	var fresh := 0
	var total := 0
	for seed_ in 300:
		var m := MetaState.new(GameFlow.load_meta_rules())
		m.market_seed = 1000 + seed_
		R342._open_legion(m.commissions)
		NoticeBoard.first_fill(m)
		for nid in NoticeBoard.posted(m.commissions):
			var n: Dictionary = m.commissions.notes[nid]
			total += 1
			if String(n["goal"]) != "carry_kinds":
				continue
			fresh += 1
			var span: Array = NoticeBoard.BANDS[&"carry_kinds"][int(n["band"])]
			t.check(int(n["count"]) == int(span[0]), "%d/%s 件数照档位" % [seed_, nid])
			t.eq(int(n["funds"]), int(round(int(n["count"]) * 15 * float(NoticeBoard.BAND_MULT[int(n["band"])]))), "%d/%s 酬金" % [seed_, nid])
			t.eq((n["params"] as Dictionary).get("tags", []), ["material"], "%d/%s 条件跟着模板" % [seed_, nid])
	var share := float(fresh) / maxf(1.0, float(total))
	t.check(share > 0.15 and share < 0.45, "新模板占比 %.2f（%d / %d）在 30%% 左右（去重重抽会稍有偏差）" % [share, fresh, total])


static func run_nursery_gate(t: TestCase) -> void:
	t.begin("NOTE-01 · 苗圃没开不贴「试一畦」；开了会贴；老式不门控的存档照贴")
	var book := CommissionBook.new()
	book.gated = true
	var tpl := _fresh_of(Commissions.faction(&"growers"))[0] as Dictionary
	t.check(not NoticeBoard.template_ok(book, tpl), "门控存档、没开苗圃：不贴")
	book.grants["nursery"] = true
	t.check(NoticeBoard.template_ok(book, tpl), "开了苗圃：能贴")
	var old := CommissionBook.new()
	t.check(NoticeBoard.template_ok(old, tpl), "不门控（老档）：能贴")
	var seen := 0
	for seed_ in 120:
		var m := MetaState.new(GameFlow.load_meta_rules())
		m.market_seed = 50 + seed_
		m.commissions.gated = true
		R342._done(m.commissions, [&"growers_first_bed"])
		m.commissions.rep["growers"] = 25
		var f := Commissions.faction(&"growers")
		NoticeBoard._ensure_pins(m.commissions)
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_
		for _i in 3:
			NoticeBoard._post(m.commissions, rng, f, 0)
		for nid in m.commissions.notes:
			if String(m.commissions.notes[nid]["goal"]) == "nursery_harvest":
				seen += 1
	t.eq(seen, 0, "门控存档没给苗圃：一张收获单都没贴")


static func run_carry_match(t: TestCase) -> void:
	t.begin("NOTE-01 · 「带出几种」认东西：普通工料不含肉、食材、元素晶石；包、任务道具不算")
	var c := TestSupport.load_content("free_mode")
	var legion: Dictionary = _fresh_of(Commissions.faction(&"legion"))[0]["params"]
	var grey: Dictionary = _fresh_of(Commissions.faction(&"greylamp"))[0]["params"]
	var soc: Dictionary = _fresh_of(Commissions.faction(&"society"))[0]["params"]
	var cases := [
		[legion, &"copper_ore", true], [legion, &"flint", true], [legion, &"wolf_shank", false], [legion, &"iron_ore", false],
		[grey, &"wolf_shank", true], [grey, &"copper_ore", false],
		[soc, &"fire_crystal_low", true], [soc, &"ice_crystal_high", true], [soc, &"quartz_cluster", false], [soc, &"raw_amber", false],
	]
	for cs in cases:
		var def := c.items.get_def(cs[1])
		t.not_null(def, "有 %s" % cs[1])
		if def != null:
			t.eq(CommissionModule.carry_match(cs[0], def), cs[2], "%s" % cs[1])
	var iron := c.items.get_def(&"iron_ore")
	if iron != null:
		t.check(iron.rarity > 0, "铁矿不是普通（反例成立）")


## 造一份流程：六方都开、苗圃开着；栏上贴好 [param notes]（id → 纸条）并全部接下
static func _flow_with(t: TestCase, c: TestSupport.Content, notes: Dictionary) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.meta = GameFlow.new_meta(f.meta_rules)
	Support.pass_tutorials(f)
	var book := f.meta.commissions
	R342._open_legion(book)
	for fid in ["cartographers", "greylamp", "growers", "society", "pantheon"]:
		book.rep[fid] = 60
		book.arrived[fid] = 0
	book.grants["nursery"] = true
	book.board_init = true
	book.pins = ["", "", "", "", "", ""]
	var i := 0
	for nid in notes:
		book.notes[nid] = notes[nid]
		book.pins[i] = nid
		i += 1
		book.note_seq = maxi(book.note_seq, i)
		var why := f.take_commission(StringName(nid))
		t.eq(why, "", "接下 %s" % nid)
	return f


static func _note(fid: String, goal: String, params: Dictionary, count: int, funds: int) -> Dictionary:
	return {"faction": fid, "goal": goal, "params": params, "count": count, "band": 0, "left": 3,
		"name": "测", "text": "{n}", "funds": funds}


static func _begin(f: GameFlow, c: TestSupport.Content, seed_: int) -> RunState:
	f.result = null
	f._settled = false
	var s := f.begin_direct(c.chapter, seed_)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	if s != null:
		var moves := s.travel.available_moves()
		if not moves.is_empty():
			s.travel.step_to(moves[0])
	return s


static func _give(s: RunState, c: TestSupport.Content, id: StringName, n: int = 1) -> void:
	if s.board.items().filter(func(x: ItemInstance) -> bool: return x.def.is_bag).size() < 2:
		for _b in 2:
			s.board.try_add(ItemInstance.create(c.items.get_def(&"bag_leather")), true)
	for _i in n:
		s.board.try_add(ItemInstance.create(c.items.get_def(id)), true)


static func run_carry_flow(t: TestCase) -> void:
	t.begin("NOTE-01 · 对一对货 / 添碗汤 / 辨色：撤离结算时记；同种多件算一种（辨色按件）；凑够就能交、拿酬金和声望；战败不算")
	var c := TestSupport.load_content("free_mode")
	var notes := {
		"note_1": _note("legion", "carry_kinds", {"tags": ["material"], "not_tags": ["ingredient"], "rarity_max": 0, "one_run": true}, 2, 31),
		"note_2": _note("greylamp", "carry_kinds", {"tags": ["ingredient"], "one_run": true}, 2, 24),
		"note_3": _note("society", "carry_kinds", {"ids": ["fire_crystal_low", "ice_crystal_low"], "per": "item"}, 3, 40),
	}
	var f := _flow_with(t, c, notes)
	var book := f.meta.commissions
	var s := _begin(f, c, 31)
	if s == null:
		t.check(false, "开局")
		return
	_give(s, c, &"copper_ore", 3)     # 三块铜矿 = 一种
	_give(s, c, &"wolf_shank", 2)     # 肉：算食材，不算工料
	_give(s, c, &"fire_crystal_low", 2)
	s.fail(&"time_out")
	f._settle_run()
	for nid in notes:
		t.eq(book.state_of(StringName(nid)), CommissionBook.TAKEN, "战败：%s 不记" % nid)
		t.eq(int(book.entry(StringName(nid)).get("progress", 0)), 0, "战败：%s 进度 0" % nid)
	s = _begin(f, c, 32)
	_give(s, c, &"copper_ore", 3)
	_give(s, c, &"wolf_shank", 2)
	_give(s, c, &"fire_crystal_low", 2)
	t.eq(s.board.items().filter(func(x: ItemInstance) -> bool: return not x.def.is_bag).size(), 7, "七件都放进了包")
	s.force_extract()
	f._settle_run()
	t.eq(book.state_of(&"note_1"), CommissionBook.TAKEN, "对一对货：三块铜矿只算一种，凑不够 2 种")
	t.eq(int(book.entry(&"note_1").get("progress", 0)), 0, "同一局没凑够：不并，下一局从零")
	t.eq(book.state_of(&"note_2"), CommissionBook.TAKEN, "添碗汤：两块狼腿只算一种")
	t.eq(int(book.entry(&"note_3").get("progress", 0)), 2, "辨色按件：两枚记 2")
	s = _begin(f, c, 33)
	_give(s, c, &"copper_ore")
	_give(s, c, &"flint")
	_give(s, c, &"wolf_shank")
	_give(s, c, &"turnip")
	_give(s, c, &"ice_crystal_low")
	s.force_extract()
	f._settle_run()
	for nid in notes:
		t.eq(book.state_of(StringName(nid)), CommissionBook.READY, "%s 凑够：可以交" % nid)
	var funds0 := f.meta.funds
	var rep0 := book.rep_of(&"legion")
	f.claim_commission(&"note_1")
	t.eq(f.meta.funds - funds0, 31, "点【完成】拿酬金")
	t.check(book.rep_of(&"legion") > rep0, "声望涨了")
	Support.cleanup(PREFIX)


static func run_visit_flow(t: TestCase) -> void:
	t.begin("NOTE-01 · 叉路口 / 问路：到访几种点（同类一次）、神坛开着就算（同一座一次）；撤离才算，战败不算")
	var c := TestSupport.load_content("free_mode", PackedStringArray(["faiths"]))
	var notes := {
		"note_1": _note("cartographers", "visit_kinds", {"one_run": true}, 3, 30),
		"note_2": _note("pantheon", "altar_visit", {}, 2, 30),
	}
	var f := _flow_with(t, c, notes)
	var book := f.meta.commissions
	var s := _begin(f, c, 41)
	if s == null:
		t.check(false, "开局")
		return
	var cm := CommissionModule.of(s)
	var by_type := {}
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		by_type[NodeEvents.effective_type(n)] = n
	t.check(by_type.size() >= 3, "图上至少三类点")
	var kinds := by_type.keys()
	cm.on_visit(by_type[kinds[0]])
	var p1 := cm.progress(&"note_1", 0)
	cm.on_visit(by_type[kinds[0]])
	t.eq(cm.progress(&"note_1", 0), p1, "同一类再到一次：不多记")
	t.check(p1 >= 1 and p1 <= 2, "走过的点按类别记（开局走的一步 + 这一类）")
	var two: Array = s.map.node_ids().slice(0, 2).map(func(id) -> MapNode: return s.map.get_node(id))
	cm.on_altar_seen(two[0])
	cm.on_altar_seen(two[0])
	t.eq(cm.progress(&"note_2", 0), 1, "同一座神坛开两回：一座")
	s.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.entry(&"note_2").get("progress", 0)), 0, "战败：神坛不记")
	t.eq(int(book.entry(&"note_1").get("progress", 0)), 0, "战败：到访不记")
	s = _begin(f, c, 42)
	cm = CommissionModule.of(s)
	for k in kinds.slice(0, 3):
		var hit := s.map.node_ids().map(func(id) -> MapNode: return s.map.get_node(id)).filter(func(n: MapNode) -> bool: return NodeEvents.effective_type(n) == k)
		if not hit.is_empty():
			cm.on_visit(hit[0])
	two = s.map.node_ids().slice(0, 2).map(func(id) -> MapNode: return s.map.get_node(id))
	cm.on_altar_seen(two[0])
	cm.on_altar_seen(two[1])
	s.force_extract()
	f._settle_run()
	t.eq(book.state_of(&"note_1"), CommissionBook.READY, "叉路口：一局到了三类点，撤离后可以交")
	t.eq(book.state_of(&"note_2"), CommissionBook.READY, "问路：看过两座神坛（没献祭），撤离后可以交")
	var funds0 := f.meta.funds
	f.claim_commission(&"note_2")
	t.eq(f.meta.funds - funds0, 30, "拿酬金")
	Support.cleanup(PREFIX)


static func run_nursery_flow(t: TestCase) -> void:
	t.begin("NOTE-01 · 试一畦：苗圃收获一次记一次，够数可以交")
	var c := TestSupport.load_content("free_mode")
	var f := _flow_with(t, c, {"note_1": _note("growers", "nursery_harvest", {}, 2, 20)})
	var book := f.meta.commissions
	f.meta.nursery.seq = 1
	f._credit_nursery(&"nursery_harvest", &"turnip")
	t.eq(int(book.entry(&"note_1").get("progress", 0)), 1, "收一次")
	f._credit_nursery(&"nursery_harvest", &"turnip")
	t.eq(int(book.entry(&"note_1").get("progress", 0)), 1, "同一次（序号没变）不重复记")
	f.meta.nursery.seq = 2
	f._credit_nursery(&"nursery_harvest", &"wild_berry")
	t.eq(book.state_of(&"note_1"), CommissionBook.READY, "第二次：可以交")
	Support.cleanup(PREFIX)


static func run_old_notes(t: TestCase) -> void:
	t.begin("NOTE-01 · 老存档里已经贴出的纸条不动（只扣时限）；老纸条照旧能读成委托")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.market_seed = 7
	var book := m.commissions
	R342._open_legion(book)
	book.board_init = true
	book.pins = ["note_1", "", "", "", "", ""]
	book.note_seq = 1
	var old := {"faction": "legion", "goal": "hand_in", "params": {"material": "metal"}, "count": 2, "band": 0, "left": 3,
		"name": "收金属", "text": "交 {n} 件金属材料", "funds": 17}
	book.notes["note_1"] = old.duplicate(true)
	m.runs += 1
	NoticeBoard.refresh(m)
	var now: Dictionary = book.notes.get("note_1", {})
	t.eq(int(now.get("left", 0)), 2, "时限扣一局")
	for k in old:
		if k != "left":
			t.eq(now.get(k), old[k], "%s 没变" % k)
	t.not_null(Commissions.def(&"note_1"), "老纸条读得成委托")

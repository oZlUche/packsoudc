## P04-5 · A1 原局可玩：同一版本里把 P04 入口关掉做基线，同种子、同操作再开着跑一遍，逐项对照路线、掉落、原战斗、结算、解锁。
## 魔法废墟（free_mode）取普通、进阶 1、进阶 12 三档，走正式 [GameFlow]：出生 → 按固定规则走 [constant STEPS] 步（每个点按事件屏第 0 项，
## 搜索点搜一次就走、战斗照打）→ 走到最近的免费撤离点撤离 → 结算。入口没开的章节（试玩切片、机关沙漏、两段序章）按配置开局，
## 确认这一版里它们和基线一样：不开、不抽词条、不放行两只包。开入口带来的差异逐项打到日志
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Flow := preload("res://tests/run/test_p04_flow.gd")
const PREFIX := "p04a1"
const STEPS := 10
const SEED := 21
const LEVELS := [&"", &"ascension_1", &"ascension_12"]
const CLOSED := ["slice_ruins", "clockwork_hourglass", "prologue", "prologue_2"]


static func _content() -> TestSupport.Content:
	var c := NodeScreens._content()
	c.difficulties = GameFlow.load_difficulties()
	return c


static func _difficulty(c: TestSupport.Content, id: StringName) -> DifficultyDef:
	for d in c.difficulties:
		if d.id == id:
			return d
	return null


## 同种同操作跑一局：返回 {route, finds（每次搜索：点 + 件）, affixed, battles, outcome, value, carried, unlocks, build_sample}
static func _play(c: TestSupport.Content, kit: LoadoutDef, on: bool, diff: DifficultyDef) -> Dictionary:
	var ch := c.chapter.duplicate() as ChapterDef
	ch.build_sample = on
	var f := Support.flow(c, PREFIX)
	f.event_defs = c.events
	if diff != null and diff.requires_unlock != &"":
		f.meta.grant_unlock(diff.requires_unlock)     # 进阶档要先在前一档撤离过；这里直接开，两局同样处理
	var run := f.begin(ch, kit, SEED, [] as Array[int], null, [], diff)
	if run == null:
		return {}
	var out := {"route": [], "finds": [], "affixed": 0, "battles": [], "build_sample": run.build_sample}
	run.events.search_opened.connect(func(n: MapNode, session: SearchSession):
		session.searched.connect(func(_found: Array[StringName], encounter: Dictionary):
			var ids: Array[String] = []
			for raw in session.last_new:
				var inst := raw as ItemInstance
				ids.append(String(inst.def.id))
				if not ItemAffixes.of(inst).is_empty():
					out["affixed"] = int(out["affixed"]) + 1
			(out["finds"] as Array).append("%d:%s%s" % [n.id, ",".join(ids), " 遇敌" if not encounter.is_empty() else ""])))
	run.events.battle_finished.connect(func(n: MapNode, res: BattleResult, won: bool):
		(out["battles"] as Array).append("%d:%s:%.1f" % [n.id, "胜" if won else "负", res.duration_sec()]))
	f.pick_spawn(run.map.entry_ids[0])
	for _i in STEPS:
		if run.is_over():
			break
		var moves: Array = run.travel.available_moves()
		if moves.is_empty():
			break
		moves.sort()
		var pick := int(moves[0])
		for m in moves:
			if not run.map.get_node(int(m)).is_visited():
				pick = int(m)
				break
		if not f.step_to(pick):
			break
		(out["route"] as Array).append(pick)
		Support.settle(f)
	if not run.is_over():
		var target := Loop._nearest_free_extract(run)
		if target >= 0 and run.travel.current_id != target:
			Support.walk_to(f, target, GameFlow.Screen.EVENT)
		if f.screen == GameFlow.Screen.EVENT and run.events.pending_event() != null:
			f.choose_event(0)
			Support.settle(f)
		if f.screen != GameFlow.Screen.RESULT and not run.is_over():
			f.extract()
	out["outcome"] = String(f.result.outcome) if f.result != null else "none"
	out["value"] = f.result.value if f.result != null else -1
	out["carried"] = f.result.carried.map(func(i: ItemInstance) -> String: return String(i.def.id)) if f.result != null else []
	if f.screen == GameFlow.Screen.RESULT:
		f.finish_result()
	var unlocks: Array = Array(f.meta.unlocks).map(func(u: StringName) -> String: return String(u))
	unlocks.sort()
	out["unlocks"] = unlocks
	f.to_main_menu()
	Support.cleanup(PREFIX)
	return out


static func run_ruins_off_vs_on(t: TestCase) -> void:
	t.begin("P04-5 · A1 魔法废墟普通 / 进阶 1 / 进阶 12：关入口基线对开入口，同种子同操作，路线、件数、遇敌、原战斗、结算、解锁一致，差异逐项列明")
	var c := _content()
	var kit := NodeScreens._kit(c)
	for level in LEVELS:
		var diff := _difficulty(c, level) if level != &"" else null
		var name := String(level) if level != &"" else "normal"
		if level != &"" and diff == null:
			t.check(false, "%s：找不到难度定义" % name)
			continue
		var off := _play(c, kit, false, diff)
		var on := _play(c, kit, true, diff)
		t.check(not off.is_empty() and not on.is_empty(), "%s：两局都开得了" % name)
		if off.is_empty() or on.is_empty():
			continue
		t.check(not bool(off["build_sample"]) and bool(on["build_sample"]), "%s：关的不开、开的开" % name)
		t.eq(off["route"], on["route"], "%s：路线一致（%s）" % [name, off["route"]])
		t.eq(int(off["affixed"]), 0, "%s：关入口不抽词条" % name)
		var fo: Array = off["finds"]
		var fn: Array = on["finds"]
		t.eq(fo.size(), fn.size(), "%s：搜索次数一致（%d）" % [name, fo.size()])
		var diffs: Array[String] = []
		for i in mini(fo.size(), fn.size()):
			var a := String(fo[i])
			var b := String(fn[i])
			t.eq(a.get_slice(":", 0), b.get_slice(":", 0), "%s：第 %d 次搜索在同一个点" % [name, i + 1])
			t.eq(a.contains("遇敌"), b.contains("遇敌"), "%s：第 %d 次遇敌与否一致" % [name, i + 1])
			t.eq(a.get_slice(":", 1).split(",", false).size(), b.get_slice(":", 1).split(",", false).size(), "%s：第 %d 次件数一致" % [name, i + 1])
			if a != b:
				diffs.append("搜索 %d：关 %s → 开 %s" % [i + 1, a, b])
		t.eq(off["battles"], on["battles"], "%s：原战斗逐场一致（%s）" % [name, off["battles"]])
		t.eq(off["outcome"], on["outcome"], "%s：结局一致（%s）" % [name, off["outcome"]])
		t.eq(off["value"], on["value"], "%s：结算价值一致（%d）" % [name, int(off["value"])])
		t.eq(off["carried"], on["carried"], "%s：带出的件一致" % name)
		t.eq(off["unlocks"], on["unlocks"], "%s：解锁一致" % name)
		print("[p04-a1] %s 种子 %d：路线 %s；战斗 %s；结局 %s 价值 %d；开入口抽到词条 %d 件；搜索差异 %d 处%s" % [name, SEED, off["route"], off["battles"],
			off["outcome"], int(off["value"]), int(on["affixed"]), diffs.size(), ("：" + "；".join(diffs)) if not diffs.is_empty() else ""])


static func run_closed_chapters(t: TestCase) -> void:
	t.begin("P04-5 · A1 入口没开的章节（试玩切片、机关沙漏、序章两段）：按配置开局不开、普通搜索不抽词条、不放行两只包，和基线一样")
	for id in CLOSED:
		var c := TestSupport.load_content(id)
		t.check(not c.chapter.build_sample, "%s：章节配置没开" % id)
		var s := RunState.start(c.chapter, SEED, c.items, c.enemies, c.sets)
		if s == null:
			t.check(false, "%s：开不了局" % id)
			continue
		if s.phase == RunState.Phase.PICK_SPAWN:
			s.pick_spawn(s.map.entry_ids[0])
		t.check(not s.build_sample, "%s：局里没开" % id)
		t.check(not s.to_dict().has("build_sample"), "%s：存档不写键（和基线逐字段一样）" % id)
		var node := Flow._search_node(s)
		if node == null:
			t.skip("%s：图上没有普通搜索点" % id)
			s.dispose()
			continue
		var got := Flow._dig(s)
		var affixed := 0
		for raw in got:
			affixed += 0 if ItemAffixes.of(raw as ItemInstance).is_empty() else 1
		t.eq(affixed, 0, "%s：搜到 %d 件，没有词条" % [id, got.size()])
		print("[p04-a1] %s：搜到 %s" % [id, got.map(func(i: ItemInstance) -> String: return String(i.def.id))])
		s.dispose()

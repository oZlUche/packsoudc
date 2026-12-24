## PACE-01 新东西一样一样来（docs/plans/2026-12-24-one-thing-at-a-time.md）：表没写错；七档存档各开一批局，没到时的不进图、到了的都见得着；
## 老存档、【全部解锁】、试用台逐种子不变；趟数只数主图、读档还对；回营最多亮两样
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "pace_01"
const SLOT := "user://test_pace_01"
const Chain := preload("res://core/run/event_chain.gd")
const Hands := preload("res://core/run/hands_table.gd")
const Stop := preload("res://core/run/caravan_stop.gd")
## 没做进来的两样：行先留着
const WAITING := ["curses"]
const FRESH := {"runs": 0, "at": 0, "lit": []}
const SEEDS := 10


static func _flow(runs: int) -> GameFlow:
	var f := NodeTrial.new_flow(SLOT)
	f.skip_prologue()
	f.playtest_all_characters = true
	f.meta.core_clears.append(&"free_mode")
	f.meta.weather["free_mode"] = String(Weather.ALL[0])
	f.meta.pace = {"runs": runs, "at": runs, "lit": []} if runs >= 0 else {}
	Pace.sync(f.meta)
	return f


static func _begin(f: GameFlow, p_seed: int, id: StringName = &"free_mode") -> RunState:
	NodeTrial.leave(f)
	var c := f.chapter_of(id)
	var spawn: int = c.map_source.resolve(p_seed, &"medium").entry_ids[0]
	return f.begin(c, null, p_seed, [] as Array[int], f.characters_for(c)[0], [], f.available_difficulties()[0], &"medium", 0, spawn)


## 图的样子；锁着的仓房里写着这一局的编号，抹掉
static func _face(r: RunState) -> String:
	return JSON.stringify(r.map.to_dict()).replace(r.run_id, "")


## 这张图上有哪几样
static func _on_map(r: RunState) -> Dictionary:
	var out := {}
	var mark := func(id: String, yes: bool) -> void:
		if yes:
			out[id] = true
	mark.call("weather", r.weather != &"")
	mark.call("ways_out", not r.wagon.is_empty())
	mark.call("locked_store", not r.locked_store.is_empty())
	mark.call("supply_race", not r.race.is_empty())
	mark.call("hidden_places", [r.library, r.loft, r.ice_road, r.bunkhouse, r.cloud].any(func(d: Dictionary) -> bool: return not d.is_empty()))
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		var event := StringName(String(n.content.get("event", "")))
		mark.call("search_spots", n.content.has(PuzzleSpot.KEY))
		mark.call("elite_origins", n.content.has(EliteOrigin.KEY))
		mark.call("terrain", n.content.has(Terrain.KEY))
		mark.call("odd_chests", ChestTemper.of(n) != &"")
		mark.call("odd_shops", n.content.has(OddShop.KEY))
		mark.call("caravan", n.content.has("caravan_until"))
		mark.call("hands", Hands.EVENTS.has(event))
		mark.call("event_chains", Chain.STARTS.has(event))
		mark.call("two_sides", Sides.ABOUT.has(event))
		mark.call("undelivered_letter", String(event).begins_with("event_letter_"))
		mark.call("mended_places", String(event).begins_with("event_mend"))
	return out


static func run_table(t: TestCase) -> void:
	t.begin("表：不重名，只有六档；事件都在；每一行都有人问（没做进来的两样除外）")
	var f := NodeTrial.new_flow(SLOT)
	var seen := {}
	var code := ""
	for path in ["res://core/meta", "res://core/run", "res://core/run/modules", "res://core/run/hunters", "res://ui/game", "res://ui/widgets"]:
		for file in DirAccess.get_files_at(path):
			if file.ends_with(".gd"):
				code += FileAccess.get_file_as_string(path + "/" + file)
	for row: Dictionary in Pace.rows():
		var id: String = row["id"]
		t.check(not seen.has(id), "%s 只写一次" % id)
		seen[id] = true
		t.check(int(row["after"]) in [1, 2, 3, 4, 6], "%s 在六档里" % id)
		t.check(String(row["name"]) != "", "%s 有名字" % id)
		for event: String in row.get("events", []):
			t.check(f.event_defs.has(StringName(event)), "有 %s" % event)
		var re := RegEx.create_from_string("Pace\\.(open|on)\\([a-z_.]+, \"%s\"\\)" % id)
		if not id in WAITING:
			t.check(re.search(code) != null or row.has("events"), "%s 有人问" % id)
	t.eq(Pace.open(null, "weather"), true, "没有局外 = 不分批")


static func run_tiers(t: TestCase) -> void:
	t.begin("七档：走完 0、1、2、3、4、5、6 趟各开一批局，没到时的一样也不出；走完六趟和老存档逐种子一样")
	var plain := {}
	var old := _flow(-1)
	for i in SEEDS:
		plain[i] = _face(_begin(old, 100 + i))
	var ever := {}
	for runs in 7:
		var f := _flow(runs)
		var closed := Pace.closed(f.meta)
		var got := {}
		for i in SEEDS:
			var r := _begin(f, 100 + i)
			t.eq(r.unopened, closed, "这一局记着没露面的")
			got.merge(_on_map(r))
			if runs == 6:
				t.check(_face(r) == plain[i], "六趟以后第 %d 局和老存档一样" % i)
			t.check(r.map.goal_ids.size() > 0 and r.map.node_ids().all(func(id: int) -> bool:
				return r.map.get_node(id).type != &"event" or String(r.map.get_node(id).content.get("event", "")) != ""), "空出来的位置补上了")
		for id: String in got:
			t.check(not closed.has(id), "走完 %d 趟：%s 还没到" % [runs, id])
		ever[runs] = got
		NodeTrial.leave(f)
	t.eq(ever[0], {}, "头一趟全是普通的")
	t.check(ever[1].has("weather") and ever[1].has("search_spots") and ever[1].has("elite_origins"), "第二趟：%s" % [ever[1].keys()])
	for id in ["hands", "odd_chests", "odd_shops"]:
		t.check(ever[2].has(id), "第三趟有 %s" % id)
	t.check(ever[4].has("ways_out"), "第五趟有货车")
	NodeTrial.leave(old)


static func run_same(t: TestCase) -> void:
	t.begin("【全部解锁】和试用台：和老存档逐种子一样；关掉【全部解锁】又分批")
	var old := _flow(-1)
	var fresh := _flow(0)
	for f: GameFlow in [old, fresh]:
		f.settings.unlock_all = false
	old.toggle_unlock_all()     # 这个开关本来就放开道具，两边都开着才比得了
	fresh.toggle_unlock_all()
	t.check(not Pace.paced(fresh.meta) and Pace.closed(fresh.meta).is_empty(), "全部解锁：都开着")
	for id: StringName in [&"free_mode", &"sunken_mine"]:
		old.meta.grant_unlock(StringName("main:" + String(id)))
		fresh.meta.grant_unlock(StringName("main:" + String(id)))
		for i in 4:
			t.check(_face(_begin(fresh, 30 + i, id)) == _face(_begin(old, 30 + i, id)), "%s 第 %d 局" % [id, i])
	fresh.toggle_unlock_all()
	t.check(not Pace.open(fresh.meta, "weather"), "关掉以后照趟数")
	t.eq(NodeTrial.new_flow(SLOT).meta.pace, {}, "试用台不分批")
	var pinned := fresh.chapter_of(&"free_mode")
	NodeTrial.leave(fresh)
	var fixed := TestSupport.on_map(pinned, "rest_two_exits")
	var r := fresh.begin(fixed, null, 3, [] as Array[int], fresh.characters_for(pinned)[0])
	t.eq(r.unopened, [] as Array[String], "固定地图不分批")
	NodeTrial.leave(fresh)
	NodeTrial.leave(old)


static func _finish(f: GameFlow, id: StringName, steps: int, p_seed: int) -> void:
	var r := _begin(f, p_seed, id)
	for i in steps:
		r.travel.step_to(r.map.neighbors(r.travel.current_id)[0])
	r.fail(&"time_out")
	f._settle_run()


static func _reload(m: MetaState, f: GameFlow) -> MetaState:
	return MetaState.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())), f.items, f.meta_rules)


static func run_count(t: TestCase) -> void:
	t.begin("趟数：新存档从 0 起；战败也算；一步没走、结算过的、小型区域不算；存了读还对；老存档读回来不带")
	var f := NodeTrial.new_flow(SLOT)
	Pace.for_new_saves = true
	f.meta = GameFlow.new_meta(f.meta_rules)
	Pace.for_new_saves = false
	f.skip_prologue()
	f.playtest_all_characters = true
	t.eq(f.meta.pace, FRESH, "新存档从头数")
	_finish(f, &"free_mode", 1, 5)
	t.eq(f.meta.pace["runs"], 1, "战败也算一趟")
	f._settled = false
	f.result = null
	f._settle_run()
	t.eq(f.meta.pace["runs"], 1, "同一局不算两次")
	_finish(f, &"free_mode", 0, 6)
	t.eq(f.meta.pace["runs"], 1, "一步没走不算")
	var side: ChapterDef = f.chapters.filter(func(c: ChapterDef) -> bool: return SideAreas.is_side(c) and c.side_area.requires_core != &"")[0]
	f.meta.core_clears.append(side.side_area.requires_core)
	t.check(not f.main_map_open(side), "走完一趟：小型区域还没露面")
	f.meta.pace["runs"] = 2
	_finish(f, &"free_mode", 1, 7)
	t.eq(f.meta.pace["runs"], 3, "第三趟")
	t.check(f.main_map_open(side) and f.meta.pending_maps.has(side.id), "小型区域这时才提示")
	var r := _begin(f, 8, &"free_mode")
	r.chapter = side
	r.travel.step_to(r.map.neighbors(r.travel.current_id)[0])
	r.fail(&"time_out")
	f._settle_run()
	t.eq(f.meta.pace["runs"], 3, "小型区域不算")
	t.eq(_reload(f.meta, f).pace, f.meta.pace, "读档一样")
	var old := MetaState.new(f.meta_rules)
	t.check(not old.to_dict().has("pace") and _reload(old, f).pace.is_empty(), "老存档没有这个键")
	for bad: Variant in [null, [], {"runs": "x"}, {"runs": -1}, {}]:
		t.eq(Pace.from_save(bad), {}, "坏的当没有：%s" % [bad])
	NodeTrial.leave(f)


static func run_save(t: TestCase) -> void:
	t.begin("局内存档：没露面的几样跟着走，读回来事件表、箱子一样；老的一局没有这个键")
	var f := _flow(1)
	var r := _begin(f, 9)
	var d: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	t.check(d.has("unopened"), "存了")
	var back := RunState.from_dict(d, r.chapter, f.items, f.enemies, f.sets)
	t.not_null(back, "读得回来")
	t.eq(back.unopened, r.unopened, "一样")
	t.eq(back.events.chest_tempers, false, "特别的箱子还没露面")
	t.eq([back.node_rules.events_by_type, back.events.smoke_shop], [r.node_rules.events_by_type, false], "事件表一样，店里没有信号烟")
	back.dispose()
	t.check(not _begin(_flow(-1), 9).to_dict().has("unopened"), "老存档的局不带")
	NodeTrial.leave(f)


static func run_camp(t: TestCase) -> void:
	t.begin("营地和出发页：没到时的入口都没有，也不写；回来一次最多亮两样，剩下的下一趟")
	var f := _flow(0)
	f.meta.commissions.gated = false
	var chapter := f.chapter_of(&"free_mode")
	f.meta.last_trip = {"character": "x"}
	var shown := func() -> Array:
		return [Weather.of(f.meta, chapter) != &"", f.cargo_open(), f.brew_open(), f.puzzles_listed(), f.regulars_on(), Night.open(f.meta, chapter), f.rule_open(chapter)]
	var want := {0: [false, false, false, false, false, false, false], 1: [true, false, false, false, false, false, false], 2: [true, true, true, false, false, false, false],
		3: [true, true, true, true, true, false, false], 4: [true, true, true, true, true, true, true], 5: [true, true, true, true, true, true, true], 6: [true, true, true, true, true, true, true]}
	for runs: int in want:
		f.meta.pace["runs"] = runs
		t.eq(shown.call(), want[runs], "走完 %d 趟" % runs)
	t.eq(f.brew(&"seal")["why"] == BrewBarrel.WHY_LOCKED, not f.canteen_open(), "酿桶跟着食堂")
	f.meta.pace = FRESH.duplicate(true)
	t.eq(f.pace_news(), [] as Array[Dictionary], "没走过不亮")
	var all := []
	for runs in range(1, 9):
		f.meta.pace["runs"] = runs
		var got := f.pace_news()
		t.check(got.size() <= Pace.LIT_AT_ONCE, "一次最多两样")
		t.eq(f.pace_news(), [] as Array[Dictionary], "同一趟回来只亮一次")
		f.meta.pace = Pace.from_save(JSON.parse_string(JSON.stringify(f.meta.pace)))
		for row in got:
			t.check(not all.has(row["id"]) and Pace.open(f.meta, row["id"]), "%s 开了、头一次亮" % row["id"])
			all.append(row["id"])
	t.check(all.has("weather") and all.has("puzzles") and all.has("night") and all.has("repeat_trip"), "排着队都亮过：%s" % [all])
	t.eq(f._pace_ready("callers"), false, "门口没人就先不亮")


static func run_commissions(t: TestCase) -> void:
	t.begin("委托：要靠没露面的东西才办得成的，先不露")
	var f := _flow(1)
	var d := Commissions.defs()[0]
	Pace.rows()
	f.meta.commissions.unopened = [String(d.id)]
	var before := Commissions.why_not(f.meta.commissions, d)
	t.eq(before, Commissions.WHY_HIDDEN, "先不露")
	f.meta.commissions.unopened = ["greylamp_brew_road"]
	Pace.count_run(f.meta)
	t.check(not f.meta.commissions.unopened.has("greylamp_brew_road") and f.meta.commissions.unopened.has("growers_night_moths"), "走到了就放出来")


## 设计稿的数：新存档头三趟，图上头一次见到的新规矩平均不超过 3 样
static func run_first_three(t: TestCase) -> void:
	t.begin("头三趟：每趟图上头一次见到的新规矩，平均不超过 3 样")
	var sum := 0
	var tries := 8
	for k in tries:
		var seen := {}
		for runs in 3:
			seen.merge(_on_map(_begin(_flow(runs), 500 + k * 10 + runs)))
		sum += seen.size()
	var avg := float(sum) / (tries * 3)
	print("　头三趟平均每趟 %.2f 样" % avg)
	t.check(avg <= 3.0, "平均 %.2f" % avg)
	S.cleanup(PREFIX)

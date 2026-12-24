extends RefCounted
## MAP03-A 雷鸣山径：塔形三档规模各 200 个种子都能生成；层数 4 / 5 / 6；撤离点两处（半山一处、山顶下一处）；
## 每个出生点顺着单向路走得到两个撤离点和山顶首领；材料点两处。

const SEEDS := 200
const ROWS := {&"small": 4, &"medium": 5, &"large": 6}


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/thunder_ridge.tres") as ChapterDef


static func run_scales(t: TestCase) -> void:
	t.begin("MAP03-A 三档规模各 200 种子")
	var ch := _chapter()
	t.check(ch != null, "章节资产在")
	if ch == null:
		return
	var opts := ch.map_source.scale_options()
	t.eq(opts.map(func(o: Dictionary) -> String: return String(o["id"])), ["small", "medium", "large"], "开局屏三档")
	t.eq(opts.map(func(o: Dictionary) -> int: return int(o["step_limit"])), [18, 30, 44], "行动钟 18 / 30 / 44")
	for sid: StringName in ROWS:
		var rows: int = ROWS[sid]
		var fails: Array = []
		var counts := {}
		for s in SEEDS:
			var g := ch.map_source.resolve(s, sid)
			if g == null:
				fails.append([s, "生成失败 " + ch.map_source.last_error])
				continue
			var why := _check(g, rows)
			if why != "":
				fails.append([s, why])
			counts[g.node_ids().size()] = true
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（层数 %d、两处撤离、走得到首领）" % [sid, SEEDS, rows])


## 空串 = 合格
static func _check(g: MapGraph, rows: int) -> String:
	var top := -1
	var extracts: Array[int] = []
	var core := -1
	var mats := 0
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("row", -1))
		top = maxi(top, r)
		if n.type == &"extract":
			extracts.append(id)
		elif n.type == &"core":
			core = id
		if String(n.content.get("search_kind", "")) != "":
			mats += 1
	if top != rows - 1:
		return "层数 %d" % (top + 1)
	if core < 0 or int(g.get_node(core).layout.get("row", -1)) != rows - 1:
		return "首领不在塔尖"
	if extracts.size() != 2:
		return "撤离点 %d 个" % extracts.size()
	@warning_ignore("integer_division")
	var want := [(rows - 1) / 2, rows - 2]
	var got := extracts.map(func(id: int) -> int: return int(g.get_node(id).layout.get("row", -1)))
	got.sort()
	if got != want:
		return "撤离层 %s（该 %s）" % [got, want]
	if mats < 2:
		return "材料点 %d" % mats
	for e in g.entry_ids:
		var dist := MapNavigator.distance_map(g, e)
		for goal in extracts + [core]:
			if not dist.has(goal):
				return "出生点 %d 到不了 %d" % [e, goal]
	return ""


#region 正式入口：解锁、补开、单向提示、续玩、走到结算
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const MapScreenScript := preload("res://ui/game/map_screen.gd")
const SLOT := "map03_ridge"
const CLOCK := &"clockwork_hourglass"
const RIDGE := &"thunder_ridge"


static func _fresh(c: TestSupport.Content) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	return f


static func _ids(f: GameFlow) -> Array:
	return f.available_chapters().map(func(ch: ChapterDef): return ch.id)


static func _normal(f: GameFlow) -> DifficultyDef:
	for d: DifficultyDef in GameFlow.load_difficulties():
		if d.level == 0:
			f.meta.grant_unlock(d.requires_unlock)
			return d
	return null


## [param map_name] 不空 = 换成 tests/fixtures/maps 里那张固定地图
static func _begin(f: GameFlow, scale: StringName = &"small", run_seed: int = 7, map_name: String = "") -> RunState:
	var ch := f.chapter_of(RIDGE)
	if map_name != "":
		f.chapters[f.chapters.find(ch)] = TestSupport.on_map(ch, map_name)
	var r := f.begin(f.chapter_of(RIDGE), null, run_seed, [], null, [], _normal(f), scale)
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
	return r


static func run_unlock(t: TestCase) -> void:
	t.begin("MAP03-A 沙漏首胜后开放，旧档补开一次")
	var c := Base._content()
	var f := _fresh(c)
	t.check(not _ids(f).has(RIDGE), "新档看不到山径")
	t.check(f.start_refusal(f.chapter_of(RIDGE), [], null) != "", "没开放时直接出发被拒")
	f.meta.grant_unlock(&"main:clockwork_hourglass")
	t.check(not _ids(f).has(RIDGE), "只开了沙漏也看不到")
	# 沙漏首胜：走正式的首胜记账
	var r := f.begin(f.chapter_of(CLOCK), null, 1202, [], null, [], _normal(f), &"small")
	t.not_null(r, "沙漏开局")
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		for id in r.map.node_ids():
			if r.map.get_node(id).type == &"core":
				r.travel.start_at(id)
				r.events._settle_won(r.map.get_node(id), &"core", r.map.get_node(id).content)
				f.resume()
				break
		t.eq(f.meta.core_clears, [CLOCK], "记下沙漏首胜")
		t.eq(f.meta.pending_maps, [RIDGE], "提示新地图一次")
		t.check(_ids(f).has(RIDGE), "沙漏首胜后能选山径")
		r.dispose()
	# 旧档：沙漏早就赢过、但那时还没有山径
	var old := _fresh(c)
	old.meta.grant_unlock(&"main:clockwork_hourglass")
	old.meta.core_clears.append(CLOCK)
	t.check(not _ids(old).has(RIDGE), "补开前没有")
	old._backfill_main_successors()
	t.check(_ids(old).has(RIDGE), "读档补开")
	t.eq(old.meta.pending_maps, [RIDGE], "补开那次提示一次")
	t.check(old.acknowledge_map(RIDGE), "看过提示")
	old._backfill_main_successors()
	t.eq(old.meta.pending_maps, [], "再读档不重复提示")
	t.eq(old.meta.unlocks.count(&"main:thunder_ridge"), 1, "解锁只记一次")
	var text := MetaSave.to_text(old.meta)
	var back := MetaSave.from_text(text, c.items, c.meta_rules)
	t.check(back.has_unlock(&"main:thunder_ridge"), "存档往返仍开着")
	var fresh := _fresh(c)
	fresh._backfill_main_successors()
	t.eq(fresh.meta.pending_maps, [], "没赢过的档不补")
	S.cleanup(SLOT)


## 找一步：从脚下（到得了免费撤离）走上去就再也到不了免费撤离，之后还够得着付费撤离
static func _cut_step(r: RunState) -> Array:
	for from in r.map.node_ids():
		for to in r.map.neighbors(from):
			r.travel.start_at(from)
			if int(OneWayExits.cut_off(r, to).get("fee", -1)) > 0:
				return [from, to]
	return []


static func run_oneway_hint(t: TestCase) -> void:
	t.begin("MAP03-A 离开半山前写明往上只剩付费撤离，没钱先问")
	var c := Base._content()
	for sid: StringName in [&"small", &"medium", &"large"]:
		var f := _fresh(c)
		f.meta.grant_unlock(&"main:thunder_ridge")
		var r := _begin(f, sid)
		t.not_null(r, "%s 开局" % sid)
		if r == null:
			continue
		var free := -1
		var paid := -1
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if n.type == &"extract":
				if PaidExtracts.fee_of(n) > 0:
					paid = id
				else:
					free = id
		t.check(free >= 0 and paid >= 0, "%s 一处免费、一处付费" % sid)
		t.check(free >= 0 and PaidExtracts.closes_at(r.map.get_node(free)) >= 0, "%s 免费点行动钟过半关闭" % sid)
		if free < 0 or paid < 0:
			continue
		@warning_ignore("integer_division")
		t.eq(int(r.map.get_node(free).layout["row"]), (int(ROWS[sid]) - 1) / 2, "%s 免费点在半山" % sid)
		t.eq(int(r.map.get_node(paid).layout["row"]), int(ROWS[sid]) - 2, "%s 付费点在山顶下一层" % sid)
		var step := _cut_step(r)
		t.eq(step.size(), 2, "%s 有一步会切断免费撤离" % sid)
		if step.size() != 2:
			continue
		r.travel.start_at(step[0])
		var fee := PaidExtracts.fee_of(r.map.get_node(paid))
		r.wallet.balance = 0
		var cut := OneWayExits.cut_off(r, step[1])
		t.eq(cut.get("fee"), fee, "%s 写出付费点价格" % sid)
		t.eq(cut.get("short"), true, "%s 没钱：标成付不起" % sid)
		t.check(MapScreenScript.oneway_line(cut).contains("[coin=%d]" % fee), "%s 提示那句带价格" % sid)
		r.wallet.balance = fee
		t.eq(OneWayExits.cut_off(r, step[1]).get("short"), false, "%s 钱够：不再标付不起" % sid)
		# 同层横走、或往上但还够得着免费点的，不提示
		var same := r.map.neighbors(step[0]).filter(func(n: int) -> bool: return int(r.map.get_node(n).layout["row"]) == int(r.map.get_node(step[0]).layout["row"]))
		for n in same:
			t.check(OneWayExits.cut_off(r, n).is_empty(), "%s 同层横走不提示" % sid)
		r.dispose()
	S.cleanup(SLOT)


## 塔顶之下有的格子往上只够得着首领：那一步写「只能打赢山顶再离开」
static func run_oneway_boss_only(t: TestCase) -> void:
	t.begin("MAP03-A 往上只剩首领时也提示")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:thunder_ridge")
	var r := _begin(f, &"medium")
	if r == null:
		t.check(false, "开局")
		return
	var found := false
	for from in r.map.node_ids():
		for to in r.map.neighbors(from):
			r.travel.start_at(from)
			var cut := OneWayExits.cut_off(r, to)
			if not cut.is_empty() and int(cut.get("fee", -1)) < 0:
				found = true
				t.eq(cut.get("boss"), true, "之后还够得着首领")
				t.eq(cut.get("short"), false, "没有付费点就不问钱")
				t.eq(MapScreenScript.oneway_line(cut), UiText.t("map.oneway_tip_boss"), "提示写只能打赢山顶")
				break
		if found:
			break
	t.check(found, "这张图上走得到只剩首领的一步")
	r.dispose()
	S.cleanup(SLOT)


static func run_resume_one_way(t: TestCase) -> void:
	t.begin("MAP03-A 续玩后走过的单向路仍然不能回头")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:thunder_ridge")
	var r := _begin(f, &"medium")
	t.not_null(r, "开局")
	if r == null:
		return
	var here := r.travel.current_id
	var row := int(r.map.get_node(here).layout["row"])
	var up := -1
	for n in r.travel.available_moves():
		if int(r.map.get_node(n).layout["row"]) > row:
			up = n
			break
	t.check(up >= 0, "出生点有往上的路")
	t.check(f.step_to(up), "往上走一步")
	S.settle(f)
	t.check(f.save(), "存档")
	var g := S.flow(c, SLOT, 10000.0, null, true)
	g.chapters = f.chapters
	g.meta = f.meta
	t.check(g.continue_game(), "续玩")
	var back := g.run
	t.not_null(back, "读回一局")
	if back == null:
		return
	t.eq(back.travel.current_id, up, "站在走到的点上")
	var lower := back.travel.available_moves().filter(func(n: int) -> bool: return int(back.map.get_node(n).layout["row"]) < row + 1)
	t.eq(lower, [], "读档后下面一层一个都走不到")
	t.check(not back.travel.available_moves().has(here), "回不到出生点")
	back.dispose()
	S.cleanup(SLOT)


static func run_walk_to_extract(t: TestCase) -> void:
	t.begin("MAP03-A 从正式入口出发，走到半山免费撤离并结算")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:thunder_ridge")
	t.check(_ids(f).has(RIDGE), "出征列表里有山径")
	var r := _begin(f, &"small")
	t.not_null(r, "开局")
	if r == null:
		return
	t.eq(r.chapter.id, RIDGE, "这一局是山径")
	t.eq(CountdownModule.of(r).left() if CountdownModule.of(r) != null else -1, 18, "小型行动钟 18")
	var free := -1
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		if n.type == &"extract" and PaidExtracts.fee_of(n) == 0:
			free = id
	var runs := f.meta.runs
	var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
	t.check(dist.has(free), "走得到免费点")
	# 顺着最短路走过去（每一步都是真走：扣行动钟、触发节点）
	var path: Array[int] = []
	var at := free
	while at != r.travel.current_id and path.size() < 20:
		path.push_front(at)
		for n in r.map.node_ids():
			if dist.has(n) and int(dist[n]) == int(dist[at]) - 1 and r.map.neighbors(n).has(at):
				at = n
				break
	for n in path:
		t.check(f.step_to(n), "走到 %d" % n)
		if n != free:
			S.settle(f)
		if f.run == null or f.run.is_over():
			break
	t.eq(f.run.travel.current_id if f.run != null else -1, free, "站在免费撤离点")
	t.check(f.extract(), "免费撤离")
	S.settle(f)
	t.eq(f.meta.runs, runs + 1, "结算记一局")
	t.eq(f.result.outcome if f.result != null else &"", &"extracted", "结算是成功撤离")
	S.cleanup(SLOT)
#endregion

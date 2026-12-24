## HIDDEN-05 云上驿站：200 个种子的出现率与选址、吊篮只到下面一层、栈道只到上面第二层、两边都走得出去、二选一读档不反悔、猎手、坏档
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const RH := preload("res://tests/run/test_ridge_hunter_01.gd")
## 各档跑几个种子（出现率另用 4000 个种子只掷骰）
const SEEDS := {&"small": 40, &"medium": 120, &"large": 40}


## 正式开局那条路：先开、再站上出生点；[param learned] = 以前进去过
static func _start(c: TestSupport.Content, seed_: int, scale: StringName = &"", learned := false, on := true) -> RunState:
	var r := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName],
		CS._character(c, &"marcus"), [], RH._diff(), c.hunter_defs, scale)
	if r == null:
		return null
	r.library_enabled = on
	r.store_enabled = true
	r.cloud_learned = learned
	r.pick_spawn(r.map.entry_ids[0])
	return r


static func _content() -> TestSupport.Content:
	var c := TestSupport.load_content("thunder_ridge", ["hunter_defs", "characters"])
	c.chapter = preload("res://tests/run/p04_formal.gd").route_chapter(c.chapter)     # 重掷要和开局那次一样：不放后来才换上去的三种搜索点（SEARCH-01）
	return c


static func _copy(r: RunState) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, r.items, r.enemies, r.sets)


static func _row(r: RunState, id: int) -> int:
	return CloudStation.row_of(r.map.get_node(id))


## 站到入口上，点已搜过
static func _stand(r: RunState) -> void:
	var n := r.map.get_node(r.cloud.node)
	n.state = MapNode.State.VISITED
	r.travel.current_id = n.id
	r.travel.history.append(n.id)
	r.travel.arrivals[n.id] = true


static func _at_door(c: TestSupport.Content, scale: StringName, row := -1, learned := true) -> RunState:
	for i in range(1, 200):
		var r := _start(c, i, scale, learned)
		if r != null and not r.cloud.is_empty() and (row < 0 or _row(r, r.cloud.node) == row):
			_stand(r)
			return r
		if r != null:
			r.dispose()
	return null


static func run_seeds(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 约四分之一的局有驿站，挂在中间几层；没有的局地图一字不变；两边的落点都对、都走得出去")
	var rolled := 0
	for i in 4000:
		rolled += int(CloudStation._hit(CloudStation._rng(i + 1)))
	t.check(rolled >= 900 and rolled <= 1100, "4000 个种子掷中 %d" % rolled)
	var c := _content()
	for scale: StringName in SEEDS:
		var hits := 0
		var due := 0
		var odd := []
		var basket := 0
		var plank := 0
		for i in SEEDS[scale]:
			due += int(CloudStation._hit(CloudStation._rng(i + 1)))
			var r := _start(c, i + 1, scale)
			if r == null:
				odd.append([i + 1, "开局失败"])
				continue
			var before := JSON.stringify(r.map.to_dict())
			if CloudStation.offer(r, false) != r.cloud or JSON.stringify(r.map.to_dict()) != before:
				odd.append([i + 1, "重掷不一样"])
			if i < 12:
				var off := _start(c, i + 1, scale, false, false)
				if not off.cloud.is_empty() or JSON.stringify(off.map.to_dict()) != before:
					odd.append([i + 1, "关着的局不一样"])
				off.dispose()
			if not r.cloud.is_empty():
				hits += 1
				var top := CloudStation.row_count(r) - 1
				var row := _row(r, r.cloud.node)
				if r.map.get_node(r.cloud.node).type != &"search" or row < 1 or row > top - 2 or r.cloud.node in r.locked_store.get("sites", []):
					odd.append([i + 1, "选址"])
				_stand(r)
				for id in CloudStation.below(r):
					if _row(r, id) != row - 1 or r.map.get_node(id).is_visited() or not _gets_out(r, id):
						odd.append([i + 1, "吊篮落点 %d" % id])
				var up := CloudStation.plank_node(r) if CloudStation.blocked(r, CloudStation.PLANK) == &"" else -1
				if up >= 0 and (_row(r, up) != row + 2 or not _gets_out(r, up)):
					odd.append([i + 1, "栈道落点 %d" % up])
				if (row + 2 >= top) != (CloudStation.blocked(r, CloudStation.PLANK) == &"row"):
					odd.append([i + 1, "栈道该不该没有"])
				basket += int(CloudStation.blocked(r, CloudStation.BASKET) == &"")
				plank += int(up >= 0)
			r.dispose()
		t.check(hits > 0 and hits <= due and hits * 10 >= due * 7, "%s：掷中 %d，挂上 %d，吊篮能走 %d，栈道能走 %d" % [scale, due, hits, basket, plank])
		t.eq(odd.slice(0, 4), [], "%s：选址和落点都合规" % scale)
	var ruins := TestSupport.load_content("slice_ruins", ["characters"])
	var other := RunState.start(ruins.chapter, 3, ruins.items, ruins.enemies, ruins.sets, [] as Array[StringName], {}, [] as Array[StringName], CS._character(ruins, &"marcus"))
	other.library_enabled = true
	other.pick_spawn(other.map.entry_ids[0])
	t.check(other.cloud.is_empty(), "别的图没有")
	other.dispose()


static func _gets_out(r: RunState, id: int) -> bool:
	for to in MapGenerator.reachable_from(r.map, [id] as Array[int]):
		if r.map.get_node(int(to)).type in [&"core", &"extract"]:
			return true
	return false


static func run_choice(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 搜完认出来；里面走动不花倒计时；走了一边另一边就断，读档也一样；吊篮扣一步、落在挑的点")
	var c := _content()
	var r := _at_door(c, &"medium", 1, false)
	t.check(not CloudStation.can_enter(r), "没认出来进不去")
	t.check(CloudStation.notice(r) and not CloudStation.notice(r), "搜完认出来，只说一次")
	var total := r.travel.clock.total
	t.check(CloudStation.enter(r) and not r.step_to(r.travel.available_moves()[0]), "进去之后大图走不了")
	t.check(not CloudStation.walk(r, CloudStation.BASKET), "不能跳格")
	t.check(CloudStation.walk(r, CloudStation.HALL), "到驿站")
	t.check(CloudStation.can_walk(r, CloudStation.BASKET) and CloudStation.can_walk(r, CloudStation.PLANK), "两边都通")
	t.check(CloudStation.walk(r, CloudStation.BASKET) and not CloudStation.climb(r), "进吊篮")
	t.eq(r.travel.clock.total, total, "走动不花")
	var back := _copy(r)
	t.eq(back.cloud, r.cloud, "存读一样")
	t.check(CloudStation.walk(back, CloudStation.HALL) and not CloudStation.can_walk(back, CloudStation.PLANK), "读档后栈道还是断的")
	back.dispose()
	var spots := CloudStation.below(r)
	var up := CloudStation.above(r)
	t.check(not CloudStation.ride(r, up[0]) and not CloudStation.ride(r, r.cloud.node), "只能落在下面那一层")
	var hearts := r.vitality.current
	t.check(CloudStation.ride(r, spots[-1]) and r.travel.current_id == spots[-1], "落在挑的点")
	t.eq([r.travel.clock.total, r.vitality.current], [total + 1, hearts], "倒计时一步，体力不动")
	t.check(r.cloud.done and not CloudStation.can_enter(r) and not CloudStation.inside(r), "合上了")
	t.check(r.map.get_node(r.cloud.node).is_visited() and _gets_out(r, r.travel.current_id), "接着往上走得出去")
	r.dispose()


static func run_plank(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 栈道：往上越过一层、扣一点体力、不花倒计时、落点读档不变；没有那么多层或体力只剩一点就走不了")
	var c := _content()
	var r := _at_door(c, &"medium", 1)
	CloudStation.enter(r)
	CloudStation.walk(r, CloudStation.HALL)
	var full := r.vitality.current
	r.vitality.current = 1
	t.eq([CloudStation.blocked(r, CloudStation.PLANK), CloudStation.can_walk(r, CloudStation.PLANK)], [&"life", false], "只剩一点体力")
	r.vitality.current = full
	t.check(CloudStation.walk(r, CloudStation.PLANK), "上栈道")
	var to := CloudStation.plank_node(r)
	var back := _copy(r)
	t.eq(CloudStation.plank_node(back), to, "读档落点不变")
	t.check(not CloudStation.ride(r, CloudStation.below(r)[0]), "这边不能坐吊篮")
	back.dispose()
	var total := r.travel.clock.total
	var row := _row(r, r.cloud.node)
	t.check(CloudStation.climb(r) and r.travel.current_id == to and _row(r, to) == row + 2, "越过一层")
	t.eq([r.travel.clock.total, r.vitality.current], [total, full - 1], "只扣体力")
	r.dispose()
	var high := _at_door(c, &"medium", 2)
	t.eq(CloudStation.blocked(high, CloudStation.PLANK), &"row", "再往上第二层就是山顶")
	for id in high.map.node_ids():
		if _row(high, id) == 1:
			high.map.get_node(id).state = MapNode.State.VISITED
	t.eq(CloudStation.blocked(high, CloudStation.BASKET), &"spot", "下面一层都去过了")
	CloudStation.enter(high)
	CloudStation.walk(high, CloudStation.HALL)
	t.check(not CloudStation.can_walk(high, CloudStation.BASKET) and not CloudStation.can_walk(high, CloudStation.PLANK), "两边都走不了")
	t.check(CloudStation.walk(high, CloudStation.ENTRY) and CloudStation.leave(high), "照样退得出来")
	high.dispose()


static func run_flood(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 雷云漫过的点不能落")
	var c := _content()
	var r := _at_door(c, &"medium", 1)
	var field: ErosionField = r.travel.erosion
	t.check(field != null, "这张图有雷云")
	if field != null:
		var was := CloudStation.below(r).size()
		var band := -1
		for id in CloudStation.below(r):
			band = maxi(band, r.map.get_node(id).erosion_band)
		field.eroded_bands = band
		t.check(was > 0 and CloudStation.below(r).is_empty() and CloudStation.blocked(r, CloudStation.BASKET) == &"spot", "%d 个点全被漫过，吊篮走不了" % was)
	r.dispose()


static func run_hunters(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 坐吊篮下去以后，猎手照旧只往上走、不站首领和撤离点；玩家不会被守死")
	var c := _content()
	var rode := 0
	var bad := []
	for i in range(1, 60):
		var r := _start(c, i, &"medium", true)
		if r == null or r.cloud.is_empty() or r.hunters == null:
			if r != null:
				r.dispose()
			continue
		_stand(r)
		r.travel.clock.spend(6)
		if not r.hunters.has_spawned:
			r.hunters.spawn()
		if CloudStation.blocked(r, CloudStation.BASKET) == &"":
			CloudStation.enter(r)
			CloudStation.walk(r, CloudStation.HALL)
			CloudStation.walk(r, CloudStation.BASKET)
			var rows := {}
			for h: Hunter in r.hunters.alive():
				rows[h.uid] = _row(r, h.node_id)
			CloudStation.ride(r, CloudStation.below(r)[0])
			rode += 1
			for step in 12:
				for h: Hunter in r.hunters.alive():
					if _row(r, h.node_id) < int(rows.get(h.uid, 0)) or r.map.get_node(h.node_id).type in [&"core", &"extract"]:
						bad.append([i, h.node_id])
					rows[h.uid] = _row(r, h.node_id)
				if not CloudStation.leads_out(r, r.travel.current_id):
					bad.append([i, "守死"])
				var next := RH._toward_core(r, RH._core(r), {})
				if next < 0 or next == RH._core(r):
					break
				r.travel.current_id = next
				r.travel.history.append(next)
				r.hunters.on_player_step()
		r.dispose()
	t.check(rode >= 10, "坐了 %d 局吊篮" % rode)
	t.eq(bad.slice(0, 4), [], "猎手合规")


static func run_guarded(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 猎手守着唯一上山路的点不算能落")
	var c := _content()
	var r := _at_door(c, &"medium", 1)
	var spots := CloudStation.below(r)
	for id in r.map.node_ids():
		if _row(r, id) == 1:
			var h := Hunter.new()
			h.uid = 900 + id
			h.node_id = id
			h.guarding = true
			r.hunters.hunters.append(h)
	t.check(not spots.is_empty() and CloudStation.below(r).is_empty(), "上去的路全被守住，下面一层不给落")
	r.dispose()


static func run_saves(t: TestCase) -> void:
	t.begin("HIDDEN-05 · 存档：坏档和旧档当没有驿站")
	var c := _content()
	var r := _at_door(c, &"medium", 1)
	CloudStation.enter(r)
	CloudStation.walk(r, CloudStation.HALL)
	var ok := r.cloud.duplicate(true)
	t.eq(CloudStation.read(r, JSON.parse_string(JSON.stringify(ok))), ok, "来回一样")
	for row in [["node", 99999], ["at", 7], ["at", CloudStation.BASKET], ["at", true], ["side", 1], ["entered", false], ["done", true], ["found", 1]]:
		var bad: Dictionary = ok.duplicate(true)
		bad[row[0]] = row[1]
		t.check(CloudStation.read(r, bad).is_empty(), "拒绝 %s=%s" % row)
	var old := r.to_dict()
	old.erase("cloud")
	var copy := RunState.from_dict(old, r.chapter, r.items, r.enemies, r.sets)
	t.check(copy.cloud.is_empty(), "旧档不补")
	copy.dispose()
	r.dispose()

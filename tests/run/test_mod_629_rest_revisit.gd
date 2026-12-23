## MOD-629 / 638：休息点选「不算用掉」离开再回来，事件照常能再打开，首访奖励和饱腹只在本局头一回真正走到时结算一次。
extends RefCounted

const G := preload("res://tests/run/test_god_cards_388.gd")


## 开一局，把人放到休息点旁边一个用过的点上（布置）。返回 [局, 休息点, 旁边的点]；找不到返回空
static func _setup(god: StringName) -> Array:
	var run: RunState = G._start(4, god)
	if run == null:
		return []
	run.event_defs = EventPlacer.load_all()
	run.set_module_enabled(&"hunters", false)
	run.vitality.maximum = 9999
	run.vitality.current = 9999
	for id in run.map.node_ids():
		var rest := run.map.get_node(id)
		if rest.type != &"rest" or rest.state != MapNode.State.UNVISITED or run.travel.arrivals.has(id):
			continue
		for other in run.map.node_ids():
			if other == id or MapNavigator.edge_for_step(run.map, other, id) == null or MapNavigator.edge_for_step(run.map, id, other) == null:
				continue
			run.map.get_node(other).state = MapNode.State.VISITED
			run.travel.arrivals[other] = true
			run.travel.current_id = other
			return [run, id, other]
	return []


## 走进休息点并选「不算用掉」。返回这次事件开没开、点还是不是没用过
static func _enter(run: RunState, rest: int) -> bool:
	if not run.travel.step_to(rest):
		return false
	var e := run.events.pending_event()
	if e == null:
		return false
	var ok := run.events.choose(e.options.size() - 1)
	return ok and not run.map.get_node(rest).is_visited()


static func run_nature_near(t: TestCase) -> void:
	t.begin("MOD-629 · 亲近自然：同一局同一个休息点只奖一次，事件每次都能再打开")
	var s := _setup(&"nature")
	t.check(not s.is_empty(), "找到休息点")
	if s.is_empty():
		return
	var run: RunState = s[0]
	var lv := LevelModule.of(run)
	lv.taken["god_nature_near"] = 1
	var got: Array = []
	for i in 3:
		t.check(_enter(run, s[1]), "第 %d 次进：事件打开，离开后点没用掉" % (i + 1))
		got.append(float(lv.god_state.get(NatureCyclePerk.NEAR_KEY, 0.0)))
		t.check(run.travel.step_to(s[2]), "走回旁边的点")
	t.check(got[0] > 0.0, "头一回给了 %s" % got[0])
	t.eq(got, [got[0], got[0], got[0]], "折返两次不再加")
	lv.god_state[NatureCyclePerk.NEAR_KEY] = 0.0     # 打过一场，加成清零
	lv.taken["god_nature_near_up"] = 1
	_enter(run, s[1])
	t.eq(float(lv.god_state[NatureCyclePerk.NEAR_KEY]), 0.0, "战后、升级后回来也不补")


static func run_meal(t: TestCase) -> void:
	t.begin("MOD-638 · 饱腹：同一个休息点只扣一次，存读档后也不再扣")
	var s := _setup(&"nature")
	if s.is_empty():
		t.check(false, "找到休息点")
		return
	var run: RunState = s[0]
	var meal := MealModule.of(run)
	meal.meal = {"count": 1, "satiety": 5}
	meal.satiety = 5
	var left: Array = []
	for i in 3:
		_enter(run, s[1])
		left.append(meal.satiety)
		run.travel.step_to(s[2])
	t.eq(left, [4, 4, 4], "头一回 5 → 4，折返不扣")
	var back := MapTravel.from_dict(run.travel.to_dict(), run.map)
	var fresh: Array = []
	back.moved.connect(func(_i: MoveIntent, first: bool): fresh.append([first, back.last_fresh]))
	back.step_to(s[1])
	t.eq(fresh, [[true, false]], "读档后再进：事件仍算没用过，但不是头一回走到")


static func run_earth(t: TestCase) -> void:
	t.begin("MOD-629 · 大地之神：苦劳、锻炼、修行同一个点只结算一次；西西弗斯照旧不算")
	var s := _setup(&"earth")
	if s.is_empty():
		t.check(false, "找到休息点")
		return
	var run: RunState = s[0]
	var lv := LevelModule.of(run)
	t.eq(run.active_faith_id(), &"earth", "奉大地之神")
	for card in ["god_earth_toil", "god_earth_train", "god_earth_practice", "god_earth_sisyphus"]:
		lv.taken[card] = 1
	TestSupport.put(run.board, run.items.get_def(&"longsword"))     # 有负重、有大地件，苦劳和锻炼才给得出东西（布置）
	t.check(run.carry_weight() > 0, "负重不为 0")
	t.check(EarthHeaven.count_of(EarthHeaven.roles(run.board), EarthHeaven.GROUND) > 0, "有大地件")
	var rows: Array = []
	for i in 3:
		var gold := run.wallet.balance
		var xp := lv.xp
		var train := _train(lv)
		var old := int(lv.god_state.get(EarthHeavenPerk.OLD_KEY, 0))
		run.travel.step_to(s[1])     # 只看进点那一下，事件选项另算
		rows.append([run.wallet.balance - gold > 0, lv.xp - xp > 0.0, _train(lv) - train > 0.0, int(lv.god_state.get(EarthHeavenPerk.OLD_KEY, 0)) - old])
		run.events.choose(run.events.pending_event().options.size() - 1)
		run.travel.step_to(s[2])
	t.eq(rows[0], [true, true, true, 0], "头一回：钱、经验、上限都给")
	t.eq(rows[1], [false, false, false, 0], "第二次进：都不给，西西弗斯也不加")
	t.eq(rows[2], [false, false, false, 0], "第三次进：同上")


static func _train(lv: LevelModule) -> float:
	return float(lv.god_state.get(EarthHeavenPerk.TRAIN_HP, 0.0)) + float(lv.god_state.get(EarthHeavenPerk.TRAIN_STAMINA, 0.0))

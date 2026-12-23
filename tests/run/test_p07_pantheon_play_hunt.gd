## P07-L1-06 A2 · 狩猎正式入口（裁定 B）：资格由当前那一档的 GameFlow 显式传给 Pantheon（[method GameFlow.faith_ready]），
## 不写静态变量。开关开着才给新拜访 / 新选择；已确认、未结清的狩猎拜访在开关关掉后只续本次；局中关掉、存读后照开局身份；
## 只有奉狩猎出发的那一局结清狩猎拜访，结算一次；定义缺了不靠续接强开，拜访与机会照留；老档没拜访事实不推定有资格
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p07_pantheon_play_hunt"
const HUNT := &"hunt"


## 新档、教程过了、万神院到了、0 点一次拜访机会；候选开关 [param on]
static func _flow(c: TestSupport.Content, on: bool, keep := false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	if not keep:
		f.meta = GameFlow.new_meta(f.meta_rules)
		Support.pass_tutorials(f)
		f.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
		f.meta.commissions.rep[String(Pantheon.FACTION)] = 5
	f.settings.earth_trial = on
	f.settings.p07_faith_runs = on
	f.settings.p07_battle_coins = on
	f.settings.p07_encounter = on
	return f


## 开一局、走一步（正式的一局）；[param tweak] 在走之前改这一局
static func _depart(f: GameFlow, c: TestSupport.Content, seed_: int, tweak := Callable()) -> RunState:
	f.result = null
	f._settled = false
	var s := f.begin_direct(c.chapter, seed_)
	if s == null:
		return null
	if s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	if tweak.is_valid():
		tweak.call(s)
	var moves := s.travel.available_moves()
	if not moves.is_empty():
		s.travel.step_to(moves[0])
	return s


static func _settle(f: GameFlow, s: RunState) -> void:
	s.force_extract()
	f._settle_run()


static func _content() -> TestSupport.Content:
	ItemInstance.reset_uid_counter()
	return TestSupport.load_content("free_mode", PackedStringArray(["faiths", "characters"]))


static func run_eligibility(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 狩猎资格（B）：开关开着才就绪；两档同进程互不影响；确认拜访后关开关只续本次、正常出发带分标、结清一次；关着不开新选择，解锁记录留着，再开不用再拜访")
	var c := _content()
	var f := _flow(c, false)
	t.eq([f.faith_ready(), f.temple_ready(HUNT), f.can_visit(HUNT), Pantheon.chances(f.meta)], [[] as Array[StringName], false, false, 1], "开关关着：狩猎不就绪、不能拜访；机会一次")
	f.settings.earth_trial = true
	f.settings.p07_faith_runs = true
	f.settings.p07_battle_coins = true
	f.settings.p07_encounter = true
	t.eq([f.faith_ready(), f.temple_ready(HUNT), f.can_visit(HUNT)], [[HUNT] as Array[StringName], true, true], "开关开着：狩猎就绪、能拜访")
	t.check(not Pantheon.temple_ready(HUNT) and not Pantheon.can_unlock(f.meta, HUNT), "缺参走原规则：Pantheon 本身没有被改成全局放宽")
	var g := _flow(c, false)
	t.check(f.temple_ready(HUNT) and not g.temple_ready(HUNT), "同进程两档：开着的那档就绪，关着的那档不就绪（资格不放静态变量）")
	t.check(f.temple_ready(&"sun") and f.temple_ready(&"nature") and not f.temple_ready(&""), "别的神照原规则")
	t.check(f.visit_god(HUNT), "【确认拜访】狩猎")
	t.eq([f.meta.visiting, Pantheon.chances(f.meta), f.faith_choice()], [HUNT, 0, HUNT], "机会用掉、下一局锁定奉狩猎")
	t.check(not f.choose_god(&"") and not f.choose_god(&"sun"), "拜访着：改不成别的")
	f.settings.earth_trial = false
	f.settings.p07_faith_runs = false
	f.settings.p07_battle_coins = false
	f.settings.p07_encounter = false
	t.eq([f.faith_ready(), f.god_open(HUNT), f.faith_choice()], [[HUNT] as Array[StringName], true, HUNT], "确认后关开关：只续本档这次狩猎拜访")
	t.check(not f.visit_blocked(), "续得上：不拦出发")
	t.check(not (Pantheon.access(f.meta, f.faith_ready())["temples"] as Array).has(String(HUNT)), "局内可改信范围不因续接多出狩猎")
	var s := _depart(f, c, 81)
	if s == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	t.eq([s.selected_faith, P07HuntRun.mine(s)], [HUNT, true], "关着开关照原承诺出发：奉狩猎、这一趟带分标线索与试用")
	t.check(s.earth_trial.is_empty() and s.sun_run.is_empty(), "不借此开别的候选（大地试用、借明都没有）")
	_settle(f, s)
	t.eq([f.meta.visiting, f.meta.temples.has(HUNT), f.last_visited, Pantheon.chances(f.meta)], [&"", true, HUNT, 0], "打完：狩猎拜访结清、永久解锁，不多扣机会")
	var saved := f.meta.temples.duplicate()
	f._settle_run()
	t.eq([f.meta.temples, f.meta.visiting], [saved, &""], "再结算一次：什么也不动")
	t.eq([f.faith_ready(), f.god_open(HUNT), f.faith_choice()], [[] as Array[StringName], false, &""], "关着开关：已解锁的狩猎也不给新选择")
	t.check(f.meta.temples.has(HUNT), "解锁记录留着")
	f.settings.earth_trial = true
	f.settings.p07_faith_runs = true
	f.settings.p07_battle_coins = true
	f.settings.p07_encounter = true
	t.check(f.god_open(HUNT) and f.faith_choice() == HUNT and f.meta.visiting == &"", "重新打开：不用再拜访，沿用上回选择")
	Support.cleanup(PREFIX)


static func run_on_departure(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 开着开关的正常路线：拜访狩猎 → 出发奉狩猎、分标线索与试用照开 → 结算解锁；万神院之后照常选狩猎再出征")
	var c := _content()
	var f := _flow(c, true)
	t.check(f.visit_god(HUNT), "拜访狩猎")
	var s := _depart(f, c, 81)
	if s == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	t.eq([s.selected_faith, P07HuntRun.mine(s), P07HuntRun.clue_on(s)], [HUNT, true, true], "奉狩猎出发：分标线索开着")
	t.check((s.faith_temples as Array).is_empty(), "局内改信范围按开局（还没解锁 = 空）")
	_settle(f, s)
	t.check(f.meta.temples.has(HUNT) and f.meta.visiting == &"", "结算：狩猎解锁")
	t.check(f.choose_god(HUNT) and f.faith_choice() == HUNT, "之后照常选狩猎")
	var s2 := _depart(f, c, 82)
	t.check(s2 != null and s2.selected_faith == HUNT and (s2.faith_temples as Array).has(HUNT), "再出征：奉狩猎，局内可改信范围有狩猎")
	if s2 != null:
		_settle(f, s2)
	Support.cleanup(PREFIX)


static func run_blocked(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 拜访着狩猎但定义缺了：不靠续接强开，不让出发，拜访与机会照留；定义回来接着走")
	var c := _content()
	var f := _flow(c, true)
	t.check(f.visit_god(HUNT), "拜访狩猎")
	var keep := f.faith_defs
	var cut := keep.duplicate()
	cut.erase(HUNT)
	f.faith_defs = cut
	t.eq([f.faith_ready(), f.god_open(HUNT), f.visit_blocked()], [[] as Array[StringName], false, true], "定义缺了：不就绪、拦出发")
	t.check(f.begin_direct(c.chapter, 81) == null, "出发被拒")
	t.eq([f.meta.visiting, Pantheon.chances(f.meta), f.meta.temples.has(HUNT), f.run == null], [HUNT, 0, false, true], "拜访、已占的机会都在，没开局")
	f.faith_defs = keep
	var s := _depart(f, c, 81)
	t.check(s != null and s.selected_faith == HUNT, "定义回来：照原拜访出发")
	if s != null:
		_settle(f, s)
		t.check(f.meta.temples.has(HUNT), "结清")
	Support.cleanup(PREFIX)


static func run_no_hunt_no_finish(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 拜访着狩猎，那一局实际没奉狩猎出发：不结清狩猎拜访（别的神照旧）")
	var c := _content()
	var f := _flow(c, true)
	t.check(f.visit_god(HUNT), "拜访狩猎")
	var s := _depart(f, c, 81, func(r: RunState) -> void: r.selected_faith = &"")
	if s == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	_settle(f, s)
	t.eq([f.meta.visiting, f.meta.temples.has(HUNT), f.last_visited], [HUNT, false, &""], "无信者出发：狩猎拜访不结清、机会照占")
	Support.cleanup(PREFIX)


static func run_reload(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 局中关开关、存档读回：照开局身份继续，结算一次")
	var c := _content()
	var f := _flow(c, true)
	t.check(f.visit_god(HUNT), "拜访狩猎")
	var s := _depart(f, c, 81)
	if s == null:
		t.check(false, "开局")
		Support.cleanup(PREFIX)
		return
	t.check(f.save(), "局内存档")
	var g := _flow(c, false, true)
	t.check(g.continue_run() and g.run != null, "关着开关读回")
	if g.run == null:
		Support.cleanup(PREFIX)
		return
	t.eq([g.run.selected_faith, P07HuntRun.mine(g.run), g.meta.visiting], [HUNT, true, HUNT], "读回：奉狩猎、分标状态都在、拜访还在")
	_settle(g, g.run)
	t.eq([g.meta.visiting, g.meta.temples.has(HUNT), Pantheon.chances(g.meta)], [&"", true, 0], "结算一次：解锁，机会不变")
	Support.cleanup(PREFIX)


static func run_old_save(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 旧档：没有拜访事实不推定资格；只有开关开着、解锁过才能奉")
	var c := _content()
	var f := _flow(c, false)
	f.meta.temples.append(HUNT)
	f.meta.pantheon_choice = HUNT
	t.eq([f.god_open(HUNT), f.faith_choice()], [false, &""], "关着：记录里有狩猎也不奉")
	var s := _depart(f, c, 81)
	t.check(s != null and s.selected_faith == &"" and not P07HuntRun.mine(s), "出发：无信者，没有分标状态")
	if s != null:
		_settle(f, s)
	Support.cleanup(PREFIX)


static func run_panel(t: TestCase) -> void:
	t.begin("P07-L1-06 A2 · 万神院页：开关开着点狩猎 → 写「狩猎使用通用选牌，拆解后可试用分标」、能确认拜访；关着 → 「神殿尚未落成」、键灰；发现后有「已发现【分标】」偏好行")
	var c := _content()
	var f := _flow(c, true)
	var PP: GDScript = load("res://ui/game/pantheon_panel.gd")
	var view = PP.new()
	view.setup(f)
	view.select(HUNT)
	var note: Label = view.find_child("HuntVisitNote", true, false)
	t.check(note != null and note.text == P07PantheonPlay.tx("hunt_visit"), "开着：拜访前说明")
	t.check(not (view.find_child("Unlock", true, false) as Button).disabled and view.find_child("NotBuilt", true, false) == null, "开着：【确认拜访】能点")
	t.check(view.find_child("Chances", true, false) != null, "机会数照常在左边")
	f.settings.earth_trial = false
	f.settings.p07_faith_runs = false
	f.settings.p07_battle_coins = false
	f.settings.p07_encounter = false
	view.refresh()
	t.check(view.find_child("HuntVisitNote", true, false) == null and view.find_child("NotBuilt", true, false) != null and (view.find_child("Unlock", true, false) as Button).disabled, "关着：神殿尚未落成、键灰")
	t.check(not view.confirm() and f.meta.visiting == &"", "关着点确认：执行时重核，不扣机会")
	f.settings.earth_trial = true
	f.settings.p07_faith_runs = true
	f.settings.p07_battle_coins = true
	f.settings.p07_encounter = true
	t.check(view.find_child("HuntMemory", true, false) == null, "没发现：没有偏好行")
	f.meta.hunt_share = {"discovered": true, "prefer": false}
	view.refresh()
	var row: Control = view.find_child("HuntMemory", true, false)
	t.check(row != null, "发现了：偏好行")
	t.check(view.set_hunt_memory(true) and P07HuntRun.prefer(f.meta), "开偏好（另一次明确操作才存）")
	view.free()
	Support.cleanup(PREFIX)

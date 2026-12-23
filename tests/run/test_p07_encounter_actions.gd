## P07-L1-16 A1 the choice before a fight in a real run ([P07EncounterActions]): with the switch off the old 「退回」;
## on, ordinary and elite fixed battle points escape instead (other heroes by the chapter's chance 0..95, a failure
## starts the fight; Andreus free and sure), success stays on the point with the enemy (no step, no reward), challenge
## again or walk off (a new encounter), a second press / an old page / a read-back never rolls again; the shared
## chances are the ambush's uses (3/3, a rest +1 up to the cap, an old save keeps its count) and after the first real
## spend every normal upgrade opened from then on offers 「留一手」 (cap and left +1, one pick with the normal cards).
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const PREFIX := "p07_l116"
## The six dodge cards (A2: offered from the first upgrade as a preview, not taken until their effects are wired)
const SIX: Array[String] = ["light_step", "scurry", "momentum", "see_through", "seize", "case_mark"]
const SEVEN: Array[String] = ["keep", "light_step", "scurry", "momentum", "see_through", "seize", "case_mark"]


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "events", "characters", "hunter_defs", "buffs", "faiths"])


## Depart as [param who] with the P07 switch [param on]; stands on the first spawn
static func _begin(c: TestSupport.Content, who: StringName = &"andreus", on: bool = true) -> GameFlow:
	var f := Support.flow(c, PREFIX, 0.0)
	f.settings.earth_trial = on
	f.settings.p07_faith_runs = on
	f.settings.p07_battle_coins = on
	f.settings.p07_encounter = on
	var ch := CS._character(c, who)
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], ch, []) != null:
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(f.run.map.entry_ids[0])
			f.run.hooks.register(&"player_spec", func() -> CombatantSpec: return BattleCompiler.compile_board(null))
			return f
	return null


## The first unused point of [param type] with an enemy, not where the hero stands
static func _point(run: RunState, type: StringName = &"battle") -> MapNode:
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == type and EnemyKit.has_enemy(n.content) and not n.is_visited() and id != run.travel.current_id:
			return n
	return null


## Arrive on [param node] (moved there as by an event: the arrival happens, the fight waits) and show its page
static func _arrive(f: GameFlow, node: MapNode) -> void:
	f.run.relocate(MoveIntent.teleport(f.run.travel.current_id, node.id, 1))
	f.resume()


## Set the chapter's flee chance to [param chance] (the real node rules, a copy)
static func _flee(run: RunState, chance: float) -> void:
	var r := run.node_rules.duplicate() as NodeRules
	r.flee = {"chance": chance, "fail_vitality": 1}
	run.node_rules = r
	run.events.rules = r


## A JSON round trip of [param run] (the hero's skills joined back as the flow does when continuing)
static func _back(run: RunState) -> RunState:
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	if back != null and run.character != null:
		back.set_character(run.character)
	return back


static func _ledger(run: RunState) -> Dictionary:
	return P07EncounterActions.ledger(run)


static func run_off(t: TestCase) -> void:
	t.begin("P07-L1-16 · 开关关着：没有本趟记录，固定战点仍是原来的「退回」")
	var c := _content()
	var f := _begin(c, &"andreus", false)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	t.check(run.encounter_actions.is_empty() and not P07EncounterActions.on(run), "关着开局：不建记录")
	var node := _point(run)
	_arrive(f, node)
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "进普通战点：停在战前屏")
	t.eq(bool(f.escape_view()["shown"]), false, "不给「逃跑」")
	t.eq(f.retreat_reason(), "", "「退回」照旧能按（有上一步）")
	t.check(not run.to_dict().has("encounter_actions"), "存档不写这一键（旧档逐字节不变）")
	t.eq(bool(f.escape_battle()["ok"]), false, "直接调逃跑：关着不做")


static func run_andreus(t: TestCase) -> void:
	t.begin("P07-L1-16 · 安德烈乌斯：未偷即免费必逃，留在原点、敌人仍在；重复按、旧页、读档都不重来")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	t.eq(P07EncounterActions.chances(run), Vector2i(3, 3), "新趟随机应变 3/3（偷袭的次数）")
	var node := _point(run)
	var steps := run.travel.clock.total
	var coins := run.wallet.balance if run.wallet != null else 0
	_arrive(f, node)
	steps = run.travel.clock.total
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "进战点：战前屏")
	var v := f.escape_view()
	t.eq([bool(v["shown"]), String(v["act"]), int(v["pct"]), bool(v["sure"]), String(v["why"])], [true, L.A_FREE, 100, true, ""],
		"「逃跑 100%」免费必逃")
	t.check(f.retreat_reason() != "", "「退回」让位给「逃跑」")
	var enc1 := int(v["enc"])
	var res := f.escape_battle(v)
	t.eq([bool(res["ok"]), String(res["outcome"]), bool(res["replay"])], [true, L.O_STAY, false], "逃掉了：留在原点")
	t.check(run.events.pending_battle.is_empty(), "等着的一场清掉")
	t.eq(f.screen, GameFlow.Screen.MAP, "回到地图")
	t.eq(P07EncounterActions.stay_node(run), node, "人站在原点：「已脱身 · 敌人仍在」")
	t.eq([node.is_visited(), EnemyKit.has_enemy(node.content)], [false, true], "点没用过、敌人还在")
	t.eq(run.travel.clock.total, steps, "逃跑不走一步")
	t.eq(run.wallet.balance if run.wallet != null else 0, coins, "不给钱")
	t.eq(int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0)), 0, "不算打了一场")
	t.eq(P07EncounterActions.chances(run), Vector2i(3, 3), "不耗随机应变")
	# second press of the same page
	var again := f.escape_battle(v)
	t.eq([bool(again["ok"]), bool(again["replay"]), String(again["outcome"])], [true, true, L.O_STAY], "同一页再按：只回第一次的结果")
	t.eq(int(L.enc(_ledger(run))["no"]), enc1, "不新开接敌")
	# read back
	var back := _back(run)
	t.check(back != null, "读得回来")
	if back != null:
		t.eq(P07EncounterActions.stay_node(back) != null, true, "读档：仍站在原点、不弹战前屏")
		t.eq(back.encounter_actions["ledger"], run.encounter_actions["ledger"], "读档：记录一致")
	# challenge again: a new encounter
	t.eq(f.rechallenge(), "", "「再次挑战」")
	t.eq(f.screen, GameFlow.Screen.PREBATTLE, "又到战前屏")
	var v2 := f.escape_view()
	t.eq(int(v2["enc"]), enc1 + 1, "新一次接敌（编号加一）")
	var old := f.escape_battle(v)
	t.eq([bool(old["ok"]), String(old["why"])], [false, L.X_STALE], "上一次接敌的旧确认：过期，什么都不变")
	t.check(not run.events.pending_battle.is_empty(), "这一场还等着")
	# no chances left: still free
	run.skills.uses_left[String(P07EncounterActions.AMBUSH)] = 0
	var v3 := f.escape_view()
	t.eq([String(v3["why"]), int(v3["pct"])], ["", 100], "随机应变用完：免费必逃照样能按")
	t.eq(String(f.escape_battle(v3)["outcome"]), L.O_STAY, "照样逃掉")
	# walk off and come back
	var nb := -1
	for id in run.travel.available_moves():
		nb = id
		break
	t.check(nb >= 0, "原点有路可走（不要求有上一步）")
	if nb >= 0:
		run.step_to(nb)
		f.resume()
		Support.settle(f)
		t.eq([P07EncounterActions.stay_node(run), L.stage(_ledger(run))], [null, L.ST_NONE], "走开：这次接敌结束")
		t.check(run.travel.available_moves().has(node.id), "能走回原点")
		if run.travel.available_moves().has(node.id):
			run.step_to(node.id)
			f.resume()
			t.check(not run.events.pending_battle.is_empty() and int(L.enc(_ledger(run))["no"]) == enc1 + 2, "再走进来：仍要处理敌人，又一次新接敌")


static func run_other(t: TestCase) -> void:
	t.begin("P07-L1-16 · 其他角色：章节逃跑率 0～95 试一次，失败直接开战，判定和重按一致")
	var c := _content()
	var f := _begin(c, &"brutus")
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	t.eq(P07EncounterActions.chances(run), Vector2i.ZERO, "没有偷袭：没有随机应变")
	var node := _point(run)
	_arrive(f, node)
	var v := f.escape_view()
	var base := P07ActionChoice.flee_pct(run.node_rules.flee_chance(), run.buff_context().flee_bonus)
	t.eq([bool(v["shown"]), String(v["act"]), int(v["pct"]), bool(v["sure"])], [true, L.A_FLEE, base, false], "「逃跑 N%」按章节基础 + 当前加成")
	_flee(run, 0.0)
	v = f.escape_view()
	t.eq(int(v["pct"]), 0, "0%：照样能试")
	var res := f.escape_battle(v)
	t.eq([bool(res["ok"]), String(res["outcome"]), int(res["pct"])], [true, L.O_BATTLE, 0], "没逃掉：直接开战")
	t.check(res["roll"] >= 0 and res["roll"] <= 99, "掷了一次 0～99")
	t.check(node.is_visited() and run.events.pending_battle.is_empty(), "这一场打了（点用过）")
	t.eq(int(run.tally.get("battles_won", 0)) + int(run.tally.get("battles_lost", 0)), 1, "只打了一场")
	t.eq(L.stage(_ledger(run)), L.ST_NONE, "打完：这次接敌结束")
	Support.settle(f)
	# 95 cap and the roll
	var n2 := _point(run)
	_flee(run, 1.4)
	_arrive(f, n2)
	var v2 := f.escape_view()
	t.eq(int(v2["pct"]), 95, "封顶 95%")
	var r2 := f.escape_battle(v2)
	var stay := String(r2["outcome"]) == L.O_STAY
	t.eq(stay, int(r2["roll"]) < 95, "判定 = 掷数严格小于成功率")
	t.check(stay, "这一掷（%d）逃掉了" % int(r2["roll"]))
	if stay:
		var r3 := f.escape_battle(v2)
		t.eq([bool(r3["replay"]), int(r3["roll"]), String(r3["outcome"])], [true, int(r2["roll"]), L.O_STAY], "重按：原样回同一掷，不重掷")


static func run_points(t: TestCase) -> void:
	t.begin("P07-L1-16 · 范围：普通与精英固定战点；核心、搜索遭遇、伏击不给")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	var elite := _point(run, &"elite")
	t.check(elite != null, "图上有精英点")
	if elite != null:
		_arrive(f, elite)
		t.eq(bool(f.escape_view()["shown"]), true, "精英点：给「逃跑」")
		f.escape_battle()
		f.rechallenge()
		f.start_battle()
		Support.settle(f)
	var node := _point(run)
	run.events.pending_battle = {"node": node.id, "type": "battle", "content": node.content.duplicate(true), "kind": "search"}
	t.eq(bool(f.escape_view()["shown"]), false, "搜索遭遇：沿原流程，不给")
	run.events.pending_battle = {}
	var core := _point(run, &"core")
	t.check(core != null, "图上有核心点")
	if core != null:
		run.events.pending_battle = {"node": core.id, "type": "core", "content": core.content.duplicate(true), "kind": "node"}
		t.eq([bool(f.escape_view()["shown"]), P07EncounterActions.fixed(run, core, "node")], [false, false], "核心点：不给")
		run.events.pending_battle = {}


static func run_pool(t: TestCase) -> void:
	t.begin("P07-L1-16 · 共享次数：偷袭的次数，实付记账；休息补 1 到当前上限；上限存读；旧档沿用")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	var sk := run.skills
	var A := P07EncounterActions.AMBUSH
	t.eq([sk.uses_of(A), sk.cap_of(A), sk.spent_of(A)], [3, 3, 0], "3/3，没花过")
	t.eq(run.use_skill(A), "", "偷袭用一次")
	t.eq([P07EncounterActions.chances(run), sk.spent_of(A)], [Vector2i(2, 3), 1], "2/3，实付 1")
	sk.on_rest()
	t.eq(P07EncounterActions.chances(run), Vector2i(3, 3), "休息补 1")
	sk.on_rest()
	t.eq(P07EncounterActions.chances(run), Vector2i(3, 3), "满额休息：不补、不攒")
	t.check(sk.raise_cap(A, 1), "上限加一")
	t.eq(P07EncounterActions.chances(run), Vector2i(4, 4), "4/4")
	sk.spend_use(A)
	sk.spend_use(A)
	sk.on_rest()
	t.eq([P07EncounterActions.chances(run), sk.spent_of(A)], [Vector2i(3, 4), 3], "讨个价那种只扣次数也算实付；休息补到 3/4")
	var d := sk.to_dict()
	var back := RunSkills.new()
	back.setup(null, sk.defs)
	back.restore(d)
	t.eq([back.uses_of(A), back.cap_of(A), back.spent_of(A)], [3, 4, 3], "存读：剩余、上限、实付都在（不压回 3）")
	var old := RunSkills.new()
	old.setup(null, sk.defs)
	old.restore({"uses": {"ambush": 1}})
	t.eq([old.uses_of(A), old.cap_of(A), old.spent_of(A)], [1, 3, 0], "旧档：剩 1 即 1/3，没有实付记录")
	run.encounter_actions.erase("ledger")
	sk.uses_left[String(A)] = 1
	var led := _ledger(run)
	t.eq([int(led["left"]), int(led["cap"]), int(led["first_spend_up"])], [1, 4, -1], "没有次数账的记录：按现有剩余起账，不倒推实付")


## Raise the level until a normal pick is on show (taking the first card of any other pick on the way)
static func _normal_pick(lv: LevelModule) -> String:
	for _i in 40:
		if lv.pending() <= 0:
			lv.gain(float(lv.rules().total_for(lv.level() + 1)) - lv.xp + 0.001, &"test")
		var id := P07EncounterActions.up_id(lv)
		if id != "":
			return id
		lv.pick(0)
	return ""


static func run_keep(t: TestCase) -> void:
	t.begin("P07-L1-16 · 「留一手」：首次实付后新开的普通升级才给；和普通牌合选一张；1/3 经三次到 4/6；跳过、旧页、质变")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	var lv := LevelModule.of(run)
	var A := P07EncounterActions.AMBUSH
	var first := _normal_pick(lv)
	t.check(first != "", "升到一次普通选牌")
	t.eq(P07EncounterActions.role_offer(lv), SIX, "还没花过：不给「留一手」，六张闪避牌从第一次升级起就在")
	t.eq(run.use_skill(A), "", "实付一次（偷袭）")
	t.eq(P07EncounterActions.role_offer(lv), SIX, "花之前已开的这一次：仍不给（不重开）")
	var taken := lv.taken.duplicate()
	P07EncounterActions.note_generic(lv, 0)
	var gen := lv.pick(0)
	var rec: Dictionary = (_ledger(run)["ups"] as Dictionary)[first]
	t.eq([String(rec["state"]), String(rec["pick"])], ["picked", String(gen)], "选普通牌：账里记下这一次选了哪张")
	t.check(lv.taken.size() >= taken.size(), "普通牌照常生效")
	run.skills.uses_left[String(A)] = 1
	var seen: Array = []
	for i in 3:
		var id := _normal_pick(lv)
		var offer := P07EncounterActions.role_offer(lv)
		t.eq(offer, SEVEN, "第 %d 次新开的普通升级：给「留一手」和六张" % (i + 1))
		var done_before := lv.picks_done
		var taken_n := lv.taken.size()
		t.eq(P07EncounterActions.take(lv, id, "keep"), "", "拿「留一手」")
		t.eq([lv.picks_done, lv.taken.size()], [done_before + 1, taken_n], "这一次算选过，不发普通牌")
		t.eq(P07EncounterActions.take(lv, id, "keep"), P07EncounterActions.X_STALE, "旧页再拿：这一次已经过去")
		seen.append(P07EncounterActions.chances(run))
	t.eq(seen, [Vector2i(2, 4), Vector2i(3, 5), Vector2i(4, 6)], "1/3 → 2/4 → 3/5 → 4/6")
	t.eq(int(_ledger(run)["keep"]), 3, "份数 3")
	# skip
	run.faith_skips = 1
	var sid := _normal_pick(lv)
	P07EncounterActions.role_offer(lv)
	var before := P07EncounterActions.chances(run)
	var up := P07EncounterActions.up_id(lv)
	t.check(P07FaithlessRun.skip(lv), "原系统允许跳过")
	P07EncounterActions.note_skip(run, up)
	t.eq([P07EncounterActions.chances(run), String(((_ledger(run)["ups"] as Dictionary)[sid] as Dictionary)["state"])], [before, "skipped"],
		"跳过：不扣随机应变，记一次跳过")
	_normal_pick(lv)
	t.eq(P07EncounterActions.role_offer(lv), SEVEN, "下一次照常给")
	# read back keeps the offer and the counts
	var back := _back(run)
	t.check(back != null, "读得回来")
	if back != null:
		t.eq([P07EncounterActions.role_offer(LevelModule.of(back)), P07EncounterActions.chances(back)], [SEVEN, P07EncounterActions.chances(run)],
			"读档：同一次升级、同样的余量与上限，不重发")
	# qual picks never
	for _i in 40:
		if lv.current_pick().get("qual", false):
			break
		if lv.pending() <= 0:
			lv.gain(float(lv.rules().total_for(lv.level() + 1)) - lv.xp + 0.001, &"test")
			continue
		lv.pick(0)
	t.check(bool(lv.current_pick().get("qual", false)), "走到质变位")
	if bool(lv.current_pick().get("qual", false)):
		t.eq([P07EncounterActions.up_id(lv), P07EncounterActions.role_offer(lv)], ["", [] as Array[String]], "质变位：不插角色牌")
	# other hero / switch off
	var fb := _begin(c, &"brutus")
	var lb := LevelModule.of(fb.run)
	_normal_pick(lb)
	t.eq(P07EncounterActions.role_offer(lb), [] as Array[String], "别的角色：没有（没有随机应变）")
	var fo := _begin(c, &"andreus", false)
	var lo := LevelModule.of(fo.run)
	fo.run.use_skill(A)
	_normal_pick(lo)
	t.eq(P07EncounterActions.role_offer(lo), [] as Array[String], "开关关着：没有")


static func run_preview(t: TestCase) -> void:
	t.begin("P07-L1-16 A2 · 六张闪避牌：首次升级起同列（L1-18 A2 起可拿、占这次选牌）；轻步满层、游走/踩点三份后不再出；交给 L1-18 的快照")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	var lv := LevelModule.of(run)
	var id := _normal_pick(lv)
	t.eq(P07EncounterActions.role_offer(lv), SIX, "第一次普通升级：六张都在")
	var face := P07EncounterActions.card_face(run, "light_step")
	t.eq([String(face["name"]), bool(face["live"])], [P07EncounterActions.tx("light_step"), true], "牌面：名字 + 可选（L1-18 A2 接上实战）")
	t.eq(String(face["body"]), C.text("p_light_step", UiText.lang) % [1, 2], "轻步预览从安德鲁斯自带的 1 层起算：1 → 2")
	var done := lv.picks_done
	t.eq(P07EncounterActions.take(lv, id, "light_step"), "", "L1-18 A2：轻步拿得了")
	t.eq([lv.picks_done, int((_ledger(run)["cards"] as Dictionary).get("light_step", 0))], [done + 1, 1], "占这次选牌，记一份")
	t.eq(P07EncounterActions.take(lv, id, "scurry"), P07EncounterActions.X_STALE, "这次已选过：同一页再拿不了")
	_normal_pick(lv)
	t.eq(String(P07EncounterActions.card_face(run, "light_step")["body"]), C.text("p_light_step", UiText.lang) % [2, 3], "下一次：2 → 3")
	t.check(bool(P07EncounterActions.card_face(run, "keep")["live"]), "「留一手」可选")
	t.eq(P07EncounterActions.opening_base(run), 1, "开场闪避基数 = 安德鲁斯自带 1")
	# copies seeded as L1-18 would grant them: light step full at 1 + 7, scurry and case the mark at three
	var s := _ledger(run)
	s["cards"] = {"light_step": 7, "scurry": 3, "case_mark": 3, "momentum": 5}
	run.encounter_actions["ledger"] = s
	var id2 := P07EncounterActions.up_id(lv)
	P07EncounterActions.note_generic(lv, 0)
	lv.pick(0)
	_normal_pick(lv)
	t.check(P07EncounterActions.up_id(lv) != id2, "又一次普通升级")
	t.eq(P07EncounterActions.role_offer(lv), ["momentum", "see_through", "seize"] as Array[String],
		"轻步满 8 层、游走和踩点三份：不再出；借势可重复")
	var snap := P07EncounterActions.cards_snapshot(run)
	t.eq([int((snap["counts"] as Dictionary)["momentum"]), int((snap["ups"] as Array).size())], [5, 2], "快照：份数和开过角色牌的每次升级")
	t.eq(String(((snap["ups"] as Array)[0] as Dictionary)["state"]), C.UP_PICKED, "快照：第一次选了角色牌")
	var fb := _begin(c, &"brutus")
	t.eq(P07EncounterActions.opening_base(fb.run), 0, "别的角色：没有自带的开场闪避")


## A steal hand on the encounter open now (what L1-17's page will send)
static func _hand(run: RunState, input: String, req: String, empty: bool = false) -> Dictionary:
	var h := P07EncounterActions.handoff(run)
	return P07EncounterActions.steal(run, {"req": req, "enc": int(h["enc"]), "ver": int(h["ver"]), "hand": int(h["hand"]),
		"input": input, "empty": empty, "item": "knife", "cells": 2})


static func run_steal(t: TestCase) -> void:
	t.begin("P07-L1-16 A2 · 交给 L1-17：偷中实付 1，拿完回页后「溜走」耗 1 必脱身、偷袭关；偷空不扣；失手被抓：没有逃跑和偷袭")
	var c := _content()
	var f := _begin(c)
	if f == null:
		t.check(false, "开得了局")
		return
	var run := f.run
	var A := P07EncounterActions.AMBUSH
	var node := _point(run)
	_arrive(f, node)
	t.eq(P07EncounterActions.ambush_why(run), "", "没偷过：偷袭照常")
	var h := P07EncounterActions.handoff(run)
	t.eq([String(h["stage"]), int(h["hand"]), int(h["stolen"]), int(h["left"]), int(h["stay"])], [L.ST_ARRIVE, 1, 0, 3, -1], "交接：刚接敌、第 1 手")
	var res := _hand(run, L.IN_HIT, "s:1")
	t.eq([String(res["outcome"]), int(res["cost"]), run.skills.uses_of(A), run.skills.spent_of(A)], [L.O_PICK, 1, 2, 1], "偷中：实付 1，进挑选")
	t.eq(P07EncounterActions.escape_view(run)["shown"], false, "挑选中：页上不给逃跑")
	var again := _hand(run, L.IN_HIT, "s:1")
	t.eq([bool(again["replay"]), run.skills.uses_of(A)], [true, 2], "同一请求再发：只回第一次，不再扣")
	t.eq([P07EncounterActions.took(run), P07EncounterActions.tidied(run)], ["", ""], "拿走、整理完：回到战前页")
	var v := f.escape_view()
	t.eq([bool(v["shown"]), String(v["act"]), int(v["pct"]), int(v["cost"])], [true, L.A_SLIP, 100, 1], "偷过：「溜走」必脱身，耗 1")
	t.eq(P07EncounterActions.ambush_why(run), L.text(L.X_STOLEN, UiText.lang), "偷过：这次不能偷袭")
	var out := f.escape_battle(v)
	t.eq([String(out["outcome"]), run.skills.uses_of(A), run.skills.spent_of(A)], [L.O_STAY, 1, 2], "溜走：留在原点，再扣 1")
	t.eq(P07EncounterActions.stay_node(run), node, "敌人仍在")
	# a missed hand: caught, the fight is the only way
	t.eq(f.rechallenge(), "", "再次挑战：新接敌")
	t.eq(int(P07EncounterActions.handoff(run)["hand"]), 2, "同一敌人第 2 手")
	var miss := _hand(run, L.IN_MISS, "s:2")
	t.eq([String(miss["outcome"]), run.skills.uses_of(A)], [L.O_FORCED, 0], "失手：照样扣 1，被抓")
	t.eq(P07EncounterActions.escape_view(run)["shown"], false, "被抓：没有逃跑")
	t.eq(P07EncounterActions.ambush_why(run), L.text(L.X_FORCED, UiText.lang), "被抓：没有偷袭")
	var back := _back(run)
	t.check(back != null, "读得回来")
	if back != null:
		t.eq([String(P07EncounterActions.handoff(back)["stage"]), back.skills.uses_of(A)], [L.ST_FORCED, 0], "读档：仍被抓、次数不回")
	# another run: this enemy has nothing legal to take
	var f2 := _begin(c)
	var run2 := f2.run
	_arrive(f2, _point(run2))
	var empty := _hand(run2, "", "e:1", true)
	t.eq([String(empty["why"]), String(P07EncounterActions.handoff(run2)["stage"]), run2.skills.uses_of(A)], [L.X_EMPTY, L.ST_ARRIVE, 3],
		"偷空：不扣次数、不掷骰，还在战前页")
	t.eq(String(_hand(run2, L.IN_HIT, "e:2")["why"]), L.X_EMPTY, "记住这个敌人偷不到：再按直接说明，不扣")
	t.eq(String(f2.escape_view()["act"]), L.A_FREE, "没偷到：仍是免费必逃")

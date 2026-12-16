## P07-L1-08 A2 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，出生点 7，候选开关开，出发页点「无信者」）。
## 6 级位拿暗记、12 级位拿抢先一步 → 16、15 给 26（狂战士）留两记 → 右包换上棍棒（首动 2.4 秒）。
## 先在 26 的战前用真实的削减代码算 200 血样例：直走 140、两侧绕行 120、两侧加抢先 140；
## 再在 26 的战前屏：取消（什么都不动）→ 选棍棒后换下它再确认（不行、不扣次）→ 放回去确认两次（只开一场、只扣一次）：
## 削 30%（20 + 两记 10，一次取整）、棍棒第一次出手 2.4 → 0.9 秒、战记写这一句。随后 27：次数用完不行 → 休息补一次 → 抢先 25%。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const A1 := preload("res://tests/ui/test_p07_andreus_rush_run_flow.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const PREFIX := "p07_andreus_rush_run_rush"
const BERSERKER := 26
const MAGE := 27
const RIGHT_BAG := Vector2i(3, 0)
const CLUB_AT := Vector2i(4, 0)


static func _fp(sec: float) -> int:
	return StatMath.from_float(sec)


## [param level] 级位点 [param cid]
static func _take_at(t: TestCase, g: Node, level: int, cid: String) -> bool:
	var run: RunState = g.flow.run
	L4._to_level(LevelModule.of(run), level)
	var map = g.base()
	map.show_level_pick()
	L4._past_normals(map.level_pick_panel())
	var panel: LevelPickPanel = map.level_pick_panel()
	var card: Button = panel.find_child("Own_" + cid, true, false) as Button if panel != null else null
	t.check(card != null, "%d 级质变位摆着 %s" % [level, cid])
	if card == null:
		return false
	card.pressed.emit()
	if map.level_pick_open():
		map.close_level_pick()
	return P07FaithlessRun.chosen(run).has(cid)


## 右包里的东西都拿下来，换上一根棍棒（2×3，首动 2.4 秒）。返回棍棒（放不下 = null）
static func _club(run: RunState) -> ItemInstance:
	var bag := run.board.bag_at(RIGHT_BAG)
	for x in range(3, 6):
		for y in range(0, 3):
			var uid := run.board.cell_uid(Vector2i(x, y))
			if uid > 0 and uid != bag:
				run.board.remove(uid)
	var club := ItemInstance.create(run.items.get_def(&"club"))
	return club if run.board.place(club, CLUB_AT) else null


static func _tough(run: RunState) -> void:
	var tough := run.player_baseline.duplicate() as CombatantBaseline     # 测试控制：只抬生命上限，路上的仗打得过；削减、偷袭、计时都不碰
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough


## 200 血的对手（构造）
static func _foe() -> CombatantSpec:
	var foe := CombatantSpec.new()
	foe.max_hp = _fp(200.0)
	return foe


static func frame_rush(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-08 A2 · 正式路线：两记 + 抢先削 30% 一次取整、棍棒首动 2.4 → 0.9 秒、只扣一次；取消、换装失效、重复确认、无余次、休息补次")
	var g := A1._depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	t.check(flow.pick_spawn(A1.ENTRY), "出生点 %d" % A1.ENTRY)
	_tough(run)
	A1._walk(t, flow, 17)
	t.check(_take_at(t, g, 6, P07AndreusRushRun.MARKS), "6 级位拿暗记")
	t.check(_take_at(t, g, 12, P07AndreusRushRun.RUSH), "12 级位拿抢先一步")
	t.check(P07AndreusRushRun.rush_held(run) and P07AndreusRushRun.held(run), "两张都拿着")
	for id in [16, 15]:
		A1._walk(t, flow, id)
	t.eq(A1._marks(run).get(BERSERKER, []), [16, 15], "26 两记（16、15 两个方向）")
	var club := _club(run)
	t.not_null(club, "右包换上棍棒")
	if club == null:
		L4._free(g)
		return
	var pre = A1._pre(t, g, BERSERKER)
	if pre == null:
		L4._free(g)
		return
	# 200 血样例：直走走的是偷袭技能本身；两侧绕行、两侧加抢先走 [method P07AndreusRushRun.before_battle]（开战钩子里的那一份），算完把账放回去
	var n26 := run.map.get_node(BERSERKER)
	var keep := run.andreus_rush.duplicate(true)
	var me := run.compile_player(true)
	var plain := _foe()
	run.skills.armed.append(String(O.AMBUSH))
	run.skills.prepare_battle(me, plain)
	var marked := _foe()
	run.skills.armed.append(String(O.AMBUSH))
	var got_m := P07AndreusRushRun.before_battle(run, me, marked, &"battle", n26)
	run.skills.armed.clear()
	run.andreus_rush = keep.duplicate(true)
	var rushed := _foe()
	var me2 := run.compile_player(true)
	var rules_before := me2.set_rules.size()
	P07AndreusRushRun.arm(run, club.uid)
	run.skills.armed.append(String(O.AMBUSH))
	var got_r := P07AndreusRushRun.before_battle(run, me2, rushed, &"battle", n26)
	run.skills.armed.clear()
	run.andreus_rush = keep.duplicate(true)
	t.eq([StatMath.to_int(plain.max_hp), StatMath.to_int(marked.max_hp), StatMath.to_int(rushed.max_hp)], [140, 120, 140], "200 血：直走 140、两侧绕行 120、两侧加抢先 140")
	t.eq([int(got_m["pct"]), int(got_r["pct"]), int(got_r["rush"])], [40, 30, club.uid], "两记 40%；两记加抢先 30%（20 + 10），抢先的是棍棒")
	var fx := P07AndreusOpenerEffect.of(me2.set_rules.back() as AbilityRule) if me2.set_rules.size() == rules_before + 1 else null
	t.check(fx != null and fx.rush_uid == club.uid and not fx.prep and fx.feint_uid == 0, "抢先时玩家多挂一条开场规则：只管棍棒首动")
	# 战前屏：键、选择那一块
	var uses := run.skills.uses_of(O.AMBUSH)
	t.not_null(pre.rush_button(), "偷袭键旁边有「抢先一步」")
	var pick: P07AndreusRushRunPick = pre.open_rush_pick()
	t.not_null(pick, "按下弹选武器")
	if pick == null:
		L4._free(g)
		return
	t.check(pick.text().contains(P07AndreusRushRun.tx("lead") % [30, TextTemplate.num(O.RUSH_SEC)]) and pick.text().contains(P07AndreusRushRun.tx("plain") % 40),
		"写明：抢先削 30%、提前 1.5 秒；不抢先削 40%")
	var club_key := pick.find_child("RushWeapon_%d" % club.uid, true, false) as Button
	t.check(club_key != null and not club_key.disabled, "棍棒能选")
	t.check((pick.data["rows"] as Array).all(func(r: Dictionary) -> bool: return P07AndreusRushRun.weapon_text(String(r["why"])) != "" or String(r["why"]) == ""), "每件写得出能不能选")
	# 取消：关掉，什么都不动
	pre.close_rush_pick()
	t.eq([pre.rush_pick(), run.skills.uses_of(O.AMBUSH), run.events.pending_battle.is_empty(), run.andreus_rush.has("rush")], [null, uses, false, false], "关闭：不扣次、仗还等着、没定抢先")
	# 换装失效：选了棍棒、确认前把它拿下来
	pick = pre.open_rush_pick()
	pick.select(club.uid)
	var off := run.board.remove(club.uid)
	t.eq(pre.rush(club.uid), P07AndreusRushRun.tx("x_weapon") % P07AndreusRushRun.tx("w_no_item"), "棍棒拿下来后再确认：不行，写原因")
	t.eq([run.skills.uses_of(O.AMBUSH), run.events.pending_battle.is_empty(), run.andreus_rush.has("rush"), run.skills.armed.is_empty()], [uses, false, false, true], "不扣次、不开战、不立旗")
	t.check(pick.text().contains(P07AndreusRushRun.tx("w_no_item")), "原因写回那一块")
	t.check(run.board.place(off, CLUB_AT), "棍棒放回去")
	pre.close_rush_pick()
	# 确认两次：只开一场、只扣一次
	pick = pre.open_rush_pick()
	pick.select(club.uid)
	var sent := [0]
	pick.submitted.connect(func(_uid: int) -> void: sent[0] += 1)
	var seen := []
	run.events.battle_finished.connect(func(_n: MapNode, result: BattleResult, _won: bool) -> void: seen.append(result))
	var foe_hp: int = run.events.pending_battle_spec().max_hp
	pick.confirm()
	pick.confirm()
	t.eq([sent[0], seen.size()], [1, 1], "按两次「抢先偷袭」：只发一次、只打一场")
	t.eq(run.skills.uses_of(O.AMBUSH), uses - 1, "偷袭只扣一次")
	t.eq(flow.rush_battle(club.uid), UiText.t("pre.no_battle"), "打完再确认：没有等着的仗")
	t.eq(run.skills.uses_of(O.AMBUSH), uses - 1, "再确认不扣")
	var last: Dictionary = run.andreus_rush.get("last", {})
	t.eq([int(last.get("node", -1)), int(last.get("used", -1)), int(last.get("pct", -1)), int(last.get("rush", -1))], [BERSERKER, 2, 30, club.uid], "这一场：两记、共削 30%、抢先棍棒")
	var fought: CombatantSpec = run.events.last_battle.get("enemy", null)
	t.eq(fought.max_hp if fought != null else -1, A1._hand(foe_hp, 30), "对手生命上限 %d → 按 30%% 一次取整（手算 %d）" % [foe_hp, A1._hand(foe_hp, 30)])
	t.eq(A1._marks(run).get(BERSERKER, []), [], "26 的记用掉")
	if seen.is_empty():
		L4._free(g)
		return
	var result: BattleResult = seen[0]
	var lines := O.lines_of(result.log).filter(func(r: Dictionary) -> bool: return String(r["act"]) == "rush")
	t.eq(lines.size(), 1, "战斗里抢先一次")
	if not lines.is_empty():
		t.eq([int(lines[0]["uid"]), int(lines[0]["from"]), int(lines[0]["to"])], [club.uid, _fp(2.4), _fp(0.9)], "棍棒第一次出手 2.4 → 0.9 秒")
	var fires: Array = []
	for e in result.log:
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and e.get_int(&"uid") == club.uid:
			fires.append(e.time)
	t.check(fires.size() >= 2 and int(fires[0]) == _fp(0.9) and int(fires[1]) - int(fires[0]) >= _fp(2.4),
		"棍棒实际 0.9 秒出手，下一下至少隔 2.4 秒（%s）" % [fires.slice(0, 3).map(func(x: int) -> float: return StatMath.to_float(x))])
	var said := BattleNarrator.lines(result, ["me", "foe"], [{club.uid: Names.of_item(club)}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	var want := P07AndreusRushRunText.tx("rush") % [Names.of_item(club), "2.4", "0.9"]
	t.check(said.any(func(l: String) -> bool: return l.ends_with(want)), "战记开场写：%s" % want)
	Support.settle(flow)
	# 27：次数用完 → 不行；休息补一次 → 抢先 25%
	run.skills.uses_left[String(O.AMBUSH)] = 0
	var pre2 = A1._pre(t, g, MAGE)
	if pre2 == null:
		L4._free(g)
		return
	var pick2: P07AndreusRushRunPick = pre2.open_rush_pick()
	t.check(pick2 != null and pick2.text().contains(P07AndreusRushRun.tx("x_no_use")) and pick2.find_child("RushConfirm", true, false) == null, "没有偷袭次数：写原因、没有确认键")
	t.eq(flow.rush_battle(club.uid), P07AndreusRushRun.tx("x_no_use"), "硬确认也不行")
	t.eq(run.events.pending_battle.is_empty(), false, "仗还等着")
	pre2.close_rush_pick()
	run.skills.on_rest()
	t.eq(run.skills.uses_of(O.AMBUSH), 1, "休息点补一次")
	pick2 = pre2.open_rush_pick()
	t.check(pick2 != null and pick2.find_child("RushConfirm", true, false) != null, "补了以后能确认")
	var foe2: int = run.events.pending_battle_spec().max_hp
	pick2.select(club.uid)
	pick2.confirm()
	var last2: Dictionary = run.andreus_rush.get("last", {})
	t.eq([int(last2.get("node", -1)), int(last2.get("used", -1)), int(last2.get("pct", -1)), run.skills.uses_of(O.AMBUSH)], [MAGE, 1, 25, 0], "27：一记加抢先 25%，用掉补的那一次")
	var fought2: CombatantSpec = run.events.last_battle.get("enemy", null)
	t.eq(fought2.max_hp if fought2 != null else -1, A1._hand(foe2, 25), "对手生命上限按 25% 一次取整")
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_without(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-08 A2 · 对照：只拿暗记不拿抢先 → 战前屏没有「抢先一步」，确认被拒、不扣次")
	var g := A1._depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(A1.ENTRY)
	_tough(run)
	t.check(_take_at(t, g, 6, P07AndreusRushRun.MARKS), "6 级位拿暗记")
	var pre = A1._pre(t, g, BERSERKER)
	if pre == null:
		L4._free(g)
		return
	t.check(pre.rush_button() == null and pre.open_rush_pick() == null, "没有「抢先一步」键")
	var uses := run.skills.uses_of(O.AMBUSH)
	var any_uid: int = run.board.items()[0].uid if not run.board.items().is_empty() else 0
	t.eq(flow.rush_battle(any_uid), P07AndreusRushRun.tx("x_not_held"), "直接确认：还没拿到这张牌")
	t.eq([run.skills.uses_of(O.AMBUSH), run.events.pending_battle.is_empty()], [uses, false], "不扣次、仗还等着")
	L4._free(g)
	Support.cleanup(PREFIX)

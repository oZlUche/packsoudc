## P07-L1-07 A1 正式流程（Godot 4.7.1，安德烈乌斯，种子 38，候选开关开）：出发页点「无信者」→ 升到 6 级 → 地图上的选牌窗：
## 2～6 级普通牌照原样 → 6 级质变位摆出藏身 → 点藏身占这一位。然后同一张图离出生点最近的同一处战斗点打三遍（三趟出发、选牌都一样，只差背包）：
## A 起手原样（右包没有整块 2×2）；B 右包丢一卷绷带、小刀横过来，留出一块 2×2（藏身生效）；
## C 同 B，再把一件不进战斗的 1×1 放进那块空位（藏身不生效）。B、C 同一个敌人、同一刻挨第一下，生命账只差抵消的那一下。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const PREFIX := "p07_andreus_scout_run"
const SEED := 38
const ENTRY := 7
## 起手右包：小刀竖在 (4,0)～(4,1)，绷带在 (5,0)；(5,1)、(4,2)、(5,2) 空
const KNIFE_AT := Vector2i(4, 0)
const BANDAGE_AT := Vector2i(5, 0)
const HOLE := Vector2i(4, 1)


static func _depart(root: Window) -> Node:
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	flow.settings.earth_trial = true
	var fac := Pantheon.faction()
	if fac != null:
		flow.meta.commissions.arrived[String(fac.id)] = 1
	flow.new_run()
	var setup = g.base()
	if not setup.choose_god(&""):
		return g
	Formal.depart(g, SEED)
	return g


## 出发、升到 6 级、在选牌窗里点藏身；返回 {g, run} 或 {}（断言已写）
static func _take_hide(t: TestCase, root: Window, tag: String) -> Dictionary:
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	t.check(run != null and P07FaithlessRun.why(run) == "", "%s：安德烈乌斯明确无信出发" % tag)
	if run == null:
		L4._free(g)
		return {}
	t.check(flow.pick_spawn(ENTRY), "%s：出生点 %d" % [tag, ENTRY])
	var lv := LevelModule.of(run)
	L4._to_level(lv, 6)
	var map = g.base()
	t.check(map.show_level_pick(), "%s：地图上开选牌窗" % tag)
	var panel: LevelPickPanel = map.level_pick_panel()
	L4._past_normals(panel)
	panel = map.level_pick_panel()
	var card: Button = panel.find_child("Own_" + P07AndreusScoutRun.HIDE, true, false) as Button if panel != null else null
	t.check(card != null and (card.find_child("Title", true, false) as Label).text == P07FaithlessRun.card_name(P07AndreusScoutRun.HIDE), "%s：6 级质变位摆着藏身" % tag)
	if card == null:
		L4._free(g)
		return {}
	card.pressed.emit()
	t.eq(P07FaithlessRun.chosen(run), [P07AndreusScoutRun.HIDE] as Array[String], "%s：点藏身，记进选择账" % tag)
	if map.level_pick_open():
		map.close_level_pick()
	return {"g": g, "run": run}


static func _at(run: RunState, c: Vector2i) -> ItemInstance:
	return run.board.get_item(run.board.cell_uid(c))


## 右包丢绷带、小刀横放 → (4,1) 起的 2×2 空出来
static func _clear_block(t: TestCase, run: RunState, tag: String) -> void:
	var b := run.board
	var knife := _at(run, KNIFE_AT)
	var bandage := _at(run, BANDAGE_AT)
	t.check(knife != null and knife.def.id == &"knife" and bandage != null and bandage.def.id == &"bandage", "%s：起手右包小刀、绷带在原处" % tag)
	if knife == null or bandage == null:
		return
	b.remove(bandage.uid)
	b.remove(knife.uid)
	var laid := false
	for rot in 4:
		if not laid and b.place(knife, KNIFE_AT, rot):
			if b.cell_uid(KNIFE_AT + Vector2i(1, 0)) == knife.uid:
				laid = true
			else:
				b.remove(knife.uid)
	t.check(laid, "%s：小刀横放在 (4,0)～(5,0)" % tag)


## 一件不进战斗的 1×1（没有战斗、效果、相邻、元素、信仰加成，不是包），按编号取第一件
static func _inert(db: ItemDatabase) -> ItemDef:
	var ids: Array = []
	for raw in db.ids():
		var def := db.get_def(StringName(raw))
		if def != null and def.shape != null and def.shape.cells.size() == 1 and def.combat == null and def.effects.is_empty() and def.adjacency == null \
				and def.applies.is_empty() and def.faith_bonuses.is_empty() and not def.is_bag and def.wild == null and def.enchant == null \
				and def.growth == null and def.eat_trait.is_empty():
			ids.append(String(def.id))
	ids.sort()
	return db.get_def(StringName(ids[0])) if not ids.is_empty() else null


## 离出生点最近、有敌人的普通战斗点（同距离取编号小的）
static func _node(run: RunState) -> int:
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var best := -1
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and not n.is_visited() and EnemyKit.has_enemy(n.content) and dist.has(id):
			if best < 0 or int(dist[id]) < int(dist[best]) or (int(dist[id]) == int(dist[best]) and id < best):
				best = id
	return best


static func _fight(flow: GameFlow, run: RunState, id: int) -> BattleResult:
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	var node := run.map.get_node(id)
	run.events.fight_content(node, node.type, node.content)
	flow._flush()
	flow.screen_changed.disconnect(grab)
	return payload.get("result", null)


## 一趟：[param way] = "kit" / "empty" / "filled"
static func _one(t: TestCase, root: Window, way: String) -> Dictionary:
	var got := _take_hide(t, root, way)
	if got.is_empty():
		return {}
	var g: Node = got["g"]
	var run: RunState = got["run"]
	var flow: GameFlow = g.flow
	var filler := ""
	if way != "kit":
		_clear_block(t, run, way)
	if way == "filled":
		var def := _inert(flow.items)
		t.not_null(def, "filled：有一件不进战斗的 1×1")
		if def != null:
			var inst := ItemInstance.create(def)
			t.check(run.board.place(inst, HOLE, 0), "filled：%s 放进那块空位 (4,1)" % def.id)
			filler = String(def.id)
	# 测试控制：起手装备打不过这一处，只把生命上限调到 10000 让整场打完；三趟一样，出手、伤害、记录都不碰
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var why := P07AndreusScoutRun.why(run)
	var spots := P07AndreusScoutRun.spots(run.board)
	var id := _node(run)
	var res := _fight(flow, run, id) if id >= 0 else null
	t.not_null(res, "%s：打了第 %d 处战斗点" % [way, id])
	var out := {"way": way, "why": why, "spots": spots, "node": id, "filler": filler, "ledger": P07AndreusScoutRun.ledger(res),
		"winner": res.winner if res != null else -9, "time": res.duration if res != null else -1}
	L4._free(g)
	return out


static func frame_ledger(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-07 A1 · 正式路线：拿藏身后同一处战斗点打三遍：起手原样 / 留出 2×2 / 留出后放一件 1×1；同敌生命账")
	var kit := _one(t, root, "kit")
	var empty := _one(t, root, "empty")
	var filled := _one(t, root, "filled")
	if kit.is_empty() or empty.is_empty() or filled.is_empty():
		return
	t.eq([kit["why"], empty["why"], filled["why"]], [P07AndreusScoutRun.W_NONE, "", P07AndreusScoutRun.W_NONE], "开战判定：起手没有整块、留空生效、填一格不算")
	t.eq((empty["spots"] as Array).map(func(x: Dictionary) -> Vector2i: return x["at"]), [HOLE], "留空那趟：右包只有 (4,1) 那一块")
	t.eq([kit["node"], empty["node"]], [filled["node"], filled["node"]], "三趟打的是同一处战斗点")
	var le: Dictionary = empty["ledger"]
	var lf: Dictionary = filled["ledger"]
	var lk: Dictionary = kit["ledger"]
	t.eq([lk["ready"], le["ready"], lf["ready"]], [false, true, false], "战记开场那句：只有留空那趟写")
	t.check(bool(le["used"]), "留空那趟：对方第一次直接命中用掉了藏身")
	# QA-Faithless-Scout L1-07: compare the foe's first hit (first_hit), not the first HP loss; the warded segment is first_ward
	var fe: Dictionary = le["first_hit"]
	var ff: Dictionary = lf["first_hit"]
	t.eq([fe.get("at", -1), fe.get("raw", -1), fe.get("block", -1), fe.get("absorbed", -1)], [ff.get("at", -2), ff.get("raw", -2), ff.get("block", -2), ff.get("absorbed", -2)],
		"同一个敌人、同一刻第一下：原伤、格挡、护甲都一样")
	var cap := StatMath.from_float(P07AndreusScoutRun.CAP)
	var would := int(ff.get("amount", 0))
	var fw: Dictionary = le["first_ward"]
	t.eq([int(le["warded"]), int(fw.get("warded", -1)), int(fw.get("amount", -1)), fw.get("seq", -1)], [mini(cap, would), mini(cap, would), would - mini(cap, would), fe.get("seq", -2)],
		"那一下：就是对方第一下，抵消 min(18, 本该掉的)，实际掉剩下的")
	var he: Dictionary = le["first_hp"]
	var hf: Dictionary = lf["first_hp"]
	t.eq([int(he.get("amount", 0)) > 0, hf.get("seq", -1) == ff.get("seq", -2) if would > 0 else true], [true, true], "首次掉血只记真正扣血的一段：留空那趟不是整下抵掉的那下，填格那趟就是对方第一下")
	if would <= cap:
		t.check(int(he.get("seq", -1)) > int(fw.get("seq", -1)), "留空那趟第一下整下抵掉：首次掉血排在抵消之后")
	t.eq(int(lf["hp_lost"]) - int(le["hp_lost"]), int(le["warded"]), "整场：留空那趟少掉的生命正好是抵消的那一下")
	t.eq([empty["winner"], empty["time"]], [filled["winner"], filled["time"]], "胜负、打了多久一样")
	Support.cleanup(PREFIX)


static func _hide_text(pre) -> String:
	var note: P07AndreusScoutRunNote = pre.hide_note()
	return note.line.text if note != null else "<none>"


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-07 A1 · 战前屏：选了藏身，自己那列底下写藏身这一刻生不生效；整包时跟着变（丢绷带横放小刀 → 生效；空位放一件 → 不算）；开战照这一刻的摆法")
	var got := _take_hide(t, root, "prebattle")
	if got.is_empty():
		return
	var g: Node = got["g"]
	var run: RunState = got["run"]
	var flow: GameFlow = g.flow
	var tough := run.player_baseline.duplicate() as CombatantBaseline
	tough.base_stats = tough.base_stats.duplicate()
	tough.base_stats["max_hp"] = 10000.0
	run.player_baseline = tough
	var id := _node(run)
	t.check(id >= 0 and Support.walk_to(flow, id, GameFlow.Screen.PREBATTLE), "走到战斗点 %d 的战前屏" % id)
	var pre = g.overlay()
	if pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		L4._free(g)
		return
	var note: P07AndreusScoutRunNote = pre.hide_note()
	t.not_null(note, "自己那列底下有藏身那一行")
	if note == null:
		L4._free(g)
		return
	t.eq([note.line.text, note.line.theme_type_variation], [P07AndreusScoutRun.tx("w_no_block"), UiTheme.LABEL_WARN], "起手：没有哪只包留着 2×2（提醒色）")
	_clear_block(t, run, "prebattle")
	t.eq([note.line.text, note.line.theme_type_variation], [P07AndreusScoutRun.tx("w_ready"), &""], "丢绷带、横放小刀：这样开战就生效（正文字色，QA-Faithless-Scout）")
	var ale := ItemInstance.create(_inert(flow.items))
	t.check(run.board.place(ale, HOLE, 0), "空位里放一件")
	t.eq(note.line.text, P07AndreusScoutRun.tx("w_no_block"), "填一格：又不算")
	run.board.remove(ale.uid)
	t.eq(note.line.text, P07AndreusScoutRun.tx("w_ready"), "拿走：生效")
	var payload := {}
	var grab := func(sc: int, p: Dictionary) -> void:
		if sc == GameFlow.Screen.BATTLE and payload.is_empty():
			payload.merge(p)
	flow.screen_changed.connect(grab)
	t.check(pre.start_battle(), "开战")
	flow.screen_changed.disconnect(grab)
	var led := P07AndreusScoutRun.ledger(payload.get("result", null))
	t.eq([led["ready"], led["used"], int(led["warded"])], [true, true, StatMath.from_float(11.0)], "这一场：开场挂上，第一下 11 全抵")
	L4._free(g)
	Support.cleanup(PREFIX)


static func frame_without(t: TestCase, root: Window) -> void:
	t.begin("P07-L1-07 A1 · 对照：无信出发但 6 级拿谈判、不拿藏身 → 战前屏没有藏身那一行，开战不挂")
	var g := _depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	flow.pick_spawn(ENTRY)
	var lv := LevelModule.of(run)
	L4._to_level(lv, 6)
	var map = g.base()
	map.show_level_pick()
	var panel: LevelPickPanel = map.level_pick_panel()
	L4._past_normals(panel)
	panel = map.level_pick_panel()
	var card: Button = panel.find_child("Own_01P2", true, false) as Button if panel != null else null
	t.not_null(card, "6 级位摆着谈判")
	if card == null:
		L4._free(g)
		return
	card.pressed.emit()
	if map.level_pick_open():
		map.close_level_pick()
	_clear_block(t, run, "without")
	t.eq(P07AndreusScoutRun.why(run), P07AndreusScoutRun.W_NOT_HELD, "留着 2×2 也没用：没拿藏身")
	var id := _node(run)
	t.check(Support.walk_to(flow, id, GameFlow.Screen.PREBATTLE), "走到战前屏")
	var pre = g.overlay()
	t.check(pre != null and pre.hide_note() == null and pre.find_child("HideNote", true, false) == null, "没有藏身那一行")
	t.check(P07AndreusScoutRun.rule_for(run) == null, "开战不挂")
	L4._free(g)
	Support.cleanup(PREFIX)

## P07-L1-05 日神借明实战（docs/collaboration/推进/发布/P07-L1-05.md）核心：
## 线索（同一真实白昼 + 紧随黑夜各一次合格自主直击，一场一条；关掉时其余战记逐条不变；昼夜含混不写）；
## 借明接在日神规则之后：预览只写不改（战记逐条与没接时相同）、实打让出与取回同一笔、目标多损失确实为正才算发现；
## 本局状态（旧局没有、出发建、真实战斗记线索、同一结果不重记、附借明、跳过不重弹、接受、战前选件、锁定编译、存读、改信停用）；
## 账号（结算记一次、偏好开局拍下、没发现不能开）。
## 预期数照规则手抄：白昼基础增伤 15%，基础伤害 10 的一击白昼 11.5，让出 1.5；夜里取回 1.5（不再暴击、不再乘）。
extends RefCounted

const Comp := preload("res://tests/battle/test_compiler.gd")
const G := preload("res://tests/run/test_god_cards_388.gd")

static var _uid := 0


static func _rng(s: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	return r


## 我方：一把 2 秒一下、伤害 10 的剑 + 日神核心规则（6 秒白昼 / 6 秒黑夜）+ [param extra]（线索 / 借明 / 没有）。
## [param tweak] 改日神那条效果（含混的相位）
static func _me(extra: String, tweak: Callable = Callable()) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(4, 4), 1, false)
	var inst := ItemInstance.create(Comp._weapon("t_sword", ["1"], 10.0, 2.0, ["weapon", "melee"]))
	b.place(inst, Vector2i(0, 0), 0)
	_uid = inst.uid
	var sun := SunCyclePerk.new().rule_for(null)
	if tweak.is_valid():
		tweak.call(sun.effects[0] as SunCycle)
	var rules: Array[AbilityRule] = [sun]
	match extra:
		"clue":
			rules.append(P07SunRunClue.rule_for(15.0))
		"dry":
			rules.append(P07SunCarryEffect.rule_for(inst.uid, 15.0, true))
		"live":
			rules.append(P07SunCarryEffect.rule_for(inst.uid, 15.0, false))
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(5000.0), [] as Array[StatModifier], rules)


static func _foe() -> CombatantSpec:
	return BattleCompiler.compile_board(GridInventory.new(Vector2i(4, 4), 1, false), CombatantBaseline.with_hp(5000.0))


static func _of(res: BattleResult, effect: String) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == effect:
			out.append(e)
	return out


## 战记逐条（去掉线索 / 借明那几条）：名字、时间、哪一方、载荷（物件编号、事件序号两份各自生成，不比）
static func _trace(res: BattleResult) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if P07SunRunText.handles(e.payload):
			continue
		var p := e.payload.duplicate()
		p.erase("uid")
		p.erase("root")
		p.erase("seq")
		out.append([e.name, e.time, e.side, JSON.stringify(p)])
	return out


static func _said(res: BattleResult, words: String) -> bool:
	for l in BattleNarrator.lines(res, ["我", "对手"], [{_uid: "剑"}, {}]):
		if BattleNarrator.plain(l).contains(words):
			return true
	return false


static func run_clue_battle(t: TestCase) -> void:
	t.begin("P07-L1-05 · 线索：同一白昼与紧随的黑夜各一次合格直击，一场一条；关掉时其余战记逐条不变；昼夜含混不写")
	var was := UiText.lang
	UiText.lang = "zh"
	var off := BattleSim.run(_me(""), _foe(), _rng(3), 20.0)
	var on := BattleSim.run(_me("clue"), _foe(), _rng(3), 20.0)
	var c := _of(on, P07SunRunText.CLUE_KEY)
	t.eq(c.size(), 1, "一场只写一条")
	if c.size() == 1:
		var p: Dictionary = (c[0] as BattleEvent).payload
		t.eq([p["day_phase"], p["night_phase"]], [0, 1], "第一个白昼与紧随的黑夜")
		t.check(int(p["day_t"]) < StatMath.from_float(6.0) and int(p["night_t"]) >= StatMath.from_float(6.0) and int(p["night_t"]) < StatMath.from_float(12.0), "白昼一击在 6 秒前、黑夜一击在 6～12 秒")
		t.eq([p["day_uid"], p["night_uid"]], [_uid, _uid], "两下都是这把剑")
		t.check(_said(on, "白昼里剑打中，紧接着的黑夜里剑也打中了。"), "战记那一句")
	t.eq(_trace(on), _trace(off), "其余战记逐条相同（不改伤害、不动随机流、不碰相位）")
	t.eq([on.winner, on.duration], [off.winner, off.duration], "胜负、时长相同")
	var tweaks := {"overlap": func(s: SunCycle) -> void: s.eclipse_sun = true, "always_day": func(s: SunCycle) -> void: s.eternal_day = 10.0,
		"clock_stop": func(s: SunCycle) -> void: s.rest_heal = 1.0}
	for k in tweaks:
		var res := BattleSim.run(_me("clue", tweaks[k]), _foe(), _rng(3), 20.0)
		t.eq(_of(res, P07SunRunText.CLUE_KEY).size(), 0, "%s：对照含混，不写线索" % k)
	UiText.lang = was


static func run_carry_preview(t: TestCase) -> void:
	t.begin("P07-L1-05 · 借明预览：让出与取回同一笔、写进战记，伤害一条不改；账不算发现")
	var was := UiText.lang
	UiText.lang = "zh"
	var off := BattleSim.run(_me(""), _foe(), _rng(5), 20.0)
	var dry := BattleSim.run(_me("dry"), _foe(), _rng(5), 20.0)
	t.eq(_trace(dry), _trace(off), "预览：其余战记逐条相同（伤害没改）")
	var acc := P07SunCarry.account(P07SunCarry.lines_of(dry.log))
	t.check(int(acc["given"]) > 0 and int(acc["given"]) == int(acc["cashed"]) + int(acc["lapsed"]), "让出的 = 取回的 + 作废的")
	t.check(bool(acc["dry"]) and not bool(acc["discovered"]), "预览：不算发现")
	t.check(_said(dry, "（预览）"), "战记标出预览")
	UiText.lang = was


static func run_carry_live(t: TestCase) -> void:
	t.begin("P07-L1-05 · 借明实打：白昼第一下让出 1.5、紧随黑夜里这把剑第一下取回 1.5；目标多损失 1.5 确实为正 → 发现；战记写让出、取回、目标变化")
	var was := UiText.lang
	UiText.lang = "zh"
	var live := BattleSim.run(_me("live"), _foe(), _rng(7), 20.0)
	var lines := P07SunCarry.lines_of(live.log)
	var gives: Array = lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == "give")
	var cashes: Array = lines.filter(func(r: Dictionary) -> bool: return String(r["act"]) == "cash")
	t.check(not gives.is_empty() and not cashes.is_empty(), "有让出、有取回")
	if not gives.is_empty() and not cashes.is_empty():
		var g: Dictionary = gives[0]
		var c: Dictionary = cashes[0]
		if not bool(g["crit"]):
			t.eq(int(g["diff"]), StatMath.from_float(1.5), "白昼让出 11.5 − 10 = 1.5")
		t.eq(int(g["raw_before"]) - int(g["raw_after"]), int(g["diff"]), "白昼那一下少了这一笔")
		t.eq(int(c["diff"]), int(g["diff"]), "夜里取回同一笔")
		t.eq(int(c["raw_after"]) - int(c["raw_before"]), int(c["diff"]), "夜里那一下多了这一笔（不再乘）")
		t.check(int(g["t"]) < StatMath.from_float(6.0) and int(c["t"]) >= StatMath.from_float(6.0) and int(c["t"]) < StatMath.from_float(12.0), "让出在第一个白昼、取回在紧随的黑夜")
	var acc := P07SunCarry.account(lines)
	t.check(int(acc["gain"]) > 0 and bool(acc["sure"]) and bool(acc["discovered"]), "目标确实多损失：发现")
	t.check(_said(live, "剑让出 1.5，等剑在夜里打中。"), "战记：让出")
	t.check(_said(live, "剑在夜里取回 1.5。"), "战记：取回")
	t.check(_said(live, "目标因此多损失 1.5。"), "战记：目标实际变化")
	UiText.lang = was


static func run_text(t: TestCase) -> void:
	t.begin("P07-L1-05 · 战记文字：作废、夜里停手、撤回、含混原因；中英")
	var was := UiText.lang
	UiText.lang = "zh"
	var name_of := func(_u: int) -> String: return "剑"
	t.eq(P07SunRunText.log_text({"effect": "p07_sun_carry", "act": "lapse", "why": "day_again", "diff": StatMath.from_float(1.5), "seen": 0, "recv": 1}, name_of),
		"又到白昼，让出的 1.5 没有取回，作废。夜里剑一直停手。换一把夜里会出手的武器。", "跨夜没打中：作废 + 一直停手")
	t.eq(P07SunRunText.log_text({"effect": "p07_sun_carry", "act": "lapse", "why": "fight_end", "diff": StatMath.from_float(1.5), "seen": 0}, name_of),
		"战斗结束，让出的 1.5 没有取回。", "战终清掉")
	t.eq(P07SunRunText.log_text({"effect": "p07_sun_carry", "act": "closed", "why": "overlap"}, name_of), "借明没有开始：这一场有时同时算白昼和黑夜。", "重合相位")
	t.eq(P07SunRunText.log_text({"effect": "other"}, name_of), "", "别的效果不管")
	UiText.lang = "en"
	t.eq(P07SunRunText.log_text({"effect": "p07_sun_carry", "act": "cash", "uid": 1, "diff": StatMath.from_float(1.5)}, name_of), "剑 takes back 1.5 in the night.", "英文")
	UiText.lang = was


## 奉日神开局，7×7 棋盘上放两把长剑
static func _sun_run(seed_: int) -> RunState:
	var run := G._start(seed_, &"sun")
	if run == null:
		return null
	var board := GridInventory.new(Vector2i(7, 7), RunState.BOARD_ID, false)
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(0, 0))
	board.place(ItemInstance.create(run.items.get_def(&"longsword")), Vector2i(2, 0))
	run.board = board
	run._sync_faith_selection()
	return run


## 编译出来日神后面接的是什么：clue / carry / ""
static func _after_sun(run: RunState) -> String:
	for r in run.compile_player().set_rules:
		for e in (r as AbilityRule).effects:
			if e is P07SunRunClue:
				return "clue"
			if e is P07SunCarryEffect:
				return "carry_dry" if (e as P07SunCarryEffect).dry else "carry"
	return ""


static func _fight(run: RunState, node: MapNode) -> Array:
	var got: Array = [null]
	var grab := func(_n: MapNode, r: BattleResult, _w: bool) -> void: got[0] = r
	run.events.battle_finished.connect(grab)
	run.events.fight_content(node, &"battle", node.content)
	run.events.battle_finished.disconnect(grab)
	return [got[0], P07EarthEvents.battle_of(run, run.events.last_battle)]


## 依次打图上有敌人的普通战斗点，直到有一场写了线索。返回 [结果, 战斗键, 打了几场]
static func _fight_to_clue(run: RunState) -> Array:
	var n := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.type != &"battle" or not EnemyKit.has_enemy(node.content):
			continue
		n += 1
		var f := _fight(run, node)
		if f[0] != null and not _of(f[0], P07SunRunText.CLUE_KEY).is_empty():
			return [f[0], f[1], n]
		if n >= 6:
			break
	return [null, "", n]


static func _to_normal_pick(lv: LevelModule) -> void:
	var guard := 0
	while lv.pending() > 0 and P07SunRun.window_of(lv) == "" and guard < 10:
		guard += 1
		lv.pick(0)
	guard = 0
	while lv.pending() <= 0 and guard < 400:
		guard += 1
		lv.gain(5.0, &"test")


static func run_state_flow(t: TestCase) -> void:
	t.begin("P07-L1-05 · 本局状态：旧局原路；出发建；真实战斗记线索、不重记；附借明 → 跳过不重弹 → 接受 → 战前选件 → 锁定编译 → 存读 → 改信停用")
	var old := _sun_run(141)
	if old == null or old.active_faith_id() != &"sun":
		t.check(false, "开局奉日神")
		return
	t.eq(old.sun_run, {}, "旧局：没有状态")
	t.eq(_after_sun(old), "", "旧局：日神后面什么也不接")
	t.check(not old.to_dict().has("sun_run"), "旧局：存档不写键")
	t.eq(P07SunRun.offer(old), "", "旧局：不附借明")
	old.dispose()
	var run := _sun_run(141)
	P07SunRun.start(run)
	t.eq([run.sun_run["run_key"], run.sun_run["faith"], run.sun_run["clue"], run.sun_run["trial_run"], run.sun_run["prefer"]], [run.run_id, "sun", {}, "", false], "出发建状态")
	t.eq(_after_sun(run), "clue", "编译：日神后面接线索")
	t.eq(P07SunRun.offer(run), "", "没见过线索：不附")
	var f := _fight_to_clue(run)
	var res: BattleResult = f[0]
	t.check(res != null and String(f[1]) != "", "真实战斗写了线索（第 %d 场）" % int(f[2]))
	if res == null:
		run.dispose()
		return
	P07SunRun.receive(run, res, String(f[1]))
	var c: Dictionary = run.sun_run["clue"]
	t.eq([c.get("battle", ""), c.get("day_name", "") != "?", run.sun_run["clues"]], [String(f[1]), true, 1], "记下这一场的线索（道具名）")
	P07SunRun.receive(run, res, String(f[1]))
	t.eq(run.sun_run["clues"], 1, "同一结果再交：不重记")
	t.eq(P07SunRun.receive(run, res, ""), {}, "没有战斗键（预览 / 回放）：不收")
	var lv := LevelModule.of(run)
	_to_normal_pick(lv)
	var w := P07SunRun.window_of(lv)
	t.check(w != "", "到了一次普通选牌")
	t.eq(P07SunRun.offer(run), w, "见过线索 + 普通选牌：附借明")
	var cards_before: Array = lv.current_pick().get("cards", []).duplicate()
	t.eq(P07SunRun.answer(run, w, false), P07SunRun.REASON_SKIPPED, "跳过")
	t.eq(P07SunRun.offer(run), "", "同一时机不重弹")
	t.eq(lv.current_pick().get("cards", []), cards_before, "附 / 跳过不动这次的牌")
	lv.pick(0)
	_to_normal_pick(lv)
	var w2 := P07SunRun.window_of(lv)
	t.eq(P07SunRun.offer(run), w2, "下次普通选牌：再附")
	t.eq(P07SunRun.answer(run, w, true), P07SunRun.REASON_STALE, "旧时机：拒绝")
	t.eq(P07SunRun.answer(run, w2, true), P07SunRun.REASON_ACCEPTED, "接受")
	t.check(P07SunRun.active(run), "本趟生效")
	t.eq(_after_sun(run), "", "接受后：不再接线索，还没锁定也不接借明")
	# 战前
	var rec := P07SunRun.receivers(run)
	t.eq(rec["why"], "", "这一场昼夜对照不含混")
	t.eq(rec["rows"].size(), 2, "两把长剑都列出来")
	t.check((rec["rows"] as Array).all(func(r: Dictionary) -> bool: return String(r["why"]) == ""), "长剑都自己按节拍出手：能接收")
	var labels: Array = rec["rows"].map(func(r: Dictionary) -> String: return String(r["label"]))
	t.check(labels[0] != labels[1] and labels.all(func(l: String) -> bool: return l.contains("行")), "同名的两把各写在哪一格（%s）" % [labels])
	var sword := int(rec["rows"][1]["uid"])
	t.eq(P07SunRun.submit(run, sword), P07SunRun.REASON_NO_BATTLE, "没有待打的仗：不定")
	var node: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			node = n
			break
	run.events.pending_battle = {"node": node.id, "type": "battle", "content": node.content.duplicate(true)}
	t.eq(P07SunRun.submit(run, 99999), "receiver_gone", "不在背包里的：拒绝")
	t.eq(P07SunRun.submit(run, sword), P07SunRun.REASON_SET, "定了")
	t.eq(int(P07SunRun.plan_now(run).get("uid", 0)), sword, "这一场已定")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.sets)
	t.eq(int(P07SunRun.plan_now(back).get("uid", 0)) if back != null else -1, sword, "存读：已定的还在")
	if back != null:
		back.dispose()
	run.events.pending_battle["content"] = {"enemy": "someone_else"}
	t.eq(P07SunRun.plan_now(run), {}, "对手换了：不算")
	run.events.pending_battle["content"] = node.content.duplicate(true)
	P07SunRun.arm(run)
	t.eq(int(P07SunRun.armed(run).get("uid", 0)), sword, "开战锁定")
	t.eq(_after_sun(run), "carry" if P07SunRun.LIVE else "carry_dry", "编译：日神后面接借明")
	P07SunRun.disarm(run)
	t.eq(_after_sun(run), "", "打完：锁定作废")
	run.events.pending_battle = {}
	# 改信
	run.selected_faith = &"brute"
	run._sync_faith_selection()
	t.check(not P07SunRun.active(run) and run.sun_run["trial_run"] == "", "改信离开日神：本趟借明停用")
	run.dispose()


static func run_account(t: TestCase) -> void:
	t.begin("P07-L1-05 · 账号：本局发现结算记一次、不动偏好；没发现不能开偏好；开着偏好的一趟不用线索直接给「选用」；坏值当没有")
	var meta := MetaState.new()
	var run := _sun_run(77)
	if run == null:
		t.check(false, "开局")
		return
	P07SunRun.start(run, meta)
	t.check(not P07SunRun.set_prefer(meta, true), "没发现：不能开偏好")
	t.check(not P07SunRun.commit(meta, run), "本局没发现：不记")
	run.sun_run["discovered"] = true
	t.check(P07SunRun.commit(meta, run), "本局发现：记进账号")
	t.eq(meta.sun_share, {"discovered": true, "prefer": false}, "只记发现、不开偏好")
	t.check(not P07SunRun.commit(meta, run), "已记过：不重记")
	t.check(P07SunRun.set_prefer(meta, true) and P07SunRun.prefer(meta), "发现过：能开偏好")
	var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(meta.to_dict())), run.items)
	t.eq(back.sun_share if back != null else {}, {"discovered": true, "prefer": true}, "账号存读")
	var bad := meta.to_dict()
	bad["sun_share"] = {"discovered": "yes"}
	var back2 := MetaState.from_dict(JSON.parse_string(JSON.stringify(bad)), run.items)
	t.eq(back2.sun_share if back2 != null else {"x": 1}, {}, "坏值：当没发现")
	run.dispose()
	var next := _sun_run(78)
	P07SunRun.start(next, meta)
	t.check(P07SunRun.preferred(next), "开局拍下偏好")
	var lv := LevelModule.of(next)
	_to_normal_pick(lv)
	var w := P07SunRun.window_of(lv)
	t.eq(P07SunRun.offer(next), w, "没见过线索也直接给")
	meta.sun_share["prefer"] = false
	t.check(P07SunRun.preferred(next), "之后改偏好：不追改在途远征")
	next.dispose()

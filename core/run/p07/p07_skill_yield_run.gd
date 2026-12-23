## P07-L1-12 技巧让手实战（docs/collaboration/推进/发布/P07-L1-12.md；裁定 docs/collaboration/推进/acceptance.md#rush-yield，
## 规则案 docs/plans/2026-12-15-faith-discovery.md）。玩家界面叫「让手 / Yield」。
##
## 身份是技巧之神，事实只认真实战斗的战记：让手本身是二线 L2-06 的 [P07SkillYield] / [P07SkillYieldCadence] / [P07SkillYieldEffect]（A2 接）。
## - 出发（候选开关开着、不是教程章）建本局状态 [member RunState.skill_yield_run]；旧局没有这个键 = 原路。
## - 线索：奉技巧、还没接受的一场真实战斗里，有效叠过【连击】，且两把不同的武器各自正常自主出过手（[method clue_of]，只读战记，
##   不加规则、不动时间轮）：记两件的出手次数、首次出手时刻与本场最高连击；交到 [GameFlow] 时记进本局（[method receive]）。
## - 试用：见过线索后，下一次已有的普通选牌附「让手」（[method offer]）；跳过同一时机不重弹，接受本趟有效；不占三张牌、不多给一张。
## - 战前（接受后）：战前屏「让手」键列背包里的两两组合（[method rows]）：两件的格位、原顺序、耐力消耗与冷却，
##   能选哪件让给哪件、换方向、取消（[method set_plan] / [method clear_plan]）。按 L2-06 [method P07SkillYield.pair_why] 判：
##   同一件、不是武器、不按冷却自己出手、已停自主、混合消耗、让手方不在前、没有连击都拒绝并写原因。
##   计划认实物（uid + 定义 + 格位 + 朝向）：挪了位置或换成同名的另一件就不沿用（[method plan_now]）。
## - 改信离开技巧：本趟试用与计划作废，给着的提议作废（[method on_faith]）。
## 不改原时间轮、出手排序与支付。
##
## 状态：{v, run_key, faith, prefer, clue: {a, b, combo, battle} | {}, clues, offer_window, skipped_window, trial_run, seen: [战斗键],
##   plan: {yielder: 件, receiver: 件} | {}, last: {}, discovered, found}；件 = {uid, def, at: [x, y], rot}
class_name P07SkillYieldRun
extends RefCounted

const SKILL := &"skill"

const TEXT := {
	"title": {"zh": "可以试用【让手】", "en": "You can try [Yield]"},
	"title_again": {"zh": "选用【让手】", "en": "Use [Yield]"},
	"lead": {"zh": "战前选两件武器：两件同时就绪、耐力只够一件时，前面那件让出这一次，后面那件照常出手。每场一次。", "en": "Pick two weapons before a fight. When both are ready together and your Stamina covers only one, the first gives way this once and the second strikes as usual. Once per fight."},
	"clue": {"zh": "上次见到：%s", "en": "Last seen: %s"},
	"clue_short": {"zh": "%s出手 %d 次，%s出手 %d 次，连击最高 %d 层。", "en": "%s struck %d times, %s %d times, Combo up to %d."},
	"note": {"zh": "接受后本趟有效；跳过不影响这次选牌。", "en": "Lasts for this run once accepted. Skipping doesn't affect this pick."},
	"accept": {"zh": "试用", "en": "Try it"},
	"use": {"zh": "选用", "en": "Use it"},
	"skip": {"zh": "跳过", "en": "Skip"},
	"key": {"zh": "让手", "en": "Yield"},
	"pick_title": {"zh": "让手", "en": "Yield"},
	"pick_lead": {"zh": "选一件让出、一件接手：两件同时就绪、耐力只够一件时，让出的那件这一次不出手，照常进冷却。", "en": "Pick one weapon to give way and one to take the turn. When both are ready together and Stamina covers only one, the first skips this turn and starts its cooldown as usual."},
	"row": {"zh": "%s（%d, %d）第 %d 个出手，耗 %s 耐力，冷却 %s 秒", "en": "%s (%d, %d), turn order %d, %s Stamina, %s s cooldown"},
	"pair": {"zh": "%s 让给 %s", "en": "%s yields to %s"},
	"at_name": {"zh": "%s（%d, %d）", "en": "%s (%d, %d)"},
	"swap": {"zh": "换方向", "en": "Swap"},
	"w_YieldFrom": {"zh": "让出", "en": "Gives way"},
	"w_YieldTo": {"zh": "接手", "en": "Takes the turn"},
	"key_set": {"zh": "让手：%s", "en": "Yield: %s"},
	"confirm": {"zh": "定下", "en": "Set"},
	"cancel": {"zh": "取消让手", "en": "Cancel"},
	"close": {"zh": "关闭", "en": "Close"},
	"set": {"zh": "这一场：%s", "en": "This fight: %s"},
	"none": {"zh": "背包里没有能让手的两件武器。", "en": "No two weapons here can yield."},
	"known": {"zh": "已发现【让手】", "en": "Discovered [Yield]"},
	"join": {"zh": "奉技巧时在选牌处给出", "en": "Offer it at level picks with Skill"},
	"last_found": {"zh": "上一场：%s让出这一次，%s接手出手，实付 %s 耐力。", "en": "Last fight: %s gave way once and %s took the turn, paying %s Stamina."},
	"last_missed": {"zh": "上一场：%s让出了这一次，但%s没有接着出手。", "en": "Last fight: %s gave way, but %s didn't take the turn."},
	"last_none": {"zh": "上一场没有让手：%s。", "en": "No yield last fight: %s."},
	"stale": {"zh": "上次定的两件已经挪动或换掉，请重新选。", "en": "The two you set have moved or changed. Pick again."},
}

const REASON_NOT_SKILL := "not_skill"
const REASON_STALE := "stale_window"
const REASON_SKIPPED := "skipped"
const REASON_ACCEPTED := "accepted"


static func tx(key: String) -> String:
	return UiText.pick(TEXT.get(key, null), key)


#region 状态
## 出发时建本局状态（候选开关开着、不是教程章才调）。[param meta] 给账号的偏好（开局拍下）
static func start(run: RunState, meta: MetaState = null) -> void:
	if run == null:
		return
	run.skill_yield_run = {"v": 1, "run_key": run.run_id, "faith": String(run.active_faith_id()), "prefer": prefer(meta), "clue": {}, "clues": 0,
		"offer_window": "", "skipped_window": "", "trial_run": "", "seen": [], "plan": {}, "armed": {}, "last": {}, "discovered": false, "found": ""}


static func mine(run: RunState) -> bool:
	return run != null and not run.skill_yield_run.is_empty() and String(run.skill_yield_run.get("run_key", "")) == run.run_id


## 线索开着：本局的状态、现在有效奉技巧
static func clue_on(run: RunState) -> bool:
	return mine(run) and run.active_faith_id() == SKILL


## 本趟接受了让手、还奉技巧
static func active(run: RunState) -> bool:
	return clue_on(run) and String(run.skill_yield_run.get("trial_run", "")) == run.run_id


## 改信：离开技巧 = 本趟试用与计划作废、未答的提议作废
static func on_faith(run: RunState) -> void:
	if not mine(run):
		return
	var faith := String(run.active_faith_id())
	if faith == String(run.skill_yield_run.get("faith", "")):
		return
	run.skill_yield_run["faith"] = faith
	if faith != String(SKILL):
		run.skill_yield_run["trial_run"] = ""
		run.skill_yield_run["offer_window"] = ""
		run.skill_yield_run["plan"] = {}
		run.skill_yield_run["armed"] = {}


## 读档：只认这些键和类型，坏了当没有
static func load_state(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d := raw as Dictionary
	if int(d.get("v", 0)) != 1 or not (d.get("run_key", null) is String):
		return {}
	var s := {"v": 1, "run_key": String(d["run_key"]), "faith": String(d.get("faith", "")),
		"prefer": typeof(d.get("prefer")) == TYPE_BOOL and bool(d["prefer"]), "clue": {}, "clues": maxi(0, int(d.get("clues", 0))),
		"offer_window": String(d.get("offer_window", "")), "skipped_window": String(d.get("skipped_window", "")),
		"trial_run": String(d.get("trial_run", "")), "seen": [], "plan": {}, "armed": {}, "last": {},
		"discovered": typeof(d.get("discovered")) == TYPE_BOOL and bool(d["discovered"]), "found": String(d.get("found", ""))}
	if d.get("clue", null) is Dictionary and not (d["clue"] as Dictionary).is_empty():
		s["clue"] = _clue_of(d["clue"])
	var p: Variant = d.get("plan", null)
	if p is Dictionary and (p as Dictionary).get("yielder", null) is Dictionary and (p as Dictionary).get("receiver", null) is Dictionary:
		s["plan"] = {"yielder": _piece_of(p["yielder"]), "receiver": _piece_of(p["receiver"])}
	var a: Variant = d.get("armed", null)
	if a is Dictionary and int((a as Dictionary).get("yielder", 0)) != 0 and int((a as Dictionary).get("receiver", 0)) != 0:
		s["armed"] = {"yielder": int(a["yielder"]), "receiver": int(a["receiver"])}
	if d.get("last", null) is Dictionary and not (d["last"] as Dictionary).is_empty():
		s["last"] = _last_of(d["last"])
	for k in d.get("seen", []):
		(s["seen"] as Array).append(str(k))
	return s


## 一场的账读回（JSON 里的数都成了浮点：按键认回类型）
static func _last_of(x: Dictionary) -> Dictionary:
	var out := {}
	for k in ["opened", "closed", "yield_at", "found", "missed", "passes", "end_why", "together", "paid", "left", "yielder", "receiver", "have", "ny", "nr", "next", "combo", "extra", "battle"]:
		match k:
			"opened", "found", "missed":
				out[k] = typeof(x.get(k)) == TYPE_BOOL and bool(x[k])
			"closed", "end_why", "battle":
				out[k] = String(x.get(k, ""))
			"passes":
				var passes: Array = []
				for p in x.get("passes", []):
					if p is Array and (p as Array).size() >= 2:
						passes.append([int(p[0]), String(p[1])])
				out[k] = passes
			_:
				out[k] = int(x.get(k, 0 if k in ["together", "paid", "yielder", "receiver", "extra"] else -1))
	return out


static func _side_of(w: Variant) -> Dictionary:
	var x: Dictionary = w if w is Dictionary else {}
	return {"uid": int(x.get("uid", 0)), "def": String(x.get("def", "")), "fires": int(x.get("fires", 0)), "first": int(x.get("first", -1))}


static func _clue_of(c: Dictionary) -> Dictionary:
	return {"a": _side_of(c.get("a", {})), "b": _side_of(c.get("b", {})), "combo": int(c.get("combo", 0)), "battle": String(c.get("battle", ""))}


static func _piece_of(w: Variant) -> Dictionary:
	var x: Dictionary = w if w is Dictionary else {}
	var at: Array = x.get("at", [0, 0]) if x.get("at", null) is Array else [0, 0]
	return {"uid": int(x.get("uid", 0)), "def": String(x.get("def", "")), "at": [int(at[0]) if at.size() > 0 else 0, int(at[1]) if at.size() > 1 else 0],
		"rot": int(x.get("rot", 0))}
#endregion


#region 账号（同 1F / L1-05：[member MetaState.skill_share]，A2 写入）
static func discovered(meta: MetaState) -> bool:
	return meta != null and bool(meta.skill_share.get("discovered", false))


static func prefer(meta: MetaState) -> bool:
	return discovered(meta) and bool(meta.skill_share.get("prefer", false))


static func preferred(run: RunState) -> bool:
	return mine(run) and bool(run.skill_yield_run.get("prefer", false))


## 万神院开关「下趟奉技巧时在选牌处给出」（只建议：不自动生效）。没发现过 = 改不了
static func set_prefer(meta: MetaState, value: bool) -> bool:
	if not discovered(meta):
		return false
	meta.skill_share = {"discovered": true, "prefer": value}
	return true


## 结算：本局确实发现了、账号还没有，就记上（不动偏好）。返回这一次是不是新记下
static func commit(meta: MetaState, run: RunState) -> bool:
	if meta == null or not mine(run) or not bool(run.skill_yield_run.get("discovered", false)) or discovered(meta):
		return false
	meta.skill_share = {"discovered": true, "prefer": false}
	return true
#endregion


#region 线索
## 一场的线索（本方）：有效叠过连击，且两把不同武器各自正常自主出过手；取自主出手最多的两件（同样多取先出手的），按首次出手排 a、b。
## [param weapon] = 判断 uid 是不是武器的 Callable(uid) -> bool。没有 = 空
static func clue_of(result: BattleResult, weapon: Callable) -> Dictionary:
	if result == null:
		return {}
	var combo := 0
	var fires := {}
	var first := {}
	for raw in result.log:
		var e := raw as BattleEvent
		if e == null or e.side != 0:
			continue
		if e.name == BattleEvent.STATUS_STACKED and e.get_name(&"buff") == SkillMomentum.BUFF_ID and e.get_int(&"delta") > 0:
			combo = maxi(combo, e.get_int(&"stacks"))
		elif e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO) and not bool(e.payload.get("free", false)):
			var uid := e.get_int(&"uid")
			if uid == 0 or not bool(weapon.call(uid)):
				continue
			fires[uid] = int(fires.get(uid, 0)) + 1
			if not first.has(uid):
				first[uid] = e.time
	if combo <= 0 or fires.size() < 2:
		return {}
	var ids := fires.keys()
	ids.sort_custom(func(x: int, y: int) -> bool:
		if int(fires[x]) != int(fires[y]):
			return int(fires[x]) > int(fires[y])
		return int(first[x]) < int(first[y]))
	var two := [ids[0], ids[1]]
	two.sort_custom(func(x: int, y: int) -> bool: return int(first[x]) < int(first[y]))
	return {"a": {"uid": int(two[0]), "fires": int(fires[two[0]]), "first": int(first[two[0]])},
		"b": {"uid": int(two[1]), "fires": int(fires[two[1]]), "first": int(first[two[1]])}, "combo": combo}


## 这一局此刻的玩家：判断武器用
static func _runtime(run: RunState) -> CombatantRuntime:
	return CombatantRuntime.from_spec(run.compile_player(true), 0)


## 一场真实战斗交到 GameFlow，按战斗键去重：还没接受 = 读线索记进本局，返回记下的线索。没有 = 空
static func receive(run: RunState, result: BattleResult, battle_key: String) -> Dictionary:
	if not clue_on(run) or result == null or battle_key == "":
		return {}
	var seen: Array = run.skill_yield_run["seen"]
	if seen.has(battle_key):
		return {}     # 同一结果再收一遍：认得，不重记
	seen.append(battle_key)
	if active(run):
		_record(run, result, battle_key)
		return {}
	var me := _runtime(run)
	var c := clue_of(result, func(uid: int) -> bool: return SkillMomentum.is_weapon(me, uid))
	if c.is_empty():
		return {}
	for k in ["a", "b"]:
		var inst := run.board.get_item(int(c[k]["uid"])) if run.board != null else null
		c[k]["def"] = String(inst.def.id) if inst != null and inst.def != null else ""
	c["battle"] = battle_key
	c = _clue_of(c)
	run.skill_yield_run["clue"] = c
	run.skill_yield_run["clues"] = int(run.skill_yield_run.get("clues", 0)) + 1
	return c


## 线索里那一件的玩家名：背包里还是那件就按它，换了同定义的按定义，都没有写定义 id
static func side_name(run: RunState, w: Dictionary) -> String:
	if run != null and run.board != null:
		var inst := run.board.get_item(int(w.get("uid", 0)))
		if inst != null:
			return Names.of_item(inst)
		for it in run.board.items():
			var other := it as ItemInstance
			if other != null and other.def != null and String(other.def.id) == String(w.get("def", "")):
				return Names.of(other.def)
	return String(w.get("def", ""))


## 选牌那一块复述的线索
static func clue_line(run: RunState, c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var a: Dictionary = c["a"]
	var b: Dictionary = c["b"]
	return tx("clue_short") % [side_name(run, a), int(a["fires"]), side_name(run, b), int(b["fires"]), int(c["combo"])]
#endregion


#region A2 实战：开战锁定、编译、账与发现
## 开战这一刻锁定定下的那一对（[method GameFlow.start_battle] 调）：本趟接受了、计划还算数（同一件、同一格、同一朝向）。
## 计划本身留着，下一场照样用；返回锁定的（没有 = 空）
static func arm(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	var p := plan_now(run)
	run.skill_yield_run["armed"] = {} if p.is_empty() else {"yielder": int(p["yielder"]["uid"]), "receiver": int(p["receiver"]["uid"])}
	return run.skill_yield_run["armed"]


## 正在打的这一场锁定的那一对（没有 = 空）
static func armed(run: RunState) -> Dictionary:
	return run.skill_yield_run.get("armed", {}) if active(run) else {}


## 一场打完（不管有没有交到 [method receive]）：锁定作废
static func disarm(run: RunState) -> void:
	if mine(run):
		run.skill_yield_run["armed"] = {}


## 编译（[method RunState.compile_player] 真打时调）：锁定了就把 L2-06 的让手放上这一方（让出方的冷却换成让手副本、账目规则放最后）。返回放没放
static func attach_armed(run: RunState, spec: CombatantSpec) -> bool:
	var a := armed(run)
	if a.is_empty() or spec == null:
		return false
	var y := int(a["yielder"])
	var r := int(a["receiver"])
	P07SkillYield.attach(spec, y, r, piece(run, y).get("at", []), piece(run, r).get("at", []))     # QA-Skill-Log：开战这一刻的格位进战记
	return true


## 一场的让手账（只认那场战记里让手自己写的行）：L2-06 [method P07SkillYield.account] 之外加
## yielder / receiver、让出那一刻的耐力与两边需求（have / ny / nr）、让出方下一次就绪（next）、接手出手后的连击层数（combo）、
## 那一刻的追加出手次数（extra）。没打开 = opened false
static func account_of(result: BattleResult, yielder: int, receiver: int) -> Dictionary:
	var lines := P07SkillYield.lines_of(result.log if result != null else [])
	var acc := P07SkillYield.account(lines)
	var y := P07SkillYield.line_of(lines, P07SkillYield.A_YIELD)
	acc["yielder"] = yielder
	acc["receiver"] = receiver
	for k in ["have", "ny", "nr", "next"]:
		acc[k] = int(y.get(k, -1))
	acc["combo"] = -1
	acc["extra"] = 0
	var at := int(acc["yield_at"])
	if at >= 0 and result != null:
		for raw in result.log:
			var e := raw as BattleEvent
			if e == null or e.side != 0 or e.time > at:
				continue
			if e.time == at and e.name == BattleEvent.ITEM_FIRED and String(e.payload.get("kind", "")) != String(RuleEngine.KIND_AUTO):
				acc["extra"] = int(acc["extra"]) + 1
			elif (e.name == BattleEvent.STATUS_STACKED or e.name == BattleEvent.STATUS_UNSTACKED) and e.get_name(&"buff") == SkillMomentum.BUFF_ID:
				acc["combo"] = e.get_int(&"stacks")
	return acc


## 接受后的一场（按战斗键去重后调）：锁定了 = 记这一场的账；接手方实付并自主出手 = 本局发现（只记第一次）
static func _record(run: RunState, result: BattleResult, battle_key: String) -> void:
	var a: Dictionary = run.skill_yield_run.get("armed", {})
	if a.is_empty():
		return
	var acc := account_of(result, int(a["yielder"]), int(a["receiver"]))
	acc["battle"] = battle_key
	run.skill_yield_run["last"] = acc
	if bool(acc["found"]) and not bool(run.skill_yield_run.get("discovered", false)):
		run.skill_yield_run["discovered"] = true
		run.skill_yield_run["found"] = battle_key


## 上一场的账一句（战前屏写；没有 = 空串）
static func last_line(run: RunState) -> String:
	if not active(run):
		return ""
	var acc: Dictionary = run.skill_yield_run.get("last", {})
	if acc.is_empty():
		return ""
	var names := {}
	for r in rows(run):
		names[int(r["uid"])] = String(r["label"])
	var yn := String(names.get(int(acc.get("yielder", 0)), "?"))
	var rn := String(names.get(int(acc.get("receiver", 0)), "?"))
	if bool(acc.get("found", false)):
		return tx("last_found") % [yn, rn, TextTemplate.num(StatMath.to_float(int(acc.get("paid", 0))))]
	if int(acc.get("yield_at", -1)) >= 0:
		return tx("last_missed") % [yn, rn]
	var why := String(acc.get("closed", "")) if String(acc.get("closed", "")) != "" else String(acc.get("end_why", ""))
	return tx("last_none") % why_text(why)
#endregion


#region 选牌
static func offer(run: RunState) -> String:
	if not clue_on(run) or active(run):
		return ""
	if (run.skill_yield_run.get("clue", {}) as Dictionary).is_empty() and not preferred(run):
		return ""
	var w := P07SunRun.window_of(LevelModule.of(run))
	if w == "" or w == String(run.skill_yield_run.get("skipped_window", "")):
		return ""
	run.skill_yield_run["offer_window"] = w
	return w


static func answer(run: RunState, w: String, accept: bool) -> String:
	if not clue_on(run):
		return REASON_NOT_SKILL
	if w == "" or w != String(run.skill_yield_run.get("offer_window", "")):
		return REASON_STALE
	run.skill_yield_run["offer_window"] = ""
	if accept:
		run.skill_yield_run["trial_run"] = run.run_id
		return REASON_ACCEPTED
	run.skill_yield_run["skipped_window"] = w
	return REASON_SKIPPED
#endregion


#region 战前选两件
## 背包里一件此刻的样子（认实物：uid + 定义 + 格位 + 朝向）
static func piece(run: RunState, uid: int) -> Dictionary:
	var inst := run.board.get_item(uid) if run != null and run.board != null else null
	if inst == null or inst.def == null:
		return {}
	return {"uid": uid, "def": String(inst.def.id), "at": [inst.origin.x, inst.origin.y], "rot": inst.rotation}


## 战前屏给不给「让手」键：接受了、等着开打一场
static func pick_open(run: RunState) -> bool:
	return active(run) and run.events != null and not run.events.pending_battle.is_empty()


## 背包里的武器（按出手顺序）：[{uid, def, name, at, order, cost（定点）, cd（定点）}]
static func rows(run: RunState) -> Array:
	var out: Array = []
	if run == null or run.board == null:
		return out
	var me := _runtime(run)
	for r in me.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == 0 or rt.buff != null or rt.rule == null or not (rt.rule.trigger is OnSchedule):
			continue
		if not SkillMomentum.is_weapon(me, rt.source_uid) or out.any(func(x: Dictionary) -> bool: return int(x["uid"]) == rt.source_uid):
			continue
		var inst := run.board.get_item(rt.source_uid)
		if inst == null:
			continue
		var cost := 0
		for c in rt.rule.effective_costs():
			if c is ResourceCost and (c as ResourceCost).resource_key == BattleStats.RES_STAMINA:
				cost += (c as ResourceCost).need(RuleContext.create(null, me, rt))
		var cd: int = StatMath.from_float((rt.rule.cadence as CooldownCadence).seconds) if rt.rule.cadence is CooldownCadence else -1
		out.append({"uid": rt.source_uid, "def": String(inst.def.id), "name": Names.of_item(inst), "at": [inst.origin.x, inst.origin.y],
			"order": out.size() + 1, "cost": cost, "cd": cd})
	# 包里有同名的两件时，键上和「X 让给 Y」带上格位，分得清是哪一件
	for x in out:
		var same := out.filter(func(y: Dictionary) -> bool: return y["name"] == x["name"]).size()
		var at: Array = x["at"]
		x["label"] = tx("at_name") % [x["name"], int(at[0]), int(at[1])] if same > 1 else String(x["name"])
	return out


## [param yielder] 让给 [param receiver] 行不行：L2-06 的判定原样（"" = 行，否则 R_* 的字符串）
static func pair_why(run: RunState, yielder: int, receiver: int) -> String:
	if run == null or run.board == null:
		return String(P07SkillYield.R_MISSING)
	var why := P07SkillYield.pair_why(_runtime(run), yielder, receiver)
	return "" if why == P07SkillYield.R_OK else String(why)


## 拒绝写成玩家看的字
static func why_text(why: String) -> String:
	return P07SkillYieldRunText.why_text(why)


## 定下这一对（不行就不动，返回原因；"" = 定下了）
static func set_plan(run: RunState, yielder: int, receiver: int) -> String:
	if not active(run):
		return REASON_NOT_SKILL
	var why := pair_why(run, yielder, receiver)
	if why != "":
		return why
	run.skill_yield_run["plan"] = {"yielder": piece(run, yielder), "receiver": piece(run, receiver)}
	return ""


static func clear_plan(run: RunState) -> void:
	if mine(run):
		run.skill_yield_run["plan"] = {}


## 此刻还算数的计划：两件都还是定下时的那件、在原格位原朝向、组合仍然合法；否则 {}（挪动、同名替换都不沿用）
static func plan_now(run: RunState) -> Dictionary:
	if not active(run):
		return {}
	var p: Dictionary = run.skill_yield_run.get("plan", {})
	if p.is_empty():
		return {}
	for k in ["yielder", "receiver"]:
		var was: Dictionary = p[k]
		if piece(run, int(was.get("uid", 0))) != _piece_of(was):
			return {}
	if pair_why(run, int(p["yielder"]["uid"]), int(p["receiver"]["uid"])) != "":
		return {}
	return p


## 定过计划、此刻却不再算数（战前屏提示重新选）
static func plan_stale(run: RunState) -> bool:
	return active(run) and not (run.skill_yield_run.get("plan", {}) as Dictionary).is_empty() and plan_now(run).is_empty()


## 「X 让给 Y」
static func pair_text(run: RunState, yielder: int, receiver: int) -> String:
	var names := {}
	for r in rows(run):
		names[int(r["uid"])] = String(r["label"])
	return tx("pair") % [String(names.get(yielder, "?")), String(names.get(receiver, "?"))]
#endregion

## P07-L1-22 A1 · 战前四秒：用同一组公开条件估算开战后前 4 秒（含第 4 秒那一刻）的四件事 ——
## 敌方首次实际自主出手、我方首次实际自主出手、我方首次因耐力不足没出手、我方第一次实际掉生命。
##
## - 取值：当前合法摆法编出的我方（[method RunState.compile_player] 预览）、敌人的只读预览盘（不占正式物品编号）、
##   已生效的洞察（[method P07AndreusTen.insight]）、已选的战术（偷袭削血、抢先一步）。
## - 推演：[P07FourSecondContext] 隔离副本，原时间轮次序与定点单位，跑到 4 秒含边界；随机一律不开（暴击、概率、拳法连打取不中，
##   挑选取第一项），闪避不挂。不读真实战报、不动正式随机流与局内状态；[member BattleSim.started] 原样还回（这不是一场战斗）。
## - 认定：就绪但没付得起（[constant BattleEvent.ITEM_SKIPPED]）不算首动；全挡（格挡、护甲吸收后生命没动）不算掉血；
##   同一刻沿用原执行次序（事件序号），多行同刻标「同拍第几」。
## - 未知：敌人都不知道就四行全写「未知」且不推演（不借推演透露敌盘）；调用方标为未公开的敌方数值只让受影响的那一行写「未知」
##   （出手时刻 → 敌方首动，伤害 → 首次掉血）。能算到窗尾却没有的写「前 4 秒未见」。
## 洞察每层只推迟敌方自主定时攻击的首动 0.4 秒（[P07AndreusTenInsight]）；抢先一步只把我方最先就绪的那件提前 1.5 秒、最早到开战
## （[P07AndreusTenRush]）。两者都照实局那两条规则挂上去。
class_name P07FourSecond
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")

const V := 1
const WINDOW_SEC := 4.0

const FOE_FIRST := "foe_first"
const ME_FIRST := "me_first"
const ME_SHORT := "me_short"
const ME_HURT := "me_hurt"
const ROWS: Array[String] = [FOE_FIRST, ME_FIRST, ME_SHORT, ME_HURT]

## 行的状态
const SEEN := "seen"
const NONE := "none"          # 算到窗尾，没有
const UNKNOWN := "unknown"    # 缺信息

## 未知的原因
const U_NO_FOE := "no_foe"
const U_HIDDEN := "hidden"

## 调用方可标为未公开的敌方数值（opts.hide = {uid: [字段]}）
const H_TIME := "time"
const H_DAMAGE := "damage"

## 行的原因
const W_TIMED := "timed"
const W_INSIGHT := "insight"
const W_RUSH := "rush"
const W_STAMINA := "stamina"
const W_HIT := "hit"
const W_COST := "cost"
const W_OTHER := "other"

## 战术
const T_NONE := ""
const T_AMBUSH := "ambush"
const T_RUSH := "rush"
const T_FEINT := "feint"


static func window() -> int:
	return StatMath.from_float(WINDOW_SEC)


#region 入口
## 这一页能不能出现：固定普通或精英战点、敌人已知（原信息权限）。LIVE-SIGHT-01 起不看角色和开关
static func shown(run: RunState, node: MapNode) -> bool:
	if run == null or node == null:     # LIVE-SIGHT-01：所有角色都给；十牌相关的几项照旧只在 [method P07AndreusTen.on] 时算进去
		return false
	return NodeEvents.effective_type(node) in [&"battle", &"elite"] and EnemyKit.has_enemy(node.content)


## 局内估算：[param node] 是这一场的点。[param opts]：rush（按抢先一步算）、feint（按假退算：只影响省略项）、
## hide（{敌方 uid: [「time」/「damage」]} 未公开的数值）。不改局内任何东西
static func of_run(run: RunState, node: MapNode, opts: Dictionary = {}) -> Dictionary:
	if run == null or node == null or not EnemyKit.has_enemy(node.content):
		return unknown_all(U_NO_FOE)
	var foe := EnemyKit.spec_of(node.content, run.enemies, run.events.pool, run.items, true)
	if foe == null:
		return unknown_all(U_NO_FOE)
	var me := run.compile_player(true)
	var rush := bool(opts.get("rush", false)) and P07AndreusTen.holds(run, P07AndreusTen.RUSH)
	var tactic := T_RUSH if rush else (T_FEINT if bool(opts.get("feint", false)) else (T_AMBUSH if _ambush_armed(run) else T_NONE))
	var o := {
		"insight": P07AndreusTen.insight(run, node) if P07AndreusTen.on(run) else 0,
		"insight_step": P07AndreusTen.insight_step(run),
		"rush": rush,
		"cut": cut_pct(run, node, tactic),
		"tactic": tactic,
		"dodge": not P07AndreusTen.dodge_setup(run, tactic == T_FEINT).is_empty(),
		"hide": opts.get("hide", {}),
		"overtime": run.events.rules.overtime if run.events != null and run.events.rules != null else null,
		"names": [CombatantSpec.item_names(me, run.items), CombatantSpec.item_names(foe, run.items)],
	}
	var est := simulate(me, foe, o)
	var ins: Dictionary = est["inputs"]
	ins["foe"] = {"node": node.id, "enemy": String(node.content.get("enemy", "")), "strength": int(node.content.get("strength", 0))}
	ins["layout"] = layout_of(run.board)
	return est


## 偷袭削血（%）：抢先一步 20 ＋ 暗记；立了旗的偷袭按技能比例 ＋ 暗记（合并只取整一次，同 [method P07AndreusTen.ambush_boost]）；假退不偷袭
static func cut_pct(run: RunState, node: MapNode, tactic: String) -> int:
	var m := P07AndreusTen.marks(run, node) if node != null and P07AndreusTen.holds(run, P07AndreusTen.MARK) else 0
	if tactic == T_RUSH:
		return C.RUSH_PCT + C.MARK_PCT * m
	if tactic != T_AMBUSH:
		return 0
	var sk := run.skills.skill(P07EncounterActions.AMBUSH) as AssaultSkill
	return roundi(sk.hp_fraction * 100.0) + C.MARK_PCT * m if sk != null else 0


static func _ambush_armed(run: RunState) -> bool:
	return run.skills != null and run.skills.is_armed(P07EncounterActions.AMBUSH)


## 摆法：[[uid, 物品, x, y, 朝向]]，按 uid 排（换装前后比较用）
static func layout_of(board: GridInventory) -> Array:
	var out: Array = []
	if board == null:
		return out
	for it in board.items():
		var inst := it as ItemInstance
		out.append([inst.uid, String(inst.def.id) if inst.def != null else "", inst.origin.x, inst.origin.y, inst.rotation])
	out.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return out


## 敌人都不知道：四行全写未知，什么都不推演
static func unknown_all(why: String) -> Dictionary:
	var rows := {}
	for k in ROWS:
		rows[k] = _unknown(k, why)
	return {"v": V, "known": false, "window": window(), "end": 0, "over": false, "rows": rows, "order": [], "omit": {}, "inputs": {}}
#endregion


#region 推演
## 纯推演：[param me] / [param foe] 是编好的双方（不被改动）。[param o]：insight、rush、cut（%）、tactic、dodge、hide、overtime、
## names（[我方 {uid: 名}, 敌方 {uid: 名}]）。返回 {v, known, window, end, over, rows, order, omit, inputs}
static func simulate(me: CombatantSpec, foe: CombatantSpec, o: Dictionary = {}) -> Dictionary:
	var n := int(o.get("insight", 0))
	var cut := int(o.get("cut", 0))
	var me_n := me.set_rules.size()
	var foe_n := foe.set_rules.size()
	var hp0 := foe.max_hp
	if n > 0:
		foe.set_rules.append(P07AndreusTenInsight.rule_for(n, int(o.get("insight_step", C.INSIGHT_STEP))))
	if bool(o.get("rush", false)):
		me.set_rules.append(P07AndreusTenRush.rule_for())
	if cut > 0:
		foe.max_hp = maxi(1, int(roundf(float(foe.max_hp) * (1.0 - clampf(float(cut) / 100.0, 0.0, 1.0)))))     # 同 [method AssaultSkill.prepare_battle]
	var a := CombatantRuntime.from_spec(me, 0)
	var b := CombatantRuntime.from_spec(foe, 1)
	me.set_rules.resize(me_n)     # 运行体建好了：挂上去的规则与削过的上限原样还回
	foe.set_rules.resize(foe_n)
	foe.max_hp = hp0
	var ctx := P07FourSecondContext.make(a, b)
	ctx.overtime = OvertimeRules.or_default(o.get("overtime", null) as OvertimeRules)
	var pre := [_side_inputs(a), _side_inputs(b)]
	var started := BattleSim.started
	var res := BattleSim.run_context(ctx, WINDOW_SEC)
	BattleSim.started = started     # 推演不是一场战斗
	return read(ctx, res, o, pre)


static func _side_inputs(rt: CombatantRuntime) -> Dictionary:
	var st := BattleStats.RES_STAMINA
	var has := rt.resources.has(st)
	var top := 0
	for l in rt.block_layers:
		top = maxi(top, int(l["value"]))
	return {"hp": rt.resources.current(BattleStats.RES_HP), "stamina": rt.resources.current(st) if has else -1,
		"stamina_max": rt.resources.maximum(st) if has else -1, "stamina_regen": rt.stat(BattleStats.REGEN_STAMINA, 0),
		"armor": rt.stat(BattleStats.MAX_ARMOR, 0), "block": top}


## 从推演的日志读四行（[param pre] 是开战前双方的数）
static func read(ctx: BattleContext, res: BattleResult, o: Dictionary = {}, pre: Array = [{}, {}]) -> Dictionary:
	var names: Array = o.get("names", [{}, {}])
	var hide: Dictionary = o.get("hide", {})
	var moved := _moved(ctx)
	var rows := {}
	var stamina := int((pre[0] as Dictionary).get("stamina", -1))
	var blocked := 0
	var fires: Array = [[], []]
	var hurt_rc: BattleEvent = null
	var hurt_hit := false
	for ev in res.log:
		var e := ev as BattleEvent
		if e.name == BattleEvent.BATTLE_END:
			break
		match e.name:
			BattleEvent.ITEM_FIRED:
				if e.side in [0, 1] and String(e.payload.get("kind", "")) == String(RuleEngine.KIND_AUTO) and e.get_int(&"uid") != 0:
					(fires[e.side] as Array).append(e)
			BattleEvent.RESOURCE_CHANGED:
				if e.side != 0:
					continue
				var key := String(e.payload.get("key", ""))
				if key == String(BattleStats.RES_STAMINA):
					stamina = int(e.payload.get("current", stamina))
				elif key == String(BattleStats.RES_HP) and hurt_rc == null and int(e.payload.get("delta", 0)) < 0 \
						and String(e.payload.get("reason", "")) in [String(BattleEvent.REASON_DAMAGE), String(BattleEvent.REASON_COST)]:
					hurt_rc = e
					hurt_hit = String(e.payload.get("reason", "")) == String(BattleEvent.REASON_DAMAGE)
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0 and not rows.has(ME_SHORT) and String(e.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA):
					rows[ME_SHORT] = _row(ME_SHORT, e.time, e.seq, e.get_int(&"uid"), names[0], W_STAMINA, {"have": stamina})
			BattleEvent.DAMAGE:
				if e.side == 0 and hurt_rc != null and hurt_hit and not rows.has(ME_HURT):
					var src := e.get_int(&"source_side", -1)
					rows[ME_HURT] = _row(ME_HURT, hurt_rc.time, hurt_rc.seq, e.get_int(&"uid") if src == 1 else 0, names[1],
						W_HIT if src == 1 else W_OTHER, {"amount": e.get_int(&"amount"), "type": String(e.payload.get("type", "")),
						"blocked_before": blocked, "source_side": src})
				elif e.side == 0 and hurt_rc == null and e.get_int(&"amount") == 0 and not e.payload.has("cancelled") \
						and (e.get_int(&"block") > 0 or e.get_int(&"absorbed") > 0):
					blocked += 1     # 全挡：格挡 / 护甲吃掉了，生命没动
	if hurt_rc != null and not rows.has(ME_HURT):
		rows[ME_HURT] = _row(ME_HURT, hurt_rc.time, hurt_rc.seq, 0, {}, W_COST, {"amount": -int(hurt_rc.payload.get("delta", 0)),
			"blocked_before": blocked, "source_side": 0})     # 不是伤害（如【竭力】以血代耐）
	for side in [1, 0]:
		var key := FOE_FIRST if side == 1 else ME_FIRST
		var list: Array = fires[side]
		if list.is_empty():
			continue
		var e := list[0] as BattleEvent
		var uid := e.get_int(&"uid")
		var why := W_TIMED
		var extra := {"next": -1}
		var mv: Dictionary = (moved[side] as Dictionary).get(uid, {})
		if not mv.is_empty():
			why = W_INSIGHT if side == 1 else W_RUSH
			extra["from"] = int(mv["from"])
			extra["shift"] = int(mv["to"]) - int(mv["from"])
		for later in list.slice(1):
			if (later as BattleEvent).get_int(&"uid") == uid:
				extra["next"] = (later as BattleEvent).time
				break
		rows[key] = _row(key, e.time, e.seq, uid, names[side], why, extra)
	# 缺信息：只动受影响的那一行
	var hidden_time := false
	var hidden_dmg := false
	for uid in hide:
		var fields: Array = hide[uid]
		hidden_time = hidden_time or fields.has(H_TIME)
		hidden_dmg = hidden_dmg or fields.has(H_DAMAGE)
	if hidden_time:
		rows[FOE_FIRST] = _unknown(FOE_FIRST, U_HIDDEN)
	if hidden_dmg:
		rows[ME_HURT] = _unknown(ME_HURT, U_HIDDEN)
	var w := window()
	for k in ROWS:
		if not rows.has(k):
			rows[k] = {"key": k, "state": NONE, "t": -1, "seq": -1, "uid": 0, "name": "", "why": "", "rank": 0, "same": 0}
	var order := _rank(rows)
	var over := res.winner >= 0 and res.duration < w
	var out := {"v": V, "known": true, "window": w, "end": res.duration, "over": over, "winner": res.winner, "rows": rows, "order": order,
		"omit": _omit(ctx, o), "inputs": _inputs(res, o, pre, hide)}
	if bool(o.get("keep_log", false)):
		out["log"] = log_rows(res.log, w)
	return out


## 对照用：窗内的出手、跳过、伤害 [[事件, 时刻, 方, uid, 量]]（和同条件确定性战斗逐条比）
static func log_rows(events: Array, w: int) -> Array:
	var out: Array = []
	for ev in events:
		var e := ev as BattleEvent
		if e.time > w or e.name == BattleEvent.BATTLE_END:
			break
		if e.name in [BattleEvent.ITEM_FIRED, BattleEvent.ITEM_SKIPPED, BattleEvent.DAMAGE]:
			out.append([String(e.name), e.time, e.side, e.get_int(&"uid"), e.get_int(&"amount")])
	return out


static func _row(key: String, t: int, seq: int, uid: int, names: Dictionary, why: String, extra: Dictionary = {}) -> Dictionary:
	var out := {"key": key, "state": SEEN, "t": t, "seq": seq, "uid": uid, "name": String(names.get(uid, "")) if uid != 0 else "",
		"why": why, "rank": 0, "same": 0}
	out.merge(extra)
	return out


static func _unknown(key: String, why: String) -> Dictionary:
	return {"key": key, "state": UNKNOWN, "t": -1, "seq": -1, "uid": 0, "name": "", "why": why, "rank": 0, "same": 0}


## 洞察、抢先挪过谁：[我方 {uid: {from, to}}, 敌方 {uid: {from, to}}]
static func _moved(ctx: BattleContext) -> Array:
	var out: Array = [{}, {}]
	for side in [0, 1]:
		for r in (ctx.sides[side] as CombatantRuntime).rules:
			var rt := r as RuleRuntime
			if rt.rule == null or rt.rule.effects.is_empty():
				continue
			var fx: Object = rt.rule.effects[0]
			if fx is P07AndreusTenInsight and rt.state.has(P07AndreusTenInsight.LED):
				var led: Dictionary = rt.state[P07AndreusTenInsight.LED]
				for uid in led:
					(out[side] as Dictionary)[int(uid)] = {"from": int(led[uid][0]), "to": int(led[uid][1])}
			elif fx is P07AndreusTenRush and rt.state.has(P07AndreusTenRush.LED):
				var r2: Dictionary = rt.state[P07AndreusTenRush.LED]
				if r2.has("uid"):
					(out[side] as Dictionary)[int(r2["uid"])] = {"from": int(r2["from"]), "to": int(r2["to"])}
	return out


## 看见的行按（时刻, 原执行次序）排；同一刻的行标第几（rank）和共几行（same）
static func _rank(rows: Dictionary) -> Array:
	var seen: Array = []
	for k in ROWS:
		if String((rows[k] as Dictionary)["state"]) == SEEN:
			seen.append(k)
	seen.sort_custom(func(x: String, y: String) -> bool:
		var a: Dictionary = rows[x]
		var b: Dictionary = rows[y]
		return int(a["t"]) < int(b["t"]) or (int(a["t"]) == int(b["t"]) and int(a["seq"]) < int(b["seq"])))
	for k in seen:
		var r: Dictionary = rows[k]
		var same := seen.filter(func(x: String) -> bool: return int((rows[x] as Dictionary)["t"]) == int(r["t"]))
		if same.size() > 1:
			r["same"] = same.size()
			r["rank"] = same.find(k) + 1
	return seen


## 省略了什么：{crit, chance, pick（本窗内碰到几次、全按不中 / 第一项算）, dodge（这一场本该有闪避）, feint}
static func _omit(ctx: BattleContext, o: Dictionary) -> Dictionary:
	var out := {"crit": 0, "chance": 0, "pick": 0, "dodge": bool(o.get("dodge", false)), "feint": String(o.get("tactic", "")) == T_FEINT}
	var rolls: Array = (ctx as P07FourSecondContext).rolls if ctx is P07FourSecondContext else []
	for r in rolls:
		var d := r as Dictionary
		var p := String(d["purpose"])
		var need := int(d["need"])
		if p == "crit":
			if need > 0 and need < int(d["hi"]):
				out["crit"] = int(out["crit"]) + 1
		elif p in P07FourSecondContext.THRESHOLD:
			if need < 0 or (need > 0 and need < int(d["hi"])):
				out["chance"] = int(out["chance"]) + 1
		elif int(d["hi"]) > int(d["lo"]):
			out["pick"] = int(out["pick"]) + 1
	return out


## 记录这一次用了哪些公开条件（未公开的敌方数值不写进来）
static func _inputs(res: BattleResult, o: Dictionary, pre: Array, hide: Dictionary) -> Dictionary:
	var cds: Array = res.initial.get("cooldowns", [{}, {}])
	var cool: Array = [{}, {}]
	for side in [0, 1]:
		var src: Dictionary = cds[side] if side < cds.size() else {}
		for uid in src:
			if side == 1 and (hide.get(uid, []) as Array).has(H_TIME):
				continue
			(cool[side] as Dictionary)[int(uid)] = int(src[uid])
	return {"insight": int(o.get("insight", 0)), "rush": bool(o.get("rush", false)), "cut": int(o.get("cut", 0)),
		"tactic": String(o.get("tactic", "")), "cool": cool, "sides": pre.duplicate(true), "hidden": hide.keys()}


## 和参照比：每行 {move: earlier/later/same/appear/gone/unknown, delta, why}。why：item（换了一件）/ cool（同一件首次就绪变了）/
## stamina（我方初始耐力、上限或回复变了）/ guard（格挡或护甲变了）/ chain（别处连带）
static func compare(ref: Dictionary, now: Dictionary) -> Dictionary:
	var out := {}
	if ref.is_empty() or now.is_empty():
		return out
	for k in ROWS:
		var a: Dictionary = (ref.get("rows", {}) as Dictionary).get(k, {})
		var b: Dictionary = (now.get("rows", {}) as Dictionary).get(k, {})
		var sa := String(a.get("state", UNKNOWN))
		var sb := String(b.get("state", UNKNOWN))
		var d := {"move": "same", "delta": 0, "why": ""}
		if sa == UNKNOWN or sb == UNKNOWN:
			d["move"] = "unknown"
		elif sa == NONE and sb == NONE:
			d["move"] = "same"
		elif sa == NONE:
			d["move"] = "appear"
		elif sb == NONE:
			d["move"] = "gone"
		else:
			d["delta"] = int(b["t"]) - int(a["t"])
			d["move"] = "earlier" if int(d["delta"]) < 0 else ("later" if int(d["delta"]) > 0 else "same")
		if String(d["move"]) not in ["same", "unknown"] or (String(d["move"]) == "same" and int(a.get("uid", 0)) != int(b.get("uid", 0))):
			d["why"] = _why_moved(k, a, b, ref.get("inputs", {}), now.get("inputs", {}))
		out[k] = d
	return out


static func _why_moved(key: String, a: Dictionary, b: Dictionary, ia: Dictionary, ib: Dictionary) -> String:
	var mine := key != FOE_FIRST
	if mine and int(a.get("uid", 0)) != int(b.get("uid", 0)) and key != ME_HURT:
		return "item"
	var ca: Array = ia.get("cool", [{}, {}])
	var cb: Array = ib.get("cool", [{}, {}])
	var uid := int(b.get("uid", a.get("uid", 0)))
	if mine and key != ME_HURT and uid != 0 and int((ca[0] as Dictionary).get(uid, -1)) != int((cb[0] as Dictionary).get(uid, -1)):
		return "cool"
	var pa: Dictionary = (ia.get("sides", [{}, {}]) as Array)[0]
	var pb: Dictionary = (ib.get("sides", [{}, {}]) as Array)[0]
	for f in ["stamina", "stamina_max", "stamina_regen"]:
		if key in [ME_SHORT, ME_FIRST] and int(pa.get(f, 0)) != int(pb.get(f, 0)):
			return "stamina"
	for f in ["armor", "block"]:
		if key == ME_HURT and int(pa.get(f, 0)) != int(pb.get(f, 0)):
			return "guard"
	return "chain"
#endregion


#region 文本
const TEXT := {
	"head": {"zh": "前 4 秒 · 估算", "en": "First 4 s · estimate"},
	FOE_FIRST: {"zh": "敌方首动", "en": "Foe acts"},
	ME_FIRST: {"zh": "我方首动", "en": "You act"},
	ME_SHORT: {"zh": "首次缺耐", "en": "First stamina miss"},
	ME_HURT: {"zh": "首次掉血", "en": "First Health lost"},
	NONE: {"zh": "前 4 秒未见", "en": "Not in the first 4 s"},
	UNKNOWN: {"zh": "未知", "en": "Unknown"},
	"at": {"zh": "%s 秒", "en": "%s s"},
	W_INSIGHT: {"zh": "洞察推迟 %s 秒", "en": "insight +%s s"},
	W_RUSH: {"zh": "抢先提前 %s 秒", "en": "jump -%s s"},
	W_STAMINA: {"zh": "耐力剩 %s", "en": "%s stamina left"},
	"hurt": {"zh": "扣 %s", "en": "-%s"},
	"blocked": {"zh": "前 %d 下全挡", "en": "%d fully blocked before"},
	W_COST: {"zh": "以血代耐", "en": "paid in Health"},
	"same": {"zh": "同拍第 %d", "en": "same tick, #%d"},
	"over": {"zh": "%s 秒时已分胜负", "en": "Decided at %s s"},
	"omit": {"zh": "不计暴击、概率效果、闪避和隐藏阶段", "en": "Ignores crits, chance effects, dodge and hidden phases"},
	"omit_n": {"zh": "（本窗内略去：暴击 %d、概率 %d、随机挑选 %d）", "en": " (skipped here: crit %d, chance %d, random pick %d)"},
	U_NO_FOE: {"zh": "敌人未知，不估算", "en": "Foe unknown; no estimate"},
	"earlier": {"zh": "提前 %s 秒", "en": "%s s earlier"},
	"later": {"zh": "延后 %s 秒", "en": "%s s later"},
	"appear": {"zh": "新出现", "en": "now appears"},
	"gone": {"zh": "不再出现", "en": "no longer happens"},
	"item": {"zh": "换了一件", "en": "different item"},
	"cool": {"zh": "冷却变了", "en": "cooldown changed"},
	"stamina_why": {"zh": "耐力变了", "en": "stamina changed"},
	"guard": {"zh": "防护变了", "en": "defense changed"},
	"chain": {"zh": "连带", "en": "knock-on"},
	"paren": {"zh": "%s（%s）", "en": "%s (%s)"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 定点秒 → 「1.6」（整十分之一写一位，不整的照实写到最小时间单位，如 4.0001）
static func secs(t: int) -> String:
	if t % StatMath.from_float(0.1) == 0:
		return String.num(StatMath.to_float(t), 1)
	return String.num(StatMath.to_float(t), 4)


## 一行：「敌方首动 · 1.6 秒 · 长矛 · 洞察推迟 0.4 秒」
static func row_text(row: Dictionary) -> String:
	var parts: Array[String] = [tx(String(row.get("key", "")))]
	var state := String(row.get("state", UNKNOWN))
	if state != SEEN:
		parts.append(tx(state))
		return " · ".join(parts)
	parts.append(tx("at") % secs(int(row["t"])))
	if String(row.get("name", "")) != "":
		parts.append(String(row["name"]))
	match String(row.get("why", "")):
		W_INSIGHT:
			parts.append(tx(W_INSIGHT) % secs(int(row.get("shift", 0))))
		W_RUSH:
			parts.append(tx(W_RUSH) % secs(-int(row.get("shift", 0))))
		W_STAMINA:
			parts.append(tx(W_STAMINA) % String.num(StatMath.to_float(int(row.get("have", 0))), 1))
		W_HIT, W_OTHER:
			parts.append(tx("hurt") % String.num(StatMath.to_float(int(row.get("amount", 0))), 1))
		W_COST:
			parts.append(tx(W_COST))
	if int(row.get("blocked_before", 0)) > 0:
		parts.append(tx("blocked") % int(row["blocked_before"]))
	if int(row.get("same", 0)) > 1:
		parts.append(tx("same") % int(row["rank"]))
	return " · ".join(parts)


## 四行 + 省略项（+ 提前分胜负）
static func lines(est: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if not bool(est.get("known", false)):
		out.append(tx(U_NO_FOE))
		return out
	for k in ROWS:
		out.append(row_text((est["rows"] as Dictionary)[k]))
	if bool(est.get("over", false)):
		out.append(tx("over") % secs(int(est["end"])))
	out.append(omit_text(est.get("omit", {})))
	return out


static func omit_text(om: Dictionary) -> String:
	var s := tx("omit")
	var n := [int(om.get("crit", 0)), int(om.get("chance", 0)), int(om.get("pick", 0))]
	if n[0] + n[1] + n[2] > 0:
		s += tx("omit_n") % n
	return s


## 和参照比的那一小段：「提前 0.4 秒 · 冷却变了」（没变 = ""）
static func move_text(d: Dictionary) -> String:
	var mv := String(d.get("move", "same"))
	var parts: Array[String] = []
	match mv:
		"earlier", "later":
			parts.append(tx(mv) % secs(absi(int(d["delta"]))))
		"appear", "gone":
			parts.append(tx(mv))
	var why := String(d.get("why", ""))
	if why != "" and (not parts.is_empty() or why == "item"):
		parts.append(tx("stamina_why" if why == "stamina" else why))
	return " · ".join(parts)
#endregion

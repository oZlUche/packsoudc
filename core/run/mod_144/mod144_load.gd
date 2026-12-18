## MOD-144：背包负重对走图与开场的实际影响（候选，不改宿主、不改路线 / 角色牌 / 餐食公式）。
##
## 原规则（[RunState]）：[method RunState.carry_weight] = 棋盘重量（按 [member RunContext.weight_pct] 打折，如操练）+ 大地【磐石】加重；
## [method RunState.carry_capacity] = 角色上限 ×（1 + 科技 %）+ 加算；[EncumbranceRules] 按「负重 / 上限」定级（上限 ≤ 0 = 轻装）；
## [method RunState.refresh_encumbrance] 把这一级的走路倍数写进 [member MapTravel.action_cost_mult]（熟门熟路的免费步另写，独立），
## 级数真变了才发 encumbrance_changed；[method RunState.compile_player] 开战时把这一级的减益（急速给道具，耐力回复 / 上限给基线）编进去。
## 这里在外面加：
## - 只读分项 [method view]：重量（通用 = 棋盘原重；其他来源 = 打折差额、磐石加重）、上限（角色基础、其他来源）、级别、走路倍数、
##   独立免费步、开场减益逐项；按本卡开关给「生效值」（关 = 级别效果都回基础：倍数 1、无减益；免费步与其他修正照旧）。附凭据。
## - 真实出发 [method depart]：凭据复核（同一份装备与上限），变了 = stale；通过后按开关落地（关 = 把章节负重规则挪开、开 = 放回）
##   并走原 refresh_encumbrance 一次，核走路倍数、免费步与预览一致，数级别通知次数。
## - 锁定开场 [method lock]：用原 compile_player 编一次，记下这一场的级别与减益；之后换开关、换件都不重算这一场。
class_name Mod144Load
extends RefCounted

const WHY_NO_RUN := "no_run"
const WHY_STALE := "stale"
const WHY_CHECK := "check"
const WHY_BAD := "bad_request"

## 级别变化的起因：装卸 = 按原提示；切开关 / 读档 = 只刷新界面、不提示（Codex #2023 答复 2）
const CAUSE_LAYOUT := "layout"
const CAUSE_SWITCH := "switch"
const CAUSE_LOAD := "load"

## 关负重时挪开的章节规则（按局存，不进存档：读档时章节会重新给）
const HELD_META := &"mod144_held_rules"


## 这一局的负重规则（关着时挪开的那份也算）
static func rules_of(run: RunState) -> EncumbranceRules:
	if run == null:
		return null
	if run.encumbrance != null:
		return run.encumbrance
	return run.get_meta(HELD_META) as EncumbranceRules if run.has_meta(HELD_META) else null


static func view(run: RunState, cfg: Mod144Config = null) -> Dictionary:
	if run == null or run.board == null:
		return {"why": WHY_NO_RUN, "ticket": {}}
	var on := cfg == null or cfg.enabled
	var rules := rules_of(run)
	var ctx := run.buff_context()
	var raw := ItemWeight.total(run.board)
	var scaled := ItemWeight.total_scaled(run.board, ctx.weight_pct)
	var earth := EarthHeavenPerk.extra_weight(run)
	var base_cap := run.character.weight_capacity if run.character != null else 0
	var cap := ctx.carry_capacity_of(base_cap) if base_cap > 0 else 0
	var weight := scaled + earth
	var level := rules.level_of(weight, cap) if rules != null else 0
	var out := {
		"why": "", "enabled": on, "reason": cfg.reason if cfg != null else "",
		"weight": {"generic": raw, "pct_rules": scaled - raw, "earth": earth, "total": weight},
		"capacity": {"base": base_cap, "other": cap - base_cap if base_cap > 0 else 0, "total": cap},
		"has_rules": rules != null, "level": level, "name": rules.name_of(level) if rules != null else "",
		"mult": rules.travel_mult_of(level) if rules != null else 1,
		"free_step_every": ctx.free_step_every,
	}
	var mods := rules.combat_mods(level, run.effective_baseline()) if rules != null else {"items": [], "baseline": []}
	out["combat"] = {"items": _mods(mods["items"]), "baseline": _mods(mods["baseline"])}
	out["effective"] = {"level": level if on else 0, "mult": int(out["mult"]) if on else 1, "free_step_every": ctx.free_step_every,
		"combat": out["combat"] if on else {"items": [], "baseline": []}}
	out["ticket"] = _ticket(run, out)
	return out


static func _mods(list: Array) -> Array:
	var out: Array = []
	for m in list:
		var sm := m as StatModifier
		out.append([String(sm.stat), int(sm.mode), snappedf(sm.amount, 0.0001)])
	return out


## 按开关落地：关 = 挪开章节规则，开 = 放回；然后走原 refresh_encumbrance。
## 返回 {changed: 级别通知次数（原信号，界面刷新用，至多 1）, levels, cause, prompt: 只有装卸引起的变化才提示}
static func apply(run: RunState, cfg: Mod144Config, cause: String = CAUSE_LAYOUT) -> Dictionary:
	var on := cfg == null or cfg.enabled
	if on and run.encumbrance == null and run.has_meta(HELD_META):
		run.encumbrance = run.get_meta(HELD_META) as EncumbranceRules
		run.remove_meta(HELD_META)
	elif not on and run.encumbrance != null:
		run.set_meta(HELD_META, run.encumbrance)
		run.encumbrance = null
	var box := {"n": 0, "levels": []}
	var hook := func(lv: int) -> void:
		box["n"] = int(box["n"]) + 1
		(box["levels"] as Array).append(lv)
	run.encumbrance_changed.connect(hook)
	run.refresh_encumbrance()
	run.encumbrance_changed.disconnect(hook)
	return {"changed": int(box["n"]), "levels": box["levels"], "cause": cause,
		"prompt": int(box["n"]) > 0 and cause == CAUSE_LAYOUT}


## 真实出发：同一份数据重核后落地
static func depart(run: RunState, ticket: Dictionary, cfg: Mod144Config = null) -> Dictionary:
	if run == null or not (ticket.get("stamp", null) is String):
		return {"ok": false, "why": WHY_BAD}
	var now := view(run, cfg)
	if String((now["ticket"] as Dictionary).get("stamp", "")) != String(ticket["stamp"]):
		return {"ok": false, "why": WHY_STALE, "view": now}
	var fx := apply(run, cfg, CAUSE_LAYOUT)
	var eff: Dictionary = now["effective"]
	var bad: Array = []
	if run.travel != null and run.travel.action_cost_mult != int(eff["mult"]):
		bad.append("mult %d/%d" % [run.travel.action_cost_mult, int(eff["mult"])])
	if run.travel != null and run.travel.free_step_every != int(eff["free_step_every"]):
		bad.append("free_step")
	if run.encumbrance_level() != int(eff["level"]):
		bad.append("level")
	var res := {"ok": bad.is_empty(), "why": "" if bad.is_empty() else WHY_CHECK, "level": int(eff["level"]), "mult": int(eff["mult"]),
		"free_step_every": int(eff["free_step_every"]), "notices": int(fx["changed"]), "prompt": bool(fx["prompt"])}
	if not bad.is_empty():
		res["check"] = bad
	return res


## 锁定这一场的开场：按开关落地后用原 compile_player 编一次，记下级别与减益（之后不重算）
static func lock(run: RunState, cfg: Mod144Config = null) -> Dictionary:
	apply(run, cfg, CAUSE_SWITCH)
	var v := view(run, cfg)
	var spec := run.compile_player()
	return {"level": int((v["effective"] as Dictionary)["level"]), "combat": (v["effective"] as Dictionary)["combat"], "spec": spec,
		"max_stamina": spec.baseline.total_of(BattleStats.MAX_STAMINA) if spec != null and spec.baseline != null else 0}


static func _ticket(run: RunState, v: Dictionary) -> Dictionary:
	var lay: Array = []
	for it in run.board.items():
		var inst := it as ItemInstance
		lay.append([inst.uid, String(inst.def.id), inst.origin.x, inst.origin.y, inst.rotation])
	lay.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var key := [lay, v["weight"], v["capacity"], v["level"], v["mult"], v["free_step_every"], v["enabled"], v["has_rules"],
		String(run.character_id)]
	return {"stamp": str(hash(JSON.stringify(key)))}

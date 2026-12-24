## P07-L2-17 A2 · 安德烈乌斯闪避的隔离事件（不接战斗结算，只给 L1-18 判定样本）：一场战斗里每次敌方出手、己方出手和
## 其他掉血按发生先后送进来，这里给出必闪、概率闪避、层数前后、判定来源、实际损失和各张牌的额外收益。
##
## - 【闪避】：任意信仰的安德烈乌斯开场 1 层，轻步每份再加 1，最多 8 层（溢出丢弃）；每层 5 个百分点，无自然衰减，战后清空
## - 01P3 躲藏：开战快照的常驻百分点（[method hide_pct]：10 ＋ 包内可用空格，最多 10 ＋ 剩余负重每完整 10%，最多 10；
##   上限无效时负重项为零；空格按格去重，禁用格不算）
## - 01S4 假退：前两次合格来袭各耗一次必闪（不掷、不耗层数、多段只耗一次）
## - 概率闪避：必闪用完后按常驻 ＋ 层数掷一次，最高 70%；成功层数减半向下取整，失败不变
## - 合格来袭只有敌方的独立出手（`hit`）；明确不可闪避（`undodgeable`）、独立持续、反伤、自损、场地、独立固定扣血都不判定、
##   不耗必闪。闪过时整次落空，伤害、附着和吸血都不发生
## - 借势：每次闪过（必闪或概率）回 3 × 份数耐力，不超过上限，多段只一次，零层也算
## - 识破：敌方出手第一次真要扣生命时一次用尽，每份抵 4 ＋ 2 × 洞察层数，最低扣到 0，不耗洞察
## - 01P1 先手准备：首次实际掉血前，第 N 次自主武器命中加 3 × N；未命中不增长也不中断；任何来源实际掉血即结束，全挡住照常
## - 乘机：本场第一次自主命中每份加 4，敌方尚未自主出手（落空也算出手）时改为 8，只一档、只一次
## - 游走：已付费的自主出手计数（出手即计，落空也算，多段一次；调用、追加、反击不计），每三次补 N 层（N = 份数）；
##   触发后不设冷却（LIVE-ANDREUS-01：专案第 7 节取消原 3 秒不计数），六次快速出手补两轮；单场可触发第四次及以后
## 同一出手身份重发回首次结果（重放不重掷）。取样 0～99 可由调用方给，否则只由种子和出手身份决定。时间用十分之一秒的整数。
class_name P07AndreusCombosDodge
extends RefCounted

const V := 1
const LAYER_PCT := 5
const LAYER_MAX := 8
const START_LAYERS := 1
const PCT_CAP := 70
const SURE := 2
const HIDE_BASE := 10
const HIDE_CELLS_MAX := 10
const HIDE_LOAD_MAX := 10
const LEAN_STAMINA := 3
const SEE_BASE := 4
const SEE_PER_INSIGHT := 2
const HEAD_STEP := 3
const WAIT_LATE := 4
const WAIT_EARLY := 8
const RAT_EVERY := 3
const RAT_MAX := 3

## 敌方出手的种类
const F_HIT := "hit"                 # 可闪避的独立出手
const F_UNDODGEABLE := "undodgeable" # 明确不可闪避的出手（不判定，但算敌方出手、可被识破）
const F_DOT := "dot"
const F_REFLECT := "reflect"
const F_SELF := "self"
const F_FIELD := "field"
const F_FIXED := "fixed"
const FOE_KINDS: Array[String] = [F_HIT, F_UNDODGEABLE, F_DOT, F_REFLECT, F_SELF, F_FIELD, F_FIXED]
## 己方出手的种类（只有 own 是自主出手）
const M_OWN := "own"
const M_CALL := "call"
const M_EXTRA := "extra"
const M_COUNTER := "counter"
const MY_KINDS: Array[String] = [M_OWN, M_CALL, M_EXTRA, M_COUNTER]
## 判定来源
const SRC_SURE := "sure"
const SRC_CHANCE := "chance"
const SRC_ROLL_MISS := "roll_miss"
const SRC_SKIP := "skip"

## ANDREUS-02 残影：每份 15%，概率闪避成功后免于这一次层数减半
const AFTER_PCT := 15
const AFTER_MAX := 5

const X_OK := ""
const X_BAD := "bad"
const X_ID := "id_kind"           # 同一出手身份换了种类（敌我混用）


## 一场战斗。[param o]：light 轻步份数、rat 游走份数、lean 借势份数、see 识破份数、wait 乘机份数、insight 洞察层数、
## feint 选了假退、hide 躲藏常驻百分点（没有 01P3 为 0）、head 持先手准备、stamina / stamina_max、seed
static func fresh(o: Dictionary = {}) -> Dictionary:
	var s := {"v": V, "layers": mini(LAYER_MAX, int(o.get("start", START_LAYERS)) + int(o.get("light", 0))), "hide": int(o.get("hide", 0)),
		"sure": SURE if bool(o.get("feint", false)) else 0, "rat": clampi(int(o.get("rat", 0)), 0, RAT_MAX), "rat_count": 0,
		"rat_fired": 0, "lean": int(o.get("lean", 0)), "see": int(o.get("see", 0)), "see_used": false,
		"insight": int(o.get("insight", 0)), "wait": int(o.get("wait", 0)), "wait_done": false, "foe_acted": false,
		"head": bool(o.get("head", false)), "head_n": 0, "head_over": false, "stamina": int(o.get("stamina", 0)),
		"stamina_max": int(o.get("stamina_max", 0)), "lost": 0, "seed": int(o.get("seed", 0)), "seen": {}, "log": []}
	if int(o.get("after", 0)) > 0:
		s["after"] = clampi(int(o["after"]), 0, AFTER_MAX)     # 残影份数（没有就不写，原记录逐字不变）
	return s


#region 开战前
## 躲藏常驻百分点。[param free_cells] 包内可放物品的空格（可重复、跨包），[param disabled] 禁用格；
## [param weight] / [param capacity] 实重与上限（上限 ≤ 0 时负重项为零）
static func hide_pct(free_cells: Array, disabled: Array, weight: int, capacity: int) -> Dictionary:
	var cells := {}
	for c in free_cells:
		if not c in disabled:
			cells[c] = true
	var by_cells := mini(HIDE_CELLS_MAX, cells.size())
	var by_load := 0
	if capacity > 0:
		by_load = clampi(floori(10.0 * float(capacity - weight) / float(capacity)), 0, HIDE_LOAD_MAX)
	return {"cells": cells.size(), "by_cells": by_cells, "by_load": by_load, "pct": HIDE_BASE + by_cells + by_load}


## 轻步：开场已经满层时不再给（隐藏）
static func light_hidden(copies: int) -> bool:
	return START_LAYERS + copies >= LAYER_MAX


## 游走：选满三份退出候选
static func rat_hidden(copies: int) -> bool:
	return copies >= RAT_MAX


## 当前概率闪避率（不含必闪）
static func chance(s: Dictionary) -> int:
	return mini(PCT_CAP, int(s["hide"]) + LAYER_PCT * int(s["layers"]))
#endregion


#region 事件
## 敌方出手。[param ev]：id 出手身份、t 时间、kind（[constant FOE_KINDS]）、segments 段数、loss 落地时的实际生命损失
## （已过护甲格挡）、roll 取样（可省）。返回 {ok, why, state, res}；res 见 [method _foe_rec]
static func foe(s0: Dictionary, ev: Dictionary) -> Dictionary:
	var id := String(ev.get("id", ""))
	var kind := String(ev.get("kind", F_HIT))
	if id == "" or not kind in FOE_KINDS:
		return _no(s0, X_BAD)
	var again := _replay(s0, id, "foe")
	if not again.is_empty():
		return again
	var s := s0.duplicate(true)
	var rec := {"side": "foe", "id": id, "t": int(ev.get("t", 0)), "kind": kind, "segments": maxi(1, int(ev.get("segments", 1))),
		"layers_before": int(s["layers"]), "sure_before": int(s["sure"]), "src": SRC_SKIP, "pct": -1, "roll": -1,
		"loss_in": maxi(0, int(ev.get("loss", 0))), "absorbed": 0, "loss": 0, "stamina": 0}
	var dodged := false
	if kind in [F_HIT, F_UNDODGEABLE]:
		s["foe_acted"] = true
	if kind == F_HIT:
		if int(s["sure"]) > 0:
			s["sure"] = int(s["sure"]) - 1
			rec["src"] = SRC_SURE
			dodged = true
		else:
			var pct := chance(s)
			var roll := int(ev["roll"]) if ev.has("roll") else roll_of(s, id)
			rec["pct"] = pct
			rec["roll"] = roll
			if roll < pct:
				dodged = true
				rec["src"] = SRC_CHANCE
				var after := int(s.get("after", 0))
				if after > 0 and int(s["layers"]) > 0:     # ANDREUS-02 残影：这一次不减层的机会（另掷一次，不动闪避那一掷）
					var keep := int(ev["after_roll"]) if ev.has("after_roll") else roll_of(s, id + "|after")
					rec["after_pct"] = mini(100, after * AFTER_PCT)
					rec["after_roll"] = keep
					rec["kept"] = keep < int(rec["after_pct"])
				if not bool(rec.get("kept", false)):
					s["layers"] = floori(int(s["layers"]) / 2.0)
			else:
				rec["src"] = SRC_ROLL_MISS
	var hurt: int = 0 if dodged else int(rec["loss_in"])
	if dodged:
		var gain := mini(LEAN_STAMINA * int(s["lean"]), maxi(0, int(s["stamina_max"]) - int(s["stamina"])))
		s["stamina"] = int(s["stamina"]) + gain
		rec["stamina"] = gain
	elif hurt > 0 and kind in [F_HIT, F_UNDODGEABLE] and int(s["see"]) > 0 and not bool(s["see_used"]):
		var absorb := int(s["see"]) * (SEE_BASE + SEE_PER_INSIGHT * int(s["insight"]))
		s["see_used"] = true
		rec["absorbed"] = mini(absorb, hurt)
		hurt = maxi(0, hurt - absorb)
	rec["loss"] = hurt
	_lose(s, hurt)
	rec["layers_after"] = int(s["layers"])
	rec["sure_after"] = int(s["sure"])
	rec["dodged"] = dodged
	return _keep(s, id, rec)


## 己方出手。[param ev]：id、t、kind（[constant MY_KINDS]）、hit 是否命中、paid 是否已付费（默认是）、segments。
## res：{layers_before, layers_after, counted, rat_fired, head_n, head, wait, extra}
static func mine(s0: Dictionary, ev: Dictionary) -> Dictionary:
	var id := String(ev.get("id", ""))
	var kind := String(ev.get("kind", M_OWN))
	if id == "" or not kind in MY_KINDS:
		return _no(s0, X_BAD)
	var again := _replay(s0, id, "me")
	if not again.is_empty():
		return again
	var s := s0.duplicate(true)
	var t := int(ev.get("t", 0))
	var own := kind == M_OWN
	var hit := bool(ev.get("hit", true))
	var rec := {"side": "me", "id": id, "t": t, "kind": kind, "hit": hit, "segments": maxi(1, int(ev.get("segments", 1))),
		"layers_before": int(s["layers"]), "counted": false, "rat_fired": false, "head_n": 0, "head": 0, "wait": 0}
	if own and bool(ev.get("paid", true)) and int(s["rat"]) > 0:
		rec["counted"] = true
		s["rat_count"] = int(s["rat_count"]) + 1
		if int(s["rat_count"]) >= RAT_EVERY:
			s["rat_count"] = 0
			s["layers"] = mini(LAYER_MAX, int(s["layers"]) + int(s["rat"]))
			s["rat_fired"] = int(s["rat_fired"]) + 1
			rec["rat_fired"] = true
	if own and hit:
		if bool(s["head"]) and not bool(s["head_over"]):
			s["head_n"] = int(s["head_n"]) + 1
			rec["head_n"] = int(s["head_n"])
			rec["head"] = HEAD_STEP * int(s["head_n"])
		if int(s["wait"]) > 0 and not bool(s["wait_done"]):
			s["wait_done"] = true
			rec["wait"] = int(s["wait"]) * (WAIT_LATE if bool(s["foe_acted"]) else WAIT_EARLY)
	rec["extra"] = int(rec["head"]) + int(rec["wait"])
	rec["layers_after"] = int(s["layers"])
	rec["rat_count"] = int(s["rat_count"])
	return _keep(s, id, rec)


## STAR-LINES-01：别处补 [param n] 层，封顶照旧
static func give(s: Dictionary, n: int) -> void:
	s["layers"] = mini(LAYER_MAX, int(s["layers"]) + maxi(0, n))


## 其他来源的实际掉血（持续伤害、自损等已在 [method foe] 里的除外）：只为结束先手准备记账
static func other_loss(s0: Dictionary, ev: Dictionary) -> Dictionary:
	var id := String(ev.get("id", ""))
	if id == "":
		return _no(s0, X_BAD)
	var again := _replay(s0, id, "loss")
	if not again.is_empty():
		return again
	var s := s0.duplicate(true)
	var amount := maxi(0, int(ev.get("amount", 0)))
	_lose(s, amount)
	return _keep(s, id, {"side": "loss", "id": id, "t": int(ev.get("t", 0)), "loss": amount, "layers_before": int(s["layers"]),
		"layers_after": int(s["layers"])})


static func roll_of(s: Dictionary, id: String) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = ("%d|dodge|%s" % [int(s["seed"]), id]).hash()
	return r.randi_range(0, 99)
#endregion


#region 显示与交接
## 面板一行：{sure, layers, hide, pct, line}，如「必闪 ×2 · 闪避 45%（5 层 25% ＋ 躲藏 20%）」
static func panel(s: Dictionary, lang: String = "zh") -> Dictionary:
	var pct := chance(s)
	var parts := text("layers", lang) % [int(s["layers"]), LAYER_PCT * int(s["layers"])]
	if int(s["hide"]) > 0:
		parts += text("plus_hide", lang) % int(s["hide"])
	var line := text("rate", lang) % [pct, parts]
	if int(s["sure"]) > 0:
		line = text("sure_n", lang) % int(s["sure"]) + " · " + line
	return {"sure": int(s["sure"]), "layers": int(s["layers"]), "hide": int(s["hide"]), "pct": pct, "line": line}


## 给 L1-18：按发生先后的每次判定
static func snapshot(s: Dictionary) -> Array:
	return (s["log"] as Array).duplicate(true)


## 本场先手准备累计加了多少
static func head_total(s: Dictionary) -> int:
	var n := 0
	for rec in s["log"]:
		n += int((rec as Dictionary).get("head", 0))
	return n


const TEXT := {
	"zh": {
		"sure_n": "必闪 ×%d", "rate": "闪避 %d%%（%s）", "layers": "%d 层 %d%%", "plus_hide": " ＋ 躲藏 %d%%",
		SRC_SURE: "必闪", SRC_CHANCE: "概率闪过", SRC_ROLL_MISS: "没闪过", SRC_SKIP: "不判定",
	},
	"en": {
		"sure_n": "Sure dodge x%d", "rate": "Dodge %d%% (%s)", "layers": "%d stacks %d%%", "plus_hide": " + Hide %d%%",
		SRC_SURE: "sure dodge", SRC_CHANCE: "dodged", SRC_ROLL_MISS: "not dodged", SRC_SKIP: "not judged",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))
#endregion


static func _lose(s: Dictionary, amount: int) -> void:
	if amount <= 0:
		return
	s["lost"] = int(s["lost"]) + amount
	if bool(s["head"]):
		s["head_over"] = true


static func _replay(s: Dictionary, id: String, side: String) -> Dictionary:
	var seen: Dictionary = s["seen"]
	if not seen.has(id):
		return {}
	var rec: Dictionary = (seen[id] as Dictionary).duplicate(true)
	if String(rec["side"]) != side:
		return _no(s, X_ID)
	rec["replay"] = true
	return {"ok": true, "why": X_OK, "state": s, "res": rec}


static func _keep(s: Dictionary, id: String, rec: Dictionary) -> Dictionary:
	(s["seen"] as Dictionary)[id] = rec.duplicate(true)
	(s["log"] as Array).append(rec.duplicate(true))
	var out := rec.duplicate(true)
	out["replay"] = false
	return {"ok": true, "why": X_OK, "state": s, "res": out}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": {}}

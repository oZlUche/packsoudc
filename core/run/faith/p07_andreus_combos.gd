## P07-L2-17 A1 · 安德烈乌斯十张专属牌：资格表、五个正常质变位的选牌、非支付组合对照（纯规则，不动正式局）。
##
## - 十张牌（[constant IDS]）：每张的种类、路线、所需系统、使用时机、必须输入、实际后果和本批尚未接上的部分。
##   本批按第三批设计第 4 节与十牌表，旧 1T 的八张只作历史样本（[constant OLD]，编号相同、规则不同的
##   都写明），新牌不并入旧样本的实测。
## - 选牌（[method fresh] / [method rows] / [method pick] / [method pick_generic] / [method pass_slot]）：明确无信后，在
##   6、12、18、24、30 级五个正常质变位各选一张：本角色未选的专属牌或该位的通用回退，任意混选，整趟最多五张，不重复。
##   同一位只能选一次；走过的位错过不补。缺系统的牌隐藏；整趟已无机会的牌标灰写原因、不能选；临时缺目标的牌照样
##   可选，只写条件。
## - 非支付组合（[method raid] / [method first_strikes] / [method chaos_after] / [method page]）：偷袭削血（基础 30%，
##   抢先一步改 20%，每个暗记再加 5%，合计只取整一次，取整用真实偷袭技能自己的算法）；洞察（暗记 + 探头，最多 5 层，
##   每层让敌方首动晚 0.4 秒，只一次）；抢先一步让己方一件定时武器首动早 1.5 秒（最早开战时）；眼力连取后的趁乱脱身率
##   （按累计原始实格和整理后负重，读 L2-16 的 [P07EscapeOdds]，探头只加一次）；战前页（读 L2-13 的
##   [P07ActionChoice]：实际偷袭与假退二选一，偷取失手后仍可假退，概率脱身失败直接开战）。
## - 谈判与讨个价的联用只列输入和预期，支付取 L2-16 经核的版本（acceptance ransom-ten），这里不另写公式。
## 时间都用十分之一秒的整数（12 = 1.2 秒），避免小数显示。
class_name P07AndreusCombos
extends RefCounted

const AC := preload("res://core/run/faith/p07_action_choice.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")

const V := 1
const IDS: Array[String] = ["01P1", "01P2", "01P3", "01P4", "01P5", "01S1", "01S2", "01S3", "01S4", "01S5"]
## 本批新增的两张（不在旧 1T 的八张里）
const NEW_IDS: Array[String] = ["01P5", "01S5"]
## 明确无信后的五个正常质变位
const SLOTS: Array[int] = [6, 12, 18, 24, 30]
const MAX_CARDS := 5

#region 牌的分类
const PASSIVE := "passive"
const SPECIAL := "special"
## 路线（只表示主要用途，不限制混选）
const R_DODGE := "dodge"
const R_THEFT := "theft"
const R_SCOUT := "scout"
const R_FLEX := "flex"        # 先手准备：侦察和闪避都能配
const R_ANY := "any"          # 抢先一步、谈判、讨个价
## 牌要的系统：本趟没有就隐藏
const SYS_AMBUSH := "ambush"
const SYS_STEAL := "steal"
const SYS_RANSOM := "ransom"
const SYS_DODGE := "dodge"
const SYS_INSIGHT := "insight"
const SYSTEMS: Array[String] = [SYS_AMBUSH, SYS_STEAL, SYS_RANSOM, SYS_DODGE, SYS_INSIGHT]
## 本批演练里由谁结算
const W_HERE := "here"            # 本模块（削血、首动、洞察）
const W_UPSTREAM := "upstream"    # 已交的上游模块（L2-13 页面、L2-15 原池、L2-16 脱身率）
const W_EVENTS := "events"        # 战斗内的事件，A2 用隔离事件给 L1-18
const W_PAY := "pay"              # 支付：取 L2-16 经核版本，未在这里结算

## {id: [种类, 路线, 系统, 结算方, 上游]}
const CARDS := {
	"01P1": [PASSIVE, R_FLEX, [], W_EVENTS, ""],
	"01P2": [PASSIVE, R_ANY, [SYS_RANSOM], W_PAY, "L2-16"],
	"01P3": [PASSIVE, R_DODGE, [SYS_DODGE], W_EVENTS, ""],
	"01P4": [PASSIVE, R_SCOUT, [SYS_AMBUSH, SYS_INSIGHT], W_HERE, "L2-15"],
	"01P5": [PASSIVE, R_THEFT, [SYS_STEAL], W_UPSTREAM, "L2-15"],
	"01S1": [SPECIAL, R_ANY, [SYS_AMBUSH], W_HERE, ""],
	"01S2": [SPECIAL, R_ANY, [SYS_RANSOM], W_PAY, "L2-16"],
	"01S3": [SPECIAL, R_SCOUT, [SYS_INSIGHT], W_HERE, "L2-16"],
	"01S4": [SPECIAL, R_DODGE, [SYS_DODGE], W_EVENTS, "L2-13"],
	"01S5": [SPECIAL, R_THEFT, [SYS_STEAL], W_UPSTREAM, "L2-16"],
}
#endregion

#region 选牌
const F_OK := ""
const F_UNDECLARED := "undeclared"   # 没有明确选无信
const F_FAITH := "has_faith"         # 奉神中（改信后暂停）
const F_OTHER := "other_character"
const X_OK := ""
const X_NOT_SLOT := "not_slot"       # 不是五个正常位之一（开局、改信重选、额外质变、手艺位都不给专属牌）
const X_SLOT_USED := "slot_used"     # 这一位已经选过
const X_MISSED := "missed"           # 这一位已经走过，错过不补
const X_FULL := "full"               # 五张专属已满
const X_TAKEN := "taken"
const X_HIDDEN := "hidden"           # 本趟没有它要的系统
const X_DEAD := "dead"               # 整趟已无机会（调用方给原因）
const X_UNKNOWN := "unknown"
const REASONS: Array[String] = [F_UNDECLARED, F_FAITH, F_OTHER, X_NOT_SLOT, X_SLOT_USED, X_MISSED, X_FULL, X_TAKEN, X_HIDDEN,
	X_DEAD, X_UNKNOWN]
## 选牌页每张牌的状态
const S_OPEN := "open"
const S_TAKEN := "taken"
const S_GREY := "grey"
const S_HIDDEN := "hidden"
const S_CLOSED := "closed"           # 这一位不能选专属牌（原因在位上）
#endregion

#region 组合数值
## 抢先一步：基础削血改成多少（百分比）；每个暗记加多少；最多几个暗记
const RUSH_PCT := 20
const MARK_PCT := 5
const MARK_MAX := 2
## 洞察：最多几层，每层让敌方首动晚多少（十分之一秒）
const INSIGHT_MAX := 5
const INSIGHT_STEP := 4
const PROBE_MAX := 3
## 抢先一步让己方首动早多少（十分之一秒），最早开战时（0）
const RUSH_EARLY := 15
#endregion


static func card_ids() -> Array[String]:
	return IDS.duplicate()


static func kind_of(id: String) -> String:
	return String((CARDS[id] as Array)[0]) if CARDS.has(id) else ""


static func route_of(id: String) -> String:
	return String((CARDS[id] as Array)[1]) if CARDS.has(id) else ""


static func systems_of(id: String) -> Array:
	return (CARDS[id] as Array)[2] if CARDS.has(id) else []


static func wired_by(id: String) -> String:
	return String((CARDS[id] as Array)[3]) if CARDS.has(id) else ""


static func upstream_of(id: String) -> String:
	return String((CARDS[id] as Array)[4]) if CARDS.has(id) else ""


#region 选牌
## 一趟的选牌记录。[param faith_why]：F_OK 表示明确无信的安德烈乌斯，否则写原因（调用方从正式局读）
static func fresh(faith_why: String = F_OK) -> Dictionary:
	return {"v": V, "faith_why": faith_why, "chosen": [], "slots": []}


static func chosen(s: Dictionary) -> Array:
	return s["chosen"]


static func used_levels(s: Dictionary) -> Array:
	return (s["slots"] as Array).map(func(row): return int(row["level"]))


## 第 [param level] 级这一位现在能不能选专属牌（X_OK = 能）
static func slot_why(s: Dictionary, level: int) -> String:
	if String(s["faith_why"]) != F_OK:
		return String(s["faith_why"])
	if not level in SLOTS:
		return X_NOT_SLOT
	var used := used_levels(s)
	if level in used:
		return X_SLOT_USED
	if not used.is_empty() and level < int(used.max()):
		return X_MISSED
	if (s["chosen"] as Array).size() >= MAX_CARDS:
		return X_FULL
	return X_OK


## 第 [param level] 级的选牌页：每张专属牌 {id, state, why, note}。[param ctx]：`systems` 本趟有的系统；
## `dead` {id: 原因} 整趟已无机会；`waiting` {id: 条件} 临时缺目标（照样可选，只写条件）
static func rows(s: Dictionary, level: int, ctx: Dictionary) -> Array[Dictionary]:
	var why := slot_why(s, level)
	var out: Array[Dictionary] = []
	for id in IDS:
		var row := {"id": id, "state": S_OPEN, "why": "", "note": ""}
		if not has_systems(id, ctx):
			row["state"] = S_HIDDEN
			row["why"] = X_HIDDEN
		elif id in (s["chosen"] as Array):
			row["state"] = S_TAKEN
			row["why"] = X_TAKEN
		elif (ctx.get("dead", {}) as Dictionary).has(id):
			row["state"] = S_GREY
			row["why"] = X_DEAD
			row["note"] = String(ctx["dead"][id])
		elif why != X_OK:
			row["state"] = S_CLOSED
			row["why"] = why
		else:
			row["note"] = String((ctx.get("waiting", {}) as Dictionary).get(id, ""))
		out.append(row)
	return out


static func has_systems(id: String, ctx: Dictionary) -> bool:
	var have: Array = ctx.get("systems", SYSTEMS)
	for sys in systems_of(id):
		if not sys in have:
			return false
	return true


## 在第 [param level] 级选专属牌 [param id]。{ok, why, state}
static func pick(s0: Dictionary, level: int, id: String, ctx: Dictionary) -> Dictionary:
	if not CARDS.has(id):
		return _no(s0, X_UNKNOWN)
	for row in rows(s0, level, ctx):
		if String(row["id"]) != id:
			continue
		if String(row["state"]) != S_OPEN:
			var no := _no(s0, String(row["why"]))
			no["text_zh"] = row_text(row, "zh")
			no["text_en"] = row_text(row, "en")
			return no
	var s := s0.duplicate(true)
	(s["chosen"] as Array).append(id)
	(s["slots"] as Array).append({"level": level, "took": id, "card": true})
	return _yes(s)


## 在第 [param level] 级选通用回退 [param generic]（明确无信才算专属位；其他情况走原路，不在这里记）
static func pick_generic(s0: Dictionary, level: int, generic: String) -> Dictionary:
	var why := slot_why(s0, level)
	if why == X_FULL:
		why = X_OK     # 专属满了，通用照拿
	if why != X_OK:
		return _no(s0, why)
	var s := s0.duplicate(true)
	(s["slots"] as Array).append({"level": level, "took": generic, "card": false})
	return _yes(s)


## 走过第 [param level] 级没选（跳过或离开）：这一位作废，以后不补
static func pass_slot(s0: Dictionary, level: int) -> Dictionary:
	var why := slot_why(s0, level)
	if why == X_FULL:
		why = X_OK
	if why != X_OK:
		return _no(s0, why)
	var s := s0.duplicate(true)
	(s["slots"] as Array).append({"level": level, "took": "", "card": false})
	return _yes(s)
#endregion


#region 非支付组合
## 偷袭削血：基础（真实偷袭技能的比例，或抢先一步的 20%）加每个暗记 5%，合计只取整一次。
## 返回 {pct, left}；left 用真实偷袭技能自己的取整（[method P07ActionChoice.ambush_left]）
static func raid(max_hp: int, marks: int, rush: bool) -> Dictionary:
	var base := RUSH_PCT if rush else base_pct()
	var pct := base + MARK_PCT * clampi(marks, 0, MARK_MAX)
	var skill := AC.andreus_ambush()
	var copy: RunSkill = skill.duplicate() if skill != null else null
	if copy != null:
		copy.set("hp_fraction", float(pct) / 100.0)
	return {"base": base, "marks": clampi(marks, 0, MARK_MAX), "pct": pct, "left": AC.ambush_left(max_hp, copy)}


## 真实偷袭技能的基础比例（百分比）
static func base_pct() -> int:
	var skill := AC.andreus_ambush()
	return roundi(float(skill.get("hp_fraction")) * 100.0) if skill != null else 30


## 洞察层数：暗记 + 探头点数，最多 5
static func insight(marks: int, probe: int) -> int:
	return mini(INSIGHT_MAX, clampi(marks, 0, MARK_MAX) + clampi(probe, 0, PROBE_MAX))


## 首动（十分之一秒）：敌方 [param foe0] 加洞察每层 0.4 秒（只一次）；己方 [param me0] 抢先一步早 1.5 秒，最早开战时。
## {insight, foe, me}
static func first_strikes(foe0: int, me0: int, marks: int, probe: int, rush: bool) -> Dictionary:
	var n := insight(marks, probe)
	return {"insight": n, "foe": foe0 + INSIGHT_STEP * n, "me": maxi(0, me0 - RUSH_EARLY) if rush else me0}


## 眼力连取后的趁乱脱身率：[param steals] 本次遭遇拿下的每件 `{key, cells, weight}`（每件一次，丢掉也算），
## [param carried] 整理后包里实际负重（调用方读 carry_weight），探头付几点都只加一次。返回 [method P07EscapeOdds.odds] 的结果
static func chaos_after(steals: Array, carried: int, capacity: int, rules: EncumbranceRules, probe: int) -> Dictionary:
	var taken: Array = []
	for row in steals:
		var d := row as Dictionary
		taken.append({"key": String(d["key"]), "enc": 1, "cells": int(d["cells"])})
	return O.after_tidy({"cells": O.stolen_cells(taken, 1), "weight": carried, "capacity": capacity, "rules": rules,
		"probe": clampi(probe, 0, PROBE_MAX)})


## 战前页（L2-13 的 [P07ActionChoice]，候选开）：带上专属牌后列出的动作。返回 {id: {why, to}}
static func page(d: Dictionary) -> Dictionary:
	var snap := d.duplicate(true)
	snap["on"] = true
	var out := {}
	for row in AC.actions(snap):
		out[String(row["id"])] = {"why": String(row["why"]), "to": String(row["to"])}
	return out
#endregion


#region 文字
const TEXT := {
	"zh": {
		"01P1": "先手准备", "01P2": "谈判", "01P3": "躲藏", "01P4": "暗记", "01P5": "眼力",
		"01S1": "抢先一步", "01S2": "讨个价", "01S3": "探头", "01S4": "假退", "01S5": "趁乱脱身",
		"when_01P1": "每战首次实际掉血前", "when_01P2": "每次求饶天平打开时（自动）", "when_01P3": "开战时按快照锁定",
		"when_01P4": "拿牌后首次走到不同的非战普通点", "when_01P5": "每次偷取成功、原池至少两件",
		"when_01S1": "合法偷袭确认前", "when_01S2": "合法求饶天平打开时", "when_01S3": "相邻已知固定战点，首次行动前",
		"when_01S4": "普通战前，含偷取失手后", "when_01S5": "偷到并整理回原页后，每次遭遇一次",
		"needs_01P1": "己方自主武器命中次数、首次实际掉血", "needs_01P2": "托盘上的合法普通实物与原估价、合并原报价",
		"needs_01P3": "开战时包内可用空格（去重、不算禁用格）、实重与上限",
		"needs_01P4": "首次到达的地点、相邻已知未开战的固定普通或精英敌人、来向",
		"needs_01P5": "敌人原掉落批次（L2-15 原池）", "needs_01S1": "一件已启用的定时武器、偷袭次数",
		"needs_01S2": "随机应变余量、合并原报价、托盘", "needs_01S3": "倒计时 1／2／3 点、该敌的侦察记录",
		"needs_01S4": "能正常开战、本场没有实际偷袭", "needs_01S5": "本次累计原始实格、整理后负重、已付探头（L2-16）",
		"does_01P1": "第 N 次自主命中额外造成 3 × N 固定直接伤害，无上限；首次失去生命后结束",
		"does_01P2": "原估价最高的一件多抵一半（向下取整），无额外上限，不找零",
		"does_01P3": "常驻闪避 10% ＋ 空格（最多 10）＋ 剩余负重每 10%（最多 10）",
		"does_01P4": "每个来向 1 层洞察、实际偷袭多削 5%；预告首手第一件的占格档位",
		"does_01P5": "成功时从剩余池给两件，选一件拿走，另一件留池",
		"does_01S1": "偷袭改为削减 20% 生命（原 30%），一件定时武器首次出手早 1.5 秒（最早开战时）",
		"does_01S2": "成交时用 1 次随机应变抵原报价 40%（向下取整），省金才扣",
		"does_01S3": "付几点倒计时得几层洞察（每层让敌方首次出手晚 0.4 秒）；趁乱脱身 +10%，只加一次",
		"does_01S4": "前两次合格来袭必闪，不耗闪避层数；与实际偷袭二选一",
		"does_01S5": "按格数和负重试一次脱身，不耗次数；成功留点无奖励，失败立即开战",
		"gap_01P1": "战斗内事件，A2 用隔离事件给 L1-18", "gap_01P2": "支付取 L2-16 经核版本，等检验线复核",
		"gap_01P3": "战斗内事件，A2 用隔离事件给 L1-18", "gap_01P4": "地图首次到达与来向由 L1-18 接",
		"gap_01P5": "选物在 L2-15 原池；正式掉落由 L1-17 接", "gap_01S1": "武器首动的实战计时由 L1-18 接",
		"gap_01S2": "支付取 L2-16 经核版本，等检验线复核", "gap_01S3": "倒计时扣除、到期和猎手判定由 L1-18 接",
		"gap_01S4": "必闪的实战计数由 L1-18 接", "gap_01S5": "正式遭遇号与种子由 L1-18 接",
		F_UNDECLARED: "还没有明确选择无信", F_FAITH: "奉神期间不给专属牌", F_OTHER: "只有安德烈乌斯有这十张",
		X_NOT_SLOT: "这一位不给专属牌", X_SLOT_USED: "这一位已经用掉了", X_MISSED: "这一位已经错过", X_FULL: "专属牌已满五张",
		X_TAKEN: "已经选了", X_HIDDEN: "本趟没有这张牌要的玩法", X_DEAD: "整趟已经用不上：%s", X_UNKNOWN: "没有这张牌",
		"new": "本批新增", "old_same": "旧版同名同规则", "old_changed": "旧版同号%s，规则已改：%s", "old_name": "（旧名%s）",
	},
	"en": {
		"01P1": "Head Start", "01P2": "Negotiation", "01P3": "Hide", "01P4": "Marked Ground", "01P5": "Eye for Loot",
		"01S1": "Strike First", "01S2": "Haggle", "01S3": "Peek", "01S4": "Feint", "01S5": "Vanish in the Fuss",
		"when_01P1": "each fight until Health is first lost", "when_01P2": "each ransom scale (automatic)",
		"when_01P3": "locked when a fight starts", "when_01P4": "first visit to a new non-combat place",
		"when_01P5": "each successful steal with at least two items left", "when_01S1": "before a legal ambush is confirmed",
		"when_01S2": "when a legal ransom scale opens", "when_01S3": "next to a known fixed fight, before acting",
		"when_01S4": "before an ordinary fight, also after a failed steal", "when_01S5": "back on the page after a steal, once an encounter",
		"needs_01P1": "own weapon hits, the first real Health loss", "needs_01P2": "ordinary tray items and their values, the merged price",
		"needs_01P3": "free bag cells at the start (each once, no disabled cells), load and capacity",
		"needs_01P4": "the place first reached, known unfought fixed foes next to it, the way in",
		"needs_01P5": "the foe's original loot (L2-15 pool)", "needs_01S1": "one timed weapon in use, an ambush use",
		"needs_01S2": "Wits left, the merged price, the tray", "needs_01S3": "1 / 2 / 3 countdown, the foe's scouting record",
		"needs_01S4": "a fight that can start, no real ambush this fight",
		"needs_01S5": "cells stolen this encounter, the load after tidying, a paid probe (L2-16)",
		"does_01P1": "Nth own hit deals +3 x N direct damage, no cap; ends at the first real Health loss",
		"does_01P2": "the top tray item counts half again (rounded down), no further cap, no change",
		"does_01P3": "standing dodge 10% + free cells (up to 10) + every 10% of load left (up to 10)",
		"does_01P4": "1 insight a way in, a real ambush cuts 5% more; foretells the first item's size",
		"does_01P5": "a steal shows two items from the pool, one is taken, the other stays",
		"does_01S1": "base cut 30% to 20%, one timed weapon strikes 1.5 s earlier (not before the start)",
		"does_01S2": "on a deal, 1 Wits covers 40% of the price (rounded down), spent only if it saves gold",
		"does_01S3": "1 insight a point (foe's first strike 0.4 s later each); Vanish +10%, once",
		"does_01S4": "the first two eligible attacks are dodged for sure, no Dodge stacks used; not with a real ambush",
		"does_01S5": "one try by cells and load, no Wits; stay with no reward, or fight at once",
		"gap_01P1": "in-fight events: isolated events for L1-18 in A2", "gap_01P2": "payment from L2-16's checked version, awaiting QA",
		"gap_01P3": "in-fight events: isolated events for L1-18 in A2", "gap_01P4": "first visits and ways in on the map: L1-18",
		"gap_01P5": "picking in the L2-15 pool; real loot: L1-17", "gap_01S1": "the weapon's real first strike: L1-18",
		"gap_01S2": "payment from L2-16's checked version, awaiting QA", "gap_01S3": "countdown, expiry and hunters: L1-18",
		"gap_01S4": "counting the sure dodges in a real fight: L1-18", "gap_01S5": "real encounter numbers and seed: L1-18",
		F_UNDECLARED: "No explicit faithless choice yet", F_FAITH: "No character cards while following a god",
		F_OTHER: "Only Andreus has these ten", X_NOT_SLOT: "This slot gives no character card",
		X_SLOT_USED: "This slot is already spent", X_MISSED: "This slot was passed", X_FULL: "Five character cards already",
		X_TAKEN: "Already taken", X_HIDDEN: "This trip lacks what the card works on", X_DEAD: "No use left this trip: %s",
		X_UNKNOWN: "No such card", "new": "new in this batch", "old_same": "same as before",
		"old_changed": "same number before%s, rules changed: %s", "old_name": " (was %s)",
	},
}

## 旧 1T 八张（历史样本）与本批的对照：{id: [旧名 zh, 旧名 en, 改了什么 zh, en]}；空 = 同规则
const OLD := {
	"01P1": ["先手准备", "Head Start", "旧版只算前 3 次命中（3、6、9），现在第 N 次 3 × N、无上限", "old: first 3 hits only (3, 6, 9); now 3 x N, no cap"],
	"01P2": ["谈判", "Negotiation", "旧版多抵最多为原报价 25%，现在无额外上限", "old: extra capped at 25% of the price; now no cap"],
	"01P3": ["藏身", "Hiding Place", "旧版 2×2 空格抵一次伤害 18，现在是按空格和负重的常驻闪避", "old: a free 2x2 absorbs 18 once; now a standing dodge by cells and load"],
	"01P4": ["暗记", "Marked Ground", "旧版只加偷袭削血，现在每个来向另给 1 层洞察并预告首件", "old: ambush cut only; now 1 insight a way in and a size hint"],
	"01S1": ["抢先一步", "Strike First", "", ""],
	"01S2": ["讨个价", "Haggle", "", ""],
	"01S3": ["探头", "Peek", "旧版花 1 点试演 4 秒，现在付 1／2／3 点换等量洞察并给脱身 +10%", "old: 1 map time for a 4 s trial; now 1/2/3 for insight and +10% Vanish"],
	"01S4": ["假退", "Feint", "旧版一件武器等敌方首击后加伤，现在前两次来袭必闪", "old: one weapon waits and hits harder; now two sure dodges"],
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


static func name_of(id: String, lang: String = "zh") -> String:
	return text(id, lang)


## 本批与旧版的对照一句
static func old_note(id: String, lang: String = "zh") -> String:
	if id in NEW_IDS:
		return text("new", lang)
	var row: Array = OLD.get(id, [])
	if row.is_empty():
		return ""
	var change := String(row[2] if lang == "zh" else row[3])
	if change == "":
		return text("old_same", lang)
	var old_name := String(row[0] if lang == "zh" else row[1])
	var was := text("old_name", lang) % old_name if old_name != name_of(id, lang) else ""
	return text("old_changed", lang) % [was, change]


## 选牌页上的一句原因（空 = 可选且没有条件）
static func row_text(row: Dictionary, lang: String = "zh") -> String:
	var why := String(row["why"])
	if why == X_DEAD:
		return text(X_DEAD, lang) % String(row["note"])
	if why != "":
		return text(why, lang)
	return String(row["note"])
#endregion


static func _yes(s: Dictionary) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s}


static func _no(s: Dictionary, why: String) -> Dictionary:
	return {"ok": false, "why": why, "state": s}

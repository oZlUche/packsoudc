## P07-L1-18 A1：安德烈乌斯十张无信牌接进实局（P07 候选开关；明确无信的安德烈乌斯）。
##
## - **选牌**：L1-04 的五个正常质变位（6／12／18／24／30）照旧一位一张；开关开着时可选的专属牌换成本卡已接效果的
##   [constant LIVE]（谈判、讨个价沿用 L1-04 的实局付款；暗记、眼力、探头、趁乱脱身是本卡接的），要的玩法本趟没有就不列
##   （[method P07AndreusCombos.systems_of]）。先手准备、躲藏、抢先一步、假退的实战事件在 A2 接，接上前不列、不占位。
## - **一敌一份侦察记录**（[member RunState.andreus_ten] 的 `foes`）：按 L1-16 的敌人身份（存档位、本趟、章节、节点）记
##   暗记来向、探头点数、是否已对它行动。只记已知、未交战的固定普通或精英战点。正式战斗结束清除；逃跑、留点保留；读档不补购。
## - **暗记（01P4）**：拿牌后首次走到（走一步，不算传送、原地耗时）的不同非战普通点，它旁边每个已知未交战的固定战点各记
##   这一处来向，一个敌人最多两处。每处给 1 层洞察，真实偷袭多削 5 个百分点（与基础合并只取整一次）。只预告首手第一件的
##   占格档：从同一份确定的原批次只读算出，不锁定、不编号、不推进正式随机流（[method foretell]）。
## - **探头（01S3）**：站在目标旁边、对它行动之前，一次选付 1／2／3 点倒计时，得等量洞察。走原到期与猎手判定（原地耗时
##   同一条路）。不能补买，行动后不能再探；没有收益（洞察已满）不让付。只给趁乱脱身加一次 10 个百分点。
## - **洞察** = 暗记 + 探头，最多 5 层：交 L1-17 第二手踩点（有没有洞察）；开战时敌方每件自主定时攻击的首动晚 0.4 秒 × 层数，
##   只一次（[P07AndreusTenInsight]）。
## - **眼力（01P5）**：每次偷中从剩余池给两件，选一件，另一件留池（L2-15 原池的 eye）。
## - **趁乱脱身（01S5）**：偷到并整理回原页后，按本次遭遇累计原始实格、整理后实际负重、这个敌人付过的探头试一次
##   （L2-16 [P07EscapeOddsTry]），不耗次数，零次也能试；确认时锁定，重放不重掷。成功留点、所得照留；失败立即开战。
class_name P07AndreusTen
extends RefCounted

const C := preload("res://core/run/faith/p07_andreus_combos.gd")
const T := preload("res://core/run/faith/p07_escape_odds_try.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const V := 1
const MARK := "01P4"
const EYE := "01P5"
const PROBE := "01S3"
const CHAOS := "01S5"
const HEAD := "01P1"
const HIDE := "01P3"
const FEINT := "01S4"
const RUSH := "01S1"
## ANDREUS-02 连续质变【识货】：持【眼力】后才列，偷之前就看见下一手的两件
const KNOW := "01P6"
## 连续质变：牌 → 要先持有的那张
const AFTER := {KNOW: EYE}
## 本卡接上实局的专属牌（表序）。A2 起十张都接上了
const LIVE: Array[String] = ["01P1", "01P2", "01P3", "01P4", "01P5", KNOW, "01S1", "01S2", "01S3", "01S4", "01S5"]
const LC := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")
## 不给暗记的点（战点、搜索点、未揭开的点）
const NOT_MARK: Array[StringName] = [&"battle", &"elite", &"core", &"search", &"random"]

const X_OK := ""
const X_OFF := "off"
const X_NO_CARD := "no_card"
const X_NOT_BESIDE := "not_beside"
const X_NOT_TARGET := "not_target"
const X_PROBED := "probed"
const X_ACTED := "acted"
const X_RANGE := "range"
const X_NO_GAIN := "no_gain"
const X_BUSY := "busy"
const X_STALE := "stale"
## QA-Action-Ledger ten-write：付了 / 判了但写档没成功，已放回原样（可原样再按）
const X_SAVE := "save_failed"


#region state
## 本趟开始（候选开关开着）：空记录
static func start(run: RunState) -> void:
	if run != null:
		run.andreus_ten = {"v": V, "on": true, "seen": [], "foes": {}, "chaos": {}}


## LIVE-ANDREUS-01：安德烈乌斯这一趟出发时明确无信（[P07FaithlessRun] 的出征身份），十牌与它依赖的偷袭、偷取、侦察、脱身默认就有
static func live(run: RunState) -> bool:
	return P07EncounterActions.is_andreus(run) and bool(run.faithless_run.get("declared", false))


static func on(run: RunState) -> bool:
	return run != null and bool(run.andreus_ten.get("on", false))


static func save_of(run: RunState) -> Dictionary:
	return run.andreus_ten.duplicate(true)


## 读回：数字从存档文本回来是小数，按原样还原成整数
static func load_state(d: Variant) -> Dictionary:
	if not (d is Dictionary) or int((d as Dictionary).get("v", 0)) != V:
		return {}
	var raw := d as Dictionary
	var seen: Array = []
	for id in raw.get("seen", []):
		seen.append(int(id))
	var foes := {}
	for k in raw.get("foes", {}):
		var f: Dictionary = raw["foes"][k]
		var ways: Array = []
		for id in f.get("marks", []):
			ways.append(int(id))
		foes[String(k)] = {"node": int(f.get("node", -1)), "marks": ways, "probe": int(f.get("probe", 0)),
			"acted": bool(f.get("acted", false))}
	var tries := {}
	for k in raw.get("chaos", {}):
		tries[String(k)] = T.read_back(raw["chaos"][k])
	return {"v": V, "on": bool(raw.get("on", false)), "seen": seen, "foes": foes, "chaos": tries}


## 持牌且现在生效（候选开着、明确无信、没有改信）
static func holds(run: RunState, cid: String) -> bool:
	return on(run) and P07FaithlessRun.holds(run, cid)


## 现在生效的专属牌（次生专属三张看前置在不在）
static func own_active(run: RunState) -> Array[String]:
	var out: Array[String] = []
	for cid in LIVE:
		if holds(run, cid):
			out.append(cid)
	return out


## 次生专属 [param card] 现在算几份：前置那张停用（改奉神）就算零份，份数留在账上
static func follow_copies(run: RunState, card: String) -> int:
	if not on(run) or not LC.NEEDS.has(card) or not holds(run, String(LC.NEEDS[card])):
		return 0
	return LC.copies(P07EncounterActions.ledger(run), card)


## 每层洞察让敌方首动晚几个十分之一秒：4，洞若观火每份 +1
static func insight_step(run: RunState) -> int:
	return C.INSIGHT_STEP + LC.CLEAR_STEP * follow_copies(run, LC.C_CLEAR)


## 趁乱脱身按几格算：轻手轻脚每份少一格，最少一格（没偷到 = 0）；实际重量和占格不变
static func chaos_cells(run: RunState, raw: int) -> int:
	return 0 if raw <= 0 else maxi(1, raw - follow_copies(run, LC.C_SOFT))


## 这张牌要的玩法本趟有没有（缺了就不列）
static func has_system(run: RunState, cid: String) -> bool:
	if AFTER.has(cid):     # 连续质变：前一张在手、现在生效才列；要的玩法和前一张一样
		return holds(run, String(AFTER[cid])) and has_system(run, String(AFTER[cid]))
	for sys in C.systems_of(cid):
		match String(sys):
			C.SYS_RANSOM:
				if not P07FaithlessChoice.has_system(run, "01P2"):
					return false
			C.SYS_AMBUSH, C.SYS_STEAL, C.SYS_DODGE:
				if run.skills == null or run.skills.skill(P07EncounterActions.AMBUSH) == null:
					return false
			C.SYS_INSIGHT:
				if run.map == null:
					return false
	return true


## 拿到一张牌（L1-04 的选牌之后）：暗记从拿牌这一刻起算「首次到达」，脚下这个点不算
static func on_taken(run: RunState, cid: String) -> void:
	if not on(run) or cid != MARK or run.travel == null:
		return
	var seen: Array = run.andreus_ten.get_or_add("seen", [])
	if not run.travel.current_id in seen:
		seen.append(run.travel.current_id)
#endregion


#region targets
## [param node] 是不是可以侦察的目标：已知、未交战的固定普通或精英战点（序章强制战、核心、搜索遭遇、猎手都不算）
static func target_ok(run: RunState, node: MapNode) -> bool:
	if node == null or node.is_visited() or node.content.is_empty():
		return false
	if run.chapter != null and run.chapter.skip_setup:
		return false
	return NodeEvents.effective_type(node) in [&"battle", &"elite"]


static func key_of(run: RunState, node: MapNode) -> String:
	return P07EncounterActions.enemy_key(run, node)


static func foe(run: RunState, node: MapNode) -> Dictionary:
	if not on(run) or node == null:
		return {}
	return (run.andreus_ten.get("foes", {}) as Dictionary).get(key_of(run, node), {})


static func _foe_for(run: RunState, node: MapNode) -> Dictionary:
	var foes: Dictionary = run.andreus_ten.get_or_add("foes", {})
	var k := key_of(run, node)
	if not foes.has(k):
		foes[k] = {"node": node.id, "marks": [], "probe": 0, "acted": false}
	return foes[k]


static func marks(run: RunState, node: MapNode) -> int:
	return (foe(run, node).get("marks", []) as Array).size()


static func probe_paid(run: RunState, node: MapNode) -> int:
	return int(foe(run, node).get("probe", 0))


## 洞察 = 暗记 + 探头，最多 5
static func insight(run: RunState, node: MapNode) -> int:
	return C.insight(marks(run, node), probe_paid(run, node))


## 按 L1-16 敌人身份查洞察（L1-17 第二手踩点用）
static func insight_by_key(run: RunState, key: String) -> int:
	if not on(run):
		return 0
	var f: Dictionary = (run.andreus_ten.get("foes", {}) as Dictionary).get(key, {})
	return C.insight((f.get("marks", []) as Array).size(), int(f.get("probe", 0))) if not f.is_empty() else 0


## 旁边的目标（地图上看探头）
static func targets_near(run: RunState, at: int) -> Array[MapNode]:
	var out: Array[MapNode] = []
	if run == null or run.map == null or not run.map.has_node(at):
		return out
	for id in run.map.neighbors(at):
		var n := run.map.get_node(id)
		if target_ok(run, n):
			out.append(n)
	return out
#endregion


#region marks
## 走完一步（[signal RunState.stepped]）：持暗记、首次走到的非战普通点，给旁边每个目标记这一处来向（各最多两处）。
## 只有走一步算（传送、原地耗时不算）
static func on_stepped(run: RunState, id: int, why: StringName) -> void:
	if not on(run) or why != &"step" or run.map == null or not run.map.has_node(id):
		return
	var seen: Array = run.andreus_ten.get_or_add("seen", [])
	if id in seen:
		return
	if not holds(run, MARK):
		return
	seen.append(id)
	var here := run.map.get_node(id)
	if NodeEvents.effective_type(here) in NOT_MARK:
		return
	for t in targets_near(run, id):
		var f := _foe_for(run, t)
		var ms: Array = f["marks"]
		if ms.size() < C.MARK_MAX and not id in ms:
			ms.append(id)


## 暗记只预告首手第一件的占格档（"" = 不给：没持牌、没有暗记、首手已经过了、池里没有能偷的）。
## 原批次锁过就读锁定的池；没锁过就从同一份确定的掉落只读算一遍（不锁定、不编号、不写记录、编号计数还原）
static func foretell(run: RunState, node: MapNode) -> String:
	if not holds(run, MARK) or node == null or marks(run, node) <= 0:
		return ""
	var enemy := key_of(run, node)
	var f: Dictionary = (run.theft_settlement.get("foes", {}) as Dictionary).get(enemy, {})
	var pool: Dictionary = f.get("pool", {}) if not f.is_empty() else _dry_pool(run, node, enemy)
	if pool.is_empty() or H.next_hand(pool) != 1:
		return ""
	var first := _first_offer(run, pool, enemy)
	return String(P.entry(pool, first).get("tier", "")) if first != "" else ""


## 第一手的第一件（只算，不改）：眼力给两件时第一件同这一件
static func _first_offer(run: RunState, pool: Dictionary, enemy: String) -> String:
	var q := {"req": "foretell", "enc": 0, "hand": 1, "left": 1, "eye": holds(run, EYE),
		"case": P07TheftSettlement.case_count(run), "insight": insight_by_key(run, enemy) > 0}
	var step := H.request(pool, q)
	var offer: Array = (step["res"] as Dictionary).get("offer", [])
	return String(offer[0]) if not offer.is_empty() else ""


static func _dry_pool(run: RunState, node: MapNode, enemy: String) -> Dictionary:
	if run.events == null or run.events.items == null:
		return {}
	var keep_uid := ItemInstance._next_uid
	var content: Dictionary = node.content
	if not run.events.pending_battle.is_empty() and run.events.pending_battle_node() == node:
		content = run.events.pending_battle.get("content", node.content)
	var rolled := run.events.won_rolled(node, &"battle", content.duplicate(true))
	var corpse := DropResolver.corpse_of(content, rolled, run.events.items)
	var batch := P07TheftSettlement.batch_of(enemy)
	var entries: Array = []
	for raw in P07TheftSettlement._in_order(corpse):
		entries.append(P.entry_of(raw as ItemInstance, batch))
	ItemInstance._next_uid = keep_uid
	return P.lock(enemy, batch, entries, hash("%d|%s" % [run.run_seed, enemy]))
#endregion


#region probe
## 在 [param at] 对旁边的目标 [param node] 付 [param n] 点探头，现在能不能（"" = 能）
static func probe_why(run: RunState, node: MapNode, n: int) -> String:
	if not on(run):
		return X_OFF
	if not holds(run, PROBE):
		return X_NO_CARD
	if not target_ok(run, node):
		return X_NOT_TARGET
	if run.travel == null or run.phase != RunState.Phase.ON_MAP or run.is_over():
		return X_BUSY
	if run.events != null and (not run.events.pending.is_empty() or not run.events.pending_battle.is_empty() \
			or not run.events.pending_ransom.is_empty()):
		return X_BUSY
	if run.travel.current_id == node.id or not run.travel.current_id in run.map.neighbors(node.id):
		return X_NOT_BESIDE
	var f := foe(run, node)
	if bool(f.get("acted", false)):
		return X_ACTED
	if int(f.get("probe", 0)) > 0:
		return X_PROBED
	if n < 1 or n > C.PROBE_MAX:
		return X_RANGE
	if insight(run, node) >= C.INSIGHT_MAX:
		return X_NO_GAIN
	return X_OK


## 探头的代价与收益（地图上确认前给看）：{why, n, left, after, insight, gain}
static func probe_quote(run: RunState, node: MapNode, n: int) -> Dictionary:
	var cd := CountdownModule.of(run)
	var left := cd.left() if cd != null else -1
	var after := left
	if cd != null and cd.has_countdown():
		after = maxi(0, cd.limit() - cd.spent_at(run.travel.clock.total + n))
	var now := insight(run, node)
	var then := C.insight(marks(run, node), n)
	return {"why": probe_why(run, node, n), "n": n, "left": left, "after": after, "insight": now, "gain": then - now}


## 付探头：先记下（读档不补购），再走原地耗时（倒计时、侵蚀、猎手的回合、归零判负都走原路）。"" = 付了
static func probe(run: RunState, node: MapNode, n: int) -> String:
	var why := probe_why(run, node, n)
	if why != X_OK:
		return why
	var f := _foe_for(run, node)
	f["probe"] = n
	run.travel.wait(n, &"p07_probe")
	run.events.waited.emit(run.map.get_node(run.travel.current_id), n)
	return X_OK
#endregion


#region acting
## 对目标出过手（偷取、逃跑、趁乱脱身）：之后不能再探。记录保留
static func acted(run: RunState, node: MapNode) -> void:
	if on(run) and node != null and target_ok(run, node):
		_foe_for(run, node)["acted"] = true


## 这个点打完了（赢输都算用掉）：整份记录清除
static func on_battle(run: RunState, node: MapNode) -> void:
	if on(run) and node != null:
		(run.andreus_ten.get("foes", {}) as Dictionary).erase(key_of(run, node))


## 开打前（[method RunHooks.before_battle]）：脚下这个固定战点有洞察就给敌方加首动延后；暗记让真实偷袭多削
## （与基础合并只取整一次：[method ambush_boost] 在偷袭扣血之前临时改比例）
static func before_battle(run: RunState, enemy_spec: CombatantSpec, type: StringName) -> void:
	if not on(run) or enemy_spec == null or not type in [&"battle", &"elite"] or run.travel == null:
		return
	var node := run.map.get_node(run.travel.current_id) if run.map.has_node(run.travel.current_id) else null
	var n := insight(run, node) if node != null else 0
	if n > 0:
		enemy_spec.set_rules.append(P07AndreusTenInsight.rule_for(n, insight_step(run)))


## 偷袭扣血之前：有暗记就把偷袭比例临时改成基础 + 5% × 暗记数（返回原比例，扣完用 [method ambush_restore] 还原；-1 = 没改）
static func ambush_boost(run: RunState, type: StringName) -> float:
	if not (holds(run, MARK) or bool(run.andreus_ten.get("rush", false))) or not type in [&"battle", &"elite"] or run.skills == null or run.travel == null:
		return -1.0
	if not run.skills.is_armed(P07EncounterActions.AMBUSH):
		return -1.0
	var sk := run.skills.skill(P07EncounterActions.AMBUSH) as AssaultSkill
	var node := run.map.get_node(run.travel.current_id) if run.map.has_node(run.travel.current_id) else null
	var m := marks(run, node) if node != null and holds(run, MARK) else 0
	if sk == null or (m <= 0 and not bool(run.andreus_ten.get("rush", false))):
		return -1.0
	var old := sk.hp_fraction
	var base := C.RUSH_PCT if bool(run.andreus_ten.get("rush", false)) else roundi(old * 100.0)     # 抢先一步：基础 30% 改 20%
	sk.hp_fraction = float(base + C.MARK_PCT * m) / 100.0
	return old


static func ambush_restore(run: RunState, old: float) -> void:
	if old < 0.0 or run.skills == null:
		return
	var sk := run.skills.skill(P07EncounterActions.AMBUSH) as AssaultSkill
	if sk != null:
		sk.hp_fraction = old
#endregion


#region chaos (01S5)
## 战前页的「趁乱脱身」：{shown, why, pct, req, enc, cells, weight, row}。持牌、是能偷的场合才显示
static func chaos_view(run: RunState) -> Dictionary:
	var out := {"shown": false, "why": "", "pct": 0, "req": "", "enc": 0, "cells": 0, "count": 0, "weight": 0, "capacity": 0, "row": ""}
	if not holds(run, CHAOS):
		return out
	var node := P07TheftSettlement.node_of(run)
	if node == null:
		return out
	var h := P07EncounterActions.handoff(run)
	var ctx := _chaos_ctx(run, node, h)
	var s := _chaos_state(run, node)
	out["shown"] = true
	out["enc"] = int(h["enc"])
	out["req"] = "chaos:%d" % int(h["enc"])
	var od := T.odds_of(ctx)
	out["pct"] = int(od["pct"])
	out["cells"] = int(h["cells"])
	out["count"] = int(od["cells"])     # 轻手轻脚之后按几格算
	out["weight"] = int(od["weight"])
	out["capacity"] = int(od["capacity"])
	out["row"] = String(od["row"])
	out["why"] = T.why_not(s, ctx)
	return out


static func _chaos_ctx(run: RunState, node: MapNode, h: Dictionary) -> Dictionary:
	var st := String(h["stage"])
	return {"card": holds(run, CHAOS), "picking": st in [L.ST_PICK, L.ST_TIDY], "forced": st == L.ST_FORCED,
		"fight_why": P07EncounterActions.fight_why(run), "cells": chaos_cells(run, int(h["cells"])), "enc": int(h["enc"]),
		"weight": run.carry_weight(), "capacity": run.carry_capacity(), "rules": run.encumbrance,
		"probe": probe_paid(run, node)}


static func _chaos_state(run: RunState, node: MapNode) -> Dictionary:
	var k := key_of(run, node)
	var all: Dictionary = run.andreus_ten.get_or_add("chaos", {})
	if not all.has(k):
		return T.fresh(k, run.run_seed)
	return all[k]


## 确认趁乱脱身（[param v] = 按下时那一页的 [method chaos_view]）。成功：等着的一场清掉、人留在点上（同 L1-16 的留点）；
## 失败：立刻开战（调用方开）。同一确认重放回首次结果。{ok, why, go, pct, roll, replay}
static func chaos(run: RunState, v: Dictionary) -> Dictionary:
	var out := {"ok": false, "why": X_OFF, "go": "", "pct": 0, "roll": -1, "replay": false}
	var node := P07TheftSettlement.node_of(run)
	if node == null:
		node = P07EncounterActions.stay_node(run)     # 留点或已开战之后同一确认重放：回首次结果
		if node == null and run.travel != null and run.map.has_node(run.travel.current_id):
			node = run.map.get_node(run.travel.current_id)
		if node != null and not (run.andreus_ten.get("chaos", {}) as Dictionary).has(key_of(run, node)):
			node = null
	if node == null or not holds(run, CHAOS):
		out["why"] = X_NO_CARD if node != null else X_OFF
		return out
	var k := key_of(run, node)
	var s := _chaos_state(run, node)
	var h := P07EncounterActions.handoff(run)
	var step := T.request(s, _chaos_ctx(run, node, h), {"req": String(v.get("req", "")), "enc": int(v.get("enc", -1))})
	out["why"] = String(step["why"])
	if not bool(step["ok"]):
		return out
	var res: Dictionary = step["res"]
	out["ok"] = true
	out["go"] = String(res["go"])
	out["pct"] = int(res["pct"])
	out["roll"] = int(res["roll"])
	out["replay"] = bool(res.get("replay", false))
	if out["replay"]:
		return out
	var led := P07EncounterActions.ledger(run)
	var lr := L.request(led, {"req": "%s|chaos" % String(v.get("req", "")), "enc": int(h["enc"]), "ver": int(led["ver"]),
		"act": L.A_CHAOS, "input": L.IN_STAY if bool(res["ok"]) else L.IN_BATTLE})
	if not bool(lr["ok"]):
		out["ok"] = false
		out["why"] = String(lr["why"])
		return out
	P07EncounterActions._put(run, lr["state"])
	(run.andreus_ten.get_or_add("chaos", {}) as Dictionary)[k] = step["state"]
	acted(run, node)
	run.encounter_actions["last"] = {"req": String(v.get("req", "")), "act": L.A_CHAOS, "pct": out["pct"], "roll": out["roll"],
		"outcome": L.O_STAY if bool(res["ok"]) else L.O_BATTLE, "node": node.id, "enc": int(h["enc"])}
	if bool(res["ok"]):
		run.events.pending_battle = {}
		run.encounter_actions["stay"] = node.id
	return out
#endregion


#region know (01P6)
## 识货：偷之前看见的下一手 {shown, items: [{key, id, uid, cells, weight, pct}], last}。看的就是偷的：第一次看时按真实
## 掉落锁定这一批（同第一次偷，见 [method P07TheftSettlement.lock]），候选只由敌人、批次、手序和剩余的池决定，
## 所以取消、逃跑、回访、读档都不换货。pct = 拿走这一件后趁乱脱身的把握（没持那张 = -1）；
## last = 只剩一次随机应变，再偷就不能保证溜走
static func peek(run: RunState) -> Dictionary:
	var out := {"shown": false, "items": [], "last": false}
	if not holds(run, KNOW) or not holds(run, EYE):
		return out
	var v := P07TheftSettlement.view(run)
	if not bool(v.get("shown", false)) or (String(v["why"]) != "" and not bool(v["known_empty"])):
		return out     # 这一刻偷不了（偷过、次数不够、只能迎战）：不写
	var node := P07TheftSettlement.node_of(run)
	var pool: Dictionary = P07TheftSettlement.lock(run, node)["pool"]
	if P.held(pool):
		return out
	out["shown"] = true
	out["last"] = P07EncounterActions.chances(run).x <= 1
	var ctx := _chaos_ctx(run, node, P07EncounterActions.handoff(run))
	var raw := int(P07EncounterActions.handoff(run)["cells"])
	for key in P.draw(pool, H.next_hand(pool), H.EYE_SHOWN):
		var e := P.entry(pool, String(key))
		var q := ctx.duplicate()
		q["cells"] = chaos_cells(run, raw + int(e["cells"]))
		q["weight"] = int(ctx["weight"]) + int(e["weight"])
		(out["items"] as Array).append({"key": String(key), "id": String(e["id"]), "uid": int(e["uid"]), "cells": int(e["cells"]),
			"weight": int(e["weight"]), "pct": int(O.odds(q)["pct"]) if holds(run, CHAOS) else -1})
	return out
#endregion


#region dodge
## A2：这一场【闪避】的开战快照（[method P07AndreusCombosDodge.fresh] 的键）。安德烈乌斯（任何信仰，开关开着）才有；
## 其他角色 {}。[param feint] 这一场是不是假退迎战
static func dodge_setup(run: RunState, feint: bool = false) -> Dictionary:
	if not on(run) or not P07EncounterActions.is_andreus(run) or run.travel == null:
		return {}
	var led := P07EncounterActions.ledger(run)
	var node := run.map.get_node(run.travel.current_id) if run.map.has_node(run.travel.current_id) else null
	var o := {"light": LC.copies(led, LC.C_LIGHT), "rat": LC.copies(led, LC.C_SCURRY), "lean": LC.copies(led, LC.C_MOMENTUM),
		"see": LC.copies(led, LC.C_SEE), "after": follow_copies(run, LC.C_AFTER), "wait": LC.copies(led, LC.C_SEIZE), "insight": insight(run, node) if node != null else 0,
		"feint": feint and holds(run, FEINT), "hide": hide_now(run) if holds(run, HIDE) else 0, "head": holds(run, HEAD),
		"seed": hash("%d|dodge|%d|%d" % [run.run_seed, run.travel.current_id, run.travel.clock.total])}
	return o


## 躲藏：现在背包里的空格与负重算出的常驻百分点（整理时预览，开战锁定）
static func hide_now(run: RunState) -> int:
	return int(hide_of(run)["pct"])


static func hide_of(run: RunState) -> Dictionary:
	var free: Array = []
	if run.board != null:
		for y in run.board.size.y:
			for x in run.board.size.x:
				var c := Vector2i(x, y)
				if run.board.is_covered(c) and run.board.cell_uid(c) == GridInventory.EMPTY_UID:
					free.append(c)
	return D.hide_pct(free, [], run.carry_weight(), run.carry_capacity())


## 战前屏那一行：「必闪 ×2 · 闪避 45%（5 层 25% ＋ 躲藏 20%）」（没有 = ""）
static func dodge_line(run: RunState, feint: bool = false) -> String:
	var o := dodge_setup(run, feint)
	if o.is_empty():
		return ""
	return String(D.panel(D.fresh(o), UiText.lang)["line"])


## 假退迎战：这一场带两次必闪；与偷袭互斥（按下就收掉已立旗的偷袭），不扣次、不选武器
static func arm_feint(run: RunState) -> bool:
	if not holds(run, FEINT) or run.skills == null:
		return false
	run.skills.armed.erase(String(P07EncounterActions.AMBUSH))
	run.andreus_ten["feint"] = true
	return true


## 抢先一步那一下削多少（%）：20 ＋ 暗记每处 5
static func rush_pct(run: RunState) -> int:
	var node := run.map.get_node(run.travel.current_id) if run.travel != null and run.map.has_node(run.travel.current_id) else null
	return C.RUSH_PCT + C.MARK_PCT * (marks(run, node) if node != null and holds(run, MARK) else 0)


## 抢先一步：这一场的偷袭基础削血改 20%，首次自主出手提前 1.5 秒（照偷袭用掉一次；[method GameFlow.rush_battle]）
static func arm_rush(run: RunState) -> bool:
	if not holds(run, RUSH):
		return false
	run.andreus_ten["rush"] = true
	return true


## 开打前（[method RunHooks.before_battle]，偷袭扣血之后）：安德烈乌斯带上【闪避】那条规则；假退的旗用掉；
## 抢先一步的旗用掉（偷袭真的立了旗才给首动提前）
static func dodge_before(run: RunState, me: CombatantSpec, type: StringName) -> void:
	var feint := bool(run.andreus_ten.get("feint", false)) if on(run) else false
	var rush := bool(run.andreus_ten.get("rush", false)) if on(run) else false
	if on(run):
		run.andreus_ten.erase("feint")
		run.andreus_ten.erase("rush")
	if rush and me != null and holds(run, RUSH):
		me.set_rules.append(P07AndreusTenRush.rule_for())
	if me == null or type == &"":
		return
	var o := dodge_setup(run, feint)
	StarLinesFill.join_dodge(me, o)
	if not o.is_empty():
		me.set_rules.append(P07AndreusTenDodge.rule_for(o))
#endregion


#region ransom
const R := preload("res://core/run/faith/p07_escape_odds_ransom.gd")


## A2：求饶天平十牌版（L2-16 经核算法 [method P07EscapeOddsRansom.plan]）：谈判让托盘上原估价最高的一件（同价取先放的）
## 多抵一半、向下取整、无额外上限；讨个价抵原报价 40%（向下取整）。不找零。键与 1T 的报价一致：
## {price, items, top, neg_extra, haggle_off, due, over}
static func ransom_offer(price: int, values: Array, neg: bool, haggle: bool) -> Dictionary:
	var tray: Array = []
	var top := 0
	for i in values.size():
		tray.append({"key": str(i), "value": maxi(0, int(values[i])), "ordinary": true})
		top = maxi(top, int(values[i]))
	var p := R.plan(maxi(0, price), tray, {"neg": neg, "haggle": haggle}, haggle, 1 if haggle else 0, 1 << 40)
	return {"price": price, "items": int(p["items"]), "top": top, "neg_extra": int(p["neg_extra"]), "haggle_off": int(p["haggle"]),
		"due": int(p["coins"]), "over": int(p["waste"])}
#endregion


#region snapshot
## 给检验线 / A2：这个目标的侦察与趁乱脱身记录
static func snapshot(run: RunState, node: MapNode) -> Dictionary:
	if not on(run) or node == null:
		return {}
	var f := foe(run, node)
	var k := key_of(run, node)
	var ch: Dictionary = (run.andreus_ten.get("chaos", {}) as Dictionary).get(k, {})
	return {"enemy": k, "marks": (f.get("marks", []) as Array).duplicate(), "probe": int(f.get("probe", 0)),
		"acted": bool(f.get("acted", false)), "insight": insight(run, node), "chaos": T.snapshot(ch) if not ch.is_empty() else {}}
#endregion


#region text
const TEXT := {
	X_OFF: {"zh": "现在不行", "en": "Not now"},
	X_NO_CARD: {"zh": "没有这张牌", "en": "You don't have this card"},
	X_NOT_BESIDE: {"zh": "要在它旁边才能探", "en": "Peek from right beside it"},
	X_NOT_TARGET: {"zh": "这里没有可探的敌人", "en": "No foe to peek at here"},
	X_PROBED: {"zh": "已经探过，不能补买", "en": "Already peeked; can't buy more"},
	X_ACTED: {"zh": "已经对它出过手，不能再探", "en": "You've already acted against it"},
	X_RANGE: {"zh": "只能付 1～3 点", "en": "Pay 1 to 3"},
	X_NO_GAIN: {"zh": "洞察已满，探了也没用", "en": "Insight is full already"},
	X_BUSY: {"zh": "先处理眼前的事", "en": "Deal with what's in front of you first"},
	X_STALE: {"zh": "这一页已经变了", "en": "This page has changed"},
	"insight": {"zh": "洞察 %d/5", "en": "Insight %d/5"},
	"first_late": {"zh": "敌方首击晚 %s 秒", "en": "Foe's first strike %s s later"},
	"first_at": {"zh": "敌方首击 %s → %s 秒", "en": "Foe's first strike %s → %s s"},
	"no_timed": {"zh": "敌方没有定时攻击，首击不变", "en": "The foe has no timed attack; no change"},
	"marks": {"zh": "暗记 %d", "en": "Marks %d"},
	"probe_head": {"zh": "探头", "en": "Peek"},
	"probe_key": {"zh": "付 %d", "en": "Pay %d"},
	"probe_cost": {"zh": "倒计时 %d → %d · 洞察 %d → %d", "en": "Countdown %d → %d · Insight %d → %d"},
	"probe_cost_free": {"zh": "洞察 %d → %d", "en": "Insight %d → %d"},
	"probe_done": {"zh": "已探 %d", "en": "Peeked %d"},
	"probe_ok": {"zh": "确认", "en": "Confirm"},
	"foretell": {"zh": "暗记：第一手先看到的是%s", "en": "Marks: the first steal shows %s first"},
	P.TIER_ONE: {"zh": "单格的东西", "en": "a one-cell item"},
	P.TIER_SMALL: {"zh": "两三格的东西", "en": "a two- or three-cell item"},
	P.TIER_BIG: {"zh": "四格以上的大件", "en": "a big item (four cells or more)"},
	"chaos_key": {"zh": "趁乱脱身 %d%%", "en": "Vanish %d%%"},
	"chaos_name": {"zh": "趁乱脱身", "en": "Vanish"},
	"feint_key": {"zh": "假退迎战", "en": "Feint and fight"},
	"rush_key": {"zh": "抢先一步", "en": "Strike First"},
	"rush_tip": {"zh": "偷袭削减 %d%% 生命，先出手的那件武器早 1.5 秒。耗 1 次随机应变", "en": "Ambush cuts %d%%; your first weapon strikes 1.5 s sooner. Uses 1 Wits"},
	"feint_tip": {"zh": "前两次来袭必闪。不耗随机应变，不能和偷袭一起用", "en": "The first two attacks surely miss. No Wits spent; not with an ambush"},
	"know": {"zh": "识货", "en": "Appraiser"},
	"does_know": {"zh": "偷取之前就能看见下一手的两件：是什么、占几格、拿走后趁乱脱身的把握", "en": "see both items of the next steal before you try: what they are, their cells, and your Vanish odds with each"},
	"peek_none": {"zh": "识货：身上没有能偷的东西", "en": "Appraiser: nothing on it to steal"},
	"peek_head": {"zh": "识货：下一手", "en": "Appraiser: next steal"},
	"peek_one": {"zh": "识货：只剩这一件", "en": "Appraiser: only this one left"},
	"peek_cells": {"zh": "占 %d 格", "en": "%d cells"},
	"peek_odds": {"zh": "趁乱脱身 %d%%", "en": "Vanish %d%%"},
	"peek_last": {"zh": "再偷后没有次数保证溜走", "en": "No Wits left for a sure Slip after this steal"},
	"chaos_count": {"zh": " · 按 %d 格算", "en": " · counts as %d"},
	"chaos_line": {"zh": "本次偷得 %d 格 · 负重 %d/%d", "en": "Stolen %d cells · Load %d/%d"},
	X_SAVE: {"zh": "保存失败，本次操作未生效。请重试。", "en": "Save failed. The action didn't take effect. Please try again."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 洞察那一行：「洞察 2/5 · 敌方首击 1.2 → 2.0 秒」；不知道敌人（[param first] < -1）写「晚 0.8 秒」；
## 敌人没有自主定时攻击（[param first] = -1）照实说
static func insight_line(n: int, first: int = -2, per: int = C.INSIGHT_STEP) -> String:
	if n <= 0:
		return ""
	var head := tx("insight") % n
	if first == -1:
		return "%s · %s" % [head, tx("no_timed")]
	if first < -1:
		return "%s · %s" % [head, tx("first_late") % String.num(float(per * n) / 10.0, 1)]
	return "%s · %s" % [head, tx("first_at") % [_secs(first), _secs(first + P07AndreusTenInsight.delay_of(n, per))]]


static func _secs(t: int) -> String:
	return String.num(StatMath.to_float(t), 1)


## 预演：敌方自主定时攻击最早的首击时刻（按公开属性排进时间轮，不掷骰、不开打、不读真实战报；-1 = 没有这类攻击）
static func foe_first(run: RunState, node: MapNode) -> int:
	if run == null or node == null or not EnemyKit.has_enemy(node.content):
		return -1
	var enemy := EnemyKit.spec_of(node.content, run.enemies, run.events.pool, run.items, true)     # QA-Enemy-Preview-UID ten-first：只读预览，不占正式物品编号
	if enemy == null:
		return -1
	var rng := RandomNumberGenerator.new()
	rng.seed = 0
	var them := CombatantRuntime.from_spec(enemy, 1)
	BattleContext.create(CombatantRuntime.from_spec(BattleCompiler.compile_board(null), 0), them, rng)
	var best := -1
	for r in them.rules:
		var rt := r as RuleRuntime
		if P07AndreusTenInsight._timed_weapon(them, rt):
			var at := int(rt.state[CooldownCadence.READY_AT])
			if best < 0 or at < best:
				best = at
	return best


static func chaos_why_text(why: String) -> String:
	return T.text(why, UiText.lang) if why != "" else ""


static func card_name(cid: String) -> String:
	if cid == KNOW:
		return tx("know")
	return C.name_of(cid, UiText.lang)


static func card_rules(cid: String) -> String:
	if cid == KNOW:
		return tx("does_know")
	return C.text("does_" + cid, UiText.lang)
#endregion

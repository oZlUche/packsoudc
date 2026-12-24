## P07-L1-17 A1：偷取接到真实的普通敌人掉落（P07 候选开关；安德烈乌斯在普通固定战点）。
##
## - **原批次**：第一次真要偷（按下确认）时，按这一场打赢会给的尸体（[method NodeEvents.won_rolled] + 装尸体）锁定一次，
##   整批编号、上词条（与战利品同一套），存进本趟记录；之后这个敌人的每一手、再入、读回都用这一批，不重抽。
##   没偷过的敌人从不锁定：同种子不偷的局与原局一模一样
## - **池**：L2-15 [P07TheftPool] 按批次筛（金银、包、券、委托物、唯一品、专属件、受保护物不进池），
##   [P07TheftPoolHand] 判定这一手（首手 100%）、抽候选；共享次数只由 L1-16 [P07EncounterActions] 扣一次
## - **胜利**：尸体 = 锁定的原批次去掉已偷走的实例（[method P07TheftPool.settle]，原顺序、原位置），不进池的照原去向；
##   金币照常从钱包支付点入账（L1-15），精英宝箱另算
## - **暂停**：敌人或批次身份不明、混批时这一批停着：不能偷、不扣不掷，原掉落照原样结算
class_name P07TheftSettlement
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const V := 1

## 锁定的原批次交出去时带这个标记：已编号、上过词条，战利品不再上一次
const STAMPED := &"p07_theft_stamped"

const X_OFF := "off"
const X_NOT_HERE := "not_here"
const X_STALE := "stale"
## 写档没成功，已放回原样，可以再按
const X_SAVE := P07AndreusTen.X_SAVE
const X_HOLD := P.X_HOLD
const X_EMPTY := P.X_EMPTY
const X_NO_HAND := H.X_NO_HAND


#region state
## 本趟开始：候选开关开着（P07）才建记录；关着 = 没有偷取，原流程
static func start(run: RunState) -> void:
	if run == null:
		return
	run.theft_settlement = {"v": V, "on": true, "foes": {}}


static func on(run: RunState) -> bool:
	return run != null and bool(run.theft_settlement.get("on", false)) and P07EncounterActions.on(run)


static func save_of(run: RunState) -> Dictionary:
	return run.theft_settlement.duplicate(true)


## 读回：池状态按 L2-15 还原整数；锁定的尸体里用过的编号留出来（之后新生成的物品不撞号）
static func load_state(d: Variant) -> Dictionary:
	if not d is Dictionary or (d as Dictionary).is_empty():
		return {}
	var out: Dictionary = (d as Dictionary).duplicate(true)
	out["v"] = int(out.get("v", V))
	var foes := {}
	for k in (out.get("foes", {}) as Dictionary):
		var f: Dictionary = out["foes"][k]
		f["pool"] = P.read_back(f.get("pool", {}))
		f["top"] = int(f.get("top", 0))
		ItemInstance.reserve_uid_above(int(f["top"]))
		foes[k] = f
	out["foes"] = foes
	return out


static func _foe(run: RunState, enemy: String) -> Dictionary:
	return (run.theft_settlement.get("foes", {}) as Dictionary).get(enemy, {})


static func _put(run: RunState, enemy: String, f: Dictionary) -> void:
	(run.theft_settlement.get_or_add("foes", {}) as Dictionary)[enemy] = f
#endregion


#region where
## 这一场能不能偷：开关开着、安德烈乌斯、正在等着的是普通固定战点（不是精英、核心、搜索遭遇、猎手）
static func node_of(run: RunState) -> MapNode:
	if not on(run) or not P07EncounterActions.is_andreus(run):
		return null
	var node := P07EncounterActions.pending_fixed(run)
	if node == null or NodeEvents.effective_type(node) != &"battle" or String(run.events.pending_battle.get("type", "")) != "battle":
		return null
	return node


static func batch_of(enemy: String) -> String:
	return enemy + "|won"


## 锁定这个敌人的原批次（已锁过就给原来的）。只在第一次真要偷时调用；之后再入、读回都用它
static func lock(run: RunState, node: MapNode) -> Dictionary:
	var enemy := P07EncounterActions.enemy_key(run, node)
	var have := _foe(run, enemy)
	if not have.is_empty():
		return have
	var batch := batch_of(enemy)
	var ev := run.events
	var content: Dictionary = run.events.pending_battle.get("content", node.content)
	var rolled := ev.won_rolled(node, &"battle", content)
	var corpse := DropResolver.corpse_of(content, rolled, ev.items)
	var fresh: Array = corpse.items()
	run._stamp_new(fresh, "loot", node.id, run.loot_commits)     # 同战利品：编号、词条在锁定时一次定下
	run.loot_commits += 1
	var entries: Array = []
	var top := 0
	for raw in _in_order(corpse):
		var inst := raw as ItemInstance
		entries.append(P.entry_of(inst, batch))
		top = maxi(top, inst.uid)
	var pool := P.lock(enemy, batch, entries, hash("%d|%s" % [run.run_seed, enemy]))
	var f := {"pool": pool, "corpse": corpse.to_dict(), "top": top, "node": node.id}
	_put(run, enemy, f)
	return f


## 尸体里的实例按原批次的先后：摆放的先后（同 [method RunState._stamp_new] 的行列序）
static func _in_order(corpse: GridInventory) -> Array:
	var rows: Array = corpse.items().duplicate()
	rows.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.origin.y != b.origin.y:
			return a.origin.y < b.origin.y
		if a.origin.x != b.origin.x:
			return a.origin.x < b.origin.x
		return a.uid < b.uid)
	return rows
#endregion


#region steal
## 战前页的「偷取」：{shown, why, req, enc, ver, hand, known_empty, pct}。不显示 = 不是能偷的场合。
## 没请求过时有货、没货看起来一样（只看已知无货）
static func view(run: RunState) -> Dictionary:
	var out := {"shown": false, "why": "", "req": "", "enc": 0, "ver": 0, "hand": 1, "known_empty": false, "pct": 0}
	var node := node_of(run)
	if node == null:
		return out
	var s := P07EncounterActions.ledger(run)
	var h := P07EncounterActions.handoff(run)
	out["shown"] = true
	out["enc"] = int(h["enc"])
	out["ver"] = int(h["ver"])
	out["hand"] = int(h["hand"])
	out["req"] = "steal:%d:%d:%d" % [out["enc"], out["ver"], out["hand"]]
	var f := _foe(run, String(h["enemy"]))
	var known := bool(L.enemy(s).get("known_empty", false)) or (not f.is_empty() and P.known_empty(f["pool"]))
	out["known_empty"] = known
	out["pct"] = H.pct(int(h["hand"]), case_count(run), insight_of(run, String(h["enemy"])))
	var why := L.why_not(s, L.A_STEAL)
	if why == L.X_OK and known:
		why = L.X_EMPTY
	if why == L.X_OK and not f.is_empty() and P.held(f["pool"]):
		why = X_HOLD
	out["why"] = "" if why == L.X_OK else _why_text(why)
	return out


static func case_count(run: RunState) -> int:
	return C.copies(P07EncounterActions.ledger(run), C.C_CASE)


## 目标有没有洞察（L1-18 侦察接上前是带标记的输入：[method mark_insight] 写进本趟记录，只给第二手的踩点加成用）
static func insight_of(run: RunState, enemy: String) -> bool:
	if P07AndreusTen.insight_by_key(run, enemy) > 0:
		return true     # P07-L1-18：真实侦察（暗记 + 探头）；下面带标记的输入只剩样本用
	return bool((run.theft_settlement.get("insight", {}) as Dictionary).get(enemy, false))


static func mark_insight(run: RunState, node: MapNode, insight: bool) -> void:
	if on(run) and node != null:
		(run.theft_settlement.get_or_add("insight", {}) as Dictionary)[P07EncounterActions.enemy_key(run, node)] = insight


## 按下「偷取」：先锁原批次，池判定这一手，再交 L1-16 的次数账（唯一一次扣次）。两边都成才一起写下。
## 结果：ok, why, hit, offer（候选的身份）, hand, pct, roll, cost, replay, empty
static func steal(run: RunState, v: Dictionary) -> Dictionary:
	var node := node_of(run)
	if node == null:
		return {"ok": false, "why": X_NOT_HERE}
	var s := P07EncounterActions.ledger(run)
	if not (s["done"] as Dictionary).has(String(v.get("req", ""))):
		var h := P07EncounterActions.handoff(run)
		if int(v.get("enc", -1)) != int(h["enc"]) or int(v.get("ver", -1)) != int(h["ver"]) or int(v.get("hand", -1)) != int(h["hand"]):
			return {"ok": false, "why": X_STALE}     # 旧页：不锁、不掷、不扣
		var why := L.why_not(s, L.A_STEAL)
		if why != L.X_OK:
			return {"ok": false, "why": why}
	var f := lock(run, node)     # 第一次真要偷：这时才锁定原批次
	var enemy := P07EncounterActions.enemy_key(run, node)
	var left := P07EncounterActions.chances(run).x
	var q := {"req": String(v.get("req", "")), "enc": int(v.get("enc", -1)), "hand": int(v.get("hand", -1)), "left": left,
		"eye": P07AndreusTen.holds(run, P07AndreusTen.EYE), "case": case_count(run), "insight": insight_of(run, P07EncounterActions.enemy_key(run, node))}
	var step := H.request(f["pool"], q)
	var res: Dictionary = step["res"]
	if not bool(step["ok"]) and String(step["why"]) != X_EMPTY:
		return {"ok": false, "why": String(step["why"]), "hold": bool(res.get("hold", false))}
	var empty := String(step["why"]) == X_EMPTY
	var offer: Array = res.get("offer", [])
	var first := String(offer[0]) if not offer.is_empty() else ""
	var led := P07EncounterActions.steal(run, {"req": q["req"], "enc": q["enc"], "ver": int(v.get("ver", -1)), "hand": q["hand"],
		"input": "" if empty else String(res.get("input", "")), "empty": empty, "item": first,
		"cells": int(P.entry(f["pool"], first).get("cells", 1)) if first != "" else 0})
	if not bool(led.get("ok", false)) and not (empty and String(led.get("why", "")) == L.X_EMPTY):
		return {"ok": false, "why": String(led.get("why", X_STALE))}     # 次数账不收（过期、次数不够）：池也不写
	f["pool"] = step["state"]
	_put(run, enemy, f)
	return {"ok": not empty, "why": X_EMPTY if empty else "", "hit": bool(res.get("hit", false)), "offer": offer.duplicate(),
		"hand": int(res.get("hand", 0)), "pct": int(res.get("pct", 0)), "roll": int(res.get("roll", -1)),
		"cost": int(led.get("cost", 0)), "replay": bool(res.get("replay", false)), "empty": empty}


## 这一手的候选里拿 [param key]：池移出这一件、次数账进入整理；给出这件的实例（锁定时的那一件，编号、词条不变）
static func pick(run: RunState, key: String) -> ItemInstance:
	var node := P07EncounterActions.pending_fixed(run)
	if node == null:
		return null
	var enemy := P07EncounterActions.enemy_key(run, node)
	var f := _foe(run, enemy)
	if f.is_empty():
		return null
	var hand := H.open_hand(f["pool"])
	if hand <= 0:
		return null
	var step := H.pick(f["pool"], hand, key)
	if not bool(step["ok"]):
		return null
	var inst := instance_of(run, f, key)
	if inst == null or P07EncounterActions.took(run) != "":
		return null
	f["pool"] = step["state"]
	f["tidy"] = key
	_put(run, enemy, f)
	return inst


## 锁定尸体里身份为 [param key] 的那一件（新建的实例，编号同锁定时）
static func instance_of(run: RunState, f: Dictionary, key: String) -> ItemInstance:
	var uid := int(P.entry(f["pool"], key).get("uid", -1))
	var corpse := GridInventory.from_dict(f["corpse"], run.items)
	return corpse.remove(uid) if corpse != null and corpse.get_item(uid) != null else null


## ANDREUS-02 识货：锁定批次里的那一件（只看，池和次数都不动；没锁过 = null）
static func peek_instance(run: RunState, key: String) -> ItemInstance:
	var node := node_of(run)
	var f := _foe(run, P07EncounterActions.enemy_key(run, node)) if node != null else {}
	return instance_of(run, f, key) if not f.is_empty() else null


## 整理完回到战前页（拿到的那件已经处理掉了）
static func tidied(run: RunState) -> String:
	return P07EncounterActions.tidied(run)


## 战利品收完了：偷到的那件正等着整理就算整理完（别的战利品不管）
static func after_loot(run: RunState) -> void:
	if on(run) and tidying(run) != "":
		var node := P07EncounterActions.pending_fixed(run)
		var enemy := P07EncounterActions.enemy_key(run, node)
		var f := _foe(run, enemy)
		f.erase("tidy")
		_put(run, enemy, f)
		tidied(run)


## 正在整理的那件的身份（"" = 没有）
static func tidying(run: RunState) -> String:
	if not on(run) or L.stage(P07EncounterActions.ledger(run)) != L.ST_TIDY:
		return ""
	var node := P07EncounterActions.pending_fixed(run)
	return String(_foe(run, P07EncounterActions.enemy_key(run, node)).get("tidy", "")) if node != null else ""


## 整理时把偷到的那件丢掉（不要了）：不回池、不退次数，已偷标记与原始格数照算
static func dropped(run: RunState) -> void:
	var key := tidying(run)
	if key == "":
		return
	var node := P07EncounterActions.pending_fixed(run)
	var enemy := P07EncounterActions.enemy_key(run, node)
	var f := _foe(run, enemy)
	var step := P.drop(f["pool"], key)
	if bool(step["ok"]):
		f["pool"] = step["state"]
		_put(run, enemy, f)
	P07EncounterActions.dropped(run, key)


## 这一手偷中了、还没选（读档回来、或选物窗关掉了）：候选的身份；[] = 没有等着选的
static func open_offer(run: RunState) -> Array:
	if not on(run) or L.stage(P07EncounterActions.ledger(run)) != L.ST_PICK:
		return []
	var node := P07EncounterActions.pending_fixed(run)
	if node == null:
		return []
	var f := _foe(run, P07EncounterActions.enemy_key(run, node))
	if f.is_empty():
		return []
	var hand := H.open_hand(f["pool"])
	return (H.hand_rec(f["pool"], hand).get("offer", []) as Array).duplicate() if hand > 0 else []


## 候选一件的样子（选物窗用）：{key, id, cells, count}
static func offer_entry(run: RunState, key: String) -> Dictionary:
	var node := P07EncounterActions.pending_fixed(run)
	if node == null:
		return {}
	var f := _foe(run, P07EncounterActions.enemy_key(run, node))
	return {} if f.is_empty() else P.entry(f["pool"], key).duplicate()
#endregion


#region win
## 打赢 [param node]：偷过的敌人 = 锁定的原批次去掉已偷走的（原位置、原编号、原词条），没偷过的原样
static func won_corpse(run: RunState, node: MapNode, corpse: GridInventory) -> GridInventory:
	if not on(run) or node == null:
		return corpse
	var f := _foe(run, P07EncounterActions.enemy_key(run, node))
	if f.is_empty():
		return corpse
	var pool: Dictionary = f["pool"]
	var locked := GridInventory.from_dict(f["corpse"], run.items)
	if locked == null:
		return corpse
	locked.loose_cells = locked.requires_bag     # 同读档的尸体容器（12-10：空格能放）
	var keep := {}
	for e in P.settle(pool):
		keep[int((e as Dictionary)["uid"])] = true
	for raw in locked.items().duplicate():
		var inst := raw as ItemInstance
		if not keep.has(inst.uid):
			locked.remove(inst.uid)
	locked.set_meta(STAMPED, true)
	return locked


## 给 L1-18 / 检验线：这个敌人的池快照（剩余、每一手、已偷）。没锁过 = {}
static func snapshot(run: RunState, node: MapNode) -> Dictionary:
	if not on(run) or node == null:
		return {}
	var f := _foe(run, P07EncounterActions.enemy_key(run, node))
	if f.is_empty():
		return {}
	var out := H.snapshot(f["pool"], case_count(run), insight_of(run, P07EncounterActions.enemy_key(run, node)))
	out["cells"] = P.taken_cells(f["pool"])     # 原始累计格数（每件一次，丢掉也算）
	out["taken"] = (f["pool"]["taken"] as Array).duplicate(true)
	out["load"] = run.carry_weight()     # 实际负重（现在背着的）
	out["cap"] = run.carry_capacity()
	return out
#endregion


#region text
const TEXT := {
	"zh": {"steal": "偷取 %d%%", "steal_tip": "从敌人身上拿一件，耗 1 次随机应变。拿走的东西打赢后不会再掉",
		"empty": "身上没有能偷的东西", "hold": "这次看不清敌人身上有什么", "busy": "先处理拿到的东西",
		"left": "随机应变不够", "stolen": "这次已经偷过", "forced": "被发现了，只能迎战", "no": "现在不能偷",
		"pick_title": "拿走哪一件", "take": "拿走", "missed": "失手了，被发现", "cells": "占 %d 格"},
	"en": {"steal": "Steal %d%%", "steal_tip": "Take one item off the enemy for 1 Wits. What you take will not drop again after a win",
		"empty": "Nothing on it you can take", "hold": "You cannot make out what it carries this time", "busy": "Deal with what you took first",
		"left": "Not enough Wits", "stolen": "Already stole this time", "forced": "Spotted: you have to fight", "no": "Cannot steal now",
		"pick_title": "Which one to take", "take": "Take", "missed": "Fumbled: you were spotted", "cells": "%d cells"},
}


static func tx(key: String) -> String:
	var table: Dictionary = TEXT.get(UiText.lang, TEXT["zh"])
	return String(table.get(key, (TEXT["zh"] as Dictionary).get(key, key)))


static func _why_text(why: String) -> String:
	match why:
		L.X_EMPTY:
			return tx("empty")
		X_HOLD:
			return tx("hold")
		L.X_BUSY:
			return tx("busy")
		L.X_LEFT:
			return tx("left")
		L.X_FORCED:
			return tx("forced")
	return tx("no")
#endregion

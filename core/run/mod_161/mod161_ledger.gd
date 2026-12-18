## MOD-161：教程跳过与通关共用奖励账本 —— 按教程段核对的一份清单。
##
## 段 = 开局那套（TutorialRewards.START）+ 各教程章。每段分四类：已领（正常完成 / 跳过）、历史已发（legacy）、
## 进行中、未开始；欠的包照原规则算（TutorialRewards.owed），本次带回的同名件（章节开了抵扣时）单列。
## 预览、迁移预演都只读；跳过只调原服务一次，存盘没成就退回原局外，缺道具服务不领也不标。
class_name Mod161Ledger
extends RefCounted

const CLAIMED := "claimed"
const LEGACY := "legacy"
const IN_PROGRESS := "in_progress"
const OPEN := "open"

const WHY_OK := ""
const WHY_NO_FLOW := "no_flow"
const WHY_NO_META := "no_meta"
const WHY_NO_ITEMS := "no_items"
const WHY_MISSING_ITEM := "missing_item"
const WHY_IN_RUN := "in_run"
const WHY_DONE := "done"
const WHY_SAVE := "save_failed"
const WHY_MISMATCH := "mismatch"


static func class_of(state: String) -> String:
	match state:
		TutorialRewards.COMPLETED, TutorialRewards.SKIPPED:
			return CLAIMED
		TutorialRewards.LEGACY:
			return LEGACY
		TutorialRewards.STARTED:
			return IN_PROGRESS
	return OPEN


## 本次带回的件：正在打 / 刚打完的这一局是教程章时，它棋盘上的东西（与结算时按局外棋盘抵扣同一批）
static func carried_of(flow: GameFlow) -> Array:
	if flow == null or flow.run == null or flow.run.board == null:
		return []
	if not flow.tutorial_chapters().has(flow.run.chapter):
		return []
	return flow.run.board.items()


## 一段的核对行：{stage, key, state, class, paid:{funds, items}, owed:{funds, items}, offset:[id], missing:[id], reachable}
static func row(flow: GameFlow, chapter: ChapterDef, carried: Array = []) -> Dictionary:
	var meta := flow.meta
	var stage := chapter.id
	var st := TutorialRewards.state_of(meta, stage)
	var out := {"stage": String(stage), "key": TutorialRewards.key(stage), "state": st, "class": class_of(st),
		"paid": _paid(meta, stage), "owed": {"funds": 0, "items": []}, "offset": [], "missing": [], "reachable": flow.tutorial_allows(chapter)}
	if TutorialRewards.claimed(meta, stage):
		return out
	var use: Array = carried if chapter.tutorial_items_carried else []
	var due := TutorialRewards.owed(meta, chapter, flow.items, use)
	var due_ids: Array = (due["items"] as Array).map(func(d: ItemDef) -> String: return String(d.id))
	out["owed"] = {"funds": int(due["funds"]), "items": due_ids}
	var left := due_ids.duplicate()
	for id in chapter.tutorial_items:
		var sid := String(id)
		if flow.items == null or flow.items.get_def(id) == null:
			(out["missing"] as Array).append(sid)
		elif left.has(sid):
			left.erase(sid)
		else:
			(out["offset"] as Array).append(sid)
	return out


## 开局那套的核对行（不在教程章里；原规则看 grant_first_kit）
static func start_row(flow: GameFlow) -> Dictionary:
	var meta := flow.meta
	var st := TutorialRewards.state_of(meta, TutorialRewards.START)
	var out := {"stage": String(TutorialRewards.START), "key": TutorialRewards.key(TutorialRewards.START), "state": st,
		"class": class_of(st), "paid": _paid(meta, TutorialRewards.START), "owed": {"funds": 0, "items": []},
		"offset": [], "missing": [], "reachable": true}
	if TutorialRewards.claimed(meta, TutorialRewards.START) or flow.meta_rules == null or flow.meta_rules.first_kit == &"":
		return out
	if meta.warehouse.item_count() > 0 or meta.has_pending_board():
		out["class"] = LEGACY     # 原规则：仓库有东西 = 按老档领过，领取时只记账不发
		return out
	var kit := flow.loadout_of(flow.meta_rules.first_kit)
	if kit == null:
		return out
	var ids: Array = []
	for id in kit.items:
		if flow.items == null or flow.items.get_def(id) == null:
			(out["missing"] as Array).append(String(id))
		else:
			ids.append(String(id))
	out["owed"] = {"funds": 0, "items": ids}
	return out


## 整份清单：{rows, funds, items, claimed, in_progress, legacy, missing, carried, matches, to_store, to_tickets, not_kept}。
## 去向按原规则：to_store 进仓库或待入库，to_tickets 进券夹，not_kept 不收
## [param carried] = null 时取 [method carried_of]；matches = 教程章部分与原 TutorialRewards.preview 同额同件（不传带回件时才比）
static func list(flow: GameFlow, carried: Variant = null) -> Dictionary:
	var out := {"rows": [], "funds": 0, "items": [], "claimed": [], "in_progress": [], "legacy": [], "missing": [], "carried": [], "matches": true,
		"to_store": [], "to_tickets": [], "not_kept": []}
	if flow == null or flow.meta == null:
		return out
	var use: Array = carried if carried is Array else carried_of(flow)
	for inst in use:
		if inst is ItemInstance and (inst as ItemInstance).def != null:
			(out["carried"] as Array).append(String((inst as ItemInstance).def.id))
	var rows: Array = [start_row(flow)]
	for c in flow.tutorial_chapters():
		rows.append(row(flow, c, use))
	var ch_funds := 0
	var ch_items: Array = []
	for r in rows:
		out["rows"].append(r)
		var owed: Dictionary = r["owed"]
		out["funds"] = int(out["funds"]) + int(owed["funds"])
		(out["items"] as Array).append_array(owed["items"])
		(out["missing"] as Array).append_array(r["missing"])
		match String(r["class"]):
			CLAIMED: (out["claimed"] as Array).append(r["stage"])
			IN_PROGRESS: (out["in_progress"] as Array).append(r["stage"])
			LEGACY: (out["legacy"] as Array).append(r["stage"])
		if r["stage"] != String(TutorialRewards.START):
			ch_funds += int(owed["funds"])
			ch_items.append_array(owed["items"])
	for id in out["items"]:
		var def := flow.items.get_def(StringName(id)) if flow.items != null else null
		if not MetaState.keeps(def):
			(out["not_kept"] as Array).append(id)     # 原规则：包（非信仰）不进局外
		elif def.is_ticket():
			(out["to_tickets"] as Array).append(id)
		else:
			(out["to_store"] as Array).append(id)
	if use.is_empty():
		var pre := TutorialRewards.preview(flow.meta, flow.tutorial_chapters(), flow.items)
		var pre_ids: Array = (pre["items"] as Array).map(func(d: ItemDef) -> String: return String(d.id))
		out["matches"] = int(pre["funds"]) == ch_funds and pre_ids == ch_items
	return out


## 迁移预演：在局外副本上跑原 _migrate_tutorial_ledger，返回 {marks: {段: 新状态}, pending_stored}；原局外不动
static func migrate_preview(flow: GameFlow) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"marks": {}, "pending_stored": 0}
	var real := flow.meta
	var copy := MetaState.from_dict(real.to_dict(), flow.items, flow.meta_rules, flow.tech_defs)
	var before: Dictionary = copy.tutorial_ledger.duplicate(true)
	var pend := copy.reward_pending.size()
	flow.meta = copy
	flow._migrate_tutorial_ledger()
	flow.meta = real
	var marks := {}
	for k in copy.tutorial_ledger:
		if not before.has(k) or before[k] != copy.tutorial_ledger[k]:
			marks[String(k).get_slice("/", 1)] = String((copy.tutorial_ledger[k] as Dictionary).get("state", ""))
	return {"marks": marks, "pending_stored": pend - copy.reward_pending.size()}


## 能不能跳：{ok, why}。缺道具服务或包里有道具库找不到的件 = 不领也不标
static func can_skip(flow: GameFlow) -> Dictionary:
	if flow == null:
		return {"ok": false, "why": WHY_NO_FLOW}
	if flow.meta == null:
		return {"ok": false, "why": WHY_NO_META}
	if flow.items == null:
		return {"ok": false, "why": WHY_NO_ITEMS}
	if flow.in_run():
		return {"ok": false, "why": WHY_IN_RUN}
	if flow.tutorial_gate() == null:
		return {"ok": false, "why": WHY_DONE}
	if not (list(flow, [])["missing"] as Array).is_empty():
		return {"ok": false, "why": WHY_MISSING_ITEM}
	return {"ok": true, "why": WHY_OK}


## 跳过剩余教程：先看清单，再调一次原 skip_remaining_tutorials；存盘没成 = 换回调用前的局外（账本不标已领）。
## 返回 {ok, why, funds, items, pending, stages, before, after}
static func skip(flow: GameFlow) -> Dictionary:
	var gate := can_skip(flow)
	var out := {"ok": false, "why": gate["why"], "funds": 0, "items": [], "pending": 0, "stages": [], "before": {}, "after": {}}
	if not gate["ok"]:
		return out
	var pre := list(flow, [])
	out["before"] = pre
	var kept := flow.meta.to_dict()
	var funds0 := flow.meta.funds
	var pend0 := flow.meta.reward_pending.size()
	var saved := flow.skip_remaining_tutorials()
	if not saved:
		flow.meta = MetaState.from_dict(kept, flow.items, flow.meta_rules, flow.tech_defs)
		out["why"] = WHY_SAVE
		out["after"] = list(flow, [])
		return out
	var post := list(flow, [])
	out["after"] = post
	out["funds"] = flow.meta.funds - funds0
	out["items"] = pre["items"]
	out["pending"] = flow.meta.reward_pending.size() - pend0
	for r in pre["rows"]:
		if r["class"] == OPEN or r["class"] == IN_PROGRESS:
			(out["stages"] as Array).append(r["stage"])
	var all_done := true
	for r in post["rows"]:
		all_done = all_done and r["class"] != OPEN and r["class"] != IN_PROGRESS
	out["ok"] = all_done and int(out["funds"]) == int(pre["funds"])
	out["why"] = WHY_OK if out["ok"] else WHY_MISMATCH
	return out


static func _paid(meta: MetaState, stage: StringName) -> Dictionary:
	var r: Variant = meta.tutorial_ledger.get(TutorialRewards.key(stage), {}) if meta != null else {}
	if not (r is Dictionary):
		return {"funds": 0, "items": []}
	return {"funds": int((r as Dictionary).get("funds", 0)), "items": ((r as Dictionary).get("items", []) as Array).duplicate()}

## 统一教程 B（方案 docs/plans/2026-11-18-unified-tutorial-and-base-return.md §9）：教程的固定奖励账本。
## 每段教程一个包（[member ChapterDef.tutorial_funds] / [member ChapterDef.tutorial_items]），开局那套也算一个包（[constant START]）。
## 正常撤离和跳过走同一个入口 [method claim]；记在 [member MetaState.tutorial_ledger]，同一个包只发一次 ——
## 不看仓库现在有什么（卖掉、合成、花掉的不补第二次）。随机掉落、得分、见识都不在包里
class_name TutorialRewards
extends RefCounted

## 奖励表的版本：表改了要再发一轮时加一（键里带着它）
const VERSION := 1
const STARTED := "in_progress"
const COMPLETED := "completed"
const SKIPPED := "skipped"
## 这个包之前就领过（统一教程之前的老档：打通或跳过了，奖励按当时的规矩发过），不再补
const LEGACY := "legacy"
## 开局那套（[member MetaRules.first_kit]）的包名
const START := &"start"
const DONE: Array[String] = [COMPLETED, SKIPPED, LEGACY]


static func key(stage: StringName) -> String:
	return "%d/%s" % [VERSION, stage]


## 这一段在账本上的状态（没记 = 空串，即还没开始）
static func state_of(meta: MetaState, stage: StringName) -> String:
	if meta == null:
		return ""
	var row = meta.tutorial_ledger.get(key(stage), {})
	return String((row as Dictionary).get("state", "")) if row is Dictionary else ""


static func claimed(meta: MetaState, stage: StringName) -> bool:
	return DONE.has(state_of(meta, stage))


## 记一笔不发东西的状态（开始了、老档领过）。已经领过的不改
static func mark(meta: MetaState, stage: StringName, state: String) -> void:
	if meta == null or claimed(meta, stage):
		return
	meta.tutorial_ledger[key(stage)] = {"state": state}


## 这一段的包还欠什么：{"funds": 金币, "items": [ItemDef]}。领过了是空包。
## [param carried] = 这一局自己带回来的道具（章节 [member ChapterDef.tutorial_items_carried] 时同名的一件抵一个名额）
static func owed(meta: MetaState, chapter: ChapterDef, items: ItemDatabase, carried: Array = []) -> Dictionary:
	var out := {"funds": 0, "items": [] as Array[ItemDef]}
	if chapter == null or claimed(meta, chapter.id):
		return out
	out["funds"] = maxi(0, chapter.tutorial_funds)
	var have := {}
	if chapter.tutorial_items_carried:
		for inst in carried:
			var def := (inst as ItemInstance).def if inst is ItemInstance else null
			if def != null:
				have[def.id] = int(have.get(def.id, 0)) + 1
	for id in chapter.tutorial_items:
		var def := items.get_def(id) if items != null else null
		if def == null:
			continue
		if int(have.get(id, 0)) > 0:
			have[id] = int(have[id]) - 1
			continue
		(out["items"] as Array[ItemDef]).append(def)
	return out


## 发这一段的包、记账（[param how] = [constant COMPLETED] 或 [constant SKIPPED]）。领过了什么也不动、返回空字典；
## 否则返回 {"stage", "funds", "items": [道具 id], "pending": 放不下待入库几件}。只改内存里的局外，存盘由调用方一起做
## QA-Entrust-Coverage#qa-2050：包里有缺定义的道具（或没有道具库）时整包不发、不记账，返回空字典 —— 不能少发了就当结清
static func claim(meta: MetaState, chapter: ChapterDef, items: ItemDatabase, how: String, carried: Array = []) -> Dictionary:
	if meta == null or chapter == null or claimed(meta, chapter.id):
		return {}
	var lack := missing(chapter, items)
	if not lack.is_empty():
		push_warning("TutorialRewards.claim: %s 缺道具定义 %s，这一段先不发不记账" % [chapter.id, lack])
		return {}
	var due := owed(meta, chapter, items, carried)
	var ids: Array = (due["items"] as Array).map(func(d: ItemDef) -> String: return String(d.id))
	meta.funds += int(due["funds"])
	var got := meta.grant_lossless(due["items"] as Array)
	meta.tutorial_ledger[key(chapter.id)] = {"state": how, "funds": int(due["funds"]), "items": ids}
	return {"stage": chapter.id, "funds": int(due["funds"]), "items": ids, "pending": int(got["pending"])}


## 跳过之前给玩家看的清单：这些段还欠的加在一起 {"funds", "items": [ItemDef], "claimed": [已领的段 id]}
static func preview(meta: MetaState, chapters: Array[ChapterDef], items: ItemDatabase) -> Dictionary:
	var out := {"funds": 0, "items": [] as Array[ItemDef], "claimed": [] as Array[StringName]}
	for c in chapters:
		if claimed(meta, c.id):
			(out["claimed"] as Array[StringName]).append(c.id)
			continue
		var due := owed(meta, c, items)
		out["funds"] = int(out["funds"]) + int(due["funds"])
		(out["items"] as Array[ItemDef]).append_array(due["items"] as Array[ItemDef])
	return out


## QA-Entrust-Coverage#qa-2050：这一段的包里哪些道具在库里找不到（没有道具库 = 全缺）。空 = 能照表全发
static func missing(chapter: ChapterDef, items: ItemDatabase) -> Array[String]:
	var out: Array[String] = []
	if chapter == null:
		return out
	for id in chapter.tutorial_items:
		if items == null or items.get_def(id) == null:
			out.append(String(id))
	return out


## QA-Entrust-Coverage#qa-2050：写盘前记下局外会被发放改动的几样（[method since] 算出这之后多了什么，[method undo] 只退那些）
static func hold(meta: MetaState) -> Dictionary:
	if meta == null:
		return {}
	return {"funds": meta.funds, "tickets": meta.tickets.duplicate(), "pending": meta.reward_pending.duplicate(),
		"stored": meta.warehouse.items() if meta.warehouse != null else [], "ledger": meta.tutorial_ledger.duplicate(true),
		"unlocks": meta.unlocks.duplicate(), "keepsakes": meta.keepsakes.duplicate(), "flags": meta.flags.duplicate()}


## [method hold] 之后多出来的：金币差、券差、新进仓库 / 待入库的那几件、账本上改过的段（原值）、新给的解锁 / 信物 / 旗标（原值）
static func since(meta: MetaState, held: Dictionary) -> Dictionary:
	if meta == null or held.is_empty():
		return {}
	var tickets := {}
	var before_t: Dictionary = held["tickets"]
	for k in meta.tickets:
		var d := int(meta.tickets[k]) - int(before_t.get(k, 0))
		if d != 0:
			tickets[k] = d
	var stored: Array = []
	var old_stored: Array = held["stored"]
	if meta.warehouse != null:
		for inst in meta.warehouse.items():
			if not old_stored.has(inst):
				stored.append(inst)
	var pending: Array = []
	for inst in meta.reward_pending:
		if not (held["pending"] as Array).has(inst):
			pending.append(inst)
	var ledger := {}
	var old_ledger: Dictionary = held["ledger"]
	for k in meta.tutorial_ledger:
		if not old_ledger.has(k) or old_ledger[k] != meta.tutorial_ledger[k]:
			ledger[k] = old_ledger.get(k, null)
	var flags := {}
	var old_flags: Dictionary = held["flags"]
	for k in meta.flags:
		if not old_flags.has(k) or old_flags[k] != meta.flags[k]:
			flags[k] = old_flags.get(k, null)
	return {"funds": meta.funds - int(held["funds"]), "tickets": tickets, "stored": stored, "pending": pending, "ledger": ledger,
		"unlocks": meta.unlocks.filter(func(x) -> bool: return not (held["unlocks"] as Array).has(x)),
		"keepsakes": meta.keepsakes.filter(func(x) -> bool: return not (held["keepsakes"] as Array).has(x)), "flags": flags}


## 退回 [method since] 记下的那些（写盘失败时用：内存回到磁盘上那一版，之后别的改动不碰）
static func undo(meta: MetaState, delta: Dictionary) -> void:
	if meta == null or delta.is_empty():
		return
	meta.funds -= int(delta["funds"])
	var tickets: Dictionary = delta["tickets"]
	for k in tickets:
		var n := int(meta.tickets.get(k, 0)) - int(tickets[k])
		if n > 0:
			meta.tickets[k] = n
		else:
			meta.tickets.erase(k)
	if meta.warehouse != null:
		meta.warehouse.begin_batch()
		for inst in delta["stored"]:
			meta.warehouse.remove((inst as ItemInstance).uid)
		meta.warehouse.end_batch()
	for inst in delta["pending"]:
		meta.reward_pending.erase(inst)
	var ledger: Dictionary = delta["ledger"]
	for k in ledger:
		if ledger[k] == null:
			meta.tutorial_ledger.erase(k)
		else:
			meta.tutorial_ledger[k] = ledger[k]
	for id in delta["unlocks"]:
		meta.unlocks.erase(id)
	for id in delta["keepsakes"]:
		meta.keepsakes.erase(id)
	var flags: Dictionary = delta["flags"]
	for k in flags:
		if flags[k] == null:
			meta.flags.erase(k)
		else:
			meta.flags[k] = flags[k]
	meta.changed.emit()

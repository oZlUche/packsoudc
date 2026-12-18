## MOD-120 散货锁定与换货保留：在原 [method Market.toggle_lock] / [method Market.restock] 之上给「设成指定锁态」与换货保留预演，不改 Market、GameFlow 与 MOD-05。
## 每一格用 {货列代次 = market_seed, 格号, 货物 id} 认人：换过货（同名也算换代）、格号越界、已卖的都分开报，不会把别的货锁上。
## 重复设置同一个锁态 = 不动（不再翻转）。真正要变时调原 toggle_lock 一次，事后核锁态 = 想要的。
## 预演换货 [method keep_plan]：只按原 restock 的规矩列出「保证保留」的格（锁着、没卖、格号仍在新货位数以内），不抽新货、不收钱、不动种子。
## 开关：写锁只认 MOD-05 的 camp.market（非布尔只停本项）；camp.barter（换货）关不清锁、不碍购买
class_name Mod120Lock
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")

const PREFIX := "mod120:"
const X_OFF := "off"
const X_INVALID := "invalid_slot"     # 格号越界 / 没有这一格
const X_SOLD := "sold"
const X_STALE := "stale"              # 代次或货物对不上（换过货，含同名换代）
const X_BAD := "bad_request"

const LOCKED := "locked"
const UNLOCKED := "unlocked"
const SAME := "unchanged"

const BLOCKED := [
	{"at": "GameFlow.toggle_market_lock / Market.toggle_lock", "need": "flips whatever is at index i now; a repeated or late click flips it back or locks a different good. The host must call Mod120Lock.set_lock(slot, want, ticket)"},
	{"at": "Market.restock", "need": "keeps locked rows only inside the new slot count; the preview Mod120Lock.keep_plan lists what is guaranteed before paying"},
]


## 写锁开关：camp.market；坏值只停本项
static func gate(raw: Variant, flow: GameFlow) -> String:
	var c: Dictionary = raw if raw is Dictionary else {}
	if c.has(K.MARKET) and not (c[K.MARKET] is bool):
		return PREFIX + X_OFF + ":invalid"
	if not K.on(K.snapshot(c), K.MARKET):
		return PREFIX + X_OFF + ":disabled"
	if flow != null and not flow.facility_open(Market.ID):
		return PREFIX + X_OFF + ":facility"
	return ""


## 一格的凭据（只读）。没有这一格 = {}
static func ticket_of(meta: MetaState, slot: int) -> Dictionary:
	if meta == null or slot < 0 or slot >= meta.market_stock.size():
		return {}
	return {"gen": meta.market_seed, "slot": slot, "id": String(meta.market_stock[slot].get("id", ""))}


## 散货摊逐格只读：{gen, rows[{slot, id, sold, locked}]}
static func look(meta: MetaState) -> Dictionary:
	var rows: Array = []
	for i in meta.market_stock.size():
		var r: Dictionary = meta.market_stock[i]
		rows.append({"slot": i, "id": String(r.get("id", "")), "sold": bool(r.get("sold", false)), "locked": bool(r.get("locked", false))})
	return {"gen": meta.market_seed, "refreshes": meta.market_refreshes, "rows": rows}


## 设成指定锁态。返回 {why, result: locked | unlocked | unchanged, changed}
static func set_lock(flow: GameFlow, raw: Variant, slot: int, want: bool, ticket: Dictionary) -> Dictionary:
	var meta := flow.meta
	var off := gate(raw, flow)
	if off != "":
		return {"why": off, "changed": false}
	if not (ticket is Dictionary) or not ticket.has("gen") or not ticket.has("id") or int(ticket.get("slot", -1)) != slot:
		return {"why": PREFIX + X_BAD, "changed": false}
	if slot < 0 or slot >= meta.market_stock.size():
		return {"why": PREFIX + X_INVALID, "changed": false}
	var row: Dictionary = meta.market_stock[slot]
	if int(ticket["gen"]) != meta.market_seed or String(ticket["id"]) != String(row.get("id", "")):
		return {"why": PREFIX + X_STALE, "changed": false, "now": ticket_of(meta, slot)}
	if bool(row.get("sold", false)):
		return {"why": PREFIX + X_SOLD, "changed": false}
	if Market.is_locked(meta, slot) == want:
		return {"why": "", "result": SAME, "changed": false, "locked": want}
	var got := flow.toggle_market_lock(slot)     # 原入口：翻一次并存盘
	if got != want:
		return {"why": PREFIX + X_STALE, "changed": true, "locked": got}
	return {"why": "", "result": LOCKED if want else UNLOCKED, "changed": true, "locked": got}


## 换货保留预演（不抽、不收、不动种子）：按原 restock，锁着、没卖、格号 < 新货位数的原位保留。
## [param lv] 换货时的集市级数（默认当前；摊位缩减时传缩后的级数）。返回 {gen_after, slots_after, kept[{slot,id}], lost[{slot,id,why}], fresh}
static func keep_plan(meta: MetaState, rules: MarketRules, lv: int = -1) -> Dictionary:
	var level := Market.level(meta) if lv < 0 else lv
	var n := rules.slots_at(level) if rules != null and level > 0 else 0
	var kept: Array = []
	var lost: Array = []
	for i in meta.market_stock.size():
		var r: Dictionary = meta.market_stock[i]
		if not bool(r.get("locked", false)):
			continue
		if bool(r.get("sold", false)):
			lost.append({"slot": i, "id": String(r.get("id", "")), "why": "sold"})
		elif i >= n:
			lost.append({"slot": i, "id": String(r.get("id", "")), "why": "shrunk"})
		else:
			kept.append({"slot": i, "id": String(r.get("id", ""))})
	return {"gen_after": meta.market_seed + 1 if n > 0 else meta.market_seed, "slots_after": n, "kept": kept, "lost": lost, "fresh": n - kept.size()}


## 换货之后对照预演：保留格原位同货仍锁；新抽的格不重复保留的货、都没锁；代次 = 预演
static func check_after(meta: MetaState, plan: Dictionary) -> String:
	if meta.market_seed != int(plan["gen_after"]):
		return "gen"
	var keep_ids := {}
	for k in plan["kept"]:
		var i := int(k["slot"])
		if i >= meta.market_stock.size() or String(meta.market_stock[i].get("id", "")) != String(k["id"]) or not Market.is_locked(meta, i):
			return "kept:%d" % i
		keep_ids[String(k["id"])] = i
	for i in meta.market_stock.size():
		var id := String(meta.market_stock[i].get("id", ""))
		if keep_ids.has(id) and int(keep_ids[id]) != i:
			return "dup:%d" % i
		if not keep_ids.has(id) and Market.is_locked(meta, i):
			return "lock:%d" % i
	return ""

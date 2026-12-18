## MOD-96 战后一致提交：开战快照（实际 UID、定义、耐久、军功、是否供能）→ 预演整场 → 全部核过才写 → 写完才发破损通知。
## 原 [Mod08ItemHost].apply_battle 逐件边算边写、破碎回调夹在写入中间；本层不改它，开关关着时原样调它。
## 回执本 book = {v, done: {战斗号: 回执}, notices: {战斗号@uid: 通知}, busy: 正在提交的战斗号, sending: 正在发通知}
class_name Mod96Commit
extends RefCounted

const H := preload("res://core/inventory/mod_08/mod08_item_host.gd")
const R := preload("res://core/inventory/mod_08/mod08_item_rules.gd")

const X_DUP := "dup"                    # MOD-08 原事件账已有这场
const X_DONE := "done"                  # 回执本已有这场：原回执
const X_BUSY := "busy"                  # 提交 / 发通知途中被回调重入
const X_NO_EVENT := "no_event"
const X_OTHER := "other_battle"         # 快照不是这一场的
const X_GONE := "uid_gone"              # 快照里的那件已不在棋盘（换走、卖掉、同名换件）
const X_DEF := "def_changed"            # 同 UID 换了定义
const X_CHARGES := "charges_changed"    # 开战后耐久被别处动过
const X_HONOR := "honor_changed"        # 开战后军功被别处动过

const BLOCKED := [
	{"at": "Mod08ItemHost.apply_battle", "need": "writes item by item and calls on_broken between writes; no opening snapshot, no notice ledger — the host must call Mod96Commit.commit instead"},
	{"at": "WearModule.shatter", "need": "no notice of its own; MOD-96 keeps notices battle@uid and sends them after the whole batch"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "done": {}, "notices": {}, "busy": "", "sending": false}


## 开战快照。[param spec]：这一场的编译结果（谁供了能）；[param type]：battle / elite / core（军功点数）
static func open(board: GridInventory, battle: String, spec: CombatantSpec, type: String = "battle") -> Dictionary:
	var items := {}
	for raw in board.items():
		var inst := raw as ItemInstance
		items[str(inst.uid)] = {"def": String(inst.def.id), "charges": inst.charges(), "honor": GrowthProfile.honor_of(inst)}
	return {"battle": battle, "type": type, "rows": H.battle_rows(board, spec, StringName(type)), "items": items, "spec": spec}


## 快照存档（不带编译结果）
static func opening_dict(opening: Dictionary) -> Dictionary:
	var d := opening.duplicate(true)
	d.erase("spec")
	return d


## 预演：不写。返回 {ok, why, uid, fails: [{uid, why}], plan: [{uid, def, honor_add, charges_from, charges_to, breaks, vanish, into}], delta}
static func plan(board: GridInventory, cfg: Mod96Config, opening: Dictionary, f: Dictionary, applied: Array = []) -> Dictionary:
	var ev := String(f.get("event", ""))
	var out := {"ok": false, "why": "", "uid": -1, "fails": [], "plan": [], "delta": {}}
	if ev == "":
		out["why"] = X_NO_EVENT
		return out
	if String(opening.get("battle", "")) != ev:
		out["why"] = X_OTHER
		return out
	var d := R.on_battle(cfg.s08, f, opening["rows"], applied)
	out["delta"] = d
	if String(d["why"]) == R.WHY_DUP:
		out["why"] = X_DUP
		return out
	var uids: Array = []
	for u in d["honor"]:
		if not uids.has(int(u)):
			uids.append(int(u))
	for u in d["wear"]:
		if not uids.has(int(u)):
			uids.append(int(u))
	uids.sort()
	var items: Dictionary = opening["items"]
	for uid in uids:
		var was: Dictionary = items.get(str(uid), {})
		var inst := board.get_item(uid)
		var why := ""
		if inst == null or was.is_empty():
			why = X_GONE
		elif String(inst.def.id) != String(was["def"]):
			why = X_DEF
		elif inst.charges() != int(was["charges"]):
			why = X_CHARGES
		elif GrowthProfile.honor_of(inst) != int(was["honor"]):
			why = X_HONOR
		if why != "":
			(out["fails"] as Array).append({"uid": uid, "why": why})
			continue
		var p := {"uid": uid, "def": String(inst.def.id), "honor_add": int(d["honor"].get(uid, 0)), "charges_from": inst.charges(), "charges_to": inst.charges(),
			"breaks": false, "vanish": false, "into": ""}
		if d["wear"].has(uid):
			p["charges_to"] = maxi(0, inst.charges() - int(d["wear"][uid]))
			if int(p["charges_to"]) == 0:
				p["breaks"] = true
				p["vanish"] = inst.def.wear.vanish_when_empty
				p["into"] = String(inst.def.wear.broken_into)
		(out["plan"] as Array).append(p)
	if not (out["fails"] as Array).is_empty():
		out["why"] = String(out["fails"][0]["why"])
		out["uid"] = int(out["fails"][0]["uid"])
		out["plan"] = []
		return out
	out["ok"] = true
	return out


## 提交一场。开关关 = 原 MOD-08 逐件写（破碎由 WearModule.shatter）。开 = 预演全过才写；写完才按 [param send] 发破损通知。
## [param send]：(notice: Dictionary) -> bool，返回 true 才算发出；opts：{ground: ItemStash}
static func commit(board: GridInventory, db: ItemDatabase, cfg: Mod96Config, book: Dictionary, opening: Dictionary, f: Dictionary,
		applied: Array, send: Callable = Callable(), opts: Dictionary = {}) -> Dictionary:
	var ev := String(f.get("event", ""))
	var ground: ItemStash = opts.get("ground") as ItemStash
	if not cfg.on(Mod96Keys.COMMIT):
		var spec: CombatantSpec = opening.get("spec") as CombatantSpec
		if spec == null:
			spec = H.compile(board, cfg.s08)
		var od := H.apply_battle(board, cfg.s08, f, spec, applied, func(b: GridInventory, inst: ItemInstance) -> void:
			WearModule.shatter(b, inst, db, ground))
		return {"why": X_DUP if String(od["why"]) == R.WHY_DUP else "", "event": ev, "original": true, "delta": od, "sent": 0}
	if ev != "" and String(book["busy"]) == ev:
		return {"why": X_BUSY, "event": ev, "sent": 0}
	if (book["done"] as Dictionary).has(ev):
		return {"why": X_DONE, "event": ev, "receipt": (book["done"][ev] as Dictionary).duplicate(true), "sent": 0}
	var pl := plan(board, cfg, opening, f, applied)
	if not bool(pl["ok"]):
		return {"why": pl["why"], "event": ev, "uid": pl["uid"], "fails": pl["fails"], "sent": 0}
	book["busy"] = ev
	var broken: Array = []
	for p in pl["plan"]:
		var inst := board.get_item(int(p["uid"]))
		if int(p["honor_add"]) > 0:
			GrowthProfile.add_honor(inst, int(p["honor_add"]))
		if int(p["charges_to"]) != int(p["charges_from"]):
			inst.state[WearProfile.CHARGES_KEY] = int(p["charges_to"])
		if bool(p["breaks"]):
			broken.append(p)
	var rows: Array = []
	for p in broken:     # 破碎放最后：数值全写完再换件
		var uid := int(p["uid"])
		var inst := board.get_item(uid)
		var at := inst.origin
		var row := {"uid": uid, "def": p["def"], "at": [at.x, at.y], "result": "", "into_uid": -1, "into": ""}
		if bool(p["vanish"]):
			board.remove(uid)
			row["result"] = "vanished"
		else:
			var shard := WearModule.shatter(board, inst, db, ground)
			if shard == null:
				row["result"] = "kept"
			else:
				row["into_uid"] = shard.uid
				row["into"] = String(shard.def.id)
				row["result"] = "board" if board.has_item(shard.uid) else "ground"
				if board.has_item(shard.uid):
					row["at"] = [shard.origin.x, shard.origin.y]
		rows.append(row)
		var nk := "%s@%d" % [ev, uid]
		if not (book["notices"] as Dictionary).has(nk):
			book["notices"][nk] = {"battle": ev, "uid": uid, "def": p["def"], "result": row["result"], "into": row["into"], "sent": false, "tries": 0}
	var honor := {}
	var wear := {}
	for p in pl["plan"]:
		if int(p["honor_add"]) > 0:
			honor[str(p["uid"])] = int(p["honor_add"])
		if int(p["charges_to"]) != int(p["charges_from"]):
			wear[str(p["uid"])] = [int(p["charges_from"]), int(p["charges_to"])]
	var receipt := {"honor": honor, "wear": wear, "broken": rows}
	book["done"][ev] = receipt
	applied.append(ev)
	book["busy"] = ""
	var sent := 0
	if send.is_valid():
		sent = int(notify(book, send)["sent"])
	return {"why": "", "event": ev, "receipt": receipt.duplicate(true), "sent": sent}


## 只发没发出的破损通知（按写入先后）；回调里再调本函数 = busy，不重发
static func notify(book: Dictionary, send: Callable) -> Dictionary:
	if bool(book.get("sending", false)):
		return {"why": X_BUSY, "sent": 0, "left": pending(book).size()}
	book["sending"] = true
	var sent := 0
	for nk in book["notices"]:
		var n: Dictionary = book["notices"][nk]
		if bool(n["sent"]):
			continue
		n["tries"] = int(n["tries"]) + 1
		var ok: Variant = send.call(n.duplicate(true))
		if ok is bool and bool(ok):
			n["sent"] = true
			sent += 1
	book["sending"] = false
	return {"why": "", "sent": sent, "left": pending(book).size()}


static func pending(book: Dictionary) -> Array:
	var out: Array = []
	for nk in book["notices"]:
		if not bool(book["notices"][nk]["sent"]):
			out.append(nk)
	return out

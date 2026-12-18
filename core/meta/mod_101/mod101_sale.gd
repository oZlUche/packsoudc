## MOD-101 仓库卖出共用确认（真实 MetaState 仓库 / 包架 / 余额与原卖价规则，不改 MetaState 与 GameFlow）。
## 单子 lines：[{kind: "item", uid}（仓库一件）| {kind: "bag", uid}（包架一只）| {kind: "batch", uids: [...]}（勾选几件）]。
## preview 只读：展开成本次交易的 UID 集，每件绑定 {来源容器、页、位置、朝向、定义、锁、原估价}，算出合计，给 ticket；不搬件。
## confirm 先按 ticket 的单子再展开一遍逐件比对（换件、挪位、改价、加锁都算过期），全过才逐件扣、一次入账；
## 中途扣件失败就把已扣的按原位放回，余额不动。同号同单重发 = 原回执，同号异单 = mismatch。
## 原可卖条件：仓库件 = 在、没锁、不是独一 / 券 / 委托物（MetaState.sell_item）；包架包 = 在、没锁（sell_bag）；
## 批量照原 sell_selected：锁着的、收藏的跳过并计数，其余按单件条件。
class_name Mod101Sale
extends RefCounted

const PREFIX := "mod101:"
const X_OFF := "off"
const X_EMPTY := "empty"
const X_DUP := "duplicate"            # 同一 UID 在单子里出现两次（单子内重复、整包与批量重叠）
const X_BAD_LINE := "bad_line"
const X_GONE := "gone"                # 不在该容器
const X_LOCKED := "locked"
const X_UNIQUE := "unique"
const X_TICKET := "ticket"
const X_COMMISSION := "commission"
const X_FAVORITE := "favorite"
const X_NOT_BAG := "not_bag"
const X_STALE := "stale"              # 预览后换件 / 挪位 / 改价 / 加锁
const X_REMOVE := "remove_failed"     # 扣件失败（已扣的放回）
const X_DONE := "done"
const X_MISMATCH := "mismatch"
const X_NO_RID := "no_request"

const BLOCKED := [
	{"at": "GameFlow.sell_item / sell_bag / sell_selected", "need": "each sells at once with no preview, ticket or request id; the host must call Mod101Sale.preview then confirm"},
	{"at": "Mod05CampHost.sell_item", "need": "asks camp.market; the ruling moves selling to camp.sell (market off still sells)"},
]


static func new_book() -> Dictionary:
	return {"v": 1, "sales": {}}


## 一件能不能卖（原条件）。batch = 批量入口（另跳过收藏）
static func why_not(meta: MetaState, inst: ItemInstance, batch: bool) -> String:
	if inst.is_locked_by_player():
		return X_LOCKED
	if batch and meta.is_favorite(inst.def.id):
		return X_FAVORITE
	if inst.def.is_unique():
		return X_UNIQUE
	if inst.def.is_ticket():
		return X_TICKET
	if inst.def.is_commission():
		return X_COMMISSION
	return ""


static func _row(meta: MetaState, inst: ItemInstance, src: String, ratio: float) -> Dictionary:
	var row := {"uid": inst.uid, "src": src, "def": String(inst.def.id), "price": MetaState.sell_price_of(inst, ratio), "locked": inst.is_locked_by_player()}
	if src == "warehouse":
		row["page"] = meta.warehouse.page_of(inst.uid)
		row["at"] = [inst.origin.x, inst.origin.y]
		row["rot"] = inst.rotation
		row["seq"] = inst.placed_seq
	else:
		row["index"] = meta.rack.index_of(inst.uid)
	return row


static func _stamp(row: Dictionary) -> String:
	return JSON.stringify([row["uid"], row["src"], row["def"], row["price"], row["locked"], row.get("page", -1), row.get("at", []), row.get("rot", 0), row.get("index", -1)])     # 置入序号不算（只是先后）


## 只读预览。返回 {ok, why, rows, skipped: [{uid, why}], total, ticket: {lines, stamps, total}}
static func preview(flow: GameFlow, cfg: Mod101Config, lines: Array) -> Dictionary:
	var meta := flow.meta
	var ratio := flow.sell_ratio()
	var out := {"ok": false, "why": "", "rows": [], "skipped": [], "total": 0, "ticket": {}}
	if not cfg.on(Mod101Keys.SELL):
		out["why"] = PREFIX + X_OFF + ":" + cfg.why_off(Mod101Keys.SELL)
		return out
	var seen := {}
	for line in lines:
		var kind := String((line as Dictionary).get("kind", "")) if line is Dictionary else ""
		var uids: Array = []
		match kind:
			"item", "bag":
				uids = [int(line.get("uid", 0))]
			"batch":
				uids = Array(line.get("uids", [])).map(func(u: Variant) -> int: return int(u))
			_:
				out["why"] = PREFIX + X_BAD_LINE
				return out
		for uid in uids:
			if seen.has(uid):
				out["why"] = PREFIX + X_DUP + ":%d" % uid
				return out
			seen[uid] = true
			var inst: ItemInstance = meta.rack.get_item(uid) if kind == "bag" else meta.warehouse.get_item(uid)
			if inst == null:
				if kind == "batch":     # 原 sell_selected：没有的那件跳过
					(out["skipped"] as Array).append({"uid": uid, "why": X_GONE})
					continue
				out["why"] = PREFIX + X_GONE + ":%d" % uid
				return out
			var why := ""
			if kind == "bag":
				why = X_LOCKED if inst.is_locked_by_player() else ""
			else:
				why = why_not(meta, inst, kind == "batch")
			if why != "":
				if kind == "batch":
					(out["skipped"] as Array).append({"uid": uid, "why": why})
					continue
				out["why"] = PREFIX + why + ":%d" % uid
				return out
			var row := _row(meta, inst, "rack" if kind == "bag" else "warehouse", ratio)
			(out["rows"] as Array).append(row)
			out["total"] = int(out["total"]) + int(row["price"])
	if (out["rows"] as Array).is_empty():
		out["why"] = PREFIX + X_EMPTY
		return out
	out["ok"] = true
	out["ticket"] = {"lines": lines.duplicate(true), "stamps": (out["rows"] as Array).map(func(r: Dictionary) -> String: return _stamp(r)), "total": out["total"]}
	return out


## 确认。[param ticket]：preview 给的；[param rid]：宿主给的请求号。opts：{fail_after: n}（测试：第 n 件之后扣件失败）
static func confirm(flow: GameFlow, cfg: Mod101Config, book: Dictionary, ticket: Dictionary, rid: String, opts: Dictionary = {}) -> Dictionary:
	var meta := flow.meta
	if rid == "":
		return {"why": PREFIX + X_NO_RID}
	if (book["sales"] as Dictionary).has(rid):
		var old: Dictionary = book["sales"][rid]
		var same := JSON.stringify(old["stamps"]) == JSON.stringify(ticket.get("stamps", [])) and int(old["total"]) == int(ticket.get("total", -1))
		return {"why": PREFIX + (X_DONE if same else X_MISMATCH), "receipt": old.duplicate(true)}
	var now := preview(flow, cfg, ticket.get("lines", []))
	if not bool(now["ok"]):
		return {"why": now["why"], "preview": now}
	var stamps: Array = (now["rows"] as Array).map(func(r: Dictionary) -> String: return _stamp(r))
	if JSON.stringify(stamps) != JSON.stringify(ticket.get("stamps", [])) or int(now["total"]) != int(ticket.get("total", -1)):
		return {"why": PREFIX + X_STALE, "preview": now}
	var seqs: Array = meta.warehouse.pages.map(func(pg: GridInventory) -> int: return pg.place_seq)     # 放回时把页的置入序号也还原
	var taken: Array = []     # [row, inst]
	var fail_after := int(opts.get("fail_after", -1))
	var failed := false
	for row in now["rows"]:
		if fail_after >= 0 and taken.size() >= fail_after:
			failed = true
			break
		var uid := int(row["uid"])
		var inst: ItemInstance = meta.rack.remove(uid) if String(row["src"]) == "rack" else meta.warehouse.remove(uid)
		if inst == null:
			failed = true
			break
		taken.append([row, inst])
	if failed:
		for i in range(taken.size() - 1, -1, -1):     # 倒序按原位放回
			var row: Dictionary = taken[i][0]
			var inst: ItemInstance = taken[i][1]
			if String(row["src"]) == "rack":
				meta.rack.insert(inst, int(row["index"]))
			else:
				meta.warehouse.place(inst, Vector2i(int(row["at"][0]), int(row["at"][1])), int(row["rot"]), int(row["page"]))
				inst.placed_seq = int(row["seq"])
		for i in seqs.size():
			meta.warehouse.pages[i].place_seq = int(seqs[i])
		return {"why": PREFIX + X_REMOVE, "put_back": taken.size()}
	var before := meta.funds
	meta.funds += int(now["total"])
	meta.changed.emit()
	flow.save_meta()
	var rec := {"stamps": stamps, "total": int(now["total"]), "uids": (now["rows"] as Array).map(func(r: Dictionary) -> int: return int(r["uid"])),
		"skipped": now["skipped"], "funds_before": before, "funds_after": meta.funds}
	book["sales"][rid] = rec
	return {"why": "", "receipt": rec.duplicate(true)}

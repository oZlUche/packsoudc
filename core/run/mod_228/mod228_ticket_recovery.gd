## MOD-228：旧档散落券移入券夹。对照 [code]MetaState._pocket_placed[/code]（读档时调）：原来见券就 remove、不看拿没拿出来就按摞数记进券夹，
## 拿不出来也照记（券夹多了、原件还在）；读档时只改内存，要等别的动作顺带写局外。
## 这里：
##   [method look] 只读，列出仓库各页和带回来的棋盘上摆着的券（位置、号、定义、摞数）和按种合计，给一份报价。
##   [method collect] 按报价重查，对不上就拒；逐件拿出来，按实例核（拿出来的就是这一件、容器里没了）才按摞数入账，拿不出来的原样留着、不记；
##   最后一件拿走后棋盘清空就收起棋盘（原规则）；写局外，写不成全部退回（原件回原页原坐标、券夹回原余额、棋盘回来）。
## 同一请求号成了只做一次。只归集旧档散落的券：不碰待领的首领奖励、不新增券种、不动券的用法。
class_name Mod228TicketRecovery
extends RefCounted

const WH := "warehouse"
const BOARD := "board"

const NO_META := "mod228:no_meta"
const NONE := "mod228:none"            # 没有散落的券
const STALE := "mod228:stale"
const WRITE_FAILED := "mod228:write_failed"

var meta: MetaState = null
## 局外档路径；空 = 只改内存（不写盘）
var path: String = ""
## 请求号 → 回执（只记成了的）
var done: Dictionary = {}


func _init(p_meta: MetaState, p_path: String = "") -> void:
	meta = p_meta
	path = p_path


## 只读：[code]{loose: [{where, page, uid, def, stack, origin, rot}], by_id: {id: 张数}, wallet: {id: 张数}, ver}[/code]
func look() -> Dictionary:
	var loose := _loose()
	var by_id := {}
	for row in loose:
		by_id[row["def"]] = int(by_id.get(row["def"], 0)) + int(row["stack"])
	var wallet := meta.tickets.duplicate() if meta != null else {}
	var ver := JSON.stringify([loose.map(func(r): return [r["where"], r["page"], r["uid"], r["def"], r["stack"], r["origin"], r["rot"]]), wallet,
		meta != null and meta.board != null]).md5_text().substr(0, 12)
	return {"loose": loose, "by_id": by_id, "wallet": wallet, "ver": ver}


func _boxes() -> Array:
	var out: Array = []
	if meta == null:
		return out
	if meta.warehouse != null:
		for i in meta.warehouse.page_count():
			out.append([WH, i, meta.warehouse.page(i)])
	if meta.board != null:
		out.append([BOARD, 0, meta.board])
	return out


func _loose() -> Array:
	var out: Array = []
	for b in _boxes():
		var g := b[2] as GridInventory
		var items: Array = g.items()
		items.sort_custom(func(x, y): return (x as ItemInstance).uid < (y as ItemInstance).uid)
		for v in items:
			var inst := v as ItemInstance
			if inst.def != null and inst.def.is_ticket():
				out.append({"where": b[0], "page": b[1], "uid": inst.uid, "def": String(inst.def.id), "stack": inst.stack_count(),
					"origin": [inst.origin.x, inst.origin.y], "rot": inst.rotation})
	return out


## 归集。[param ver] = look 给的报价。返回 [code]{ok, why, replayed, added: {id: 张数}, before, after, taken: {warehouse, board}, refused: [uid], board_cleared, saved}[/code]
func collect(ver: String, req: String = "") -> Dictionary:
	if req != "" and done.has(req):
		var again: Dictionary = (done[req] as Dictionary).duplicate(true)
		again["replayed"] = true
		return again
	if meta == null:
		return _no(NO_META)
	var now := look()
	if String(now["ver"]) != ver:
		return _no(STALE)
	if (now["loose"] as Array).is_empty():
		return _no(NONE)
	var before: Dictionary = meta.tickets.duplicate()
	var board_before := meta.board
	var homes: Array = []     # [GridInventory, inst, origin, rot]
	var added := {}
	var taken := {WH: 0, BOARD: 0}
	var refused: Array = []
	var boxes := _boxes()
	for b in boxes:
		(b[2] as GridInventory).begin_batch()
	for row in now["loose"]:
		var g: GridInventory = null
		for b in boxes:
			if b[0] == row["where"] and int(b[1]) == int(row["page"]):
				g = b[2]
		var inst := g.get_item(int(row["uid"]))
		var got := g.remove(int(row["uid"]))
		if got == null or got != inst or g.has_item(int(row["uid"])):
			refused.append(int(row["uid"]))
			continue
		homes.append([g, inst, inst.origin, inst.rotation])
		added[row["def"]] = int(added.get(row["def"], 0)) + int(row["stack"])
		taken[row["where"]] = int(taken[row["where"]]) + int(row["stack"])
	for id in added:
		meta.add_ticket(StringName(String(id)), int(added[id]))
	var cleared := meta.board != null and meta.board.item_count() == 0
	if cleared:
		meta.board = null
	var saved := false
	if path != "" and not added.is_empty():
		if MetaSave.write(meta, path) != OK:
			meta.board = board_before
			meta.tickets = before
			for h in homes:
				var g := h[0] as GridInventory
				var inst := h[1] as ItemInstance
				inst.container_id = g.id     # 原样放回，不算置入
				g.place(inst, h[2], int(h[3]))
			for b in boxes:
				(b[2] as GridInventory).end_batch()
			meta.changed.emit()
			return _no(WRITE_FAILED)
		saved = true
	for b in boxes:
		(b[2] as GridInventory).end_batch()
	var r := {"ok": true, "why": "", "replayed": false, "added": added, "before": before, "after": meta.tickets.duplicate(), "taken": taken,
		"refused": refused, "board_cleared": cleared, "saved": saved}
	if req != "":
		done[req] = r.duplicate(true)
	return r


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "replayed": false, "added": {}, "before": {}, "after": {}, "taken": {}, "refused": [], "board_cleared": false,
		"saved": false}

## MOD-130：切换按点暂存后的实物归属。地上的实物可能在三处：当前点的地上（RunState.storage）、
## 按点暂存模块存在某点的（NodeStorageModule.nodes）、停用期间离点遗留的（RunState.ground_kept.nodes）；另有背包。
## [method ledger] 按节点、实物 UID 只读列出每件在哪、落点（取到 0.001）、斜度（取到 0.01 弧度，存档会带微小舍入）与出现次数；[method conflicts] 找同一 UID 出现在两处的归属冲突。
## [method go] 包住一次 RunState.step_to：先查冲突（有就停这次交接，不删、不带走），再走，按本次离返（走过的点数）记收据：
## 离点时每件留到哪（暂存 / 遗留），到点时每件从哪回来、是否重播落地。离返全走原模块与原 _keep_ground / _arrived_again，本卡不搬物品。
class_name Mod130Custody
extends RefCounted

const X_OK := ""
const X_CONFLICT := "conflict"          # 同一 UID 在两处：先停本次交接
const X_BUSY := "busy"                  # 交接中又被叫走（回调重入）
const X_REFUSED := "refused"            # 原旅程拒绝这一步
const X_BAD := "bad"

const AT_GROUND := "ground"
const AT_STASH := "stash"
const AT_KEPT := "kept"
const AT_BAG := "bag"

var run: RunState = null
var save := ""
var book: Dictionary = {}
var _busy := false


static func fresh_book() -> Dictionary:
	return {"moves": {}, "refused": []}


func _init(p_run: RunState, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	save = p_save
	book = p_book.duplicate(true) if p_book.has("moves") else fresh_book()


func _module() -> NodeStorageModule:
	return run.modules.get(NodeStorageModule.ID, null) as NodeStorageModule if run != null else null


## 按点暂存现在收不收新东西（装了且没暂停）
func storing() -> bool:
	return NodeStorageModule.of(run) != null


static func _row(inst: ItemInstance, where: String, node: int, spot: Variant, tilt: float) -> Dictionary:
	var p := spot as Vector2 if spot is Vector2 else ItemStash.NO_SPOT
	return {"uid": inst.uid, "def": String(inst.def.id) if inst.def != null else "", "where": where, "node": node,
		"spot": [snappedf(p.x, 0.001), snappedf(p.y, 0.001)] if ItemStash.has_spot_value(p) else [], "tilt": snappedf(tilt, 0.01)}


static func _from_store(out: Array, store: NodeStorageModule, where: String) -> void:
	if store == null:
		return
	var keys := store.nodes.keys()
	keys.sort()
	for node in keys:
		var spots: Dictionary = store.spots.get(node, {})
		var tilts: Dictionary = store.tilts.get(node, {})
		for inst in store.nodes[node]:
			var uid := (inst as ItemInstance).uid
			out.append(_row(inst, where, int(node), spots.get(uid, ItemStash.NO_SPOT), float(tilts.get(uid, 0.0))))


## 只读：每件实物一行（UID、定义、在哪、哪个点、落点、斜度）
func ledger() -> Array:
	var out: Array = []
	if run == null:
		return out
	if run.storage != null:
		for inst in run.storage.items():
			var uid := (inst as ItemInstance).uid
			out.append(_row(inst, AT_GROUND, run.travel.current_id, run.storage.spot_of(uid), run.storage.tilt_of(uid)))
	_from_store(out, _module(), AT_STASH)
	_from_store(out, run.ground_kept, AT_KEPT)
	if run.board != null:
		for inst in run.board.items():
			out.append(_row(inst, AT_BAG, -1, null, 0.0))
	return out


## 某个点上的：地上（当前点）、暂存、遗留
func at(node: int) -> Array:
	return ledger().filter(func(r: Dictionary) -> bool: return int(r["node"]) == node)


## 每个 UID 出现几次
func counts() -> Dictionary:
	var out := {}
	for r in ledger():
		out[r["uid"]] = int(out.get(r["uid"], 0)) + 1
	return out


## 归属冲突：同一 UID 出现在不止一处（列出全部出处）
func conflicts() -> Array:
	var seen := {}
	for r in ledger():
		var uid: int = r["uid"]
		if not seen.has(uid):
			seen[uid] = []
		seen[uid].append("%s@%d" % [r["where"], r["node"]])
	var out: Array = []
	var uids := seen.keys()
	uids.sort()
	for uid in uids:
		if (seen[uid] as Array).size() > 1:
			out.append({"uid": uid, "at": seen[uid]})
	return out


## 走一步，同时核这次离返每件实物的去向。冲突先停（不走、不删、不带走）
func go(to_id: int) -> Dictionary:
	var out := {"ok": false, "why": X_BAD, "from": -1, "to": to_id, "left": [], "back": [], "conflicts": []}
	if run == null or run.travel == null:
		return out
	if _busy:
		out["why"] = X_BUSY
		book["refused"].append({"to": to_id, "why": X_BUSY})
		return out
	out["from"] = run.travel.current_id
	var bad := conflicts()
	if not bad.is_empty():
		out["why"] = X_CONFLICT
		out["conflicts"] = bad
		book["refused"].append({"to": to_id, "why": X_CONFLICT, "conflicts": bad})
		return out
	_busy = true
	var before := _index()
	var ground: Array = []
	for inst in run.storage.items():
		ground.append((inst as ItemInstance).uid)
	var moved := run.step_to(to_id)
	_busy = false
	if not moved:
		out["why"] = X_REFUSED
		return out
	var after := _index()
	for uid in ground:
		var a: Dictionary = after.get(uid, {})
		out["left"].append({"uid": uid, "where": a.get("where", "missing"), "node": a.get("node", -1)})
	for uid in after:
		var a: Dictionary = after[uid]
		var b: Dictionary = before.get(uid, {})
		if a["where"] == AT_GROUND and b.get("where", "") != AT_GROUND:
			out["back"].append({"uid": uid, "from": b.get("where", "new"), "node": b.get("node", -1), "replay_landing": bool(run.storage.landing_from.get(uid, true)),
				"spot": a["spot"], "tilt": a["tilt"], "same_spot": a["spot"] == b.get("spot", []) and a["tilt"] == b.get("tilt", 0.0)})
	out["conflicts"] = conflicts()
	out["ok"] = out["conflicts"].is_empty()
	out["why"] = X_OK if out["ok"] else X_CONFLICT
	book["moves"][str(run.travel.history.size())] = {"from": out["from"], "to": to_id, "storing": storing(), "left": out["left"], "back": out["back"]}
	return out


func _index() -> Dictionary:
	var out := {}
	for r in ledger():
		out[r["uid"]] = r
	return out

## MOD-128：侵蚀扩散与抵达结算分开核对。
## 推进（[method act_begin] / [method act_finish]）：按行动时钟累计认一次推进，记跨过几圈、下次行动点、预警、是否终局；同一累计再来一次 = 重复，不推进。
## 结算（[method settle_begin] / [method settle_finish]）：按本趟真实抵达记录认一次落点（走入 = 走过的点数 | 点；原地耗时 = 时钟累计 | 点）；
## 同一条再来一次 = 重放，不再扣、不再掷；结算中又被叫结算 = 重入，拒。走入 / 原地耗时的区别原样交给原 settle（entered 限制物品侵蚀）。
## 暂停：不推进、不结算；恢复时把暂停期间走过的行动点整体顺延到下次推进点（不补推暂停期间的圈）。
class_name Mod128Erosion
extends RefCounted

const F := preload("res://core/run/mod_128/mod128_field.gd")

const X_OK := ""
const X_OFF := "off"
const X_PAUSED := "paused"
const X_DUP := "dup"
const X_REENTRY := "reentry"

var run: RunState = null
var cfg: Mod06Config = null
var save := ""
var book: Dictionary = {}
var paused := false
var field: ErosionField = null
var _act: Dictionary = {}
var _set: Dictionary = {}
var _busy := false


static func fresh_book() -> Dictionary:
	return {"acts": {}, "settles": {}, "dups": 0, "replays": 0, "reentries": 0, "paused_actions": 0, "shifted": 0, "last_total": -1, "warnings": 0}


func _init(p_run: RunState, p_cfg: Mod06Config, p_save: String, p_book: Dictionary = {}) -> void:
	run = p_run
	cfg = p_cfg
	save = p_save
	book = fresh_book()
	if p_book.has("acts"):
		book.merge(p_book.duplicate(true), true)


func install() -> ErosionField:
	if cfg != null and not cfg.on(Mod06Keys.EROSION):
		return null
	field = F.adopt(run, self)
	if field != null:
		if not field.applied.is_connected(_on_applied):
			field.applied.connect(_on_applied)
		if int(book["last_total"]) < 0:
			book["last_total"] = run.travel.clock.total
	return field


func installed() -> bool:
	return field != null and run != null and run.travel != null and run.travel.erosion == field


func _clock() -> int:
	return run.travel.clock.total if run.travel.clock != null else 0


## 只读：侵蚀到第几圈、下次在第几个行动点、还差几个、预警过哪一圈、是否终局
func read() -> Dictionary:
	if not installed():
		return {"installed": false, "paused": paused}
	return {"installed": true, "paused": paused, "clock": _clock(), "bands": field.eroded_bands, "max_band": field.max_band,
		"next_at": field.next_at_action, "left": field.actions_left(), "warned_for": field.to_dict()["warned_for"], "total": field.is_total(),
		"rng": run.rng.index_of(ErosionField.STREAM), "shifted": int(book["shifted"]), "paused_actions": int(book["paused_actions"])}


## 这个点现在被侵蚀了几层（没被侵蚀 -1），走入 / 待着各会触发哪些效果（只看门槛，不掷概率）
func preview(node: MapNode) -> Dictionary:
	var out := {"eroded": false, "depth": -1, "entered": [], "stay": []}
	if not installed() or node == null or not field.is_eroded(node):
		return out
	out["eroded"] = true
	out["depth"] = field.depth_of(node)
	for entered in [true, false]:
		var ctx := ErosionContext.new()
		ctx.run = run
		ctx.node = node
		ctx.depth = out["depth"]
		ctx.total = field.is_total()
		ctx.entered = entered
		for e in field.mechanic.effects:
			var eff := e as ErosionEffect
			if eff != null and eff.applies(ctx) and (entered or not eff is ErodeItemLayer):
				out["entered" if entered else "stay"].append(String(eff.get_script().get_global_name()))
	return out


#region 推进
func act_begin(total: int) -> bool:
	if not installed():
		return false
	var last := int(book["last_total"])
	if paused:
		book["paused_actions"] = int(book["paused_actions"]) + maxi(0, total - last)
		book["last_total"] = total
		return false
	var k := str(total)
	if (book["acts"] as Dictionary).has(k):
		book["dups"] = int(book["dups"]) + 1
		return false
	var pend := int(book["paused_actions"]) - int(book["shifted"])
	if pend > 0:
		field.next_at_action += pend
		book["shifted"] = int(book["shifted"]) + pend
	_act = {"total": total, "from": field.eroded_bands, "next_before": field.next_at_action, "warned_before": field.to_dict()["warned_for"]}
	return true


func act_finish() -> void:
	if _act.is_empty():
		return
	var warned := int(field.to_dict()["warned_for"])
	var row := {"total": _act["total"], "from": _act["from"], "to": field.eroded_bands, "crossed": field.eroded_bands - int(_act["from"]),
		"next_at": field.next_at_action, "warned": warned if warned != int(_act["warned_before"]) else -1, "is_total": field.is_total()}
	if int(row["warned"]) >= 0:
		book["warnings"] = int(book["warnings"]) + 1
	book["acts"][str(_act["total"])] = row
	book["last_total"] = int(_act["total"])
	_act = {}
#endregion


#region 结算
func settle_key(node: MapNode, entered: bool) -> String:
	var id := node.id if node != null else -1
	if entered:
		return "in|%d|%d" % [run.travel.history.size(), id]     # 一次抵达一条：之后原地耗时多久，同一抵达再结算都是重放
	return "stay|%d|%d" % [_clock(), id]     # 原地耗时：每次时钟不同


func settle_begin(node: MapNode, entered: bool) -> bool:
	if not installed() or paused or node == null:
		return false
	if _busy:
		book["reentries"] = int(book["reentries"]) + 1
		return false
	var k := settle_key(node, entered)
	if (book["settles"] as Dictionary).has(k):
		book["replays"] = int(book["replays"]) + 1
		return false
	_busy = true
	_set = {"key": k, "node": node.id, "entered": entered, "eroded": field.is_eroded(node), "depth": field.depth_of(node),
		"vit": run.vitality.current if run.vitality != null else 0, "money": run.wallet.balance if run.wallet != null else 0,
		"items": _items(), "rng": run.rng.index_of(ErosionField.STREAM), "detail": {}}
	return true


func _items() -> Dictionary:
	var out := {}
	if run.board != null:
		for inst in run.board.items():
			out[inst.uid] = {"id": String(inst.def.id) if inst.def != null else "", "layers": ItemErosion.count(inst)}
	return out


func _on_applied(_node: MapNode, detail: Dictionary) -> void:
	if not _set.is_empty():
		_set["detail"] = detail


func settle_finish() -> void:
	_busy = false
	if _set.is_empty():
		return
	var now := _items()
	var hit := []
	var before: Dictionary = _set["items"]
	for uid in before:
		var a: Dictionary = now.get(uid, {})
		if a.is_empty():
			hit.append({"uid": uid, "id": before[uid]["id"], "from": before[uid]["layers"], "to": -1, "destroyed": true})
		elif int(a["layers"]) != int(before[uid]["layers"]):
			hit.append({"uid": uid, "id": a["id"], "from": before[uid]["layers"], "to": a["layers"], "destroyed": false})
	var row := {"node": _set["node"], "entered": _set["entered"], "eroded": _set["eroded"], "depth": _set["depth"],
		"vitality": int(_set["vit"]) - (run.vitality.current if run.vitality != null else 0),
		"money": int(_set["money"]) - (run.wallet.balance if run.wallet != null else 0),
		"items": hit, "rng": run.rng.index_of(ErosionField.STREAM) - int(_set["rng"]), "detail": _set["detail"]}
	book["settles"][_set["key"]] = row
	_set = {}
#endregion

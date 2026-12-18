## MOD-150：自然生长与离板重置的薄层（不改 [GrowthModule]、[GrowthProfile]、棋盘与军功）。
##
## 依据只取原模块用的那几样：时钟实际增量（[signal ActionClock.advanced] 的 delta）、uid、置入序号
## （[member ItemInstance.placed_seq]）与所在包（[method GridInventory.bag_of]）。
## - [method look]：每件会长的道具一行事实（阶、步数、军功、序号、所在包、为什么长或不长、锁），附一枚戳；
## - [method preview]：只读预演下一次走 n 步 —— 先按原 _sync 的规则判离板清零，再按原曲线长（一次最多升一阶、不结转）；
## - [method watch]：订真实时钟与棋盘通知，每次记前后差异一行（谁长了、升阶、清零、离开、回来、换位）；
## - [method go]：一次处理接口。一个请求只调一次宿主（原地耗时 / 走一步 / 包内换位 / 拖起放下 / 放到地上 / 从地上放回），
##   同号请求返回第一次的结果，戳对不上拒绝。
## 停着的（模块暂停、本趟走步生长关）不预演、不补长、不补清零；阶段效果关只影响编译视图，实例的阶与步数不动。
class_name Mod150Growth
extends RefCounted

const C := preload("res://core/run/mod_150/mod150_config.gd")

const OPS: Array[String] = ["wait", "walk", "move", "drag", "drop", "place"]

const WHY_GROWS := "grows"
const WHY_FULL := "full"
const WHY_NO_BAG := "no_bag"
const WHY_DORMANT := "dormant"
const WHY_HONOR := "honor"
const WHY_HAND := "hand"
const WHY_AWAY := "away"

var run: RunState = null
## 每次通知一行：{n, kind: clock|board, delta, total, changes: [{uid, tags, before, after}]}
var rows: Array = []
var _last: Dictionary = {}     # uid -> fact
var _insts: Dictionary = {}    # uid -> ItemInstance（离开棋盘后还找得到它）
var _total: int = 0
var _done: Dictionary = {}     # 请求号 -> 第一次的结果
var _busy := false


#region 读
static func _module(r: RunState) -> GrowthModule:
	if r == null:
		return null
	return r.modules.get(GrowthModule.ID, null) as GrowthModule     # 暂停时 run.module() 给 null，这里只读它的追踪表


static func _total_of(r: RunState) -> int:
	return r.travel.clock.total if r != null and r.travel != null and r.travel.clock != null else 0


## 一件会长道具的事实（不改任何东西）
static func fact(r: RunState, inst: ItemInstance) -> Dictionary:
	var board := r.board if r != null else null
	var on := board != null and board.has_item(inst.uid)
	var bag := board.bag_of(inst.uid) if on else GridInventory.EMPTY_UID
	var out := {
		"uid": inst.uid,
		"id": String(inst.def.id) if inst.def != null else "",
		"seq": inst.placed_seq,
		"holder": inst.container_id,
		"on_board": on,
		"bag": bag,
		"stage": GrowthProfile.stage_of(inst),
		"ticks": GrowthProfile.ticks_of(inst),
		"honor": GrowthProfile.honor_of(inst),
		"fuel": inst.def.growth.fuel if inst.def != null and inst.def.growth != null else "",
		"locked": on and board.is_locked(inst.uid),
		"bag_locked": on and bag != GridInventory.EMPTY_UID and board.bag_locked(bag),
	}
	out["why"] = _why(r, inst, out)
	return out


static func _why(r: RunState, inst: ItemInstance, f: Dictionary) -> String:
	if not bool(f["on_board"]):
		return WHY_HAND if inst.container_id == 0 else WHY_AWAY
	if inst.def.growth.runs_on_honor():
		return WHY_HONOR
	var off := C.why_off(r)
	if off != "":
		return off
	if FaithState.dormant_uids(r.board).has(inst.uid):
		return WHY_DORMANT
	if int(f["bag"]) == GridInventory.EMPTY_UID:
		return WHY_NO_BAG
	if GrowthProfile.next_stage(inst) == null:
		return WHY_FULL
	return WHY_GROWS


## 棋盘上带生长的道具（uid 升序）
static func on_board(r: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if r == null or r.board == null:
		return out
	for raw in r.board.items():
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and inst.def.growth != null:
			out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 现在的样子：{total, cfg, rows, stamp}
static func look(r: RunState) -> Dictionary:
	var facts: Array = []
	for inst in on_board(r):
		facts.append(fact(r, inst))
	var total := _total_of(r)
	var cfg := C.of(r)
	return {"total": total, "cfg": cfg, "rows": facts, "stamp": _stamp(total, cfg, facts)}


static func _stamp(total: int, cfg: Dictionary, facts: Array) -> String:
	var parts: Array = [total, cfg["steps"], cfg["effects"]]
	for f in facts:
		parts.append([f["uid"], f["seq"], f["bag"], f["stage"], f["ticks"], f["honor"]])
	return "%08x" % (hash(str(parts)) & 0xffffffff)


## 只读预演：下一次时钟走 [param delta] 步会怎样。先离板清零（按原模块追踪表），再按原曲线长。
## 返回 {why, resets: [uid], rows: [{uid, before, reset, after, up, bonus}]}；停着的 why 非空、rows 空
static func preview(r: RunState, delta: int) -> Dictionary:
	var off := C.why_off(r)
	var mod := _module(r)
	if off != "" or mod == null:
		return {"why": off if off != "" else "no_module", "resets": [], "rows": []}
	if delta <= 0:
		return {"why": "no_delta", "resets": [], "rows": []}
	var resets: Array = []
	for uid in mod._seen.keys():
		var inst: ItemInstance = r.board.get_item(uid) if r.board.has_item(uid) else mod._insts.get(uid, null)
		if inst == null:
			continue
		var gone := not r.board.has_item(uid)
		if gone and inst.container_id == 0:
			continue     # 拿在手上：还没离开
		if gone or int(mod._seen[uid]) != inst.placed_seq:
			if inst.def != null and inst.def.growth != null and inst.def.growth.reset_on_leave and _has_growth(inst):
				resets.append(int(uid))
	resets.sort()
	var out: Array = []
	for inst in mod.growing():
		var cut := resets.has(inst.uid)
		var s0 := 0 if cut else GrowthProfile.stage_of(inst)
		var t0 := 0 if cut else GrowthProfile.ticks_of(inst)
		var row := {"uid": inst.uid, "before": {"stage": GrowthProfile.stage_of(inst), "ticks": GrowthProfile.ticks_of(inst)},
			"reset": cut, "up": false, "bonus": []}
		var stages := inst.def.growth.stages
		var eff := delta * NatureCyclePerk.seed_speed(r, inst)
		if s0 >= stages.size():
			row["after"] = {"stage": s0, "ticks": t0}
		elif t0 + eff < stages[s0].after:
			row["after"] = {"stage": s0, "ticks": t0 + eff}
		else:
			row["after"] = {"stage": s0 + 1, "ticks": 0}
			row["up"] = true
			row["bonus"] = GrowthProfile.pick_bonuses(stages[s0], r.run_seed, inst.uid, s0 + 1)
		out.append(row)
	return {"why": "", "resets": resets, "rows": out}


static func _has_growth(inst: ItemInstance) -> bool:
	for k in [GrowthProfile.TICKS_KEY, GrowthProfile.STAGE_KEY, GrowthProfile.BONUS_KEY, GrowthProfile.HONOR_KEY]:
		if inst.state.has(k):
			return true
	return false
#endregion


#region 记
func watch(r: RunState) -> void:
	run = r
	if run == null or run.board == null:
		return
	_seed()
	if not run.board.changed.is_connected(_on_board):
		run.board.changed.connect(_on_board)
	if run.travel != null and run.travel.clock != null and not run.travel.clock.advanced.is_connected(_on_clock):
		run.travel.clock.advanced.connect(_on_clock)


func unwatch() -> void:
	if run == null:
		return
	if run.board != null and run.board.changed.is_connected(_on_board):
		run.board.changed.disconnect(_on_board)
	if run.travel != null and run.travel.clock != null and run.travel.clock.advanced.is_connected(_on_clock):
		run.travel.clock.advanced.disconnect(_on_clock)


func _seed() -> void:
	_last.clear()
	for inst in on_board(run):
		_last[inst.uid] = fact(run, inst)
		_insts[inst.uid] = inst
	_total = _total_of(run)


func _on_board() -> void:
	_take()


func _on_clock(_t: int, _d: int) -> void:
	_take()


## 和上一次比：记一行前后差异（没变化不记）
func _take() -> void:
	if run == null:
		return
	var cur: Dictionary = {}
	for inst in on_board(run):
		cur[inst.uid] = fact(run, inst)
		_insts[inst.uid] = inst
	for uid in _last:
		if not cur.has(uid) and _insts.has(uid):
			var inst: ItemInstance = _insts[uid]
			if inst.def != null and inst.def.growth != null:
				cur[uid] = fact(run, inst)
	var uids: Array = cur.keys()
	uids.sort()
	var changes: Array = []
	for uid in uids:
		var a: Dictionary = _last.get(uid, {})
		var b: Dictionary = cur[uid]
		var tags := _tags(a, b)
		if not tags.is_empty():
			changes.append({"uid": uid, "tags": tags, "before": _brief(a), "after": _brief(b)})
	var total := _total_of(run)
	var delta := total - _total
	if changes.is_empty() and delta == 0:
		return
	rows.append({"n": rows.size() + 1, "kind": "clock" if delta != 0 else "board", "delta": delta, "total": total,
		"changes": changes})
	_total = total
	_last = cur     # 离开棋盘的也留着：放回时记 back（不是 placed）


static func _brief(f: Dictionary) -> Dictionary:
	if f.is_empty():
		return {}
	return {"stage": f["stage"], "ticks": f["ticks"], "honor": f["honor"], "seq": f["seq"], "bag": f["bag"],
		"on_board": f["on_board"], "why": f["why"]}


static func _tags(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	if a.is_empty():
		if bool(b["on_board"]):
			out.append("placed")
		return out
	var was := bool(a["on_board"])
	var now := bool(b["on_board"])
	if was and not now:
		out.append("hand" if String(b["why"]) == WHY_HAND else "left")
	elif not was and now:
		out.append("back")
	if now and was and int(a["seq"]) != int(b["seq"]):
		out.append("reseq")
	if now and was and int(a["bag"]) != int(b["bag"]):
		out.append("bag")
	var sa := int(a["stage"])
	var sb := int(b["stage"])
	var ta := int(a["ticks"])
	var tb := int(b["ticks"])
	if sb == 0 and tb == 0 and int(b["honor"]) == 0 and (sa > 0 or ta > 0 or int(a["honor"]) > 0):
		out.append("reset")
	elif sb > sa:
		out.append("up")
	elif sb == sa and tb > ta:
		out.append("grow")
	if int(b["honor"]) > int(a["honor"]):
		out.append("honor")
	return out
#endregion


#region 一次处理
## [param req]：{id, op, stamp, n（wait）, to（walk 的点）, uid, at, rot}。一个请求只调一次宿主
func go(req: Dictionary) -> Dictionary:
	var rid := String(req.get("id", ""))
	if rid == "":
		return {"ok": false, "why": "no_id"}
	if _done.has(rid):
		var again: Dictionary = (_done[rid] as Dictionary).duplicate(true)
		again["reused"] = true
		return again
	if _busy:
		return {"ok": false, "why": "busy"}
	var op := String(req.get("op", ""))
	if not OPS.has(op):
		return _finish(rid, {"ok": false, "why": "bad_op"})
	var before := look(run)
	if String(req.get("stamp", "")) != String(before["stamp"]):
		return _finish(rid, {"ok": false, "why": "stale", "stamp": before["stamp"]})
	_busy = true
	var from := rows.size()
	var ok := _call(op, req)
	_busy = false
	var after := look(run)
	return _finish(rid, {"ok": ok, "why": "" if ok else "refused", "op": op, "before": before, "after": after,
		"rows": rows.slice(from)})


func _finish(rid: String, res: Dictionary) -> Dictionary:
	res["reused"] = false
	_done[rid] = res.duplicate(true)
	return res


func _call(op: String, req: Dictionary) -> bool:
	var board := run.board
	var uid := int(req.get("uid", 0))
	var at: Vector2i = req.get("at", Vector2i.ZERO)
	var rot := int(req.get("rot", 0))
	match op:
		"wait":
			var n := int(req.get("n", 0))
			if n <= 0:
				return false
			run.travel.clock.spend(n, &"wait")
			return true
		"walk":
			return run.step_to(int(req.get("to", -1)))
		"move":
			return board.has_item(uid) and InventoryService.move(board, uid, board, at, rot)
		"drag":
			return _drag(uid, at, rot)
		"drop":
			return board.has_item(uid) and InventoryService.transfer_auto(board, uid, run.storage)
		"place":
			return run.storage != null and run.storage.get_item(uid) != null and InventoryService.transfer_auto(run.storage, uid, board)
	return false


## 拖起、拿在手上、放下（同一块棋盘：放下前把容器号设回本棋盘，不算重新置入；放不下原样放回）
func _drag(uid: int, at: Vector2i, rot: int) -> bool:
	var board := run.board
	if not board.has_item(uid) or board.is_locked(uid):
		return false
	var inst := board.remove(uid)
	if inst == null:
		return false
	var home := inst.origin
	var home_rot := inst.rotation
	inst.container_id = board.id
	if board.place(inst, at, rot):
		return true
	inst.container_id = board.id
	board.place(inst, home, home_rot)
	return false
#endregion

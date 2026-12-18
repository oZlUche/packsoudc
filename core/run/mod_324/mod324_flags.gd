## MOD-324：事件旗标（SetFlag 写、HasFlag 判）跨局传递与条件重查。
## 逐条照 SetFlag.apply 推演一个选项写完的实际值（覆盖、增减、清除，同一选项多次写按顺序叠），
## 再照 HasFlag.check 重查下一事件各选项过不过；提交走真流程（GameFlow.choose_event），之后从局外存档文件读回核实：
## 写盘失败时如实报「没存上」，不虚报持久化。同一请求号再交照回执，不再写第二次（重看不重复累加）。
## 只看三处：局内这一选（选项与后果）、局外内存（MetaState.flags）、原存档持有方落盘（meta_path）；不写真实档，不碰教程奖励与解锁策略。
class_name Mod324Flags
extends RefCounted

const KEY := &"event.meta_flags"

## 每条写的情形
const OP_SET := &"set"
const OP_ADD := &"add"
const OP_CLEAR := &"clear"
const SKIP_EMPTY := &"skip_empty_key"
const SKIP_NO_META := &"skip_no_meta"
const OTHER := &"other"     # 不是旗标的后果

var flow: GameFlow = null
var receipts: Dictionary = {}


static func make(p_flow: GameFlow) -> Mod324Flags:
	var m := Mod324Flags.new()
	m.flow = p_flow
	return m


## 照 MetaState.flag：没立过 = 0
static func value_of(flags: Dictionary, id: StringName) -> int:
	return int(flags.get(String(id), 0))


## 照 MetaState.set_flag：0 = 拔掉；空键不写
static func _put(flags: Dictionary, id: StringName, v: int) -> void:
	if id == &"":
		return
	if v == 0:
		flags.erase(String(id))
	else:
		flags[String(id)] = v


## 推演一串后果（照 SetFlag.apply 的顺序与分支）。[param flags] 不动。返回 {flags, rows}
static func plan(outcomes: Array, flags: Dictionary, with_meta: bool = true) -> Dictionary:
	var f := flags.duplicate(true)
	var rows: Array = []
	for at in outcomes.size():
		var o = outcomes[at]
		if not (o is SetFlag):
			rows.append({"at": at, "op": OTHER, "flag": &"", "value": 0, "before": -1, "after": -1})
			continue
		var s := o as SetFlag
		var row := {"at": at, "flag": s.flag, "value": s.value, "before": value_of(f, s.flag), "after": value_of(f, s.flag)}
		if not with_meta:
			row["op"] = SKIP_NO_META
		elif s.flag == &"":
			row["op"] = SKIP_EMPTY
		elif s.clear:
			row["op"] = OP_CLEAR
			_put(f, s.flag, 0)
		elif s.add:
			row["op"] = OP_ADD
			_put(f, s.flag, value_of(f, s.flag) + s.value)
		else:
			row["op"] = OP_SET
			_put(f, s.flag, s.value)
		row["after"] = value_of(f, s.flag)
		rows.append(row)
	return {"flags": f, "rows": rows}


## 照 HasFlag.check 在 [param flags] 上判一条（没有局外 = 当作没立过）
static func flag_ok(c: HasFlag, flags: Dictionary, with_meta: bool = true) -> bool:
	var v := value_of(flags, c.flag) if with_meta else 0
	return v < c.min_value if c.absent else v >= c.min_value


## 事件各选项的旗标条件重查：{at, flag_conds, flag_ok, other_conds}；other_conds 是别的条件条数（本卡不判）
static func options_view(def: EventDef, flags: Dictionary, with_meta: bool = true) -> Array:
	var out: Array = []
	if def == null:
		return out
	for at in def.options.size():
		var opt := def.options[at] as EventOption
		var conds: Array = []
		var ok := true
		var other := 0
		for c in opt.requires:
			if c is HasFlag:
				var h := c as HasFlag
				var pass_ := flag_ok(h, flags, with_meta)
				conds.append({"flag": h.flag, "min": h.min_value, "absent": h.absent, "value": value_of(flags, h.flag) if with_meta else 0, "ok": pass_})
				ok = ok and pass_
			elif c != null:
				other += 1
		out.append({"at": at, "flag_conds": conds, "flag_ok": ok, "other_conds": other})
	return out


## 局外存档文件里的旗标（读不到 = null）
func disk_flags() -> Variant:
	if flow == null or not MetaSave.exists(flow.meta_path):
		return null
	var m := MetaSave.read(flow.items, flow.meta_path, flow.meta_rules)
	if m == null:
		return null
	return m.flags.duplicate(true)


## 选第 i 个选项（真流程），核实内存与落盘。返回
## {ok, code, before, planned, after, matches_plan, disk, persisted, next, replayed}
func choose(i: int, req: String = "") -> Dictionary:
	if req != "" and receipts.has(req):
		var r: Dictionary = (receipts[req] as Dictionary).duplicate(true)
		r["replayed"] = true
		return r
	var res := {"ok": false, "code": &"", "before": {}, "planned": {}, "after": {}, "matches_plan": false, "disk": null,
		"persisted": false, "next": [], "replayed": false}
	if flow == null or flow.run == null or flow.meta == null:
		res["code"] = &"no_flow"
		return res
	var def := flow.run.events.pending_event()
	if def == null or i < 0 or i >= def.options.size():
		res["code"] = &"no_event"
		return res
	var before: Dictionary = flow.meta.flags.duplicate(true)
	var p := plan((def.options[i] as EventOption).outcomes, before)
	res["before"] = before
	res["planned"] = p["flags"]
	if not flow.choose_event(i):
		res["code"] = &"refused"     # 条件没过（禁选）：原流程什么都不写
		res["after"] = flow.meta.flags.duplicate(true)
		res["disk"] = disk_flags()
		return res
	res["ok"] = true
	res["after"] = flow.meta.flags.duplicate(true)
	res["matches_plan"] = JSON.stringify(res["after"]) == JSON.stringify(res["planned"])
	res["disk"] = disk_flags()
	res["persisted"] = res["disk"] != null and JSON.stringify(res["disk"]) == JSON.stringify(res["after"])
	res["code"] = &"" if bool(res["persisted"]) else &"not_persisted"
	res["next"] = options_view(def, res["after"])
	if req != "":
		receipts[req] = res.duplicate(true)
	return res

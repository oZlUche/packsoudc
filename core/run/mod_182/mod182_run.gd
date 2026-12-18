## MOD-182 候选接线：开局按凭据复核后出发一次，核对这一局带进去的局外增益 = 本层列表、编译属性与实际效果一致；
## 这一局的列表是开局快照（RunState.meta_buffs 随局内档走），续玩沿用快照，之后改开关、改科技不回头改这一局。
class_name Mod182Run
extends RefCounted

const HOST_POINTS := {
	"begin": "GameFlow.begin: RunState.start(..., Mod182Sources.ids(meta, buff_defs, cfg), ...) instead of meta_buffs()",
	"preview": "setup / tech pages buff list: Mod182Sources.look(flow, cfg) rows + notices (notice switch only hides notices)",
	"config": "module settings: buffs.selected / buffs.tech / buffs.notice (default on; non-bool stops only that item)",
	"resume": "GameFlow.continue_run: keep RunState.meta_buffs from the run save (no re-derive from current meta)",
}

const WHY_START_FAILED := "mod182:start_failed"
const WHY_CHECK := "mod182:check"
const WHY_NOT_WIRED := "mod182:not_wired"

var flow: GameFlow = null
var cfg: Mod182Config = null
var book: Dictionary = {}     # run_id → 开局快照


static func attach(p_flow: GameFlow, raw_cfg: Variant = null) -> Mod182Run:
	var m := Mod182Run.new()
	m.flow = p_flow
	m.cfg = Mod182Config.from(raw_cfg)
	if p_flow is Mod182Flow:
		(p_flow as Mod182Flow).mod182_cfg = m.cfg
	return m


func look() -> Dictionary:
	return Mod182Sources.look(flow, cfg)


## 出发：凭据复核（切档、来源列表或开关变了 = stale，不出发）→ go 一次（原 begin / begin_direct）→ 核对
func start(ticket: Dictionary, go: Callable) -> Dictionary:
	if flow == null or flow.meta == null:
		return {"ok": false, "why": Mod182Sources.WHY_NO_FLOW, "calls": 0}
	if not (flow is Mod182Flow):
		return {"ok": false, "why": WHY_NOT_WIRED, "calls": 0}
	if Mod182Sources.stamp(flow, cfg) != String(ticket.get("stamp", "")):
		return {"ok": false, "why": Mod182Sources.WHY_STALE, "calls": 0}
	var meta_before := JSON.stringify([flow.meta.active_buffs, flow.meta.tech_buffs, flow.meta.tech_levels])
	var state: RunState = go.call()
	var meta_after := JSON.stringify([flow.meta.active_buffs, flow.meta.tech_buffs, flow.meta.tech_levels])
	var bad: Array = []
	if meta_after != meta_before:
		bad.append({"field": "meta_sources"})
	if state == null:
		return {"ok": false, "why": WHY_START_FAILED, "calls": 1, "bad": bad}
	var want: Array = ticket.get("ids", [])
	var got := state.meta_buff_ids()
	if JSON.stringify(got) != JSON.stringify(want):
		bad.append({"field": "ids", "want": want, "got": got})
	var comp := Mod182Sources.compiled(want, flow.buff_defs)
	var ctx := Mod182Sources.fields_of(state.buff_context())
	for f in comp:     # 角色、难度也进 buff_context：只核本层字段不少于编译值
		if typeof(comp[f]) in [TYPE_INT, TYPE_FLOAT] and float(ctx[f]) < float(comp[f]) - 0.0001 and float(comp[f]) > 0.0:
			bad.append({"field": f, "want": comp[f], "got": ctx[f]})
	var row := {"run_id": state.run_id, "ids": got, "compiled": comp, "vitality_max": state.vitality.maximum if state.vitality != null else 0,
		"config": cfg.to_dict()}
	book[String(state.run_id)] = row
	if not bad.is_empty():
		return {"ok": false, "why": WHY_CHECK, "calls": 1, "bad": bad, "state": state}
	return {"ok": true, "why": "", "calls": 1, "state": state, "ids": got, "compiled": comp}


## 续玩后：这一局的列表应是开局快照
func resume_check(state: RunState) -> Dictionary:
	if state == null:
		return {"ok": false, "why": Mod182Sources.WHY_NO_FLOW}
	var row: Dictionary = book.get(String(state.run_id), {})
	if row.is_empty():
		return {"ok": false, "why": "mod182:no_snapshot"}
	var same := JSON.stringify(state.meta_buff_ids()) == JSON.stringify(row["ids"])
	return {"ok": same, "why": "" if same else WHY_CHECK, "ids": state.meta_buff_ids(), "snapshot": row["ids"]}


func to_dict() -> Dictionary:
	return {"v": 1, "book": book.duplicate(true)}


static func from_dict(p_flow: GameFlow, raw_cfg: Variant, d: Variant) -> Mod182Run:
	var m := attach(p_flow, raw_cfg)
	if d is Dictionary and (d as Dictionary).get("book", null) is Dictionary:
		for k in d["book"]:
			if d["book"][k] is Dictionary:
				m.book[String(k)] = d["book"][k]
	return m

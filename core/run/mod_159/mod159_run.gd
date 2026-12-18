## MOD-159 候选接线：设置面板经本层切模块 —— 先只读看（显示与提交用同一查询），提交时重查凭据，调原入口一次，
## 同一请求号只回放。宿主正式接线由一线做，接线点见 [constant HOST_POINTS]。无新增玩家操作。
class_name Mod159Run
extends RefCounted

const BOOK_MAX := 32

const HOST_POINTS := {
	"look": "ModuleSettingsPanel.refresh / tooltip: Mod159Switch.look(flow, mid, want) (setting, run status, predicted state)",
	"apply": "ModuleSettingsPanel._toggle: Mod159Run.apply(rid, mid, want, ticket) instead of GameFlow.set_module_enabled; show state (live / pending / save_only / write_failed) as returned, never 'active' for pending",
	"frozen": "items.* / progress.* / assist.* etc. are frozen at run start (MOD-10 snapshot); the panel does not offer them mid-run",
}

var flow: GameFlow = null
var book: Dictionary = {}
var order: Array = []


static func attach(p_flow: GameFlow) -> Mod159Run:
	var m := Mod159Run.new()
	m.flow = p_flow
	return m


func look(mid: StringName, want: bool) -> Dictionary:
	return Mod159Switch.look(flow, mid, want)


func apply(rid: String, mid: StringName, want: bool, ticket: Dictionary) -> Dictionary:
	if rid == "":
		return {"ok": false, "state": Mod159Switch.ST_REFUSE, "why": Mod159Switch.WHY_BAD}
	if book.has(rid):
		var rec: Dictionary = (book[rid] as Dictionary).duplicate(true)
		rec["replay"] = true
		return rec
	var res := Mod159Switch.apply(flow, mid, want, ticket)
	if String(res.get("why", "")) != Mod159Switch.WHY_STALE and String(res.get("why", "")) != Mod159Switch.WHY_BAD:
		book[rid] = res.duplicate(true)
		order.append(rid)
		while order.size() > BOOK_MAX:
			book.erase(order.pop_front())
	return res

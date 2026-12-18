## MOD-235 宿主接点与账本。账本按战斗编号记一次（同编号再记 = 原样返回，不重算、不重复出手）；只存开关与账本行。
class_name Mod235Run
extends RefCounted

const KEY := "mod235"

const HOST_POINTS := [
	{"at": "core/battle/compiler.gd resolve_calls（左邻配对、停自主）", "use": "只读：Mod235Chain.plan(board, spec)"},
	{"at": "core/battle/rule_engine.gd call_linked（BattleContext.calls）", "use": "只读：战后 Mod235Chain.ledger(ctx)"},
	{"at": "战后结算 / 回放（BattleSim.run_context 之后）", "use": "Mod235Run.record(battle_id, ctx)；读回只取账，不重跑战斗"},
	{"at": "save / load", "use": "Mod235Run.save / restore（开关 + 账本）"},
]

var cfg: Mod235Config = Mod235Config.from({})
var book: Dictionary = {}     # battle_id → ledger


## 记一场的账。关来源查询 = 不记（返回空表）；同编号已记 = 原样返回
func record(battle_id: String, ctx: BattleContext) -> Dictionary:
	if cfg.why() != "":
		return {}
	if book.has(battle_id):
		return book[battle_id]
	var led := Mod235Chain.ledger(ctx)
	book[battle_id] = led
	return led


func save() -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict(), "book": book.duplicate(true)}}


static func restore(d: Dictionary) -> Mod235Run:
	var r := Mod235Run.new()
	var m: Variant = d.get(KEY)
	if not (m is Dictionary):
		return r
	if (m as Dictionary).get("cfg") is Dictionary:
		r.cfg = Mod235Config.from(m["cfg"])
	if (m as Dictionary).get("book") is Dictionary:
		r.book = (m["book"] as Dictionary).duplicate(true)
	return r

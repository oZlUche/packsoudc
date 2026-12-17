## MOD-12：遭遇行动的逐项开关层（替宿主调用本版既有服务，不改宿主）。
##
## 关逃跑：固定战点照旧「退回」，不留人、不再入；有资格时偷取照常。关偷取：不锁、不掷、不扣共享次数，打赢给完整的原战利品。
## 缺共享次数（没有随机应变）：只停要扣次数的行动（偷取、偷后脱身），白逃、普通逃跑照常。
## 已经结过的请求号（含旧档里待结的偷取）不受开关影响：按原凭据回原结果，只扣过的那一次。
## 关四秒预览：不建估算、不返回任何敌方信息；真实行动与战斗不读它。
class_name Mod12Gate
extends RefCounted

const X_OFF := "off"
const X_NO_POOL := "no_pool"
const X_NOT_SHOWN := "not_shown"


#region escape
static func escape_view(run: RunState, cfg: Mod12Config) -> Dictionary:
	var out := P07EncounterActions.escape_view(run)
	if not cfg.on(Mod12Keys.ESCAPE):
		return {"shown": false, "act": "", "pct": 0, "why": X_OFF, "req": "", "enc": 0, "ver": 0, "sure": false, "cost": 0,
			"block": X_OFF}
	if bool(out.get("shown", false)) and Mod12Facts.needs_pool(String(out["act"])) and not P07EncounterActions.has_pool(run):
		out["block"] = X_NO_POOL
		if String(out["why"]) == "":
			out["why"] = X_NO_POOL
	return out


static func escape(run: RunState, cfg: Mod12Config, view: Dictionary) -> Dictionary:
	var req := String(view.get("req", ""))
	if Mod12Facts.settled(run, req):
		return P07EncounterActions.escape(run, view)     # 结过的：回原结果
	var refuse := {"ok": false, "why": X_OFF, "act": String(view.get("act", "")), "outcome": "", "pct": int(view.get("pct", 0)),
		"roll": -1, "replay": false}
	if not cfg.on(Mod12Keys.ESCAPE):
		return refuse
	if Mod12Facts.needs_pool(String(view.get("act", ""))) and not P07EncounterActions.has_pool(run):
		refuse["why"] = X_NO_POOL
		return refuse
	return P07EncounterActions.escape(run, view)


static func rechallenge(run: RunState, cfg: Mod12Config) -> String:
	if not cfg.on(Mod12Keys.ESCAPE):
		return X_OFF
	return P07EncounterActions.rechallenge(run)
#endregion


#region theft
static func steal_view(run: RunState, cfg: Mod12Config) -> Dictionary:
	if not cfg.on(Mod12Keys.THEFT):
		return {"shown": false, "why": X_OFF, "req": "", "enc": 0, "ver": 0, "hand": 1, "known_empty": false, "pct": 0,
			"block": X_OFF}
	var out := P07TheftSettlement.view(run)
	if bool(out.get("shown", false)) and not P07EncounterActions.has_pool(run):
		out["block"] = X_NO_POOL
		if String(out["why"]) == "":
			out["why"] = X_NO_POOL
	return out


static func steal(run: RunState, cfg: Mod12Config, v: Dictionary) -> Dictionary:
	if Mod12Facts.settled(run, String(v.get("req", ""))):
		return P07TheftSettlement.steal(run, v)     # 待结 / 结过的偷取：按原凭据，不再扣
	if not cfg.on(Mod12Keys.THEFT):
		return {"ok": false, "why": X_OFF}
	if not P07EncounterActions.has_pool(run):
		return {"ok": false, "why": X_NO_POOL}
	return P07TheftSettlement.steal(run, v)


## 已付的候选总能拿完（开关只挡新的偷取）
static func pick(run: RunState, _cfg: Mod12Config, key: String) -> ItemInstance:
	return P07TheftSettlement.pick(run, key)


## 打赢交出的尸体：关偷取且没锁过 = 原样（完整的原战利品）；锁过（旧档里偷过）= 按本版规则去掉偷走的
static func won_corpse(run: RunState, cfg: Mod12Config, node: MapNode, corpse: GridInventory) -> GridInventory:
	if not cfg.on(Mod12Keys.THEFT) and P07TheftSettlement.snapshot(run, node).is_empty():
		return corpse
	return P07TheftSettlement.won_corpse(run, node, corpse)
#endregion


#region four seconds
## {shown, why, est}。关 = 只有 shown / why，不建估算、不读敌人；本版资格不给（非安德烈乌斯、非固定战、未知敌）= not_shown
static func four_second(run: RunState, cfg: Mod12Config, node: MapNode, opts: Dictionary = {}) -> Dictionary:
	if not cfg.on(Mod12Keys.FOUR_SECOND):
		return {"shown": false, "why": X_OFF}
	if not P07FourSecond.shown(run, node):
		return {"shown": false, "why": X_NOT_SHOWN}
	return {"shown": true, "why": "", "est": P07FourSecond.of_run(run, node, opts)}
#endregion

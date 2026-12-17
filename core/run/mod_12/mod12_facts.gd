## MOD-12：遭遇身份与共享次数的只读服务输入。
##
## 只读：每次从本趟记录现抄一份（[method P07EncounterActions.handoff] / [method P07EncounterActions.chances] 本身给副本），
## 不写 run 的任何字段、不掷骰、不锁战利品。开关层只凭这里判断，不自己记次数。
class_name Mod12Facts
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")


## {on, andreus, pool, left, cap, node, enemy, enc, stage, ver, hand, stolen}。本趟没有遭遇记录 = on 为 false，其余空
static func of(run: RunState) -> Dictionary:
	var out := {"on": false, "andreus": false, "pool": false, "left": 0, "cap": 0, "node": -1, "enemy": "", "enc": 0,
		"stage": "", "ver": 0, "hand": 0, "stolen": 0}
	if run == null:
		return out
	out["pool"] = P07EncounterActions.has_pool(run)
	var ch := P07EncounterActions.chances(run)
	out["left"] = ch.x
	out["cap"] = ch.y
	if not P07EncounterActions.on(run):
		return out
	out["on"] = true
	out["andreus"] = P07EncounterActions.is_andreus(run)
	var node := P07EncounterActions.pending_fixed(run)
	out["node"] = node.id if node != null else -1
	var h := P07EncounterActions.handoff(run)
	for k in ["enemy", "enc", "stage", "ver", "hand", "stolen"]:
		out[k] = h.get(k, out[k])
	return out


## 这个动作要不要共享次数（随机应变）：只看账本的价目表，不看现在还剩几次
static func needs_pool(act: String) -> bool:
	return int(L.COST.get(act, 0)) > 0


## 这个请求号本趟是不是已经结过（结过的再来只回原结果，不再扣）
static func settled(run: RunState, req: String) -> bool:
	if run == null or not P07EncounterActions.on(run) or req == "":
		return false
	return (P07EncounterActions.ledger(run)["done"] as Dictionary).has(req)

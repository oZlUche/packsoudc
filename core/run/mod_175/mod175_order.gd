## MOD-175：一局的战斗场次账（候选；按档位、局分开存）。
##
## 真实打完一场（battle_finished 到了）才确认一个序号；同一场的信号再到（同一个结果对象）沿用原号；
## 点、步数、战斗种子、battle_id 只作旁证列着，不当身份。开战没成（没敌人、没玩家）不发信号，不占号。
## 新收据键 = `battle#<局>:<序号>`；旧 `battle:<局>:<步数>:<尾段>` 收据只在能唯一对应时认领（[method legacy]）。
class_name Mod175Order
extends RefCounted

var run_id := ""
var seq := 0
var rows: Array = []                 # [{seq, step, node, seed, battle_id, won, kind}]
var baseline: Array[String] = []     # 开始记账那一刻原档里已有的旧收据（早于本账，不认领）
var _open := {}                      # 结果对象 → 序号（本次开机内，用来认重复信号）


static func begin(run: RunState) -> Mod175Order:
	var o := Mod175Order.new()
	if run == null:
		return o
	o.run_id = run.run_id
	for k in run.mod09_ledger.seen:
		if String(k).begins_with("battle:"):
			o.baseline.append(String(k))
	return o


static func key_of(p_run_id: String, p_seq: int) -> String:
	return "battle#%s:%d" % [p_run_id, p_seq]


## 一场打完的信号到了。[param info] = {step, node, seed, battle_id, won, kind}。返回 {"seq", "fresh"}
func confirm(result: Object, info: Dictionary) -> Dictionary:
	if result != null and _open.has(result.get_instance_id()):
		return {"seq": int(_open[result.get_instance_id()]), "fresh": false}
	seq += 1
	var row := {"seq": seq, "step": int(info.get("step", -1)), "node": int(info.get("node", -1)), "seed": int(info.get("seed", 0)),
		"battle_id": String(info.get("battle_id", "")), "won": bool(info.get("won", false)), "kind": String(info.get("kind", "fight"))}
	rows.append(row)
	if result != null:
		_open[result.get_instance_id()] = seq
	return {"seq": seq, "fresh": true}


## 旧收据拆开：`battle:<局>:<步数>` 或 `battle:<局>:<步数>:<尾段>`（尾段 = battle_id，可空）。拆不开返回 {}
static func parse_old(key: String) -> Dictionary:
	if not key.begins_with("battle:"):
		return {}
	var parts := key.split(":", true, 3)
	if parts.size() < 3 or not parts[2].is_valid_int():
		return {}
	var tail := parts[3] if parts.size() == 4 else ""
	var seed_ := -1
	var has_tail := parts.size() == 4
	if tail != "":
		var cut := tail.rfind(":")
		if cut < 0 or not tail.substr(cut + 1).is_valid_int():
			return {}
		seed_ = int(tail.substr(cut + 1))
	return {"run": parts[1], "step": int(parts[2]), "tail": tail, "has_tail": has_tail, "seed": seed_}


## 旧收据怎么认：{"claimed": {旧键: 序号}, "ambiguous": [{key, seqs}], "conflict": [{seq, keys}], "baseline": [...], "unmatched": [...], "bad": [...]}
func legacy(seen: Array) -> Dictionary:
	var out := {"claimed": {}, "ambiguous": [], "conflict": [], "baseline": [], "unmatched": [], "bad": []}
	var by_seq := {}
	for k in seen:
		var key := String(k)
		if not key.begins_with("battle:"):
			continue
		if baseline.has(key):
			(out["baseline"] as Array).append(key)
			continue
		var p := parse_old(key)
		if p.is_empty():
			(out["bad"] as Array).append(key)
			continue
		if String(p["run"]) != run_id:
			(out["unmatched"] as Array).append(key)
			continue
		var hits: Array = []
		for r in rows:
			if int(r["step"]) != int(p["step"]):
				continue
			if int(p["seed"]) >= 0 and int(r["seed"]) != int(p["seed"]):
				continue
			hits.append(int(r["seq"]))
		if hits.size() == 1:
			out["claimed"][key] = hits[0]
			by_seq[hits[0]] = (by_seq.get(hits[0], []) as Array) + [key]
		elif hits.is_empty():
			(out["unmatched"] as Array).append(key)
		else:
			(out["ambiguous"] as Array).append({"key": key, "seqs": hits})
	for s in by_seq:
		if (by_seq[s] as Array).size() > 1:
			(out["conflict"] as Array).append({"seq": s, "keys": by_seq[s]})
			for key in by_seq[s]:
				(out["claimed"] as Dictionary).erase(key)
	return out


func to_dict() -> Dictionary:
	return {"run_id": run_id, "seq": seq, "rows": rows.duplicate(true), "baseline": baseline.duplicate()}


static func from_dict(d: Variant) -> Mod175Order:
	var o := Mod175Order.new()
	if not (d is Dictionary):
		return o
	o.run_id = String(d.get("run_id", ""))
	o.seq = int(d.get("seq", 0))
	for r in d.get("rows", []):
		if r is Dictionary:
			o.rows.append({"seq": int(r.get("seq", 0)), "step": int(r.get("step", -1)), "node": int(r.get("node", -1)),
				"seed": int(r.get("seed", 0)), "battle_id": String(r.get("battle_id", "")), "won": bool(r.get("won", false)),
				"kind": String(r.get("kind", "fight"))})
	for k in d.get("baseline", []):
		o.baseline.append(String(k))
	return o

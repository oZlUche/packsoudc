## MOD-588 对照：同一根种子、同一派生种子、同一重试上限下，原 generate 与「补位后覆盖不达标即结束当次尝试」比整次结果。
## 四条路：orig（原 RingMapGenerator.generate，可关掉免得用尽时报错）、replay（副本照抄的完整流程，补位后只看一眼覆盖）、
## early（看到不达标就结束这次尝试）、early_diag（结束类型分配但照跑原整套校验，留全部拒因）。
## 逐次尝试列：补位后覆盖、终判拒因、早停拒因、随机状态；整次列：成图、尝试次数、failure_tally、末次诊断。
class_name Mod588Equiv
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const SCALES := ["small", "medium", "large"]
const FIRST := 5301
const COUNT := 80
const NEW_FIRST := 9101

const FIRST_OK := "首轮成功"
const COV_ONLY := "只有覆盖拒绝"
const MIXED := "混合拒因"
const EXHAUSTED := "耗尽"

const KEEP := "补位已缺 → 终判仍缺"
const HEALED := "补位已缺 → 后续补上"
const BROKEN := "补位够 → 后续弄缺"
const FINE := "补位够 → 终判够"


static func config(scale: String) -> RingMapConfig:
	var cfg: RingMapConfig = (load(CHAPTER) as Resource).get("map_source").generator_config
	var c: RingMapConfig = cfg.duplicate(true)
	c.apply_scale(StringName(scale), c.scale_by_id(StringName(scale)).rings.x)
	return c


static func dict_of(g: MapGraph) -> String:
	return str(g.to_dict()) if g != null else ""


static func copy_run(cfg: RingMapConfig, sd: int, mode: String, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var m := Mod588Gen.new()
	m.mode = mode
	var g := m.generate_copy(cfg, sd, attempts)
	return {"mode": mode, "graph": dict_of(g), "ok": g != null, "attempts": m.attempts_used, "tally": m.failure_tally.duplicate(),
		"tries": m.tries, "last_text": m.last_text, "last_rules": m.last_rules}


## 一次尝试补位后与终判的关系
static func try_class(t: Dictionary) -> String:
	var fill_bad := not (t["fill_fail"] as Array).is_empty()
	var final_bad := (t["rules"] as Array).has("coverage")
	if fill_bad:
		return KEEP if final_bad else HEALED
	return BROKEN if final_bad else FINE


static func root_class(rep: Dictionary) -> String:
	if not bool(rep["ok"]):
		return EXHAUSTED
	if int(rep["attempts"]) == 1:
		return FIRST_OK
	for i in int(rep["attempts"]) - 1:
		if rep["tries"][i]["rules"] != ["coverage"]:
			return MIXED
	return COV_ONLY


## 覆盖那几条文字：补位时与终判时是否相同（终判在相邻、撤离、校准之后，超距点数可能变）
static func cov_texts(fails: Array) -> Array:
	var out: Array = []
	for f: Dictionary in fails:
		if String(f["rule"]) == "coverage":
			out.append(String(f["message"]))
	return out


static func tally_diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	var ks := {}
	for k in a:
		ks[String(k)] = true
	for k in b:
		ks[String(k)] = true
	for k: String in ks:
		var x := int(a.get(StringName(k), a.get(k, 0)))
		var y := int(b.get(StringName(k), b.get(k, 0)))
		if x != y:
			out[k] = [x, y]
	return out


static func run_root(cfg: RingMapConfig, sd: int, attempts: int = MapGenerator.MAX_ATTEMPTS, with_orig: bool = true) -> Dictionary:
	var out := {"seed": sd, "attempts_cap": attempts}
	var rep := copy_run(cfg, sd, "replay", attempts)
	var ear := copy_run(cfg, sd, "early", attempts)
	var dia := copy_run(cfg, sd, "early_diag", attempts)
	if with_orig:
		var o := RingMapGenerator.new()
		var og := o.generate(cfg, sd, attempts)
		out["orig_aligned"] = dict_of(og) == String(rep["graph"]) and o.attempts_used == int(rep["attempts"]) and tally_diff(o.failure_tally, rep["tally"]).is_empty()
	out["rep"] = rep
	out["ear"] = ear
	out["dia"] = dia
	out["class"] = root_class(rep)
	out["same_graph"] = String(ear["graph"]) == String(rep["graph"])
	out["same_attempts"] = int(ear["attempts"]) == int(rep["attempts"])
	out["tally_diff"] = tally_diff(rep["tally"], ear["tally"])
	out["dia_tally_diff"] = tally_diff(rep["tally"], dia["tally"])
	out["same_last"] = String(ear["last_text"]) == String(rep["last_text"])
	out["dia_same_last"] = String(dia["last_text"]) == String(rep["last_text"])
	# 逐次：第一处不同
	var rows: Array = []
	var first := -1
	var n := mini((rep["tries"] as Array).size(), (ear["tries"] as Array).size())
	for i in maxi((rep["tries"] as Array).size(), (ear["tries"] as Array).size()):
		var rt: Dictionary = rep["tries"][i] if i < (rep["tries"] as Array).size() else {}
		var et: Dictionary = ear["tries"][i] if i < (ear["tries"] as Array).size() else {}
		var dt: Dictionary = dia["tries"][i] if i < (dia["tries"] as Array).size() else {}
		var row := {"i": i, "cls": try_class(rt) if not rt.is_empty() else "", "rep_rules": rt.get("rules", []), "ear_rules": et.get("rules", []),
			"dia_rules": dt.get("rules", []), "stopped": bool(et.get("stopped", false)), "seed_same": int(rt.get("seed", 0)) == int(et.get("seed", -1)),
			"state_same": int(rt.get("state", 0)) == int(et.get("state", -1)),
			"fill_types_same": str(rt.get("fill_types", {})) == str(et.get("fill_types", {})),
			"cov_text_same": cov_texts(rt.get("fails", [])) == cov_texts(et.get("fails", [])),
			"fill": rt.get("fill_fail", []), "added": int(rt.get("haven_added", 0)), "removed": int(rt.get("haven_removed", 0))}
		if i >= n or str(row["rep_rules"]) != str(row["ear_rules"]):
			if first < 0:
				first = i
		rows.append(row)
	out["first_diff"] = first
	out["rows"] = rows
	return out

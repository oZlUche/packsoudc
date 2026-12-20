## MOD-624：在生成器上取样。配置 = 自由模式那份按规模展开、每环配额压上一条「加压」下限（原配置下限全是 0，补缺根本不跑）。
## 每个根种子照原 generate 的循环一次次试（同样的派生种子）：副本记补缺前的图、每步、缺口、卡住；
## 同一次尝试再用原生成器跑一遍，比是否出图、校验拒因、各点类型与随机状态。原补缺会卡死的那次尝试原生成器不跑（跑了不会停），
## 这个根到此为止。头一次出缺口或卡住的尝试做证人（四种做法、序列与终态、预算）。
class_name Mod624Survey
extends RefCounted

const FREE_MODE := "res://data/chapters/free_mode.tres"


static func base_config() -> RingMapConfig:
	var ch = load(FREE_MODE)
	return ch.map_source.generator_config as RingMapConfig


## 规模 + 每环配额加压（{类型: [下, 上]}，盖在原配额上）
static func config(scale: StringName, stress: Dictionary) -> RingMapConfig:
	var cfg := base_config().duplicate(true) as RingMapConfig
	var p := cfg.scale_by_id(scale)
	cfg.apply_scale(scale, p.rings.x)
	for r in range(1, cfg.ring_count() + 1):
		var spec := cfg.spec_for_ring(r)
		if spec == null:
			continue
		for t in stress:
			spec.quota[t] = (stress[t] as Array).duplicate()
	return cfg


## 一张图各点类型的指纹
static func types_key(g: MapGraph) -> String:
	if g == null:
		return ""
	var parts: PackedStringArray = []
	var ids := g.node_ids()
	ids.sort()
	for id in ids:
		parts.append("%d:%s" % [id, g.get_node(id).type])
	return ",".join(parts)


static func _tally(gen: MapGenerator, g: MapGraph, note: String) -> Dictionary:
	var v := MapValidation.new()
	if g == null:
		v.fail(&"build", note if note != "" else "生成器没能造出图")
	else:
		gen.validate(g, v)
	return v.tally()


## 一个根种子：{rows（每次尝试）, ok_at, stall_at, witness, same（副本与原生成器逐次相同）}
static func root(cfg: RingMapConfig, base_seed: int, attempts: int = MapGenerator.MAX_ATTEMPTS, budget: int = 20000) -> Dictionary:
	var gen := Mod624Gen.new()
	var orig := RingMapGenerator.new()
	var rows: Array = []
	var witness := {}
	var same := true
	var ok_at := -1
	var stall_at := -1
	for i in attempts:
		var s := MapGenerator.derive_seed(base_seed, i)
		var rng := RandomNumberGenerator.new()
		rng.seed = s
		gen.last_typer = null
		gen.build_note = ""
		var g := gen.build(cfg, rng)
		var typ: Mod624Typer = gen.last_typer
		var row := {"i": i, "seed": s, "rng": rng.state, "reached": typ != null and typ.reached_quota,
			"short": typ.short.duplicate(true) if typ != null else [], "stall": typ != null and typ.stalled,
			"steps": typ.steps.size() if typ != null else 0, "fills": _fills(typ)}
		if typ != null and (typ.stalled or not typ.short.is_empty()) and witness.is_empty():
			witness = witness_of(typ, budget)
			witness["attempt"] = i
		if bool(row["stall"]):
			row["tally"] = {}
			row["orig"] = "不跑（原补缺在这一步打转不停）"
			rows.append(row)
			stall_at = i
			break
		row["tally"] = _tally(gen, g, gen.build_note)
		var rng2 := RandomNumberGenerator.new()
		rng2.seed = s
		orig.build_note = ""
		var g2 := orig.build(cfg, rng2)
		var t2 := _tally(orig, g2, orig.build_note)
		var match_: bool = types_key(g) == types_key(g2) and rng2.state == rng.state and t2 == row["tally"]
		row["orig"] = "相同" if match_ else "不同"
		same = same and match_
		rows.append(row)
		if (row["tally"] as Dictionary).is_empty():
			ok_at = i
			break
	return {"seed": base_seed, "rows": rows, "ok_at": ok_at, "stall_at": stall_at, "witness": witness, "same": same}


static func _fills(typ: Mod624Typer) -> int:
	if typ == null:
		return 0
	var n := 0
	for st in typ.steps:
		if String(st["phase"]) == "补":
			n += 1
	return n


## 头一个缺口那一环：恢复到这一环补缺开始那一刻，四种做法各问一遍
static func witness_of(typ: Mod624Typer, budget: int) -> Dictionary:
	var first: Dictionary = typ.stall_at if typ.stalled else typ.short[0]
	var r := int(first["ring"])
	var snap: Dictionary = typ.ring_start
	var now := {}
	for id in snap:
		now[id] = typ.graph().get_node(int(id)).type
	for id in snap:
		if typ.graph().get_node(int(id)).type != snap[id]:
			typ.put(int(id), snap[id])
	var types := {}
	for id in typ.ring_ids(r):
		types[id] = typ.graph().get_node(id).type
	var j := Mod624Witness.judge(typ, r, types, budget)
	for id in now:
		if typ.graph().get_node(int(id)).type != now[id]:
			typ.put(int(id), now[id])
	return {"ring": r, "type": String(first["type"]), "have": int(first["have"]), "min": int(first["min"]),
		"why": "卡住" if typ.stalled else String(first["why"]), "kind": j["kind"], "rows": j["rows"], "blockers": j["blockers"],
		"ring_size": typ.ring_ids(r).size()}

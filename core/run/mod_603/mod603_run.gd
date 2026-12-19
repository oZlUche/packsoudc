## MOD-603 场景：环图补缺中断后能否换种子出图并保留拒因。只读：章节资产复制一份再改，正式生成器不动。
## 每个配置每个种子跑一次副本 generate（[Mod603Gen]，至多 32 次尝试）；副本没在「只有原类型」或保护上限处停过的，原流程可结束，
## 再跑原生成器（[Mod603Probe]）逐次对照随机状态与最终图；停过的配置只进副本（原流程会原地打转，不跑）。
class_name Mod603Run
extends RefCounted

const KEY := "mod603"
const CHAPTER := "res://data/chapters/free_mode.tres"
const REMEDY := "后续改型补救"
const REJECT := "真正拒图"
const LEFT := "仍缺但没被拒"
## 中途补够、后续改型又改掉（最终缺）
const BROKE := "补够后又被改掉"

const HOST_POINTS := [
	{"at": "core/map/map_generator.gd generate / derive_seed", "use": "派生种子、至多 32 次、按最终校验决定重试；副本照抄并逐次记录"},
	{"at": "core/map/generators/ring_map_generator.gd build", "use": "拓扑各步照原样（副本逐句抄），类型分配换成 Mod603Typer"},
	{"at": "core/map/generators/ring_type_assigner.gd _enforce_quota", "use": "补下限：候选池含原类型点，只剩原类型时原循环不结束；副本在这里停止本轮补缺"},
	{"at": "core/map/generators/ring_type_assigner.gd _enforce_coverage / _enforce_adjacency / _place_extracts", "use": "后续改型：可能补上中途缺口，也可能再改掉"},
	{"at": "core/map/generators/ring_type_assigner.gd validate", "use": "最终校验：quota / coverage / adjacent / extract_* 等拒因"},
]


static func save(cfg: Mod603Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod603Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod603Config.from({})
	return Mod603Config.from(m["cfg"])


static func look(cfg: Mod603Config, map_cfg: RingMapConfig, base_seed: int) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	return {"why": "", "trace": trace(map_cfg, base_seed, false)}


#region 配置（章节资产复制一份；构造在副本上改）
static func real(scale: StringName) -> RingMapConfig:
	var base: RingMapConfig = (load(CHAPTER) as ChapterDef).map_source.generator_config
	var p := base.scale_by_id(scale)
	var cfg: RingMapConfig = base.duplicate(true)
	cfg.apply_scale(scale, int(p.rings.x))
	return cfg


## 可终止混抽：五环每环 elite、rest、shop 各恰好 1
static func tight() -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = {"elite": [1, 1], "rest": [1, 1], "shop": [1, 1]}
	return cfg


## 精英下限 3：五环每环 elite 3（MOD-537 / 586 的卡住配置）
static func stall() -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = {"elite": [3, 3], "rest": [0, 1], "shop": [0, 1]}
	return cfg


## 每环同一份配额（其余照样例）
static func mk(q: Dictionary) -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = q.duplicate(true)
	return cfg


## 多类型抢位：五环每环 elite 2、rest 2、shop 1 同时要下限（按类型名先后补，精英先占位）
static func crowd() -> RingMapConfig:
	var cfg := RingMapConfig.sample(5)
	for spec in cfg.rings:
		spec.quota = {"elite": [2, 2], "rest": [2, 2], "shop": [1, 1]}
	return cfg
#endregion


## 一个配置一个种子：副本 generate，逐次尝试的记录；[param host] 真且副本没停过 → 再跑原生成器逐次对照
static func trace(cfg: RingMapConfig, base_seed: int, host: bool = true, attempts: int = MapGenerator.MAX_ATTEMPTS) -> Dictionary:
	var gen := Mod603Gen.new()
	var t0 := Time.get_ticks_msec()
	var g := gen.generate(cfg, base_seed, attempts)
	var out := {"seed": base_seed, "ok": g != null, "attempts": gen.attempts_used, "ms": Time.get_ticks_msec() - t0, "tries": [], "tally": gen.failure_tally.duplicate(),
		"stopped": false, "guard": false, "host_run": false}
	for rec: Dictionary in gen.tries:
		out["tries"].append(classify(rec))
		out["stopped"] = bool(out["stopped"]) or bool(rec["stopped_same"])
		out["guard"] = bool(out["guard"]) or bool(rec["hit_guard"])
	var last: Dictionary = gen.tries[-1] if not gen.tries.is_empty() else {}
	out["last_text"] = String(last.get("text", ""))
	out["last_note"] = String(last.get("note", ""))
	if g != null:
		out["final"] = summary(g)
		out["final_dict"] = g.to_dict()
	if host and not bool(out["stopped"]) and not bool(out["guard"]):
		out["host_run"] = true
		out["host"] = compare(cfg, base_seed, gen, g, attempts)
	return out


## 一次尝试：逐个补下限循环分类（补够 / 中途缺口 → 最终补上 = 后续改型补救；最终仍缺且校验有配额拒因 = 真正拒图）
static func classify(rec: Dictionary) -> Dictionary:
	var out := rec.duplicate(true)
	var quota_fail := (rec["tally"] as Dictionary).has(&"quota") or (rec["tally"] as Dictionary).has("quota")
	var gaps: Array[Dictionary] = []
	for f: Dictionary in rec["fills"]:
		var fin := int((rec["final"] as Dictionary).get("%d:%s" % [int(f["ring"]), String(f["type"])], 0))
		var left := maxi(0, int(f["need"]) - fin)
		if int(f["gap"]) <= 0 and left == 0:
			continue
		var kind := BROKE if int(f["gap"]) <= 0 else (REMEDY if left == 0 else (REJECT if quota_fail else LEFT))
		gaps.append({"ring": f["ring"], "type": f["type"], "need": f["need"], "mid": int(f["end"]), "mid_gap": f["gap"], "final": fin, "final_gap": left, "why": f["why"],
			"kind": kind, "draws": f["draws"], "idle": f["idle"]})
	out["gaps"] = gaps
	out["ok"] = (rec["fails"] as Array).is_empty()
	return out


## 原生成器逐次对照：尝试次数、每次 build 后随机状态、最终图
static func compare(cfg: RingMapConfig, base_seed: int, gen: Mod603Gen, g: MapGraph, attempts: int) -> Dictionary:
	var probe := Mod603Probe.new()
	var hg := probe.generate(cfg, base_seed, attempts)
	var state_same := probe.tries.size() == gen.tries.size()
	var first_diff := -1
	for i in mini(probe.tries.size(), gen.tries.size()):
		if int(probe.tries[i]["state"]) != int(gen.tries[i]["state"]) or int(probe.tries[i]["seed"]) != int(gen.tries[i]["seed"]):
			state_same = false
			if first_diff < 0:
				first_diff = i
	var graph_same := (hg == null and g == null) or (hg != null and g != null and str(hg.to_dict()) == str(g.to_dict()))
	return {"attempts": probe.attempts_used, "attempts_same": probe.attempts_used == gen.attempts_used, "state_same": state_same, "first_diff": first_diff,
		"graph_same": graph_same, "tally_same": str(probe.failure_tally) == str(gen.failure_tally)}


## 最终图摘要：点数、各类型个数、各环 elite / rest / shop 个数
static func summary(g: MapGraph) -> Dictionary:
	var types := {}
	var rings := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		types[String(n.type)] = int(types.get(String(n.type), 0)) + 1
		var r := int(n.layout.get("ring", 0))
		if not rings.has(r):
			rings[r] = {"elite": 0, "rest": 0, "shop": 0}
		if (rings[r] as Dictionary).has(String(n.type)):
			rings[r][String(n.type)] += 1
	return {"nodes": g.node_count(), "types": types, "rings": rings, "hash": str(g.to_dict()).hash()}


## 一个配置多个种子
static func survey(cfg: RingMapConfig, seeds: Array, host: bool = true) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in seeds:
		out.append(trace(cfg, int(s), host))
	return out

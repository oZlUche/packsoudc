## MOD-596：环图类型分配里 _share_allows_leaving / _nearest_style / _shared_pool 的局部复用，在隔离副本里逐项对照原实现。
## 原版生成存下每次尝试类型分配前的图和随机状态，子类照抄（base）重放要与原版填出的类型一致；三项单开、合用都要逐行一致。
## 全量种子在 tools/mod_596_reuse_table.gd
extends RefCounted

const Q := preload("res://core/run/mod_596/mod596_type_reuse.gd")
const CHAPTER := "res://data/chapters/free_mode.tres"
const SEEDS: Array[int] = [5301, 5377]


static func config(scale_id: StringName) -> Resource:
	var ch: ChapterDef = load(CHAPTER)
	var cfg: Resource = ch.map_source.generator_config.duplicate(true)
	var p = cfg.call("scale_by_id", scale_id)
	cfg.call("apply_scale", scale_id, int(p.rings.x))
	return cfg


static func run_modes_agree(t: TestCase) -> void:
	t.begin("MOD-596 · large、medium 抽样种子：照抄重放 = 原版类型；三项单开、合用逐行一致，缓存不过期，确有命中")
	var hits := {"share": 0, "nearest": 0, "pool": 0}
	for scale_id in [&"large", &"medium"]:
		var cfg := config(scale_id)
		for s in SEEDS:
			var cap := Q.capture(cfg, s)
			t.check(bool(cap["ok"]), "%s %d：原版成图" % [scale_id, s])
			for k in (cap["shots"] as Array).size():
				var shot: Dictionary = cap["shots"][k]
				var base := Q.replay(shot, "base")
				if shot.has("types"):
					t.check(base["types"] == shot["types"], "%s %d 第 %d 次：照抄重放与原版类型一样" % [scale_id, s, k + 1])
					t.eq(int(base["rng"]), int(shot["rng_after"]), "%s %d 第 %d 次：随机状态一样" % [scale_id, s, k + 1])
				for m in ["share", "nearest", "pool", "all"]:
					var r := Q.replay(shot, m)
					t.eq(Q.first_diff(base, r), "", "%s %d 第 %d 次 %s：逐行一致" % [scale_id, s, k + 1, m])
					if m == "all":
						for key in hits:
							hits[key] += int(r["hits"][key])
			if bool(cap["ok"]):
				t.check((cap["shots"] as Array)[-1].get("types", []) == cap["final"], "%s %d：最后一次存的类型就是成图" % [scale_id, s])
	for key in hits:
		t.check(int(hits[key]) > 0, "%s 确实命中过（%d 次）" % [key, hits[key]])


static func run_scope(t: TestCase) -> void:
	t.begin("MOD-596 · 窗口外不复用：材料补齐、高危区内容、路线两端照原样现算；改型以后缓存清空")
	var cap := Q.capture(config(&"large"), 5301)
	var shot: Dictionary = cap["shots"][0]
	var g := MapGraph.from_dict(shot["graph"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(shot["seed"])
	rng.state = int(shot["state"])
	var p := Q.Probe.new()
	p.use = Q.MODES["all"]
	p.assign(g, shot["cfg"], rng)
	t.check(not Q.WINDOWS.has("_assign_material_kinds") and not Q.WINDOWS.has("_assign_zone_content") and not Q.WINDOWS.has("_fix_route_ends"), "这三步不在窗口里")
	t.eq(p.win, "", "跑完窗口关上")
	t.check(p.clears > 0, "改型清空过缓存（%d 次）" % p.clears)
	t.eq(p.stale.size(), 0, "命中的每一次和现算的一样")
	for name in Q.PHASES:
		t.check(p.phase_usec.has(name), "%s 计了时" % name)

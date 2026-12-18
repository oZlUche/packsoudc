## MOD-282：随机地图和预设地图的开局选择。对照 [method MapSource.resolve] / [method MapSource.scale_options]：
## 原入口把失败原因写在地图来源资源自己身上（[member MapSource.last_error]，章节资产共用的那一份）；
## 规模 id 不认识时不报错，悄悄按配置里现成的规模生成；成功只回一张图，不说实际用了哪一档、内容种子是重掷还是照搬。
## 这里：先列可选规模，再按「来源 + 种子 + 规模」出一份开局方案：来源方式、生成器、请求的规模和实际用的规模、
## 环数与点数、地形指纹（去掉内容种子）、内容指纹、内容种子策略、各不相同的失败码和原文原因。
## 每次都在来源资源的浅副本上调原入口（只调一次），章节资产和它的 last_error 都不动。随机图的规模副本照原入口自己做；
## 预设图的通用校验也照原入口。只管新局地图来源，不做 MOD-93 的入口路线检查。
class_name Mod282MapChoice
extends RefCounted

const RANDOM := "random"
const PRESET := "preset"

## 失败码
const NO_SOURCE := "no_source"
const NO_GENERATOR := "no_generator"
const GENERATE_FAILED := "generate_failed"
const PRESET_MISSING := "preset_missing"
const PRESET_INVALID := "preset_invalid"

## 内容种子策略
const SEEDS_GENERATED := "generated"
const SEEDS_REROLL := "reroll"
const SEEDS_FIXED := "fixed"


## 开局屏能挑的规模（照原入口），外加来源方式与生成器
static func options(src: MapSource) -> Dictionary:
	if src == null:
		return {"mode": "", "generator_id": &"", "scales": []}
	return {"mode": PRESET if src.mode == MapSource.Mode.PRESET else RANDOM, "generator_id": src.generator_id,
		"scales": src.scale_options()}


## 出一份开局方案（含图）。[param scale_id] 空 = 配置里现成的
static func plan(src: MapSource, run_seed: int, scale_id: StringName = &"") -> Dictionary:
	var out := {"ok": false, "code": NO_SOURCE, "error": "", "mode": "", "generator_id": &"", "preset_path": "",
		"scale_requested": scale_id, "scale_used": &"", "scale_known": scale_id == &"", "rings": 0, "nodes": 0, "edges": 0,
		"seeds": "", "topology": "", "content": "", "graph": null, "run_seed": run_seed}
	if src == null:
		return out
	var copy := src.duplicate(false) as MapSource
	copy.last_error = ""
	out["mode"] = PRESET if src.mode == MapSource.Mode.PRESET else RANDOM
	if src.mode == MapSource.Mode.PRESET:
		out["preset_path"] = src.preset_path
		out["seeds"] = SEEDS_REROLL if src.reroll_content_seeds else SEEDS_FIXED
		out["scale_known"] = scale_id == &""
	else:
		out["generator_id"] = src.generator_id
		out["seeds"] = SEEDS_GENERATED
		var cfg := src.generator_config
		var hit = cfg.call("scale_by_id", scale_id) if scale_id != &"" and cfg != null and cfg.has_method("scale_by_id") else null
		out["scale_known"] = scale_id == &"" or hit != null
		out["scale_used"] = scale_id if hit != null else _current_scale(cfg)
	var g := copy.resolve(run_seed, scale_id)
	out["error"] = copy.last_error
	if g == null:
		out["code"] = _code(src, copy.last_error)
		return out
	out["ok"] = true
	out["code"] = "ok"
	out["graph"] = g
	out["nodes"] = g.node_ids().size()
	out["edges"] = g.edges.size()
	out["rings"] = int(g.layout_meta.get("rings", 0)) if g.layout_meta.has("rings") else _rings_of(g)
	out["topology"] = topology_sig(g)
	out["content"] = JSON.stringify(g.to_dict()).md5_text()
	return out


## 地形指纹：整张图去掉每个点的内容种子
static func topology_sig(g: MapGraph) -> String:
	return JSON.stringify(_strip(g.to_dict())).md5_text() if g != null else ""


static func _strip(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}
		for k in v:
			if str(k) != "content_seed":
				d[k] = _strip(v[k])
		return d
	if v is Array:
		return (v as Array).map(func(x): return _strip(x))
	return v


static func _rings_of(g: MapGraph) -> int:
	var top := -1
	for id in g.node_ids():
		top = maxi(top, g.get_node(id).tier)
	return top + 1


static func _current_scale(cfg: Resource) -> StringName:
	if cfg == null or not cfg.has_method("scale"):
		return &""
	var p = cfg.call("scale")
	return p.id if p != null else &""


static func _code(src: MapSource, err: String) -> String:
	if src.mode == MapSource.Mode.PRESET:
		# 原入口载不进来（文件不在 / 不是地图）和没过通用校验是两句不同的话；不再读一次文件
		return PRESET_INVALID if FileAccess.file_exists(src.preset_path) and err.contains("校验") else PRESET_MISSING
	return NO_GENERATOR if MapGeneratorRegistry.create(src.generator_id) == null else GENERATE_FAILED

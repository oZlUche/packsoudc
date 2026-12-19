## MOD-498 隔离生成器：按排好的计划逐轮造图失败、同一规则多条校验失败或成功。只给对照用，不登记进生成器表。
## 计划每项："ok" / {"null": 说明} / {"fails": [[规则, 条数], …]}；超出计划的轮次当成功。
class_name Mod498Stub
extends MapGenerator

var plan: Array = []
var seeds: Array = []
var graphs: Array = []
var checks: Array = []
var _k := 0


func set_plan(p: Array) -> void:
	plan = p
	seeds = []
	graphs = []
	checks = []
	_k = 0


func _step(i: int) -> Variant:
	return plan[i] if i < plan.size() else "ok"


func build(_cfg: Resource, rng: RandomNumberGenerator) -> MapGraph:
	seeds.append(rng.seed)
	var st: Variant = _step(_k)
	_k += 1
	if st is Dictionary and (st as Dictionary).has("null"):
		build_note = String(st["null"])
		graphs.append(null)
		return null
	var g := MapGraph.new()
	graphs.append(g)
	return g


## 不调 super：通用校验对空图会先报「一个节点都没有」，这里只要计划里的失败
func validate(_graph: MapGraph, v: MapValidation) -> void:
	checks.append(v)
	var st: Variant = _step(_k - 1)
	if st is Dictionary and (st as Dictionary).has("fails"):
		for f: Array in st["fails"]:
			for n in int(f[1]):
				v.fail(StringName(String(f[0])), "%s 第 %d 条" % [f[0], n + 1])

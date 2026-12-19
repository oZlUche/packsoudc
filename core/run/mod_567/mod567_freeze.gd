## MOD-567：类型分配器的旁路。补配额（_enforce_quota）开始之前，把每一环的点冻结成 [Mod567QuotaCapacity] 认的格式；
## 可选地当场跑一次容量检查，并核对检查前后随机流与图都没变。之后照原样补配额，不改任何决定。
## 补完、以及整个分配结束时每环各类型的个数也记下，好和检查的结论比。
class_name Mod567Freeze
extends RingTypeAssigner

const CAP := preload("res://core/run/mod_567/mod567_quota_capacity.gd")

## 环 → 冻结的一环
var frozen: Dictionary = {}
## 环 → 补配额之后的 {类型: 个数}
var after_quota: Dictionary = {}
## 当场检查（可单关）。关着时只冻结，不检查
var check_on := true
## 环 → 当场检查的结果
var checked: Dictionary = {}
## 当场检查前后：随机流状态、图（to_dict）是否都没变
var readonly_ok := true


## 变体配额：名字 → 每环的配额（字典，或 r → 字典的 Callable）。只送检查，分配器照原配额走
var variants: Dictionary = {}
## 名字 → 环 → 冻结的一环（用变体配额）
var frozen_variants: Dictionary = {}


func _enforce_quota() -> void:
	frozen = freeze_all()
	for name in variants:
		var v: Variant = variants[name]
		frozen_variants[name] = freeze_all(v if v is Callable else func(_r: int) -> Dictionary: return (v as Dictionary).duplicate(true))
	if check_on:
		var state := _rng.state
		var before := JSON.stringify(_g.to_dict(), "", true)
		for r in frozen:
			checked[r] = CAP.check(frozen[r])
		readonly_ok = _rng.state == state and JSON.stringify(_g.to_dict(), "", true) == before
	super._enforce_quota()
	for r in _by_ring:
		after_quota[r] = (_counts.get(r, {}) as Dictionary).duplicate()


## 冻结每一环；quota_of(r) 可换（变体配额只送检查，不交给分配器）
func freeze_all(quota_of: Callable = Callable()) -> Dictionary:
	var out := {}
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		var q: Dictionary = {}
		if quota_of.is_valid():
			q = quota_of.call(r)
		elif spec != null:
			q = spec.quota.duplicate(true)
		var nodes: Array = []
		for id in _ring_ids(r):
			var n := _g.get_node(id)
			var unresolved: Array = []
			# 禁邻：邻居现在的类型会挡住改成某个有配额的类型（邻居之后还会变，所以只是未决）
			var blocked := false
			for other in _g.neighbors(id):
				for t in q:
					if MapNodeTypes.pair_forbidden(_cfg.no_adjacent, StringName(t), _g.get_node(other).type):
						blocked = true
			if blocked:
				unresolved.append("adjacent")
			if _routes_of.has(id) and (_routes_of[id] as Array).size() == 1:
				var style := _cfg.style_by_id(StringName(_g.routes[(_routes_of[id] as Array)[0]].get("style", "")))
				if style != null and not style.min_share.is_empty():
					unresolved.append("share")
			nodes.append({"id": id, "type": String(n.type), "fixed": _fixed.has(id), "danger": n.danger,
				"zone": n.zone, "absorbed": _absorbed(id), "unresolved": unresolved})
		out[r] = {"ring": r, "quota": q, "haven": _haven.duplicate(), "mandatory": _mandatory.duplicate(),
			"haven_danger": _cfg.no_haven_in_danger_above, "nodes": nodes}
	return out


## 整个分配结束时每环各类型的个数
func final_counts() -> Dictionary:
	var out := {}
	for r in _by_ring:
		out[r] = (_counts.get(r, {}) as Dictionary).duplicate()
	return out

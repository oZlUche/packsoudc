## MOD-603 类型分配副本：只换配额那一步，其余照原分配器。补下限照原循环（同一个混合候选池、同一次 randi_range、原抽取顺序），
## 只在「候选池里已经没有能把个数抬上去的点（只剩原类型）」时停止这一种类型的补缺，交给后续覆盖、相邻、撤离与最终校验；
## 另有只管副本的保护上限（每个环每种类型至多 [constant GUARD] 次抽取），触发记「未决」。逐次记录抽取，逐环逐类型记中途缺口。
class_name Mod603Typer
extends RingTypeAssigner

const GUARD := 4096
const STOP_FULL := "补够"
const STOP_EMPTY := "候选为空"
const STOP_SAME := "只有原类型"
const STOP_GUARD := "保护上限"

## 每个补下限循环：{ring, type, need, start, end, gap（中途缺口）, why, draws, idle（抽中原类型没进展的次数）, picks[{pool, eff, at, same}]}
var fills: Array[Dictionary] = []
## 超上限那半照原样跑的改型次数
var trims := 0
## 有没有因为「只有原类型」或保护上限停过（停过 = 原流程在这里不会结束）
var stopped_same := false
var hit_guard := false


func _enforce_quota() -> void:
	for r in range(_cfg.ring_count(), 0, -1):
		var spec := _cfg.spec_for_ring(r)
		if spec == null or spec.quota.is_empty():
			continue
		var ring_ids := _ring_ids(r)
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			while _count_in_ring(r, t) > lim.y:
				var victim := _pick_of_type(ring_ids, t)
				if victim < 0:
					break
				var alt := _replacement_type(victim, [t])
				if alt == &"":
					break
				_put_type(victim, alt, false)
				trims += 1
		for t in _sorted_keys(spec.quota):
			var lim := _quota(r, t)
			var rec := {"ring": r, "type": t, "need": lim.x, "start": _count_in_ring(r, t), "end": 0, "gap": 0, "why": STOP_FULL, "draws": 0, "idle": 0, "picks": []}
			while _count_in_ring(r, t) < lim.x:
				var pool: Array[int] = []
				var eff := 0
				for id in ring_ids:
					if _can_become(id, StringName(t)):
						pool.append(id)
						if _g.get_node(id).type != StringName(t):
							eff += 1
				if pool.is_empty():
					rec["why"] = STOP_EMPTY
					break
				if eff == 0:
					rec["why"] = STOP_SAME
					stopped_same = true
					break
				if int(rec["draws"]) >= GUARD:
					rec["why"] = STOP_GUARD
					hit_guard = true
					break
				var at := pool[_rng.randi_range(0, pool.size() - 1)]
				var same := _g.get_node(at).type == StringName(t)
				rec["draws"] = int(rec["draws"]) + 1
				if same:
					rec["idle"] = int(rec["idle"]) + 1
				(rec["picks"] as Array).append({"pool": pool.size(), "eff": eff, "at": at, "same": same})
				_put_type(at, StringName(t), false)
			rec["end"] = _count_in_ring(r, t)
			rec["gap"] = maxi(0, int(lim.x) - int(rec["end"]))
			if int(lim.x) > 0:
				fills.append(rec)


## 分配全做完后各环各类型的最终个数（与 [member fills] 的中途个数对照）
func final_count(r: int, t: String) -> int:
	return _count_in_ring(r, t)

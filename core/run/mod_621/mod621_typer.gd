## MOD-621 类型分配子类：只换补位（_enforce_coverage），别的步骤一步不改。
## reuse = true 时，同一次补位里重复的 within_steps 查询（同一出发点、同一步限、顺着走）复用第一次走出来的可达节点；
## 候选得分每轮照原样从头累计。每轮补位前核对拓扑签名（图本身、版本号、边数、每条边的两端与单向），
## 变了就整表作废、重新遍历；不同次补位（含重试）各自从空表开始。距离表、合法性复查、并列次序、改型都照原来。
class_name Mod621Typer
extends RingTypeAssigner

## 查询方向：可达表只记顺着走的结果
const FORWARD := 1

var reuse := false
var log_rounds := false
var pre_hook := Callable()
var round_hook := Callable()

## 逐轮记录：{t, round, over（超距点）, gain（id:分，按 id 升序）, best, best_gain}
var rounds: Array = []
## t -> 最终拒因：已覆盖 / 无候选 / 轮数上限
var finals := {}
## 补位后的随机状态（补位本身不取随机数，记下来对照）
var rng_state := 0

var hits := 0
var misses := 0
var peak := 0
var invalidations := 0
var checks := 0
## 补位整段、建表（未命中时的遍历）、签名核对的微秒
var cover_us := 0
var build_us := 0
var sig_us := 0

var _cache := {}
var _sig: Array = []


func _enforce_coverage() -> void:
	var t0 := Time.get_ticks_usec()
	_cache = {}
	_sig = []
	if pre_hook.is_valid():
		pre_hook.call(_g)
	for t in _haven:
		var k := int(_cfg.coverage[t])
		var reason := "轮数上限"
		var rno := 0
		for _guard in _g.node_count():
			var dist := MapNavigator.distances_to_type(_g, StringName(t))
			var uncovered: Array[int] = []
			for id in _g.node_ids():
				if int(dist.get(id, 1 << 20)) > k and _needs_haven(_g.get_node(id)):
					uncovered.append(id)
			if uncovered.is_empty():
				reason = "已覆盖"
				break
			if reuse:
				_confirm_topology()
			var gain := {}
			for u in uncovered:
				for id in _reach(u, k):
					gain[id] = int(gain.get(id, 0)) + 1
			var best := -1
			var best_gain := 0
			for id in _g.node_ids():
				var g_: int = gain.get(id, 0)
				if g_ <= best_gain or _g.get_node(id).type == StringName(t) or not _can_become(id, StringName(t)):
					continue
				best = id
				best_gain = g_
			if log_rounds:
				rounds.append({"t": String(t), "round": rno, "over": uncovered.duplicate(), "gain": gain_text(gain),
					"best": best, "best_gain": best_gain})
			if best < 0:
				reason = "无候选"
				break
			_put_type(best, StringName(t), false)
			rno += 1
			if round_hook.is_valid():
				round_hook.call(_g, String(t), rno)
		finals[String(t)] = reason
	rng_state = _rng.state
	cover_us += Time.get_ticks_usec() - t0


func _reach(u: int, k: int) -> Dictionary:
	if not reuse:
		return MapNavigator.within_steps(_g, u, k)
	var key := Vector3i(u, k, FORWARD)
	if _cache.has(key):
		hits += 1
		return _cache[key]
	misses += 1
	var t0 := Time.get_ticks_usec()
	var r := MapNavigator.within_steps(_g, u, k)
	build_us += Time.get_ticks_usec() - t0
	_cache[key] = r
	peak = maxi(peak, _cache.size())
	return r


## 拓扑签名变了（或这是第一次核对）就整表作废
func _confirm_topology() -> void:
	var t0 := Time.get_ticks_usec()
	checks += 1
	var sig := signature(_g)
	if sig != _sig:
		if not _cache.is_empty():
			invalidations += 1
		_cache = {}
		_sig = sig
	sig_us += Time.get_ticks_usec() - t0


## 拓扑签名：图本身、版本号、边数、每条边的两端与是否单向（可达只看这几样；类型改动不进签名）
static func signature(g: MapGraph) -> Array:
	var ends := PackedInt64Array()
	for e in g.edges:
		ends.append(e.from_id)
		ends.append(e.to_id)
		ends.append(1 if e.directed else 0)
	return [g.get_instance_id(), g.version, g.edges.size(), hash(ends)]


static func gain_text(gain: Dictionary) -> String:
	var ids: Array = gain.keys()
	ids.sort()
	var parts := PackedStringArray()
	for id in ids:
		parts.append("%d:%d" % [id, gain[id]])
	return ",".join(parts)

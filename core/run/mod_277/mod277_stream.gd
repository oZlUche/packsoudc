## MOD-277：局内独立随机流的预演与续接，只读预演 + 核对后取用。
##
## 预演在 RunRNG 的副本上取，绑定局种、流名与原序号（stamp），不动真流；
## 取用前核对 stamp，序号已变（别人先取了 / 重复提交）或局种不同（切局）就拒绝，核对通过才调原 RunRNG.next。
## 派生方式沿用原版 hash("局种:流名:序号")；用节点 content_seed 的抽取（敌人、掉落、搜索、商店）不走这里，也不迁移。
class_name Mod277Stream
extends RefCounted

const K := preload("res://core/run/mod_277/mod277_keys.gd")


## 原派生方式：这个局种、这个流的第 i 次取用的种子
static func seed_at(run_seed: int, stream: StringName, i: int) -> int:
	return hash("%d:%s:%d" % [run_seed, stream, i])


static func stamp_of(run_seed: int, stream: StringName, at: int) -> String:
	return "%d:%s:%d" % [run_seed, String(stream), at]


## 预演接下来 n 次：{on, seed, stream, at, seeds, firsts, stamp}；firsts = 每个源的第一个 randi（给对照用）
static func preview(rr: RunRNG, stream: StringName, n: int = 1, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if rr == null:
		return {"on": true, "why": "no_rng"}
	var copy := RunRNG.from_dict(rr.to_dict())
	var at := rr.index_of(stream)
	var seeds: Array[int] = []
	var firsts: Array[int] = []
	for _i in range(maxi(n, 0)):
		var g := copy.next(stream)
		seeds.append(int(g.seed))
		firsts.append(int(g.randi()))
	return {"on": true, "why": k["why"], "seed": rr.run_seed, "stream": String(stream), "at": at, "seeds": seeds, "firsts": firsts, "stamp": stamp_of(rr.run_seed, stream, at)}


## 这份预演还能不能拿来取用：ok / off / no_rng / bad / seed（切局）/ stale（序号已变）
static func check(rr: RunRNG, prev: Dictionary) -> String:
	if not bool(prev.get("on", false)):
		return "off"
	if rr == null:
		return "no_rng"
	if not prev.has("stamp") or not prev.has("stream") or not prev.has("at") or (prev.get("seeds", []) as Array).is_empty():
		return "bad"
	if int(prev["seed"]) != rr.run_seed:
		return "seed"
	var stream := StringName(String(prev["stream"]))
	if rr.index_of(stream) != int(prev["at"]) or String(prev["stamp"]) != stamp_of(rr.run_seed, stream, int(prev["at"])):
		return "stale"
	return "ok"


## 核对后取用一次：{ok, why, rng, at}。拒绝时真流一个数都不动
static func take(rr: RunRNG, prev: Dictionary) -> Dictionary:
	var why := check(rr, prev)
	if why != "ok":
		return {"ok": false, "why": why}
	var at := int(prev["at"])
	var g := rr.next(StringName(String(prev["stream"])))
	return {"ok": true, "why": "ok", "rng": g, "at": at, "seed": int(g.seed)}


## 续接：存档里的流状态逐流列出 {流名: 已取次数}，与原 from_dict 读回的一致
static func counters_of(d: Dictionary) -> Dictionary:
	var rr := RunRNG.from_dict(d)
	var out := {}
	for k in rr._counters:
		out[String(k)] = rr.index_of(StringName(String(k)))
	return out

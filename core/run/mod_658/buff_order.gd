## 地图 buff 计时的独立参考实现（只管事件时序）。
## 不回调宿主，不模拟流逝，不用随机数，也没有界面。
## 只在 ActionClock.advanced 之后用实际花掉的行动点调用 spend()。
extends RefCounted

## 关闭时 grant / remove / spend 都不改状态
var enabled: bool = true
## id -> 剩余步数（-1 表示整局有效；到期后直接删掉这个键）
var entries: Dictionary = {}
## 扣减日志，每条是 {"id", "before", "after", "delta"}，after 为 0 表示已到期
var charges: Array[Dictionary] = []


## 从宿主格式 [{"id": String, "left": int}] 深拷贝导入，和宿主数组互不共享
func reset(initial: Array) -> void:
	entries = {}
	charges = []
	for raw: Variant in initial:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw as Dictionary
		var bid: String = String(d.get("id", ""))
		var left: int = int(d.get("left", -1))
		if bid == "" or left == 0:
			continue
		# 负数一律视为整局有效；重复的 id 以后出现的为准
		entries[bid] = -1 if left < 0 else left


## 给一个 buff；已经有的只刷新时限。duration <= 0 表示整局有效
func grant(id: String, duration: int) -> void:
	if not enabled or id == "":
		return
	entries[id] = duration if duration > 0 else -1


## 去掉一个 buff
func remove(id: String) -> void:
	if not enabled:
		return
	entries.erase(id)


## 按实际花掉的行动点扣减；delta 为 0、负数或被拒绝时不扣。扣过头按到期处理
func spend(delta: int) -> void:
	if not enabled or delta <= 0:
		return
	for key: Variant in entries.keys():
		var bid: String = String(key)
		var before: int = int(entries[bid])
		if before < 0:
			continue
		var after: int = maxi(0, before - delta)
		charges.append({"id": bid, "before": before, "after": after, "delta": delta})
		if after == 0:
			entries.erase(bid)
		else:
			entries[bid] = after


## 拿宿主的 entries 和本参考比较。返回的字典只含 JSON 可表示的值；缺失的一方 left 记为 0
func compare(host: Array, id: String) -> Dictionary:
	var host_count: int = 0
	var host_left: int = 0
	for raw: Variant in host:
		if not (raw is Dictionary):
			continue
		var d: Dictionary = raw as Dictionary
		if String(d.get("id", "")) != id:
			continue
		if host_count == 0:
			host_left = int(d.get("left", -1))
		host_count += 1
	var ref_has: bool = entries.has(id)
	var ref_left: int = int(entries[id]) if ref_has else 0
	var host_has: bool = host_count > 0
	# 同一个 id 出现多次也算不一致
	var mismatch: bool = host_count > 1 or host_has != ref_has or host_left != ref_left
	return {
		"id": id,
		"host_left": host_left,
		"ref_left": ref_left,
		"host_count": host_count,
		"host_has": host_has,
		"ref_has": ref_has,
		"mismatch": mismatch,
	}

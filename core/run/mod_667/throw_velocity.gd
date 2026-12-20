extends RefCounted

# 是否启用
var enabled: bool = true

func predict(samples: Array, point: Vector2, now: float, weight: int, cells: int, height: float, put_back: bool = false) -> Dictionary:
	# 禁用或参数非法时返回空字典
	if not enabled:
		return {}
	if not point.is_finite() or not is_finite(now) or not is_finite(height):
		return {}
	if height <= 0.0 or cells <= 0 or weight < 0:
		return {}
	# 校验样本，不修改原数组
	for s in samples:
		if not (s is Dictionary) or not s.has("t") or not s.has("p"):
			return {}
		var t: Variant = s["t"]
		var p: Variant = s["p"]
		if not (t is float or t is int) or not (p is Vector2):
			return {}
		if not is_finite(float(t)) or not (p as Vector2).is_finite():
			return {}
	# 取最后 8 个样本，按顺序找第一个在时间窗内的
	var hand: Vector2 = Vector2.ZERO
	var start: int = maxi(0, samples.size() - 8)
	for i in range(start, samples.size()):
		var d: Dictionary = samples[i]
		var dt: float = now - float(d["t"])
		if dt <= 0.090001:
			if dt >= 0.01:
				hand = (point - (d["p"] as Vector2)) / dt
			break
	# 重量衰减系数
	var factor: float = 1.0 / (1.0 + float(weight) / float(cells) / 2.0)
	var scaled: Vector2 = Vector2.ZERO if put_back else hand * factor
	# 分支判定
	var branch: String = "fall"
	if put_back:
		branch = "put_back"
	elif scaled.length() >= 0.15 * height:
		branch = "throw"
	var velocity: Vector2 = scaled.limit_length(1.6 * height) if branch == "throw" else Vector2.ZERO
	return {
		"hand": hand,
		"factor": factor,
		"scaled": scaled,
		"branch": branch,
		"velocity": velocity,
	}

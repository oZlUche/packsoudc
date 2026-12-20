extends RefCounted

const Model = preload("res://core/run/mod_667/throw_velocity.gd")

# 构造样本
static func _s(time: float, pos: Vector2) -> Dictionary:
	return {"t": time, "p": pos}

# 近似比较向量
static func _v(r: Dictionary, key: String, e: Vector2) -> bool:
	return (r[key] as Vector2).is_equal_approx(e)

static func run_throw(t: TestCase) -> void:
	t.begin("MOD-667 投掷速度预测")
	var m := Model.new()
	var s0: Array = [_s(0.0, Vector2.ZERO)]
	# 时间窗下限：9ms 不计算，10ms 恰好计算
	var r: Dictionary = m.predict(s0, Vector2(1, 0), 0.009, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2.ZERO), "9ms 间隔不足，手速应为零")
	r = m.predict(s0, Vector2(1, 0), 0.01, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2(100, 0)), "10ms 恰好计算，手速为 100")
	# 时间窗上限：90ms 计算，91ms 超窗
	r = m.predict(s0, Vector2(9, 0), 0.09, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2(100, 0)), "90ms 在窗内，手速为 100")
	r = m.predict(s0, Vector2(9, 0), 0.091, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2.ZERO), "91ms 超窗，手速应为零")
	# 10 个样本只保留后 8 个，取最早的第 3 个
	var many: Array = []
	for i in range(10):
		many.append(_s(float(i) * 0.01, Vector2(0, float(i))))
	r = m.predict(many, Vector2.ZERO, 0.1, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2(0, -25)), "仅保留后 8 个样本并取最早者")
	# 静止
	r = m.predict(s0, Vector2.ZERO, 0.05, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2.ZERO) and r["branch"] == "fall" and _v(r, "velocity", Vector2.ZERO), "静止时下落且速度为零")
	# 反向：以窗内最早样本为基准
	r = m.predict([_s(0.0, Vector2.ZERO), _s(0.03, Vector2(30, 0))], Vector2(-20, 0), 0.05, 0, 1, 1000.0)
	t.check(_v(r, "hand", Vector2(-400, 0)), "反向移动手速为 -400")
	# 重量系数：2/2 格为 2/3，8/2 格为 1/3
	r = m.predict(s0, Vector2(15, 0), 0.05, 2, 2, 800.0)
	t.check(is_equal_approx(float(r["factor"]), 2.0 / 3.0) and _v(r, "scaled", Vector2(200, 0)), "重量 2 两格系数 2/3")
	t.check(r["branch"] == "throw" and _v(r, "velocity", Vector2(200, 0)), "高度 800 时 200 达阈值 120 投出")
	r = m.predict(s0, Vector2(9, 0), 0.05, 8, 2, 1000.0)
	t.check(is_equal_approx(float(r["factor"]), 1.0 / 3.0) and _v(r, "scaled", Vector2(60, 0)), "重量 8 两格系数 1/3")
	t.check(r["branch"] == "fall" and _v(r, "velocity", Vector2.ZERO), "高度 1000 时 60 低于阈值下落")
	# 阈值边界：149.9 下落，150 恰好投出
	r = m.predict(s0, Vector2(7.495, 0), 0.05, 0, 1, 1000.0)
	t.check(r["branch"] == "fall", "略低于 0.15*h 下落")
	r = m.predict(s0, Vector2(7.5, 0), 0.05, 0, 1, 1000.0)
	t.check(r["branch"] == "throw" and _v(r, "velocity", Vector2(150, 0)), "恰好 0.15*h 投出")
	# 斜向超速限制到 1.6*h，方向保持
	r = m.predict(s0, Vector2(300, 400), 0.05, 0, 1, 800.0)
	var vel: Vector2 = r["velocity"]
	t.check(vel.is_equal_approx(Vector2(768, 1024)) and is_equal_approx(vel.length(), 1280.0), "斜向速度限制为 1280")
	t.check(vel.normalized().is_equal_approx(Vector2(0.6, 0.8)), "限速后方向保持")
	# 放回
	r = m.predict(s0, Vector2(300, 400), 0.05, 0, 1, 800.0, true)
	t.check(r["branch"] == "put_back" and _v(r, "scaled", Vector2.ZERO) and _v(r, "velocity", Vector2.ZERO), "放回时速度为零")
	# 禁用与非法参数
	var off := Model.new()
	off.enabled = false
	t.check(off.predict(s0, Vector2(15, 0), 0.05, 0, 1, 800.0).is_empty(), "禁用时返回空")
	var bad: Array = [
		m.predict(s0, Vector2(NAN, 0), 0.05, 0, 1, 800.0), m.predict(s0, Vector2.ZERO, INF, 0, 1, 800.0),
		m.predict(s0, Vector2.ZERO, 0.05, 0, 1, NAN), m.predict(s0, Vector2.ZERO, 0.05, 0, 1, 0.0),
		m.predict(s0, Vector2.ZERO, 0.05, 0, 0, 800.0), m.predict(s0, Vector2.ZERO, 0.05, -1, 1, 800.0),
		m.predict([{"t": 0.0}], Vector2.ZERO, 0.05, 0, 1, 800.0), m.predict([{"t": "x", "p": Vector2.ZERO}], Vector2.ZERO, 0.05, 0, 1, 800.0),
		m.predict([Vector2.ZERO], Vector2.ZERO, 0.05, 0, 1, 800.0), m.predict([_s(0.0, Vector2(INF, 0))], Vector2.ZERO, 0.05, 0, 1, 800.0),
	]
	for b in bad:
		t.check((b as Dictionary).is_empty(), "非法参数返回空")
	# 不修改输入样本
	var src: Array = [_s(0.0, Vector2(1, 2)), _s(0.02, Vector2(3, 4))]
	var copy: Array = src.duplicate(true)
	m.predict(src, Vector2(50, 50), 0.05, 2, 2, 800.0)
	t.check(src == copy, "输入样本未被修改")

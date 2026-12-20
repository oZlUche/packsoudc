extends RefCounted

const Model := preload("res://core/run/mod_654/hover_resume.gd")
const A := Vector2(10, 10)
const B := Vector2(90, 10)

# 纯夹具：统计命中与路线回调次数，无真实界面
class Fx extends RefCounted:
	var left: int = 1
	var hits: int = 0
	var routes: int = 0
	func hit(p: Vector2) -> Variant:
		hits += 1
		return left if p.x < 50.0 else -1
	func route(id: int) -> Variant:
		routes += 1
		return [id, id * 10]

static func _mk(imm: bool) -> Model:
	var m: Model = Model.new()
	m.immediate = imm
	return m

# 固定脚本序列，返回全部输出用于重复比较
static func _trace(imm: bool) -> Array:
	var fx: Fx = Fx.new()
	var m: Model = _mk(imm)
	var out: Array = []
	for s: Array in [[false, true, A], [true, true, A], [false, false, A], [false, true, A], [false, true, B]]:
		out.append(m.sample(s[0] as bool, s[1] as bool, s[2] as Vector2, fx.hit, fx.route))
	out.append(fx.hits)
	return out

static func run_hover(t: TestCase) -> void:
	t.begin("mod_654_hover")
	for imm: bool in [true, false]:
		var tag: String = "立即" if imm else "延迟"
		var fx: Fx = Fx.new()
		var m: Model = _mk(imm)
		var h: Callable = fx.hit
		var r: Callable = fx.route
		var o: Dictionary = m.sample(false, true, A, h, r)
		t.eq(o["target"], 1, tag + " 首次命中")
		t.eq(o["trail"], [1, 10], tag + " 首次路线")
		m.sample(false, false, A, h, r)  # 静止不查询
		t.eq(fx.hits, 1, tag + " 静止无查询")
		# 嵌套遮罩：全部消失前持续阻塞，期间节点移动
		o = m.sample(true, true, A, h, r)
		t.eq(o["target"], -1, tag + " 阻塞清空目标")
		fx.left = 2
		m.sample(true, false, A, h, r)
		t.eq(fx.hits, 1, tag + " 阻塞期间无命中回调")
		t.eq(fx.routes, 1, tag + " 阻塞期间无路线回调")
		o = m.sample(false, false, A, h, r)  # 遮罩全部消失，原地不动
		if imm:
			t.eq(o["target"], 2, tag + " 解除即重查新命中")
		else:
			t.eq(o["target"], -1, tag + " 等待鼠标移动")
			t.eq(fx.hits, 1, tag + " 等待期间无查询")
			o = m.sample(false, true, A, h, r)  # 同位置移动也算
			t.eq(o["target"], 2, tag + " 同位置移动后命中")
		t.eq(o["trail"], [2, 20], tag + " 新路线")
		t.eq(o["rebuilds"], 2, tag + " 重建计数")
		o = m.sample(false, true, A + Vector2(1, 0), h, r)  # 轻微移动
		t.eq(o["rebuilds"], 2, tag + " 轻微移动不重建")
		t.eq(fx.hits, 3, tag + " 轻微移动有查询")
		o = m.sample(false, true, B, h, r)  # 移出
		t.eq(o["target"], -1, tag + " 移出清空目标")
		t.eq(o["trail"], [], tag + " 移出清空路线")
		o = m.sample(false, true, A, h, r)  # 重新进入
		t.eq(o["target"], 2, tag + " 重新进入")
		t.eq(o["rebuilds"], 3, tag + " 重新进入重建")
		# 禁用与重新启用
		m.enabled = false
		o = m.sample(false, true, A, h, r)
		t.eq(o["target"], -1, tag + " 禁用清空")
		t.eq(fx.hits, 5, tag + " 禁用无回调")
		m.enabled = true
		o = m.sample(false, false, A, h, r)
		t.eq(o["target"], 2 if imm else -1, tag + " 重新启用行为")
		var base: int = o["rebuilds"] as int
		# 缺失回调
		o = m.sample(false, true, A, Callable(), r)
		t.eq(o["target"], -1, tag + " 缺失命中回调清空")
		t.eq(o["rebuilds"], base, tag + " 缺失命中不重建")
		o = m.sample(false, true, A, h, Callable())
		t.eq(o["target"], 2, tag + " 缺失路线仍命中")
		t.eq(o["trail"], [], tag + " 缺失路线为空")
		t.eq(o["rebuilds"], base + 1, tag + " 缺失路线仍计数")
		t.check(_trace(imm) == _trace(imm), tag + " 重复两次结果一致")
	# 两种模式各自独立禁用
	var fx2: Fx = Fx.new()
	var mi: Model = _mk(true)
	var md: Model = _mk(false)
	mi.enabled = false
	var oi: Dictionary = mi.sample(false, true, A, fx2.hit, fx2.route)
	var od: Dictionary = md.sample(false, true, A, fx2.hit, fx2.route)
	t.eq(oi["target"], -1, "立即模式禁用不影响另一实例")
	t.eq(od["target"], 1, "延迟模式实例独立工作")
	t.eq(fx2.hits, 1, "仅启用实例产生回调")

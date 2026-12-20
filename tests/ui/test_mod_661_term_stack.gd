extends RefCounted

# 词条窗口栈模型的纯逻辑测试（无界面、无存档）
const Model = preload("res://core/run/mod_661/term_stack.gd")


# 构造期望窗口记录
static func _w(origin: String, pinned: bool) -> Dictionary:
	return {"origin": origin, "pinned": pinned}


# 深度比较两个窗口状态数组
static func _eq(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i: int in range(a.size()):
		var da: Dictionary = a[i]
		var db: Dictionary = b[i]
		if da.size() != db.size():
			return false
		if String(da.get("origin", "#")) != String(db.get("origin", "$")):
			return false
		if bool(da.get("pinned", false)) != bool(db.get("pinned", true)):
			return false
	return true


# 新建并打开根窗口
static func _opened() -> Model:
	var m: Model = Model.new()
	m.start()
	return m


static func run_stack(t: TestCase) -> void:
	var term: float = HoverTip.TERM_SEC
	var half: float = term * 0.5

	# 未打开时所有操作无效
	t.begin("未打开状态无效")
	var u: Model = Model.new()
	t.check(u.state().is_empty(), "未打开时状态为空")
	t.check(u.generation(0) == -1, "未打开时根代号为 -1")
	u.hover(0, "a")
	u.tick(term, term)
	t.check(u.state().is_empty(), "未打开时悬停与推进无效果")
	t.check(not u.click(0, "a"), "未打开时点击被拒绝")
	t.check(u.state().is_empty(), "未打开时点击后仍为空")
	u.dismiss(false)
	t.check(u.state().is_empty(), "未打开时关闭无副作用")

	# 直接点击立即创建固定子窗口
	t.begin("直接点击")
	var d: Model = _opened()
	t.check(_eq(d.state(), [_w("", true)]), "打开后仅有固定根窗口")
	t.check(d.click(0, "a"), "点击有效词条成功")
	t.check(_eq(d.state(), [_w("", true), _w("a", true)]), "点击后立即出现固定子窗口")

	# 悬停半程加半程达到阈值后出现预览
	t.begin("悬停半程加半程")
	var h: Model = _opened()
	h.hover(0, "a")
	h.tick(half, term)
	t.check(_eq(h.state(), [_w("", true)]), "半程时尚无预览")
	h.tick(half, term)
	t.check(_eq(h.state(), [_w("", true), _w("a", false)]), "满程后出现未固定预览")
	var hp: int = h.generation(1)
	h.tick(term, term)
	t.check(h.generation(1) == hp, "继续悬停不重建相同预览")
	# 切换词条重置计时
	var r: Model = _opened()
	r.hover(0, "a")
	r.tick(half, term)
	r.hover(0, "b")
	r.tick(half, term)
	t.check(r.state().size() == 1, "切换词条后计时重置")
	r.hover(0, "b")
	r.tick(half, term)
	t.check(_eq(r.state(), [_w("", true), _w("b", false)]), "重复悬停同词条不重置计时")

	# 移开：未固定预览移除，固定子窗口保留
	t.begin("移开词条")
	var mu: Model = _opened()
	mu.hover(0, "a")
	mu.tick(term, term)
	t.check(mu.state().size() == 2, "预览已创建")
	mu.hover(0, "")
	mu.tick(0.0, term)
	t.check(_eq(mu.state(), [_w("", true)]), "移开后未固定预览被移除")
	var mp: Model = _opened()
	mp.click(0, "a")
	mp.hover(0, "")
	mp.tick(term, term)
	t.check(_eq(mp.state(), [_w("", true), _w("a", true)]), "移开后固定子窗口保留")
	mp.hover(0, "z")
	mp.tick(0.0, term)
	t.check(_eq(mp.state(), [_w("", true), _w("a", true)]), "悬停其他词条未达阈值时固定子窗口保留")

	# 点击预览：固定并复用代号
	t.begin("点击预览复用代号")
	var pv: Model = _opened()
	pv.hover(0, "a")
	pv.tick(term, term)
	var pg: int = pv.generation(1)
	t.check(pg != -1, "预览具有代号")
	t.check(pv.click(0, "a"), "点击预览词条成功")
	t.check(pv.generation(1) == pg, "固定后代号不变")
	t.check(_eq(pv.state(), [_w("", true), _w("a", true)]), "预览变为固定")
	t.check(pv.click(0, "b"), "点击其他词条成功")
	t.check(pv.generation(1) != pg, "替换后代号改变")
	t.check(_eq(pv.state(), [_w("", true), _w("b", true)]), "子窗口被替换")

	# 三层上限与第四层拒绝
	t.begin("三层与第四层拒绝")
	var l: Model = _opened()
	t.check(l.click(0, "a"), "第二层点击成功")
	t.check(l.click(1, "b"), "第三层点击成功")
	t.check(_eq(l.state(), [_w("", true), _w("a", true), _w("b", true)]), "共三层窗口")
	t.check(not l.click(2, "c"), "第四层点击被拒绝")
	l.hover(2, "c")
	l.tick(term, term)
	t.check(l.state().size() == 3, "第三层悬停不产生第四层")
	t.check(not l.click(3, "c"), "越界深度点击被拒绝")
	t.check(not l.click(-1, "c"), "负深度点击被拒绝")

	# 重复点击保留子孙窗口
	t.begin("重复点击保留子孙")
	var k: Model = _opened()
	k.click(0, "a")
	k.click(1, "b")
	var k1: int = k.generation(1)
	var k2: int = k.generation(2)
	t.check(k.click(0, "a"), "重复点击成功")
	t.check(k.state().size() == 3, "子孙窗口保留")
	t.check(k.generation(1) == k1 and k.generation(2) == k2, "子孙代号不变")

	# 无效词条与空词条
	t.begin("无效词条")
	var iv: Model = _opened()
	iv.click(0, "a")
	var before: Array = iv.state()
	t.check(not iv.click(0, "x", false), "valid=false 被拒绝")
	t.check(not iv.click(0, ""), "空词条被拒绝")
	t.check(_eq(iv.state(), before), "拒绝后状态不变")

	# 替换后待定悬停不延续，过期代号点击被拒绝
	t.begin("替换与过期代号")
	var g: Model = _opened()
	g.click(0, "a")
	var old1: int = g.generation(1)
	g.hover(1, "x")
	g.tick(half, term)
	t.check(g.state().size() == 2, "子窗口悬停半程尚无预览")
	t.check(g.click(0, "b"), "替换子窗口成功")
	var new1: int = g.generation(1)
	t.check(new1 != old1, "替换后代号更新")
	g.tick(term, term)
	t.check(g.state().size() == 2, "旧悬停未延续到新窗口")
	g.hover(1, "x")
	g.tick(half, term)
	t.check(g.state().size() == 2, "新窗口计时从零开始")
	g.tick(half, term)
	t.check(_eq(g.state(), [_w("", true), _w("b", true), _w("x", false)]), "新窗口满程后出现预览")
	t.check(not g.click(1, "y", true, old1), "过期代号点击被拒绝")
	t.check(_eq(g.state(), [_w("", true), _w("b", true), _w("x", false)]), "过期点击不改变状态")
	t.check(g.click(1, "y", true, new1), "当前代号点击成功")
	t.check(_eq(g.state(), [_w("", true), _w("b", true), _w("y", true)]), "当前代号点击替换预览")

	# 内部点击保留，外部点击关闭
	t.begin("内部与外部点击")
	var io: Model = _opened()
	io.click(0, "a")
	var root_gen: int = io.generation(0)
	io.dismiss(true)
	t.check(io.state().size() == 2, "内部点击不关闭")
	io.dismiss(false)
	t.check(io.state().is_empty(), "外部点击全部关闭")
	t.check(io.generation(0) == -1, "关闭后无代号")

	# 重新打开为全新根窗口
	t.begin("重新打开")
	io.start()
	t.check(_eq(io.state(), [_w("", true)]), "重新打开仅有根窗口")
	t.check(io.generation(0) != root_gen, "重新打开代号为新值")
	io.click(0, "a")
	io.click(1, "b")
	io.start()
	t.check(_eq(io.state(), [_w("", true)]), "已打开时再次打开重置为根窗口")

	# 禁用时冻结全部变更
	t.begin("禁用冻结")
	var fz: Model = _opened()
	fz.click(0, "a")
	var snap: Array = fz.state()
	var fg0: int = fz.generation(0)
	var fg1: int = fz.generation(1)
	fz.enabled = false
	fz.hover(1, "b")
	fz.tick(term, term)
	t.check(_eq(fz.state(), snap), "禁用时悬停与推进冻结")
	t.check(not fz.click(1, "b"), "禁用时点击被拒绝")
	fz.dismiss(false)
	t.check(_eq(fz.state(), snap), "禁用时外部点击不关闭")
	fz.start()
	t.check(_eq(fz.state(), snap), "禁用时打开不重置")
	t.check(fz.generation(0) == fg0 and fz.generation(1) == fg1, "禁用时代号不变")
	fz.enabled = true
	fz.tick(term, term)
	t.check(_eq(fz.state(), snap), "恢复后禁用期间悬停未生效")
	t.check(fz.click(1, "b"), "恢复后点击成功")
	t.check(fz.state().size() == 3, "恢复后正常变更")

	# 状态拷贝隔离与实例隔离
	t.begin("状态隔离")
	var s1: Model = _opened()
	s1.click(0, "a")
	var copy: Array = s1.state()
	var c0: Dictionary = copy[0]
	c0["pinned"] = false
	c0["origin"] = "hack"
	copy.append(_w("z", true))
	t.check(_eq(s1.state(), [_w("", true), _w("a", true)]), "修改拷贝不影响模型")
	var s2: Model = Model.new()
	t.check(s2.state().is_empty(), "新实例互不共享状态")
	s2.start()
	s2.dismiss(false)
	t.check(s1.state().size() == 2, "其他实例关闭不影响本实例")
